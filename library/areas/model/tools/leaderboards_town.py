"""The leaderboard row where the game stands it (issues 2345 and 2321): on Bubble Square at the town's
Spot_Leaderboards, drawn from the Part model files, seen from where players stand.

    .venv/bin/python library/areas/model/tools/leaderboards_town.py OUT.png [CleanACat_Prop_LeaderboardsWide]

Six looks on one sheet: from the fountain's rim; from where the walks of spa 4 (straight across the square), spa 6
and the two spas beside the row (1 and 2, which see its ends) meet the square; and a plan from straight above (the
paw stripes mark the two walks' middles and show how much room the row's ends have). A customer stands in front of
the row for scale. The spot's place and facing are read from the town's model file, so
a moved spot shows here. Needs bpy, numpy and pillow.
"""

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "assets", "clean-a-cat", "blender"))

import bpy  # noqa: E402,F401
import numpy as np  # noqa: E402
import rbx_render as R  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

TOWN = "CleanACat_Area_TownRing"
FIGURE = "CleanACat_NPC_Customer_Bea"
TILE = (900, 640)


def spot(name="Spot_Leaderboards"):
    """The spot's world place and the yaw (degrees, as rbx_render turns a model) that points a model's front at
    the way the spot looks."""
    for p in R.parts(R.load(TOWN)):
        if name in p["atts"]:
            m = p["m"] @ p["atts"][name]
            look = -m[:3, 2]
            return m[:3, 3], math.degrees(math.atan2(-look[0], -look[2])), look
    raise SystemExit(name + " is not in " + TOWN)


def main(out, row="CleanACat_Prop_Leaderboards"):
    at, yaw, look = spot()
    right = np.array([-look[2], 0.0, look[0]])                     # the viewer's left when facing the row
    out_dir = np.array([at[0], 0.0, at[2]]) / math.hypot(at[0], at[2])
    items = [R.box((0, -0.6, 0), (800, 1.0, 800), (0.62, 0.8, 0.55)), R.item(TOWN), R.item(row, at=tuple(at), yaw=yaw),
             R.item(FIGURE, at=tuple(at + look * 7.0 + right * 5.0), yaw=yaw + 180)]
    mid = at + np.array([0.0, 7.5, 0.0])
    eye_h = np.array([0.0, 6.5, 0.0])

    def walk_mouth(bearing):                                       # where a spa's walk meets the square
        t = math.radians(bearing)
        return np.array([62.0 * math.sin(t), 0.0, -62.0 * math.cos(t)]) + eye_h

    shots = (("from the fountain's rim", out_dir * 23.0 + eye_h, mid, 28, None),
             ("from spa 4's walk, across the square", walk_mouth(0.0), mid, 70, None),
             ("from spa 6's walk", walk_mouth(120.0), mid, 50, None),
             ("from spa 1's walk, beside the row", walk_mouth(180.0), mid, 28, None),
             ("from spa 2's walk, beside the row", walk_mouth(240.0), mid, 28, None),
             ("from above", at + np.array([0.0, 200.0, 0.0]) - look * 0.01, at, None, 80.0))
    w, h = TILE
    sheet = Image.new("RGB", (w * 3, h * 2), (250, 248, 244))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 30)
    except OSError:
        font = ImageFont.load_default()
    tmp = os.path.splitext(out)[0] + "-tile.png"
    for i, (text, eye, target, lens, ortho) in enumerate(shots):
        R.render(items, tmp, width=w, height=h, cam_from=tuple(eye), look_at=tuple(target), lens=lens or 50, ortho=ortho,
                 samples=40)
        x, y = (i % 3) * w, (i // 3) * h
        sheet.paste(Image.open(tmp).convert("RGB"), (x, y))
        os.remove(tmp)
        d.text((x + 16, y + 12), text, fill=(60, 50, 70), font=font, stroke_width=3, stroke_fill=(255, 255, 255))
    sheet.save(out, optimize=True)
    print("wrote", out, sheet.size, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main(*sys.argv[1:3])
