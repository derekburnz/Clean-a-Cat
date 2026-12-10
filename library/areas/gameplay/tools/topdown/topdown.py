# Top-down layout picture of a spa plot with its stations, from the Rojo model.json files.
import json, math, sys, os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon, Rectangle

RBX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "..", "..", "assets", "clean-a-cat", "rbx")
_cache = {}

def load(name):
    if name not in _cache:
        _cache[name] = json.load(open(os.path.join(RBX, name + ".model.json")))
    return _cache[name]

def mat_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]

def yaw_rot(yaw):
    c, s = math.cos(yaw), math.sin(yaw)
    return [[c, 0, s], [0, 1, 0], [-s, 0, c]]

def parts(node, out, skip=lambda n: False, parent_skip=False):
    name = node.get("name") or ""
    if skip(name):
        return out
    cls = node.get("className")
    props = node.get("properties") or {}
    if cls in ("Part", "WedgePart", "MeshPart", "CornerWedgePart", "TrussPart") and "CFrame" in props:
        cf = props["CFrame"]["CFrame"]
        tr = props.get("Transparency", 0) or 0
        if tr < 0.95:
            out.append((cf["position"], cf["orientation"], props.get("Size", [1, 1, 1]), props.get("Color", [0.7, 0.7, 0.7]), name))
    for ch in node.get("children", []):
        parts(ch, out, skip)
    return out

def place(model, pos, yaw, skip=lambda n: False):
    """World boxes of a model's parts with its pivot at pos turned yaw (model pivots are at the origin)."""
    r = yaw_rot(yaw)
    res = []
    for p, o, size, col, name in parts(load(model), [], skip):
        wp = [sum(r[i][k] * p[k] for k in range(3)) + pos[i] for i in range(3)]
        wo = mat_mul(r, o)
        res.append((wp, wo, size, col, name))
    return res

def footprint(p, o, size):
    hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2
    pts = []
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        v = [sx * hx, 0, sz * hz]
        w = [sum(o[i][k] * v[k] for k in range(3)) for i in range(3)]
        pts.append((p[0] + w[0], p[2] + w[2]))
    # vertical extent
    ys = []
    for sy in (-1, 1):
        for sx in (-1, 1):
            for sz in (-1, 1):
                v = [sx * hx, sy * hy, sz * hz]
                ys.append(p[1] + sum(o[1][k] * v[k] for k in range(3)))
    return pts, min(ys), max(ys)

def draw(ax, boxes, max_bottom=7.0, alpha=1.0, edge="#00000030"):
    items = []
    for p, o, size, col, name in boxes:
        pts, lo, hi = footprint(p, o, size)
        if lo > max_bottom:
            continue
        items.append((hi, pts, col))
    items.sort(key=lambda t: t[0])
    for hi, pts, col in items:
        ax.add_patch(Polygon(pts, closed=True, facecolor=col, edgecolor=edge, linewidth=0.3, alpha=alpha))
