#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Verify a failed candidate stopped at the intended gate before publication."""
import argparse
import json
import os
from pathlib import Path


def coverage_evidence(directory):
    coverage = json.loads((directory / "lua-coverage.json").read_text(encoding="utf-8"))
    probe = coverage["files"]["game/scripts/_release_coverage_probe.lua"]
    if probe["hit"] != 0 or probe["total"] < 2048 or coverage["hit"] * 100 >= coverage["total"] * 95:
        raise ValueError("The deliberate Lua coverage probe did not break the 95% unit gate")
    return {"hit": coverage["hit"], "total": coverage["total"], "probe_lines": probe["total"]}


def journey_evidence(directory, revision):
    trace, = directory.glob("*/failure.json")
    evidence = json.loads(trace.read_text(encoding="utf-8"))
    if (evidence["checkout"] != revision or evidence["host"] != "WebAssembly" or evidence["seed"] != 1987
            or evidence["vow"] != "rescue" or evidence["frame"] != 7 or evidence["trace"] != "assertion"
            or len(evidence["inputs"]) < 4 or "qualification reading differs" not in evidence["reason"]):
        raise ValueError("The WebAssembly job did not fail at the deliberate player input fixture")
    return evidence


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--evidence", type=Path, required=True)
    args = parser.parse_args()
    trial = os.environ["RELEASE_TRIAL"]
    revision = os.environ["GITHUB_SHA"]
    results = {job: data["result"] for job, data in json.loads(os.environ["JOB_RESULTS"]).items()}
    expected = {"engine": "success", "parity": "skipped", "deploy": "skipped", "live": "skipped"}
    if trial == "coverage":
        expected.update(native="failure", web="success", browsers="success")
        evidence = coverage_evidence(args.evidence)
    elif trial == "journey":
        expected.update(native="success", web="failure", browsers="skipped")
        evidence = journey_evidence(args.evidence, revision)
    else:
        raise ValueError(f"Unknown release trial: {trial}")
    if results != expected:
        raise ValueError(f"Expected {expected}; got {results}")
    report = {"revision": revision, "trial": trial, "jobs": results, "evidence": evidence}
    (args.evidence / "rejection.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"The deliberate {trial} failure skipped publication for {revision}")


if __name__ == "__main__":
    main()
