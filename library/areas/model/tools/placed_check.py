"""A model with other models standing on its Spot markers, checked as one: flicker pairs and loose parts (issue 2325).

`rbx_zfight.py --with` and `grounded.py` read models in one frame, which is right for a layer laid at the same pivot
but wrong for a piece the game pivots to a marker (a back door or the hotel at SpotGardenDoor, a wallpaper build at
SpotWallpaper). This copies each placed model's parts to its marker's CFrame inside the base model, writes that as a
scratch file and runs both checks on it.

    python3 library/areas/model/tools/placed_check.py CleanACat_Area_SpaPlotInside \
        CleanACat_Area_BackDoorOpen@SpotGardenDoor [CleanACat_Area_HotelPlay@SpotGardenDoor ...] [--rbx DIR]

Prints the pairs and the loose parts and exits 1 when a pair or a loose part touches a placed model; what the base
model has by itself is printed and left to its own checks. `--rbx` reads the models from another folder (a copy from
before a change). Needs numpy.
"""

import copy
import json
import os
import sys
import tempfile

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..", "..", "..")
sys.path.insert(0, os.path.join(ROOT, "assets", "clean-a-cat", "blender"))
sys.path.insert(0, HERE)
import grounded  # noqa: E402
import rbx_zfight  # noqa: E402

MARK = "PLACED_"


def _spot(node, name, parent=None):
    """The marker's frame in the model: an Attachment's CFrame is in its parent Part's frame (issue 2461: read
    alone, SpotGardenDoor put the hotel wing 0.25 low and 3 studs short, inside the plot's base and grass)."""
    if node.get("className") == "Attachment" and node.get("name") == name:
        cf = node["properties"]["CFrame"]["CFrame"]
        rot, pos = np.array(cf["orientation"], float), np.array(cf["position"], float)
        if parent is not None and parent.get("className") in ("Part", "WedgePart"):
            pcf = parent["properties"]["CFrame"]["CFrame"]
            prot, ppos = np.array(pcf["orientation"], float), np.array(pcf["position"], float)
            rot, pos = prot @ rot, prot @ pos + ppos
        return rot, pos
    for c in node.get("children", []):
        found = _spot(c, name, node)
        if found is not None:
            return found
    return None


def _moved(node, rot, pos):
    node = copy.deepcopy(node)

    def go(n):
        if n.get("className") in ("Part", "WedgePart"):
            cf = n["properties"]["CFrame"]["CFrame"]
            cf["position"] = (rot @ np.array(cf["position"], float) + pos).tolist()
            cf["orientation"] = (rot @ np.array(cf["orientation"], float)).tolist()
        for c in n.get("children", []):
            go(c)
    go(node)
    return node


def check(base, placements, rbx):
    def load(name):
        with open(os.path.join(rbx, name + ".model.json"), encoding="utf-8") as f:
            return json.load(f)
    tree = load(base)
    for asset, spot in placements:
        at = _spot(tree, spot)
        if at is None:
            sys.exit(f"{base} has no Attachment {spot}")
        placed = _moved(load(asset), *at)
        placed["name"] = MARK + asset
        tree["children"].append(placed)
    parts = []
    rbx_zfight._walk(tree, parts)
    pairs = rbx_zfight.find(parts)
    mine = [p for p in pairs if MARK in p[1][0]["name"] or MARK in p[2][0]["name"]]
    print(f"{base}: {len(pairs)} flicker pairs, {len(mine)} with a placed model")
    for p in pairs[:20]:
        a, b = p[1][0]["name"].split("/")[-1], p[2][0]["name"].split("/")[-1]
        print(f"  {a} | {b} at {[round(v, 2) for v in p[3]]}")
    with tempfile.TemporaryDirectory() as tmp:
        with open(os.path.join(tmp, "Placed.model.json"), "w", encoding="utf-8") as f:
            json.dump(tree, f)
        left, n = grounded.loose("Placed", rbx=tmp)
    loose = [p for p in left if MARK in p["name"]]
    print(f"{base}: {len(left)} of {n} parts held by nothing, {len(loose)} in a placed model")
    for p in left[:20]:
        mid = (p["lo"] + p["hi"]) / 2
        print(f"  {p['name'].split('/')[-1]} at ({mid[0]:.2f}, {mid[1]:.2f}, {mid[2]:.2f})")
    return len(mine) + len(loose)


if __name__ == "__main__":
    args = sys.argv[1:]
    rbx = grounded.RBX
    if "--rbx" in args:
        i = args.index("--rbx")
        rbx = args[i + 1]
        del args[i:i + 2]
    if len(args) < 2:
        sys.exit(__doc__)
    sys.exit(1 if check(args[0], [tuple(a.split("@")) for a in args[1:]], rbx) else 0)
