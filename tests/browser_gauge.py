#!/usr/bin/env python3
"""Read the actual enamel graduations through the open mobile and desktop interface."""
import argparse
import asyncio
import io
import os
from pathlib import Path
import shutil

from PIL import Image
from playwright.async_api import async_playwright

from browser_game import fitted_raster
from test_casting import Controls, restore_checkpoint
from test_immersive import serve_package, state


def check_graduations(png):
    image = Image.open(io.BytesIO(png)).convert("L")
    w, h = image.size
    readable = []
    for dx in (16, 18, 20, 22, 24, 26, 28, 30):
        x = round(w/2 + h*dx/600)
        values = [image.getpixel((x, y)) for y in range(round(h*218/600), round(h*395/600))]
        ranked = sorted(values)
        low, high = ranked[len(ranked)//10], ranked[-1-len(ranked)//10]
        if high-low < 50:
            continue
        mid = (low+high)/2
        bars = sum(a >= mid > b for a, b in zip(values, values[1:]))
        if bars >= 9:
            readable.append((x, bars))
    assert len(readable) >= 3, (image.size, readable)
    return max(v for _, v in readable)


async def check(args):
    async with async_playwright() as api:
        browser = await api.chromium.launch(executable_path=os.getenv("ZA_BROWSER") or shutil.which("chromium")
            or shutil.which("google-chrome"), headless=True, args=["--no-sandbox", "--use-gl=angle",
            "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--disable-dev-shm-usage"])
        try:
            for mode, width, height, density in (("desktop", 960, 600, 1), ("phone", 390, 844, 3)):
                phone = mode == "phone"
                ctx = await browser.new_context(is_mobile=phone, has_touch=phone, device_scale_factor=density,
                                                viewport={"width": width, "height": height})
                try:
                    url = await serve_package(ctx, args.dist.resolve())
                    page = await ctx.new_page()
                    await restore_checkpoint(page, url, args.save, "Inspect the worktable")
                    controls = Controls(page, "touch" if phone else "mouse")
                    await controls.inspect()
                    await controls.select("Distilling apparatus")
                    await controls.select("Look along the receiver scale")
                    await page.evaluate("""() => {
                        const canvas = document.querySelector('#canvas');
                        window.gaugeBackings = [];
                        new MutationObserver(() => window.gaugeBackings.push([canvas.width, canvas.height]))
                            .observe(canvas,{attributes:true,attributeFilter:['width','height']});
                    }""")
                    layouts = [(mode, width, height)]
                    if phone:
                        layouts.extend([("rotated", height, width), ("restored", width, height)])
                    for layout, w, h in layouts:
                        await page.set_viewport_size({"width": w, "height": h})
                        await fitted_raster(page)
                        await page.evaluate("() => new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))")
                        assert "25 mL" in (await state(page))["body"]
                        png = await page.screenshot(scale="css")
                        if args.out:
                            args.out.mkdir(parents=True, exist_ok=True)
                            (args.out / f"receiver-{layout}.png").write_bytes(png)
                        print(layout, check_graduations(png), "scale divisions visible", flush=True)
                    backings = await page.evaluate("() => window.gaugeBackings")
                    if phone:
                        assert len(set(map(tuple, backings))) >= 2, backings
                    assert all(w * h <= 265000 for w, h in backings), backings
                    await controls.select("Exchange receivers")
                    assert "Glass 2" in (await state(page))["body"]
                finally:
                    await ctx.close()
        finally:
            await browser.close()


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--dist", type=Path, required=True)
    ap.add_argument("--save", type=Path, required=True)
    ap.add_argument("--out", type=Path)
    asyncio.run(check(ap.parse_args()))
