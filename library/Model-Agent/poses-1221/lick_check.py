"""Scratch check for issue 1221: the lick pose on every cat. Measures how deep the raised paw's pieces sit inside
the head's pieces, and renders each cat. Not committed."""
import json, os, sys, time
HERE = "/home/claude/wt/assets/clean-a-cat/blender"
sys.path.insert(0, HERE)
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import bmesh
import cats, common, palette, poses

OUT = sys.argv[sys.argv.index("--") + 1]
ONLY = sys.argv[sys.argv.index("--") + 2:] 
POSE = "lick"

def islands(ob):
    """Each connected piece of the object's mesh (one primitive each, convex) as (planes, verts) in world space."""
    bm = bmesh.new(); bm.from_mesh(ob.data); bm.transform(ob.matrix_world); bm.normal_update()
    seen = set(); out = []
    for v0 in bm.verts:
        if v0.index in seen: continue
        stack = [v0]; comp = []
        seen.add(v0.index)
        while stack:
            v = stack.pop(); comp.append(v)
            for e in v.link_edges:
                o = e.other_vert(v)
                if o.index not in seen:
                    seen.add(o.index); stack.append(o)
        faces = {f for v in comp for f in v.link_faces}
        c = sum((v.co for v in comp), Vector()) / len(comp)
        planes = []
        for f in faces:
            n = f.normal.copy(); p = f.verts[0].co.copy()
            if (c - p).dot(n) > 0: n = -n       # outward
            planes.append((p, n))
        out.append((planes, [v.co.copy() for v in comp], c))
    bm.free()
    return out

def depth_in(planes, p):
    d = min(-(p - q).dot(n) for q, n in planes)
    return d if d > 0 else 0.0

def pen(A, B):
    """Deepest that any corner of the pieces in A sits inside a piece of B, and the other way round."""
    best = 0.0
    for X, Y in ((A, B), (B, A)):
        for _, verts, c in X:
            for planes, _, _ in Y:
                for v in verts + [c]:
                    best = max(best, depth_in(planes, v))
    return best

png = os.path.join(HERE, "..", "exports", palette.TEXTURE_NAME + ".png")
common.reset_scene()
mat = common.palette_material(png)
data = json.load(open(poses.OUT))
rows = []
names = ONLY or list(poses.NAMES)
GROUPS = ("Head", "Body", "Tail", "LegF1", "LegF2", "LegB1", "LegB2")
PAIRS = [("Head", "LegF1"), ("Head", "LegF2"), ("Head", "Body"), ("Head", "Tail"), ("Tail", "Body"),
         ("Tail", "LegB1"), ("Tail", "LegB2"), ("LegF1", "LegF2"), ("LegF1", "Body"), ("LegF2", "Body")]

def measure(name, pn):
    spec = cats.spec_of(name)
    p = poses.POSES[pn]
    poses._clear()
    base = f"L_{name}_{pn}"
    objs, nest = poses.build(name, mat, p["body"], False, base)
    low = poses.pose(objs, base, nest, spec, pn, data["lift"][name][pn])
    shown = [o for o in objs if o.type == "MESH" and not o.hide_render]
    g = {k: [] for k in GROUPS}
    for o in shown:
        pc = poses._piece(o, base, nest)
        if pc in cats.HEAD_PIECES: pc = "Head"
        if pc in g: g[pc].extend(islands(o))
    top = max((o.matrix_world @ v.co).z for o in shown for v in o.data.vertices)
    out = {"low": round(low, 3), "top": round(top, 3)}
    for a_, b_ in PAIRS:
        if g[a_] and g[b_]:
            out[a_ + ":" + b_] = round(pen(g[a_], g[b_]), 3)
    return out, shown

for name in names:
    t0 = time.time()
    rest = {}
    for pn, p in poses.POSES.items():
        try:
            m, shown = measure(name, pn)
        except Exception as e:
            rows.append(dict(cat=name, pose=pn, error=repr(e)[:120])); print("ERR", name, pn, repr(e)[:120], flush=True); continue
        if not p["parts"] and not p.get("tilt"):
            rest[p["body"]] = m
        row = dict(cat=name, pose=pn, body=p["body"], **m)
        rows.append(row)
        if pn == "lick":
            common.render_preview(shown, os.path.join(OUT, f"{name}_lick.png"), res=(256, 256), samples=8, azimuth=35, elevation=10)
    print("CAT", name, round(time.time() - t0, 1), flush=True)
json.dump(rows, open(os.path.join(OUT, "pose-measure.json"), "w"), indent=1)
