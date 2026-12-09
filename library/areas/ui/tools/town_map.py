"""The town map card's picture (issue 2403), drawn from the town's Part model files.

    .venv/bin/python -I library/areas/ui/tools/town_map.py OUT_DIR [--samples N]

Writes CleanACat_UI_Town_Map.png and CleanACat_UI_Town_Map_Winter.png (with CleanACat_Area_TownWinter laid on), the
layout the style guide gives ("The map picture"): 1024 px square, the town straight down, north up, the fountain in
the middle, 470 studs across (about 2.18 px a stud, TownMapRules.PIXELS_PER_STUD), cut round at radius 228 studs
with the ink outline, clear outside. Each spa plot is a plain mint square (the card draws the owners' faces on it).
Station props are left out: the card draws a pin picture for each. Needs bpy, numpy and pillow.
"""

import argparse
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "assets", "clean-a-cat", "blender"))

import bpy  # noqa: E402,F401
import numpy as np  # noqa: E402
import rbx_render as R  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

TOWN, WINTER = "CleanACat_Area_TownRing", "CleanACat_Area_TownWinter"
SIZE, ACROSS, CUT = 1024, 470.0, 228.0      # pixels, studs across the picture, the cut circle's radius in studs
PLOT_OUT, PLOT_SIDE = 7.0, 49.0             # a plot square's middle past its pivot (away from the fountain), its side
MINT, MINT_EDGE = (195, 255, 240), (150, 226, 206)
INK = (59, 45, 69)
SCALE = SIZE / ACROSS


def plots(town):
    """The (x, z) and bearing of each Plot attachment, in Roblox studs from the fountain."""
    out = []
    for p in town:
        for k, a in p["atts"].items():
            if k.startswith("Plot") and k[4:].isdigit():
                m = p["m"] @ a
                out.append((int(k[4:]), float(m[0, 3]), float(m[2, 3])))
    return [(x, z) for _, x, z in sorted(out)]


def px(x, z):
    return SIZE / 2 + x * SCALE, SIZE / 2 + z * SCALE


def finish(raw, town, out):
    big = Image.open(raw).convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)
    d = ImageDraw.Draw(big)
    for x, z in plots(town):
        r = math.hypot(x, z)
        ux, uz = x / r, z / r                   # away from the fountain
        vx, vz = -uz, ux                        # along the ring
        cx, cz = x + ux * PLOT_OUT, z + uz * PLOT_OUT
        h = PLOT_SIDE / 2
        corners = [px(cx + ux * a * h + vx * b * h, cz + uz * a * h + vz * b * h)
                   for a, b in ((-1, -1), (-1, 1), (1, 1), (1, -1))]
        d.polygon(corners, fill=MINT_EDGE)
        h -= 2.2
        inner = [px(cx + ux * a * h + vx * b * h, cz + uz * a * h + vz * b * h)
                 for a, b in ((-1, -1), (-1, 1), (1, 1), (1, -1))]
        d.polygon(inner, fill=MINT)
    # cut round, drawn at 4x for a smooth edge, then the ink ring on the edge
    k = 4
    mask = Image.new("L", (SIZE * k, SIZE * k), 0)
    md = ImageDraw.Draw(mask)
    rad = CUT * SCALE * k
    c = SIZE * k / 2
    md.ellipse((c - rad, c - rad, c + rad, c + rad), fill=255)
    mask = mask.resize((SIZE, SIZE), Image.LANCZOS)
    big.putalpha(mask)
    ring = Image.new("RGBA", (SIZE * k, SIZE * k), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    width = 7 * k
    rd.ellipse((c - rad, c - rad, c + rad, c + rad), outline=INK + (255,), width=width)
    big.alpha_composite(ring.resize((SIZE, SIZE), Image.LANCZOS))
    big.save(out, optimize=True)
    print("wrote", out, os.path.getsize(out) // 1024, "KB")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--samples", type=int, default=48)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    town = R.item(TOWN)
    ground = R.box((0, -1.2, 0), (1400, 1.0, 1400), (0.55, 0.74, 0.5))
    for name, extra in (("CleanACat_UI_Town_Map", []), ("CleanACat_UI_Town_Map_Winter", [R.item(WINTER)])):
        raw = os.path.join(a.out, name + "-raw.png")
        R.render([ground, town] + extra, raw, width=SIZE * 2, height=SIZE * 2, cam_from=(0.0, 600.0, 0.01),
                 look_at=(0.0, 0.0, 0.0), ortho=ACROSS, samples=a.samples)
        finish(raw, town, os.path.join(a.out, name + ".png"))
        os.remove(raw)


if __name__ == "__main__":
    main()
