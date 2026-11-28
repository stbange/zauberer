#!/usr/bin/env python3
"""Measure cold tower entry over a controlled link using both manifests and the same assets."""
import argparse
import asyncio
from collections import Counter
import json
import os
from pathlib import Path
import shutil
import tempfile
from urllib.parse import urlsplit

from playwright.async_api import async_playwright
from browser_game import boot, fixture_site


async def measure(browser, url, models):
    context = await browser.new_context(viewport={"width": 390, "height": 844},
                                        device_scale_factor=3, has_touch=True, is_mobile=True)
    try:
        page = await context.new_page()
        devtools = await context.new_cdp_session(page)
        await devtools.send("Network.enable")
        await devtools.send("Network.setCacheDisabled", {"cacheDisabled": True})
        await devtools.send("Network.emulateNetworkConditions", {
            "offline": False, "latency": 60, "downloadThroughput": 2_000_000,
            "uploadThroughput": 500_000, "connectionType": "cellular4g",
        })
        await page.add_init_script("""performance.setResourceTimingBufferSize(3000);
            new MutationObserver((_, observer) => {
                if (document.getElementById('loading')?.hidden) {
                    performance.mark('tower-open');
                    observer.disconnect();
                }
            }).observe(document, {subtree:true, childList:true, attributes:true, attributeFilter:['hidden']});""")
        requests = Counter()
        def requested(request):
            path = urlsplit(request.url).path.removeprefix(urlsplit(url).path)
            requests[path] += 1
        page.on("request", requested)
        await boot(page, url)
        readings = await page.evaluate("""() => {
            const resources = performance.getEntriesByType('resource');
            return {opening_ms: Math.round(performance.getEntriesByName('tower-open')[0].startTime),
                    body_bytes: resources.reduce((n, r) => n + r.encodedBodySize, 0),
                    requests: resources.length};
        }""")
        for catalog in ("catalogs.list", "en-web.json", "en.json"):
            assert requests["game/locales/" + catalog] == 1, requests
        return {**readings, "realm_requests": sum(requests[name] for name in models)}
    finally:
        await context.close()


async def run(dist, pairs, out):
    manifest = json.loads((dist / "manifest.json").read_text())
    models = manifest.pop("realm_models")
    with tempfile.TemporaryDirectory(prefix="zauberer-startup-") as folder:
        root = Path(folder)
        deferred = root / "deferred"
        eager = root / "eager"
        shutil.copytree(dist, deferred)
        shutil.copytree(dist, eager)
        (eager / "manifest.json").write_text(json.dumps(manifest, separators=(",", ":")))
        with fixture_site(deferred) as origin:
            base = origin.rsplit("/", 2)[0]
            async with async_playwright() as api:
                browser = await api.chromium.launch(
                    executable_path=os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome"),
                    args=["--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader",
                          "--enable-unsafe-swiftshader", "--disable-dev-shm-usage"])
                result = {"chromium": browser.version, "latency_ms": 60, "down_bytes_per_sec": 2_000_000,
                          "up_bytes_per_sec": 500_000, "eager": [], "deferred": []}
                try:
                    for i in range(pairs):
                        for mode in (("eager", "deferred") if i % 2 == 0 else ("deferred", "eager")):
                            trial = await measure(browser, f"{base}/{mode}/", models)
                            assert trial["realm_requests"] == (len(models) if mode == "eager" else 0), trial
                            result[mode].append(trial)
                            print(f"{mode} {i+1}  {trial}", flush=True)
                finally:
                    await browser.close()
        if out:
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_text(json.dumps(result, indent=2) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--dist", required=True, type=Path)
    parser.add_argument("--pairs", type=int, choices=range(1, 11), default=3)
    parser.add_argument("--out", type=Path)
    asyncio.run(run(**vars(parser.parse_args())))
