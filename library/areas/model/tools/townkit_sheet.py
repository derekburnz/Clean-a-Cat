"""The town kit's contact sheet (issue 2324): our pieces in a row over the Cat Cafe pieces they follow.

Run from assets/clean-a-cat/blender with the bpy venv:
    python ../../../library/areas/model/tools/townkit_sheet.py OUT.png [--cat-cafe DIR]

Two rows build each piece of town_kit.py as its own Part model in a scratch folder (nothing under assets/ is
written) and stand them left to right with a customer for scale. With `--cat-cafe DIR` (Cat Cafe's
assets/cat-cafe/rbx folder) a third row draws its square's lamp, bench, garden, bunting and blossom tree at the
same scale, so the two kits can be compared piece by piece. Needs bpy, numpy and pillow.
"""

import os
import sys
import tempfile

sys.path.insert(0, os.getcwd())
import bpy  # noqa: E402,F401  (first: it brings bmesh and mathutils)
import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

import common  # noqa: E402
import palette  # noqa: E402
import rbx_export  # noqa: E402
import rbx_render as R  # noqa: E402
import town_kit as kit  # noqa: E402
from common import Builder  # noqa: E402
from stations import _tris  # noqa: E402

OURS = R.RBX
CAT_CAFE = ("CatCafe_Square_Lamp", "CatCafe_Square_Bench", "CatCafe_Square_Garden", "CatCafe_Square_BuntingShort",
            "CatCafe_Decor_BlossomTree")
SCALE_FIGURE = "CleanACat_NPC_Customer_Bea"
WIDTH = 76.0                       # studs a row spans


def _pieces():
    """Two rows of (label, fn(b, glow, flowers)): the street furniture, then the trees and a cottage."""
    return ((
        ("twin lamp", lambda b, g, f: kit.twin_lamp(b, g, 0, 0, 0, 0)),
        ("post", lambda b, g, f: kit.post(b, g, 0, 0, 0, 7.8)),
        ("path lamp", lambda b, g, f: kit.path_lamp(b, g, 0, 0, 0, 0)),
        ("bench", lambda b, g, f: kit.bench(b, 0, 0, 0, 0)),
        ("bed", lambda b, g, f: kit.bed(b, f, 0, 0, 0, 0, 0)),
        ("hedge", lambda b, g, f: kit.hedge(b, [], 0, 0, 0, 8.6, 2.2, 2.4, 0)),
    ), (
        ("tree", lambda b, g, f: kit.tree(b, [], 0, 0, 0, 0)),
        ("blossom", lambda b, g, f: kit.tree(b, [], 0, 0, 0, 1, leaves=kit.BLOSSOM)),
        ("cypress", lambda b, g, f: kit.cypress(b, [], 0, 0, 0, 1)),
        ("far tree", lambda b, g, f: kit.far_tree(b, [], 0, 0, 0, 0)),
        ("cottage", lambda b, g, f: kit.cottage(b, [], 0, 0, 0, 0, 0)),
    ))


def _build(folder):
    """Write each piece as CleanACat_Area_TownKit<n>.model.json into `folder`; returns a row's [(label, name)]s."""
    common.reset_scene()
    png = os.path.join(folder, palette.TEXTURE_NAME + ".png")
    palette.write_palette_png(png)
    mat = common.palette_material(png)
    rows, n = [], 0
    for pieces in _pieces():
        rows.append([])
        for label, fn in pieces:
            name = f"CleanACat_Area_TownKit{n}"
            n += 1
            b, g, f = Builder(), Builder(), Builder()
            fn(b, g, f)
            objs = [_tris(b.finalize(name, mat, bevel=0))]
            for builder, suffix in ((g, "_Glow"), (f, "_Flowers")):
                if builder.prims:
                    objs.append(_tris(builder.finalize(name + suffix, mat, bevel=0)))
            rbx_export.write_model(objs, name, folder)
            common.hide_all_meshes()
            rows[-1].append((label, name))
    return rows


def _row(folder, names, labels=None):
    """The parts of `names` (from `folder`) set left to right as the camera sees them (toward -x), spread over
    WIDTH, and a caption naming each with its part count."""
    R.RBX = folder
    loaded = []
    for n in names:
        it = R.item(n)
        lo = np.min([p["m"][:3, 3] - np.abs(p["m"][:3, :3]) @ (p["size"] / 2) for p in it], axis=0)
        hi = np.max([p["m"][:3, 3] + np.abs(p["m"][:3, :3]) @ (p["size"] / 2) for p in it], axis=0)
        loaded.append((n, len(it), lo, hi))
    gap = (WIDTH - sum(hi[0] - lo[0] for _, _, lo, hi in loaded)) / max(1, len(loaded) - 1)
    items, marks, x = [], [], 0.0
    for k, (n, count, lo, hi) in enumerate(loaded):
        items.append(R.item(n, at=(-x - hi[0], 0.0, -(lo[2] + hi[2]) / 2)))
        marks.append(f"{labels[k] if labels else n.split('_', 2)[-1]} ({count})")
        x += hi[0] - lo[0] + gap
    R.RBX = OURS
    return items, ", ".join(marks)


def _draw(items, path, title, caption):
    """One row's picture: a ground slab, the customer at the left for scale, seen a little from above. Every row
    has the same camera, so the scale is the same."""
    scene = [R.box((-WIDTH / 2, -0.5, 0), (WIDTH + 80, 1.0, 90), (0.78, 0.86, 0.72)),
             R.item(SCALE_FIGURE, at=(4.5, 0, 0), yaw=180)] + items
    R.render(scene, path, width=2400, height=800, cam_from=(-WIDTH / 2 + 2, 19, -92), look_at=(-WIDTH / 2 + 2, 6.5, 0),
             lens=40, samples=24)
    im = Image.open(path).convert("RGB")
    try:
        big, small = ImageFont.truetype("DejaVuSans-Bold.ttf", 34), ImageFont.truetype("DejaVuSans.ttf", 26)
    except OSError:
        big = small = ImageFont.load_default()
    d = ImageDraw.Draw(im)
    d.text((18, 12), title, fill=(60, 50, 70), font=big, stroke_width=3, stroke_fill=(255, 255, 255))
    d.text((18, 58), "parts: " + caption, fill=(60, 50, 70), font=small, stroke_width=3, stroke_fill=(255, 255, 255))
    return im


def main(argv):
    if not argv or argv[0].startswith("--"):
        sys.exit(__doc__)
    out = argv[0]
    cat_cafe = argv[argv.index("--cat-cafe") + 1] if "--cat-cafe" in argv else None
    rows = []
    with tempfile.TemporaryDirectory() as folder:
        for k, built in enumerate(_build(folder)):
            items, caption = _row(folder, [n for _, n in built], [label for label, _ in built])
            rows.append(_draw(items, os.path.join(folder, f"ours{k}.png"),
                              "Clean a Cat town kit: " + ("street furniture", "trees and a cottage")[k], caption))
        if cat_cafe:
            items, caption = _row(cat_cafe, CAT_CAFE)
            rows.append(_draw(items, os.path.join(folder, "cc.png"), "Cat Cafe's square, same scale", caption))
    sheet = Image.new("RGB", (rows[0].width, sum(r.height for r in rows)))
    y = 0
    for r in rows:
        sheet.paste(r, (0, y))
        y += r.height
    sheet.save(out, optimize=True)
    print("wrote", out, sheet.size, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main(sys.argv[1:])
