#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Walk from the bedchamber to the parish and back across a host restart."""
import argparse
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import field_fixture, run_script, saved_record

AXES = ("heaven", "hell", "order", "chaos", "magic", "mundane")


def play_frontier(game, web, axis, round_trip):
    with TemporaryDirectory(prefix=f"zauberer-{axis}-walk-") as directory:
        profile = Path(directory)
        source = field_fixture("frontier_journey.lua")
        back_frames = "245000" if round_trip else "5000"
        for leg, frames in (("setup", "8"), ("out", "245000"), ("back", back_frames)):
            fixture = profile / f"frontier_walk_{leg}.lua"
            choices = f'frontier_axis="{axis}"\nfrontier_phase="{leg}"\n'
            if round_trip:
                choices += 'frontier_round_trip=true\n'
            fixture.write_text(choices + source, encoding="utf-8")
            run_script(game, web, 493, fixture, profile, frames)
        print(f"Reached {axis} on foot, read the sky, used the gate, restarted and returned.", flush=True)


def run(game, web, seed, all_frontiers=False):
    source = field_fixture("continuous_journey.lua")
    with TemporaryDirectory(prefix="zauberer-parish-walk-") as directory:
        profile = Path(directory)
        for leg in ("out", "home"):
            fixture = profile / f"parish_walk_{leg}.lua"
            fixture.write_text(f'continuous_phase="{leg}"\n' + source, encoding="utf-8")
            run_script(game, web, seed, fixture, profile, "130000")
            print(f"Parish walk {leg} passed on seed {seed}", flush=True)
    for frontier in AXES if all_frontiers else ("mundane",):
        play_frontier(game, web, frontier, all_frontiers)
    with TemporaryDirectory(prefix="zauberer-district-walk-") as directory:
        profile = Path(directory)
        source = field_fixture("district_journey.lua")
        for leg, frames in (("setup", "8"), ("out", "145000"), ("recover", "145000")):
            fixture = profile / f"district_walk_{leg}.lua"
            fixture.write_text(f'district_phase="{leg}"\n' + source, encoding="utf-8")
            run_script(game, web, 52, fixture, profile, frames)
        print("Walked 4.35 km between districts, restarted across the region boundary and entered the hall.", flush=True)
    if all_frontiers:
        with TemporaryDirectory(prefix="zauberer-region-corner-") as directory:
            profile = Path(directory)
            for leg, frames in (("setup", "8"), ("east", "250000"), ("north", "270000")):
                fixture = profile / f'corner_{leg}.lua'
                fixture.write_text(f'district_corner=true\ndistrict_phase="{leg}"\n' + source, encoding="utf-8")
                run_script(game, web, 41, fixture, profile, frames)
            record = saved_record(profile / "saves", "corner_walk")
            print(f'Walked {record["metres"]:,} m through three regions with a restart in the middle district.',
                  flush=True)
    with TemporaryDirectory(prefix="zauberer-infirmary-") as directory:
        profile = Path(directory)
        source = field_fixture("tower_rooms_journey.lua")
        for leg, frames in (("setup", "8"), ("enter", "2800"), ("recover", "3600"), ("wash", "2600")):
            fixture = profile / f'infirmary_{leg}.lua'
            fixture.write_text(f'room_phase="{leg}"\n' + source, encoding="utf-8")
            run_script(game, web, 493, fixture, profile, frames)
        print("Reopened a closed infirmary, restored hot and cold water in the bath and walked through the privy door.", flush=True)
    with TemporaryDirectory(prefix="zauberer-watershed-") as directory:
        profile = Path(directory)
        source = field_fixture("watershed_journey.lua")
        for leg, frames in (("setup", "8"), ("rise", "600"), ("recover", "1800")):
            fixture = profile / f"watershed_{leg}.lua"
            fixture.write_text(f'water_phase="{leg}"\n' + source, encoding="utf-8")
            run_script(game, web, 493, fixture, profile, frames)
        print("Saved during a seasonal flood, restarted at the same point and swam ashore.", flush=True)


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    host = cli.add_mutually_exclusive_group(required=True)
    host.add_argument("--game", type=lambda p: Path(p).resolve())
    host.add_argument("--web", type=lambda p: Path(p).resolve())
    cli.add_argument("--seed", type=int, default=493)
    cli.add_argument("--all-frontiers", action="store_true", help="Walk all six realm round trips and the long district route")
    args = cli.parse_args()
    run(args.game, args.web, args.seed, args.all_frontiers)
