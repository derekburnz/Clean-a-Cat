"""Each inside spa look with its overhead piece, in the walk-in room, from the counter (issue 3073, overheadLooks).

    python overhead_sheet.py <blender dir> <out dir> [--looks Mint,Wreath,...] [--views counter,door] [--before]

Each picture is the walk-in plot at tier 3 with its roof and ceiling off (so the sun lights the room), the look's own
theme model at the plot's pivot (as PassWearService stands it with themeFloor on), its overhead model
CleanACat_Theme_<Look>Overhead when there is one (not with --before), the tub, a builder and two customers for
scale, and the inside walls tinted the look's wall colour (ThemeInsideRules.INSIDE, copied below). Then one contact
sheet, `overhead-<view>.jpg`, of every look.
"""
import argparse
import os
import sys

ap = argparse.ArgumentParser()
ap.add_argument("blender")
ap.add_argument("out")
ap.add_argument("--looks", default="")
ap.add_argument("--views", default="counter")
ap.add_argument("--before", action="store_true")
ap.add_argument("--width", type=int, default=960)
ap.add_argument("--samples", type=int, default=16)
args = ap.parse_args()
sys.path.insert(0, args.blender)
import bpy  # noqa: E402,F401
import numpy as np  # noqa: E402
import rbx_render as R  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

PLOT = "CleanACat_Area_SpaPlotInside"
# the inside wall colour per look (ThemeInsideRules.INSIDE); looks with none keep the plot's cream
WALLS = {"Mint": (176, 230, 207), "Peach": (255, 204, 170), "Lilac": (214, 196, 240), "Disco": (60, 70, 110),
         "Royal": (200, 120, 150), "BubbleWallpaper": (168, 216, 240), "CandyStripes": (255, 238, 243),
         "PicnicPlaid": (236, 248, 241), "Diamonds": (240, 233, 252), "PawPrints": (255, 243, 226),
         "Hearts": (255, 224, 232), "Clouds": (134, 200, 246), "Daisies": (255, 206, 110),
         "Checkers": (255, 249, 242), "Fish": (98, 206, 200), "RainbowStripes": (255, 249, 242)}
LOOKS = ["Mint", "Peach", "Lilac", "Disco", "Royal", "Wreath", "StringLights", "SnowyRoof", "LitTree",
         "GingerbreadCounter", "AdventStar", "BubbleWallpaper", "CandyStripes", "PicnicPlaid", "Diamonds",
         "PawPrints", "Hearts", "Clouds", "Daisies", "Checkers", "Fish", "RainbowStripes"]
# a look's own model, where it is not CleanACat_Theme_<Look> (the built look stands its walk-in twin)
OWN = {"BubbleWallpaper": "CleanACat_Build_BubbleWallpaper_Inside"}
PATTERN = ("CandyStripes", "PicnicPlaid", "Diamonds", "PawPrints", "Hearts", "Clouds", "Daisies", "Checkers", "Fish",
           "RainbowStripes")   # no model of their own


def spots():
    out = {}
    for p in R.parts(R.load(PLOT)):
        for k, m in p["atts"].items():
            out[k] = p["m"] @ m
    return out


def at_spot(asset, m):
    ps = R.placed(asset)
    for p in ps:
        p["m"] = m @ p["m"]
    return [p for p in ps if "_Barrier" not in p["path"] and "_Barrier" not in p["name"]]


def exists(name):
    return os.path.exists(os.path.join(R.RBX, name + ".model.json"))


def scene(look):
    s = spots()
    room = []
    wall = WALLS.get(look)
    for p in R.placed(PLOT):
        tag = p["path"] + "/" + p["name"]
        if "_Barrier" in tag or "_Roof" in tag or "_Ceiling" in tag or "Outside" in tag or "_Canopy" in tag:
            continue
        if wall and tag.endswith("_Wall"):
            p["color"] = tuple(c / 255 for c in wall)
        room.append(p)
    items = [room, at_spot("CleanACat_Station_Tub", s["SpotTub"])]
    items.append(at_spot("CleanACat_NPC_Builder", s["SpotBuilder"]))
    items.append(at_spot("CleanACat_NPC_Customer_Bea", s["SpotCounter1"]))
    items.append(at_spot("CleanACat_NPC_Customer_Theo", s["SpotCounter3"]))
    items.append(at_spot("CleanACat_Build_WaitSeats1", s["SpotWaitSeats"]))
    own = OWN.get(look, "CleanACat_Theme_" + look)
    if look not in PATTERN and exists(own):
        items.append(R.placed(own))
    over = "CleanACat_Theme_%sOverhead" % look
    if not args.before and exists(over):
        items.append(R.placed(over))
    return items


def cams():
    # behind the counter, a player's eye over the pickup end, looking down the wash floor to the back wall
    yield "counter", (-3.0, 7.5, -12.0), (0.0, 7.0, 30.0), 18
    # in the door, looking up the room a little
    yield "door", (-5.0, 6.0, -14.5), (0.0, 9.0, 20.0), 16
    # from the back corner toward the counter
    yield "back", (20.0, 9.0, 30.0), (-4.0, 7.0, -4.0), 18
    # close on the middle beam's swags, to check the pieces
    yield "close", (6.0, 9.0, 10.5), (6.0, 10.6, 17.0), 22


looks = [x for x in args.looks.split(",") if x] or LOOKS
os.makedirs(args.out, exist_ok=True)
for view, eye, look_at, lens in cams():
    if view not in args.views.split(","):
        continue
    tiles = []
    for look in looks:
        path = os.path.join(args.out, "%s-%s%s.png" % (look, view, "-before" if args.before else ""))
        R.render(scene(look), path, width=args.width, height=int(args.width * 0.5625), cam_from=eye,
                 look_at=look_at, lens=lens, samples=args.samples)
        tiles.append((look, path))
        print("wrote", path, flush=True)
    cols = 4 if len(tiles) > 4 else len(tiles)
    rows = (len(tiles) + cols - 1) // cols
    tw, th = 480, 270
    sheet = Image.new("RGB", (cols * tw, rows * (th + 24)), (250, 246, 240))
    draw = ImageDraw.Draw(sheet)
    for i, (look, path) in enumerate(tiles):
        im = Image.open(path).convert("RGB").resize((tw, th))
        x, y = (i % cols) * tw, (i // cols) * (th + 24)
        sheet.paste(im, (x, y + 24))
        draw.text((x + 6, y + 6), look, fill=(60, 50, 50))
    out = os.path.join(args.out, "overhead-%s%s.jpg" % (view, "-before" if args.before else ""))
    sheet.save(out, quality=88)
    print("wrote", out)
