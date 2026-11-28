#!/usr/bin/env python3
"""Measure the actual 48 kHz engine mix for every string and reference pipe in the case."""
from array import array
import argparse
import math
from pathlib import Path
import subprocess
import tempfile


def mix(probe, game, root, *clips):
    pcm = root/"output.f32"
    subprocess.run([probe, "--mix-package-audio", game, pcm, *[f"assets/audio/monochord/{c}.wav" for c in clips]],
                   check=True, capture_output=True)
    stereo = array("f")
    stereo.frombytes(pcm.read_bytes())
    assert len(stereo)==96000
    return stereo[::2]


def pitch(signal):
    rate = 4000  # All twelve fundamentals are below 325 Hz.
    window = signal[7200:36000:12]
    data = [x*(.5-.5*math.cos(2*math.pi*i/(len(window)-1))) for i,x in enumerate(window)]
    def power(hz):
        coefficient = 2*math.cos(2*math.pi*hz/rate)
        a = b = 0
        for sample in data:
            a, b = sample+coefficient*a-b, a
        return a*a+b*b-coefficient*a*b
    coarse = max(range(76,337), key=power)
    return max((coarse+k*.025 for k in range(-40,41)), key=power)


def run(probe,game):
    errors=[]
    with tempfile.TemporaryDirectory(prefix="zauberer-pitches-") as directory:
        root=Path(directory)
        for length in (240,320,400,480):
            for arm in (1,2,3):
                expected=math.sqrt(.200*9.80665*arm/.00025)/(2*length/1000)
                for timbre in ("string","pipe"):
                    measured=pitch(mix(probe,game,root,f"{timbre}_{length}_{arm}"))
                    errors.append(abs(measured-expected))
        a=mix(probe,game,root,"string_400_2")
        b=mix(probe,game,root,"pipe_480_3")
        joined=mix(probe,game,root,"string_400_2","pipe_480_3")
        assert max(abs(x+y-z) for x,y,z in zip(a,b,joined))<.0001
        beats=abs(pitch(a)-pitch(b))
        assert 3.1<beats<3.4
    assert max(errors)<.15, max(errors)
    print(f"24 mixed notes · maximum pitch discrepancy {max(errors):.3f} Hz · {beats:.3f} beats/s")


if __name__=="__main__":
    cli=argparse.ArgumentParser()
    for key in ("probe","game"):
        cli.add_argument("--"+key, type=lambda name:Path(name).resolve(), required=True)
    args=cli.parse_args()
    run(args.probe,args.game)
