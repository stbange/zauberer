#!/usr/bin/env python3
"""Use two genuinely learned terms across a long installed lexicon on each input surface."""
import argparse
import asyncio
import os
from pathlib import Path
import shutil
import tempfile

from playwright.async_api import async_playwright
from browser_monochord import field_fixture, run_script
from test_casting import Controls, restore_checkpoint
from test_immersive import serve_package, state


async def visit(browser, package, saves, mode):
    phone = mode == "touch"
    context = await browser.new_context(is_mobile=phone, has_touch=phone, device_scale_factor=3 if phone else 1,
        viewport={"width": 390 if phone else 960, "height": 844 if phone else 600})
    try:
        if mode == "xr":
            await context.add_init_script("window.__xrProfile={overlay:false,floor:true};\n" +
                                          Path(__file__).with_name("virtual_xr.js").read_text())
        page = await context.new_page()
        errors = []
        page.on("pageerror", lambda error: errors.append(str(error)))
        url = await serve_package(context, package)
        await restore_checkpoint(page, url, saves)
        if phone:
            await page.locator("#touch-use").tap()
        elif mode == "keyboard":
            await page.keyboard.press("e")
        else:
            await page.locator("#field-choices button").first.click()
        if mode == "xr":
            await page.locator("#vr").click()
            await page.wait_for_function("() => virtualXR.ready")
        controls = Controls(page, mode)
        await controls.select("The glasswright’s polarimeter")
        if phone:
            assert await page.locator("#folio").evaluate("e=>e.getBoundingClientRect().top>innerHeight*.60")
        await controls.select("Aim a spell at the divided glass")
        before = await state(page)
        assert "Clear spar shaving / Slanting rain" in before["body"]
        await controls.select("Gesture")
        await controls.select("Cross the palms")
        await controls.select("Word")
        options = (await state(page))["options"]
        index = options.index("Unweave") + 1
        assert index == 58 and len(set(options)) == len(options) == 60
        await controls.select("Unweave")
        assert (await state(page))["status"] == before["status"]
        await controls.select("Release the spell")
        assert "plane of polarization" in (await state(page))["notice"]
        await controls.back()
        await controls.select("Turn the analyser ring")
        await controls.select("135°")
        assert "Clear glass 25.0 lx · Maker’s inset 0.0 lx" in (await state(page))["body"]
        await controls.back()
        await controls.select("Trace the dark device on paper")
        assert "three-point crown" in (await state(page))["body"]
        if mode == "xr":
            await page.evaluate("() => virtualXR.end()")
        assert not errors, errors
        print(f"{mode} · retained two prepared parts, selected word {index} and recovered the crown at 135°", flush=True)
    finally:
        await context.close()


async def run(dist, save, modes):
    with tempfile.TemporaryDirectory(prefix="zauberer-glasswright-browser-") as folder:
        root = Path(folder)
        package = root / "zauberer"
        shutil.copytree(dist, package)
        # An ordinary installed Lua pack puts a large learned vocabulary before the glassmaker's entries.
        rules = package / "game/packs/lamplighter/rules.lua"
        with rules.open("a", encoding="utf-8") as file:
            file.write("""
local archive={}
for i=1,54 do
    local key="archive_word_"..i
    archive[i]=key;Words["part."..key]="Archive word "..i
end
Packs.register({id="archivist_test",design=function()return {}end,
    component=function(s,class)
        if class=="word" and s.packs.glasswright.leaf then return archive end
    end})
""")
        profile = root / "mage"
        shutil.copytree(save, profile / "saves")
        trial = profile / "learn.lua"
        trial.write_text('glass_leg="learn"\n' + field_fixture("glass_journey.lua"), encoding="utf-8")
        run_script(None, package, 42, trial, profile, "10000")
        async with async_playwright() as api:
            exe = os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
            browser = await api.chromium.launch(executable_path=exe, headless=True, args=[
                "--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--disable-dev-shm-usage"])
            try:
                for mode in modes:
                    await visit(browser, package, profile / "saves", mode)
            finally:
                await browser.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    for key in ("dist", "save"):
        parser.add_argument("--" + key, type=lambda p: Path(p).resolve(), required=True)
    parser.add_argument("--modes", nargs="+", default=["mouse","keyboard","touch","xr"],
                        choices=["mouse","keyboard","touch","xr"])
    asyncio.run(run(**vars(parser.parse_args())))
