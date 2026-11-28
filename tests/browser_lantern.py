#!/usr/bin/env python3
"""Read, assemble, uncover and measure the optional lamp in a real WebGL scene."""
import argparse
import asyncio
import base64
import os
from pathlib import Path
import re
import shutil
import tempfile
from playwright.async_api import async_playwright
from browser_monochord import field_fixture, run_script
from test_casting import Controls, restore_checkpoint
from test_immersive import serve_package, state


async def scene(page):
    await page.evaluate("() => new Promise(ok=>requestAnimationFrame(()=>requestAnimationFrame(ok)))")
    return await page.screenshot(style="#overlay{visibility:hidden!important}")


async def compare(page, captures):
    encoded = [base64.b64encode(png).decode() for png in captures]
    return await page.evaluate("""async frames=>{
        const pixels=[];let width=0;
        for(const text of frames){
            const raw=Uint8Array.from(atob(text),c=>c.charCodeAt(0));
            const img=await createImageBitmap(new Blob([raw],{type:"image/png"}));
            const c=document.createElement("canvas");width=c.width=img.width;c.height=img.height;
            const ctx=c.getContext("2d");ctx.drawImage(img,0,0);
            pixels.push(ctx.getImageData(0,0,c.width,c.height).data);img.close();
        }
        let agreeing=0,blue=0,lensPixels=0,lensX=0;
        for(let i=0;i<pixels[0].length;i+=4){
            const b=Math.min(pixels[0][i+2],pixels[2][i+2])-pixels[1][i+2];
            if(b>8){agreeing++;blue+=b;}
            if(b>65 && Math.min(pixels[0][i],pixels[0][i+1],pixels[0][i+2])>190){
                lensPixels++;lensX+=(i/4)%width;
            }
        }
        return {pixels:agreeing,meanBrightening:blue/Math.max(1,agreeing),
            lensPixels,lensX:lensX/(width*Math.max(1,lensPixels))};
    }""", encoded)


async def stereo_hand_motion(page):
    return await page.evaluate("""() => {
        const xr=virtualXR;
        function imageAt(x,y,z){
            xr.moveLeftGrip(x,y,z);xr.tick(4);return xr.readEyes();
        }
        const hidden=imageAt(-.38,1.22,.20), left=imageAt(-.22,1.38,-.60), right=imageAt(.22,1.38,-.60);
        const width=Math.sqrt(hidden.length/8);
        return [0,1].map(eye=>{
            function lens(frame,other){
                let count=0,sum=0;
                for(let y=0;y<width;y++)for(let x=0;x<width;x++){
                    const i=((2*y+eye)*width+x)*4;
                    if(Math.min(frame[i],frame[i+1],frame[i+2])>190 &&
                       frame[i+2]-Math.max(hidden[i+2],other[i+2])>65){count++;sum+=x;}
                }
                return {pixels:count,x:sum/Math.max(count,1)};
            }
            return {left:lens(left,right),right:lens(right,left)};
        });
    }""")


async def field_trial(browser, dist, save, mode, order, pictures):
    touch=mode=="touch"
    ctx=await browser.new_context(is_mobile=touch,has_touch=touch,device_scale_factor=3 if touch else 1,
        viewport={"width":390 if touch else 960,"height":844 if touch else 600})
    try:
        if not touch:
            floor="false" if mode=="xr-local" else "true"
            await ctx.add_init_script(f"window.__xrProfile={{overlay:false,floor:{floor}}};\n"+
                                      Path(__file__).with_name("virtual_xr.js").read_text())
        page=await ctx.new_page()
        await restore_checkpoint(page,await serve_package(ctx,dist),save)
        if touch:
            await page.locator("#journal").tap()
        else:
            await page.locator("#vr").click()
            await page.wait_for_function("() => virtualXR.ready")
            await page.evaluate("() => {virtualXR.tick(2);virtualXR.squeeze('right')}")
            assert (await state(page))["mode"]=="walk"
            await page.evaluate("() => {virtualXR.nodHead(-38);virtualXR.tick(2);virtualXR.squeeze('left');virtualXR.tick(2)}")
        controls=Controls(page,"touch" if touch else "xr")
        assert (await state(page))["mode"]=="journal"
        await controls.select("Lantern in hand")
        assert "360 / 360 J · 60.0 V" in (await state(page))["body"]
        await controls.select("Aim a spell at the lamp")
        sight=(await state(page))["body"]
        assert "in sight" in sight,sight
        if not touch:
            near=float(re.search(r"Brass lamp · ([0-9.]+) m",sight)[1])
            await page.evaluate("() => {virtualXR.moveLeftGrip(-.38,1.22,.20);virtualXR.tick(3)}")
            away=(await state(page))["body"]
            assert "outside your view" in away,away
            await page.evaluate("() => {virtualXR.moveLeftGrip(-.22,1.38,-.60);virtualXR.tick(3)}")
            presented=(await state(page))["body"]
            far=float(re.search(r"Brass lamp · ([0-9.]+) m",presented)[1])
            assert "in sight" in presented and far-near>=.3,(near,presented)
            await page.evaluate("() => {virtualXR.nodHead(55);virtualXR.tick(3)}")
            redirected=(await state(page))["body"]
            assert "outside your view" in redirected,redirected
            await page.evaluate("() => {virtualXR.nodHead(-38);virtualXR.tick(3)}")
        for kind,component in order:
            await controls.select(kind);await controls.select(component)
        await controls.select("Release the spell");await controls.back()
        meter=(await state(page))["body"]
        assert "180 lm" in meter and "180 / 360 J · 42.4 V" in meter,meter
        if touch:
            lit=await scene(page)
        await controls.select("Open or close the metal shutter")
        assert "0 lm" in (await state(page))["body"]
        if touch:
            covered=await scene(page)
        await controls.select("Open or close the metal shutter")
        if touch:
            open_again=await scene(page);light=await compare(page,[lit,covered,open_again])
            assert light["pixels"]>600 and light["lensPixels"]>250 and .5<light["lensX"]<.87,light
            if pictures:
                for name,frame in (("lit",lit),("shut",covered)):
                    (pictures/f"carried-lamp-{name}.png").write_bytes(frame)
            await controls.back()
            note=(await state(page))["body"]
            assert "Tower stair" in note and "360 J → 180 J" in note,note
            print(f"Touch · {light['pixels']} stair pixels brightened · lens at {light['lensX']:.1%} of portrait width",flush=True)
        else:
            await page.evaluate("() => virtualXR.tick(3)")
            stereo=await page.evaluate("() => virtualXR.pixels()")
            assert min(stereo["range"])>20 and stereo["differentPixels"]>stereo["area"]*.005,stereo
            await controls.back()
            note=(await state(page))["body"]
            assert "Tower stair" in note and "0.83 m" in note and "360 J → 180 J" in note,note
            await controls.back()
            assert (await state(page))["mode"]=="walk"
            tracked=await stereo_hand_motion(page)
            for eye in tracked:
                assert min(eye["left"]["pixels"],eye["right"]["pixels"])>20 and eye["right"]["x"]-eye["left"]["x"]>40,tracked
            await page.evaluate("() => {virtualXR.rightOnly(true);virtualXR.tick(3);virtualXR.squeeze('right');virtualXR.tick(3)}")
            await controls.select("Lantern in hand")
            assert "180 / 360 J" in (await state(page))["body"]
            await controls.select("Aim a spell at the lamp")
            assert "in sight" in (await state(page))["body"]
            await page.evaluate("() => virtualXR.end()")
            travel=[round(eye["right"]["x"]-eye["left"]["x"]) for eye in tracked]
            print(f"{mode} · handle {near:.1f} to {far:.1f} m · lamp crossed {travel} pixels in the two eyes. "
                  "Right-only grip reopened the measured trial.",flush=True)
    finally:
        await ctx.close()


