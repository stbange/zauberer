#!/usr/bin/env python3
"""Regenerate the original pitched PCM samples for the instrument's twelve mechanical settings."""
import math
from pathlib import Path
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
RATE = 22050


def render(path, hz, pipe):
    samples = bytearray()
    for i in range(round(.94 * RATE)):
        t = i / RATE
        phase = 2 * math.pi * hz * t
        fade = min(1, (.94-t)/.065)
        if pipe:
            attack = (1-math.exp(-35*t)) * math.exp(-2.8*t)
            voice = math.sin(phase) + .29*math.sin(3*phase) + .10*math.sin(5*phase)
            value = .32*attack*voice
        else:
            # A pluck one seventh of the way along the wire weakens every seventh partial.
            value = .64*(1-math.exp(-680*t))*sum(
                math.sin(n*math.pi/7)*math.sin(n*phase)*math.exp(-(2.6+.85*n)*t)/n**1.5
                for n in range(1,9))
        samples.extend(struct.pack("<h", round(max(-1,min(1,value*fade))*32767)))
    with wave.open(str(path), "wb") as out:
        out.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        out.writeframes(samples)


def main():
    target = ROOT/"game/assets/audio/monochord"
    target.mkdir(exist_ok=True)
    for mm in (240, 320, 400, 480):
        for lever in (1, 2, 3):
            frequency = math.sqrt(.200*9.80665*lever/.00025)/(2*mm/1000)
            for sound in ("string", "pipe"):
                render(target/f"{sound}_{mm}_{lever}.wav", frequency, sound=="pipe")


if __name__ == "__main__":
    main()
