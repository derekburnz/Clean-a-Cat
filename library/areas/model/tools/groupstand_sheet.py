"""The group reward stand's contact sheet (issue 2340): Cat Cafe's Bellhop stand, our new stand and the old gift
stand, each drawn from its Part model with the same camera from the front and from the back, a townsperson for
scale; then the new stand's sign, its pet and every part in a colour of its own (a loose piece shows at once).

Run from assets/clean-a-cat/blender with the bpy venv:
    python ../../../library/areas/model/tools/groupstand_sheet.py <CatCafe_Street_BellhopStand.model.json> <out.png>
The first argument is the file in Derek's asset library (Roblox-Asset-Library, models/stations/).
"""

import json
import os
import random
import sys
import tempfile

sys.path.insert(0, os.getcwd())
import rbx_render as R  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

NEW, OLD, PET, PERSON = ("CleanACat_Prop_GroupStand", "CleanACat_Prop_GiftStand", "CleanACat_Pet_Starcoat",
                         "CleanACat_NPC_Townsfolk_Bea")
CELL = (900, 860)
FRONT, BACK, LOOK = (-7, 7.5, -23), (8, 8, 23), (0, 5.0, 0)
FLOOR = (0.80, 0.86, 0.78)


def scene(stand, back=False, person=True):
    items = [R.box((0, -0.25, 0), (80, 0.5, 80), FLOOR), stand]
    if person:
        items.append(R.item(PERSON, at=(-5.8, 0, 3.2) if back else (5.8, 0, -3.2), yaw=20 if back else 200))
    return items


def stands():
    old = R.item(OLD) + R.item(PET, at=(0, R.attrs(OLD).get("SeatHeight", 1.69), 0), scale=0.7)
    return (("Cat Cafe: CatCafe_Street_BellhopStand", R.item("theirs")),
            ("New: " + NEW, R.item(NEW)),
            ("Old: " + OLD + " with the pet", old))


def one_colour_a_part(parts):
    rng = random.Random(7)
    out = []
    for p in parts:
        q = dict(p)
        q["color"] = (rng.uniform(0.15, 1), rng.uniform(0.15, 1), rng.uniform(0.15, 1))
        q["neon"] = False
        out.append(q)
    return out


def main(theirs, out):
    with open(theirs, encoding="utf-8") as f:
        R._cache["theirs"] = json.load(f)
    tmp = tempfile.mkdtemp()
    cells = []

    def shot(label, items, cam, look, lens=40):
        path = os.path.join(tmp, f"{len(cells)}.png")
        R.render(items, path, width=CELL[0], height=CELL[1], cam_from=cam, look_at=look, lens=lens, samples=24)
        cells.append((label, path))

    for view, cam in (("front", FRONT), ("back", BACK)):
        for label, stand in stands():
            shot(f"{label}, {view}", scene(stand, back=view == "back"), cam, LOOK)
    new = R.item(NEW)
    shot("New: the sign (the pet, a plus, the group)", scene(new, person=False), (0, 8.2, -10.5), (0, 8.2, 0))
    shot("New: the pet on the plinth", scene(new, person=False), (-3.5, 5.5, -9), (0, 3.6, 0))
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
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