async def run(args):
    async with async_playwright() as api:
        exe=os.environ.get("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
        browser=await api.chromium.launch(executable_path=exe,headless=True,args=[
            "--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage"])
        try:
            ctx=await browser.new_context(viewport={"width":880,"height":560})
            url=await serve_package(ctx,args.dist.resolve()) if args.dist else args.url
            page=await ctx.new_page()
            await restore_checkpoint(page,url,args.save.resolve(),"Inspect the worktable")
            controls=Controls(page,"mouse")
            await controls.inspect()
            await controls.select("The brass reading lamp")
            await controls.select("The lamplighter’s slip")
            marks=re.search(r"My marks read (.*?)\. Loose moonmica", (await state(page))["body"])[1]
            order=[pair.split(" · ") for pair in marks.split(" / ")]
            assert len(order)==4
            await controls.back();await controls.select("Lift a moonmica flake from the tray")
            await controls.select("Aim a spell at the lamp")
            for kind,component in order:
                await controls.select(kind);await controls.select(component)
            await controls.select("Release the spell");await controls.back()
            meter=(await state(page))["body"]
            assert "180 lm" in meter and "14.32 lx" in meter, meter
            lit=await scene(page)
            await controls.select("Open or close the metal shutter")
            assert "0.00 lx" in (await state(page))["body"]
            covered=await scene(page)
            await controls.select("Open or close the metal shutter")
            open_again=await scene(page)
            reading=await compare(page,[lit,covered,open_again])
            assert reading["pixels"]>600, reading
            if args.screenshots:
                args.screenshots.mkdir(parents=True,exist_ok=True)
                for name,data in (("lit",lit),("covered",covered)):
                    (args.screenshots/f"reading-lamp-{name}.png").write_bytes(data)
            print(f"WebGL2 · 180 lm and 14.32 lx · {reading['pixels']} pixels visibly brightened with the shutter open",flush=True)
            await ctx.close()
            if args.dist:
                with tempfile.TemporaryDirectory(prefix="zauberer-belt-cell-") as name:
                    profile=Path(name);saves=profile/"saves";shutil.copytree(args.save,saves)
                    script=profile/"walk.lua"
                    script.write_text('field_lamp_leg="stair"\n'+field_fixture("field_lamp_journey.lua"),encoding="utf-8")
                    run_script(None,args.dist.resolve(),42,script,profile,"4500")
                    start=profile/"midway";start.mkdir()
                    for slot in ("living_a","living_b"):
                        shutil.copyfile(saves/"field_lamp_unlit.engb",start/(slot+".engb"))
                    for mode in ("touch","xr","xr-local"):
                        await field_trial(browser,args.dist.resolve(),start,mode,order,args.screenshots)
        finally:
            await browser.close()


if __name__=="__main__":
    p=argparse.ArgumentParser()
    source=p.add_mutually_exclusive_group(required=True)
    source.add_argument("--dist",type=Path);source.add_argument("--url")
    p.add_argument("--save",type=Path,required=True)
    p.add_argument("--screenshots",type=Path)
    asyncio.run(run(p.parse_args()))
