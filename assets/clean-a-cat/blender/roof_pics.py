"""Tile pictures for the roof looks (switch roofSplit, issue 3924): a ceiling beam with the look's own ornaments
hanging from it, one big and two small, so a child sees "this hangs from the ceiling" and which set it is. Pictures only, never exported.

    python roof_pics.py <raw folder> [<Look> ...]      (the bpy venv, see README.md)
    python3 ui_compose.py <raw folder> <out folder> <sheet.png>

Writes shop_Roof<Look>.png for every look in RoofLookRules.ROOFS (raw); ui_compose trims them to 512 px and adds the
ink outline (the _ink copy is the one to upload). The ornaments are the game's own Parts, read from the overhead model
(CleanACat_Theme_<Look>Overhead) or, for the CatPass and pack looks, from the look's own model, so the picture shows
what the ceiling will show. No words, no hands.
"""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
import numpy as np  # noqa: E402

import rbx_render as R  # noqa: E402

WOOD = (0.80, 0.62, 0.42)
BEAM_Z = 17.0                     # the overhead models' middle beam (overheads.BEAMS)
BEAM_AT = 0.0                     # the picture's beam: its underside at y 0
WIDE = 5.4

# look: (its big middle ornament, the small ones beside it: places along the beam, left to right; the cords' colour)
# A round one has one small one beside it: a big round with a small one each side read as a cartoon mouse's head.
OVERHEADS = {
    "Wreath": (1, (0,), (0.87, 0.69, 0.30)),              # and a garland
    "LitTree": (1, (0, 2), (0.87, 0.69, 0.30)),
    "GingerbreadCounter": (1, (0, 2), (0.80, 0.28, 0.24)),
    "BubbleWallpaper": (1, (0,), (0.98, 0.96, 0.92)),
    "CandyStripes": (2, (1, 3), (1.0, 0.59, 0.70)),
    "PicnicPlaid": (2, (1,), (0.98, 0.96, 0.92)),
    "Diamonds": (2, (1, 3), (0.87, 0.69, 0.30)),
    "PawPrints": (1, (0, 2), (1.0, 0.59, 0.70)),
    # (moreWalls, issue 5199)
    "Hearts": (1, (0, 2), (1.0, 0.55, 0.67)),
    "Clouds": (1, (0, 2), (0.98, 0.96, 0.92)),
    "Daisies": (1, (0,), (0.36, 0.66, 0.36)),
    "Checkers": (2, (1,), (0.59, 0.44, 0.84)),
    "Fish": (1, (0,), (0.30, 0.68, 0.66)),
    "RainbowStripes": (2, (1, 3), (0.98, 0.96, 0.92)),
}
APRICOT = (0.95, 0.56, 0.32)      # the Peach lantern a step deeper: a big plain peach round read as skin at the image gate
BUTTER = (1.0, 0.86, 0.40)        # the Moonbeam lantern a step deeper (issue 4927): the pale butter drew as tan
VIOLET = (142 / 255, 124 / 255, 240 / 255)
GOLD = (1.0, 0.80, 0.16)          # the lit gold as the game shows it (palette.LIT_SHOWN)
OWN = ("Mint", "Peach", "Lilac", "Disco", "Royal", "Moonbeam", "Rainbow", "StarryNight")
CREAM = (0.98, 0.96, 0.92)
# look: (its middle piece's height, how far under the beam it starts, its cord's colour)
MIDDLE = {"Royal": (1.9, 0.75, CREAM), "Rainbow": (2.2, 1.05, CREAM), "StarryNight": (3.4, 0.6, GOLD)}
FLAGS = {"StarryNight": VIOLET}   # the bunting's flags to draw where the nearest two miss the look's own colour


def extent(ps):
    low, high = np.full(3, 1e9), np.full(3, -1e9)
    for p in ps:
        reach = np.abs(p["m"][:3, :3]) @ (p["size"] / 2)
        low = np.minimum(low, p["m"][:3, 3] - reach)
        high = np.maximum(high, p["m"][:3, 3] + reach)
    return low, high


def hang(ps, x, drop, tall, cord):
    """Copies of `ps` scaled to `tall` studs high, their middle at `x`, their top `drop` under the beam, on a cord."""
    low, high = extent(ps)
    k = tall / (high[1] - low[1])
    mid = (low + high) / 2
    out = []
    for p in ps:
        q = dict(p)
        q["m"] = p["m"].copy()
        q["m"][:3, 3] = (p["m"][:3, 3] - [mid[0], high[1], mid[2]]) * k + [x, BEAM_AT - drop, 0]
        q["size"] = p["size"] * k
        out.append(q)
    return out + R.box((x, BEAM_AT - drop / 2, 0), (0.12, drop + 0.2, 0.12), cord)


