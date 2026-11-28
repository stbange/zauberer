#!/usr/bin/env python3
"""Create the ordinary saved positions used for renderer measurements."""
import argparse
from pathlib import Path
import shutil
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import field_fixture, run_script
from playtest_failures import copy_saves

VALLEY = ("tower", "bridge", "village", "bank")
FRONTIERS = ("heaven", "hell", "order", "chaos", "magic", "mundane")


def export(profile, site, out):
    folder = out / site / "saves"
    folder.mkdir(parents=True, exist_ok=True)
    for name in ("living_a.engb", "living_b.engb"):
        shutil.copyfile(profile / "saves" / f"view_{site}.engb", folder / name)
    for page in (profile / "saves").glob("paper_*.engb"):
        shutil.copyfile(page, folder / page.name)


def prepare(binary, web, start, out):
    fixture = field_fixture("profile_sites.lua")
    with tempfile.TemporaryDirectory(prefix="zauberer-sites-") as scratch:
        root = Path(scratch)
        def reach(site, source):
            profile = root / site
            copy_saves(source, profile / "saves")
            script = profile / "walk_to_view.lua"
            script.write_text(f'site_name="{site}"\n' + fixture, encoding="utf-8")
            run_script(binary, web, 42, script, profile, "6000")
            return profile
        valley = reach("valley", start)
        for site in VALLEY:
            export(valley, site, out)
        for site in FRONTIERS:
            export(reach(site, out / "bank/saves"), site, out)
    print("Saved the tower, bridge, village, bank and six frontier views.")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    target = ap.add_mutually_exclusive_group(required=True)
    target.add_argument("--game", type=Path)
    target.add_argument("--web", type=Path)
    ap.add_argument("--save", required=True, type=Path)
    ap.add_argument("--out", required=True, type=Path)
    args = ap.parse_args()
    prepare(args.game.resolve() if args.game else None, args.web.resolve() if args.web else None,
            args.save.resolve(), args.out.resolve())
