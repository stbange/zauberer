#!/usr/bin/env python3
"""Read, assemble, uncover and measure the optional lamp in a real WebGL scene."""
import argparse
import asyncio
import base64
import os
from pathlib import Path
import re
import shutil
from playwright.async_api import async_playwright
from test_casting import Controls, restore_checkpoint
from test_immersive import serve_package, state


async def scene(page):
    await page.evaluate("() => new Promise(ok=>requestAnimationFrame(()=>requestAnimationFrame(ok)))")
    return await page.screenshot(style="#overlay{visibility:hidden!important}")


async def compare(page, captures):
    encoded = [base64.b64encode(png).decode() for png in captures]
    return await page.evaluate("""async frames=>{
        const pixels=[];
        for(const text of frames){
            const raw=Uint8Array.from(atob(text),c=>c.charCodeAt(0));
            const img=await createImageBitmap(new Blob([raw],{type:"image/png"}));
            const c=document.createElement("canvas");c.width=img.width;c.height=img.height;
            const ctx=c.getContext("2d");ctx.drawImage(img,0,0);
            pixels.push(ctx.getImageData(0,0,c.width,c.height).data);img.close();
        }
        let agreeing=0,blue=0;
        for(let i=0;i<pixels[0].length;i+=4){
            const b=Math.min(pixels[0][i+2],pixels[2][i+2])-pixels[1][i+2];
            if(b>8){agreeing++;blue+=b;}
        }
        return {pixels:agreeing,meanBrightening:blue/Math.max(1,agreeing)};
    }""", encoded)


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
            print(f"WebGL2 · 180 lm and 14.32 lx · {reading['pixels']} pixels visibly brightened with the shutter open")
        finally:
            await browser.close()


if __name__=="__main__":
    p=argparse.ArgumentParser()
    source=p.add_mutually_exclusive_group(required=True)
    source.add_argument("--dist",type=Path);source.add_argument("--url")
    p.add_argument("--save",type=Path,required=True)
    p.add_argument("--screenshots",type=Path)
    asyncio.run(run(p.parse_args()))
