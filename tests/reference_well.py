#!/usr/bin/env python3
"""Compare the moving water load and the real valley seen through the north embrasure."""
import argparse
from pathlib import Path
import shutil
import sys
import tempfile

from PIL import Image, ImageChops, ImageStat
from reference_views import capture_camera

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"tools"))
from playtest import water_stair


def run(game,save,out):
    out.mkdir(parents=True,exist_ok=True)
    scenes={
        "spiral":("half",(-1.98,-1.78,-1.96,1.65,-4.22,1.60)),
        "village":("half",(.01,-2.52,-2.88,0,-2.68,-4.01)),
        "crank":("crown",(-.63,1.17,2.51,.02,.51,1.26)),
        "bucket":("crown",(.35,.58,1.51,0,.32,1.24)),
        "unloaded":("loaded",(.35,.58,1.51,0,.32,1.24)),
    }
    with tempfile.TemporaryDirectory(prefix="zauberer-wellhouse-") as folder:
        root=Path(folder);shutil.copytree(save,root/"saves")
        water_stair(game,None,42,root,None,True)
        records=root/"stair/saves"
        for name,(slot,pose) in scenes.items():
            profile=root/name;slots=profile/"saves";slots.mkdir(parents=True)
            for living in ("living_a","living_b"):
                shutil.copyfile(records/f"stair_{slot}.engb",slots/f"{living}.engb")
            for page in records.glob("paper_*.engb"):
                shutil.copyfile(page,slots/page.name)
            camera="eng.camera.look_at("+",".join(map(str,pose))+",StairArt.pocket())"
            capture_camera(game,profile,out,"well-"+name,camera)
    area=(385,250,550,405)
    with Image.open(out/"well-bucket.png") as full,Image.open(out/"well-unloaded.png") as below:
        diff=ImageChops.difference(full.crop(area).convert("RGB"),below.crop(area).convert("RGB")).convert("L")
        changed=sum(diff.histogram()[20:]);assert changed>7500,changed
    with Image.open(out/"well-village.png") as village:
        aperture=village.crop((395,159,585,398)).convert("L")
        assert ImageStat.Stat(aperture).stddev[0]>17 and sum(aperture.histogram()[:67])>7000
    print(f"Stair · rendered parish through north window · raised bucket changes {changed} foreground pixels",flush=True)


if __name__=="__main__":
    cli=argparse.ArgumentParser()
    for key in ("game","save","out"):
        cli.add_argument("--"+key,type=lambda p:Path(p).resolve(),required=True)
    run(**vars(cli.parse_args()))
