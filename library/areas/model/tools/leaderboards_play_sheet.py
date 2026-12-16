"""Contact sheet for the Top Players layer on the leaderboard row (issue 3343): the row as it is and with
CleanACat_Prop_LeaderboardsPlay standing on Board 1, each drawn from its Part model files by one camera, a customer
in front for scale; then Board 1's header and crest close up, before, after and with every part of the layer in its
own colour (a loose or doubled piece shows).

    .venv/bin/python library/areas/model/tools/leaderboards_play_sheet.py OUT.png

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

ROW = "CleanACat_Prop_Leaderboards"
LAYER = ROW + "Play"
FIGURE = "CleanACat_NPC_Customer_Bea"
GROUND = (0.78, 0.86, 0.74)
TILE = (900, 640)
BX = 9.36                      # Board 1's middle along the row


def _scene(layer, rand=False, figure_at=(BX - 4.4, 0, -5.0)):
    items = [R.box((0, -0.25, 0), (120, 0.5, 120), GROUND), R.item(ROW), R.item(FIGURE, at=figure_at)]
    if layer:
        parts = R.item(LAYER)
        if rand:
            rng = random.Random(7)
            for p in parts:
                p["color"] = (rng.random(), rng.random(), rng.random())
        items.append(parts)
    return items


def main(out):
    tmp = os.path.splitext(out)[0] + "-tile.png"
    w, h = TILE
    head = 50
    sheet = Image.new("RGB", (w * 3, (h + head) * 2), (250, 248, 244))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 28)
    except OSError:
        font = ImageFont.load_default()
    wide = ((-12, 9.5, -46), (0.0, 7.0, 0.0), 40)
    one = ((BX - 2.0, 8.5, -30.0), (BX, 8.6, 0.0), 40)
    near = ((BX - 1.0, 13.6, -17.0), (BX, 13.6, 0.0), 60)
    tiles = (("The row now", _scene(False), wide), ("With the Top Players layer", _scene(True), wide),
             ("Board 1 with the layer", _scene(True), one),
             ("Header and crest now", _scene(False), near), ("Header and crest with the layer", _scene(True), near),
             ("The layer, one colour a part", _scene(True, rand=True), near))
    for i, (text, items, (eye, look, lens)) in enumerate(tiles):
        col, row = i % 3, i // 3
        R.render(items, tmp, width=w, height=h, cam_from=eye, look_at=look, lens=lens, samples=48)
        sheet.paste(Image.open(tmp).convert("RGB"), (col * w, row * (h + head) + head))
        os.remove(tmp)
        d.text((col * w + 16, row * (h + head) + 10), text, fill=(60, 50, 70), font=font)
    sheet.save(out, optimize=True)
    print("wrote", out, sheet.size, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main(sys.argv[1])
