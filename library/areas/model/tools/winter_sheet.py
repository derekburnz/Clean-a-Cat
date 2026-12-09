"""The winter town's contact sheet (issue 2365): our street pieces, stalls and spa front in rows, and under them the
Cat Cafe winter pieces they follow, every row at one scale with a customer standing in it.

Run from assets/clean-a-cat/blender with the bpy venv:
    python ../../../library/areas/model/tools/winter_sheet.py OUT.jpg [--dress] [--cat-cafe DIR]

Without `--dress` it draws the pieces as they stand all year (the sheet made before any winter piece was built).
With `--dress` every piece wears its winter layer: a street piece the dress `winter_kit.py` gives it, a stall its
`<Name>Winter` model and the spa front `CleanACat_Area_SpaFrontWinter`, each read from assets/clean-a-cat/rbx and
laid on the same pivot the game uses. `--cat-cafe DIR` (Cat Cafe's assets/cat-cafe/rbx folder) adds its row;
`--rows street,stalls,spa,cc` draws only those rows.
Street pieces are built as Part models in a scratch folder; nothing under assets/ is written. Needs bpy, numpy and
pillow.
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
import town  # noqa: E402
import town_kit as kit  # noqa: E402
from common import Builder  # noqa: E402
from stations import _tris  # noqa: E402

OURS = R.RBX
STALLS = ("CleanACat_Prop_TravelStall", "CleanACat_Prop_CodeStall", "CleanACat_Prop_IdeasBoard",
          "CleanACat_Prop_FeedbackMailbox", "CleanACat_Prop_Leaderboards")
SPA = ("CleanACat_Area_SpaPlotInside", "CleanACat_Prop_LeaderboardsWide")
SPA_DRESS = "CleanACat_Area_SpaFrontWinter"
CAT_CAFE = ("CatCafe_Snowglobe_Stall", "CatCafe_Camp_Snowy_CocoaStand", "CatCafe_Decor_Snowman",
            "CatCafe_Snowy_IndexBoard", "CatCafe_Snowy_Gate")
SCALE_FIGURE = "CleanACat_NPC_Customer_Bea"
WIDTH = 96.0                       # studs a row spans


def _street(dress):
    """(label, fn(b, glow, flowers)) for each street piece; with `dress` its winter layer is built on it."""
    ws = None
    if dress:
        import winter_kit as ws
    def piece(base, key, *args):
        def make(b, g, f):
            base(b, g, f)
            if ws:
                getattr(ws, key)(b, g, *args)
        return make

    return (
        ("twin lamp", piece(lambda b, g, f: kit.twin_lamp(b, g, 0, 0, 0, 0), "twin_lamp", 0, 0, 0, 270.0, -1)),
        ("walk post", piece(lambda b, g, f: kit.post(b, g, 0, 0, 0, town.POST_H), "walk_post", 0, 0, 0, 90.0, 1)),
        ("path lamp", piece(lambda b, g, f: kit.path_lamp(b, g, 0, 0, 0, 0), "path_lamp", 0, 0, 0, 0)),
        ("bench", piece(lambda b, g, f: kit.bench(b, 0, 0, 0, 0), "bench", 0, 0, 0, 0)),
        ("flower bed", piece(lambda b, g, f: kit.bed(b, f, 0, 0, 0, 0, 0), "bed", 0, 0, 0, 0, 0)),
        ("gate sign", piece(lambda b, g, f: town._gate_sign(b, 1), "gate", 1)),
        ("cottage", piece(lambda b, g, f: kit.cottage(b, [], 0, 0, 0, 0, 0), "cottage", 0, 0, 0, 0, 0)),
    )


def _build(folder, dress):
    """Write each street piece as CleanACat_Area_WinterKit<n>.model.json into `folder`; returns [(label, name)]."""
    common.reset_scene()
    png = os.path.join(folder, palette.TEXTURE_NAME + ".png")
    palette.write_palette_png(png)
    mat = common.palette_material(png)
    out = []
    for n, (label, fn) in enumerate(_street(dress)):
        name = f"CleanACat_Area_WinterKit{n}"
        b, g, f = Builder(), Builder(), Builder()
        fn(b, g, f)
        objs = [_tris(b.finalize(name, mat, bevel=0))]
        for builder, suffix in ((g, "_Glow"), (f, "_Flowers")):
            if builder.prims:
                objs.append(_tris(builder.finalize(name + suffix, mat, bevel=0)))
        rbx_export.write_model(objs, name, folder)
        common.hide_all_meshes()
        out.append((label, name))
    return out


def _box(it):
    lo = np.min([p["m"][:3, 3] - np.abs(p["m"][:3, :3]) @ (p["size"] / 2) for p in it], axis=0)
    hi = np.max([p["m"][:3, 3] + np.abs(p["m"][:3, :3]) @ (p["size"] / 2) for p in it], axis=0)
    return lo, hi


def _row(folder, names, labels=None, layers=None, width=WIDTH):
    """The parts of `names` (from `folder`) set left to right as the camera sees them (toward -x), spread over
    `width`, each with the models of `layers[name]` (from our rbx folder) on its pivot, and a caption naming each
    with its part count."""
    loaded = []
    for n in names:
        R.RBX = folder
        it = R.item(n)
        lo, hi = _box(it)
        extra = []
        R.RBX = OURS
        for layer in (layers or {}).get(n, ()):
            if os.path.exists(os.path.join(OURS, layer + ".model.json")):
                extra.append(layer)
        loaded.append((n, len(it), lo, hi, extra))
    gap = (width - sum(hi[0] - lo[0] for _, _, lo, hi, _ in loaded)) / max(1, len(loaded) - 1)
    items, marks, x = [], [], 0.0
    for k, (n, count, lo, hi, extra) in enumerate(loaded):
        at = (-x - hi[0], 0.0, -(lo[2] + hi[2]) / 2)
        R.RBX = folder
        items.append(R.item(n, at=at))
        R.RBX = OURS
        more = 0
        for layer in extra:
            it = R.item(layer, at=at)
            more += len(it)
            items.append(it)
        marks.append(f"{labels[k] if labels else n.split('_', 2)[-1]} ({count}{f' + {more}' if more else ''})")
        x += hi[0] - lo[0] + gap
    R.RBX = OURS
    return items, ", ".join(marks)


def _draw(items, path, title, caption, width=WIDTH, back=0.0):
    """One row's picture: a ground slab, the customer at the left for scale, seen a little from above. Every row
    has the same camera, so the scale is the same."""
    k = width / 76.0
    scene = [R.box((-width / 2, -0.5, 0), (width + 80, 1.0, 120), (0.78, 0.86, 0.72)),
             R.item(SCALE_FIGURE, at=(4.5, 0, -back), yaw=180)] + items
    R.render(scene, path, width=2400, height=800, cam_from=(-width / 2 + 2, 19 * k, -92 * k - back),
             look_at=(-width / 2 + 2, 6.5 * k, 0), lens=40, samples=24)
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
    dress = "--dress" in argv
    cat_cafe = argv[argv.index("--cat-cafe") + 1] if "--cat-cafe" in argv else None
    tag = "in winter" if dress else "all year (before)"
    only = argv[argv.index("--rows") + 1].split(",") if "--rows" in argv else ("street", "stalls", "spa", "cc")
    rows = []
    with tempfile.TemporaryDirectory() as folder:
        layers = {n: (n + "Winter",) for n in STALLS + SPA} if dress else {}
        layers[SPA[0]] = (SPA_DRESS,) if dress else ()
        if "street" in only:
            built = _build(folder, dress)
            items, caption = _row(folder, [n for _, n in built], [label for label, _ in built])
            rows.append(_draw(items, os.path.join(folder, "street.png"), f"Clean a Cat street pieces, {tag}", caption))
        if "stalls" in only:
            items, caption = _row(OURS, STALLS, layers=layers)
            rows.append(_draw(items, os.path.join(folder, "stalls.png"), f"Clean a Cat stalls, {tag}", caption))
        if "spa" in only:
            items, caption = _row(OURS, SPA, layers=layers, width=WIDTH + 14)
            rows.append(_draw(items, os.path.join(folder, "spa.png"),
                              f"Clean a Cat spa front (every tier's pieces shown) and the four board row, {tag}",
                              caption, back=24.0))
        if cat_cafe and "cc" in only:
            items, caption = _row(cat_cafe, CAT_CAFE)
            rows.append(_draw(items, os.path.join(folder, "cc.png"), "Cat Cafe's winter pieces, same scale", caption))
    sheet = Image.new("RGB", (rows[0].width, sum(r.height for r in rows)))
    y = 0
    for r in rows:
        sheet.paste(r, (0, y))
        y += r.height
    sheet.save(out, quality=88, optimize=True)
    print("wrote", out, sheet.size, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main(sys.argv[1:])
