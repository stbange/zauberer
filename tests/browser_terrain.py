#!/usr/bin/env python3
"""Count actual landscape requests and recover a paid journey through an interrupted download."""
import argparse
import asyncio
from collections import Counter
import json
import os
from pathlib import Path
import shutil
import struct
import sys
import tempfile
from urllib.parse import urlsplit

from playwright.async_api import Error, async_playwright
from browser_game import boot
from test_casting import Controls, restore_checkpoint
from test_immersive import serve_package, state

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import field_fixture, fresh_bench, run_script
from profile_sites import export


DRAWN_MESHES = """
window.drawnIndexCounts=new Set();
const draw=WebGL2RenderingContext.prototype.drawElementsInstanced;
WebGL2RenderingContext.prototype.drawElementsInstanced=function(mode,count,...rest) {
    if(mode===this.TRIANGLES)window.drawnIndexCounts.add(count);
    return draw.call(this,mode,count,...rest);
};
"""


async def visibly_drawn(page, dist, model):
    raw=(dist / "game/assets/realms/visual" / model).read_bytes()
    size,=struct.unpack_from("<I",raw,12)
    gltf=json.loads(raw[20:20+size])
    indices=gltf["meshes"][0]["primitives"][0]["indices"]
    count=gltf["accessors"][indices]["count"]
    await page.wait_for_function("count=>{if(window.virtualXR?.ready)virtualXR.tick(1);return drawnIndexCounts.has(count)}",
                                 arg=count,timeout=18000)


def prepare_bank(package, root):
    trial=root / "valley"
    shutil.copytree(fresh_bench(None,package,42,root),trial / "saves")
    script=trial / "bank.lua"
    script.write_text('site_name="valley"\n'+field_fixture("profile_sites.lua"),encoding="utf-8")
    run_script(None,package,42,script,trial,"6000")
    export(trial,"bank",root)
    return root / "bank/saves"


def prepare_rescue(package, root):
    mage = root / "rescue"
    mage.mkdir()
    script = mage / "rescue.lua"
    source = (ROOT / "game/tests/playtest.lua").read_text(encoding="utf-8")
    for leg in ("lower", "home"):
        script.write_text(f'test_vow="rescue"\ntest_rescue_leg="{leg}"\n' + source, encoding="utf-8")
        run_script(None, package, 7201, script, mage, "39000")
        shutil.copytree(mage / "saves", root / leg)


async def until(page, expression):
    await page.wait_for_function("() => {if(window.virtualXR?.ready)virtualXR.tick(1);const s=JSON.parse(Module.UTF8ToString(Module._za_snapshot()));return " +
                                 expression + "}", timeout=45000)
    return await state(page)


async def road(browser, dist, bank, trial):
    streaming = trial != "eager"
    xr = trial == "controller"
    phone=not xr and browser.browser_type.name!="firefox"
    context = await browser.new_context(is_mobile=phone, has_touch=phone, device_scale_factor=3 if phone else 1,
                                        viewport={"width":390 if phone else 960,"height":844 if phone else 600})
    release = asyncio.Event()
    try:
        await context.add_init_script(DRAWN_MESHES)
        if xr:
            await context.add_init_script("window.__xrProfile={overlay:false,floor:true};\n" +
                                          Path(__file__).with_name("virtual_xr.js").read_text())
        url = await serve_package(context, dist)
        page = await context.new_page()
        calls = Counter()
        land = "frontier-land.glb"
        if not streaming:
            manifest = json.loads((dist / "manifest.json").read_text())
            manifest.pop("realm_models")
            await page.route("**/manifest.json", lambda route: route.fulfill(json=manifest))

        async def mesh(route):
            name = Path(urlsplit(route.request.url).path).name
            calls[name] += 1
            if streaming and name == land and calls[name] == 1:
                await release.wait()
                if trial == "reload":
                    try:
                        await route.abort()
                    except Error:
                        pass  # The first document already released its request.
                else:
                    await route.fulfill(status=503, body="Temporarily unavailable")
            elif trial=="retry" and name == land and calls[name] == 2:
                await route.fulfill(body=b"Incomplete mesh", content_type="model/gltf-binary")
            else:
                await route.fallback()

        await page.route("**/assets/realms/visual/*.glb", mesh)
        await restore_checkpoint(page,url,bank)
        if streaming:
            assert not calls, calls
        else:
            assert calls[land] and calls["heaven-land.glb"]
        before = await state(page)
        if phone:
            await page.locator("#touch-use").tap()
        else:
            await page.locator("#field-choices button").first.click()
        if xr:
            await page.locator("#vr").click()
            await page.wait_for_function("() => virtualXR.ready")
        controls = Controls(page,"xr" if xr else "touch" if phone else "mouse")
        await controls.select("The mill road milestones")
        route = next(option for option in (await state(page))["options"] if "The Cinder Tollhouse" in option)
        await controls.select(route)
        if streaming:
            pending = await until(page, "s.mode==='terrain' && !s.terrain.failed")
            assert pending["revision"] > before["revision"] and not pending["options"] and "frontier-land" in pending["terrain"]["names"]
            await page.keyboard.press("ArrowUp");await page.keyboard.press("j")
            await page.evaluate("() => new Promise(resolve=>{let n=0;function step(){if(++n===8)resolve();else requestAnimationFrame(step)}step()})")
            assert (await state(page)) == pending
            if trial=="reload":
                await boot(page,url)
                release.set()
            else:
                release.set()
                await until(page, "s.terrain?.failed===true")
                await controls.select("Try again")
                if trial=="retry":
                    damaged = await until(page, "s.terrain?.invalid==='frontier-land' && s.terrain.failed")
                    assert damaged["revision"] == pending["revision"] and damaged["status"] == pending["status"]
                    await controls.select("Try again")
        arrival = await until(page, "s.mode==='walk' && s.place==='The Cinder Tollhouse'")
        await visibly_drawn(page,dist,land)
        if xr:
            eyes=await page.evaluate("() => {virtualXR.tick(2);return virtualXR.pixels()}")
            assert min(eyes["range"])>10 and eyes["differentPixels"]>100, eyes
            await page.evaluate("() => virtualXR.end()")
            await page.locator("#journal").click()
        elif phone:
            await page.locator("#journal").tap()
        else:
            await page.locator("#journal").click()
        account = (await state(page))["body"]
        assert "Waterskin 200 g" in account and "Distance covered" in account, account
        if streaming:
            assert calls[land] == (3 if trial=="retry" else 2),calls
            if trial!="reload":
                assert max(n for name,n in calls.items() if name!=land) == 1
            assert "hell-land.glb" not in calls and "heaven-land.glb" not in calls
        return {"place":arrival["place"],"status":arrival["status"],"revision":arrival["revision"],"journal":account}, sorted(calls)
    finally:
        release.set()
        await context.close()


