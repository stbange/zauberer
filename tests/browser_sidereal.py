#!/usr/bin/env python3
"""Operate the real nighttime sight through the phone and immersive controls."""
import argparse
import asyncio
import os
from pathlib import Path
import shutil
import sys
import tempfile

from playwright.async_api import async_playwright
from test_casting import Controls, restore_checkpoint
from test_immersive import serve_package, state

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT/"tools"))
from playtest import field_fixture, run_script


async def observe(browser, dist, night, mode):
    touch = mode == "touch"
    context = await browser.new_context(is_mobile=touch, has_touch=touch,
        viewport={"width": 390 if touch else 960, "height": 844 if touch else 600},
        device_scale_factor=3 if touch else 1)
    try:
        if not touch:
            await context.add_init_script("window.__xrProfile={overlay:false,floor:true};\n"
                                          + (ROOT/"tests/virtual_xr.js").read_text(encoding="utf-8"))
        url = await serve_package(context, dist)
        page = await context.new_page()
        await restore_checkpoint(page, url, night)
        if touch:
            await page.locator("#touch-use").tap()
        else:
            await page.locator("#field-choices button").first.click()
            await page.locator("#vr").click()
            await page.wait_for_function("() => virtualXR.ready")
        controls = Controls(page, mode)
        await controls.select("Armillary and shadow staff")
        await controls.select("Equatorial star sight")
        assert "A point in the field" in (await state(page))["body"]
        await controls.select("Hour circle")
        await controls.select("Turn +15°")
        await controls.back()
        await controls.select("Take a sight on the wire")
        assert "Nothing meets the central wire" in (await state(page))["notice"]
        await controls.select("Hour circle")
        await controls.select("Turn -15°")
        await controls.back()
        await controls.select("Take a sight on the wire")
        assert "You enter the bearing" in (await state(page))["notice"]
        if not touch:
            await page.evaluate("() => virtualXR.end()")
        print(mode + " · missed the wire, corrected the vernier and recorded the star", flush=True)
    finally:
        await context.close()


async def main(args):
    with tempfile.TemporaryDirectory(prefix="zauberer-touch-stars-") as directory:
        profile = Path(directory)
        shutil.copytree(args.save, profile/"saves")
        script = profile/"observe.lua"
        script.write_text('stars_leg="prepare"\n' + field_fixture("observatory_journey.lua"), encoding="utf-8")
        run_script(None, args.dist, 42, script, profile, "8500")
        async with async_playwright() as api:
            browser = await api.chromium.launch(executable_path=os.getenv("ZA_BROWSER") or shutil.which("chromium")
                or shutil.which("google-chrome"), headless=True, args=["--no-sandbox", "--use-gl=angle",
                "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--disable-dev-shm-usage"])
            try:
                for mode in ("touch", "xr"):
                    await observe(browser, args.dist, profile/"saves", mode)
            finally:
                await browser.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    for key in ("dist", "save"):
        parser.add_argument("--"+key, type=lambda p: Path(p).resolve(), required=True)
    asyncio.run(main(parser.parse_args()))
