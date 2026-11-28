#!/usr/bin/env python3
"""Launch and test a freshly unpacked distribution without accessing a source asset tree."""
import argparse
from array import array
import hashlib
import json
import math
import os
from pathlib import Path
import platform
import shutil
import struct
import subprocess
import sys
import tempfile
import wave

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import run_script, saved_record
from playtest_failures import copy_saves, revision


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def band_fraction(samples, hz):
    angle = 2 * math.pi * hz / 48000
    power = sum(v*v for v in samples)
    assert power > .0001, "Packaged sound produced silence"
    cosine = sum(v * math.cos(angle*i) for i, v in enumerate(samples))
    sine = sum(v * math.sin(angle*i) for i, v in enumerate(samples))
    return 2 * (cosine*cosine + sine*sine) / (len(samples)*power)


def mix(probe, data, dest):
    subprocess.run([str(probe), "--mix-package-wind", str(data), str(dest)], check=True, cwd=dest.parent)
    values = array("f")
    values.frombytes(dest.read_bytes())
    assert len(values) == 96000, f"Unexpected sample count {len(values)}"
    mono = [(left+right)*.5 for left,right in zip(values[::2],values[1::2])]
    return band_fraction(mono, 997)


def change_wind(path):
    with wave.open(str(path), "wb") as stream:
        stream.setparams((1, 2, 48000, 48000, "NONE", "not compressed"))
        stream.writeframes(b"".join(struct.pack("<h", round(7500*math.sin(2*math.pi*997*i/48000))) for i in range(48000)))


def start(game, profile, cwd):
    return subprocess.run([str(game), "--profile", str(profile), "--headless", "--frames", "3"],
                          cwd=cwd, capture_output=True, text=True, errors="replace", timeout=90)


def qualify(archive, tests, out, coverage):
    with tempfile.TemporaryDirectory(prefix="zauberer-archive-") as tmp:
        root = Path(tmp)
        distribution = root / "Zauberer portable"
        distribution.mkdir()
        shutil.unpack_archive(str(archive), str(distribution))
        suffix = ".exe" if os.name == "nt" else ""
        game = distribution / ("zauberer" + suffix)
        probe, = [p for p in tests.rglob("za_host_tests" + suffix) if p.is_file()]
        original_hash = sha(game)
        work, profile, data = root / "unrelated working directory", root / "tower saves", distribution / "game"
        work.mkdir()
        notices = ["LICENSE", "LICENSE-ART.md", "notices/engine-MIT.txt", "notices/THIRD_PARTY_NOTICES.md",
                   "game/assets/ART-CREDITS.md", "game/assets/audio/CREDITS.md"]
        assert all((distribution / name).stat().st_size > 0 for name in notices)
        boot = start(game, profile, work)
        assert boot.returncode == 0, boot.stderr
        assert (profile / ".zauberer.lock").is_file()
        copy_saves(ROOT / "tests/fixtures/winter-v1", profile / "saves")
        migrate = profile / "check_migration.lua"
        migrate.write_bytes((ROOT / "tests/release_migration.lua").read_bytes())
        run_script(game, None, 1519, migrate, profile, "8")
        first = saved_record(profile / "saves", "release_migration")
        new_slot = profile / "saves/living_b.engb"
        assert new_slot.read_bytes()[12:14] == b"Z2"
        new_slot.write_bytes(new_slot.read_bytes()[:37])
        run_script(game, None, 1519, migrate, profile, "8")
        assert saved_record(profile / "saves", "release_migration") == first
        # A source module can be repaired in an extracted installation.
        module = data / "scripts/life.lua"
        aside = root / "life.lua"
        module.rename(aside)
        missing = start(game, root / "failed boot", work)
        assert missing.returncode != 0 and "Missing game module" in missing.stderr + missing.stdout
        aside.rename(module)
        assert start(game, root / "repaired boot", work).returncode == 0
        # Check what the player actually reads after editing the loose language file.
        language = data / "locales/en.json"
        catalog = json.loads(language.read_text(encoding="utf-8"))
        assert catalog["loc.case"] == "Keepsake case"
        catalog["loc.case"] = "Carved travelling case"
        language.write_text(json.dumps(catalog, ensure_ascii=False), encoding="utf-8")
        visitor = root / "fresh mage"
        visitor.mkdir()
        check = visitor / "read_case.lua"
        check.write_text("""
function playtest_frame()
    assert(Interface.choose(-1));assert(Interface.view().title=="Carved travelling case")
    assert(eng.audio.play(Sounds.winter_wind)>0)
    game.state.playtest_done=true
end
function playtest_verify() assert(game.state.playtest_done) end
""", encoding="utf-8")
        run_script(game, None, 1519, check, visitor, "8")
        original = mix(probe, data, root / "original.pcm")
        change_wind(data / "assets/audio/winter_wind.wav")
        altered = mix(probe, data, root / "edited.pcm")
        assert original < .10 and altered > .93, (original, altered)
        assert sha(game) == original_hash
        assert not any(work.iterdir()) and not (data / "saves").exists() and not (distribution / "saves").exists()
        report = {"distribution": archive.name, "system": platform.platform(), "architecture": platform.machine(),
                  "commit": revision(ROOT), "engine": revision(ROOT / "engine"),
                  "archive_sha256": sha(archive), "executable_sha256": original_hash, "notices": notices,
                  "migration_and_recovery": first, "wind_fraction_at_997_hz": [round(original, 7), round(altered, 7)],
                  "read_after_edit": "Carved travelling case", "missing_module_recovered": True}
        if coverage:
            report["independent_unit_coverage"] = {}
            for group in ("c", "lua"):
                group_data = json.loads((coverage / (group + "-coverage.json")).read_text(encoding="utf-8"))
                report["independent_unit_coverage"][group] = {k:group_data[k] for k in ("hit","total")}
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"{archive.name}: older campaign resumed at revision 39, torn checkpoint recovered, edited wind {altered:.1%} at 997 Hz.")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--archive", type=Path, required=True)
    ap.add_argument("--test-build", type=Path, required=True)
    ap.add_argument("--report", type=Path, required=True)
    ap.add_argument("--coverage", type=Path)
    args = ap.parse_args()
    qualify(args.archive.resolve(), args.test_build.resolve(), args.report.resolve(), args.coverage)
