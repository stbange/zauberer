#!/usr/bin/env python3
"""Read a threshold compact in the renderer and compare the escorted bank with its released twin."""
import argparse
from pathlib import Path
import shutil
import sys
import tempfile

from PIL import Image,ImageChops
from reference_views import capture_camera

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"tools"))
from playtest import way_compact


def run(game,save,out):
    out.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="zauberer-compact-art-") as folder:
        root=Path(folder);shutil.copytree(save,root/"saves")
        way_compact(game,None,42,root,None,True)
        bank=("local u=Interface local x,z=u.x+.90,u.z+.42 "
              "eng.camera.look_at(x-.74,-6.88,z+1.6,x,-7.48,z,TowerArt.view_pocket(u.run))")
        cases={
            "listener":("42","audience","WayArt.inspect(Interface.run)"),
            "rose":("51","audience","eng.camera.look_at(.16,-2.51,-2.99,0,-3.027,-3.43,StairArt.pocket())"),
            "escort":("42","outdoors",bank),"released":("42-released","outdoors",bank),
            "waylight":("51","outdoors",bank),
        }
        for name,(parish,slot,camera) in cases.items():
            origin=root/f"compact-{parish}"/"saves";profile=root/name
            slots=profile/"saves";slots.mkdir(parents=True)
            for living in ("living_a","living_b"):
                shutil.copyfile(origin/f"way_image_{slot}.engb",slots/f"{living}.engb")
            for page in origin.glob("paper_*.engb"):
                shutil.copyfile(page,slots/page.name)
            capture_camera(game,profile,out,"way-"+name,camera)
    with Image.open(out/"way-escort.png") as guide,Image.open(out/"way-released.png") as empty:
        region=(380,196,592,493)
        diff=ImageChops.difference(guide.crop(region).convert("RGB"),empty.crop(region).convert("RGB")).convert("L")
        changed=sum(diff.histogram()[15:]);assert changed>2000,changed
    print(f"Road compact · {changed} bank pixels distinguish the bound Listener from the released twin",flush=True)


if __name__=="__main__":
    cli=argparse.ArgumentParser()
    for key in ("game","save","out"):
        cli.add_argument("--"+key,type=lambda p:Path(p).resolve(),required=True)
    run(**vars(cli.parse_args()))
