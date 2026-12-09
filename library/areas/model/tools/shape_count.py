"""What Roblox draws for a Part model (issue 2325, after issue 2324's rule): shapes counted from the model file.

    python3 shape_count.py <Name> [<Name> ...] [--rbx DIR] [--by-child]

A Ball or a SpecialMesh sphere is about 430 triangles, a Cylinder 90, a Block 12, a WedgePart 8. Prints parts and
triangles for each model, and with --by-child for each child Model, so the dear pieces show.
"""
import json
import os
import sys

COST = {"ball": 430, "cyl": 90, "box": 12, "wedge": 8}
HERE = os.path.dirname(os.path.abspath(__file__))
RBX = os.path.join(HERE, "..", "..", "..", "..", "assets", "clean-a-cat", "rbx")


def walk(node, path, out):
    cls = node.get("className")
    name = node.get("name") or ""
    if cls in ("Part", "WedgePart"):
        p = node["properties"]
        mesh = any(c.get("className") == "SpecialMesh" for c in node.get("children", []))
        shape = "wedge" if cls == "WedgePart" else "ball" if mesh or p.get("Shape") == "Ball" else \
            "cyl" if p.get("Shape") == "Cylinder" else "box"
        out.append((path, shape, float(p.get("Transparency", 0) or 0)))
    for c in node.get("children", []):
        walk(c, (path + "/" + name) if cls == "Model" and name else path, out)


def count(name, rbx=RBX, by_child=False):
    with open(os.path.join(rbx, name + ".model.json"), encoding="utf-8") as f:
        out = []
        walk(json.load(f), "", out)
    tot = {k: sum(1 for _, s, _ in out if s == k) for k in COST}
    tris = sum(COST[k] * n for k, n in tot.items())
    print("%-34s parts %4d  tris %6d  (%s)" % (name, len(out), tris, ", ".join("%d %s" % (n, k) for k, n in tot.items() if n)))
    if by_child:
        kids = {}
        for path, s, _ in out:
            kids.setdefault(path.split("/")[1] if "/" in path else "(root)", []).append(s)
        for k, ss in sorted(kids.items(), key=lambda kv: -sum(COST[s] for s in kv[1])):
            print("    %-58s parts %3d  tris %5d" % (k[-58:], len(ss), sum(COST[s] for s in ss)))
    return len(out), tris


if __name__ == "__main__":
    a = sys.argv[1:]
    rbx = RBX
    if "--rbx" in a:
        rbx = a[a.index("--rbx") + 1]
        del a[a.index("--rbx"):a.index("--rbx") + 2]
    by = "--by-child" in a
    for n in [x for x in a if not x.startswith("--")]:
        count(n, rbx, by)
