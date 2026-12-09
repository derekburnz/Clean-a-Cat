"""Is every part of a Part-built model held up by something? (issue 2343, the advent board: "nothing floating")

The build's own check (blender-asset-qa, in gates.py) passes a piece that touches any other piece, so two pieces
that touch only each other would pass while both hang in the air. This walks the Parts of a
assets/clean-a-cat/rbx/<Name>.model.json up from the ground instead: a part is held when it stands on the ground
(its lowest point within GROUND of the model's lowest) or touches a held part, and it prints every part that is
not. Child Models count too, so a door must reach the board through its hinge.

Shapes are the ones Roblox draws: a block, a WedgePart, a Cylinder along its X, a Ball, and the ellipsoid of a
SpecialMesh Sphere at its drawn size (the Part's Size times the mesh's Scale). All are convex, so two parts touch
when no direction separates them by more than TOUCH: the gap is measured along each shape's own face directions and
a spread of others, as rbx_bowfit.py does it.

    python3 library/areas/model/tools/grounded.py CleanACat_Prop_AdventBoard [more names]
    python3 library/areas/model/tools/grounded.py --rbx /tmp/pr_models CleanACat_Prop_AdventBoard

--rbx reads the .model.json files from another folder (Review-QA's pr_qa.sh puts a PR's and main's copies there).
--with Base checks a layer that stands on another model (a winter dress on its asset, snow on the town ring): Base's
parts join the walk in the same frame and only the layer's own loose parts are listed. Base is read from --with-rbx
(default: this repo's rbx folder).

    python3 library/areas/model/tools/grounded.py --with CleanACat_Area_TownRing CleanACat_Area_TownWinter

Ends "every part is held" and exits 0, or lists the loose parts and exits 1. Needs numpy.
"""

import json
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
RBX = os.path.join(HERE, "..", "..", "..", "..", "assets", "clean-a-cat", "rbx")
TOUCH = 0.005      # studs: parts this close touch
GROUND = 0.06      # studs: a part whose lowest point is this close to the model's lowest stands on the ground


def _sphere_dirs(n=600):
    i = np.arange(n) + 0.5
    phi = np.arccos(1 - 2 * i / n)
    theta = math.pi * (1 + 5 ** 0.5) * i
    return np.stack([np.cos(theta) * np.sin(phi), np.sin(theta) * np.sin(phi), np.cos(phi)], axis=1)


DIRS = _sphere_dirs()
_RING = [(math.cos(2 * math.pi * k / 24), math.sin(2 * math.pi * k / 24)) for k in range(24)]
_BALL = _sphere_dirs(120) * 0.5


def _points(node):
    """The corner points of a part's drawn shape, in the model's frame, and its three axes."""
    p = node["properties"]
    cf = p["CFrame"]["CFrame"]
    rot = np.array(cf["orientation"], dtype=float)
    pos = np.array(cf["position"], dtype=float)
    size = np.array(p["Size"], dtype=float)
    mesh = any(c.get("className") == "SpecialMesh" for c in node.get("children", []))
    for c in node.get("children", []):         # a solid ellipsoid's Part is smaller than what is drawn (rbx_export's
        if c.get("className") == "SpecialMesh":    # ELLIPSOID_FIT): the mesh's Scale gives the drawn size back
            size = size * np.array(c["properties"].get("Scale", [1.0, 1.0, 1.0]), dtype=float)
    if node["className"] == "WedgePart":       # full bottom, full back (+Z), the slope from the back's top to the front
        local = [(-.5, -.5, -.5), (.5, -.5, -.5), (.5, -.5, .5), (-.5, -.5, .5), (-.5, .5, .5), (.5, .5, .5)]
    elif mesh:
        local = _BALL.tolist()
    elif p.get("Shape") == "Ball":
        local = _BALL.tolist()
        size = np.full(3, size.min())
    elif p.get("Shape") == "Cylinder":
        d = min(size[1], size[2])
        size = np.array([size[0], d, d])
        local = [(sx, 0.5 * y, 0.5 * z) for sx in (-0.5, 0.5) for y, z in _RING]
    else:
        local = [(x, y, z) for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)]
    return (np.array(local) * size) @ rot.T + pos, rot.T


def parts_of(tree, path=""):
    out = []
    here = f"{path}/{tree.get('name', '')}" if tree.get("name") else path
    if tree.get("className") in ("Part", "WedgePart"):
        if tree["properties"].get("Transparency", 0) < 0.95:      # an invisible barrier holds nothing up
            pts, axes = _points(tree)
            out.append({"name": here, "pts": pts, "axes": axes, "lo": pts.min(axis=0), "hi": pts.max(axis=0)})
    for c in tree.get("children", []):
        out += parts_of(c, here)
    return out


def gap(a, b):
    """How far apart two convex parts are (under zero: how deep they overlap), over both parts' axes and DIRS."""
    dirs = np.concatenate([a["axes"], b["axes"], DIRS])
    pa, pb = a["pts"] @ dirs.T, b["pts"] @ dirs.T
    return float(np.max(np.maximum(pb.min(axis=0) - pa.max(axis=0), pa.min(axis=0) - pb.max(axis=0))))


def _read(name, rbx):
    with open(os.path.join(rbx, name + ".model.json"), encoding="utf-8") as f:
        return parts_of(json.load(f))


def loose(name, rbx=RBX, base=None, base_rbx=RBX):
    parts = _read(name, rbx)
    own = len(parts)
    if base:
        parts += _read(base, base_rbx)
    floor = min(p["lo"][1] for p in parts)
    held = [p["lo"][1] <= floor + GROUND for p in parts]
    edges = [[] for _ in parts]
    for i, a in enumerate(parts):
        for j in range(i + 1, len(parts)):
            b = parts[j]
            if np.any(a["lo"] > b["hi"] + TOUCH) or np.any(b["lo"] > a["hi"] + TOUCH):
                continue
            if gap(a, b) <= TOUCH:
                edges[i].append(j)
                edges[j].append(i)
    stack = [i for i, h in enumerate(held) if h]
    while stack:
        i = stack.pop()
        for j in edges[i]:
            if not held[j]:
                held[j] = True
                stack.append(j)
    return [p for p, h in zip(parts[:own], held) if not h], own


def main(names, rbx=RBX, base=None, base_rbx=RBX):
    bad = 0
    for name in names:
        left, n = loose(name, rbx, base, base_rbx)
        if left:
            bad += 1
            print(f"{name}: {len(left)} of {n} parts are held by nothing")
            for p in left[:40]:
                mid = (p["lo"] + p["hi"]) / 2
                print(f"  {p['name'].split('/')[-1]} at ({mid[0]:.2f}, {mid[1]:.2f}, {mid[2]:.2f})")
        else:
            print(f"{name}: every part is held ({n} parts)")
    return 1 if bad else 0


if __name__ == "__main__":
    args = sys.argv[1:]
    opts = {"--rbx": RBX, "--with": None, "--with-rbx": RBX}
    while args[:1] and args[0] in opts and len(args) >= 2:
        opts[args[0]], args = args[1], args[2:]
    if not args:
        sys.exit(__doc__)
    sys.exit(main(args, opts["--rbx"], opts["--with"], opts["--with-rbx"]))
