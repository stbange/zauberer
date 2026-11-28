#!/usr/bin/env python3
"""Seal an actual encounter and shift its physical counters through phone and XR controls."""
import argparse
import asyncio
import os
from pathlib import Path
import shutil
import tempfile

from playwright.async_api import async_playwright
from browser_monochord import play,field_fixture,run_script
from test_immersive import state


async def negotiate(page,controls):
    view=await state(page)
    assert view["mode"]=="way_altar" and "waits for consent" in view["body"],view
    await controls.select("Read the compact")
    await controls.select("Set your seal and lodge the charge")
    assert "21590 J" in (await state(page))["body"]
    await controls.select("Release the compact")
    assert "Pledge returned 21590 J" in (await state(page))["body"]
    await controls.back()
    for seat in (1,3):
        await controls.select(f"Move a counter to dish {seat}")
        await controls.select("Bronze bell")
    body=(await state(page))["body"]
    assert "Dish 1 · Empty" in body and "Dish 3 · Bronze bell" in body,body
    return "the keeper returned 21,590 J and the same brass counter moved between two dishes"


async def run(args):
    with tempfile.TemporaryDirectory(prefix="zauberer-browser-compact-") as folder:
        profile=Path(folder);shutil.copytree(args.save,profile/"saves")
        script=profile/"compact.lua"
        for leg in ("paper","audience"):
            script.write_text(f'way_leg="{leg}"\n'+field_fixture("way_journey.lua"),encoding="utf-8")
            run_script(None,args.dist,42,script,profile,"16000")
        async with async_playwright() as api:
            exe=os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
            browser=await api.chromium.launch(executable_path=exe,headless=True,args=[
                "--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage"])
            try:
                for mode in ("touch","xr"):
                    await play(browser,args.dist,profile/"saves",mode,negotiate)
            finally:
                await browser.close()


if __name__=="__main__":
    cli=argparse.ArgumentParser()
    for key in ("dist","save"):
        cli.add_argument("--"+key,type=lambda p:Path(p).resolve(),required=True)
    asyncio.run(run(cli.parse_args()))
