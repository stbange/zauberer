#!/usr/bin/env python3
"""Qualify the failure recorder with a deliberately interrupted player journey."""
import argparse
import json
from pathlib import Path
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import run_script
from playtest_failures import PlaytestFailure
from replay_failure import replay


def expect_failure(run):
    try:
        run()
    except PlaytestFailure as failure:
        return failure.folder
    raise AssertionError("The failing journey unexpectedly passed")


def qualify(game, web, out, reject=False):
    with tempfile.TemporaryDirectory(prefix="zauberer-trace-check-") as work:
        profile = Path(work)
        setup = profile / "make_vow.lua"
        setup.write_text(
            "function playtest_frame(f)\n"
            " if f==1 then assert(Interface.choose(-1)) "
            "elseif f<=4 then assert(Interface.choose(1)) end\n"
            " if f==5 then assert(Interface.run);game.state.playtest_done=true end end\n"
            "function playtest_verify() assert(game.state.playtest_done) end\n", encoding="utf-8")
        run_script(game, web, 1987, setup, profile, "12", failure_dir=out)
        bad = profile / "deliberate_mismatch.lua"
        bad.write_text(
            "function playtest_frame(f)\n"
            " if f==1 then assert(Interface.run.world.vow=='rescue');Interface.choose(-3) end\n"
            " if f==2 then Interface.choose(-2);eng.input.inject('up',true) end\n"
            " if f==5 then eng.input.inject('up',false) end\n"
            " if f==7 then assert(false,'qualification reading differs') end end\n"
            "function playtest_verify() assert(false,'missing deliberate failure') end\n", encoding="utf-8")
        if reject:
            run_script(game, web, 1987, bad, profile, "12", failure_dir=out)
            return
        first = expect_failure(lambda: run_script(game, web, 1987, bad, profile, "12", failure_dir=out))
        second = expect_failure(lambda: replay(first, game, web, failure_dir=out))
        a, b = [json.loads((path / "failure.json").read_text(encoding="utf-8")) for path in (first, second)]
        for key in ("seed", "frame_limit", "frame", "vow", "inputs", "campaign", "x", "z", "executable_sha256"):
            assert a[key] == b[key], (key, a[key], b[key])
        assert a["frame"] == 7 and a["vow"] == "rescue" and a["trace"] == "assertion"
        assert len(a["inputs"]) >= 4 and a["inputs"][0]["index"] == -3 and a["inputs"][-1]["down"] is False
        assert len(a["engine"]) == len(a["checkout"]) == 40
        assert "qualification reading differs" in a["reason"]
        assert list((first / "starting-saves").glob("living_*.engb"))
        print(f"Seed {a['seed']} · frame {a['frame']} · {len(a['inputs'])} controls reproduced from the starting save.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    host = parser.add_mutually_exclusive_group(required=True)
    host.add_argument("--game", type=Path)
    host.add_argument("--web", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--reject", action="store_true", help="Let the deliberate game-test failure reject a release")
    args = parser.parse_args()
    qualify(args.game.resolve() if args.game else None, args.web.resolve() if args.web else None,
            args.out.resolve(), args.reject)
