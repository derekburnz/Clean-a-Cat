"""Pictures of the walk-in spa's wall counter in each state, from the Part models (issue 2579).

    python counter_wall_sheet.py <blender dir> <states dir> <out file> [--width 960] [--samples 24] [--ginger]

`states dir` is what `counter_wall_check.py --keep DIR` wrote: the plot with the counter as the game builds it at
no tier and at tiers 1 to 4. Each state is drawn from the lobby (as a customer sees it) and from the wash floor,
with customers at their places, cats on the top and an owner at the check-in end for scale; the last tile is the
whole room from above at no tier. The tiles are put together into one sheet.
"""
import argparse
import os
import sys

ap = argparse.ArgumentParser()
ap.add_argument("blender")
ap.add_argument("states")
ap.add_argument("out")
ap.add_argument("--width", type=int, default=960)
ap.add_argument("--samples", type=int, default=24)
ap.add_argument("--ginger", action="store_true")
args = ap.parse_args()
sys.path.insert(0, args.blender)
import bpy  # noqa: E402,F401
import numpy as np  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402
import rbx_render as R  # noqa: E402

HOME = R.RBX
PLACES = {0: 3, 1: 4, 2: 5, 3: 6, 4: 6}
NAMES = {0: "no tier, 3 places", 1: "Wood, 4 places", 2: "Painted, 5 places", 3: "Marble, 6 places",
         4: "Gold Marble, 6 places"}


def state(name):
    R.RBX = args.states
    ps = R.placed(name)
    tree = R.load(name)
    R.RBX = HOME
    spots = {}
    for p in R.parts(tree):
        for k, m in p["atts"].items():
            spots[k] = p["m"] @ m
    keep = []
    for p in ps:
        tag = p["path"] + "/" + p["name"]
        if "_Roof" in tag or "_Barrier" in tag or "_Canopy" in tag or "Outside" in tag or "_Show_Tier" in tag:
            continue
        keep.append(p)
    return keep, spots


def at(asset, m):
    ps = R.placed(asset)
    for p in ps:
        p["m"] = m @ p["m"]
    return [p for p in ps if "_Barrier" not in p["path"] and "_Barrier" not in p["name"]]


def scene(tier):
    plot, s = state("CounterWall_T%d" % tier + ("_Ginger" if args.ginger else ""))
    items = [plot, at("CleanACat_Station_Tub", s["SpotTub"])]
    items.append(at("CleanACat_NPC_Customer_Bea", s["SpotCounter1"]))
    items.append(at("CleanACat_Cat_Marmalade_Sit", s["SpotCounterCat1"]))
    last = PLACES[tier]
    items.append(at("CleanACat_NPC_Customer_Theo", s["SpotCounter%d" % last]))
    items.append(at("CleanACat_Cat_Marmalade_Sit", s["SpotCounterCat%d" % last]))
    tub = s["SpotTub"].copy()
    tub[0, 3] += 4.2
    tub[2, 3] -= 1.0
    items.append(at("CleanACat_NPC_Staff_Jo", tub))
    return items


VIEWS = (("lobby", (-12.0, 10.0, -15.0), (11.0, 2.0, 0.5), 22),
         ("wash", (-12.0, 10.0, 15.5), (11.0, 2.0, 0.5), 22))
TOP = ("top", (10.0, 40.0, -22.0), (10.0, 0.0, 2.0), 26)

tiles = []
h = int(args.width * 0.5625)
tmp = os.path.dirname(os.path.abspath(args.out))
for tier in range(0, 5):
    items = scene(tier)
    for view, eye, look, lens in VIEWS + ((TOP,) if tier == 0 else ()):
        path = os.path.join(tmp, "_cw-t%d-%s.png" % (tier, view))
        R.render(items, path, width=args.width, height=h, cam_from=eye, look_at=look, lens=lens, samples=args.samples)
        tiles.append((path, "%s, from the %s" % (NAMES[tier], view)))
cols = 2
rows = (len(tiles) + cols - 1) // cols
sheet = Image.new("RGB", (cols * args.width, rows * (h + 34)), (250, 246, 240))
draw = ImageDraw.Draw(sheet)
for i, (path, label) in enumerate(tiles):
    x, y = (i % cols) * args.width, (i // cols) * (h + 34)
    sheet.paste(Image.open(path).convert("RGB"), (x, y + 34))
    draw.text((x + 12, y + 10), label, fill=(60, 50, 50))
    os.remove(path)
sheet.save(args.out, quality=88)
print("wrote", args.out)
