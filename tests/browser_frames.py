#!/usr/bin/env python3
"""Measure WebGL frames from actual saved views and exercise live device rotation."""
import argparse
import asyncio
import json
import os
from pathlib import Path
import shutil

from playwright.async_api import async_playwright
from frame_profile import quantiles
from test_casting import restore_checkpoint
from test_immersive import serve_package, state

DRAW_COUNTER = """
window.profileDraws=0;
for(const name of ["drawArrays","drawElements","drawArraysInstanced","drawElementsInstanced"]){
    const proto=WebGL2RenderingContext.prototype, original=proto[name];
    proto[name]=function(...args){window.profileDraws++;return original.apply(this,args)};
}
"""
MEASURE = """frames=>new Promise(resolve=>{
    const canvas=document.querySelector("#canvas"),gl=canvas.getContext("webgl2");
    const dbg=gl.getExtension("WEBGL_debug_renderer_info");
    const framesMs=[],drawCounts=[];
    let previous=0,previousDraws=0,ticks=0;
    function tick(now){
        if(ticks>12){framesMs.push(now-previous);drawCounts.push(window.profileDraws-previousDraws)}
        previous=now;previousDraws=window.profileDraws;ticks++;
        if(framesMs.length<frames){requestAnimationFrame(tick);return}
        const box=canvas.getBoundingClientRect();
        resolve({framesMs,drawCounts,raster:[gl.drawingBufferWidth,gl.drawingBufferHeight],
            css:[box.width,box.height],viewport:[innerWidth,innerHeight],
            renderer:dbg?gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL):gl.getParameter(gl.RENDERER)});
    }
    requestAnimationFrame(tick);
})"""


async def sample(page, mode, site, count, require_fit):
    data = await page.evaluate(MEASURE, count)
    frame_times = data.pop("framesMs")
    draws = data.pop("drawCounts")
    assert max(draws) > 0, "WebGL did not render the measured view"
    width, height = data["viewport"]
    rw, rh = data["raster"]
    error = abs((rw / rh) / (width / height) - 1)
    if require_fit:
        assert error < .012 and data["css"] == [width, height], data
        assert rw * rh <= 265000 and rh <= 423, data
    return {**data, "mode": mode, "site": site, "frames": count, "aspect_error": round(error, 4),
            "frame_ms": quantiles(frame_times), "draw_calls": quantiles(draws)}


async def measure(args):
    measurements = []
    async with async_playwright() as api:
        executable = os.environ.get("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
        browser = await api.chromium.launch(executable_path=executable, headless=True, args=[
            "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader",
            "--disable-dev-shm-usage"])
        version = browser.version
        try:
            for mode, viewport in (("desktop", (960, 600)), ("touch", (390, 844))):
                for site in ("tower", args.dense_site):
                    context = await browser.new_context(is_mobile=mode == "touch", has_touch=mode == "touch",
                        device_scale_factor=args.touch_density if mode == "touch" else 1, viewport={"width": viewport[0], "height": viewport[1]})
                    try:
                        await context.add_init_script(DRAW_COUNTER)
                        url = await serve_package(context, args.dist.resolve())
                        page = await context.new_page()
                        await restore_checkpoint(page, url, args.sites/site/"saves")
                        measurements.append(await sample(page, mode, site, args.frames, not args.baseline))
                        if mode == "touch" and site == "tower":
                            await page.locator("#journal").tap()
                            for name, w, h in (("rotated", 844, 390), ("restored", 390, 844)):
                                await page.set_viewport_size({"width": w, "height": h})
                                if not args.baseline:
                                    # Some SDL/browser combinations deliver the CSS resize one frame later.
                                    await page.evaluate("""() => new Promise(done => requestAnimationFrame(() => {
                                        Module._za_flat_size(innerWidth, innerHeight);
                                        requestAnimationFrame(done);
                                    }))""")
                                measurements.append(await sample(page, name, site, args.frames, not args.baseline))
                                assert (await state(page))["panel"] and await page.locator("#back").is_visible()
                            await page.locator("#back").tap()
                            assert not (await state(page))["panel"]
                    finally:
                        await context.close()
        finally:
            await browser.close()
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps({"schema": 1, "browser": version, "seed": 42, "touch_density": args.touch_density,
                                    "measurements": measurements}, indent=2) + "\n", encoding="utf-8")
    for sample_row in measurements:
        print(sample_row["site"], sample_row["mode"], sample_row["raster"], sample_row["aspect_error"], sample_row["frame_ms"])


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    for name in ("dist", "sites", "out"):
        ap.add_argument("--" + name, type=Path, required=True)
    ap.add_argument("--frames", type=int, default=60)
    ap.add_argument("--dense-site", default="bank")
    ap.add_argument("--touch-density", type=float, default=1)
    ap.add_argument("--baseline", action="store_true", help="Record aspect errors on an older build")
    asyncio.run(measure(ap.parse_args()))
