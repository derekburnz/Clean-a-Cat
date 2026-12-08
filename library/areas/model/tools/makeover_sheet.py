"""Before and after sheet for cat touch-ups (issue 2378): one row per cat, drawn from the Part model files the game uses.

    python makeover_sheet.py <blender dir> <old rbx dir> <new rbx dir> <out.png> Cat1,Cat2,... [--cam front|right]

Each row, left to right: Suds for scale, the old walking cat, the new one walking, sitting with a pink bow (as
Spa/BowFit.luau puts it), sitting dirty (the tub model) and the held loaf. The camera looks from
the cat's front right, where the hip bag is (Roblox +X is the picture's left from the front). Run with the bpy venv (bpy, numpy).
"""
import os
import shutil
import sys
import tempfile

blender_dir, old_dir, new_dir, out, names = sys.argv[1:6]
cam = sys.argv[sys.argv.index("--cam") + 1] if "--cam" in sys.argv else "right"
sys.path.insert(0, blender_dir)
import rbx_render as R  # noqa: E402

work = tempfile.mkdtemp(prefix="makeover_")
cats = [n for n in names.split(",") if n]
for f in os.listdir(new_dir):                          # bows and Suds come from the repo's own files
    if f.startswith(("CleanACat_Bow_", "CleanACat_Cat_Suds")):
        shutil.copy(os.path.join(new_dir, f), work)
for f in os.listdir(old_dir):
    if f.startswith(("CleanACat_Bow_", "CleanACat_Cat_Suds")) and not os.path.exists(os.path.join(work, f)):
        shutil.copy(os.path.join(old_dir, f), work)
for cat in cats:
    for suffix in ("", "_Sit", "_Dirty_Sit", "_Loaf"):
        name = f"CleanACat_Cat_{cat}{suffix}.model.json"
        shutil.copy(os.path.join(new_dir, name), work)
    shutil.copy(os.path.join(old_dir, f"CleanACat_Cat_{cat}.model.json"),
                os.path.join(work, f"CleanACat_Cat_{cat}Was.model.json"))
R.RBX = work

gap = 2.6
cx = -2.5 * gap
rows = []
for cat in cats:                                       # one render per cat, stacked with labels below
    items = [R.item("CleanACat_Cat_Suds", at=(0.0, 0, 0)),
             R.item(f"CleanACat_Cat_{cat}Was", at=(-gap, 0, 0)),
             R.item(f"CleanACat_Cat_{cat}", at=(-2 * gap, 0, 0)),
             R.item(f"CleanACat_Cat_{cat}_Sit", at=(-3 * gap, 0, 0), bow="BowPink"),
             R.item(f"CleanACat_Cat_{cat}_Dirty_Sit", at=(-4 * gap, 0, 0)),
             R.item(f"CleanACat_Cat_{cat}_Loaf", at=(-5 * gap, 0, 0)),
             R.box((cx, -0.05, 0), (6 * gap + 2, 0.1, 4), (0.80, 0.84, 0.88))]
    eye = (cx + 5.0, 5.0, -16.0) if cam == "right" else (cx, 5.0, -16.0)
    path = os.path.join(work, f"row_{cat}.png")
    R.render(items, path, width=2000, height=420, cam_from=eye, look_at=(cx, 0.85, 0), ortho=16.5, samples=24)
    rows.append((cat, path))

from PIL import Image, ImageDraw, ImageFont  # noqa: E402

try:
    font = ImageFont.truetype("DejaVuSans-Bold.ttf", 26)
except OSError:
    font = ImageFont.load_default()
head = 50
sheet = Image.new("RGB", (2000, head + 420 * len(rows)), (246, 242, 236))
d = ImageDraw.Draw(sheet)
for i, label in enumerate(("Suds (scale)", "before", "after", "sitting, pink bow", "in the tub (dirty)", "held loaf")):
    d.text((333 * i + 60, 12), label, fill=(60, 60, 80), font=font)
for r, (cat, path) in enumerate(rows):
    sheet.paste(Image.open(path).convert("RGB"), (0, head + 420 * r))
    d.text((16, head + 420 * r + 10), cat, fill=(30, 30, 50), font=font)
sheet.save(out)
print(out)
