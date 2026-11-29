#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Capture matched Silverplate frames and sample the actual WebGL render path."""
import argparse
import asyncio
import hashlib
import json
import math
import os
from pathlib import Path
import shutil
import sys
import tempfile
import time

from PIL import Image
from playwright.async_api import async_playwright

from browser_frames import DRAW_COUNTER, sample
from browser_game import boot, fitted_raster
from test_casting import restore_checkpoint
from test_immersive import serve_package, state

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import run_script, saved_record

FRAMES = ("vow", "window", "stillhouse", "quarry")
REALMS = ("heaven", "hell", "order", "chaos", "magic", "mundane")
BIOMES = ("upland", "forest", "bog", "coast", "salt", "steppe", "delta", "terrace")
EXTENDED = ("binding", "weather", "ritual",
            *(f"realm_{name}" for name in REALMS), *(f"biome_{name}" for name in BIOMES))
DESKTOP = ("desktop", {"width": 960, "height": 600}, 1)
TOUCH = ("touch", {"width": 390, "height": 844}, 3)
MEMORY = """() => ({
    wasm_heap_capacity_b: Module.HEAP32.buffer.byteLength,
    js_heap_used_b: performance.memory?.usedJSHeapSize ?? null,
    resource_count: performance.getEntriesByType('resource').length,
    encoded_body_b: performance.getEntriesByType('resource').reduce((n,r)=>n+r.encodedBodySize,0)
})"""


def prepare(native, scratch, names):
    fixture = Path(__file__).with_name("silverplate_reference.lua").read_text(encoding="utf-8")
    records = {}
    for name in names:
        profile = scratch / name
        profile.mkdir()
        source = profile / "pose.lua"
        source.write_text(f"local scene = {json.dumps(name)}\n" + fixture, encoding="utf-8")
        run_script(native, None, 493, source, profile, "160", instrument=False)
        records[name] = saved_record(profile / "saves", "visual_pose")
    return records


async def choose_vow(page, touch):
    button = page.locator("#touch-use" if touch else "#field-choices button")
    await (button.tap() if touch else button.click())
    for _ in range(2):
        button = page.locator("#choices button").first
        await (button.tap() if touch else button.click())
    oath = await state(page)
    assert oath["mode"] == "oath" and "Accept and enter the great tower" in oath["options"], oath
    return oath


async def photograph(browser, dist, out, scratch, name, surface, count):
    mode, viewport, density = surface
    touch = mode == "touch"
    context = await browser.new_context(viewport=viewport, device_scale_factor=density, is_mobile=touch, has_touch=touch)
    try:
        if count:
            await context.add_init_script(DRAW_COUNTER)
        page = await context.new_page()
        errors = []
        page.on("pageerror", lambda exc: errors.append(str(exc)))
        url = await serve_package(context, dist)
        start = time.perf_counter()
        opening = None
        if name == "vow":
            await boot(page, url)
            await fitted_raster(page)
            opening = round((time.perf_counter() - start) * 1000)
            snapshot = await choose_vow(page, touch)
        else:
            await restore_checkpoint(page, url, scratch / name / "saves")
            await fitted_raster(page)
            snapshot = await state(page)
            assert snapshot["mode"] == "walk" and snapshot["alive"], snapshot
        if count:
            measurements = await sample(page, mode, name, count, True)
        else:
            measurements = {"mode": mode, "site": name}
            await page.evaluate("async () => {for(let i=0;i<12;i++) await new Promise(done=>requestAnimationFrame(done))}")
        label = f"{name}-{mode}.png"
        await page.screenshot(path=str(out / label), animations="disabled")
        assert not errors, errors
        print(f"{name} {mode} {measurements.get('frame_ms', 'captured')}", flush=True)
        return {**measurements, **await page.evaluate(MEMORY), "file": label, "device_pixel_ratio": density,
                "fresh_opening_ms": opening, "place": snapshot.get("place")}
    finally:
        await context.close()


async def photograph_stereo(browser, dist, out):
    context = await browser.new_context(viewport={"width": 1000, "height": 650})
    try:
        harness = Path(__file__).with_name("virtual_xr.js").read_text(encoding="utf-8")
        await context.add_init_script('window.__xrProfile={"overlay":false,"floor":true};\n' + harness)
        page = await context.new_page()
        await boot(page, await serve_package(context, dist))
        await page.locator("#vr").click()
        await page.wait_for_function("() => virtualXR.ready", timeout=15000)
        await page.evaluate("() => {virtualXR.point(true);virtualXR.tick(2);virtualXR.select()}")
        for _ in range(2):
            option = (await state(page))["options"][0]
            await page.evaluate("""label => {
                virtualXR.tick(2);virtualXR.pointToLabel(label);virtualXR.tick(2);virtualXR.select();
            }""", option)
        assert (await state(page))["mode"] == "oath"
        await page.evaluate("() => virtualXR.tick(2)")
        stats = await page.evaluate("() => virtualXR.pixels()")
        assert min(stats["range"]) > 20 and min(stats["panelBackgroundPixels"]) > stats["area"] * .02, stats
        pixels = await page.evaluate("() => Array.from(virtualXR.readEyes())")
        side = math.isqrt(stats["area"])
        image = Image.frombytes("RGBA", (2 * side, side), bytes(pixels))
        image.transpose(Image.Transpose.FLIP_TOP_BOTTOM).save(out / "vow-stereo.png")
        await page.evaluate("() => virtualXR.end()")
        print("Both headset eyes rendered the vow panel.", flush=True)
        return stats
    finally:
        await context.close()


async def run(args):
    args.out.mkdir(parents=True, exist_ok=True)
    names = FRAMES + EXTENDED if args.extended else FRAMES
    with tempfile.TemporaryDirectory(prefix="zauberer-silverplate-") as directory:
        scratch = Path(directory)
        fixtures = prepare(args.game, scratch, names[1:])
        fixtures["vow"] = {"world_seed": None, "seconds": 0, "view": "A vow before dawn"}
        executable = os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
        async with async_playwright() as api:
            browser = await api.chromium.launch(executable_path=executable, headless=True, args=[
                "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
                "--disable-dev-shm-usage", "--enable-precise-memory-info"])
            try:
                records = {"browser": browser.version, "fixtures": fixtures, "measurements": [],
                           "manifest_sha256": hashlib.sha256((args.dist / "manifest.json").read_bytes()).hexdigest(),
                           "notes": "40 intervals after 12 warm-up frames for matched poses. Local staged files."}
                for name in names:
                    surfaces = (DESKTOP, TOUCH) if name in ("vow", "stillhouse") else (DESKTOP,)
                    for surface in surfaces:
                        count = 40 if name in FRAMES else 0
                        records["measurements"].append(await photograph(browser, args.dist, args.out, scratch,
                                                                         name, surface, count))
                if args.extended:
                    records["stereo"] = await photograph_stereo(browser, args.dist, args.out)
            finally:
                await browser.close()
    (args.out / "measurements.json").write_text(json.dumps(records, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    for key in ("game", "dist", "out"):
        parser.add_argument("--" + key, required=True, type=lambda path: Path(path).resolve())
    parser.add_argument("--extended", action="store_true", help="Include the outdoor biomes, six realms and WebXR folio")
    asyncio.run(run(parser.parse_args()))
