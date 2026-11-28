#!/usr/bin/env python3
"""Run complete player journeys against fresh native campaign profiles."""
import argparse
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
p = argparse.ArgumentParser()
p.add_argument("game",type=Path)
p.add_argument("--seeds",nargs="+",type=int,default=[42,1234567])
args=p.parse_args()
for seed in args.seeds:
    with tempfile.TemporaryDirectory(prefix="zauberer-journey-") as profile:
        command=[str(args.game.resolve()),"--game",str(ROOT/"game"),"--repo-root",str(ROOT/"engine"),
                 "--profile",profile,"--headless","--seed",str(seed),"--test","tests/playtest.lua","--frames","13000"]
        result=subprocess.run(command,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
        if result.returncode:
            print(result.stdout[-7000:])
            raise SystemExit(result.returncode)
        print(f"Seed {seed} passed the winter morning, casting, village and distillation journey.",flush=True)
