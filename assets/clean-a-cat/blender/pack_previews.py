"""The looks packs' preview pictures for the Shop's Packs tab (issue 3899, switch packPreview).

    python pack_previews.py [--only StylishPack,RoyalPack] [--kinds pet,spa,back] [--size 512] [--samples 32] [--out DIR]

Run from this folder with the bpy venv (library/areas/model/CONTEXT.md). Every picture is drawn from the exported
Part models the game itself loads, so it shows what a buyer gets and nothing more:

  CleanACat_UI_PackPreview_<Pack>_Pet    a pet wearing the pack's pieces, put on as Spa/PetOutfit.luau does
  CleanACat_UI_PackPreview_<Pack>_Spa    the walk-in spa in the pack's look, with that pet in it (packs with a theme)
  CleanACat_UI_PackPreview_<Pack>_Back   the pet from behind (packs with a back piece and no theme)

The pictures are opaque, half as wide again as they are high (--size is the height). UI/PackPreview crops them to its
tile, which is upright on a desktop and flat on a phone, and lays the words over the foot: the subject stays in the
middle, clear of the top eighth and the lowest fifth.
"""
import argparse
import math
import os

import bpy  # noqa: F401  (before numpy: the wheel brings its own libraries)
import numpy as np

import rbx_render as R

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "ui", "icons", "packs")
PLOT = "CleanACat_Area_SpaPlotInside"

# pack: the pet that wears it (a coat its pieces stand out on), its pieces, its theme, the backdrop's two colours
PACKS = {
    "StylishPack": ("Pom", ("CoolCap", "GoldChain"), "Disco", (0.36, 0.76, 0.80), (0.68, 0.91, 0.92)),
    "RoyalPack": ("Prince", ("Tiara", "PearlCollar"), "Royal", (0.99, 0.83, 0.45), (1.0, 0.92, 0.70)),
    "AdventurePack": ("Mitten", ("Bandana", "RoundSpecs", "ExplorerPack"), None, (0.55, 0.83, 0.68), (0.76, 0.93, 0.84)),
    "DreamyPack": ("Sprout", ("BellCollar", "HeartShades", "FairyWings"), None, (0.60, 0.82, 0.96), (0.82, 0.93, 1.0)),
}


def _slot(parts, name):
    for p in parts:
        if name in p["atts"]:
            return p["m"] @ p["atts"][name]
    raise SystemExit("no attachment " + name)


def dressed(pet, pieces):
    """`pet`'s parts at its own pivot, wearing `pieces`: each on its slot."""
    name = "CleanACat_Pet_" + pet
    # The stars on a pet's back show only once it is fused. Its own hat and back piece stay off too: beside the
    # pack's pieces they would read as part of what is sold.
    body = [p for p in R.placed(name)
            if not any(s.endswith(("_Prop", "_Prop2")) or "_Star2" in s or "_Star3" in s or "_Ties" in s or "_Cape" in s
                       for s in p["path"].split("/"))]
    slots = {w: _slot(body, "Outfit" + w) for w in ("Head", "Neck", "Face", "Back", "Chest")}
    scale = float(R.attrs(name).get("OutfitScale", 1.0))
    worn = []
    for piece in pieces:
        asset = "CleanACat_Outfit_" + piece
        wear = R.attrs(asset).get("Wear", "Head")
        k = scale if wear in ("Face", "Back") else 1.0
        mine = R.placed(asset, scale=k)
        fit = slots[wear] @ np.linalg.inv(_slot(mine, "OutfitSlot"))
        for p in mine:
            p["m"] = fit @ p["m"]
        worn += mine
    return body + worn


def moved(parts, at, yaw=0.0, scale=1.0):
    """`parts` stood with their lowest point on the height at[1], turned `yaw` about the upright."""
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    turn = np.array([[c, 0, s, 0], [0, 1, 0, 0], [-s, 0, c, 0], [0, 0, 0, 1]], dtype=float)
    out = []
    for p in parts:
        q = dict(p)
        m = p["m"].copy()
        m[:3, 3] *= scale
        q["m"] = turn @ m
        q["size"] = p["size"] * scale
        out.append(q)
    low = min(p["m"][1, 3] - np.abs(p["m"][1, :3]) @ p["size"] / 2 for p in out)
    for q in out:
        q["m"][:3, 3] += np.array([at[0], at[1] - low, at[2]])
    return out


def bounds(parts):
    lo = np.min([p["m"][:3, 3] - np.abs(p["m"][:3, :3]) @ p["size"] / 2 for p in parts], axis=0)
    hi = np.max([p["m"][:3, 3] + np.abs(p["m"][:3, :3]) @ p["size"] / 2 for p in parts], axis=0)
    return lo, hi


