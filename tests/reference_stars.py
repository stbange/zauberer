#!/usr/bin/env python3
"""Measure the image of the same star on the wire, after drift, and behind a closed shutter."""
import argparse
from pathlib import Path
import shutil
import sys
import tempfile

from PIL import Image
from reference_views import capture_camera

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import field_fixture, run_script


def point(path):
    with Image.open(path) as source:
        im = source.convert("RGB")
        return [(x, y) for x in range(434, 635) for y in range(171, 372)
                if (x-534)**2 + (y-271)**2 < 100**2 and min(im.getpixel((x, y))) > 160]


def capture(game, save, out):
    out.mkdir(parents=True, exist_ok=True)
    journey = field_fixture("observatory_journey.lua")
    close = (ROOT/"tests/journey_controls.lua").read_text(encoding="utf-8") + """
function playtest_frame(f) advance(function()
    inspect(0,-3.75,"window");label("do.shutters");assert(ui.flush())
    game.state.playtest_done=true end,f) end
function playtest_verify() assert(game.state.playtest_done) end
"""
    with tempfile.TemporaryDirectory(prefix="zauberer-star-images-") as directory:
        root = Path(directory)
        for view, leg in (("center", "prepare"), ("drift", "idle"), ("shut", None)):
            profile = root/view
            shutil.copytree(save if view == "center" else root/"center/saves", profile/"saves")
            script = profile/"turn.lua"
            script.write_text(f'stars_leg="{leg}"\n' + journey if leg else close, encoding="utf-8")
            run_script(game, None, 42, script, profile, "8500")
            capture_camera(game, profile, out, "star-" + view, "ObservatoryArt.look()")
    center, drift, shut = (point(out/f"star-{view}.png") for view in ("center", "drift", "shut"))
    assert 8 <= len(center) < 120 and 8 <= len(drift) < 120 and not shut
    def mean_x(cloud):
        return sum(x for x, _ in cloud) / len(cloud)
    shift = mean_x(drift) - mean_x(center)
    assert 40 < shift < 75, shift
    print(f"Equatorial sight · star moved {shift:.1f} pixels across the wire in half an hour")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    for key in ("game", "save", "out"):
        parser.add_argument("--"+key, required=True, type=lambda p: Path(p).resolve())
    args = parser.parse_args()
    capture(args.game, args.save, args.out)
