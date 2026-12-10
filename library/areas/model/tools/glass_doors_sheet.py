"""Contact sheet for the spa front's glass doors (issue 2775): the Part model on each plot, shut, half open and open,
a customer in the doorway for scale, from the street and from inside, and one tile with a colour per part.

    .venv/bin/python library/areas/model/tools/glass_doors_sheet.py OUT.png

Leaves are slid the way Effects/GlassDoors.luau slides them: each leaf Model by its SlideX times the open amount.
Needs bpy, numpy and pillow.
"""

import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "assets", "clean-a-cat", "blender"))

import bpy  # noqa: E402,F401
import rbx_render as R  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

DOORS = "CleanACat_Prop_GlassDoors"
FIGURE = "CleanACat_NPC_Customer_Bea"
SLIDE = 2.7
TILE = (800, 640)
DOOR = (-5.0, 5.0, -16.5)          # the doorway's middle, in the plot's frame (Roblox)


def doors(amount, rand=False):
    out = R.item(DOORS)
    rng = random.Random(3)
    for p in out:
        side = 1 if "_LeafL" in p["path"] + p["name"] else -1 if "_LeafR" in p["path"] + p["name"] else 0
        m = p["m"].copy()
        m[0, 3] += side * SLIDE * amount
        p["m"] = m
        if rand:
            p["color"], p["alpha"] = (rng.random(), rng.random(), rng.random()), 1.0
    return out


def shot(plot, amount, eye, look, lens=35, figure=(-5.0, 0.5, -19.5), yaw=0.0, rand=False):
    items = [R.box((0, -0.25, -30), (140, 0.5, 140), (0.78, 0.86, 0.74)), doors(amount, rand)]
    if plot:
        items.append(R.item(plot))
    if figure:
        items.append(R.item(FIGURE, at=figure, yaw=yaw))
    tmp = "/tmp/glass-doors-tile.png"
    R.render(items, tmp, width=TILE[0], height=TILE[1], cam_from=eye, look_at=look, lens=lens, samples=40)
    return Image.open(tmp).convert("RGB")


def main(out):
    street, close, inside = (-12.0, 7.0, -38.0), (-9.5, 5.5, -27.5), (-1.0, 6.0, -5.0)
    tiles = [
        ("Walk-in plot, shut", "CleanACat_Area_SpaPlotInside", 0.0, street, DOOR, 35, {}),
        ("Walk-in plot, half open", "CleanACat_Area_SpaPlotInside", 0.5, close, DOOR, 35, {}),
        ("Walk-in plot, open", "CleanACat_Area_SpaPlotInside", 1.0, close, DOOR, 35, {"figure": (-5.0, 0.5, -17.0)}),
        ("Big plot, shut", "CleanACat_Area_SpaPlotBig", 0.0, close, DOOR, 35, {}),
        ("First plot, open", "CleanACat_Area_SpaPlot", 1.0, close, DOOR, 35, {}),
        ("From inside, shut", "CleanACat_Area_SpaPlotInside", 0.0, inside, DOOR, 28,
         {"figure": (-5.0, 0.5, -13.5), "yaw": 180.0}),
        ("No plot, shut", None, 0.0, (-8.5, 5.0, -27.0), DOOR, 35, {}),
        ("No plot, open", None, 1.0, (-8.5, 5.0, -27.0), DOOR, 35, {}),
        ("A colour per part, half open", None, 0.5, (-8.5, 5.0, -27.0), DOOR, 35, {"rand": True}),
    ]
    only = [a for a in sys.argv[2:]]
    w, h = TILE
    sheet = Image.new("RGB", (w * 3, h * 3), (250, 248, 244))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 28)
    except OSError:
        font = ImageFont.load_default()
    for i, (text, plot, amount, eye, look, lens, more) in enumerate(tiles):
        if only and str(i) not in only:
            continue
        x, y = (i % 3) * w, (i // 3) * h
        sheet.paste(shot(plot, amount, eye, look, lens, **more), (x, y))
        d.rectangle((x, y, x + d.textlength(text, font=font) + 28, y + 48), fill=(250, 248, 244))
        d.text((x + 14, y + 8), text, fill=(60, 50, 70), font=font)
    sheet.save(out, optimize=True)
    print("wrote", out, sheet.size, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main(sys.argv[1])
