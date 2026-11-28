#!/usr/bin/env python3
"""Operate a 100 mL charge through the ordinary headless, SDL keyboard and browser touch controls."""
import argparse
import asyncio
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import run_script, saved_record
from playtest_failures import copy_saves

BENCH = "Graduated glass and balance"
STEPS = [
    ("Lift the graduated glass", "pick_up", "measure_glass", None, 0),
    ("Set the glass on the balance pan", "place", "balance_pan", None, 72),
    ("Read the balance", "inspect", "balance_pan", None, 72),
    ("Set the stopcock to 100 mL", "adjust", "water_stop", 100, 72),
    ("Pour 100 mL from the cold pitcher", "pour", "measure_glass", 100, 172),
    ("Read the balance", "inspect", "balance_pan", None, 172),
    ("Tip 100 mL into the still", "confirm", "charge_flask", 100, 72),
]


def check(record):
    assert len(record) == len(STEPS)
    for index, ((_, verb, target, amount, grams), row) in enumerate(zip(STEPS, record), 1):
        assert (row["sequence"], row["verb"], row["target"], row.get("amount"), row["pan_g"]) == (
            index, verb, target, amount, grams), row
        if amount is not None:
            assert row["unit"] == "mL"
    assert record[1]["object"] == record[0]["target"]
    assert record[4]["source"] == "cold_pitcher" and record[-1]["source"] == record[4]["target"]
    assert record[5]["glass_ml"] == 100 and record[-1]["glass_ml"] == 0
    assert record[-1]["flask_g"] == 100 and record[0]["pitcher_ml"] - record[-1]["pitcher_ml"] == 100
    return record


def headless(game, web, save):
    labels = ",".join(json.dumps(s) for s in [BENCH, *(step[0] for step in STEPS)])
    with tempfile.TemporaryDirectory(prefix="zauberer-glass-") as tmp:
        profile = Path(tmp)
        copy_saves(save, profile / "saves")
        script = profile / "work_at_the_balance.lua"
        script.write_text('local labels={' + labels + '}\n' + """
function playtest_frame(f)
    if f==1 then assert(Interface.choose(-1) and Interface.mode=="bench");return end
    for i,text in ipairs(Interface.view().options) do
        if text==labels[f-1] then assert(Interface.choose(i));return end
    end
    assert(f==#labels+2,"Control absent at frame "..f)
    assert(eng.save.write("handling_record",Codec.json(Interface.view().handling)))
    game.state.playtest_done=true
end
function playtest_verify() assert(game.state.playtest_done) end
""", encoding="utf-8")
        run_script(game, web, 42, script, profile, "32")
        return check(saved_record(profile / "saves", "handling_record"))


