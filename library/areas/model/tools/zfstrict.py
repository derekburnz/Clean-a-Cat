"""Every flicker pair with any uncovered spot, with no minimum (issues 3760, 3766). Run from assets/clean-a-cat/blender:

    python3 ../../../library/areas/model/tools/zfstrict.py [name fragment]

rbx_zfight.find used to drop a pair when one point just in front of the overlap's middle was inside a third part, so a
part covering only the middle (the gold ribbon down a crate's side) hid the slats flickering either side of it: the free
pet stand's crate passed for days. Since issue 3766 find tests a grid over such an overlap too and keeps the pair when
rbx_zfight.COVER_MIN or more is uncovered, and the export settles it. This runs the same pair search with a 12 by 12
grid over every overlap and reports any uncovered area at all, so it also lists the slivers under COVER_MIN. Report
only: it moves nothing, and a full run over every model takes about two minutes. Tiny hits (under 0.05 square studs)
are mostly hidden faces such as a closed lid's underside.
"""

import glob
import json
import math
import os
import sys

sys.path.insert(0, os.getcwd())
import rbx_zfight as z  # noqa: E402

GRID = 12


def _in_poly(poly, u, v):
    for m in range(len(poly)):
        (x0, y0), (x1, y1) = poly[m - 1], poly[m]
        if (x1 - x0) * (v - y0) - (y1 - y0) * (u - x0) < 0:
            return False
    return True


def strict_pairs(parts):
    """(uncovered area, part, part, plane, plane, normal) for every pair with any uncovered spot."""
    groups = {}
    for p in parts:
        for s, j, n, pts in z.faces(p):
            groups.setdefault(tuple(round(c, 2) + 0.0 for c in n), []).append((z._dot(n, pts[0]), n, pts, p))
    solid = [p for p in parts if p["alpha"] == 0]
    out = []
    for fs in groups.values():
        fs.sort(key=lambda f: f[0])
        for i, (d1, n1, pts1, p1) in enumerate(fs):
            k = i + 1
            while k < len(fs) and fs[k][0] - d1 < z.NEAR:
                d2, n2, pts2, p2 = fs[k]
                k += 1
                if p2 is p1 or z._dot(n1, n2) < z.COS_EPS or z._looks_same(p1, p2):
                    continue
                if n1[1] < -0.9 and -max(d1, d2) <= z.GROUND:
                    continue
                u, v = z._basis(n1)
                a = z._ccw([(z._dot(q, u), z._dot(q, v)) for q in pts1])
                b = z._ccw([(z._dot(q, u), z._dot(q, v)) for q in pts2])
                inter = z._clip(a, b)
                if len(inter) < 3 or z._area(inter) < z.MIN_AREA:
                    continue
                xs, ys = [x for x, _ in inter], [y for _, y in inter]
                shown = max(p1.get("tier", 0), p2.get("tier", 0))
                hit = seen = 0
                for ii in range(GRID):
                    for jj in range(GRID):
                        cu = min(xs) + (max(xs) - min(xs)) * (ii + 0.5) / GRID
                        cv = min(ys) + (max(ys) - min(ys)) * (jj + 0.5) / GRID
                        if not _in_poly(inter, cu, cv):
                            continue
                        seen += 1
                        c = z._add(z._add((n1[0] * d2, n1[1] * d2, n1[2] * d2), u, cu), v, cv)
                        q = z._add(c, n1, z.LIFT + 0.01)
                        if not any(o is not p1 and o is not p2 and o.get("tier", 0) <= shown and z._inside(o, q)
                                   for o in solid):
                            hit += 1
                if hit and seen:
                    out.append((z._area(inter) * hit / seen, p1, p2, d1, d2, n1))
    return sorted(out, key=lambda o: -o[0])


def main():
    only = sys.argv[1] if len(sys.argv) > 1 else ""
    flagged = 0
    for path in sorted(glob.glob(os.path.join(z.RBX, "*.model.json"))):
        if only and only not in os.path.basename(path):
            continue
        parts = []
        z._walk(json.load(open(path)), parts)
        found = strict_pairs(parts)
        if not found:
            continue
        flagged += 1
        print(os.path.basename(path), len(found), round(sum(f[0] for f in found), 3))
        if only:
            for area, p1, p2, d1, d2, n in found[:40]:
                print("  ", round(area, 3), z._short(p1), "|", z._short(p2), round(d1, 3), round(d2, 3),
                      [round(c, 2) + 0.0 for c in n])
    print("models", flagged)


if __name__ == "__main__":
    main()
