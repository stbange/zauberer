#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Walk from the bedchamber to the parish and back across a host restart."""
import argparse
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import field_fixture, run_script


def run(game, web, seed):
    source = field_fixture("continuous_journey.lua")
    with TemporaryDirectory(prefix="zauberer-parish-walk-") as directory:
        profile = Path(directory)
        for leg in ("out", "home"):
            fixture = profile / f"parish_walk_{leg}.lua"
            fixture.write_text(f'continuous_phase="{leg}"\n' + source, encoding="utf-8")
            run_script(game, web, seed, fixture, profile, "130000")
            print(f"Parish walk {leg} passed on seed {seed}", flush=True)
    with TemporaryDirectory(prefix="zauberer-frontier-walk-") as directory:
        profile = Path(directory)
        source = field_fixture("frontier_journey.lua")
        for leg, frames in (("setup", "8"), ("out", "245000"), ("back", "5000")):
            fixture = profile / f"frontier_walk_{leg}.lua"
            fixture.write_text(f'frontier_phase="{leg}"\n' + source, encoding="utf-8")
            run_script(game, web, 493, fixture, profile, frames)
        print("Mundane frontier reached on foot, with a survey stop, a realm crossing and an exact return.", flush=True)
    with TemporaryDirectory(prefix="zauberer-district-walk-") as directory:
        profile = Path(directory)
        source = field_fixture("district_journey.lua")
        for leg, frames in (("setup", "8"), ("out", "145000"), ("recover", "145000")):
            fixture = profile / f"district_walk_{leg}.lua"
            fixture.write_text(f'district_phase="{leg}"\n' + source, encoding="utf-8")
            run_script(game, web, 52, fixture, profile, frames)
        print("Walked 4.35 km between districts, restarted across the region boundary and entered the hall.", flush=True)
    with TemporaryDirectory(prefix="zauberer-infirmary-") as directory:
        profile = Path(directory)
        source = field_fixture("tower_rooms_journey.lua")
        for leg, frames in (("setup", "8"), ("enter", "2800"), ("recover", "1600")):
            fixture = profile / f'infirmary_{leg}.lua'
            fixture.write_text(f'room_phase="{leg}"\n' + source, encoding="utf-8")
            run_script(game, web, 493, fixture, profile, frames)
        print("Walked through the infirmary door and restarted with the mage inside and the door closed.", flush=True)


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    host = cli.add_mutually_exclusive_group(required=True)
    host.add_argument("--game", type=lambda p: Path(p).resolve())
    host.add_argument("--web", type=lambda p: Path(p).resolve())
    cli.add_argument("--seed", type=int, default=493)
    args = cli.parse_args()
    run(args.game, args.web, args.seed)
