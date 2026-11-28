#!/usr/bin/env python3
"""Drive the delivered WASM game through browser controls on desktop and touch."""
import argparse
import asyncio
import contextlib
import functools
import os
import shutil
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from playwright.async_api import async_playwright, expect


class QuietServer(SimpleHTTPRequestHandler):
    def log_message(self, *_):
        pass


@contextlib.contextmanager
def fixture_site(directory):
    handler = functools.partial(QuietServer, directory=str(directory.parent))
    server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    try:
        yield f"http://127.0.0.1:{server.server_port}/{directory.name}/"
    finally:
        server.shutdown()
        server.server_close()
        thread.join()


async def boot(page, url):
    webkit = page.context.browser.browser_type.name == "webkit"
    if webkit and not getattr(page,"_za_opening_trace",False):
        await page.add_init_script(path=Path(__file__).with_name("opening_trace.js"))
        page._za_opening_trace = True
    await page.bring_to_front()
    await page.goto(url, wait_until="domcontentloaded")
    await page.wait_for_function(
        "() => document.getElementById('loading').hidden || !document.getElementById('retry').hidden",
        timeout=90000)
    await require_game_view(page)


async def require_game_view(page):
    if not await page.locator("#loading").is_hidden():
        message = await page.locator("#load-label").inner_text()
        if page.context.browser.browser_type.name == "webkit":
            attempts = await page.evaluate("() => sessionStorage.getItem('test.opening.losses')")
            if attempts:
                message += "\nOpening WebGL contexts: " + attempts
        raise AssertionError(message)


async def fitted_raster(page):
    await page.wait_for_function("""() => {
        const c=document.querySelector("#canvas"),g=c.getContext("webgl2");
        const w=g.drawingBufferWidth,h=g.drawingBufferHeight,b=c.getBoundingClientRect();
        return Math.abs((w/h)/(innerWidth/innerHeight)-1)<.012 && w*h<=265000 && h<=423
            && b.width===innerWidth && b.height===innerHeight;
    }""", polling=100, timeout=10000)


async def exercise(browser, url, profile, viewport, screenshot_dir):
    mobile = profile != "desktop"
    context = await browser.new_context(viewport=viewport,
                                        is_mobile=mobile, has_touch=mobile, device_scale_factor=3 if profile == "portrait" else 1)
    page = await context.new_page()
    async def press(locator):
        await (locator.tap() if mobile else locator.click())

    failures = []
    page.on("pageerror", lambda e: failures.append(str(e)))
    page.on("console", lambda m: print("browser:", m.text) if m.type in ("warning", "error") else None)
    await boot(page, url)
    await fitted_raster(page)
    assert await page.title() == "Zauberer"
    assert await page.locator("#canvas").evaluate("el => !!el.getContext('webgl2')")
    inspect = page.locator("#touch-use" if mobile else "#field-choices button")
    await page.evaluate("() => Module._za_look(180, 0)")
    await page.wait_for_function("() => JSON.parse(Module.UTF8ToString(Module._za_snapshot())).options.length === 0")
    await expect(inspect).to_have_text("Inspect")
    await expect(inspect).to_have_accessible_name("Inspect")
    await press(inspect)
    assert await page.locator("#notice").inner_text() == "Look toward the keepsake case to begin."
    await page.evaluate("() => Module._za_look(-180, 0)")
    await page.wait_for_function("() => JSON.parse(Module.UTF8ToString(Module._za_snapshot())).options.length === 1")
    await expect(page.locator("#notice")).to_be_empty()
    if screenshot_dir:
        await page.screenshot(path=str(screenshot_dir / f"{profile}-opening.png"))
    await press(inspect)
    await page.locator("#choices button").first.wait_for()
    if mobile:
        await page.locator("#choices button").first.tap()
        await page.locator("#choices button").first.tap()
        await page.locator("#choices button").first.tap()
    else:
        await page.locator("#choices button").first.click()
        await page.locator("#choices button").first.click()
        await page.locator("#choices button").first.click()
    await page.locator("#map").wait_for()
    for control in await page.locator("header button:visible").all():
        bounds = await control.bounding_box()
        assert bounds and bounds["x"] >= 0 and bounds["x"] + bounds["width"] <= viewport["width"], profile
    await (page.locator("#map").tap() if mobile else page.locator("#map").click())
    assert await page.locator("#survey-map").is_visible()
    assert "Stone hearth" in await page.locator("#body").inner_text()
    if profile == "portrait":
        for size in ({"width": viewport["height"], "height": viewport["width"]}, viewport):
            await page.set_viewport_size(size)
            await fitted_raster(page)
            await page.wait_for_function("""() => {
                const p=document.querySelector("#folio").getBoundingClientRect();
                const b=document.querySelector("#back").getBoundingClientRect();
                return p.left>=0 && p.right<=innerWidth && p.bottom<=innerHeight &&
                       b.left>=0 && b.right<=innerWidth && b.top>=0 && b.bottom<=innerHeight;
            }""",timeout=10000)
            assert await page.locator("#survey-map").is_visible()
    await press(page.locator("#back"))
    await page.locator("#journal").wait_for()
    await press(page.locator("#journal"))
    await page.wait_for_function("() => document.getElementById('title').textContent === 'Journal'")
    assert (await page.locator("#body").inner_text()).strip()
    before = await page.locator("#body").inner_text()
    await press(page.locator("#choices button").last)
    await page.wait_for_timeout(300)
    await page.reload(wait_until="domcontentloaded")
    await page.wait_for_selector("#loading", state="hidden", timeout=90000)
    await press(page.locator("#journal"))
    assert before == await page.locator("#body").inner_text()
    await press(page.locator("#back"))
    if mobile:
        assert await page.locator("#touchpad").is_visible()
    if screenshot_dir:
        await page.screenshot(path=str(screenshot_dir / f"{profile}-village.png"))
    other = await context.new_page()
    await other.goto(url)
    await other.wait_for_selector("#retry", state="visible", timeout=60000)
    assert "tab" in (await other.locator("#load-label").inner_text()).lower()
    assert not failures, failures
    await context.close()


async def run(url, screenshots):
    async with async_playwright() as api:
        executable = os.environ.get("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
        browser = await api.chromium.launch(executable_path=executable, headless=True,
            args=["--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader",
                  "--disable-dev-shm-usage","--autoplay-policy=no-user-gesture-required"])
        try:
            for profile, width, height in (("desktop", 1280, 760), ("touch", 844, 390), ("portrait", 360, 740)):
                await exercise(browser, url, profile, {"width": width, "height": height}, screenshots)
                print(f"{profile} browser journey passed", flush=True)
        finally:
            await browser.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--dist", type=Path)
    group.add_argument("--url")
    parser.add_argument("--screenshots", type=Path)
    args = parser.parse_args()
    if args.screenshots:
        args.screenshots.mkdir(parents=True, exist_ok=True)
    fixture = fixture_site(args.dist.resolve()) if args.dist else contextlib.nullcontext(args.url)
    with fixture as base:
        asyncio.run(run(base,args.screenshots))
