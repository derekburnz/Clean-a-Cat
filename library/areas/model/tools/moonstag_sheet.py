"""Before and after sheet for Moonstag's back mushrooms (issue 2627), drawn from the Part models as Roblox gets them.

Left the models of another checkout (main's, copied to a folder), right this checkout's. Rows: the walking cat from
the side and from behind, the sitting cat from the side and from behind, then both beside a customer for scale.

Run from assets/clean-a-cat/blender with the bpy venv:
    python ../../../library/areas/model/tools/moonstag_sheet.py <folder with main's .model.json files> <out.png>
"""

import os
import sys

sys.path.insert(0, os.getcwd())
import bpy  # noqa: E402,F401
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

import rbx_render as R  # noqa: E402

CAT = "CleanACat_Cat_Moonstag"
W, H, HEAD, LAB, GAP = 760, 520, 64, 40, 20
ROWS = (("Walking, from the side", "", (-5.2, 2.0, 1.3), (0, 1.0, 0.25), 105),
        ("Walking, from behind", "", (-3.0, 2.7, 4.4), (0, 1.0, 0.25), 105),
        ("Sitting, from the side", "_Sit", (-5.2, 2.0, 1.3), (0, 1.0, 0.2), 105),
        ("Sitting, from behind", "_Sit", (-3.0, 2.7, 4.4), (0, 1.0, 0.2), 105),
        ("Beside a customer for scale (walking, sitting)", None, (-8.5, 4.6, 13.5), (0.2, 2.45, 0), 62))


def shot(folder, row, path):
    _label, suffix, cam, look, lens = row
    R.RBX = folder
    R._cache.clear()
    if suffix is None:
        items = [R.item(CAT, at=(-2.3, 0, 0.4), yaw=20), R.item("CleanACat_NPC_Customer_Bea", at=(0.2, 0, 0)),
                 R.item(CAT + "_Sit", at=(2.6, 0, 0.4), yaw=-20)]
    else:
        items = [R.item(CAT + suffix)]
    R.render(items, path, width=W, height=H, cam_from=cam, look_at=look, lens=lens, samples=24)
    return Image.open(path).convert("RGB")


def main():
    before, out = sys.argv[1], sys.argv[2]
    tmp = out + ".part.png"
    try:
        f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 32)
        g = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 24)
    except OSError:
        f = g = ImageFont.load_default()
    sheet = Image.new("RGB", (2 * W + GAP, HEAD + len(ROWS) * (H + LAB) + GAP), "#FFF8EE")
    d = ImageDraw.Draw(sheet)
    d.text((10, 14), "Before (main): on a moss pad", fill="#3A3640", font=f)
    d.text((W + GAP, 14), "After (issue 2627): out of the fur", fill="#3A3640", font=f)
    for i, row in enumerate(ROWS):
        y = HEAD + i * (H + LAB)
        d.text((10, y + 6), row[0], fill="#6B6252", font=g)
        for c, folder in enumerate((before, R.RBX_HOME)):
            sheet.paste(shot(folder, row, tmp), (c * (W + GAP), y + LAB))
    os.remove(tmp)
    sheet.convert("P", palette=Image.ADAPTIVE, colors=255).save(out, optimize=True)
    print(out, sheet.size, os.path.getsize(out) // 1024, "KB")


R.RBX_HOME = R.RBX
if __name__ == "__main__":
    main()
