#!/usr/bin/env python3
"""Read a real receiver at two optical paths with the touch and tracked-controller UI."""
import argparse
import asyncio
import io
import os
from pathlib import Path
import shutil
import tempfile

from PIL import Image
from playwright.async_api import async_playwright

from browser_monochord import field_fixture, play, run_script
from test_immersive import state


def pointer_motion(exposures):
    short, long, repeat = [Image.open(io.BytesIO(png)).convert("L") for png in exposures]
    w, h = short.size
    old, new = [], []
    for y in range(round(.23*h), round(.42*h)):
        for x in range(max(0, round(w/2-.12*h)), min(w, round(w/2+.12*h))):
            a, b, c = (im.getpixel((x, y)) for im in (short, long, repeat))
            if abs(a-c) <= 12:
                if b-max(a,c) > 32:
                    old.append(x)
                if min(a,c)-b > 32:
                    new.append(x)
    assert min(len(old),len(new)) >= 20, (short.size,len(old),len(new))
    dx = sum(old)/len(old) - sum(new)/len(new)
    assert dx > .004*h, (len(old),len(new),dx)
    return dx


async def measure(page, controls, out):
    await controls.select("Distilling apparatus")
    await controls.select("The glassmaker’s proof fork")
    await controls.select("Lower the fork into receiver II")
    images = []
    for i, (path, reading) in enumerate(((10,83.2),(20,69.2),(10,83.2))):
        if i:
            await controls.select("Slide the optical gap between 10 and 20 mm")
        await controls.select("Expose the fork and record the reading")
        body = (await state(page))["body"]
        assert f"Last exposure · receiver II · {path} mm · {reading:.1f}% of the water blank" in body, body
        if controls.mode == "touch":
            await page.evaluate("() => new Promise(ok=>requestAnimationFrame(()=>requestAnimationFrame(ok)))")
            png = await page.screenshot(scale="css")
            if out:
                (out / f"proof-fork-touch-{i+1}.png").write_bytes(png)
            images.append(png)
    await controls.select("Lower the fork into the water well")
    await controls.select("Expose the fork and record the reading")
    assert "water well · 10 mm · 100.0%" in (await state(page))["body"]
    detail = f" · pointer moved {pointer_motion(images):.1f} CSS pixels" if images else ""
    return "receiver II read 83.2%, 69.2% and 83.2% against its water blank" + detail


async def run(args):
    if args.out:
        args.out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="zauberer-proof-") as tmp:
        profile = Path(tmp)
        shutil.copytree(args.save, profile / "saves")
        script = profile / "collect.lua"
        script.write_text('proof_stage="prepare"\nproof_early_receiver=2\n' + field_fixture("proof_journey.lua"), encoding="utf-8")
        run_script(None,args.dist,42,script,profile,"14000")
        async with async_playwright() as api:
            binary = os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
            browser = await api.chromium.launch(executable_path=binary,headless=True,args=[
                "--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage"])
            try:
                for mode in ("touch","xr"):
                    await play(browser,args.dist,profile/"saves",mode,lambda pg,ctl: measure(pg,ctl,args.out))
            finally:
                await browser.close()


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    for key in ("dist","save"):
        cli.add_argument("--"+key,type=lambda p:Path(p).resolve(),required=True)
    cli.add_argument("--out",type=Path)
    asyncio.run(run(cli.parse_args()))
