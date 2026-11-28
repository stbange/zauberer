#!/usr/bin/env python3
"""Exercise the released player controls with a new profile for each game."""
import argparse
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
VOWS = ["rescue", "rule", "research", "defend"]


def exercise(binary, seed, profile, vow=None):
    vpath = "tests/playtest.lua"
    if vow:
        vpath = "campaign_qualification.lua"
        scenario = (ROOT / "game/tests/playtest.lua").read_text()
        (Path(profile) / vpath).write_text('test_vow="' + vow + '"\n' + scenario)
    command = [str(binary), "--game", str(ROOT / "game"), "--repo-root", str(ROOT / "engine"),
               "--profile", str(profile), "--headless", "--seed", str(seed),
               "--test", vpath, "--frames", "39000" if vow else "13000"]
    result = subprocess.run(command, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if result.returncode or "[PLAYTEST PASS]" not in result.stdout:
        print(f"Seed {seed}, campaign {vow or 'first morning'}")
        print(result.stdout[-8000:])
        raise SystemExit(result.returncode or 1)
    print(f"Seed {seed} passed the {vow + ' vow and return home' if vow else 'winter research expedition'}.", flush=True)


if __name__ == "__main__":
    p=argparse.ArgumentParser()
    p.add_argument("game",type=Path)
    p.add_argument("--seeds",nargs="*",type=int,default=[42,1234567])
    p.add_argument("--vows",nargs="*",choices=VOWS,default=VOWS)
    args=p.parse_args()
    game=args.game.resolve()
    for seed in args.seeds:
        with tempfile.TemporaryDirectory(prefix="zauberer-journey-") as profile:
            exercise(game,seed,profile)
    for i,vow in enumerate(args.vows):
        with tempfile.TemporaryDirectory(prefix="zauberer-vow-") as profile:
            exercise(game,7201 + VOWS.index(vow)*1877,profile,vow)
