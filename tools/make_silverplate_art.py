#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Build the original CC BY 4.0 Silverplate materials, chimney smoke and fox."""
import json
import math
from pathlib import Path
import random
import struct

from PIL import Image

ASSETS = Path(__file__).resolve().parents[1] / "game" / "assets"


def masonry():
    size = 128
    rng = random.Random(6601)
    stone_tone = [(-4, 3), (1, 6), (2, -5), (-3, 4)]
    image = Image.new("RGB", (size, size))
    tiles = image.load()
    for y in range(size):
        course, rise = divmod(y, 32)
        for x in range(size):
            stone, run = divmod((x + 32 * (course % 2)) % size, 64)
            fine = rng.randint(-5, 5)
            broad = 2.4 * math.sin(x * math.tau / 64 + y * math.tau / size)
            broad += 2.0 * math.sin((2 * y + x) * math.tau / size)
            base = 144 + stone_tone[course][stone] + fine + round(broad)
            if rise == 0 or run == 0:
                base -= 16
            elif rise == 1 or run == 1:
                base += 8
            elif rise == 31 or run == 63:
                base -= 7
            tiles[x, y] = (base - 2, base, base + 1)
    image.save(ASSETS / "textures/tower-masonry.png", optimize=True)


def chimney_plume():
    width, height = 64, 48
    image = Image.new("RGBA", (width, height))
    pixels = image.load()
    for y in range(height):
        rise = 1 - y / (height - 1)
        centre = .22 + .48 * rise ** 1.6 + .055 * math.sin(6 * rise)
        spread = .045 + .12 * rise
        for x in range(width):
            distance = (x / (width - 1) - centre) / spread
            texture = .87 + .13 * math.cos(x * .51 + y * .26)
            alpha = 164 * math.exp(-distance ** 2) * (1 - rise) * texture
            pixels[x, y] = (91, 99, 104, round(alpha))
    image.save(ASSETS / "textures/parish-chimney-plume.png", optimize=True)


def ground_surfaces():
    # Bands describe wind-packed snow, pools, shingle, crust, turf, silt and terraces.
    # Integral cycles make the texture repeat across the eight-metre cells.
    bands = {
        "snow": ((3, 1, 6), (5, -4, 4)),
        "peat": ((1, 2, 11), (3, 4, 7)),
        "shingle": ((9, 5, 9), (4, -9, 8)),
        "crust": ((5, 4, 10), (5, -4, 9), (0, 7, 6)),
        "turf": ((11, 2, 8), (2, 3, 6)),
        "silt": ((1, 6, 12), (3, 8, 5)),
        "terrace": ((0, 3, 12), (2, 5, 7)),
    }
    size = 48
    for name, curves in bands.items():
        image = Image.new("RGB", (size, size))
        tiles = image.load()
        rng = random.Random(name)
        for y in range(size):
            for x in range(size):
                grain = rng.randint(-3, 3)
                ripple = sum(strength * math.sin(math.tau * (u*x + v*y) / size)
                             for u, v, strength in curves)
                tone = round(227 + grain + ripple)
                tiles[x, y] = (tone, tone, tone)
        image.save(ASSETS / f"textures/silverplate-{name}.png", optimize=True)


def triangle(vertices, a, b, c):
    u = [q - p for p, q in zip(a, b)]
    v = [q - p for p, q in zip(a, c)]
    normal = [u[1] * v[2] - u[2] * v[1],
              u[2] * v[0] - u[0] * v[2],
              u[0] * v[1] - u[1] * v[0]]
    length = math.sqrt(sum(component ** 2 for component in normal))
    normal = tuple(component / length for component in normal)
    # Sample one ashlar face. Avoid the joints and keep the facets readable.
    for point, uv in zip((a, b, c), ((.06, .04), (.42, .05), (.13, .21))):
        vertices.append((*point, *normal, *uv))


