"""Contact sheet for the empty spa look (issue 3317, switch emptyDoors): the look on main (the waiting signpost, the
half shutter and the cat on a mat) beside the new one (the glass doors shut, the Empty sign on them, the closed
spa's curtains without its `_Step` pieces) on each plot, a customer for scale, and one tile with a colour per part.

    .venv/bin/python library/areas/model/tools/empty_doors_sheet.py OUT.png [tile numbers]

The sign's word is a SurfaceGui in the game (StreetDressController), not a part: here the Screen part is drawn in a
marker colour, found in the picture and painted over with the word. Needs bpy, numpy and pillow.
"""

import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "assets", "clean-a-cat", "blender"))

import bpy  # noqa: E402,F401
import numpy as np  # noqa: E402
import rbx_render as R  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

DOORS, SIGN, POST = "CleanACat_Prop_GlassDoors", "CleanACat_Prop_EmptySign", "CleanACat_Prop_WaitingSign"
FIGURE = "CleanACat_NPC_Customer_Bea"
POST_AT = (-5.0, 0.5, -25.0)       # WaitingSignRules.OFFSET
TILE = (800, 640)
DOOR = (-5.0, 5.0, -16.5)          # the doorway's middle, in the plot's frame (Roblox)
MARK = (1.0, 0.0, 1.0)
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def empty(rand=False):
    out = R.item(DOORS) + R.item(SIGN)
    rng = random.Random(5)
    for p in out:
        if rand:
            p["color"], p["alpha"] = (rng.random(), rng.random(), rng.random()), 1.0
        elif p["name"] == "Screen":
            p["color"] = MARK
    return out


def closed(which, step):
    return [p for p in R.item("CleanACat_Prop_ClosedSpa" + which) if step or "_Step" not in p["path"] + p["name"]]


def word(img):
    """Paint the marked Screen cream again and write the word on it."""
    a = np.asarray(img).astype(int)
    hit = (a[..., 0] > 150) & (a[..., 1] < 110) & (a[..., 2] > 150)
    if not hit.any():
        return img
    ys, xs = np.where(hit)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    d = ImageDraw.Draw(img)
    d.rectangle((x0, y0, x1, y1), fill=(250, 246, 236))
    size = max(8, int((y1 - y0) * 0.8))
    font = ImageFont.truetype(FONT, size)
    while d.textlength("Empty", font=font) > (x1 - x0) * 0.9 and size > 6:
        size -= 1
        font = ImageFont.truetype(FONT, size)
    d.text(((x0 + x1) / 2, (y0 + y1) / 2), "Empty", fill=(47, 62, 92), font=font, anchor="mm")
    return img


def shot(which, new, eye, look, lens=35, figure=None, rand=False, plot=True):
    items = [R.box((0, -0.25, -30), (160, 0.5, 160), (0.78, 0.86, 0.74))]
    if plot:
        items.append(R.item("CleanACat_Area_SpaPlot" + which))
        items.append(closed(which, not new))
    if new:
        items.append(empty(rand))
    elif plot:
        items.append(R.item(POST, at=POST_AT))
    if figure:
        items.append(R.item(FIGURE, at=figure))
    tmp = "/tmp/empty-doors-tile.png"
    R.render(items, tmp, width=TILE[0], height=TILE[1], cam_from=eye, look_at=look, lens=lens, samples=40)
    img = Image.open(tmp).convert("RGB")
    return img if rand else word(img)


def main(out):
    street, close = (-14.0, 8.0, -44.0), (-8.5, 5.5, -27.5)
    tiles = [
        ("On main: signpost, shutter, cat", "Inside", False, street, DOOR, 30, {}),
        ("New: shut doors, Empty sign", "Inside", True, street, DOOR, 30, {}),
        ("New, close, a customer for scale", "Inside", True, close, DOOR, 35, {"figure": (-1.5, 0.5, -19.5)}),
        ("New, big plot", "Big", True, street, DOOR, 30, {}),
        ("New, first plot", "", True, street, DOOR, 30, {}),
        ("A colour per part", "", True, (-7.5, 5.5, -25.0), DOOR, 35, {"rand": True, "plot": False}),
    ]
    only = [a for a in sys.argv[2:]]
    w, h = TILE
    sheet = Image.new("RGB", (w * 3, h * 2), (250, 248, 244))
    d = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(FONT, 28)
    for i, (text, which, new, eye, look, lens, more) in enumerate(tiles):
        if only and str(i) not in only:
            continue
        x, y = (i % 3) * w, (i // 3) * h
        sheet.paste(shot(which, new, eye, look, lens, **more), (x, y))
        d.rectangle((x, y, x + d.textlength(text, font=font) + 28, y + 48), fill=(250, 248, 244))
        d.text((x + 14, y + 8), text, fill=(60, 50, 70), font=font)
    sheet.save(out, optimize=True)
    print("wrote", out, sheet.size, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main(sys.argv[1])
