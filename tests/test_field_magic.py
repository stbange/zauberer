#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Discover, apply, save and recover a field working in a delivered game."""
import argparse
from pathlib import Path
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from playtest import field_fixture, run_script, saved_record


def qualify(game, web):
    with tempfile.TemporaryDirectory(prefix="zauberer-field-magic-") as directory:
        profile = Path(directory)
        fixture = field_fixture("field_magic_journey.lua")
        for stage in ("discover", "resume"):
            script = profile / f"field_magic_{stage}.lua"
            script.write_text(f'field_stage="{stage}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 42, script, profile, "6000")
        result = saved_record(profile / "saves", "field_magic_witness")
        assert result["integrity"] == 68 and len(result["learned"]) == 4
        print(f"Seed {result['seed']} · both field leaves read · {result['law']} applied and resumed · {result['integrity']} integrity.")
        carpet = profile / "carpet"
        carpet.mkdir()
        for stage in ("carpet_setup", "carpet_launch", "carpet_resume"):
            script = carpet / f"{stage}.lua"
            script.write_text(f'field_stage="{stage}"\n' + fixture, encoding="utf-8")
            run_script(game, web, 493, script, carpet, "6000")
        print("Seed 493 · loaded carpet crossed the ford across a restart · dry landing and swim to shore passed.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    input_kind = parser.add_mutually_exclusive_group(required=True)
    input_kind.add_argument("--game", type=lambda value: Path(value).resolve())
    input_kind.add_argument("--web", type=lambda value: Path(value).resolve())
    options = parser.parse_args()
    qualify(options.game, options.web)
