#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the same cold bedchamber with and without point-light occlusion."""
import argparse
import asyncio
import io
import os
from pathlib import Path
import shutil

from PIL import Image, ImageChops
from playwright.async_api import async_playwright

from browser_game import boot
from test_immersive import serve_package

UNSHADOWED = "float tower_light_visibility(vec3 p, vec3 n, vec3 light, vec3 marker) { return 1.0; }"


async def photograph(browser, distribution, shadows):
    context = await browser.new_context(viewport={"width": 960, "height": 600})
    shader_reads = []
    try:
        url = await serve_package(context, distribution)
        # Both captures must generate the same legacy campaign and sky.
        client = (distribution / "client.js").read_text(encoding="utf-8")
        launch = 'Module.callMain(["--repo-root"'
        assert client.count(launch) == 1

        async def repeat_morning(route):
            seeded = client.replace(launch, 'Module.callMain(["--seed","493","--repo-root"')
            await route.fulfill(content_type="text/javascript", body=seeded)

        await context.route("**/zauberer/client.js", repeat_morning)
        if not shadows:
            async def restore_exposure(route):
                shader_reads.append(route.request.url)
                await route.fulfill(content_type="text/plain", body=UNSHADOWED)
            await context.route("**/game/shaders/tower-lights.glsl", restore_exposure)
        page = await context.new_page()
        errors = []
        page.on("pageerror", lambda error: errors.append(str(error)))
        await boot(page, url)
        await page.locator("#field-choices button").click()
        for _ in range(2):
            await page.locator("#choices button").first.click()
        await page.locator("#choices").get_by_role("button", name="Use the original tower", exact=True).click()
        # Tilt down from the starting position so the floor under the bench is visible.
        await page.evaluate("() => Module._za_look(0, 24)")
        await page.evaluate("() => new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))")
        picture = await page.screenshot(style="#overlay{visibility:hidden!important}")
        assert not errors, errors
        assert shadows or shader_reads, "The control shader was not loaded from the distribution"
        return picture
    finally:
        await context.close()


async def run(distribution, screenshots):
    async with async_playwright() as api:
        executable = os.environ.get("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
        browser = await api.chromium.launch(executable_path=executable, headless=True, args=[
            "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
            "--disable-dev-shm-usage"])
        try:
            shadow = await photograph(browser, distribution, True)
            control = await photograph(browser, distribution, False)
        finally:
            await browser.close()
    shaded, exposed = (Image.open(io.BytesIO(picture)).convert("L") for picture in (shadow, control))
    difference = ImageChops.subtract(exposed, shaded)
    floor = difference.crop((680, 240, 955, 540))
    darkened = sum(floor.histogram()[5:])
    wall = difference.crop((16, 60, 185, 180))
    unrelated = sum(wall.histogram()[5:])
    if screenshots:
        screenshots.mkdir(parents=True, exist_ok=True)
        (screenshots / "tower-point-shadows.png").write_bytes(shadow)
        (screenshots / "tower-point-shadow-control.png").write_bytes(control)
    assert darkened > 6000 and unrelated < 150, (darkened, unrelated)
    print(f"Bedchamber point lights · {darkened:,} floor pixels darkened by furniture occlusion.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--dist", required=True, type=lambda value: Path(value).resolve())
    parser.add_argument("--screenshots", type=Path)
    args = parser.parse_args()
    asyncio.run(run(args.dist, args.screenshots))
