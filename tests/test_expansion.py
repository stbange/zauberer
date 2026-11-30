#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Play the great tower and overland journeys through the native or WASM host."""
import argparse
import json
from pathlib import Path
from shutil import copyfile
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
        run_script(game, web, 493, path, stair, "14500")
        records = {}
        for seed in (81, 493):
            bench = root / f"experiments-{seed}"
            bench.mkdir()
            source = bench / "experiment.lua"
            source.write_text(experiment, encoding="utf-8")
            run_script(game, web, seed, source, bench, "14000")
            trial = saved_record(bench / "saves", "tower_experiment")
            assert trial["grams"] > 0 and trial["margin"] == 6
            if seed == 81:
                services = field_fixture("tower_services_journey.lua")
                for phase in ("close", "reopen"):
                    source.write_text(f'services_phase="{phase}"\n' + services, encoding="utf-8")
                    run_script(game, web, seed, source, bench, "12000")
                water = saved_record(bench / "saves", "tower_services")
                assert water["kg"] == water["used"] == .25 and water["raised"] == .5
                assert water["work"] == 6813 and water["vented"] > 0
                trial["services"] = water
            land = root / f"land-{seed}"
            land.mkdir()
            path = land / "expedition.lua"
            fixture = field_fixture("overland_journey.lua")
            for phase in ("out", "return"):
                path.write_text(f'overland_phase="{phase}"\n' + fixture, encoding="utf-8")
                run_script(game, web, seed, path, land, "15500")
            record = saved_record(land / "saves", "expansion_witness")
            assert record["foot"] == -104
            assert record["evidence"]["silt"]["year"] == record["evidence"]["beam"]["year"]
            if seed == 81:
                assembly = field_fixture("charter_assembly_journey.lua")
                for phase in ("dispatch", "return"):
                    path.write_text(f'assembly_phase="{phase}"\n' + assembly, encoding="utf-8")
                    run_script(game, web, seed, path, land, "16500")
                verdict = saved_record(land / "saves", "charter_assembly")
                assert verdict["winner"] == "regency" and verdict["grain"] > 0 and verdict["wait"] > 0
                record["assembly"] = verdict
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
        freight = root / "freight"
        freight.mkdir()
        path = freight / "journey.lua"
        fixture = field_fixture("tower_freight_journey.lua")
        for phase in ("out", "return"):
            path.write_text(f'freight_phase="{phase}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 493, path, freight, "12000")
        result = saved_record(freight / "saves", "tower_freight")
        assert result["id"] == result["trips"] == result["bell"] == 1 and result["height"] == 96 and result["worked"] > 5000
        records[493]["freight"] = result
        household = root / "household"
        household.mkdir()
        path = household / "journey.lua"
        path.write_text('freight_phase="staff"\n' + fixture, encoding="utf-8")
        run_script(game, web, 493, path, household, "12000")
        staffed = saved_record(household / "saves", "staffed_breakfast")
        assert staffed["wages"] == 5 and staffed["id"] == staffed["received"] == staffed["amount"] == 1
        records[493]["staffed_breakfast"] = staffed
        repairs = root / "repairs"
        repairs.mkdir()
        path = repairs / "journey.lua"
        fixture = field_fixture("tower_repair_journey.lua")
        for phase in ("hire", "resume"):
            path.write_text(f'repair_phase="{phase}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 493, path, repairs, "12000")
        fitted = saved_record(repairs / "saves", "forge_repair")
        assert fitted["wages"] == 7 and fitted["count"] == 1 and fitted["part"] == "drive" and fitted["cycles"] > 0
        records[493]["forge_repair"] = fitted
        night = root / "clockroom"
        night.mkdir()
        path = night / "astronomy.lua"
        path.write_text('stars_leg="tower_check"\n' + field_fixture("observatory_journey.lua"), encoding="utf-8")
        run_script(game, web, 493, path, night, "10000")
        sighting = saved_record(night / "saves", "tower_astronomy")
        assert sighting["sightings"] == 1 and sighting["night"] > 0 and sighting["error"] <= 800
        records[493]["astronomy"] = sighting
        quarry = root / "quarry"
        quarry.mkdir()
        path = quarry / "witness.lua"
        path.write_text(field_fixture("quarry_journey.lua"), encoding="utf-8")
        run_script(game, web, 493, path, quarry, "14000")
        witness = saved_record(quarry / "saves", "quarry_witness")
        assert witness["cargo"] == 1 and witness["work"] == "animate_a_stone_fox"
        records[493]["quarry"] = witness
        casting = root / "public-casting"
        casting.mkdir()
        path = casting / "casting.lua"
        fixture = field_fixture("field_magic_journey.lua")
        for phase in ("discover", "resume"):
            path.write_text(f'field_tower=true\nfield_stage="{phase}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 493, path, casting, "12000")
        strike = saved_record(casting / "saves", "field_magic_witness")
        assert strike["law"] == "fireball" and strike["integrity"] == 68
        records[493]["parish_cast"] = strike
        polities = root / "polities"
        polities.mkdir()
        path = polities / "rolls.lua"
        fixture = field_fixture("polities_journey.lua")
        for phase, frames in (("setup", "8"), ("quay", "13000"), ("approach", "8"), ("court", "6500")):
            path.write_text(f'polity_phase="{phase}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 493, path, polities, frames)
        rolls = saved_record(polities / "saves", "polity_witness")
        assert rolls["source"] == "compact" and rolls["founding"] < rolls["compact"]
        records[493]["polities"] = rolls
        supply = root / "grain"
        supply.mkdir()
        path = supply / "grain.lua"
        fixture = field_fixture("grain_wagon_journey.lua")
        for phase in ("setup", "dispatch", "approach_wagon", "wagon", "approach_seller", "seller",
                      "approach_receiver", "receive", "approach_receipt", "receipt"):
            path.write_text(f'harvest_phase="{phase}"\n' + fixture, encoding="utf-8")
            frames = "8" if phase == "setup" or phase.startswith("approach_") else "6500"
            run_script(game, web, 493, path, supply, frames)
        grain = saved_record(supply / "saves", "grain_witness")
        assert grain["mass"] == 240 and grain["price"] == 87 and grain["owed"] == 0 and grain["paid"] >= grain["arrival"]
        records[493]["grain"] = grain
        courier = root / "court-courier"
        courier.mkdir()
        path = courier / "dispatch.lua"
        fixture = field_fixture("courier_journey.lua")
        for phase in ("setup", "dispatch", "approach_messenger", "messenger", "approach_court", "receive"):
            path.write_text(f'courier_phase="{phase}"\n' + fixture, encoding="utf-8")
            frames = "8" if phase == "setup" or phase.startswith("approach_") else "6500"
            run_script(game, web, 493, path, courier, frames)
        report = saved_record(courier / "saves", "courier_witness")
        assert report["count"] == 1 and report["elapsed"] > 1800
        records[493]["court_courier"] = report
        legacy = root / "legacy-dispatch"
        legacy.mkdir()
        saves = legacy / "saves"
        saves.mkdir()
        for slot in ("living_a.engb", "living_b.engb"):
            copyfile(ROOT / "tests/fixtures/tower-dispatch" / slot, saves / slot)
        path = legacy / "dispatch.lua"
        for phase in ("legacy", "approach_court", "receive", "legacy_receipt"):
            path.write_text(f'courier_phase="{phase}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 493, path, legacy, "6500" if phase == "receive" else "8")
        old_report = saved_record(saves, "courier_witness")
        assert old_report["count"] == 1 and old_report["elapsed"] == 20191
        records[493]["legacy_courier"] = old_report
        damaged = root / "interrupted-dispatch"
        damaged.mkdir()
        saves = damaged / "saves"
        saves.mkdir()
        frozen = ROOT / "tests/fixtures/tower-dispatch"
        copyfile(frozen / "living_a.engb", saves / "living_a.engb")
        (saves / "living_b.engb").write_bytes((frozen / "living_b.engb").read_bytes()[:-27])
        path = damaged / "dispatch.lua"
        path.write_text('courier_phase="legacy_rollback"\n' + fixture, encoding="utf-8")
        run_script(game, web, 493, path, damaged, "2500")
        faith = root / "traditions"
        faith.mkdir()
        path = faith / "accounts.lua"
        fixture = field_fixture("traditions_journey.lua")
        for phase in ("setup", "parish", "approach_port", "port", "approach_province", "province", "approach_archive", "archive"):
            path.write_text(f'faith_phase="{phase}"\n' + fixture, encoding="utf-8")
            frames = "8" if phase == "setup" or phase.startswith("approach_") else "6500"
            run_script(game, web, 493, path, faith, frames)
        traditions = saved_record(faith / "saves", "faith_witness")
        assert traditions["parish"] == "parish" and traditions["province"] == "province"
        records[493]["traditions"] = traditions
        dry = root / "drying"
        dry.mkdir()
        path = dry / "tray.lua"
        fixture = field_fixture("drying_journey.lua")
        for phase in ("setup", "dry", "resume"):
            path.write_text(f'drying_phase="{phase}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 493, path, dry, "8" if phase == "setup" else "4500")
        drying = saved_record(dry / "saves", "drying_witness")
        assert drying["dry"] == 4 and drying["count"] == 2 and 4000 < drying["moisture"] < 6000
        records[493]["drying"] = drying
        bays = root / "optical-bay"
        bays.mkdir()
        path = bays / "light.lua"
        fixture = field_fixture("optical_bay_journey.lua")
        for phase in ("setup", "blank", "ambient", "approach_oratory", "offering"):
            path.write_text(f'bay_phase="{phase}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 493, path, bays, "8" if phase in ("setup", "approach_oratory") else "6500")
        readings = saved_record(bays / "saves", "bay_witness")
        assert readings["open"] > readings["closed"] and readings["source"] == "oratory"
        records[493]["side_rooms"] = readings
        recovery = root / "history-recovery"
        recovery.mkdir()
        path = recovery / "records.lua"
        fixture = field_fixture("research_fallback_journey.lua")
        for phase in ("setup", "notice", "walk_bank", "base", "read", "approach_quay", "quay",
                      "approach_stone", "stone", "approach_archive", "archive", "approach_tower", "compare"):
            path.write_text(f'recovery_phase="{phase}"\n' + fixture, encoding="utf-8")
            frames = "8" if phase == "setup" or phase.startswith("approach_") else "6500"
            run_script(game, web, 493, path, recovery, frames)
        proof = saved_record(recovery / "saves", "recovery_witness")
        assert proof["vow"] == "research" and proof["port"] != proof["province"]
        assert 160 <= proof["layer"] <= 400
        records[493]["recovered_research"] = proof
        pact = root / "bailiff"
        pact.mkdir()
        path = pact / "key.lua"
        fixture = field_fixture("bailiff_journey.lua")
        for phase, frames in (("setup", "8"), ("hold", "6000"), ("recover", "2400")):
            path.write_text(f'key_phase="{phase}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 493, path, pact, frames)
        key = saved_record(pact / "saves", "bailiff_witness")
        assert key["blocked"] and key["door"] == "tower_stair_1_down"
        records[493]["bailiff"] = key
        mill = root / "millrace"
        mill.mkdir()
        path = mill / "diversion.lua"
        fixture = field_fixture("millrace_journey.lua")
        for phase, frames in (("setup", "8"), ("first", "4500"), ("second", "4500")):
            path.write_text(f'flow_phase="{phase}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 493, path, mill, frames)
        water = saved_record(mill / "saves", "millrace_witness")
        assert water == {"upstream": 4000, "meadow": 2000, "diverted": 2000}
        records[493]["millrace"] = water
        mortality = root / "mortality"
        mortality.mkdir()
        path = mortality / "mortality.lua"
        fixture = field_fixture("tower_mortality.lua")
        for phase in ("die", "restart"):
            path.write_text(f'mortality_leg="{phase}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 493, path, mortality, "8000")
        outcome = saved_record(mortality / "saves", "tower_mortality")
        assert outcome["ended"] != outcome["fresh"]
        records[493]["mortality"] = outcome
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
