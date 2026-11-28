#!/usr/bin/env python3
"""Sleep through an unheated winter morning and verify durable death in a real browser."""
import argparse
import asyncio
import os
from pathlib import Path
import shutil

from playwright.async_api import async_playwright
from browser_game import boot
from test_immersive import serve_package, state
from test_casting import restore_checkpoint


async def exercise(args):
    async with async_playwright() as api:
        exe=os.environ.get("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
        browser=await api.chromium.launch(executable_path=exe,headless=True,args=[
            "--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage"])
        ctx=await browser.new_context(viewport={"width":960,"height":600})
        try:
            url=await serve_package(ctx,args.dist.resolve()) if args.dist else args.url
            page=await ctx.new_page()
            await restore_checkpoint(page,url,args.save,"Sit on the bed")
            await page.locator("#field-choices button").click()
            sleep=page.get_by_role("button",name="Sleep eight hours",exact=True)
            for _ in range(8):
                if (await state(page))["mode"]=="death":
                    break
                await sleep.click()
                await page.wait_for_function("""() => {
                    const mode=JSON.parse(Module.UTF8ToString(Module._za_snapshot())).mode;
                    return mode==="bed" || mode==="death";
                }""")
            assert (await state(page))["mode"]=="death"
            markers=await page.evaluate("() => Object.keys(JSON.parse(localStorage.getItem('zauberer.ended')))")
            assert len(markers)==1 and markers[0].startswith("ended_")
            await page.close()
            page=await ctx.new_page();await boot(page,url)
            assert (await state(page))["mode"]=="death"
            await page.get_by_role("button",name="Begin as another mage").click()
            assert not (await state(page))["alive"]
            await page.locator("#field-choices button").click()
            for _ in range(3):
                await page.locator("#choices button").first.click()
            assert (await state(page))["alive"]
            await page.close()
            page=await ctx.new_page();await boot(page,url)
            assert (await state(page))["alive"] and (await state(page))["mode"]=="walk"
            assert await page.evaluate("() => Object.keys(JSON.parse(localStorage.getItem('zauberer.ended'))).length")==1
            print("Death survived a new tab, the next mage survived restarting, and the old terminal record persisted.")
        finally:
            await ctx.close();await browser.close()


if __name__=="__main__":
    p=argparse.ArgumentParser()
    group=p.add_mutually_exclusive_group(required=True)
    group.add_argument("--dist",type=Path);group.add_argument("--url")
    p.add_argument("--save",type=Path,required=True)
    asyncio.run(exercise(p.parse_args()))
