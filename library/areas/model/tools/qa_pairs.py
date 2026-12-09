"""Where are the qa check's z-fight pairs? (issue 2344)

The build's qa gate (blender-asset-qa's qa_check.py, in gates.py) says only how many coplanar triangle pairs an
asset has and between which objects. This builds one asset the way build_all does, runs the check's own loop
(faces that look the same way, within 1 mm of one plane, one's sample point inside the other) and prints each
pair's two objects, the way the faces look and the place, so the cause can be read off: hidden backs at one
depth, two ends cut at the same x, a lid level with its box. A layer that stands on another asset (gates.SUPPORTS)
is checked with it in the scene, as the gate does, and only pairs with a face of the layer are listed.

Run from assets/clean-a-cat/blender with the bpy venv:
    python ../../../library/areas/model/tools/qa_pairs.py CleanACat_Prop_TravelStall
"""

import collections
import os
import sys

sys.path.insert(0, os.getcwd())
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

import build_all  # noqa: E402
import common  # noqa: E402
import gates  # noqa: E402
import palette  # noqa: E402

EPS = 0.001          # qa_check.run's eps


def _inside(p, a, b, c, n):
    return all((v - u).cross(p - u).dot(n) >= -1e-9 for u, v in ((a, b), (b, c), (c, a)))


def main(name):
    common.reset_scene()
    exports = os.path.join(build_all.ROOT, "assets", build_all.SLUG, "exports")
    mat = common.palette_material(os.path.join(exports, palette.TEXTURE_NAME + ".png"))
    built = build_all.all_assets()[name][0](mat)
    objs = built[0] if isinstance(built, tuple) else built
    own = len(objs)
    if name in gates.SUPPORTS:                        # a layer is checked with what it stands on (issue 2365)
        objs = list(objs) + list(gates.SUPPORTS[name](mat))
    bpy.context.view_layer.update()
    verts, tris, meta, mine = [], [], [], []
    for k, o in enumerate(objs):
        mw = o.matrix_world
        o.data.calc_loop_triangles()
        base = len(verts)
        verts += [mw @ v.co for v in o.data.vertices]
        for lt in o.data.loop_triangles:
            t = tuple(base + i for i in lt.vertices)
            a, b, c = (verts[i] for i in t)
            n = (b - a).cross(c - a)
            tris.append(t)
            mine.append(k < own)
            meta.append((o.name.replace(name, "") or "main", n.normalized() if n.length > 1e-12 else Vector()))
    bvh = BVHTree.FromPolygons(verts, tris, epsilon=0.0)
    sets = [set(t) for t in tris]
    pairs = set()
    for ti, t in enumerate(tris):
        a, b, c = (verts[i] for i in t)
        n = meta[ti][1]
        if n.length < 0.5:
            continue
        cen = (a + b + c) / 3
        for p in (cen, cen.lerp(a, .6), cen.lerp(b, .6), cen.lerp(c, .6)):
            for _, _, tj, _ in bvh.find_nearest_range(p, EPS):
                if tj is None or tj == ti or sets[ti] & sets[tj] or not (mine[ti] or mine[tj]):
                    continue
                n2 = meta[tj][1]
                if n.dot(n2) < 0.999:
                    continue
                a2, b2, c2 = (verts[i] for i in tris[tj])
                if _inside(p - n2 * n2.dot(p - a2), a2, b2, c2, n2):
                    pairs.add((min(ti, tj), max(ti, tj)))
    hits = collections.Counter()
    for i, j in pairs:
        c = sum((verts[k] for k in tris[i]), Vector()) / 3
        n = meta[i][1]
        hits[(meta[i][0], meta[j][0], (round(n.x, 1), round(n.y, 1), round(n.z, 1)),
              (round(c.x, 1), round(c.y, 1), round(c.z, 1)))] += 1
    for (a, b, n, at), count in sorted(hits.items()):
        print(f"{count:3d}  {a} <-> {b}  facing {n}  near {at}")
    print(f"{name}: {len(pairs)} pairs")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
