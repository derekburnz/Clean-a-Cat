"""Damp fur look sheet (issue 5186, switch dryPatches): the damp patches of the blow dry on the tub cats.

Not a Studio capture. It reads the cats Roblox gets (assets/clean-a-cat/rbx/CleanACat_Cat_<Name>_Dirty_Sit.model.json),
lays the patches and their drops on them with a Python port of src/client/Spa/DryPatches.luau (numbers of
src/shared/DryPatchRules.luau: change both) and draws them with rbx_render (Cycles on the CPU): left all damp, middle
the front dried half way, right the side and back all damp.

Run from assets/clean-a-cat/blender with the bpy venv (library/areas/model/CONTEXT.md):

    python ../../../library/areas/motion-fx/tools/damp_sheet.py out.png [--cats Mittens,Cotton,Inky,Ginger]
"""

import argparse
import os
import sys

import numpy as np

import foam_wrap_sheet as F

SCALE = 1.5  # ScrubController CAT_SCALE: the numbers below are studs on the tub cat
CELL, SMALLEST, THICK, MOST, CLEAR = 0.52 / SCALE, 0.24 / SCALE, 0.02 / SCALE, 96, 0.25
WET_DARKEN, DAMP = 0.3, 0.5
COOL, BLUE = np.array([92, 122, 158]) / 255, np.array([120, 178, 225]) / 255
DROP, DROP_COLOR = 0.1 / SCALE, np.array([176, 222, 255]) / 255
SKIP = ("_Mud", "_Tangle", "_Fluff", "_Lather", "_Cake", "_Claw")


def light(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def damp(fur):
    fur = np.array(fur)
    if light(fur) < 0.3:
        return fur + (COOL - fur) * 0.3
    wet = fur * 0.74 + (COOL - fur * 0.74) * 0.14
    return wet + (BLUE - wet) * 0.35 * min(max((light(fur) - 0.6) / 0.3, 0), 1)


def inside(p, at):
    own = np.linalg.inv(p["m"]) @ np.array([*at, 1.0])
    return bool(np.all(np.abs(own[:3]) < p["size"] / 2))


def patches(parts):
    shown = [p for p in parts if p["tr"] < 0.5]
    blocks = [p for p in shown if p["shape"] == "box" and not any("_Eye" in n for n, _ in p["chain"])]
    blocks.sort(key=lambda p: -np.prod(p["size"]))
    out = []
    for b in blocks:
        for axis in range(3):
            for sign in (1, -1):
                n = np.zeros(3)
                n[axis] = sign
                facing = b["m"][:3, :3] @ n
                a, u = [k for k in range(3) if k != axis]
                wide, tall = b["size"][a], b["size"][u]
                if facing[1] < -0.5 or min(wide, tall) < SMALLEST:
                    continue
                cols, rows = int(np.ceil(wide / CELL)), int(np.ceil(tall / CELL))
                cw, ct = wide / cols, tall / rows
                for col in range(1, cols + 1):
                    for row in range(1, rows + 1):
                        if len(out) >= MOST:
                            continue
                        at = n * (b["size"][axis] / 2 + THICK / 2)
                        at[a] = (col - 0.5) * cw - wide / 2
                        at[u] = (row - 0.5) * ct - tall / 2
                        pts = [at]
                        for x in (-0.25, 0.25):
                            for y in (-0.25, 0.25):
                                q = at.copy()
                                q[a] += x * cw
                                q[u] += y * ct
                                pts.append(q)
                        cover = [any(p is not b and inside(p, (b["m"] @ np.array([*q, 1.0]))[:3]) for p in shown)
                                 for q in pts]
                        if cover[0] or sum(cover) > 2:
                            continue
                        shade = 0.94 + 0.12 * ((len(out) * 7) % 5) / 4
                        size = np.full(3, THICK)
                        size[a], size[u] = cw, ct
                        m = b["m"].copy()
                        m[:3, 3] = (b["m"] @ np.array([*at, 1.0]))[:3]
                        drop = None
                        if len(out) % 2 == 0 and not any(cover):
                            q = at.copy()
                            q[a] += cw * (((len(out) * 3) % 5) / 4 - 0.5) * 0.6
                            q[u] += ct * (((len(out) * 2) % 5) / 4 - 0.5) * 0.6
                            drop = (b["m"] @ np.array([*q, 1.0]))[:3]
                        out.append(dict(m=m, size=size, color=tuple(np.clip(damp(b["color"]) * shade, 0, 1)), out=facing,
                                        drop=drop))
    return out


def item(m, size, color, alpha, shape="box"):
    return dict(path="", name="p", m=m, size=size, color=tuple(float(c) for c in color), alpha=alpha, shape=shape,
                neon=False, atts={})


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--cats", default="Mittens,Cotton,Inky,Ginger")
    ap.add_argument("--size", type=int, default=420)
    a = ap.parse_args()
    sys.path.insert(0, F.BLENDER)
    import rbx_render as R
    from PIL import Image
    cats = a.cats.split(",")
    whole = Image.new("RGB", (a.size * 3, a.size * len(cats)), (255, 255, 255))
    for row, cat in enumerate(cats):
        parts = [p for p in F.load("CleanACat_Cat_%s_Dirty_Sit" % cat)
                 if not any(k in "/".join(n for n, _ in p["chain"]) for k in SKIP) and p["tr"] < 0.99]
        spots = patches(parts)
        print(cat, len(spots), "patches")
        for col, (view, half) in enumerate((("front", False), ("front", True), ("back", False))):
            left = 1.0 if not half else 0.6
            coat = []
            for p in parts:
                dark = WET_DARKEN * (1 - light(p["color"])) * DAMP * left  # wetShade
                eye = any("_Eye" in n for n, _ in p["chain"])
                coat.append(item(p["m"], p["size"], np.array(p["color"]) * (1 if eye else 1 - dark), 1 - p["tr"], p["shape"]))
            for s in spots:
                if half and s["out"][2] < 0.5 and s["m"][0, 3] > -0.05:
                    continue  # his left half in the picture is blown dry
                coat.append(item(s["m"], s["size"], s["color"], 1 - CLEAR))
                if s["drop"] is not None:
                    m = np.eye(4)
                    m[:3, 3] = s["drop"]
                    coat.append(item(m, np.full(3, DROP), DROP_COLOR, 0.8, "ball"))
            tmp = a.out + ".tmp.png"
            cam, look = F.VIEWS[view]
            R.render([coat, R.box((0, -0.03, 0), (9, 0.06, 9), color=(0.45, 0.72, 0.88))], tmp, width=a.size,
                     height=a.size, cam_from=cam, look_at=look, lens=62, samples=12)
            whole.paste(Image.open(tmp).convert("RGB"), (col * a.size, row * a.size))
            os.remove(tmp)
    whole.save(a.out)


if __name__ == "__main__":
    main()
