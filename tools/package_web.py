#!/usr/bin/env python3
"""Assemble one static game using individually editable files under the project URL."""
import argparse
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def assemble(build, out):
    out.mkdir(parents=True, exist_ok=True)
    paths = []
    for name in ("zauberer.js", "zauberer.wasm"):
        shutil.copy2(build / name, out / name)
    shutil.copytree(ROOT / "web", out, dirs_exist_ok=True)
    for source, prefix in ((ROOT / "game", "game"), (ROOT / "engine/shaders", "shaders"),
                           (ROOT / "engine/lua/eng", "lua/eng")):
        for file in sorted(p for p in source.rglob("*") if p.is_file()):
            rel = file.relative_to(source)
            if "tests" in rel.parts:
                continue
            dst = out / prefix / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(file, dst)
            paths.append(dst.relative_to(out).as_posix())
    (out / "manifest.json").write_text(json.dumps({"files": paths}, separators=(",", ":")))
    (out / "notices").mkdir(exist_ok=True)
    for src, target in (("LICENSE","LICENSE"),("LICENSE-ART.md","LICENSE-ART.md"),
                        ("engine/LICENSE","notices/engine-MIT.txt"),
                        ("engine/THIRD_PARTY_NOTICES.md","notices/THIRD_PARTY_NOTICES.md")):
        shutil.copy2(ROOT / src, out / target)
    (out / ".nojekyll").touch()
    return paths


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--build", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args()
    print(f"Packed {len(assemble(args.build, args.out))} loose runtime files.")
