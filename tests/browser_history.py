#!/usr/bin/env python3
"""Exercise campaign ownership through page history and a real WebGL context loss."""
import argparse
import asyncio
import json
import os
from pathlib import Path
import shutil
import sys
import tempfile

from playwright.async_api import TimeoutError as PlaywrightTimeout, async_playwright
from browser_game import boot, exercise, fixture_site, fitted_raster, require_game_view
from test_casting import restore_checkpoint
from cold_graphics import cold_graphics
from test_immersive import state

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import field_fixture, fresh_bench, run_script


async def worktable(page):
    await page.get_by_role("button", name="Inspect the worktable", exact=True).click()
    view = await state(page)
    assert view["mode"] == "bench", view
    return view


async def lock_notice(page):
    await page.locator("#retry").wait_for(state="visible", timeout=90000)
    assert "another tab" in await page.locator("#load-label").inner_text()


async def playable(page):
    await page.wait_for_function("() => document.querySelector('#loading')?.hidden === true", timeout=90000)
    await fitted_raster(page)


async def fresh_renderer(page, marker):
    try:
        await page.wait_for_function("""key => !window[key] && (document.querySelector('#loading')?.hidden ||
            document.querySelector('#retry')?.hidden===false)""", arg=marker, polling=100, timeout=90000)
    except PlaywrightTimeout as exc:
        details = await page.evaluate("""key => ({old:!!window[key], visibility:document.visibilityState,
            message:document.querySelector('#load-label')?.textContent,
            openings:sessionStorage.getItem('test.opening.losses')})""", marker)
        raise AssertionError(("Waiting for a fresh renderer", details)) from exc
    await require_game_view(page)


async def unreturned_renderer(page, charged):
    await playable(page)
    await worktable(page)
    await page.evaluate("sessionStorage.setItem('test.warm.returns','0')")
    lose = """() => {
        const canvas=document.querySelector('#canvas');
        window.unreturnedRenderer=true;
        canvas.addEventListener('webglcontextrestored',()=>{
            sessionStorage.setItem('test.warm.returns','1');
        },{once:true});
        canvas.getContext('webgl2').getExtension('WEBGL_lose_context').loseContext();
    }"""
    # Deliberately leave the old context lost. The new document must still open the paid checkpoint.
    await page.evaluate(lose)
    await fresh_renderer(page,"unreturnedRenderer")
    # Lose it again before the mage acts. The second interruption must wait for a manual retry.
    await page.evaluate(lose)
    await page.locator("#retry").wait_for(state="visible")
    await page.wait_for_timeout(3200)
    assert await page.evaluate("!!window.unreturnedRenderer") and await page.locator("#retry").is_visible()
    await page.locator("#retry").click()
    await fresh_renderer(page,"unreturnedRenderer")
    restored = await worktable(page)
    assert restored["body"]==charged["body"] and restored["revision"]==charged["revision"], (restored,charged)
    assert await page.evaluate("sessionStorage.getItem('test.warm.returns')")=="0"
    return restored["revision"]


async def history_and_graphics(browser, url, save):
    ctx = await browser.new_context(viewport={"width": 960, "height": 620})
    try:
        first = await ctx.new_page()
        await restore_checkpoint(first, url, save, "Inspect the worktable")
        initial = await worktable(first)
        # Exercise the persisted-page events even on runners that discard all WebGL pages from history.
        await first.evaluate("dispatchEvent(new PageTransitionEvent('pagehide',{persisted:true}))")
        await first.wait_for_function("() => document.querySelector('#canvas').getContext('webgl2').isContextLost()")
        second = await ctx.new_page()
        await boot(second, url)
        await worktable(second)
        await second.get_by_role("button", name="Charge the tile with a log", exact=True).click()
        charged = await state(second)
        assert charged["revision"] > initial["revision"] and charged["body"] != initial["body"]
        await first.evaluate("dispatchEvent(new PageTransitionEvent('pageshow',{persisted:true}))")
        await lock_notice(first)

        # Now repeat ownership handover with a real same-tab navigation and the browser Back command.
        await second.goto("about:blank")
        await first.bring_to_front()
        await first.locator("#retry").click()
        await playable(first)
        recovered = await worktable(first)
        assert recovered["body"] == charged["body"] and recovered["revision"] >= charged["revision"]
        await second.go_back(wait_until="commit")
        await lock_notice(second)
        await second.close()
        await first.bring_to_front()
        await first.wait_for_function("document.visibilityState==='visible'",polling=100)

        renderer = await first.evaluate("""() => {
            const gl=document.querySelector('#canvas').getContext('webgl2');
            window.trialLoss=gl.getExtension('WEBGL_lose_context');
            if (!window.trialLoss) throw Error('The graphics-loss extension is unavailable');
            const renderer=gl.getParameter(gl.RENDERER);
            window.trialLoss.loseContext();
            return renderer;
        }""")
        await first.locator("#retry").wait_for(state="visible", timeout=15000)
        assert "3D view" in await first.locator("#load-label").inner_text()
        assert await first.evaluate("() => !!localStorage.getItem('zauberer.checkpoint')")
        await first.evaluate("setTimeout(() => window.trialLoss.restoreContext(), 200)")
        await fresh_renderer(first,"trialLoss")
        await fitted_raster(first)
        revisited = await worktable(first)
        assert revisited["body"] == charged["body"] and revisited["revision"] >= charged["revision"], (
            charged["body"], charged["revision"], recovered["body"], recovered["revision"], revisited["body"], revisited["revision"])
        # Reload discards this document. Its renderer is released by the browser.
        await first.evaluate("""() => {
            const gl=document.querySelector('#canvas').getContext('webgl2');
            const extension=gl.getExtension('WEBGL_lose_context'),lose=extension.loseContext;
            sessionStorage.setItem('test.discard.losses','0');
            extension.loseContext=function(...args){
                sessionStorage.setItem('test.discard.losses','1');return lose.apply(this,args);
            };
            addEventListener('pagehide',e=>sessionStorage.setItem('test.discard.persisted',String(e.persisted)),{once:true});
        }""")
        await first.reload(wait_until="domcontentloaded")
        discarded=await first.evaluate("() => [sessionStorage.getItem('test.discard.persisted'),sessionStorage.getItem('test.discard.losses')]")
        assert discarded==["false","0"], ("forced loss on document discard",discarded)
        no_event_revision=await unreturned_renderer(first,revisited)
        return {"renderer": renderer, "charged_revision": charged["revision"], "restored_revision": revisited["revision"],
                "unreturned_context_revision": no_event_revision,
                "discarded_forced_losses": int(discarded[1]),
                "history_owner": True, "automatic_graphics_recovery": True}
    finally:
        await ctx.close()


