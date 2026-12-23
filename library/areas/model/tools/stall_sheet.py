"""The Travelling Stall's contact sheet (issues 2344 and 2319): Cat Cafe's Mystery Market cart, our new stall and
the old one, each drawn from its Part model with the same camera from the front and from the back, a townsperson
for scale; then the new stall's keeper from the front and from behind, and every part in a colour of its own (a
loose piece shows at once).

Run from assets/clean-a-cat/blender with the bpy venv:
    python ../../../library/areas/model/tools/stall_sheet.py <CatCafe_Square_MysteryCart.model.json> \
        <the old CleanACat_Prop_TravelStall.model.json> <out.png>
The first argument is the file in Derek's Cat-Cafe repo (assets/cat-cafe/rbx/), the second the old stall
(`git show <commit before the swap>:assets/clean-a-cat/rbx/CleanACat_Prop_TravelStall.model.json`).
"""

import json
import os
import random
import sys
import tempfile

sys.path.insert(0, os.getcwd())
import rbx_render as R  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

NEW, PERSON = "CleanACat_Prop_TravelStall", "CleanACat_NPC_Townsfolk_Bea"
CELL = (900, 860)
FRONT, BACK, LOOK = (-7, 7.5, -23), (8, 8, 23), (0, 4.6, 0)
FLOOR = (0.80, 0.86, 0.78)


def scene(stand, back=False, person=True):
    items = [R.box((0, -0.25, 0), (80, 0.5, 80), FLOOR), stand]
    if person:
        items.append(R.item(PERSON, at=(-6.6, 0, 3.4) if back else (6.6, 0, -3.4), yaw=20 if back else 200))
    return items


def one_colour_a_part(parts):
    rng = random.Random(7)
    out = []
    for p in parts:
        q = dict(p)
        q["color"] = (rng.uniform(0.15, 1), rng.uniform(0.15, 1), rng.uniform(0.15, 1))
        q["neon"] = False
        out.append(q)
    return out


def main(theirs, old, out):
    for key, path in (("theirs", theirs), ("old", old)):
        with open(path, encoding="utf-8") as f:
            R._cache[key] = json.load(f)
    tmp = tempfile.mkdtemp()
    cells = []

    def shot(label, items, cam, look, lens=40):
        path = os.path.join(tmp, f"{len(cells)}.png")
        R.render(items, path, width=CELL[0], height=CELL[1], cam_from=cam, look_at=look, lens=lens, samples=24)
        cells.append((label, path))

    stands = (("Cat Cafe: CatCafe_Square_MysteryCart", "theirs"), ("New: " + NEW, NEW), ("Old: " + NEW, "old"))
    for view, cam in (("front", FRONT), ("back", BACK)):
        for label, name in stands:
            shot(f"{label}, {view}", scene(R.item(name), back=view == "back"), cam, LOOK)
    new = R.item(NEW)
    shot("New: the keeper, from a player's height", scene(new, person=False), (-3, 3.4, -13), (0, 4.6, 0))
    shot("New: the keeper from behind", scene(new, person=False), (-2.5, 6.4, 9.5), (0, 4.6, 0.8))
    shot("New: one colour a part (nothing loose)", scene(one_colour_a_part(new), person=False), FRONT, LOOK)

    pad, head = 10, 44
    cols = 3
    rows = (len(cells) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * (CELL[0] + pad) + pad, rows * (CELL[1] + head + pad) + pad), (255, 250, 244))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(size=26)
    for i, (label, path) in enumerate(cells):
        x = pad + (i % cols) * (CELL[0] + pad)
        y = pad + (i // cols) * (CELL[1] + head + pad)
        draw.text((x + 6, y + 6), label, fill=(60, 50, 70), font=font)
        sheet.paste(Image.open(path).convert("RGB"), (x, y + head))
    sheet.thumbnail((2400, 2400))
    sheet.save(out, optimize=True)
    if os.path.getsize(out) > 1_900_000:                # pictures in git stay under 2 MB (library/_shared/media.md)
        sheet.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(out, optimize=True)
    print(out, os.path.getsize(out))


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2], sys.argv[3])
