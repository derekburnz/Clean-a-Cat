"""The lather coat (#2075): a soft white coat of soap on the sitting dirty cat, the tub cat, hidden until the wash.

Derek, 2026-12-08: "I don't like how foaming cat just looks like bubbles of foam forming ontop of the cat and its
face". Design-Agent's rules: the lather lies on the fur like a fluffy sweater, follows the cat's shape and moves with
it, and grows out from where the soap bar rubs until the body is covered. The face, eyes, nose and inner ears stay
clear; the head gets a thin cap on top and the tail tip a small tuft. Motion-FX fades it in by area and rinses it off;
the drifting bubbles are its particles, not parts here.

Every CleanACat_Cat_<Name>_Dirty_Sit carries:

  _Lather01 .. _Lather12   one area of the coat each, its own child Model pivoted at its middle: a slice of one of
                           the cat's own blocks a little bigger than the block (like the mud, dirt.py, but standing
                           further out, so it covers mud, stripes and patches alike), in the foam white, with a
                           soft round sud on its top. Areas on the head, the tail or a front leg are nested
                           in that piece's Model, so they move with it; the rest sit on the Body.
      attribute LatherArea   the area's name (AREAS below)
      attribute LatherOrder  1 to 12, the order the coat grows in from the back, where the bar first rubs, round to
                             the chest, the legs, the cap and the tuft. The game may use its own order.
  root attribute LatherCount = 12

They ship see-through like the fluff (rbx_export.SHOWN_LATER: Transparency 1, CanQuery off, no shadow) and are left
out of every picture (hide_render). The coat is the cat's own shape, so it fits all four dirt levels: by the time the
lather goes on, the scrub has taken the mud away.
"""

import bpy
from mathutils import Vector

import dirt
from common import Builder

SWATCH = "foam"
PROUD = 0.075             # studs before the cat's scale: the coat stands this far off the fur (mud: 0.02 to 0.036)
SUD_R = 0.08              # a sud's radius before the cat's scale
CUT_SHIFT = -0.0043       # where a side is cut inside a block: off the mud pixel grid the other way from the mud's
FLOOR_INSET = 0.034       # an underside that would reach the floor stops this far up inside the block (mud: 0.02 up)
# (name, cat piece, block (dirt._block), fractions x0 x1 y0 y1 z0 z1 of the block). Blocks on the sitting body:
# the Body's 0 is the haunches, 1 the chest; the Head's 0 its head block; a front leg's 0 the leg above the paw; the
# Tail's -1 its tip. The cat's left is +X, its front -Y. The cap starts a mud pixel behind the face, so its front side
# lies inside the head and nothing touches the face's drawing; it covers the head's top quarter, under the ears' tips.
AREAS = [
    ("BackL", "Body", 1, (0.5, 1.0, 0.5, 1.0, 0.0, 1.0)),
    ("BackR", "Body", 1, (0.0, 0.5, 0.5, 1.0, 0.0, 1.0)),
    ("RumpL", "Body", 0, (0.5, 1.0, 0.5, 1.0, 0.0, 1.0)),
    ("RumpR", "Body", 0, (0.0, 0.5, 0.5, 1.0, 0.0, 1.0)),
    ("HaunchL", "Body", 0, (0.5, 1.0, 0.0, 0.5, 0.0, 1.0)),
    ("HaunchR", "Body", 0, (0.0, 0.5, 0.0, 0.5, 0.0, 1.0)),
    ("ChestL", "Body", 1, (0.5, 1.0, 0.0, 0.5, 0.0, 1.0)),
    ("ChestR", "Body", 1, (0.0, 0.5, 0.0, 0.5, 0.0, 1.0)),
    ("LegL", "LegF1", 0, (0.0, 1.0, 0.0, 1.0, 0.0, 1.0)),
    ("LegR", "LegF2", 0, (0.0, 1.0, 0.0, 1.0, 0.0, 1.0)),
    ("Cap", "Head", 0, (0.0, 1.0, 0.125, 1.0, 0.75, 1.0)),
    ("Tuft", "Tail", -1, (0.0, 1.0, 0.4, 1.0, 0.0, 1.0)),
]
COUNT = len(AREAS)


def _suds(b, c, R, s, sides, at, k, i):
    """A soft round sud on the area's top (or its biggest outer side when it has no top), off the face's middle by
    a different amount on each area, sunk to show a low dome."""
    tops = [f for f in sides if f == (2, 1)]
    walls = sorted((f for f in sides if f[0] != 2), key=lambda f: -s[[a for a in range(3) if a != f[0]][0]])
    picks = (tops or walls)[:1]
    r = SUD_R * k
    for j, (a, sign) in enumerate(picks):
        u, v = [x for x in range(3) if x != a]
        off = [0.0, 0.0, 0.0]
        off[a] = sign * (s[a] / 2 - 0.45 * r)
        off[u] = s[u] * (0.18 if (i + j) % 2 else -0.14)
        off[v] = s[v] * (0.12 if (i + 2 * j) % 3 else -0.16)
        b.sphere(tuple(c + R @ Vector(off) - at), r, SWATCH, segments=6, rings=4)


