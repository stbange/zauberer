#!/usr/bin/env python3
"""Compare an audible and a matched string setting through the phone and controller interfaces."""
import argparse
import asyncio
import os
from pathlib import Path
import shutil
import sys
import tempfile

from playwright.async_api import async_playwright
from test_casting import Controls, restore_checkpoint
from test_immersive import serve_package, state

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"tools"))
from playtest import field_fixture,run_script


async def tune(page,controls):
    await controls.select("Window-bench monochord")
    for mm,arm,expected in ((400,2,"3.229 beats/s"),(480,3,"0.000 beats/s")):
        await controls.select("Move the string bridge");await controls.select(f"Bridge at {mm} mm")
        await controls.select("Set the hanging poise");await controls.select(f"Poise on arm {arm}")
        await controls.select("Sound string and reference pipe together")
        assert expected in (await state(page))["body"],await state(page)
    return "3.229 beats/s fell to unison on the measured bridge"


async def play(browser,dist,save,mode,exercise=tune):
    touch=mode=="touch"
    context=await browser.new_context(is_mobile=touch,has_touch=touch,device_scale_factor=3 if touch else 1,
        viewport={"width":390 if touch else 960,"height":844 if touch else 600})
    try:
        if not touch:
            await context.add_init_script("window.__xrProfile={overlay:false,floor:true};\n"+
                                          (ROOT/"tests/virtual_xr.js").read_text())
        url=await serve_package(context,dist)
        page=await context.new_page()
        await restore_checkpoint(page,url,save)
        if touch:
            await page.locator("#touch-use").tap()
        else:
            await page.locator("#field-choices button").first.click()
            await page.locator("#vr").click()
            await page.wait_for_function("() => virtualXR.ready")
        controls=Controls(page,mode)
        evidence=await exercise(page,controls)
        if not touch:
            await page.evaluate("() => virtualXR.end()")
        print(f"{mode} · {evidence}",flush=True)
    finally:
        await context.close()


async def main(args):
    with tempfile.TemporaryDirectory(prefix="zauberer-browser-chord-") as folder:
        profile=Path(folder);shutil.copytree(args.save,profile/"saves")
        script=profile/"borrow.lua"
        for header,source,frames in [('priority_leg="small"',"priority_journey.lua","2000"),
                                     ('scribe_leg="borrow"',"scriptorium_journey.lua","14000")]:
            script.write_text(header+"\n"+field_fixture(source))
            run_script(None,args.dist,42,script,profile,frames)
        async with async_playwright() as api:
            executable=os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
            browser=await api.chromium.launch(executable_path=executable,headless=True,args=[
                "--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage"])
            try:
                for mode in ("touch","xr"):
                    await play(browser,args.dist,profile/"saves",mode)
            finally:
                await browser.close()


if __name__=="__main__":
    cli=argparse.ArgumentParser()
    for key in ("dist","save"):
        cli.add_argument("--"+key,type=lambda p:Path(p).resolve(),required=True)
    asyncio.run(main(cli.parse_args()))
