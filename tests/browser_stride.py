#!/usr/bin/env python3
"""Walk continuously with a simulated headset and verify distance and saved position."""
import argparse
import asyncio
import base64
import json
import math
import os
from pathlib import Path
import shutil
import tempfile

from playwright.async_api import async_playwright
from browser_monochord import field_fixture, run_script
from browser_terrain import prepare_bank
from playtest import saved_record
from test_casting import restore_checkpoint
from test_immersive import serve_package, state

def exercise_wasm(dist, directory, stage):
    script=directory/"floor.lua"
    script.write_text(f'stride_stage="{stage}"\n'+field_fixture("stride_journey.lua"), encoding="utf-8")
    run_script(None,dist,42,script,directory,"4500")
    return saved_record(directory/"saves","stride_pose")


async def saved_pose(page, dist, folder):
    folder.mkdir()
    saves=folder/"saves";saves.mkdir()
    data=await page.evaluate("""() => {
        Module._za_checkpoint();
        const result={};
        for(const key of ["living_a","living_b"]){
            const name=key+".engb",path="/profile/saves/"+name;
            if(!Module.FS.analyzePath(path).exists)continue;
            const bytes=Module.FS.readFile(path);
            result[name]=btoa(Array.from(bytes,n=>String.fromCharCode(n)).join(""));
        }
        return result;
    }""")
    for name,encoded in data.items():
        (saves/name).write_bytes(base64.b64decode(encoded))
    return exercise_wasm(dist,folder,"read")


async def trial(browser, dist, profile, start, floor, site):
    ctx=await browser.new_context(viewport={"width":960,"height":600})
    try:
        config={"overlay":False,"floor":floor,"height":1.22 if floor else 1.62}
        await ctx.add_init_script("window.__xrProfile="+json.dumps(config)+";\n"+Path(__file__).with_name("virtual_xr.js").read_text())
        url=await serve_package(ctx,dist)
        page=await ctx.new_page()
        await restore_checkpoint(page,url,profile/"saves")
        await page.locator("#vr").click()
        await page.wait_for_function("() => virtualXR.ready")
        if not floor:
            await page.evaluate("() => virtualXR.rightOnly(true)")
        side = "left" if floor else "right"
        base=profile/("floor" if floor else "local");base.mkdir()

        async def walk(y, ticks):
            await page.evaluate("""([side,y,ticks]) => {
                const xr=virtualXR;
                const stick=side==="left"?xr.leftStick:xr.rightStick;
                stick(0,y);xr.tick(ticks);stick(0,0);xr.tick(2);
            }""",[side,y,ticks])

        await walk(-.15,5)
        unchanged=await saved_pose(page,dist,base/"dead-zone")
        assert unchanged==start,(unchanged,start)
        await walk(-1,7)
        first=await saved_pose(page,dist,base/"first")
        step=math.hypot(first["x"]-start["x"],first["z"]-start["z"])
        assert .05<step<.22,(start,first)
        await walk(-1,55)
        moved=await saved_pose(page,dist,base/"moved")
        horizontal=math.hypot(start["x"]-moved["x"],start["z"]-moved["z"])
        drop=start["y"]-moved["y"]
        assert .48<horizontal<1.45,(start,moved)
        if site=="stair":
            assert drop>.12,(start,moved)
        elif site=="frontier":
            assert drop<-.015,(start,moved)

        cost=moved["seconds"]-start["seconds"]
        rate=4 if site in ("yard","frontier") else 1
        assert abs(cost-math.hypot(horizontal,drop)*rate)<.1,(start,moved)
        await page.evaluate("""side => {
            const xr=virtualXR;xr.squeeze(side);xr.tick(2);
        }""",side)
        assert (await state(page))["mode"]=="journal"
        await walk(-1,12)
        paused=await saved_pose(page,dist,base/"paused")
        assert paused==moved,(paused,moved)
        await page.evaluate("() => virtualXR.end()")
        await page.reload()
        await page.wait_for_function("() => window.Module && Module._za_snapshot && document.querySelector('#loading').hidden")
        resumed=await saved_pose(page,dist,base/"resumed")
        assert (resumed["x"],resumed["z"],resumed["seconds"])==(moved["x"],moved["z"],moved["seconds"]),(resumed,moved)
        return {"site":site,"reference_space":"local-floor" if floor else "local",
                "metres":round(horizontal,3),"drop_m":round(drop,3),"seconds":round(cost,3)}
    finally:
        await ctx.close()


async def run(args):
    with tempfile.TemporaryDirectory(prefix="zauberer-headset-step-") as tmp:
        root=Path(tmp)
        async with async_playwright() as api:
            executable=os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
            browser=await api.chromium.launch(executable_path=executable,headless=True,args=[
                "--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage"])
            try:
                results=[]
                for site in ("tower","yard","stair","frontier"):
                    profile=root/site
                    origin=prepare_bank(args.dist,root) if site=="frontier" else args.save
                    shutil.copytree(origin,profile/"saves")
                    start=exercise_wasm(args.dist,profile,site)
                    for floor in ((True,False) if site=="tower" else (True,)):
                        result=await trial(browser,args.dist,profile,start,floor,site)
                        results.append(result);print(result,flush=True)
            finally:
                await browser.close()
        if args.out:
            args.out.parent.mkdir(exist_ok=True,parents=True)
            args.out.write_text(json.dumps(results,indent=2)+"\n",encoding="utf-8")


if __name__=="__main__":
    cli=argparse.ArgumentParser()
    for key in ("dist","save"):
        cli.add_argument("--"+key,type=lambda p:Path(p).resolve(),required=True)
    cli.add_argument("--out",type=Path)
    asyncio.run(run(cli.parse_args()))
