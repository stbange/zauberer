#!/usr/bin/env python3
"""Aim, cancel, complete and resume a headset step, using real stereo pixels and campaign saves."""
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

PREVIEW = """([handHeight,pitch]) => {
    const xr=virtualXR;
    xr.nodHead(-28);
    xr.pointFrom(0,handHeight,0,0,pitch);
    xr.rightStick(0,0);xr.tick(3);
    const before=xr.readEyes();
    xr.rightStick(0,-1);xr.leftStick(0,-1);xr.tick(3);
    const shown=xr.readEyes();
    xr.select();xr.leftStick(0,0);xr.rightStick(0,0);xr.tick(3);
    const after=xr.readEyes();
    const w=Math.sqrt(shown.length/8),counts=[0,0];
    for(let y=0;y<w;y++)for(let eye=0;eye<2;eye++)for(let x=0;x<w;x++){
        const i=((2*y+eye)*w+x)*4;
        if(shown[i+1]-Math.max(before[i+1],after[i+1])>35 && shown[i+1]-shown[i]>16)counts[eye]++;
    }
    return counts;
}"""


def exercise_wasm(dist, directory, stage):
    script=directory/"floor.lua"
    script.write_text(f'stride_stage="{stage}"\n'+field_fixture("stride_journey.lua"), encoding="utf-8")
    run_script(None,dist,42,script,directory,"4500")
    return saved_record(directory/"saves","stride_pose")


async def saved_pose(page, dist, folder):
    folder.mkdir()
    saves=folder/"saves";saves.mkdir()
    data=await page.evaluate("""() => {
        const result={};
        for(const key of ["living_a","living_b"]){
            const name=key+".engb",bytes=Module.FS.readFile("/profile/saves/"+name);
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
        ray=[1.25,-56] if site=="stair" else [1.5,-45]
        pixels=await page.evaluate(PREVIEW,ray)
        assert min(pixels)>30,pixels
        assert (await state(page))["mode"]=="walk"
        # Losing a tracked source while holding forward also cancels the pending movement.
        await page.evaluate("""() => {
            const x=virtualXR;x.rightStick(0,-1);x.tick(2);x.rightTracked(false);x.tick(2);
            x.rightStick(0,0);x.rightTracked(true);x.tick(2);
        }""")
        base=profile/("floor" if floor else "local");base.mkdir()
        cancelled=await saved_pose(page,dist,base/"cancelled")
        assert cancelled==start,(cancelled,start)
        await page.evaluate("""() => {
            const x=virtualXR;x.rightStick(0,-1);x.tick(3);x.rightStick(0,0);x.tick(3);
        }""")
        moved=await saved_pose(page,dist,base/"moved")
        horizontal=start["z"]-moved["z"]
        drop=start["y"]-moved["y"]
        assert abs(start["x"]-moved["x"])<.001,(start,moved)
        if site=="stair":
            assert .8<horizontal<1.7 and drop>.35,(start,moved)
        elif site=="frontier":
            assert drop<-.035 and abs(horizontal-drop-1.5)<.002,(start,moved)
        else:
            assert abs(horizontal-1.5)<.002 and abs(drop)<.001,(start,moved)
        metres=math.hypot(horizontal,drop)
        cost=moved["seconds"]-start["seconds"]
        rate=4 if site in ("yard","frontier") else 1
        assert abs(cost-metres*rate)<(.0005 if site=="frontier" else .01),(start,moved)
        if site=="tower":
            # The floor is clear beyond the keepsake case. The path to it passes through the wood.
            await page.evaluate("""() => {
                const x=virtualXR;x.pointFrom(0,1.5,0,90,-40);x.rightStick(0,-1);x.tick(3);x.rightStick(0,0);x.tick(2);
            }""")
        await page.evaluate("""([h,pitch,side]) => {
            const x=virtualXR;x.pointFrom(0,h,0,0,pitch);x.rightStick(0,-1);x.tick(2);x.squeeze(side);x.tick(2);
            x.rightStick(0,0);x.tick(2);
        }""",[*ray,"left" if floor else "right"])
        assert (await state(page))["mode"]=="journal"
        await page.evaluate("() => virtualXR.end()")
        await page.reload()
        await page.wait_for_function("() => window.Module && Module._za_snapshot && document.querySelector('#loading').hidden")
        resumed=await saved_pose(page,dist,base/"resumed")
        assert (resumed["x"],resumed["z"],resumed["seconds"])==(moved["x"],moved["z"],moved["seconds"]),(resumed,moved)
        return {"site":site,"reference_space":"local-floor" if floor else "local","ring_pixels":pixels,
                "metres":round(metres,3),"drop_m":round(drop,3),"seconds":round(cost,3)}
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