def loft(vertices, sections, sides=6, vertical=False):
    """Join polygon sections in ascending Z or ascending Y order."""
    def ring(section):
        x, y, z, rx, ry = section
        turns = [math.tau * (side + .5) / sides for side in range(sides)]
        if vertical:
            return [(x + rx * math.cos(t), y, z - ry * math.sin(t)) for t in turns]
        return [(x + rx * math.cos(t), y + ry * math.sin(t), z) for t in turns]

    rings = [ring(section) for section in sections]
    for side in range(sides):
        next_side = (side + 1) % sides
        triangle(vertices, sections[0][:3], rings[0][next_side], rings[0][side])
        triangle(vertices, sections[-1][:3], rings[-1][side], rings[-1][next_side])
        for low, high in zip(rings, rings[1:]):
            triangle(vertices, low[side], low[next_side], high[next_side])
            triangle(vertices, low[side], high[next_side], high[side])


def write_fox(vertices):
    attributes = (("VEC3", 0), ("VEC3", 12), ("VEC2", 24))
    data = b"".join(struct.pack("<8f", *v) for v in vertices)
    doc = {
        "asset": {"version": "2.0", "copyright": "Zauberer contributors, CC BY 4.0"},
        "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "Quarry stone fox"}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}}]}],
        "buffers": [{"byteLength": len(data)}],
        "bufferViews": [{"buffer": 0, "byteLength": len(data), "byteStride": 32, "target": 34962}],
        "accessors": [{"bufferView": 0, "byteOffset": offset, "componentType": 5126,
                       "count": len(vertices), "type": shape} for shape, offset in attributes],
    }
    positions = list(zip(*(v[:3] for v in vertices)))
    doc["accessors"][0].update(min=[min(p) for p in positions], max=[max(p) for p in positions])
    encoded = json.dumps(doc, separators=(",", ":")).encode("ascii")
    encoded += b" " * (-len(encoded) % 4)
    header = struct.pack("<4sII", b"glTF", 2, 28 + len(encoded) + len(data))
    json_chunk = struct.pack("<I4s", len(encoded), b"JSON") + encoded
    bin_chunk = struct.pack("<I4s", len(data), b"BIN\0") + data
    (ASSETS / "meshes/silverplate-fox.glb").write_bytes(header + json_chunk + bin_chunk)


def fox():
    v = []
    # Chest and hindquarters. The front faces negative Z in the game.
    loft(v, [(0, .39, -.37, .095, .15), (0, .39, -.22, .147, .205),
             (0, .41, .07, .105, .15), (0, .39, .23, .142, .178),
             (0, .38, .38, .084, .115)], 8)
    loft(v, [(0, .46, -.715, .032, .034), (0, .49, -.615, .055, .047),
             (0, .535, -.509, .113, .096), (0, .535, -.399, .105, .115),
             (0, .48, -.26, .087, .118)], 8)
    for direction in (-1, 1):
        ear = .073 * direction
        loft(v, [(ear, .568, -.468, .047, .057), (ear * 1.2, .689, -.435, .031, .039),
                 (ear * 1.34, .754, -.398, .009, .012)], 4, vertical=True)
        leg = .097 * direction
        loft(v, [(leg, 0, -.291, .039, .073), (leg, .077, -.272, .033, .046),
                 (leg, .29, -.228, .037, .055), (leg, .411, -.221, .049, .052)], 5, vertical=True)
        loft(v, [(leg * 1.06, 0, .212, .040, .075), (leg * 1.06, .096, .263, .031, .045),
                 (leg * 1.02, .22, .295, .041, .047), (leg, .376, .241, .043, .073)], 5, vertical=True)
    loft(v, [(.023, .39, .303, .064, .067), (.087, .362, .48, .099, .099),
             (.133, .302, .656, .104, .091), (.171, .265, .796, .065, .051),
             (.199, .255, .903, .012, .020)], 7)
    write_fox(v)


if __name__ == "__main__":
    masonry()
    chimney_plume()
    ground_surfaces()
    fox()