async def journal_pages(page):
    await page.locator("#journal").click()
    result = []
    while True:
        view = await state(page)
        result.append(view["body"])
        if "Next page" not in view["options"]:
            return result
        await page.get_by_role("button", name="Next page", exact=True).click()


async def interrupted_binding(browser, url, save):
    ctx = await browser.new_context(viewport={"width": 900, "height": 620})
    try:
        first = await ctx.new_page()
        await restore_checkpoint(first, url, save)
        await first.locator("#field-choices button").click()
        # Hold the IndexedDB write while normal controls move 24 older observations out of the living slot.
        await first.evaluate("""() => {
            const idb=Module.IDBFS, original=idb.syncfs;
            idb.syncfs=function(mount,populate,cb){
                if(populate) return original.call(idb,mount,populate,cb);
                window.heldJournalWrite=true;
            };
        }""")
        await first.get_by_role("button", name="Record the view", exact=True).click()
        await first.wait_for_function("() => window.heldJournalWrite")
        committed = (await state(first))["revision"]
        expected = await journal_pages(first)
        assert len(expected) > 8 and all("unreadable" not in body for body in expected)
        await first.goto("about:blank")

        # No new campaign action may be required to protect the recovered slot a second time.
        for _ in range(2):
            page = await ctx.new_page()
            await boot(page, url)
            current = await state(page)
            assert current["revision"] == committed, (current["revision"], committed)
            actual = await journal_pages(page)
            assert actual == expected, (len(actual), len(expected), next((i for i, (a,b) in enumerate(zip(actual,expected)) if a!=b), None))
            await page.goto("about:blank")
            await page.close()
        return {"journal_views": len(expected), "recovered_journal_revision": committed}
    finally:
        await ctx.close()


async def run(args, url, save, quire):
    options = {"headless": not args.headed}
    if args.browser == "chromium":
        options.update(executable_path=os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome"),
                       args=["--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
    elif args.browser == "firefox":
        options["firefox_user_prefs"] = {"webgl.force-enabled": True}
    trials = []
    if args.browser != "chromium":
        trials.append(("Desktop opening", exercise, (url, "desktop", {"width": 1000, "height": 620}, None)))
    if args.browser == "webkit":
        trials.append(("Portrait opening", exercise, (url, "portrait", {"width": 390, "height": 844}, None)))
    trials.extend((
        ("History and renderer recovery", history_and_graphics, (url, save)),
        ("Interrupted journal write", interrupted_binding, (url, quire)),
        ("Startup renderer recovery", cold_graphics, (url, save)),
    ))
    results = {}
    async with async_playwright() as api:
        kind = getattr(api, args.browser)
        for label, trial, parameters in trials:
            print(f"{args.browser} · {label}", flush=True)
            # Each fixture starts a fresh browser. Its tabs and reloads share the same browser process.
            browser = await kind.launch(**options)
            try:
                results.update(await trial(browser, *parameters) or {})
                results.update(browser=args.browser, version=browser.version)
            finally:
                await browser.close()
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")
    print(f"{args.browser} {results['version']} · exclusive history resume and graphics recovery at revision {results['restored_revision']}", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--dist", type=Path, required=True)
    parser.add_argument("--browser", choices=("chromium", "firefox", "webkit"), required=True)
    parser.add_argument("--save", type=Path)
    parser.add_argument("--out", type=Path)
    parser.add_argument("--headed", action="store_true")
    args = parser.parse_args()
    package = args.dist.resolve()
    with tempfile.TemporaryDirectory(prefix="zauberer-browser-history-") as folder, fixture_site(package) as url:
        trial = Path(folder)
        save = args.save if args.save else fresh_bench(None, package, 42, trial)
        shutil.copytree(save, trial / "saves")
        script = trial / "quire.lua"
        script.write_text(field_fixture("quire_journey.lua"), encoding="utf-8")
        run_script(None, package, 42, script, trial, "5500")
        asyncio.run(run(args, url, save, trial / "saves"))
