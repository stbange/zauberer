#!/usr/bin/env python3
"""Repair a two-fault circuit from the copied register, using the released touch and XR controls."""
import argparse
import asyncio
import io
import os
from pathlib import Path
import re
import shutil
import tempfile

from PIL import Image
from playwright.async_api import async_playwright
from browser_game import boot
from browser_monochord import ROOT, play, run_script
from test_immersive import state


def prepare(dist, directory):
    fixture = directory / "expedition.lua"
    fixture.write_text('test_slate_export=true\ntest_rival="rubbing"\n' +
                       (ROOT / "game/tests/playtest.lua").read_text(encoding="utf-8"), encoding="utf-8")
    run_script(None, dist, 42, fixture, directory, "13000")
    source = directory / "saves"
    gap = directory / "gap"
    gap.mkdir()
    for name in ("living_a.engb", "living_b.engb"):
        shutil.copyfile(source / "slate_open_arc_1.engb", gap / name)
    for leaf in source.glob("paper_*.engb"):
        shutil.copyfile(leaf, gap / leaf.name)
    return gap


async def read_register(page, controls):
    await controls.back()
    if controls.mode == "xr":
        await page.evaluate("() => {virtualXR.tick(2);virtualXR.squeeze('left');virtualXR.tick(2)}")
    else:
        await page.locator("#journal").tap()
    first = await state(page)
    assert first["mode"] == "journal" and "glyphs marked 1/3 · strips marked 0/3" in first["body"], first
    while True:
        book = await state(page)
        if "At the three vertices, inscribe" in book["body"]:
            glyphs = re.findall(r"(Source|Gate|Return) · (?:outward|inward)", book["body"])
            assert len(glyphs) == 3, book
            await controls.back()
            await controls.inspect()
            return glyphs[1]
        await controls.select("Next page")
        assert (await state(page))["body"] != book["body"], "The journal stayed on the same page"


async def observation(page, controls, marks, png):
    if controls.mode == "xr":
        await page.evaluate("() => virtualXR.tick(4)")
    await page.wait_for_function("() => JSON.parse(Module.UTF8ToString(Module._za_snapshot())).mode==='circle'")
    view = await state(page)
    assert "glyphs marked " + marks in view["body"], view
    if controls.mode == "touch":
        await page.evaluate("() => new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)))")
        return await page.screenshot(path=png, scale="css")


def changed_chalk(pictures):
    gap, strip, working = [Image.open(io.BytesIO(raw)).convert("RGB") for raw in pictures]
    w, h = gap.size
    amber = green = 0
    for y in range(round(.19*h), round(.65*h)):
        for x in range(round(.10*w), round(.90*w)):
            r0, g0, _ = gap.getpixel((x, y))
            r1, g1, _ = strip.getpixel((x, y))
            r2, g2, b2 = working.getpixel((x, y))
            if r1 > r0+24 and g1 > g0+16 and r1 >= g1:
                amber += 1
            if g2 > g1+24 and min(g2, b2) > r2+20:
                green += 1
    assert amber >= 35 and green >= 120, (gap.size, amber, green)
    return amber, green


async def repair(page, controls, out):
    correct = await read_register(page, controls)
    await controls.select("Ritual circle")
    def shot(name):
        return out / ("slate-" + name + ".png") if out else None
    pictures = [await observation(page, controls, "1/3 · strips marked 0/3", shot("gap"))]
    await controls.select("Measure the chalkwork")
    await controls.select("Socket 1")
    await controls.select("Lift or replace the outgoing chalk strip")
    await controls.back()
    await controls.back()
    assert "Chalk impression" not in (await state(page))["body"]
    await controls.select("Begin the hearth ritual")
    pictures.append(await observation(page, controls, "1/3 · strips marked 1/3", shot("strip")))
    labels = (await state(page))["options"]
    await controls.select(next(label for label in labels if label.startswith("Socket 2 · ")))
    await controls.select(correct)
    await controls.select("Begin the hearth ritual")
    pictures.append(await observation(page, controls, "3/3 · strips marked 3/3", shot("working")))
    detail = ""
    if controls.mode == "touch":
        amber, green = changed_chalk(pictures)
        await boot(page, page.url)
        await page.locator("#journal").tap()
        impressions = []
        while len(impressions) < 3:
            paper = (await state(page))["body"]
            impressions.extend(re.findall(r"glyphs marked (\d)/3 · strips marked (\d)/3", paper))
            if len(impressions) < 3:
                await controls.select("Next page")
        assert impressions[:3] == [("3","3"),("1","1"),("1","0")], impressions
        assert "Anchor test current · 60 J in one minute" in paper
        detail = f" · {amber} new amber pixels and {green} new green pixels"
    return f"copied {correct} into socket 2 and conducted through all three strips{detail}"


async def run(dist, out):
    if out:
        out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="zauberer-slate-") as folder:
        save = prepare(dist, Path(folder))
        async with async_playwright() as api:
            binary = os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
            browser = await api.chromium.launch(executable_path=binary, headless=True, args=[
                "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
            try:
                for mode in ("touch", "xr"):
                    await play(browser, dist, save, mode, lambda page, controls: repair(page, controls, out))
            finally:
                await browser.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--dist", required=True, type=lambda path: Path(path).resolve())
    parser.add_argument("--out", type=Path)
    args = parser.parse_args()
    asyncio.run(run(args.dist, args.out))
