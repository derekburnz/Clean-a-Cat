"""The free pet sign's contact sheet (issue 4054): the old free pet stand and the new gift crate sign, each drawn
from its Part model with the same camera from the front and the back, a townsperson for scale and a pet popped
out at the ShowSeat; then the new one from the side, from a child's eye on the road, and with every part in a
colour of its own (a loose piece shows at once). The board's face is drawn by the game, so it is blank here.

Run from assets/clean-a-cat/blender with the bpy venv:
    python ../../../library/areas/model/tools/freepetsign_sheet.py <out.png>
"""

import os
import random
import sys
import tempfile

sys.path.insert(0, os.getcwd())
import rbx_render as R  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

NEW, OLD, PET, PERSON = ("CleanACat_Prop_FreePetSign", "CleanACat_Prop_FreePetStand", "CleanACat_Pet_Nebula",
                         "CleanACat_NPC_Townsfolk_Bea")
CELL = (900, 860)
FRONT, BACK, SIDE, LOOK = (-8, 7.5, -24), (9, 8, 24), (-26, 6, -1), (0, 4.6, 0)
FLOOR = (0.80, 0.86, 0.78)


def stand(name, pet=True):
    parts = R.item(name)
    if pet:
        a = R.attrs(name)
        root = next(p for p in parts if "ShowSeat" in p["atts"])
        seat = (root["m"] @ root["atts"]["ShowSeat"])[:3, 3]
        # the game shows a pet at its own PetScale times the stand's ShowScale (FreePetShowController)
        size = a["ShowScale"] * R.attrs(PET).get("PetScale", 0.7)
        parts = parts + R.item(PET, at=(seat[0], seat[1] + a["ShowRise"], seat[2]), scale=size)
    return parts


def scene(parts, back=False, person=True):
    items = [R.box((0, -0.25, 0), (80, 0.5, 80), FLOOR), parts]
    if person:
        items.append(R.item(PERSON, at=(-6.2, 0, 3.4) if back else (6.2, 0, -3.4), yaw=20 if back else 200))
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


def main(out):
    tmp = tempfile.mkdtemp()
    cells = []

    def shot(label, items, cam, look=LOOK, lens=40):
        path = os.path.join(tmp, f"{len(cells)}.png")
        R.render(items, path, width=CELL[0], height=CELL[1], cam_from=cam, look_at=look, lens=lens, samples=24)
        cells.append((label, path))

    for view, cam in (("front", FRONT), ("back", BACK)):
        for label, name in (("Old: " + OLD, OLD), ("New: " + NEW, NEW)):
            shot(f"{label}, {view}", scene(stand(name), back=view == "back"), cam)
        if view == "front":
            shot("New: from the side", scene(stand(NEW)), SIDE)
        else:
            shot("New: one colour a part (nothing loose)", scene(one_colour_a_part(R.item(NEW)), person=False), FRONT)
    shot("New: a child's eye on the road, 30 studs away", scene(stand(NEW)), (4, 4.5, -30), (0, 5.5, 0), lens=32)
    shot("New: the board face the game draws on (blank here)", scene(R.item(NEW), person=False), (0, 3.4, -14),
         (0, 3.4, 0))
    shot("New: from above", scene(stand(NEW), person=False), (0, 26, -6), (0, 0, 0))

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
    sheet.save(out)
    if os.path.getsize(out) > 1_900_000:                # pictures in git stay under 2 MB (library/_shared/media.md)
        sheet.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(out)
    print(out, os.path.getsize(out))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
