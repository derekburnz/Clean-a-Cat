"""Contact sheet for the leaderboard row (issues 2345 and 2321): our old three boards, Catch a Cat Cafe's row and our
new row, each drawn from its Part model file by one camera, a customer beside each for scale.

    .venv/bin/python library/areas/model/tools/leaderboards_sheet.py OLD.model.json THEIRS.model.json OUT.png [--before] [--random]

OLD is our file before the rebuild (git show <old commit>:assets/clean-a-cat/rbx/CleanACat_Prop_Leaderboards.model.json),
THEIRS is Cat-Cafe's assets/cat-cafe/rbx/CatCafe_Town_LeaderboardRow.model.json. The new row is read from
assets/clean-a-cat/rbx. Rows: from the front, from behind, then three more looks at the new row (one board, the
crests and the sleeping cat, from above). --before draws only the first two columns (the sheet made before any swap). --random gives
every part of the new row its own colour in the third row, which shows a loose or doubled piece. Needs bpy, numpy
and pillow.
"""

import json
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "assets", "clean-a-cat", "blender"))

import bpy  # noqa: E402,F401
import rbx_render as R  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

NEW = "CleanACat_Prop_Leaderboards"
FIGURE = "CleanACat_NPC_Customer_Bea"
GROUND = (0.78, 0.86, 0.74)
TILE = (900, 640)
LABELS = {"old": "Ours before", "theirs": "Catch a Cat Cafe: leaderboard row", NEW: "Ours now"}
EYE, LOOK = (-12, 9.5, -46), (0.0, 7.0, 0.0)


def _load(key, path):
    with open(path, encoding="utf-8") as f:
        R._cache[key] = json.load(f)


def _scene(name, yaw, figure=True, rand=False, figure_at=(9.0, 0, -6.0)):
    """One row turned `yaw` on a ground slab, a customer in front of it facing the camera."""
    row = R.item(name, yaw=yaw)
    if rand:
        rng = random.Random(7)
        for p in row:
            if p["alpha"] > 0.5:
                p["color"] = (rng.random(), rng.random(), rng.random())
    items = [R.box((0, -0.25, 0), (120, 0.5, 120), GROUND), row]
    if figure:
        items.append(R.item(FIGURE, at=figure_at))
    return items


def _shot(items, path, eye, look, lens=40):
    R.render(items, path, width=TILE[0], height=TILE[1], cam_from=eye, look_at=look, lens=lens, samples=48)
    img = Image.open(path).convert("RGB")
    os.remove(path)
    return img


def main(old, theirs, out, before=False, rand=False):
    _load("old", old)
    _load("theirs", theirs)
    names = ["old", "theirs"] + ([] if before else [NEW])
    tmp = os.path.splitext(out)[0] + "-tile.png"
    w, h = TILE
    head = 60
    sheet = Image.new("RGB", (w * len(names), h * (2 if before else 3) + head), (250, 248, 244))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 30)
    except OSError:
        font = ImageFont.load_default()

    def tag(col, row, text):
        d.text((col * w + 16, head + row * h + 12), text, fill=(60, 50, 70), font=font)

    for col, name in enumerate(names):
        d.text((col * w + (w - d.textlength(LABELS[name], font=font)) / 2, 12), LABELS[name], fill=(60, 50, 70), font=font)
        for row, yaw in enumerate((0, 180)):
            sheet.paste(_shot(_scene(name, yaw), tmp, EYE, LOOK), (col * w, head + row * h))
            if col == 0:
                tag(0, row, ("from the front", "from behind")[row])
    if not before:
        more = (("one board", _scene(NEW, 0, rand=rand, figure_at=(5.2, 0, -4.0)), (-3.0, 8.5, -30.0), (0.0, 8.6, 0.0), 40),
                ("the crests and the sleeping cat", _scene(NEW, 0, figure=False, rand=rand), (-1.0, 14.0, -24.0),
                 (0.0, 15.4, 0.0), 70),
                ("from above", _scene(NEW, 0, rand=rand), (-10, 38, -36), (0.0, 4.0, -1.0), 40))
        for col, (text, items, eye, look, lens) in enumerate(more):
            sheet.paste(_shot(items, tmp, eye, look, lens), (col * w, head + 2 * h))
            tag(col, 2, "Ours now: " + text)
    sheet.save(out, optimize=True)
    print("wrote", out, sheet.size, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    main(*args[:3], before="--before" in sys.argv, rand="--random" in sys.argv)
