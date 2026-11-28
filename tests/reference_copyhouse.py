#!/usr/bin/env python3
"""Check the lender, travelling register and physical bridge across actual campaigns."""
import argparse
from pathlib import Path
import shutil
import sys
import tempfile

from PIL import Image, ImageChops
from reference_views import capture_camera

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"tools"))
from playtest import copyist_visit


def bridge(path):
    with Image.open(path) as image:
        rgb=image.convert("RGB")
        pixels=[]
        for y in range(282,298):
            for x in range(295,676):
                r,g,b=rgb.getpixel((x,y))
                if min(r,g,b)>76 and max(r,g,b)-min(r,g,b)<32:
                    pixels.append(x)
        assert len(pixels)>25
        return sorted(pixels)[len(pixels)//2]


def run(game,save,out):
    out.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="zauberer-copyhouse-") as directory:
        root=Path(directory)
        shutil.copytree(save,root/"saves")
        copyist_visit(game,None,42,root,None,True)
        records=root/"copyist-42/saves"
        for name in ("occupied","empty","short","mounted"):
            profile=root/name
            saves=profile/"saves";saves.mkdir(parents=True)
            for slot in ("living_a","living_b"):
                shutil.copyfile(records/f"copyhouse_{name}.engb",saves/(slot+".engb"))
            for page in records.glob("paper_*.engb"):
                shutil.copyfile(page,saves/page.name)
            house="local p=Interface.run.world.copyhouse "
            camera=(house+"eng.camera.look_at(p.x-.21,-6.43,p.z+1.63,p.x+.16,-6.82,p.z-.65)"
                    if name in ("occupied","empty") else "TowerArt.sight_chord()")
            capture_camera(game,profile,out,"copyist-"+name,camera)
            if name=="occupied":
                capture_camera(game,profile,out,"copyist-house",house+
                               "eng.camera.look_at(p.x+4.6,-5.1,p.z+8.5,p.x,-6.2,p.z+.40)")
    with Image.open(out/"copyist-occupied.png") as a,Image.open(out/"copyist-empty.png") as b:
        rectangle=(570,183,673,411)
        changed=ImageChops.difference(a.crop(rectangle).convert("RGB"),b.crop(rectangle).convert("RGB")).convert("L")
        assert sum(changed.histogram()[18:])>3000
    movement=bridge(out/"copyist-mounted.png")-bridge(out/"copyist-short.png")
    assert 140<movement<245,movement
    print(f"Copyist left the desk · 240 mm of bridge travel shifted the visible mark {movement} pixels")


if __name__=="__main__":
    cli=argparse.ArgumentParser()
    for arg in ("game","save","out"):
        cli.add_argument("--"+arg,type=lambda x:Path(x).resolve(),required=True)
    args=cli.parse_args()
    run(args.game,args.save,args.out)
