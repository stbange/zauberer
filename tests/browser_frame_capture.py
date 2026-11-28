#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Download frame measurements from the shipped flat and immersive render paths."""
import argparse
import asyncio
import json
import os
from pathlib import Path
import shutil

from playwright.async_api import async_playwright

from browser_game import boot
from test_immersive import serve_package


async def exercise(browser, dist, url):
    context = await browser.new_context(viewport={"width": 390, "height": 600}, is_mobile=True, has_touch=True)
    mock = Path(__file__).with_name("virtual_xr.js").read_text(encoding="utf-8")
    await context.add_init_script("window.__xrProfile={floor:true,overlay:false,height:1.22};\n" + mock)
    try:
        url = await serve_package(context, dist) if dist else url
        page = await context.new_page()
        errors = []
        page.on("pageerror", lambda error: errors.append(str(error)))
        page.on("console", lambda message: print("browser:", message.text, flush=True) if message.type == "error" else None)
        measure = page.get_by_role("button", name="Measure frames")
        save = page.locator("#download-frames")
        await boot(page, url)
        assert not await measure.is_visible()
        await boot(page, url + "?frames=1")
        await measure.tap()
        await save.wait_for(timeout=90000)
        await page.locator("#vr").tap()
        await page.wait_for_function("() => virtualXR.ready")
        # Yield to the browser between batches, as a real headset does between frames.
        for _ in range(12):
            await page.evaluate("""async () => {
                virtualXR.tick(11);
                await new Promise(done => setTimeout(done, 10));
            }""")
        await page.evaluate("() => virtualXR.end()")
        await page.wait_for_function("() => virtualXR.ended && !ZaubererXR.immersive()", polling=100)
        # Verify the touch target even when the simulated headset delays the next rendered frame.
        centre = await save.evaluate("""button => {
            const rect = button.getBoundingClientRect();
            const x = rect.x + rect.width/2, y = rect.y + rect.height/2;
            if (rect.width > 0 && rect.height > 0 && button.contains(document.elementFromPoint(x, y)))
                return {x, y};
        }""")
        assert centre and await save.is_enabled(), "The timings button cannot receive a touch"
        async with page.expect_download() as completed:
            await page.touchscreen.tap(centre["x"], centre["y"])
        download = await completed.value
        report = json.loads((await download.path()).read_text(encoding="utf-8"))
        assert report["schema"] == 1 and report["url"] == url
        flat, immersive = report["measurements"]
        assert flat["surface"] == "flat" and flat["viewport"] == [390, 600]
        assert immersive["surface"] == "immersive" and immersive["reference_space"] == "local-floor"
        assert immersive["eyes"] == [{"eye": eye, "raster": [288, 288]} for eye in ("left", "right")]
        assert immersive["eye_height_m"] == 1.22 and immersive["frame_ms"]["p95"] == 11.11
        for result in (flat, immersive):
            assert result["place"] and len(result["intervals_ms"]) == 120
            assert result["frame_ms"]["p50"] > 0
        assert not errors, errors
        print(f"Downloaded two 120-interval samples at {flat['raster']} and {immersive['raster']}")
    finally:
        await context.close()


async def run(args):
    async with async_playwright() as api:
        executable = os.environ.get("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
        browser = await api.chromium.launch(executable_path=executable, args=["--no-sandbox", "--use-gl=angle",
            "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--disable-dev-shm-usage"])
        try:
            await exercise(browser, args.dist, args.url)
        finally:
            await browser.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--dist", type=lambda path: Path(path).resolve())
    source.add_argument("--url")
    asyncio.run(run(parser.parse_args()))
