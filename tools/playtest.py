#!/usr/bin/env python3
"""Drive normal campaign choices and movement through the native or WebAssembly host."""
import argparse
import json
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile

from playtest_failures import PlaytestFailure, TRACE_KEYS, copy_saves, record

ROOT = Path(__file__).resolve().parents[1]
VOWS = ["rescue", "rule", "research", "defend"]


def run_script(binary, web, seed, script, profile, frames, failure_dir=None, instrument=True):
    saves = profile / "saves"
    with tempfile.TemporaryDirectory(prefix="zauberer-replay-") as folder:
        initial = Path(folder) / "initial"
        copy_saves(saves, initial)
        fixture = profile / "_za_run_fixture.lua"
        source = script.read_text(encoding="utf-8")
        if instrument:
            source += "\n" + (ROOT / "tests/record_inputs.lua").read_text(encoding="utf-8")
        fixture.write_text(source, encoding="utf-8")
        try:
            result, success = invoke(binary, web, seed, fixture, profile, frames)
            if result.returncode or success not in result.stdout:
                failed = record(failure_dir, binary, web, seed, script, fixture, initial, saves, frames, result.stdout)
                raise PlaytestFailure(failed, result.stdout)
        finally:
            fixture.unlink(missing_ok=True)
            for key in TRACE_KEYS:
                (saves / f"{key}.engb").unlink(missing_ok=True)