def windowed(game, save):
    with tempfile.TemporaryDirectory(prefix="zauberer-sdl-input-") as temp:
        profile = Path(temp)
        copy_saves(save, profile / "saves")
        observer = profile / "observe_screen.lua"
        observer.write_text("""
local previous
function director_camera()
    local u=Interface
    local held=""
    for _,action in ipairs({"interact","previous","next","confirm"}) do
        if eng.input.down(action) then held=action;break end
    end
    local key=u.mode.."/"..u.focus.."/"..u.run.rev.."/"..held
    if key~=previous then
        local v=u.view()
        eng.save.write("visible_screen",Codec.json({mode=v.mode,focus=v.focus,options=v.options,
            revision=v.revision,handling=v.handling,held=held}));previous=key
    end
end
""", encoding="utf-8")
        command = [str(game), "--profile", str(profile), "--seed", "42", "--director", str(observer),
                   "--width", "960", "--height", "600"]
        if not (game.parent / "game/scripts/modules.list").is_file():
            command.extend(["--game", str(ROOT / "game"), "--repo-root", str(ROOT / "engine")])
        with (profile / "window.log").open("w", encoding="utf-8") as log:
            process = subprocess.Popen(command, cwd=profile, stdout=log, stderr=subprocess.STDOUT)
            def wait(predicate):
                deadline = time.monotonic() + 25
                last = None
                while time.monotonic() < deadline:
                    if process.poll() is not None:
                        raise RuntimeError((profile / "window.log").read_text()[-2000:])
                    try:
                        last = saved_record(profile / "saves", "visible_screen")
                    except (FileNotFoundError, ValueError, struct.error, AssertionError):
                        pass
                    if last and predicate(last):
                        return last
                    time.sleep(.03)
                raise AssertionError(("Native window did not acknowledge its input", last))

            def key(name):
                action = {"e": "interact", "Down": "next", "Up": "previous", "Return": "confirm"}[name]
                subprocess.run(["xdotool", "keydown", name], check=True)
                try:
                    wait(lambda s: s["held"] == action)
                finally:
                    subprocess.run(["xdotool", "keyup", name], check=True)
                wait(lambda s: s["held"] == "")

            try:
                wait(lambda s: s["mode"] == "walk")
                window = subprocess.check_output(["xdotool", "search", "--onlyvisible", "--pid", str(process.pid)],
                                                 text=True, timeout=8).splitlines()[-1]
                subprocess.run(["xdotool", "windowfocus", "--sync", window], check=True, timeout=10)
                key("e")
                screen = wait(lambda s: s["mode"] == "bench")
                for label in [BENCH, *(step[0] for step in STEPS)]:
                    assert label in screen["options"], (label, screen)
                    target = screen["options"].index(label) + 1
                    while screen["focus"] != target:
                        count = len(screen["options"])
                        down = (target - screen["focus"]) % count
                        direction = 1 if down <= count // 2 else -1
                        expected = (screen["focus"] - 1 + direction) % count + 1
                        key("Down" if direction == 1 else "Up")
                        screen = wait(lambda s: s["focus"] == expected)
                    mode, rev = screen["mode"], screen["revision"]
                    key("Return")
                    screen = wait(lambda s: s["mode"] != mode or s["revision"] > rev)
                return check(screen["handling"])
            finally:
                process.terminate()
                try:
                    process.wait(timeout=8)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()


async def touch(web, url, save):
    from playwright.async_api import async_playwright
    from test_casting import Controls, restore_checkpoint
    from test_immersive import serve_package, state
    async with async_playwright() as api:
        exe = os.environ.get("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome")
        browser = await api.chromium.launch(executable_path=exe, args=["--no-sandbox", "--use-gl=angle",
            "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--disable-dev-shm-usage"])
        try:
            ctx = await browser.new_context(is_mobile=True, has_touch=True, viewport={"width": 412, "height": 812})
            page = await ctx.new_page()
            target = await serve_package(ctx, web) if web else url
            await restore_checkpoint(page, target, save, "Inspect the worktable")
            controls = Controls(page, "touch")
            await controls.inspect()
            for label in [BENCH, *(step[0] for step in STEPS)]:
                await controls.select(label)
            return check((await state(page))["handling"])
        finally:
            await browser.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    host = parser.add_mutually_exclusive_group(required=True)
    host.add_argument("--game", type=Path)
    host.add_argument("--web", type=Path)
    host.add_argument("--url", help="Published game for the touch qualification")
    parser.add_argument("--save", type=Path, required=True)
    parser.add_argument("--surface", choices=("headless", "window", "touch"), default="headless")
    parser.add_argument("--report", type=Path)
    parser.add_argument("--expect", type=Path)
    args = parser.parse_args()
    game = args.game.resolve() if args.game else None
    web = args.web.resolve() if args.web else None
    if args.surface == "window" and game:
        record = windowed(game, args.save)
    elif args.surface == "touch" and (web or args.url):
        record = asyncio.run(touch(web, args.url, args.save))
    elif args.surface == "headless" and (game or web):
        record = headless(game, web, args.save)
    else:
        parser.error("Use --game for window, --web or --url for touch, or --game or --web for headless.")
    if args.expect:
        assert record == json.loads(args.expect.read_text(encoding="utf-8"))["operations"], "Control surfaces disagreed"
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(json.dumps({"operations": record}, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"{args.surface} · all seven controls measured 100 mL and charged the still with 100 g.")
