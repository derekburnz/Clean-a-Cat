"""True brown look sheet (issue 4628, switch trueBrown): dirty cats before and after, every dirt level.

Not a Studio capture. It draws the cats Roblox gets (assets/clean-a-cat/rbx/*_Dirty_Sit.model.json) with a Python port
of the grime film and of the mud colours in src/client/Effects/GrimeCoat.luau: change both together. The film is drawn
as dev runs it (grimeCoat, filthyFilm and lowDirt on).

Run from assets/clean-a-cat/blender with the bpy venv (library/areas/model/CONTEXT.md):

    python ../../../library/areas/motion-fx/tools/true_brown_sheet.py out.png [--cats Cotton,Inky] [--levels 1,3,4] [--deep]

One row per cat; the left half is before, the right half after. With --deep (issue 4899, switch deepBrown) before is
trueBrown alone and after has the deep browns on brown fur too.
"""

import argparse
import colorsys
import math
import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.normpath(os.path.join(HERE, "..", "..", "..", "..", "assets", "clean-a-cat", "blender")))

import rbx_render as R  # noqa: E402


def hx(s):
    return tuple(int(s[i:i + 2], 16) / 255 for i in (0, 2, 4))


LEVEL = (0.42, 0.47, 0.5, 0.58)
LOW_PIECES = {1: 1, 7: 1, 3: 2, 10: 2}
SKIP = re.compile(r"_(Mud\d*|Tangle\d*|Fluff\d*|Claw\d*|Lather\d*|Eye\d*)$")
# GrimeCoat.PIECE_BROWN: a mud piece's own shade -> its true brown
BROWN = {hx(a): hx(b) for a, b in {
    "5A4632": "5E3D20", "735A43": "764E2A", "6B6252": "6B4626", "7E735F": "7D5631", "877B6A": "7A5432"}.items()}
# GrimeCoat.PIECE_DEEP, for a cat whose main fur is one of GrimeCoat.BROWN_FUR (deepBrown)
DEEP = {hx(a): hx(b) for a, b in {
    "5A4632": "3F2813", "735A43": "4A2F17", "6B6252": "3F2813", "7E735F": "4A2F17", "877B6A": "4A2F17"}.items()}
BROWN_FUR = [hx(c) for c in ("7A4F2E", "7D5539", "8C5F3C", "6E5140", "A0683A", "A27A55", "8E4A2C")]
FILM, FILM_FILTHY, FILM_DARK = hx("7A4C22"), hx("55351A"), hx("7A5432")
WARM, WARM_FULL = 0.28, 0.35
WHITE_FUR, PALE_LESS, COOL_LESS = 0.09, 0.35, 0.45