NUDGE = 0.0045            # studs: an area that would lie in the plane of a face under it stands this much further out
TRIES = 14                 # 8 until #3128: the filthy coat's cakes and clumps take more planes on a level 4 cat
DEBUG = False


def _faces(ob):
    """(normal, plane offset, low corner, high corner) of every face of ob as drawn (modifiers on), in asset space."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = ev.to_mesh()
    M, N = ob.matrix_world, ob.matrix_world.to_3x3().inverted().transposed()
    out = []
    for p in me.polygons:
        n = (N @ p.normal).normalized()
        pts = [M @ me.vertices[i].co for i in p.vertices]
        out.append((n, n.dot(pts[0]), Vector([min(q[a] for q in pts) for a in range(3)]),
                    Vector([max(q[a] for q in pts) for a in range(3)])))
    ev.to_mesh_clear()
    return out


def _clash(mine, theirs):
    """True when a face of mine lies in the plane of one of theirs, facing the same way, and they overlap: the
    flicker the blender-asset-qa gate fails."""
    for n1, d1, lo1, hi1 in mine:
        for n2, d2, lo2, hi2 in theirs:
            if n1.dot(n2) < 0.9995 or abs(d1 - d2) > 0.0013:
                continue
            if all(abs(n1[a]) > 0.9 or min(hi1[a], hi2[a]) - max(lo1[a], lo2[a]) > 0.001 for a in range(3)):
                if DEBUG:
                    print("clash", [round(x, 3) for x in n1], round(d1, 4), round(d2, 4), lo1, hi1, lo2, hi2)
                return True
    return False


def build(objs, others, base, k, eyes, mat):
    """The lather areas for a built sitting cat: [(object, the cat piece it rides)]. `objs` are the cat's own pieces,
    `others` everything already on the model (the cat, its mud, tangles, fluff and claws): an area that would lie in
    the plane of one of their faces is built again a little further out."""
    pieces = {dirt._piece(o, base): o for o in objs}
    theirs = [f for o in others for f in _faces(o)]
    out = []
    keep = dirt.MUD_PROUD, dirt.BOXES[0], dirt.CUT_SHIFT, dirt.FLOOR_INSET
    # the coat's own numbers for dirt's shell: further out, and its cut sides and undersides off the mud's planes
    dirt.MUD_PROUD, dirt.BOXES[0], dirt.CUT_SHIFT, dirt.FLOOR_INSET = PROUD, 0, CUT_SHIFT, FLOOR_INSET
    try:
        for i, (area, piece, which, frac) in enumerate(AREAS):
            ob = pieces[piece]
            block = dirt._block(ob, which, k)
            span, n = dirt._cells(block, frac, k)
            for t in range(TRIES):
                dirt.MUD_PROUD = PROUD + NUDGE * t
                dirt.FLOOR_INSET = FLOOR_INSET + NUDGE * t
                dirt.CUT_SHIFT = CUT_SHIFT + (0.0029 if t % 2 else -0.0029) * ((t + 1) // 2)    # its inner sides too
                dirt.BOXES[0] = i
                shell = dirt._shell(ob, block, span, n, k, eyes, piece == "Head")
                if shell is None:
                    raise RuntimeError(f"{base}: lather area {area} does not fit")
                o = _area(shell, k, i, mat, f"{base}_Lather{i + 1:02d}")
                if not _clash(_faces(o), theirs):
                    break
                bpy.data.objects.remove(o)
            else:
                raise RuntimeError(f"{base}: lather area {area} lies in the plane of a face at every try")
            o.hide_render = True                       # never in a picture: the cats arrive without it
            theirs += _faces(o)
            out.append((o, piece))
    finally:
        dirt.MUD_PROUD, dirt.BOXES[0], dirt.CUT_SHIFT, dirt.FLOOR_INSET = keep
    return out


def _area(shell, k, i, mat, name):
    c, R, s, sides = shell
    at = c.copy()
    b = Builder()
    verts = b.box((0.0, 0.0, 0.0), tuple(s), SWATCH, bevel=False, rot=R)
    for e in {e for v in verts for e in v.link_edges}:     # soft where it wraps an edge of the block
        p = R.transposed() @ ((e.verts[0].co + e.verts[1].co) / 2)
        on = [(a, 1 if p[a] > 0 else -1) for a in range(3) if abs(p[a]) > s[a] / 4]
        e[b.bev] = 1 if len(on) == 2 and all(f in sides for f in on) else 0
    _suds(b, c, R, s, sides, at, k, i)
    ob = b.finalize(name, mat, location=tuple(at))
    bpy.context.view_layer.update()
    return ob


def model_attributes():
    """{child Model suffix: its attributes} for every lather area."""
    return {f"_Lather{i + 1:02d}": {"LatherArea": area, "LatherOrder": i + 1} for i, (area, *_r) in enumerate(AREAS)}


