#!/usr/bin/env python3
"""Read the lunar disc in native pixels and compare the same parish before and after moonrise."""
import argparse
from pathlib import Path
import shutil
import sys
import tempfile

from PIL import Image, ImageStat
from reference_views import capture_camera

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import field_fixture, fresh_bench, run_script, saved_record


def disc_pixels(path):
    with Image.open(path) as source:
        gray = source.convert("L")
        disc = [gray.getpixel((x, y)) for y in range(157, 442) for x in range(338, 623)
                if (x-480)**2 + (y-299)**2 <= 142**2]
        return sum(v > 145 for v in disc) / len(disc)


def capture(game, save, out):
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="zauberer-lunar-light-") as directory:
        root = Path(directory)
        code = field_fixture("lunar_journey.lua")
        for seed, hours, view in ((42, 11, "crescent"), (43, 11, "new"), (52, 11, "full"),
                                  (65, 11, "before"), (65, 17, "after")):
            profile = root/view
            src = save if seed == 42 else fresh_bench(game, None, seed, root)
            shutil.copytree(src, profile/"saves")
            script = profile/"night.lua"
            script.write_text(f"moon_watch={hours}\n" + code, encoding="utf-8")
            run_script(game, None, seed, script, profile, "8000")
            record = saved_record(profile/"saves", "moon_trial")
            if seed == 65:
                assert (record["lux_milli"] > 0) == (view == "after")
                capture_camera(game, profile, out, "moon-snow-"+view,
                               "eng.camera.look_at(-1.7,-5.8,-60,2,-4.0,-30)")
            else:
                capture_camera(game, profile, out, "moon-dial-"+view, "LunarArt.look()")
                if seed == 52:
                    capture_camera(game, profile, out, "moon-staff", "TowerArt.sight_rule(Interface.run)")
                    capture_camera(game, profile, out, "moon-sky", "LunarArt.look_sky(Interface.run,Interface)")
    crescent, dark, full = [disc_pixels(out/f"moon-dial-{v}.png") for v in ("crescent","new","full")]
    assert .23 < crescent < .4 and dark < .02 and full > .92, (crescent, dark, full)
    with Image.open(out/"moon-sky.png") as sky:
        hot = sum(sky.convert("L").crop((467,287,494,314)).histogram()[145:])
        assert 5 <= hot <= 32, f"Apparent lunar disc covers {hot} high-value pixels"
    def snow(view):
        with Image.open(out/f"moon-snow-{view}.png") as im:
            return ImageStat.Stat(im.convert("L").crop((125,470,215,535))).mean[0]
    before, after = snow("before"), snow("after")
    assert after > before + 6, (before, after)
    print(f"Lunar disc · {dark:.1%} / {crescent:.1%} / {full:.1%} visibly bright · "
          f"same snow before and after moonrise {before:.1f} / {after:.1f} of 255")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    for key in ("game", "save", "out"):
        parser.add_argument("--" + key, required=True, type=lambda path: Path(path).resolve())
    args = parser.parse_args()
    capture(args.game, args.save, args.out)