def lum(c):
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def lerp(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def film(dry, amount, filthy, brown):
    dark = lum(dry) < 0.28
    strength = (0.85 if filthy else 0.6) if dark else 1
    if not brown:
        to = hx("A39683") if dark else hx("54493A" if filthy else "6B6252") if lum(dry) > 0.72 else hx(
            "3F2E20" if filthy else "5A4632")
        return lerp(dry, to, amount * strength)
    to = FILM_DARK if dark else FILM_FILTHY if filthy else FILM
    pale, warm = lum(dry) > 0.72 and colorsys.rgb_to_hsv(*dry)[1] < WHITE_FUR, dry[0] - dry[2] > 0.12
    a = amount * strength * (1 if warm else PALE_LESS if pale else COOL_LESS)
    out = lerp(dry, to, a)
    if not (pale or warm):
        return out
    s, v = colorsys.rgb_to_hsv(*out)[1:]
    floor = WARM * min(1, a / WARM_FULL)
    return colorsys.hsv_to_rgb(colorsys.rgb_to_hsv(*to)[0], floor, v) if s < floor else out


def near(a, b):
    return sum(abs(x - y) for x, y in zip(a, b)) < 0.01


def furry(path, p):
    """A part the film colours: not mud, eyes, claws and so on, and not see-through, glowing or near black."""
    return (not any(SKIP.search(x) for x in path.split("/")[:-1]) and p["alpha"] > 0.5 and not p["neon"]
            and lum(p["color"]) >= 0.12)


def main_fur(keep):
    """GrimeCoat.mainFur: the colour that fills most of the coat."""
    fills = {}
    for path, p in keep:
        if furry(path, p):
            c = tuple(round(x, 3) for x in p["color"])
            fills[c] = fills.get(c, 0) + float(np.prod(p["size"]))
    return max(fills, key=fills.get)


def cat(name, level, brown, deep=False):
    keep = []

    def walk(node, path):
        path = path + "/" + (node.get("name") or "")
        lv = (node.get("attributes") or {}).get("DirtLevel")
        lv = list(lv.values())[0] if isinstance(lv, dict) else lv
        m = re.search(r"_Mud(\d+)$", path)
        if m and lv:
            lv = min(lv, LOW_PIECES.get(int(m.group(1)), lv))
        if node.get("className") == "Model" and lv and lv > level:
            return
        if node.get("className") in ("Part", "WedgePart"):
            keep.append((path, R.parts(dict(node))[0]))
        for c in node.get("children", []):
            walk(c, path)

    walk(R.load(f"CleanACat_Cat_{name}_Dirty_Sit"), "")
    ys = [p["m"][1, 3] for _, p in keep]
    low, tall = min(ys), max(ys) - min(ys)
    browns = DEEP if deep and any(near(main_fur(keep), c) for c in BROWN_FUR) else BROWN
    out = []
    for i, (path, p) in enumerate(keep, 1):
        q = dict(p)
        mud = re.search(r"_Mud\d+(/|$)", path)
        if mud and brown:
            q["color"] = next((to for built, to in browns.items() if near(built, q["color"])), q["color"])
        elif furry(path, q):
            h = (p["m"][1, 3] - low) / tall
            j = 1 + 0.25 * (2 * ((i * 0.6180339887) % 1) - 1)
            base, most = (0.75, 0.85) if level == 4 else (LEVEL[level - 1], 0.7)
            q["color"] = film(q["color"], min(base * (1 - 0.5 * h * h) * j, most), level == 4, brown)
        out.append(q)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--cats", default="Cotton,Muffin,Smudge,Bluebell,Inky,Patches")
    ap.add_argument("--levels", default="1,3,4")
    ap.add_argument("--px", type=int, default=230)
    ap.add_argument("--deep", action="store_true", help="trueBrown alone against trueBrown with deepBrown")
    a = ap.parse_args()
    cats, levels = a.cats.split(","), [int(x) for x in a.levels.split(",")]
    cols = [(b, lv) for b in (False, True) for lv in levels]
    d, yaw = 2.3, math.radians(25)
    turn = np.eye(4)
    turn[:3, :3] = [[math.cos(yaw), 0, math.sin(yaw)], [0, 1, 0], [-math.sin(yaw), 0, math.cos(yaw)]]
    strips = []
    for name in cats:
        items = []
        for col, (b, lv) in enumerate(cols):
            at = turn.copy()
            at[:3, 3] = (-(col - (len(cols) - 1) / 2) * d, 0, 0)
            ps = cat(name, lv, b or a.deep, b and a.deep)
            for p in ps:
                p["m"] = at @ p["m"]
            items.append(ps)
        items.append([dict(R.box((0, -0.05, 0), (60, 0.1, 60), color=(0.93, 0.9, 0.86))[0])])
        tmp = a.out + ".row.png"
        R.render(items, tmp, width=a.px * len(cols), height=a.px, cam_from=(0, 5, -16), look_at=(0, 0.95, 0),
                 ortho=len(cols) * d, samples=12)
        im = Image.open(tmp).convert("RGB")
        ImageDraw.Draw(im).text((8, 4), name, fill="#402010", font=ImageFont.load_default(18))
        strips.append(im)
        os.remove(tmp)
    top = 34
    sheet = Image.new("RGB", (strips[0].width, top + sum(s.height for s in strips)), "white")
    dr = ImageDraw.Draw(sheet)
    for i, word in enumerate(("Before", "After")):
        dr.text((i * sheet.width // 2 + 10, 5), f"{word}: dirt level {', '.join(map(str, levels))}", fill="#402010",
                font=ImageFont.load_default(20))
    y = top
    for s in strips:
        sheet.paste(s, (0, y))
        y += s.height
    dr.line((sheet.width // 2, 0, sheet.width // 2, sheet.height), fill="#402010", width=3)
    sheet.save(a.out)


if __name__ == "__main__":
    main()
