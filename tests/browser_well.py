#!/usr/bin/env python3
"""Operate the windlass from the lower landing through touch and controller UI."""
import argparse
import asyncio
import os
from pathlib import Path
import shutil
import tempfile

from playwright.async_api import async_playwright
from browser_monochord import play,field_fixture,run_script
from test_immersive import state


async def wind(page,controls):
    assert (await state(page))["mode"]=="well_hoist"
    await controls.select("Dip the bucket into the cistern")
    assert "17.77 N" in (await state(page))["body"]
    await controls.select("Reeve two supporting falls")
    assert "8.89 N" in (await state(page))["body"]
    await controls.select("Haul two metres of line and set the pawl")
    text=(await state(page))["body"]
    assert "Lift 1.0 m" in text and "Input work 17.77 J" in text,text
    await controls.select("Pay out two metres of line")
    assert "Lift 0.0 m" in (await state(page))["body"]
    return "the second fall halves the pull and raises the loaded bucket one metre"


async def run(args):
    with tempfile.TemporaryDirectory(prefix="zauberer-windlass-") as folder:
        profile=Path(folder);shutil.copytree(args.save,profile/"saves")
        script=profile/"find.lua"
        for leg in ("descend","find_windlass"):
            script.write_text(f'stair_leg="{leg}"\n'+field_fixture("stair_journey.lua"),encoding="utf-8")
            run_script(None,args.dist,42,script,profile,"5000")
        async with async_playwright() as api:
            exe=os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
            browser=await api.chromium.launch(executable_path=exe,headless=True,args=[
                "--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage"])
            try:
                for mode in ("touch","xr"):
                    await play(browser,args.dist,profile/"saves",mode,wind)
            finally:
                await browser.close()


if __name__=="__main__":
    cli=argparse.ArgumentParser()
    for key in ("dist","save"):
        cli.add_argument("--"+key,type=lambda p:Path(p).resolve(),required=True)
    asyncio.run(run(cli.parse_args()))
