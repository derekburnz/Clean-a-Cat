"""Before and after sheet for the lit tree spa look's bulbs (issue 2460), drawn from the Part models.

    python littree_sheet.py <blender dir> <before .model.json> <out dir>

Renders the lit tree from main (the before file, taken with `git show origin/main:assets/clean-a-cat/rbx/
CleanACat_Theme_LitTree.model.json`) and from the working tree, front and side, with customer Bea for scale, and a
close view with a random colour a part so a loose bulb shows. Run with the bpy venv.
"""
import json
import random
import sys

sys.path.insert(0, sys.argv[1])
import rbx_render as R  # noqa: E402

R._cache["Before"] = json.load(open(sys.argv[2], encoding="utf-8"))
NAME = "CleanACat_Theme_LitTree"
OUT = sys.argv[3]
VIEWS = {"front": ((-9.0, 4.2, -16.0), (-8.4, 3.4, -2.0)), "side": ((-20.0, 5.0, -8.0), (-8.6, 3.4, -2.0))}


def scene(tree, rnd=False):
    items = [R.item(tree), R.item("CleanACat_NPC_Customer_Bea", at=(-6.6, 0.48, -2.6), yaw=200)]
    if rnd:
        rng = random.Random(4)
        for p in items[0]:
            p["color"] = (rng.random(), rng.random(), rng.random())
    items.append(R.box((-8.5, 0.43, -2.5), (9, 0.1, 7), (0.95, 0.85, 0.88)))
    return items


for tag, tree in (("before", "Before"), ("after", NAME)):
    for v, (cf, la) in VIEWS.items():
        R.render(scene(tree), f"{OUT}/{tag}-{v}.png", width=900, height=900, cam_from=cf, look_at=la, samples=24)
R.render(scene(NAME, True), f"{OUT}/after-random.png", width=900, height=900, cam_from=(-11.5, 4.0, -6.5),
         look_at=(-9.0, 3.4, -2.0), lens=60, samples=24)
