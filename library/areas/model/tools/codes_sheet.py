"""Contact sheet for the Codes stand port (issue 2342): our old stall, Catch a Cat Cafe's Codes Cat kiosk and our
new stand, each drawn from its Part model file by one camera, a customer beside each for scale.

    .venv/bin/python library/areas/model/tools/codes_sheet.py OLD.model.json THEIRS.model.json OUT.png [--random]

OLD is the stall's file before the port (git show <old commit>:assets/clean-a-cat/rbx/CleanACat_Prop_CodeStall.model.json),
THEIRS is Cat-Cafe's assets/cat-cafe/rbx/CatCafe_Street_CodesCat.model.json. The new stand is read from
assets/clean-a-cat/rbx. Rows: from the front, from behind, then three more looks at the new stand (its side, the
keeper close up, from above). --random gives every part of the new stand its own colour in the third row, which
shows a loose or doubled piece. Needs bpy, numpy and pillow.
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

NEW = "CleanACat_Prop_CodeStall"
FIGURE = "CleanACat_NPC_Customer_Bea"
GROUND = (0.78, 0.86, 0.74)
TILE = (800, 700)
LABELS = {"old": "Ours before", "theirs": "Catch a Cat Cafe: Codes Cat", NEW: "Ours now"}


def _load(key, path):
    with open(path, encoding="utf-8") as f:
        R._cache[key] = json.load(f)


FIGURE_AT = (4.7, 0, -3.4)


def _scene(name, yaw, figure=True, rand=False):
    """One stand turned `yaw` on a ground slab, a customer at its left front corner facing the camera."""
    stand = R.item(name, yaw=yaw)
    if rand:
        rng = random.Random(7)
        for p in stand:
            if p["alpha"] > 0.5:
                p["color"] = (rng.random(), rng.random(), rng.random())
    items = [R.box((0, -0.25, 0), (60, 0.5, 60), GROUND), stand]
    if figure:
        items.append(R.item(FIGURE, at=FIGURE_AT))
    return items


def _shot(items, path, eye, look, lens=40):
    R.render(items, path, width=TILE[0], height=TILE[1], cam_from=eye, look_at=look, lens=lens, samples=48)
    img = Image.open(path).convert("RGB")
    os.remove(path)
    return img


def main(old, theirs, out, rand=False, new=None, labels=None, more=None, look=(0.5, 4.1, -1.0)):
    """`new`, `labels`, `more` (the third row's (text, yaw, figure, eye, look, lens) looks) and `look` let another
    stand's sheet reuse this one (feedback_sheet.py)."""
    global NEW
    NEW = new or NEW
    LABELS.update(labels or {})
    LABELS.setdefault(NEW, "Ours now")
    _load("old", old)
    _load("theirs", theirs)
    names = ["old", "theirs", NEW]
    tmp = os.path.splitext(out)[0] + "-tile.png"
    w, h = TILE
    head = 60
    sheet = Image.new("RGB", (w * 3, h * 3 + head), (250, 248, 244))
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
            img = _shot(_scene(name, yaw), tmp, (-8, 6.5, -19.5), look)
            sheet.paste(img, (col * w, head + row * h))
            if col == 0:
                tag(0, row, ("from the front", "from behind")[row])
    more = more or (("its side", 90, True, (-8, 6.5, -19.5), (0.5, 4.1, 0.0), 40),
                    ("the keeper", 0, False, (-1.8, 3.9, -8.0), (0.0, 4.3, -0.6), 40),
                    ("from above", 0, True, (-5, 19, -14), (0.3, 2.2, -2.2), 40))
    for col, (text, yaw, figure, eye, at, lens) in enumerate(more):
        items = _scene(NEW, yaw, figure=figure, rand=rand)
        sheet.paste(_shot(items, tmp, eye, at, lens), (col * w, head + 2 * h))
        tag(col, 2, "Ours now: " + text)
    sheet.save(out, optimize=True)
    print("wrote", out, sheet.size, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    main(*args[:3], rand="--random" in sys.argv)
