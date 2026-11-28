#!/usr/bin/env python3
"""Photograph the same authored glass before and after moving its opaque sight hood."""
import argparse
from pathlib import Path
import shutil
import sys
import tempfile

from PIL import Image, ImageChops
from reference_views import capture_camera

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import bench_sight


def run(game, saves, out):
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="zauberer-sight-hood-") as folder:
        trial = Path(folder)
        shutil.copytree(saves, trial / "saves")
        bench_sight(game, None, 42, trial, None, images=True)
        for name in ("covered", "open"):
            profile = trial / name
            slots = profile / "saves"
            slots.mkdir(parents=True)
            source = trial / "sight/saves"
            for slot in ("living_a", "living_b"):
                shutil.copyfile(source / f"sight_image_{name}.engb", slots / f"{slot}.engb")
            for leaf in source.glob("paper_*.engb"):
                shutil.copyfile(leaf, slots / leaf.name)
            capture_camera(game, profile, out, "sight-" + name, "eng.camera.look_at(2.96,1.24,-.49,3.07,1.055,-.85)")
    with Image.open(out / "sight-covered.png") as dark, Image.open(out / "sight-open.png") as clear:
        change = ImageChops.difference(dark.convert("L"), clear.convert("L"))
        foreground = sum(change.crop((300, 210, 680, 407)).histogram()[18:])
        assert foreground > 2000, foreground
        print(f"Moving the pewter hood changed {foreground} foreground pixels at a fixed camera", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    for key in ("game", "save", "out"):
        parser.add_argument("--" + key, required=True, type=lambda p: Path(p).resolve())
    args = parser.parse_args()
    run(args.game, args.save, args.out)
