#!/usr/bin/env python3
"""Render a measured donor strip, the same erased deed twice, its open cache and its recovered glass."""
import argparse
from pathlib import Path
import shutil
from statistics import median
import sys
import tempfile

from PIL import Image, ImageChops
from reference_views import capture_camera

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import parish_deed


def capture_deed(game, journeys, out):
    out.mkdir(parents=True, exist_ok=True)
    cases = {
        "desk": ("42", "strip", "eng.camera.look_at(2.12,1.49,.96,3.34,.97,.46)"),
        "stone": ("42", "stone", "local s=Interface.run local x,z=Inkbench.marker(s,s.world.inkcache) "
                                 "eng.camera.look_at(x-.18,-7.44,z+1.20,x,-7.53,z)"),
        "strip": ("42", "strip", 'InkArt.inspect(Interface.run,"ink_stripboard")'),
        "revealed": ("42", "revealed", 'InkArt.inspect(Interface.run,"vellum")'),
        "faded": ("42", "faded", 'InkArt.inspect(Interface.run,"vellum")'),
        "cache": ("42", "cache", "local s=Interface.run local x,z=Inkbench.marker(s,s.world.inkcache) "
                                 "eng.camera.look_at(x-.43,-7.14,z+.79,x+.09,-7.62,z)"),
        "lens": ("42", "lens", 'InkArt.inspect(Interface.run,"ink_glass")'),
    }
    with tempfile.TemporaryDirectory(prefix="zauberer-deed-film-") as folder:
        for name, (epoch, slot, camera) in cases.items():
            origin = journeys / f"deed-{epoch}" / "saves"
            profile = Path(folder) / name
            slots = profile / "saves"
            slots.mkdir(parents=True)
            for key in ("living_a", "living_b"):
                shutil.copyfile(origin / f"ink_image_{slot}.engb", slots / f"{key}.engb")
            for page in origin.glob("paper_*.engb"):
                shutil.copyfile(page, slots / page.name)
            capture_camera(game, profile, out, "ink-" + name, camera)
    with Image.open(out / "ink-revealed.png") as lit, Image.open(out / "ink-faded.png") as pale:
        field = (170, 290, 803, 520)
        diff = ImageChops.difference(lit.convert("RGB").crop(field), pale.convert("RGB").crop(field)).convert("L")
        changed = sum(diff.histogram()[14:])
        assert changed > 1000, f"Only {changed} pixels distinguish the returning text"
    def pitch(filename, column, top, bottom):
        with Image.open(out / filename) as image:
            gray = image.convert("L")
            values = [gray.getpixel((column, y)) for y in range(top, bottom)]
        marks = [y for y, (a, b) in enumerate(zip(values, values[1:])) if a >= 40 > b]
        assert len(marks) >= 6, (filename, marks)
        return median(b - a for a, b in zip(marks, marks[1:]))
    ratio = pitch("ink-lens.png", 517, 206, 392) / pitch("ink-strip.png", 513, 213, 394)
    assert 2.38 < ratio < 2.66, ratio
    print(f"Parish deed · {changed} returning ink pixels · the mounted glass enlarged 5 mm intervals {ratio:.2f}×", flush=True)


def run(game, save, out):
    with tempfile.TemporaryDirectory(prefix="zauberer-parish-deed-") as folder:
        journey = Path(folder)
        shutil.copytree(save, journey / "saves")
        parish_deed(game, None, 42, journey, None, True)
        capture_deed(game, journey, out)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    for key in ("game", "save", "out"):
        parser.add_argument("--" + key, type=lambda p: Path(p).resolve(), required=True)
    run(**vars(parser.parse_args()))