async def rescued(browser, dist, saves, expected, companion_only):
    context = await browser.new_context(viewport={"width":960,"height":600})
    try:
        await context.add_init_script(DRAWN_MESHES)
        url=await serve_package(context,dist)
        page=await context.new_page()
        calls=[]
        async def count(route):
            calls.append(Path(urlsplit(route.request.url).path).name)
            await route.fallback()
        await page.route("**/assets/realms/visual/*.glb",count)
        await restore_checkpoint(page,url,saves)
        arrival=await until(page,"s.mode==='walk' && s.alive")
        if companion_only:
            assert len(calls)==1 and calls[0].startswith("traveller-") and arrival["place"]=="The tower", (calls,arrival)
        else:
            assert expected in calls and len([n for n in calls if n.startswith("traveller-")])==4, calls
            assert len(calls)==len(set(calls)) and "hell-circle-2.glb" not in calls
            assert arrival["place"]=="Third circle · The House of Names",arrival
            await visibly_drawn(page,dist,expected)
        return calls
    finally:
        await context.close()


async def run(dist, sites, out, browser_name, headed):
    manifest=json.loads((dist / "manifest.json").read_text())
    deferred=sum((dist / p).stat().st_size for p in manifest["realm_models"])
    total=sum((dist / p).stat().st_size for p in manifest["files"])
    with tempfile.TemporaryDirectory(prefix="zauberer-streamed-land-") as folder:
        root=Path(folder)
        bank=sites / "bank/saves" if sites else prepare_bank(dist,root)
        prepare_rescue(dist,root)
        async with async_playwright() as api:
            options={"headless":not headed}
            if browser_name=="chromium":
                options.update(executable_path=os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome"),
                    args=["--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage"])
            elif browser_name=="firefox":
                options["firefox_user_prefs"]={"webgl.force-enabled":True}
            kind=getattr(api,browser_name)

            async def run_case(test,*args):
                # Keep reloads in the same browser within a case. Independent cases start with a fresh GPU process.
                browser=await kind.launch(**options)
                try:
                    return browser.version,await test(browser,dist,*args)
                finally:
                    await browser.close()

            trials=["retry","reload"]
            if browser_name=="chromium":trials.append("controller")
            version,(eager,_)=await run_case(road,bank,"eager")
            for trial in trials:
                _,(actual,requested)=await run_case(road,bank,trial)
                assert eager==actual,(trial,eager,actual)
            _,lower=await run_case(rescued,root / "lower","hell-circle-3.glb",False)
            _,home=await run_case(rescued,root / "home",None,True)
    result={"browser":browser_name,"version":version,"trials":trials,"loose_bytes":total,"deferred_bytes":deferred,"opening_bytes":total-deferred,
            "deferred_meshes":len(manifest["realm_models"]),"frontier_requests":requested,
            "deepest_requests":sorted(lower),"home_requests":home,"arrival":actual}
    if out:
        out.parent.mkdir(parents=True,exist_ok=True);out.write_text(json.dumps(result,indent=2,sort_keys=True)+"\n")
    print(f"Tower opened before {len(manifest['realm_models'])} meshes ({deferred:,} bytes). "
          f"{browser_name} recovered the same paid journey through {', '.join(trials)}. "
          f"Resuming the rescued family at home needed only {home[0]}.",flush=True)


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    for key in ("dist","sites","out"):
        parser.add_argument("--"+key,type=lambda p:Path(p).resolve(),required=key=="dist")
    parser.add_argument("--browser",dest="browser_name",default="chromium",choices=["chromium","firefox","webkit"])
    parser.add_argument("--headed",action="store_true")
    asyncio.run(run(**vars(parser.parse_args())))
