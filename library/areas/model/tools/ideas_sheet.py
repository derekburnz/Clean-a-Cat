"""Contact sheet for the Ideas board port (issue 2347): our old board, Catch a Cat Cafe's Thank You board and our
new board, each drawn from its Part model file by one camera, a customer beside each for scale.

    .venv/bin/python library/areas/model/tools/ideas_sheet.py OLD.model.json THEIRS.model.json OUT.png [--before] [--random]

OLD is our file before the port (git show <old commit>:assets/clean-a-cat/rbx/CleanACat_Prop_IdeasBoard.model.json),
THEIRS is Cat-Cafe's assets/cat-cafe/rbx/CatCafe_Street_ThanksBoard.model.json. The new board is read from
assets/clean-a-cat/rbx. Cat Cafe builds its board at twice its drawn size (31 studs tall, to be read from 80 studs
away), so in the first two rows it is drawn at THEIRS_K of that, beside the same customer; the third row's first
tile lines all the boards up at their true sizes. Rows: from the front, from behind, then the line-up and more
looks at the new board (its side, its header close up, from above). --before leaves the new board out: the sheet
made before the swap. --random gives every part of the new board its own colour in the third row, which shows a
loose or doubled piece. Needs bpy, numpy and pillow.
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

NEW = "CleanACat_Prop_IdeasBoard"
FIGURE = "CleanACat_NPC_Customer_Bea"
GROUND = (0.78, 0.86, 0.74)
TILE = (800, 760)
THEIRS_K = 0.32
LABELS = {"old": "Ours before", "theirs": "Catch a Cat Cafe: Thank You board (at a third of its size)",
          NEW: "Ours now"}
EYE, LOOK = (-9.0, 7.0, -24.0), (0.4, 4.9, 0.0)


def _load(key, path):
    with open(path, encoding="utf-8") as f:
        R._cache[key] = json.load(f)


def _board(name, yaw=0.0, at=(0, 0, 0), true_size=False, rand=False):
    board = R.item(name, at=at, yaw=yaw, scale=THEIRS_K if name == "theirs" and not true_size else 1.0)
    if rand:
        rng = random.Random(7)
        for p in board:
            if p["alpha"] > 0.5:
                p["color"] = (rng.random(), rng.random(), rng.random())
    return board


def _scene(name, yaw, figure=True, rand=False):
    """One board turned `yaw` on a ground slab, a customer at its left front corner."""
    items = [R.box((0, -0.25, 0), (90, 0.5, 90), GROUND), _board(name, yaw, rand=rand)]
    if figure:
        items.append(R.item(FIGURE, at=(5.6, 0, -3.2)))
    return items


def _lineup(names):
    """Every board at its true size in one row, a customer in front."""
    xs = {"old": 17.0, NEW: 5.0, "theirs": -13.0} if NEW in names else {"old": 13.0, "theirs": -6.0}
    items = [R.box((0, -0.25, 0), (160, 0.5, 160), GROUND)]
    items += [_board(n, at=(xs[n], 0, 0), true_size=True) for n in names]
    items.append(R.item(FIGURE, at=(11.0 if NEW in names else 4.5, 0, -4.0)))
    return items


def _shot(items, path, eye, look, lens=40):
    R.render(items, path, width=TILE[0], height=TILE[1], cam_from=eye, look_at=look, lens=lens, samples=48)
    img = Image.open(path).convert("RGB")
    os.remove(path)
    return img


def main(old, theirs, out, before=False, rand=False):
    _load("old", old)
    _load("theirs", theirs)
    names = ["old", "theirs"] if before else ["old", "theirs", NEW]
    tmp = os.path.splitext(out)[0] + "-tile.png"
    w, h = TILE
    head = 60
    cols = 3
    sheet = Image.new("RGB", (w * cols, h * 3 + head), (250, 248, 244))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 26)
    except OSError:
        font = ImageFont.load_default()

    def tag(col, row, text):
        d.text((col * w + 16, head + row * h + 12), text, fill=(60, 50, 70), font=font)

    for col, name in enumerate(names):
        d.text((col * w + (w - d.textlength(LABELS[name], font=font)) / 2, 14), LABELS[name], fill=(60, 50, 70), font=font)
        for row, yaw in enumerate((0, 180)):
            sheet.paste(_shot(_scene(name, yaw), tmp, EYE, LOOK), (col * w, head + row * h))
            if col == 0:
                tag(0, row, ("from the front", "from behind")[row])
    more = [("True sizes, one camera", _lineup(names), (-4.0, 13.0, -62.0), (0.0, 13.0, 0.0), 40)]
    if not before:
        more += [("Ours now: its side", _scene(NEW, 90, rand=rand), EYE, LOOK, 40),
                 ("Ours now: from above" if not rand else "Ours now: one colour a part",
                  _scene(NEW, 0, rand=rand), (-6.0, 21.0, -15.0), (0.3, 3.6, -0.6), 40)]
    for col, (text, items, eye, look, lens) in enumerate(more):
        sheet.paste(_shot(items, tmp, eye, look, lens), (col * w, head + 2 * h))
        tag(col, 2, text)
    k = 1920 / sheet.width                                 # under 2 MB for the repo: 1920 wide, 256 colours
    sheet = sheet.resize((1920, round(sheet.height * k)), Image.LANCZOS).quantize(colors=256, method=Image.Quantize.MEDIANCUT)
    sheet.save(out, optimize=True)
    print("wrote", out, sheet.size, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    main(*args[:3], before="--before" in sys.argv, rand="--random" in sys.argv)
