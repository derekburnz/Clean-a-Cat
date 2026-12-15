"""Dirt levels side by side (issue 3128): the Part-built dirty cats trimmed to each level as DirtRules.trim does.

Each row is one cat, each column a dirt level (0 is the clean cat), drawn from the .model.json files in
assets/clean-a-cat/rbx the way the game builds them: a child Model whose DirtLevel is above the level goes, with
everything in it. Run from assets/clean-a-cat/blender with the bpy venv:

    python ../../../library/areas/model/tools/filthy_sheet.py out.png [--body sit|walk|loaf] [--cats A,B,C,D]
        [--angle front|back|side]

Writes one picture per call. The camera looks level or a little down at the cats (the art rules).
"""

import argparse
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER = os.path.normpath(os.path.join(HERE, "..", "..", "..", "..", "assets", "clean-a-cat", "blender"))
sys.path.insert(0, BLENDER)

import rbx_render as R  # noqa: E402

SUFFIX = {"sit": "_Sit", "walk": "", "loaf": "_Loaf"}


def _level(node):
    v = (node.get("attributes") or {}).get("DirtLevel")
    if isinstance(v, dict):
        v = list(v.values())[0]
    return v


def trimmed(node, level):
    """A copy of the model tree without the child Models above `level` (DirtRules.trim)."""
    out = dict(node)
    kids = []
    for c in node.get("children", []):
        if c.get("className") == "Model":
            lv = _level(c)
            if isinstance(lv, (int, float)) and lv > level:
                continue
        kids.append(trimmed(c, level))
    out["children"] = kids
    return out


def placed(name, level, at, yaw):
    tree = R.load(name) if level > 0 else R.load(name.replace("_Dirty", ""))
    tree = trimmed(tree, level) if level > 0 else tree
    turn = np.eye(4)
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    turn[:3, :3] = [[c, 0, s], [0, 1, 0], [-s, 0, c]]
    turn[:3, 3] = at
    out = []
    for p in R.parts(tree):
        q = dict(p)
        q["m"] = turn @ p["m"]
        out.append(q)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--body", default="sit")
    ap.add_argument("--cats", default="Cotton,Pumpkin,Inky,Starcoat")
    ap.add_argument("--angle", default="front")
    ap.add_argument("--levels", default="0,1,2,3,4")
    ap.add_argument("--samples", type=int, default=16)
    a = ap.parse_args()
    cats = a.cats.split(",")
    levels = [int(x) for x in a.levels.split(",")]
    yaw = {"front": 25.0, "back": 205.0, "side": 90.0}[a.angle]
    dx, dz = 2.6, 2.6
    items = []
    for row, cat in enumerate(cats):
        for col, lv in enumerate(levels):
            name = f"CleanACat_Cat_{cat}_Dirty{SUFFIX[a.body]}"
            # Roblox +X is the picture's left and +Z its top from this camera: the first level left, the first cat on top
            at = (-(col - (len(levels) - 1) / 2) * dx, 0.0, -(row - (len(cats) - 1) / 2) * dz)
            items.append(placed(name, lv, at, yaw))
            items.append(R.box((at[0], -0.05, at[2]), (2.2, 0.1, 2.2), color=(0.93, 0.9, 0.86)))
    w = len(levels) * dx
    h = len(cats) * dz
    R.render(items, a.out, width=int(220 * len(levels)), height=int(220 * len(cats)),
             cam_from=(0, 14, -16), look_at=(0, 0.6, 0), ortho=max(w, h * 1.25) + 0.4, samples=a.samples)
    print(a.out)


if __name__ == "__main__":
    main()