def beam():
    return R.box((0, BEAM_AT + 0.35, 0), (WIDE, 0.7, 0.9), WOOD)


def ornaments(look):
    """The overhead model's ornaments on the middle beam, one list of parts for each hanging place, left to right."""
    ps = [p for p in R.placed("CleanACat_Theme_%sOverhead" % look)
          if abs(p["m"][2, 3] - BEAM_Z) < 1.4 and p["alpha"] > 0.01]
    low = [p for p in ps if p["m"][1, 3] < 14.75 and not (p["size"].min() < 0.09 and p["size"].max() > 0.45)]
    low.sort(key=lambda p: p["m"][0, 3])
    groups = []
    for p in low:
        if groups and p["m"][0, 3] - groups[-1][-1]["m"][0, 3] < 1.0:
            groups[-1].append(p)
        else:
            groups.append([p])
    return [g for g in groups if extent(g)[1][1] - extent(g)[0][1] > 0.5]


def garland():
    out = []
    greens = ((0.36, 0.66, 0.36), (0.25, 0.47, 0.33))
    n = 9
    for i in range(n):
        x = (i - (n - 1) / 2) * WIDE / n
        out += R.box((x, BEAM_AT - 0.12 - 0.25 * (1 - (2 * x / WIDE) ** 2), -0.5), (WIDE / n + 0.1, 0.62, 0.6), greens[i % 2])
    for x in (-1.7, -0.6, 0.6, 1.7):
        out += R.box((x, BEAM_AT - 0.25, -0.84), (0.22, 0.22, 0.12), (0.80, 0.24, 0.24))
    return out


def scene(look):
    items = [beam()]
    if look in OVERHEADS:
        big, small, cord = OVERHEADS[look]
        groups = ornaments(look)
        pair = len(small) == 2
        items.append(hang(groups[big], 0 if pair else -0.8, 1.0, 2.9, cord))
        if look == "Wreath":
            items.append(garland())
        beside = [groups[i] for i in small]
        for g, x in zip(beside, (-1.95, 1.95) if pair else (1.75,)):
            low, high = extent(g)
            tall = min(1.5, 1.5 * (high[1] - low[1]) / (high[0] - low[0]))     # no wider than 1.5 either
            items.append(hang(g, x, 0.45, tall, cord))
        return items
    ps = [p for p in R.placed("CleanACat_Theme_" + look) if p["alpha"] > 0.01]
    middle = [p for p in ps if abs(p["m"][0, 3]) < 2 and abs(p["m"][2, 3]) < 2 and p["size"].max() < 4
              and not (p["size"].min() < 0.11 and p["size"].max() > 1.0)]
    if look == "Royal":
        middle = [p for p in middle if p["m"][1, 3] < 14.8]                    # the crown without its cord
    if look == "Peach":
        middle = [dict(p, color=APRICOT) if p["size"].max() > 1 else p for p in middle]
    if look == "Moonbeam":
        middle = [dict(p, color=BUTTER) if p["size"].max() > 1 else p for p in middle]
    tall, drop, cord = MIDDLE.get(look, (2.5, 0.75, CREAM))
    items.append(hang(middle, 0, drop, tall, cord))
    flags = {}
    for p in ps:
        if p["size"].max() < 0.6 and p["m"][1, 3] > 15.3 and abs(p["m"][0, 3]) > 2.5:
            flags.setdefault((round(p["m"][0, 3], 1), round(p["m"][2, 3], 1)), []).append(p)
    whole = [f for f in flags.values() if len(f) == 3
             and (look not in FLAGS or np.abs(np.subtract(f[0]["color"], FLAGS[look])).max() < 0.02)]
    whole.sort(key=lambda f: (abs(f[0]["m"][0, 3]), f[0]["m"][0, 3], f[0]["m"][2, 3]))
    for i, x in enumerate((-2.1, 2.1)):
        items.append(hang(whole[i], x, 0.05, 1.5, WOOD))
    return items


def main(out, only=()):
    os.makedirs(out, exist_ok=True)
    for look in only or OWN + tuple(OVERHEADS):
        path = os.path.join(out, "shop_Roof%s.png" % look)
        R.render(scene(look), path, width=64, height=64, cam_from=(-6, -4.5, -20), look_at=(0, -1.6, 0), ortho=7.4,
                 samples=1)
        s = bpy.context.scene                        # the same scene again, big and on a see-through ground
        s.render.film_transparent = True
        s.render.image_settings.color_mode = "RGBA"
        s.render.resolution_x = s.render.resolution_y = 1024
        s.cycles.samples = 24
        bpy.ops.render.render(write_still=True)
        print("wrote", path, flush=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