def invoke(binary, web, seed, script, profile, frames):
    saves = profile / "saves"
    if web:
        command = ["node", str(ROOT / "tests/wasm_journey.cjs"), "--dist", str(web), "--seed", str(seed),
                   "--script", str(script), "--export-save", str(saves), "--frames", frames]
        if saves.is_dir():
            command.extend(["--import-save", str(saves)])
        success = "WASM game journey passed"
    else:
        command = [str(binary)]
        if not (binary.parent / "game/scripts/modules.list").is_file():
            command.extend(["--game", str(ROOT / "game"), "--repo-root", str(ROOT / "engine")])
        command.extend(["--profile", str(profile), "--headless", "--seed", str(seed),
                        "--test", script.name, "--frames", frames])
        success = "[PLAYTEST PASS]"
    result = subprocess.run(command, cwd=profile, encoding="utf-8", errors="replace", stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return result, success


def field_fixture(name):
    controls = (ROOT / "tests/journey_controls.lua").read_text(encoding="utf-8")
    return controls + "\n" + (ROOT / "tests" / name).read_text(encoding="utf-8")


def saved_record(saves, name):
    data = (saves / f"{name}.engb").read_bytes()
    size, = struct.unpack_from("<I", data, 8)
    assert size == len(data) - 12, f"Incomplete {name} record"
    return json.loads(data[12:])


def scout_road(binary, web, seed, profile, witness_dir):
    approach = profile / "cairn"
    shutil.copytree(profile / "saves", approach / "saves")
    fixture = field_fixture("road_journey.lua")

    def play(directory, stage):
        script = directory / "road_journey.lua"
        script.write_text(f'road_stage="{stage}"\n' + fixture, encoding="utf-8")
        run_script(binary, web, seed, script, directory, "10000")

    play(approach, "scout")
    results = {}
    for stage in ("early_return", "press_on", "wait_out"):
        trial = profile / stage
        shutil.copytree(approach / "saves", trial / "saves")
        play(trial, stage)
        results[stage] = saved_record(trial / "saves", "road_trial")
        if stage == "wait_out":
            play(trial, "terminal")
    retreat, journey, loss = (results[k] for k in ("early_return", "press_on", "wait_out"))
    assert retreat["id"] == journey["id"] == loss["id"]
    assert not retreat["dead"] and loss["dead"] and 0 < loss["net_metres"] < retreat["net_metres"]
    assert journey["return_metres"] == 2 * retreat["net_metres"]
    if witness_dir:
        (witness_dir / f"road-{seed}.json").write_text(json.dumps(results, indent=2, sort_keys=True) + "\n")
    print(f"Halfway cairn · safe retreat {retreat['net_metres']} m · fatal retreat {loss['net_metres']} m.", flush=True)


def winter_garden(binary, web, seed, profile, witness_dir):
    trial = profile / "garden"
    shutil.copytree(profile / "saves", trial / "saves")
    fixture = field_fixture("garden_journey.lua")
    script = trial / "garden_journey.lua"
    for stage in ("plant", "measure", "grow"):
        script.write_text(f'garden_stage="{stage}"\n' + fixture, encoding="utf-8")
        run_script(binary, web, seed, script, trial, "20000" if stage == "grow" else "10000")
    storage = saved_record(trial / "saves", "garden_trial")
    crop = saved_record(trial / "saves", "garden_crop")
    assert storage["id"] == crop["id"]
    assert storage["fresh_pct"] > storage["open_pct"] and storage["protected_mv"] > storage["open_mv"]
    assert storage["protected_origin"] == storage["open_origin"] == "bank"
    assert crop["origin"] == "garden" and crop["frost_minutes"] > 30 and crop["grade"] == "common"
    assert crop["sun_degree_deci"] > 2 * crop["shade_degree_deci"] and crop["film_mv"] > crop["bare_mv"]
    if witness_dir:
        evidence = {"storage": storage, "crop": crop}
        (witness_dir / f"garden-{seed}.json").write_text(json.dumps(evidence, indent=2, sort_keys=True) + "\n")
    print(f"Silverfrond · sealed {storage['protected_mv']} mV · open {storage['open_mv']} mV · home-grown {crop['film_mv']} mV.", flush=True)


def hand_care(binary, web, seed, profile, witness_dir):
    trial = profile / "hand_care"
    shutil.copytree(profile / "saves", trial / "saves")
    fixture = field_fixture("care_journey.lua")
    for stage in ("scald", "recover"):
        script = trial / "hand_care.lua"
        script.write_text(f'care_stage="{stage}"\n' + fixture, encoding="utf-8")
        run_script(binary, web, seed, script, trial, "4500")
    result = saved_record(trial / "saves", "care_trial")
    assert result["recovery_hours"] > 24
    assert (result["bare_g"], result["linen_g"], result["clamped_g"]) == (180, 190, 200)
    if witness_dir:
        (witness_dir / f"care-{seed}.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n")
    print(f"Scald persisted after sleep and restart · {result['recovery_hours']} h left · 180/190/200 g recovered.", flush=True)


def fresh_bench(binary, web, seed, root):
    starting = root / f"initial-{seed}"
    if not (starting / "saves").is_dir():
        starting.mkdir()
        script = starting / "morning.lua"
        script.write_text("test_stop_at_bench=true\n" + (ROOT/"game/tests/playtest.lua").read_text(encoding="utf-8"), encoding="utf-8")
        run_script(binary, web, seed, script, starting, "6000")
    return starting / "saves"


def proof_fork(binary, web, seed, profile, witness_dir):
    results = {}
    fixture = field_fixture("proof_journey.lua")
    for campaign_seed, first_receiver in ((seed, 2), (43, 1), (43, 2)):
        route = f"{campaign_seed}-r{first_receiver}"
        initial = profile / "saves" if campaign_seed == seed else fresh_bench(binary, web, campaign_seed, profile)
        trial = profile / f"proof-{route}"
        shutil.copytree(initial, trial / "saves")

        def play(root, stage):
            script = root / "proof.lua"
            script.write_text(f'proof_stage="{stage}"\nproof_early_receiver={first_receiver}\n' + fixture, encoding="utf-8")
            run_script(binary, web, campaign_seed, script, root, "14000")

        play(trial, "prepare")
        branches = ("split", "pooled", "drained") if campaign_seed == 43 and first_receiver == 1 else ("split", "pooled")
        for branch in branches:
            root = trial / branch
            shutil.copytree(trial / "saves", root / "saves")
            play(root, branch)
            results[f"{route}-{branch}"] = saved_record(root / "saves", "proof_outcome")
    split_left, split_right = [results[f"43-r{r}-split"] for r in (1, 2)]
    assert {split_left["bound"], split_right["bound"]} == {1, 2}
    for field in ("measured", "result", "yield_g", "fixed_nmol"):
        assert split_left[field] == split_right[field], field
    drained = results["43-r1-drained"]
    assert drained["bound"] == 1 and drained["waste_nmol"] == 240 and drained["caught_nmol"] == 0
    assert drained["result"] == split_left["result"] and drained["yield_g"] == split_left["yield_g"]
    assert {r["early_receiver"] for r in results.values()} == {1, 2}
    assert {r["target"] for r in results.values()} == {575, 832}
    assert {r["fixed_nmol"] for r in results.values()} == {240, 1080, 1320}
    if witness_dir:
        (witness_dir / "proof-fork.json").write_text(json.dumps(results, indent=2, sort_keys=True) + "\n")
    print("Proof fork · 83.2% early, 57.5% late and 66.7% pooled · two binding cuts identified after restart.", flush=True)


def field_lantern(binary, web, seed, profile, witness_dir):
    trial = profile / "field-lamp"
    shutil.copytree(profile / "saves", trial / "saves")
    script = trial / "field-lamp.lua"
    fixture = field_fixture("field_lamp_journey.lua")
    for leg in ("stair", "yard", "journal"):
        script.write_text(f'field_lamp_leg="{leg}"\n' + fixture, encoding="utf-8")
        run_script(binary, web, seed, script, trial, "4500")
    result = saved_record(trial / "saves", "field_lamp_outcome")
    assert result["trials"] == ["lamp_flash", "lamp_flash", "no_charge"] and result["cell_j"] == 0
    readings = result["measurements"]
    assert readings[0]["place"] == "loc.stair" and readings[1]["place"] == readings[2]["place"]
    assert [(r["before_j"], r["after_j"]) for r in readings] == [(360, 180), (180, 0), (0, 0)]
    assert all(r["sight"] == "visible" and 60 <= r["cm"] <= 65 for r in readings)
    if witness_dir:
        (witness_dir / "field-lamp.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n")
    print("Field lantern · two 180 J releases at the stair and yard, then an empty cell", flush=True)


def bench_sight(binary, web, seed, profile, witness_dir, images=False):
    trial = profile / "sight"
    shutil.copytree(profile / "saves", trial / "saves")
    script = trial / "sight.lua"
    script.write_text("capture_sight_views=" + ("true" if images else "false") + "\n" + field_fixture("sight_journey.lua"),
                      encoding="utf-8")
    run_script(binary, web, seed, script, trial, "1200")
    result = saved_record(trial / "saves", "sight_witness")
    assert result["mass_g"] == 250 and result["final_millidegrees"] == 20957
    terminal = profile / "interrupted_sight"
    shutil.copytree(profile / "saves", terminal / "saves")
    script = terminal / "sight.lua"
    script.write_text("sight_interrupted=true\n" + field_fixture("sight_journey.lua"), encoding="utf-8")
    run_script(binary, web, seed, script, terminal, "4500")
    result["interrupted"] = saved_record(terminal / "saves", "sight_witness")
    if witness_dir:
        (witness_dir / "sight.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n")
    print("Bench sight · three offerings · only the uncovered vessel in view received 1,000 J", flush=True)


def glasswright_visit(binary, web, seed, profile, witness_dir, images=False):
    outcomes = {}
    for world in (seed, 51):
        trial = profile / f"glass-{world}"
        source = profile / "saves" if world == seed else fresh_bench(binary, web, world, profile)
        shutil.copytree(source, trial / "saves")
        script = trial / "glass.lua"
        for stage in ("learn", "measure"):
            script.write_text(f'glass_leg="{stage}"\nglass_images={str(images).lower()}\n' +
                              field_fixture("glass_journey.lua"), encoding="utf-8")
            run_script(binary, web, world, script, trial, "10000")
        row = saved_record(trial / "saves", "glass_result")
        outcomes[row["art"]] = row
    assert set(outcomes) == {"rune", "enchant"}
    assert outcomes["rune"]["order"] != outcomes["enchant"]["order"]
    if witness_dir:
        (witness_dir / "glasswright.json").write_text(json.dumps(outcomes, indent=2, sort_keys=True) + "\n")
    print("Glasswright · two learned vocabularies, four optical extinctions and two paid rubbings", flush=True)


def copyist_visit(binary, web, seed, profile, witness_dir, images=False):
    results = {}
    for world in (seed, 51):
        trial = profile/f"copyist-{world}"
        source = profile/"saves" if world == seed else fresh_bench(binary, web, world, profile)
        shutil.copytree(source, trial/"saves")
        script = trial/"copyhouse.lua"
        script.write_text('priority_leg="small"\n'+field_fixture("priority_journey.lua"), encoding="utf-8")
        run_script(binary, web, world, script, trial, "2000")
        for leg in ("borrow", "tune", "reply"):
            script.write_text(f'scribe_leg="{leg}"\nscribe_images={str(images).lower()}\n' +
                              field_fixture("scriptorium_journey.lua"), encoding="utf-8")
            run_script(binary, web, world, script, trial, "14000")
        result = saved_record(trial/"saves", "copyist_outcome")
        results[result["bank"]] = result
    assert set(results) == {"east","west"}
    assert {row["art"] for row in results.values()} == {"rune","enchant"}
    assert len({row["frequency_millihertz"] for row in results.values()}) == 1
    if witness_dir:
        (witness_dir/"copyist.json").write_text(json.dumps(results, indent=2, sort_keys=True)+"\n")
    print("Copying house · two parishes · same tuned bell · two strikes and one occupied reply per parish", flush=True)


def way_compact(binary,web,seed,profile,witness_dir,images=False):
    results={}
    text=field_fixture("way_journey.lua")
    for epoch in (seed,51):
        trial=profile/f"compact-{epoch}"
        src=profile/"saves" if epoch==seed else fresh_bench(binary,web,epoch,profile)
        shutil.copytree(src,trial/"saves")
        def leg(folder,name,control=False):
            script=folder/"road-compact.lua"
            script.write_text(f'way_leg="{name}"\nway_control={str(control).lower()}\nway_images={str(images).lower()}\n'+text,encoding="utf-8")
            run_script(binary,web,epoch,script,folder,"16000")
        leg(trial,"paper");leg(trial,"terms")
        twin=profile/f"compact-{epoch}-released";shutil.copytree(trial/"saves",twin/"saves")
        pair={}
        for folder,control in ((trial,False),(twin,True)):
            leg(folder,"road",control);leg(folder,"finish",control)
            result=saved_record(folder/"saves","way_result")
            pair["released" if control else "kept"]=result
        assert pair["kept"]["metres"]==pair["released"]["metres"]==5200
        assert not pair["kept"]["wounded"] and pair["released"]["wounded"]
        results[pair["kept"]["art"]]=pair
    assert set(results)=={"ritual","summon"}
    if witness_dir:
        (witness_dir/"compact.json").write_text(json.dumps(results,indent=2,sort_keys=True)+"\n")
    print("Threshold compact · two arts, same 5.2 km road · both sealed travellers avoided the matched injury",flush=True)


def parish_deed(binary, web, seed, profile, witness_dir, images=False):
    results = {}
    fixture = field_fixture("ink_journey.lua")
    for epoch in (seed, 51):
        trial = profile / f"deed-{epoch}"
        source = profile / "saves" if epoch == seed else fresh_bench(binary, web, epoch, profile)
        shutil.copytree(source, trial / "saves")
        for leg in ("borrow", "uncover", "retrieve"):
            script = trial / "deed.lua"
            script.write_text(f'ink_leg="{leg}"\nink_images={str(images).lower()}\n' + fixture, encoding="utf-8")
            run_script(binary, web, epoch, script, trial, "18000")
        result = saved_record(trial / "saves", "ink_result")
        assert result["donor_mg"] == 4 and result["washed_mg"] == result["binder_found"] == 2
        assert result["water_grams"] == (65 if result["art"] == "alchemy" else 40)
        results[result["art"]] = result
    assert set(results) == {"alchemy", "rune"}
    assert {r["solvent"] for r in results.values()} == {"water", "brine"}
    if witness_dir:
        (witness_dir / "ink.json").write_text(json.dumps(results, indent=2, sort_keys=True) + "\n")
    print("Parish deed · two donor inks separated; both named boundary stones returned a reading glass", flush=True)


def water_stair(binary, web, seed, profile, witness_dir, images=False):
    trial=profile/"stair"
    shutil.copytree(profile/"saves",trial/"saves")
    script=trial/"stair.lua"
    for leg in ("descend","draw","ascend"):
        script.write_text(f'stair_leg="{leg}"\nstair_images={str(images).lower()}\n'+field_fixture("stair_journey.lua"),encoding="utf-8")
        run_script(binary,web,seed,script,trial,"5200")
    row=saved_record(trial/"saves","stair_outcome")
    assert row["work_millijoules"]==142196 and row["line_mm"]==16000 and row["water_grams"]==1000
    if witness_dir:
        (witness_dir/"stair.json").write_text(json.dumps(row,indent=2,sort_keys=True)+"\n")
    print("Well house · walked 8 m below the chamber · 16 m of rope hauled · 1 litre delivered on two falls",flush=True)


def lunar_field(binary, web, profile, witness_dir):
    fixture = field_fixture("lunar_journey.lua")
    outcomes = {}
    for seed in (42, 43, 52):
        trial = profile / f"moon-{seed}"
        source = profile / "saves" if seed == 42 else fresh_bench(binary, web, seed, profile)
        shutil.copytree(source, trial / "saves")
        script = trial / "moon.lua"
        script.write_text(fixture, encoding="utf-8")
        run_script(binary, web, seed, script, trial, "7200")
        outcomes[str(seed)] = saved_record(trial / "saves", "moon_trial")
        if seed == 52:
            script.write_text('moon_leg="resume"\n' + fixture, encoding="utf-8")
            run_script(binary, web, seed, script, trial, "250")
    assert outcomes["42"]["status"] == "moon_faint" and outcomes["43"]["status"] == "moon_below"
    bright = outcomes["52"]
    assert bright["mark_cm"] > 0 and abs(bright["inferred_centideg"] - bright["alt_centideg"]) < 100
    if witness_dir:
        (witness_dir / "lunar.json").write_text(json.dumps(outcomes, indent=2, sort_keys=True) + "\n")
    print(f"Lunar rule · {bright['mark_cm']} cm · inferred {bright['inferred_centideg']/100:.2f}° · "
          f"ephemeris {bright['alt_centideg']/100:.2f}° · crescent and below-horizon controls", flush=True)


def observatory_night(binary, web, seed, profile, witness_dir):
    fixture = field_fixture("observatory_journey.lua")
    def play(starting, campaign_seed, leg):
        trial = profile / f"astrolabe-{campaign_seed}-{leg}"
        shutil.copytree(starting, trial / "saves")
        script = trial / "observer.lua"
        script.write_text(f'stars_leg="{leg}"\n' + fixture, encoding="utf-8")
        run_script(binary, web, campaign_seed, script, trial, "8500")
        return trial / "saves"
    records = {}
    for campaign_seed in (seed, 43):
        initial = profile / "saves"
        if campaign_seed != seed:
            initial = fresh_bench(binary, web, campaign_seed, profile)
        night = play(initial, campaign_seed, "prepare")
        powered = play(night, campaign_seed, "wind")
        outcomes = {leg: saved_record(play(powered if leg == "finish" else night, campaign_seed, leg), "star_outcome")
                    for leg in ("idle", "hand", "finish")}
        assert len({case["id"] for case in outcomes.values()}) == 1
        assert outcomes["idle"]["error_mdeg"] > 800
        assert max(outcomes[leg]["error_mdeg"] for leg in ("hand", "finish")) <= 800
        assert outcomes["hand"]["spent_mj"] == 0 and 90000 <= outcomes["finish"]["spent_mj"] < 93000
        records[outcomes["finish"]["art"]] = outcomes
    assert set(records) == {"rune", "enchant"}
    if witness_dir:
        (witness_dir / "sidereal.json").write_text(json.dumps(records, indent=2, sort_keys=True) + "\n")
    print("Sidereal drive · two campaign-specific arts · manual corrections and a restarted tracking spindle held the star.", flush=True)


def winter_commission(binary, web, seed, profile, witness_dir):
    fixture = field_fixture("priority_journey.lua")
    def run(leg, source):
        trial = profile / ("priority-" + leg)
        shutil.copytree(source, trial / "saves")
        script = trial / "commission.lua"
        script.write_text(f'priority_leg="{leg}"\n' + fixture, encoding="utf-8")
        run_script(binary, web, seed, script, trial, "6500")
        return trial / "saves"
    partial = run("small", profile / "saves")
    outcomes = {leg: saved_record(run(leg, partial), "guild_entry") for leg in ("early", "late")}
    early, late = outcomes["early"], outcomes["late"]
    assert early["id"] == late["id"] and early["binder"] == 1 and late["binder"] == 0
    assert early["first"] == 0 and late["first"] == late["opponent"] and late["rival_trials"] == 2
    assert early["rival_binder"] == 0 and late["rival_binder"] == 1
    assert early["filed"] < late["first_second"] < late["filed"]
    for outcome in outcomes.values():
        assert outcome["small_j"] == outcome["large_j"] == 1000 and outcome["read_sheets"]
    if witness_dir:
        (witness_dir / f"priority-{seed}.json").write_text(json.dumps(outcomes, indent=2, sort_keys=True) + "\n")
    print("Winter commission · two 1,000 J readings · first filer received the single binder award.", flush=True)


def kitchen_trial(binary, web, seed, profile, witness_dir):
    preparation = profile / "kitchen"
    shutil.copytree(profile / "saves", preparation / "saves")
    fixture = field_fixture("household_journey.lua")

    def play(directory, stage):
        script = directory / "kitchen_trial.lua"
        script.write_text(f'kitchen_stage="{stage}"\n' + fixture, encoding="utf-8")
        run_script(binary, web, seed, script, directory, "8000")

    play(preparation, "prepare")
    results = {}
    for mode in ("hand", "seal", "keeper"):
        branch = profile / ("kitchen_" + mode)
        shutil.copytree(preparation / "saves", branch / "saves")
        if mode == "seal":
            play(branch, "engage")
        play(branch, mode)
        results[mode] = saved_record(branch / "saves", "cook_trial" if mode == "keeper" else "serving_trial")
    hand, seal = results["hand"], results["seal"]
    for key in ("id", "clock", "water_ppm", "food_ppm", "water_g", "porridge_g", "manual_return_g"):
        assert hand[key] == seal[key], (key, hand[key], seal[key])
    assert hand["dose"]["water"]["gain"] == seal["dose"]["water"]["gain"] == 2200
    assert hand["dose"]["porridge"]["gain"] == seal["dose"]["porridge"]["gain"] == 2500
    assert hand["spring_j"] - seal["spring_j"] == 240 and hand["wear"] - seal["wear"] == 2
    assert results["keeper"]["meals"] == 1 and results["keeper"]["stored_portion_g"] == 120
    if witness_dir:
        (witness_dir / f"kitchen-{seed}.json").write_text(json.dumps(results, indent=2, sort_keys=True) + "\n")
    print("One breakfast · 200 g water and 120 g porridge by either route · seal drew 240 J.", flush=True)


def hearth_night(binary, web, seed, profile, witness_dir):
    results = {}
    fixture = field_fixture("hearth_night.lua")
    for plan in ("supplied", "bare"):
        trial = profile / plan
        shutil.copytree(profile / "saves", trial / "saves")
        script = trial / "hearth_night.lua"
        script.write_text(f'heating_plan="{plan}"\n' + fixture, encoding="utf-8")
        run_script(binary, web, seed, script, trial, "9000")
        results[plan] = saved_record(trial / "saves", "night_trial")

    warm, cold = results["supplied"], results["bare"]
    assert warm["id"] == cold["id"] and warm["alive"] and not cold["alive"]
    assert warm["source"] == "anchor" and cold["source"] == "manual"
    assert warm["warm_minutes"] == warm["rest_minutes"] > 12 * 60
    assert warm["minimum_deci_c"] >= 80 and cold["morning_deci_c"] < 0
    assert warm["heat_kj"] == warm["charge_kj"] > cold["heat_kj"] > 0
    assert warm["morning_research_seconds"] == 120 and cold["morning_research_seconds"] == 0
    kitchen = profile / "thaw"
    shutil.copytree(profile / "saves", kitchen / "saves")
    script = kitchen / "hearth_snow.lua"
    for stage in ("first", "resumed"):
        script.write_text(f'snow_stage="{stage}"\n' + field_fixture("hearth_snow.lua"), encoding="utf-8")
        run_script(binary, web, seed, script, kitchen, "9000")
    first, resumed = (saved_record(kitchen / "saves", "snow_" + key) for key in ("first", "resumed"))
    assert first["after"] == resumed["before"]
    results["snow"] = [first["before"], first["after"], resumed["after"], resumed["cup"]]
    if witness_dir:
        (witness_dir / f"hearth-{seed}.json").write_text(json.dumps(results, indent=2, sort_keys=True) + "\n")
    print(f"Winter night · {warm['rest_minutes']} min · tower at sunrise {warm['morning_deci_c']/10:.1f} °C.", flush=True)


def first_morning(binary, web, witness_dir):
    seed = 1519
    with tempfile.TemporaryDirectory(prefix="zauberer-morning-") as tmp:
        profile = Path(tmp)
        fixture = (ROOT / "game/tests/playtest.lua").read_text(encoding="utf-8")
        script = profile / "morning.lua"
        for stage in ("opening", "resume"):
            script.write_text(f'test_morning_leg="{stage}"\n' + fixture, encoding="utf-8")
            run_script(binary, web, seed, script, profile, "4000")
        record = saved_record(profile / "saves", "winter_morning")
        assert record["charge_j"] == 1000 and record["meal"] and record["paused_components"] == 2
        if witness_dir:
            witness_dir.mkdir(parents=True, exist_ok=True)
            (witness_dir / f"morning-{seed}.json").write_text(json.dumps(record, indent=2, sort_keys=True) + "\n")
        print(f"Winter morning · seed {seed} · half-composed spell resumed and delivered 1,000 J.", flush=True)


def exercise(binary, web, seed, mode, witness_dir, bench_save):
    with tempfile.TemporaryDirectory(prefix="zauberer-journey-") as tmp:
        profile = Path(tmp)
        scenario = profile / "campaign_qualification.lua"
        content = (ROOT / "game/tests/playtest.lua").read_text(encoding='utf-8')
        prefix = 'test_vow="' + mode + '"\n' if mode in VOWS else ""
        if mode == "expedition" and seed in (42,1234567):
            prefix = 'test_rival="' + ("rubbing" if seed == 42 else "fee") + '"\n'
        if mode == "bench":
            prefix = "test_stop_at_bench=true\n"
        saves = profile / "saves"
        frames = "39000" if mode in VOWS else "13000"
        if mode == "rescue":
            scenario.write_text('test_rescue_leg="lower"\n' + prefix + content, encoding="utf-8")
            run_script(binary,web,seed,scenario,profile,frames)
            prefix = 'test_rescue_leg="home"\n' + prefix
        scenario.write_text(prefix + content + "\n" + (ROOT / "tests/campaign_witness.lua").read_text(encoding="utf-8"), encoding="utf-8")
        run_script(binary,web,seed,scenario,profile,frames)
        facts = saved_record(saves, "campaign_witness")
        assert facts["alive"] and facts["home"] and facts["won"] == (mode in VOWS)
        if witness_dir:
            witness_dir.mkdir(parents=True, exist_ok=True)
            (witness_dir / f"{mode}-{seed}.json").write_text(json.dumps(facts, indent=2, sort_keys=True) + "\n")
        if mode == "expedition" and seed == 42:
            hearth_night(binary, web, seed, profile, witness_dir)
            hand_care(binary, web, seed, profile, witness_dir)
            scout_road(binary, web, seed, profile, witness_dir)
            winter_garden(binary, web, seed, profile, witness_dir)
            kitchen_trial(binary, web, seed, profile, witness_dir)
        if mode == "bench":
            winter_commission(binary, web, seed, profile, witness_dir)
            observatory_night(binary, web, seed, profile, witness_dir)
            lunar_field(binary, web, profile, witness_dir)
            copyist_visit(binary, web, seed, profile, witness_dir)
            water_stair(binary, web, seed, profile, witness_dir)
            way_compact(binary, web, seed, profile, witness_dir)
            parish_deed(binary, web, seed, profile, witness_dir)
            glasswright_visit(binary, web, seed, profile, witness_dir)
            bench_sight(binary, web, seed, profile, witness_dir)
            field_lantern(binary, web, seed, profile, witness_dir)
            proof_fork(binary, web, seed, profile, witness_dir)
        if mode == "bench" and bench_save:
            bench_save.mkdir(parents=True, exist_ok=True)
            for src in saves.glob("*.engb"):
                if src.name != "campaign_witness.engb":
                    shutil.copyfile(src, bench_save / src.name)
        print(f"{'WASM' if web else 'Native'} · {mode} · seed {seed} passed.", flush=True)


def mortality(binary, web, bed_save):
    with tempfile.TemporaryDirectory(prefix="zauberer-mortality-") as tmp:
        profile = Path(tmp)
        fixture = (ROOT / "tests/mortality.lua").read_text(encoding='utf-8')
        for stage in ("before", "die", "rebirth"):
            script = profile / f"{stage}.lua"
            script.write_text(f'mortality_stage="{stage}"\n' + fixture,encoding="utf-8")
            run_script(binary,web,42,script,profile,"500")
            if stage == "before" and bed_save:
                bed_save.mkdir(parents=True,exist_ok=True)
                for src in (profile / "saves").glob("living_*.engb"):
                    shutil.copyfile(src, bed_save / src.name)
        print("Terminal campaign survived restart and the next mage received a new world.", flush=True)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    host = p.add_mutually_exclusive_group(required=True)
    host.add_argument("game", nargs="?", type=Path)
    host.add_argument("--web", type=Path, help="Packaged Emscripten distribution")
    p.add_argument("--seeds", nargs="*", type=int, default=[42, 1234567])
    p.add_argument("--vows", nargs="*", choices=VOWS, default=VOWS)
    p.add_argument("--witness-dir", type=Path, help="Write quantized world and outcome records")
    p.add_argument("--bench-save", type=Path, help="Also prepare a real checkpoint for browser input tests")
    p.add_argument("--mortality", action="store_true", help="Exercise death and rebirth across three processes")
    p.add_argument("--bed-save", type=Path, help="Export a living bedchamber checkpoint for a browser death test")
    args = p.parse_args()
    scenarios = [(seed, "expedition") for seed in args.seeds]
    scenarios.extend((7201 + VOWS.index(vow) * 1877, vow) for vow in args.vows)
    if args.bench_save:
        scenarios.append((42, "bench"))
    if 42 in args.seeds:
        first_morning(args.game.resolve() if args.game else None, args.web.resolve() if args.web else None, args.witness_dir)
    if args.mortality or args.bed_save:
        mortality(args.game.resolve() if args.game else None,args.web.resolve() if args.web else None,args.bed_save)
    for seed, mode in scenarios:
        exercise(args.game.resolve() if args.game else None, args.web.resolve() if args.web else None,
                 seed, mode, args.witness_dir, args.bench_save)
