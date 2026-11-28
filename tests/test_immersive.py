#!/usr/bin/env python3
"""Exercise the shipped WASM game against a simulated stereo headset using real WebGL2."""
import argparse
import asyncio
import hashlib
import json
import mimetypes
import os
import shutil
from pathlib import Path
from urllib.parse import unquote, urlsplit

from playwright.async_api import async_playwright


async def serve_package(context, package):
    root = "/zauberer/"
    async def fulfill(route):
        path = unquote(urlsplit(route.request.url).path)
        relative = path[len(root):] if path.startswith(root) else ""
        file = (package / (relative or "index.html")).resolve()
        if not file.is_relative_to(package) or not file.is_file():
            await route.fulfill(status=404,body="Absent test-package file")
            return
        content_type = "application/wasm" if file.suffix == ".wasm" else mimetypes.guess_type(file)[0]
        await route.fulfill(path=file,content_type=content_type or "application/octet-stream")
    # No network service or live GitHub credentials are required.
    await context.route("https://zauberer.test/zauberer/**",fulfill)
    return "https://zauberer.test/zauberer/"


async def state(page):
    return await page.evaluate("() => JSON.parse(Module.UTF8ToString(Module._za_snapshot()))")


async def select_first_option(page, overlay):
    before = await state(page)
    if overlay:
        button=page.locator("#choices button").first
        assert await button.inner_text() == before["options"][0]
        assert await button.evaluate("b => virtualXR.overlayClick(b)"), "DOM overlay consumed no beforexrselect"
    else:
        await page.evaluate("() => virtualXR.tick(2)")
        await page.evaluate("label => virtualXR.pointToLabel(label)",before["options"][0])
        await page.evaluate("() => virtualXR.tick(2)")
        await page.evaluate("() => virtualXR.select()")
    after = await state(page)
    assert after["mode"] != before["mode"], (before,after)
    return after


async def exercise(browser, dist, url, overlay, floor):
    context = await browser.new_context(viewport={"width":1000,"height":650})
    if dist:
        url=await serve_package(context,dist)
    profile={"overlay":overlay,"floor":floor}
    mock=Path(__file__).with_name("virtual_xr.js").read_text()
    await context.add_init_script("window.__xrProfile="+json.dumps(profile)+";\n"+mock)
    page=await context.new_page()
    failures=[]
    page.on("pageerror",lambda exc:failures.append(str(exc)))
    page.on("console",lambda msg:print("browser:",msg.text,flush=True) if msg.type == "error" else None)
    try:
        await page.goto(url,wait_until="domcontentloaded")
        await page.locator("#loading").wait_for(state="hidden",timeout=90000)
        await page.locator("#vr").click()
        await page.wait_for_function("() => virtualXR.ready",timeout=15000)
        await page.evaluate("() => virtualXR.tick(2)")
        first_pixels=await page.evaluate("() => virtualXR.pixels()")
        for span in first_pixels["range"]:
            assert span>20, f"Scene blank in an eye: {first_pixels}"
        assert first_pixels["differentPixels"]>first_pixels["area"]*.005, first_pixels
        await page.evaluate("() => {virtualXR.moveHead(.12);virtualXR.tick();}")
        moved_pixels=await page.evaluate("() => virtualXR.pixels()")
        assert all(a!=b for a,b in zip(first_pixels["hashes"],moved_pixels["hashes"])), "Head pose applied to neither eye"
        await page.evaluate("() => {virtualXR.moveHead(0);virtualXR.point(false);virtualXR.tick(2);virtualXR.select();}")
        assert (await state(page))["mode"]=="walk", "Controller selection ignored the target ray"
        await page.evaluate("() => {virtualXR.point(true);virtualXR.tick(2);virtualXR.select();}")
        assert (await state(page))["mode"]=="case", "XR controller did not open the keepsake case"
        await page.evaluate("() => virtualXR.tick(2)")
        panel_pixels = await page.evaluate("() => virtualXR.pixels()")
        if overlay:
            assert await page.locator("#folio").is_visible()
        else:
            for before, after in zip(first_pixels["panelBackgroundPixels"], panel_pixels["panelBackgroundPixels"]):
                assert after > before + first_pixels["area"] * .02, "XR reading surface invisible in an eye"
        first=await select_first_option(page,overlay)
        assert first["mode"]=="price",first
        second=await select_first_option(page,overlay)
        assert second["mode"]=="oath",second
        await page.evaluate("() => virtualXR.tick(2)")
        xr_info=await page.evaluate("() => virtualXR.info")
        assert xr_info["spaces"]==(["local-floor"] if floor else ["local-floor","local"]),xr_info
        assert xr_info["requests"][0]["overlayRoot"]=="overlay"
        await page.evaluate("() => virtualXR.end()")
        assert await page.evaluate("() => virtualXR.ended && virtualXR.info.pending === 0")
        assert (await state(page))["mode"]=="oath"
        await page.locator("#choices button").first.click()
        assert (await state(page))["alive"],"Flat controls could not finish the vow after session end"
        assert not failures,failures
        return {"profile":profile,"device":"deterministic virtual headset","framebuffer":"real WebGL2",
                "runtime":"shipped C/Lua WASM","xr":xr_info,"initialStereo":first_pixels,
                "movedStereo":moved_pixels,"caseStereo":panel_pixels,
                "restored":"oath to living campaign via flat button"}
    except Exception:
        print("XR profile:",profile,"page errors:",failures,flush=True)
        if await page.locator("#loading").is_visible():
            print("Load state:",await page.locator("#loading").inner_text(),flush=True)
        raise
    finally:
        await context.close()


async def run(args):
    reports=[]
    async with async_playwright() as api:
        executable=os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
        browser=await api.chromium.launch(executable_path=executable,headless=True,args=[
            "--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader",
            "--disable-dev-shm-usage","--autoplay-policy=no-user-gesture-required"
        ])
        try:
            for name,overlay,floor in [("floor-dom",True,True),("floor-panel",False,True),
                                       ("local-dom",True,False),("local-panel",False,False)]:
                if args.profile and name not in args.profile:
                    continue
                profile=await exercise(browser,args.dist,args.url,overlay,floor)
                print(json.dumps(profile),flush=True);reports.append(profile)
            result={"chromium":browser.version,"profiles":reports}
            if args.dist:
                result["wasmSha256"]=hashlib.sha256((args.dist/"zauberer.wasm").read_bytes()).hexdigest()
            if args.report:
                args.report.write_text(json.dumps(result,indent=2)+"\n")
        finally:
            await browser.close()


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    location=parser.add_mutually_exclusive_group(required=True)
    location.add_argument("--dist",type=lambda p:Path(p).resolve())
    location.add_argument("--url")
    parser.add_argument("--report",type=Path)
    parser.add_argument("--profile",action="append",
                        choices=["floor-dom","floor-panel","local-dom","local-panel"])
    asyncio.run(run(parser.parse_args()))
