#!/usr/bin/env python3
"""Compare the same physical inset at the same angle before and after its optical rotation expires."""
import argparse
from pathlib import Path
import shutil
import sys
import tempfile

from PIL import Image, ImageChops
from reference_views import capture_camera

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import glasswright_visit


def capture(game, trials, out):
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="zauberer-divided-glass-") as scratch:
        for name, world, shot in (("clear", 42, "clear"), ("crown", 42, "short"),
                                  ("faded", 42, "faded"), ("sheaf", 51, "long")):
            source = trials / f"glass-{world}" / "saves"
            profile = Path(scratch) / name
            slots = profile / "saves"
            slots.mkdir(parents=True)
            for slot in ("living_a", "living_b"):
                shutil.copyfile(source / f"glass_image_{shot}.engb", slots / f"{slot}.engb")
            for quire in source.glob("paper_*.engb"):
                shutil.copyfile(quire, slots / quire.name)
            capture_camera(game, profile, out, "glass-" + name, 'Packs.by_id.glasswright.inspect(Interface.run,"glasswright")')
    with Image.open(out / "glass-crown.png") as first, Image.open(out / "glass-faded.png") as last:
        diff = ImageChops.difference(first.convert("L"), last.convert("L"))
        reference = sum(diff.crop((411, 268, 456, 316)).histogram()[32:])
        inset = sum(diff.crop((486, 257, 551, 315)).histogram()[32:])
        assert reference < 28 and inset > 700, (reference, inset)
    print(f"135° at a fixed exposure · {inset} changed inset pixels and {reference} changed reference pixels", flush=True)


def run(game, save, out):
    with tempfile.TemporaryDirectory(prefix="zauberer-glass-tower-") as folder:
        trials = Path(folder)
        shutil.copytree(save, trials / "saves")
        glasswright_visit(game, None, 42, trials, None, True)
        capture(game, trials, out)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    for key in ("game", "save", "out"):
        parser.add_argument("--" + key, type=lambda p: Path(p).resolve(), required=True)
    run(**vars(parser.parse_args()))
