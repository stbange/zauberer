#!/usr/bin/env python3
"""Rank reachable views by rendered batches and measure the tower and busiest exterior."""
import argparse
import csv
import json
import math
import os
from pathlib import Path
import platform
import shutil
import subprocess
import tempfile

from profile_sites import FRONTIERS, VALLEY


def quantiles(values):
    ordered = sorted(values)
    return {label: round(ordered[math.ceil(fraction * len(ordered)) - 1], 2)
            for label, fraction in (("p50", .50), ("p95", .95), ("p99", .99))}


def capture(probe, distribution, sites, site, width, height, frames):
    with tempfile.TemporaryDirectory(prefix="zauberer-profile-") as scratch:
        root = Path(scratch)
        shutil.copytree(sites / site / "saves", root / "saves")
        output = root / "ticks.csv"
        subprocess.run([probe, "--measure-frames", distribution, root, str(width), str(height),
                        str(frames), output], check=True, stdout=subprocess.DEVNULL)
        with output.open() as stream:
            metadata = dict(next(stream).strip()[1:].split("=", 1) for _ in range(2))
            rows = list(csv.DictReader(stream))
        assert len(rows) == frames and all(0 < int(row["visible"]) <= int(row["submitted"]) for row in rows)
        return {**metadata, "site": site, "raster": [width, height], "frames": frames,
                "frame_ms": quantiles([float(row["frame_us"])/1000 for row in rows]),
                "render_submission_ms": quantiles([float(row["render_us"])/1000 for row in rows]),
                "draw_batches": max(int(row["batches"]) for row in rows),
                "submitted_items": max(int(row["submitted"]) for row in rows),
                "visible_items": max(int(row["visible"]) for row in rows)}


def main(args):
    ranking = [capture(args.probe, args.distribution, args.sites, site, 640, 400, 8)
               for site in (*VALLEY, *FRONTIERS)]
    densest = max(ranking[1:], key=lambda s: (s["draw_batches"], s["visible_items"]))["site"]
    rasters = args.raster or [(960, 600), (640, 400)]
    measurements = [capture(args.probe, args.distribution, args.sites, site, width, height, args.frames)
                    for site in ("tower", densest) for width, height in rasters]
    report = {"schema": 1, "platform": platform.platform(), "seed": 42, "dense_site": densest,
              "software_forced": os.getenv("LIBGL_ALWAYS_SOFTWARE") == "1",
              "ranked_views": ranking, "measurements": measurements}
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    for row in measurements:
        print(row["site"], row["raster"], row["renderer"], row["draw_batches"], row["frame_ms"])


def raster(value):
    try:
        width, height = (int(size) for size in value.lower().split("x"))
        if width > 0 and height > 0:
            return width, height
    except ValueError:
        pass
    raise argparse.ArgumentTypeError("Use a positive WIDTHxHEIGHT, such as 1280x720")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    for name in ("probe", "distribution", "sites", "out"):
        ap.add_argument("--" + name, type=Path, required=True)
    ap.add_argument("--frames", type=int, default=72)
    ap.add_argument("--raster", type=raster, action="append", help="Override the measured raster; may be repeated")
    main(ap.parse_args())
