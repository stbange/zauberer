#!/usr/bin/env python3
"""Replay a retained failed journey from its original checkpoint."""
import argparse
import json
from pathlib import Path
import shutil
import tempfile

from playtest import run_script
from playtest_failures import PlaytestFailure, copy_saves


def replay(folder, binary=None, web=None, failure_dir=None):
    info = json.loads((folder / "failure.json").read_text(encoding="utf-8"))
    with tempfile.TemporaryDirectory(prefix="zauberer-reproduce-") as tmp:
        profile = Path(tmp)
        copy_saves(folder / "starting-saves", profile / "saves")
        script = profile / "replay.lua"
        shutil.copyfile(folder / "replay.lua", script)
        run_script(binary, web, info["seed"], script, profile, str(info["frame_limit"]),
                   failure_dir=failure_dir, instrument=False)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("record", type=Path)
    host = parser.add_mutually_exclusive_group(required=True)
    host.add_argument("--game", type=Path)
    host.add_argument("--web", type=Path)
    args = parser.parse_args()
    try:
        replay(args.record.resolve(), args.game.resolve() if args.game else None,
               args.web.resolve() if args.web else None)
    except PlaytestFailure as failure:
        print(failure)
        raise SystemExit(1)
    print("The recorded journey now passes.")
