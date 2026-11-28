#!/usr/bin/env python3
"""Verify immersive entry can be retried after a permission or adapter failure."""
import argparse
import asyncio
import json
import os
import shutil
from pathlib import Path

from playwright.async_api import async_playwright

from browser_game import fitted_raster
from test_immersive import serve_package


async def exercise(browser, package, reason):
    context = await browser.new_context(viewport={"width": 1000, "height": 650})
    try:
        url = await serve_package(context, package)
        mock = Path(__file__).with_name("virtual_xr.js").read_text()
        injection = """
            window.xrRequests = 0;
            const requestSession = navigator.xr.requestSession.bind(navigator.xr);
            navigator.xr.requestSession = async (...args) => {
                xrRequests++;
                if (testFailure === 'permission' && xrRequests === 1)
                    throw new DOMException('Test permission denial', 'NotAllowedError');
                return requestSession(...args);
            };
            if (testFailure === 'adapter') {
                Object.defineProperty(WebGL2RenderingContext.prototype, 'makeXRCompatible', {
                    configurable: true,
                    value: async function () {
                        if (xrRequests === 1) throw new DOMException('Test adapter reset', 'InvalidStateError');
                    }
                });
            }
        """
        await context.add_init_script(
            "window.__xrProfile={overlay:true,floor:true};window.testFailure="
            + json.dumps(reason) + ";\n" + mock + "\n" + injection
        )
        page = await context.new_page()
        errors = []
        page.on("pageerror", lambda event: errors.append(str(event)))
        await page.goto(url, wait_until="domcontentloaded")
        button = page.locator("#vr")
        await button.wait_for(state="visible", timeout=90000)
        await button.click()
        await page.wait_for_function("() => xrRequests === 1")
        assert not await page.evaluate("() => virtualXR.ready")
        await page.locator("#field-choices button").first.click()
        assert await page.locator("#folio").is_visible(), "Flat controls failed after rejected XR entry"
        await button.click()
        await page.wait_for_function("() => xrRequests === 2 && virtualXR.ready", timeout=5000)
        await page.evaluate("() => virtualXR.tick(2)")
        await page.set_viewport_size({"width": 690, "height": 920})
        await page.evaluate("() => virtualXR.tick(2)")
        eyes = await page.evaluate("() => virtualXR.pixels()")
        assert min(eyes["range"]) > 10 and eyes["differentPixels"] > 100, eyes
        await page.evaluate("() => virtualXR.end()")
        await fitted_raster(page)
        assert not errors, (reason, errors)
        print(reason + " · recovered and re-entered")
    finally:
        await context.close()


async def lost_view(browser, package):
    context = await browser.new_context(viewport={"width": 900, "height": 600})
    try:
        url = await serve_package(context, package)
        await context.add_init_script("window.__xrProfile={overlay:false,floor:true};\n" +
                                      Path(__file__).with_name("virtual_xr.js").read_text())
        page = await context.new_page()
        await page.goto(url)
        button = page.locator("#vr")
        await button.wait_for(state="visible", timeout=90000)
        await button.click()
        await page.wait_for_function("() => virtualXR.ready")
        await page.evaluate("""() => {
            virtualXR.tick(3);
            window.lostStereo=canvas.getContext('webgl2').getExtension('WEBGL_lose_context');
            window.lostStereo.loseContext();
        }""")
        await page.locator("#retry").wait_for(state="visible", timeout=15000)
        assert not await page.evaluate("() => virtualXR.ready")
        await page.evaluate("setTimeout(() => lostStereo.restoreContext(), 200)")
        await page.wait_for_function(
            "() => !window.lostStereo && document.querySelector('#loading')?.hidden === true", timeout=90000)
        await fitted_raster(page)
        await button.click()
        await page.wait_for_function("() => virtualXR.ready")
        await page.evaluate("() => virtualXR.tick(3)")
        eyes = await page.evaluate("() => virtualXR.pixels()")
        assert min(eyes["range"]) > 10 and eyes["differentPixels"] > 100, eyes
        await page.evaluate("() => virtualXR.end()")
        print("A lost stereo context reopened flat and rendered both eyes in a new session")
    finally:
        await context.close()


async def main(package):
    async with async_playwright() as api:
        browser = await api.chromium.launch(
            executable_path=os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome"),
            headless=True,
            args=["--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader",
                  "--enable-unsafe-swiftshader", "--disable-dev-shm-usage"],
        )
        try:
            for reason in ("permission", "adapter"):
                await exercise(browser, package, reason)
            await lost_view(browser, package)
        finally:
            await browser.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--dist", required=True, type=lambda p: Path(p).resolve())
    asyncio.run(main(parser.parse_args().dist))
