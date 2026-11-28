#!/usr/bin/env python3
"""Edit, remove and reinstall loose gameplay content in the delivered binary."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import struct
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import run_script


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def check(game, web, report=None):
    with tempfile.TemporaryDirectory(prefix="zauberer-lamplighter-") as temp:
        base = Path(temp)
        dist = base / "dist"
        if web:
            shutil.copytree(web, dist)
            host = dist / "zauberer.wasm"
            package, binary = dist, None
        else:
            dist.mkdir()
            source = game.parent
            data = source / "game" if (source / "game").is_dir() else ROOT / "game"
            shutil.copytree(data, dist / "game")
            for directory in ("shaders", "lua/eng"):
                src = source / directory
                shutil.copytree(src if src.is_dir() else ROOT / "engine" / directory, dist / directory)
            host = dist / game.name
            shutil.copy2(game, host)
            for suffix in ("*.dll", "*.dylib"):
                for lib in source.glob(suffix):
                    shutil.copy2(lib, dist)
            package, binary = None, host
        original_hash = digest(host)
        data, profiles = dist / "game", base / "campaigns"
        pack = data / "packs/lamplighter"
        module_list = data / "scripts/modules.list"
        module_contents = module_list.read_text(encoding="utf-8")
        manifest = dist / "manifest.json"
        manifest_text = manifest.read_text(encoding="utf-8") if web else None
        script_text = (ROOT / "tests/lamplighter_game.lua").read_text(encoding="utf-8")

        def run(stage, profile_name, expected):
            profile = profiles / profile_name
            profile.mkdir(parents=True, exist_ok=True)
            script = profile / "lamp_trial.lua"
            script.write_text(f'lamp_stage="{stage}"\nexpected_flash={expected}\n' + script_text, encoding="utf-8")
            run_script(binary, package, 42, script, profile, "5000")
            raw = (profile / "saves/lamp_result.engb").read_bytes()
            size, = struct.unpack_from("<I", raw, 8)
            assert size == len(raw) - 12
            return json.loads(raw[12:])

        first = run("fresh", "original", 180)
        module_list.write_text(module_contents.replace("packs/lamplighter/rules.lua", "#packs/lamplighter/rules.lua"), encoding="utf-8")
        pack.rename(base / "removed")
        if web:
            paths = json.loads(manifest_text)["files"]
            manifest.write_text(json.dumps({"files": [p for p in paths if not p.startswith("game/packs/lamplighter/")]}), encoding="utf-8")
        absent = run("absent", "original", 180)
        assert absent["id"] == first["id"]
        (base / "removed").rename(pack)
        rules = pack / "rules.lua"
        source = rules.read_text(encoding="utf-8")
        assert source.count("flash_lumens=180") == 1
        rules.write_text(source.replace("flash_lumens=180", "flash_lumens=312"), encoding="utf-8")
        module_list.write_text(module_contents, encoding="utf-8")
        if web:
            manifest.write_text(manifest_text, encoding="utf-8")
        restored = run("restored", "original", 180)
        edited = run("fresh", "edited", 312)
        assert restored["id"] == first["id"] and edited["lux_at_one"] > first["lux_at_one"]
        assert original_hash == digest(host)
        if report:
            report.parent.mkdir(parents=True, exist_ok=True)
            report.write_text(json.dumps({"original": first, "edited": edited, "restored": restored}, indent=2), encoding="utf-8")
        print(f"{host.name} unchanged · {first['lux_at_one']} to {edited['lux_at_one']} lx at one metre · saved lamp restored")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    host = parser.add_mutually_exclusive_group(required=True)
    host.add_argument("--game", type=Path)
    host.add_argument("--web", type=Path)
    parser.add_argument("--report", type=Path)
    a = parser.parse_args()
    check(a.game.resolve() if a.game else None, a.web.resolve() if a.web else None, a.report)
