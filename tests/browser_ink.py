#!/usr/bin/env python3
"""Blot the same real donor strip through phone touch and WebXR controller entry points."""
import argparse
import asyncio
import os
from pathlib import Path
import re
import shutil
import tempfile

from playwright.async_api import async_playwright
from browser_monochord import play, field_fixture, run_script
from test_immersive import state


async def measure(page, controls):
    assert (await state(page))["mode"] == "inkbench"
    await controls.select("Inspect the hanging strip")
    async def front():
        text = (await state(page))["body"]
        return int(re.search(r"Front (\d+) mm", text).group(1))
    initial = await front()
    if controls.mode == "touch":
        clear = await page.locator("#folio").evaluate("(el) => el.getBoundingClientRect().top > innerHeight * .60")
        assert clear, "The open controls cover the paper ruler"
    await controls.select("Jar and immersion depth")
    await controls.back()
    assert await front() == initial
    for _ in range(3):
        await controls.select("Watch the strip for thirty seconds")
    risen = await front()
    assert risen > initial + 8
    await controls.select("Lift and blot the strip")
    await controls.select("Measure the front and both bands")
    text = (await state(page))["body"]
    assert "Migration ratios" in text and "Blotted dry" in text
    return f"the donor front travelled from {initial} to {risen} mm and the two bands entered the journal"


async def run(dist, save):
    with tempfile.TemporaryDirectory(prefix="zauberer-ink-browser-") as folder:
        profile = Path(folder)
        shutil.copytree(save, profile / "saves")
        script = profile / "deed.lua"
        script.write_text('ink_leg="borrow"\n' + field_fixture("ink_journey.lua"), encoding="utf-8")
        run_script(None, dist, 42, script, profile, "18000")
        async with async_playwright() as api:
            executable = os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
            browser = await api.chromium.launch(executable_path=executable, headless=True, args=[
                "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--disable-dev-shm-usage"])
            try:
                for mode in ("touch", "xr"):
                    await play(browser, dist, profile / "saves", mode, measure)
            finally:
                await browser.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    for key in ("dist", "save"):
        parser.add_argument("--" + key, type=lambda p: Path(p).resolve(), required=True)
    asyncio.run(run(**vars(parser.parse_args())))

