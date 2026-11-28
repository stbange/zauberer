"""Retain the initial profile and the last inputs of a failed game journey."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[1]
TRACE_KEYS = ("qa_failure", "qa_last_input")


class PlaytestFailure(RuntimeError):
    def __init__(self, folder, output):
        self.folder = folder
        super().__init__(f"Game journey failed. Replay and inputs: {folder}\n{output[-6000:]}")


def copy_saves(source, target):
    target.mkdir(parents=True, exist_ok=True)
    for file in source.glob("*.engb"):
        if file.stem not in TRACE_KEYS:
            shutil.copyfile(file, target / file.name)


def revision(directory):
    try:
        return subprocess.check_output(["git", "-C", str(directory), "rev-parse", "HEAD"],
                                       stderr=subprocess.DEVNULL, text=True).strip()
    except (OSError, subprocess.CalledProcessError):
        return None


def record(directory, binary, web, seed, scenario, script, initial, final, frames, output):
    root = Path(directory or os.environ.get("ZAUBERER_FAILURE_DIR") or ROOT / "artifacts/playtest-failures").resolve()
    root.mkdir(parents=True, exist_ok=True)
    folder = Path(tempfile.mkdtemp(prefix=f"{seed}-{scenario.stem}-", dir=root))
    copy_saves(initial, folder / "starting-saves")
    copy_saves(final, folder / "last-saves")
    shutil.copyfile(script, folder / "replay.lua")
    (folder / "output.log").write_text(output[-100000:], encoding="utf-8")
    info = {"seed": seed, "frame_limit": int(frames), "scenario": scenario.name,
            "checkout": revision(ROOT), "engine": revision(ROOT / "engine"),
            "host": "WebAssembly" if web else "native", "frame": None, "inputs": []}
    executable = web / "zauberer.wasm" if web else binary
    if executable.is_file():
        info["executable_sha256"] = hashlib.sha256(executable.read_bytes()).hexdigest()
    for key in TRACE_KEYS:
        source = final / f"{key}.engb"
        if not source.is_file():
            continue
        data = source.read_bytes()
        try:
            size, = struct.unpack_from("<I", data, 8)
            if len(data) == size + 12:
                info.update(json.loads(data[12:]))
                info["trace"] = "assertion" if key == "qa_failure" else "last heartbeat"
                break
        except (struct.error, UnicodeError, ValueError):
            continue
    (folder / "failure.json").write_text(json.dumps(info, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return folder
