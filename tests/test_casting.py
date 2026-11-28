#!/usr/bin/env python3
"""Read both in-world sources and cast with desktop, mobile and immersive controls."""
import argparse
import asyncio
import base64
import os
from pathlib import Path
import re
import shutil

from playwright.async_api import async_playwright
from browser_game import boot
from test_immersive import serve_package, state


async def restore_checkpoint(page, url, save, target=None):
    await boot(page, url)
    files = {p.name: base64.b64encode(p.read_bytes()).decode() for p in save.glob("*.engb")}
    assert "living_a.engb" in files and "living_b.engb" in files
    await page.evaluate("""async files => {
        const fs=Module.FS;
        for(const [name,bytes] of Object.entries(files))
            fs.writeFile("/profile/saves/"+name,Uint8Array.from(atob(bytes), c=>c.charCodeAt(0)));
        await new Promise((resolve,reject)=>fs.syncfs(false,e=>e?reject(e):resolve()));
    }""", files)
    await boot(page, url)
    await page.wait_for_function("() => JSON.parse(Module.UTF8ToString(Module._za_snapshot())).mode !== 'terrain'")
    initial = await state(page)
    assert initial["alive"], initial
    if target is not None:
        assert initial["options"] == [target], initial


class Controls:
    def __init__(self, page, mode):
        self.page, self.mode = page, mode

    async def select(self, label):
        page, mode = self.page, self.mode
        before = await state(page)
        assert label in before["options"], (label, before)
        if mode == "xr":
            await page.evaluate("""label => {
                const xr=virtualXR;
                const tap=target=>{xr.pointToLabel(target);xr.tick(2);xr.select();xr.tick(2)};
                xr.tick(2);
                for(const direction of ["Next panel","Previous panel"]){
                    for(let n=0;n<64 && !xr.showsLabel(label) && xr.showsLabel(direction);n++)tap(direction);
                }
                tap(label);
            }""", label)
        elif mode == "keyboard":
            index = before["options"].index(label) + 1
            count = (index - before["focus"]) % len(before["options"])
            for _ in range(count):
                await page.keyboard.press("ArrowDown")
            assert (await state(page))["focus"] == index
            if count:
                in_view = await page.locator("#choices .active").evaluate("""button=>{
                    const item=button.getBoundingClientRect(), panel=document.querySelector("#folio").getBoundingClientRect();
                    return {top:item.top,bottom:item.bottom,panelTop:panel.top,panelBottom:panel.bottom};
                }""")
                assert in_view["panelTop"] <= in_view["top"] and in_view["bottom"] <= in_view["panelBottom"] + 1, (label, in_view)
            await page.keyboard.press("Enter")
        else:
            button = page.locator("#choices").get_by_role("button",name=label,exact=True)
            await (button.tap() if mode == "touch" else button.click())

    async def inspect(self):
        page = self.page
        if self.mode == "xr":
            await page.evaluate("() => {virtualXR.point(true);virtualXR.tick(2);virtualXR.select()}")
        elif self.mode == "keyboard":
            await page.keyboard.press("e")
        elif self.mode == "touch":
            await page.locator("#touch-use").tap()
        else:
            await page.locator("#field-choices button").click()
        assert (await state(page))["mode"] == "bench", await state(page)

    async def back(self):
        if self.mode == "xr":
            await self.page.evaluate("""() => {
                virtualXR.tick(2);virtualXR.pointToLabel("Back");virtualXR.tick(2);virtualXR.select();
            }""")
        elif self.mode == "keyboard":
            await self.page.keyboard.press("Escape")
        elif self.mode == "touch":
            await self.page.locator("#back").tap()
        else:
            await self.page.locator("#back").click()


async def tilt_touch(page, start, end):
    client = await page.context.new_cdp_session(page)
    try:
        width, height = page.viewport_size["width"], page.viewport_size["height"]
        x = round(width * .66)
        for step in range(5):
            y = round(height * (start + (end-start)*step/4))
            await client.send("Input.dispatchTouchEvent", {
                "type": "touchStart" if step == 0 else "touchMove",
                "touchPoints": [{"x": x, "y": y}]})
        await client.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
    finally:
        await client.detach()


