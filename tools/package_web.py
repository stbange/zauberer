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
    realm_dir = Path("game/assets/realms/visual")
    register = ROOT / realm_dir / "stream.list"
    rows = register.read_text(encoding="utf-8").splitlines() if register.is_file() else []
    stream = [(realm_dir / name).as_posix() for row in rows if (name := row.strip()) and not name.startswith("#")]
    if len(stream) != len(set(stream)) or not set(stream).issubset(paths) or any(not p.endswith(".glb") for p in stream):
        raise ValueError("The realm streaming list must name unique GLB files in the game distribution")
    (out / "manifest.json").write_text(json.dumps({"files": paths, "realm_models": stream}, separators=(",", ":")))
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