def portrait(pack, path, size, samples, behind):
    pet, pieces, _, wall, floor = PACKS[pack]
    cat = moved(dressed(pet, pieces), (0, 0, 0), yaw=(150 if behind else -24))
    lo, hi = bounds(cat)
    mid = (lo + hi) / 2
    span = max(hi[1] - lo[1], hi[0] - lo[0])
    room = [R.box((0, -0.5, 0), (80, 1, 80), floor), R.box((0, 15, 14), (80, 40, 1), wall)]
    # a little over the pet's eyes, looking down at its middle; the aim sits low so the words clear its feet
    far = span * 5.3
    aim = (mid[0], mid[1] - span * 0.09, mid[2])
    R.render([cat] + room, path, size * 3 // 2, size, cam_from=(aim[0], aim[1] + far * 0.2, aim[2] - far), look_at=aim,
             lens=85, samples=samples)


# What a worn wall look paints inside (ThemeInsideRules INSIDE, TRIM and CEILINGS): walls, trim, ceiling, beams.
def _rgb(*c):
    return tuple(v / 255 for v in c)


INSIDE = {
    "Disco": (_rgb(62, 74, 104), _rgb(255, 107, 129), _rgb(31, 42, 68), _rgb(255, 107, 129)),
    "Royal": (_rgb(222, 178, 192), _rgb(242, 193, 78), _rgb(238, 212, 220), _rgb(242, 193, 78)),
}
ROOM = np.array([[-24.0, 0.5, -16.0], [24.0, 16.5, 32.0]])    # the walk-in room between its walls
STRIP, NARROW = 1.0, 0.3                                      # ThemeOutsideRules.isStrip


def painted(parts, theme):
    """The room's parts in the colours the game gives them under `theme` (server/Util/SpaInside.luau)."""
    wall, trim, ceiling, beam = INSIDE[theme]
    for p in parts:
        half = np.abs(p["m"][:3, :3]) @ p["size"] / 2
        lo, hi = p["m"][:3, 3] - half, p["m"][:3, 3] + half
        group = p["path"].split("/")[-1]
        if group.endswith("_Wall"):
            p["color"] = wall
        elif group.endswith("_Ceiling_Decor"):
            p["color"], p["open"] = ceiling, True
        elif group.endswith(("_Bands", "_Shell_Decor", "_Facade_Decor")):
            def on(axis):
                return ((abs(hi[axis] - ROOM[1][axis]) <= 0.15 and abs(ROOM[1][axis] - lo[axis]) <= 0.75)
                        or (abs(lo[axis] - ROOM[0][axis]) <= 0.15 and abs(ROOM[0][axis] - hi[axis]) <= 0.75))
            if on(0) or on(2):
                along = (hi - lo)[2 if on(0) else 0]
                p["color"] = trim if (hi - lo)[1] < STRIP or along < NARROW else wall
        elif group.endswith("Inside_Decor") and hi[1] >= ROOM[1][1] - 0.5 and min((hi - lo)[0], (hi - lo)[2]) >= 0.3:
            p["color"] = beam
    return parts


def spa(pack, path, size, samples, turn=-20):
    pet, pieces, theme, _, _ = PACKS[pack]
    out = ("_Barrier", "_Roof", "_Canopy", "Outside")
    plot = [p for p in R.placed(PLOT) if not any(w in p["path"] + "/" + p["name"] for w in out)]
    tub = _slot(plot, "SpotTub")
    plot = painted(plot, theme)
    look = R.placed("CleanACat_Theme_" + theme)
    bath = [p for p in R.placed("CleanACat_Station_Tub") if "_Barrier" not in p["path"] + p["name"]]
    for p in bath:
        p["m"] = tub @ p["m"]
    doors = []
    # one back door, the plot's own wall beside it (issue 3962): no wall piece to lay where the VIP doorway was
    for asset, spot in (("CleanACat_Area_BackDoorLocked", "SpotGardenDoor"),):
        at = _slot(R.placed(PLOT), spot)
        for p in R.placed(asset):
            if "_Barrier" not in p["path"] + p["name"]:
                p["m"] = at @ p["m"]
                doors.append(p)
    eye, aim, lens, stand = SPA_VIEW
    cat = moved(dressed(pet, pieces), stand, yaw=turn, scale=2.4)
    R.render([plot, look, bath, doors, cat], path, size * 3 // 2, size, cam_from=eye, look_at=aim, lens=lens, samples=samples)


# the eye, what it looks at, the lens in mm and where the pet stands
SPA_VIEW = ((-3.0, 4.6, -15.4), (0.0, 5.3, 2.0), 17.5, (-2.4, 0.5, -4.6))

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default=",".join(PACKS))
    ap.add_argument("--kinds", default="pet,spa,back")
    ap.add_argument("--size", type=int, default=512)
    ap.add_argument("--samples", type=int, default=32)
    ap.add_argument("--out", default=OUT)
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for pack in args.only.split(","):
        theme = PACKS[pack][2]
        for kind in args.kinds.split(","):
            if (kind == "spa" and not theme) or (kind == "back" and theme):
                continue
            path = os.path.join(os.path.abspath(args.out), "CleanACat_UI_PackPreview_%s_%s.png" % (pack, kind.capitalize()))
            if kind == "spa":
                spa(pack, path, args.size, args.samples)
            else:
                portrait(pack, path, args.size, args.samples, kind == "back")
            print("wrote", path)
