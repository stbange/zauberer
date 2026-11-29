#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Use the great tower opening, floor plan and movement in the web game."""
import argparse
import asyncio
import json
import os
from pathlib import Path
import shutil

from playwright.async_api import async_playwright, expect

from browser_game import boot, fitted_raster
from test_immersive import serve_package, state


async def choice(page, name, touch=False):
    button = page.locator("#choices").get_by_role("button", name=name, exact=True)
    await (button.tap() if touch else button.click())

TOUR = ("Kitchen and scullery", "Entrance hall", "Cistern and stores",
        "Foundation undercroft", "Observing crown")


async def floor_choice(page, name, mobile):
    map_button = page.locator("#map")
    await (map_button.tap() if mobile else map_button.click())
    await choice(page, "Tower floor plan", mobile)
    await choice(page, name, mobile)
    await expect(page.locator("#field-place")).to_have_text("Highest bedchamber")
    view = await state(page)
    assert view["mode"] == "walk" and name in view["notice"], view


async def flat(browser, package, published, mode, shots):
    mobile = mode == "touch"
    viewport = {"width": 430, "height": 780} if mobile else {"width": 1440, "height": 900}
    context = await browser.new_context(viewport=viewport, is_mobile=mobile, has_touch=mobile)
    try:
        url = published or await serve_package(context, package)
        page = await context.new_page()
        errors = []
        page.on("pageerror", lambda e: errors.append(str(e)))
        await boot(page, url)
        await fitted_raster(page)
        button = page.locator("#touch-use" if mobile else "#field-choices button")
        await (button.tap() if mobile else button.click())
        for _ in range(2):
            button = page.locator("#choices button").first
            await (button.tap() if mobile else button.click())
        if shots and not mobile:
            await page.screenshot(path=str(shots / "great-tower-vow.png"))
        await choice(page, "Accept and enter the great tower", mobile)
        await expect(page.locator("#field-place")).to_have_text("Highest bedchamber")
        for name in (*TOUR, "Great ritual hall"):
            await floor_choice(page, name, mobile)
        if shots and not mobile:
            await page.screenshot(path=str(shots / "great-tower-directions.png"))
        await page.reload(wait_until="domcontentloaded")
        await expect(page.locator("#field-place")).to_have_text("Highest bedchamber", timeout=90000)
        assert not errors, errors
    finally:
        await context.close()


async def xr_choice(page, label):
    assert await page.evaluate("""label=>{
        for (let panel=0;panel<7;panel++){
            virtualXR.tick(2);
            if(virtualXR.showsLabel(label)){
                virtualXR.pointToLabel(label);virtualXR.tick(2);virtualXR.select();return true;
            }
            if(!virtualXR.showsLabel("Next panel"))return false;
            virtualXR.pointToLabel("Next panel");virtualXR.tick(2);virtualXR.select();
        }
        return false;
    }""", label), label


async def immersive(browser, package, published):
    context = await browser.new_context(viewport={"width": 1000, "height": 650})
    profile = {"overlay": False, "floor": True}
    harness = Path(__file__).with_name("virtual_xr.js").read_text()
    await context.add_init_script("window.__xrProfile=" + json.dumps(profile) + ";\n" + harness)
    try:
        page = await context.new_page()
        await boot(page, published or await serve_package(context, package))
        await page.locator("#vr").click()
        await page.wait_for_function("() => virtualXR.ready", timeout=15000)
        await page.evaluate("() => {virtualXR.point(true);virtualXR.tick(2);virtualXR.select()}")
        for _ in range(2):
            label = (await state(page))["options"][0]
            await page.evaluate("""name=>{
                virtualXR.tick(2);virtualXR.pointToLabel(name);virtualXR.tick(2);virtualXR.select()
            }""", label)
        await page.evaluate("""()=>{
            virtualXR.tick(2);
            virtualXR.pointToLabel('Accept and enter the great tower');
            virtualXR.tick(2);virtualXR.select();virtualXR.tick(4)
        }""")
        view = await state(page)
        assert view["mode"] == "walk" and view["place"] == "Highest bedchamber", view
        pixels = await page.evaluate("() => virtualXR.pixels()")
        assert min(pixels["range"]) > 18, pixels
        assert pixels["differentPixels"] > pixels["area"] * .005, pixels
        arrived = "Highest bedchamber"
        for name in TOUR:
            # Controller events use the displayed snapshot, which the client
            # updates independently of the simulator's engine frame ticks.
            await page.wait_for_function("""place => {
                const field=document.querySelector('#field');
                return !field.hidden && document.querySelector('#field-place').textContent===place;
            }""", arg=arrived)
            await page.evaluate("() => {virtualXR.squeeze('left');virtualXR.tick(2)}")
            journal = await state(page)
            assert journal["mode"] == "journal", (arrived, name, journal)
            await xr_choice(page, "Tower floor plan")
            await xr_choice(page, name)
            for _ in range(40):
                view = await state(page)
                if view["mode"] == "walk":
                    break
                await page.evaluate("() => virtualXR.tick(16)")
            assert view["mode"] == "walk" and view["place"] == arrived and name in view["notice"], view
    finally:
        await context.close()


async def run(package, published, shots):
    async with async_playwright() as api:
        executable = os.environ.get("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
        browser = await api.chromium.launch(executable_path=executable, headless=True, args=[
            "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
            "--disable-dev-shm-usage",
        ])
        try:
            for mode in ("desktop", "touch"):
                await flat(browser, package, published, mode, shots)
                print(f"Great Tower {mode} tour and reload passed.", flush=True)
            await immersive(browser, package, published)
            print("Great Tower directions passed through the simulated WebXR controllers.", flush=True)
        finally:
            await browser.close()


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    source = cli.add_mutually_exclusive_group(required=True)
    source.add_argument("--dist", type=Path)
    source.add_argument("--url")
    cli.add_argument("--screenshots", type=Path)
    args = cli.parse_args()
    if args.screenshots:
        args.screenshots.mkdir(parents=True, exist_ok=True)
    asyncio.run(run(args.dist.resolve() if args.dist else None, args.url, args.screenshots))
