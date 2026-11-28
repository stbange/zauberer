#!/usr/bin/env python3
"""Capture the genuine daytime, firelit and spent-hearth states from the native OpenGL renderer."""
import argparse
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import field_fixture, run_script


CAMERA = {
    "daylight": (.12, 1.62, -2.61, -.9, -.28, -30),
    "firelit": (-1.38, 1.51, .68, -3.45, .80, -.73),
    "extinguished": (-1.38, 1.51, .68, -3.45, .80, -.73),
    "receiver": None,
}


def capture_camera(binary, profile, out, name, operation):
    director = profile / "camera.lua"
    director.write_text(f"function director_camera() {operation} end\n", encoding="utf-8")
    with tempfile.TemporaryDirectory() as shots:
        cmd = [str(binary), "--profile", str(profile), "--seed", "42", "--director", str(director),
               "--frames", "18", "--screenshot-at", ".12", "--out-dir", shots,
               "--width", "960", "--height", "600", "--clean-feed"]
        if not (binary.parent / "game/scripts/modules.list").is_file():
            cmd.extend(["--game", str(ROOT / "game"), "--repo-root", str(ROOT / "engine")])
        subprocess.run(cmd, cwd=profile, check=True, capture_output=True, timeout=90)
        source, = Path(shots).glob("*_shot_01.png")
        shutil.copyfile(source, out / f"{name}.png")


def capture(binary, profile, out, name):
    operation = "InstrumentArt.read_receiver(1)"
    if CAMERA[name]:
        coordinates = ",".join(str(v) for v in CAMERA[name])
        operation = f"eng.camera.look_at({coordinates})"
    capture_camera(binary, profile, out, name, operation)


def run(binary, saves, out):
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="zauberer-visual-") as scratch:
        profile = Path(scratch)
        shutil.copytree(saves, profile / "saves")
        fixture = field_fixture("reference_lighting.lua")
        for stage in ("daylight", "firelit", "extinguished"):
            script = profile / "prepare_light.lua"
            script.write_text(f'light_stage="{stage}"\n' + fixture, encoding="utf-8")
            run_script(binary, None, 42, script, profile, "6000")
            capture(binary, profile, out, stage)
            if stage == "daylight":
                capture(binary, profile, out, "receiver")
    images = {name: Image.open(out / f"{name}.png").convert("RGB") for name in CAMERA}
    for name, im in images.items():
        assert im.size == (960, 600) and min(ImageStat.Stat(im).stddev) > 4, name
    lit, dark = (images[name].crop((175, 115, 825, 565)) for name in ("firelit", "extinguished"))
    difference = ImageChops.subtract(lit.getchannel("R"), dark.getchannel("R"))
    brighter = sum(difference.histogram()[13:])
    assert brighter > 4000, f"Fire only brightened {brighter} stone and iron pixels"
    gauge = images["receiver"].convert("L")
    readable = 0
    for x in range(496, 511, 2):
        column = [gauge.getpixel((x, y)) for y in range(218, 395)]
        ranked = sorted(column)
        if ranked[-19] - ranked[18] >= 55:
            threshold = (ranked[-19] + ranked[18]) / 2
            bars = sum(a >= threshold > b for a, b in zip(column, column[1:]))
            if bars >= 9:
                readable += 1
    assert readable >= 3, "The 25 mL graduations have lost contrast at the inspection distance"
    print(f"Four 960×600 native references · readable receiver graduations · {brighter} pixels brightened by the hearth.")


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--game", type=Path, required=True)
    cli.add_argument("--save", type=Path, required=True, help="Checkpoint exported by tools/playtest.py --bench-save")
    cli.add_argument("--out", type=Path, required=True)
    args = cli.parse_args()
    run(args.game.resolve(), args.save.resolve(), args.out.resolve())
