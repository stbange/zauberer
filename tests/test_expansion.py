#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Play the great tower and overland journeys through the native or WASM host."""
import argparse
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import field_fixture, run_script, saved_record


def play(game, web, out):
    experiment = field_fixture("tower_experiment_journey.lua")
    ending = field_fixture("expansion_endings.lua")
    with TemporaryDirectory(prefix="zauberer-expansion-") as directory:
        root = Path(directory)
        stair = root / "stairs"
        stair.mkdir()
        path = stair / "walk.lua"
        path.write_text(field_fixture("great_tower_journey.lua"), encoding="utf-8")
        run_script(game, web, 493, path, stair, "11000")
        records = {}
        for seed in (81, 493):
            bench = root / f"experiments-{seed}"
            bench.mkdir()
            source = bench / "experiment.lua"
            source.write_text(experiment, encoding="utf-8")
            run_script(game, web, seed, source, bench, "14000")
            trial = saved_record(bench / "saves", "tower_experiment")
            assert trial["grams"] > 0 and trial["margin"] == 6
            land = root / f"land-{seed}"
            land.mkdir()
            path = land / "expedition.lua"
            fixture = field_fixture("overland_journey.lua")
            for phase in ("out", "return"):
                path.write_text(f'overland_phase="{phase}"\n' + fixture, encoding="utf-8")
                run_script(game, web, seed, path, land, "12500")
            record = saved_record(land / "saves", "expansion_witness")
            assert record["foot"] == -104
            assert record["evidence"]["silt"]["year"] == record["evidence"]["beam"]["year"]
            record["experiment"] = trial
            record["endings"] = {}
            for vow, evidence in (("rescue", {"hell"}), ("rule", {"order", "mundane"}),
                                  ("defend", {"heaven", "hell"})):
                profile = root / f"{vow}-{seed}"
                profile.mkdir()
                path = profile / "practice.lua"
                path.write_text(f'expansion_vow="{vow}"\n' + experiment, encoding="utf-8")
                run_script(game, web, seed, path, profile, "14000")
                path = profile / "ending.lua"
                path.write_text(ending, encoding="utf-8")
                run_script(game, web, seed, path, profile, "18000")
                verdict = saved_record(profile / "saves", "expanded_ending")
                assert verdict["vow"] == vow and verdict["estate"] == 3
                assert evidence.issubset(verdict["field"])
                record["endings"][vow] = verdict
            records[seed] = record
        assert records[81]["parish"] != records[493]["parish"]
        if out:
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_text(json.dumps(records, indent=2, sort_keys=True) + "\n")
    print("Great Tower walk, experiments, expeditions and all four vows passed on two seeds.", flush=True)


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    target = cli.add_mutually_exclusive_group(required=True)
    target.add_argument("--game", type=Path)
    target.add_argument("--web", type=Path)
    cli.add_argument("--report", type=Path)
    args = cli.parse_args()
    play(args.game.resolve() if args.game else None, args.web.resolve() if args.web else None, args.report)