async def exercise(browser, dist, remote, save, mode, screenshots):
    touch = mode in ("touch", "portrait")
    width, height = (390, 844) if mode == "portrait" else (844, 460) if touch else (1024, 670)
    context = await browser.new_context(is_mobile=touch,has_touch=touch,device_scale_factor=3 if touch else 1,
                                        viewport={"width":width,"height":height})
    if mode == "xr":
        mock = Path(__file__).with_name("virtual_xr.js").read_text()
        await context.add_init_script("window.__xrProfile={overlay:false,floor:true};\n" + mock)
    url = await serve_package(context,dist) if dist else remote
    page = await context.new_page()
    errors = []
    page.on("pageerror", lambda err:errors.append(str(err)))
    try:
        await restore_checkpoint(page,url,save,"Inspect the worktable")
        if mode == "xr":
            await page.locator("#vr").click()
            await page.wait_for_function("() => virtualXR.ready")
        controls = Controls(page,"touch" if touch else mode)
        if mode == "keyboard":
            for _ in range(4):
                await page.keyboard.press("PageUp")
        elif touch:
            await tilt_touch(page, .72, .14)
        await controls.inspect()
        order = []
        for source in ("Handwritten book","Engraved copper plate"):
            await controls.select(source)
            reading = (await state(page))["body"]
            order.extend(re.findall(r"(?m)^\d+\. ([^·\n]+) · (.+)$", reading))
            await controls.back()
            if (await state(page))["mode"] == "walk":
                await controls.inspect()
        assert len(order) == 4 and len({step[0] for step in order}) == 4, order
        first_reading = (await state(page))["body"]
        await controls.select("Compose a spell")
        async def assemble():
            clock = (await state(page))["status"]
            for kind, part in order:
                await controls.select(kind)
                alternatives = (await state(page))["options"]
                assert len(alternatives) == (2 if kind == "Ingredient" else 3)
                await controls.select(part)
            assert (await state(page))["status"] == clock

        await assemble()
        if mode == "xr":
            original = (await state(page))["body"]
            assert "in sight" in original, original
            await page.evaluate("() => {virtualXR.moveHead(-.60);virtualXR.turnHead(150);virtualXR.tick(2)}")
            away = (await state(page))["body"]
            assert re.search(r"Test vessel · ([0-9.]+) m", away)[1] != re.search(r"Test vessel · ([0-9.]+) m", original)[1]
        if mode != "mouse":
            away = await state(page)
            assert "outside your view" in away["body"], (mode, away)
            await controls.select("Release the spell")
            assert "ingredient is spent" in (await state(page))["notice"]
            if mode == "xr":
                await page.evaluate("() => {virtualXR.turnHead(0);virtualXR.moveHead(0);virtualXR.tick(2)}")
            else:
                await controls.back()
                await controls.back()
                if mode == "keyboard":
                    for _ in range(6):
                        await page.keyboard.press("PageDown")
                else:
                    await tilt_touch(page, .18, .59)
                    await tilt_touch(page, .18, .59)
                await controls.inspect()
                await controls.select("Compose a spell")
            await assemble()
        facing = await state(page)
        assert "in sight" in facing["body"], (mode, facing)
        await controls.select("Release the spell")
        assert "thermometer rises" in (await state(page))["notice"]
        await controls.back()
        after_reading = (await state(page))["body"]
        temp = lambda reading: float(re.search(r"([0-9.]+) °C",reading)[1])
        assert .8 < temp(after_reading)-temp(first_reading) < 1.1, (first_reading,after_reading)
        if mode == "xr":
            await controls.select("Distilling apparatus")
            await page.evaluate("""() => {
                virtualXR.tick(2);virtualXR.pointToLabel("Next panel");virtualXR.tick(2);virtualXR.select();
            }""")
            await controls.select("Read the still instruments")
            assert "Barometer" in (await state(page))["body"]
            for destination in ("alchemy", "bench", "walk"):
                await controls.back()
                assert (await state(page))["mode"] == destination
            await page.evaluate("() => {virtualXR.tick(2);virtualXR.squeeze('left');virtualXR.tick(2)}")
        elif mode == "keyboard":
            await page.keyboard.press("j")
        elif touch:
            await page.locator("#journal").tap()
        else:
            await page.locator("#journal").click()
        journal = await state(page)
        assert journal["mode"] == "journal" and "250 g at release · 20.00 → 20.96 °C · 1000.0 J" in journal["body"], journal
        sequence = " / ".join(f"{kind} · {part}" for kind, part in order)
        assert sequence in journal["body"], journal
        if screenshots and (mode == "mouse" or touch):
            screenshots.mkdir(parents=True,exist_ok=True)
            await page.screenshot(path=str(screenshots / f"{mode}-cast-receipt.png"))
        if mode == "xr":
            await page.evaluate("() => virtualXR.end()")
        if touch:
            await boot(page,url)
            await page.locator("#journal").tap()
            assert (await state(page))["body"] == journal["body"]
        assert not errors, errors
        print(f"{mode} · two clues, four component choices, 250 g vessel warmed to {temp(after_reading):.1f} °C",flush=True)
    finally:
        await context.close()


async def run(args):
    async with async_playwright() as api:
        exe = os.environ.get("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
        browser = await api.chromium.launch(executable_path=exe,headless=True,args=[
            "--no-sandbox","--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage"])
        try:
            for mode in args.modes:
                await exercise(browser,args.dist.resolve() if args.dist else None,args.url,args.save,mode,args.screenshots)
        finally:
            await browser.close()


if __name__ == "__main__":
    p=argparse.ArgumentParser()
    src=p.add_mutually_exclusive_group(required=True)
    src.add_argument("--dist",type=Path)
    src.add_argument("--url")
    p.add_argument("--save",required=True,type=Path)
    p.add_argument("--screenshots",type=Path)
    modes = ["mouse", "touch", "portrait", "keyboard", "xr"]
    p.add_argument("--modes",nargs="+",choices=modes,default=modes)
    asyncio.run(run(p.parse_args()))
