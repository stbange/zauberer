#!/usr/bin/env python3
"""Photograph the clerk's winter register before filing and after the wax is set."""
import argparse
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import field_fixture, run_script


def capture(game, save, output):
    fixture = field_fixture("priority_journey.lua")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="zauberer-guild-") as directory:
        profile = Path(directory)
        saves = profile / "saves"
        shutil.copytree(save, saves)
        for leg in ("small", "early"):
            script = profile / "visit.lua"
            script.write_text(f'priority_leg="{leg}"\ncapture_guild_views=true\n' + fixture, encoding="utf-8")
            run_script(game, None, 42, script, profile, "6500")
        for label in ("unsealed", "sealed"):
            snapshot = profile / label
            (snapshot / "saves").mkdir(parents=True)
            for name in ("living_a", "living_b"):
                shutil.copyfile(saves/f"guild_{label}.engb", snapshot/"saves"/(name+".engb"))
            for leaf in saves.glob("paper_*.engb"):
                shutil.copyfile(leaf, snapshot/"saves"/leaf.name)
            director = snapshot/"eye.lua"
            director.write_text("function director_camera() local b=TowerArt.landmarks.priority_board "
                "eng.camera.look_at(b.x-0.33,-6.43,b.z+1.92,b.x,-6.69,b.z) end", encoding="utf-8")
            cmd = [game, "--profile", snapshot, "--seed", "42", "--director", director,
                   "--frames", "18", "--screenshot-at", ".12", "--out-dir", snapshot, "--clean-feed",
                   "--width", "960", "--height", "600"]
            if not (game.parent/"game/scripts/modules.list").is_file():
                cmd += ["--game", ROOT/"game", "--repo-root", ROOT/"engine"]
            subprocess.run(cmd, cwd=snapshot, check=True, capture_output=True, timeout=90)
            picture, = snapshot.glob("*_shot_01.png")
            shutil.copyfile(picture, output/f"guild-{label}.png")
    with Image.open(output/"guild-unsealed.png") as a, Image.open(output/"guild-sealed.png") as b:
        assert a.size == b.size == (960, 600)
        area = (365, 180, 655, 470)
        diff = ImageChops.difference(a.convert("RGB").crop(area), b.convert("RGB").crop(area))
        count = sum(diff.convert("L").histogram()[16:])
        assert count > 120, f"Only {count} changed pixels on the posted parchment"
        print(f"Guild register · {count} changed pixels on the posted parchment")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    for key in ("game", "save", "out"):
        parser.add_argument("--" + key, required=True, type=lambda p: Path(p).resolve())
    args = parser.parse_args()
    capture(args.game, args.save, args.out)
