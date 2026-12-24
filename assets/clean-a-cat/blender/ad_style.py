"""The 3D half of the STYLE ads (issue #4338): our cats in the game's own outfits and gold tub, in the store pictures'
light (store_art.py), so they sit beside the pictures the owner likes. Run through ad_round.py."""

import math
import random

import bpy  # noqa: F401
from mathutils import Matrix, Vector

import cats
import common
import outfits
import stations
import store_art as sa

STAR = ("Tux", ("TopHat", "HeartShades", "BowTie"))
MAKEOVER = ("Cotton", ("Crown", "HeartShades", "FairyWings", "BowTie"))

SHADES_K = 1.12                                         # dark glasses are drawn a little bigger than worn
HEAD_PIECES = ("_Head", "_Eye1", "_Eye2", "_EarL", "_EarR")


def _turn(objs, pivot, matrix):
    m = Matrix.Translation(pivot) @ matrix.to_4x4() @ Matrix.Translation(-pivot)
    for o in objs:
        o.matrix_world = m @ o.matrix_world


def _spin(yaw=0.0, nod=0.0, tilt=0.0):
    """yaw to the picture's right, nod down, tilt to the picture's right; degrees."""
    return (Matrix.Rotation(math.radians(yaw), 3, "Z") @ Matrix.Rotation(math.radians(nod), 3, "X")
            @ Matrix.Rotation(math.radians(tilt), 3, "Y"))


def dressed(name, mat, pieces=(), at=(0, 0, 0), k=1.0, yaw=0.0, head=(0, 0, 0)):
    """A sitting cat, wearing `pieces` where the game puts them (Spa/PetOutfit.luau, pets.py's Outfit points). `head`
    is (yaw, nod, tilt). Its tail is left off: these pictures stop at the chest."""
    spec = cats.spec_of(name)
    d, s = cats.dims(spec, "sit"), cats.scale_of(spec, "sit")
    objs = cats.build_cat(name, mat, body="sit")
    for o in [o for o in objs if "_Tail" in o.name]:
        objs.remove(o)
        sa._remove(o)
    neck, h = Vector(d["neck"]) * s, d["head"]
    spots = {"Head": neck + Vector((0, h["c"][1], h["top"])) * s, "Face": neck + Vector((0, h["fy"], h["fz"])) * s,
             "Chest": neck + Vector((0, -0.055, 0)) * s}
    chest_c, chest_s = d["chest"]
    if "HeartShades" in pieces:                           # solid lenses: no eyes showing over their tops
        for o in [o for o in objs if o.name.endswith(("_Eye1", "_Eye2"))]:
            objs.remove(o)
            sa._remove(o)
    spots["Back"] = Vector((0, chest_c[1] + chest_s[1] / 2, chest_c[2] + chest_s[2] * 0.2)) * s
    # a pet's neck leans forward, this cat's stands: the band goes up inside the head and the bow sits on the chest
    spots["Neck"] = Vector((0, (chest_c[1] - chest_s[1] / 2 + 0.04) * s, neck.z + 0.17 * s))
    top = [o for o in objs if o.name.endswith(HEAD_PIECES) or "_Prop" in o.name and "_Prop2" not in o.name]
    if any(outfits.OUTFITS[p][1] == "Head" for p in pieces):          # a hat takes the cat's own head piece off
        for o in [o for o in top if "_Prop" in o.name]:
            top.remove(o)
            objs.remove(o)
            sa._remove(o)
    for p in pieces:
        wear = outfits.OUTFITS[p][1]
        for o in outfits.build_outfit(p, mat):
            sink = Vector((0, 0, 0.012)) if wear == "Head" else Vector()
            grow = s * (SHADES_K if wear == "Face" else 1.0)
            o.matrix_world = Matrix.Translation(spots[wear] - sink) @ Matrix.Scale(grow, 4) @ o.matrix_world
            objs.append(o)
            if wear in ("Head", "Face"):
                top.append(o)
    bpy.context.view_layer.update()
    _turn(top, neck, _spin(*head))
    bpy.context.view_layer.update()
    sa._move(objs, at, k, yaw)
    return sa._fresh(objs)


def face_box(objs, wide, above):
    """A frame `wide` studs across round the cat's head, its top `above` studs over everything the cat wears."""
    hi = common.bounds(objs)[1]
    head = [o for o in objs if o.name.endswith("_Head")]
    lo_h, hi_h = common.bounds(head)
    cx = (lo_h.x + hi_h.x) / 2
    return (Vector((cx - wide / 2, lo_h.y, hi.z + above - wide * 9 / 16)),
            Vector((cx + wide / 2, lo_h.y + 0.1, hi.z + above)))


def star(mat, out, res, samples=32):
    """One cat dressed up as the star of the show, its head tipped."""
    o = dressed(STAR[0], mat, STAR[1], head=(6, -4, -11), yaw=8)
    return sa.render(o, face_box(o, 2.75, 0.06), out, res, az=0, el=4, margin=1.0, lens=70, samples=samples)


def makeover(after, mat, out, res, samples=32):
    """A cat in a tub, from one camera both times: plain in the tin tub, or dressed up in the gold one full of foam."""
    tub = sa._fresh(stations.build_tub(mat, look="Gold" if after else "Tin"))
    for o in [o for o in tub if any(w in o.name for w in ("_Stream", "_Bubbles", "_Foam"))]:
        tub.remove(o)
        sa._remove(o)
    cat = dressed(MAKEOVER[0], mat, MAKEOVER[1] if after else (), at=(0, 0.1, -1.35), k=4.4, head=(0, -4, 0))
    if after:
        fm, rnd = sa.Builder(), random.Random(5)
        for _ in range(60):
            a = rnd.uniform(0, 2 * math.pi)
            x, y = 2.45 * math.cos(a) * rnd.uniform(0.75, 1), 1.75 * math.sin(a) * rnd.uniform(0.85, 1)
            if y > 0.3 and abs(x) < 1.7:
                continue
            stations.foam_bubble(fm, x, y, 2.15 + rnd.uniform(-0.1, 0.3), rnd.uniform(0.25, 0.48),
                                 "foam" if rnd.random() < 0.8 else "bubble")
        for _ in range(26):                                 # heaped up in front of the cat's chest
            stations.foam_bubble(fm, rnd.uniform(-1.6, 1.9), rnd.uniform(-1.75, -1.5), 2.2 + rnd.uniform(-0.1, 0.35),
                                 rnd.uniform(0.26, 0.42), "foam" if rnd.random() < 0.8 else "bubble")
        for x, y, z, r in ((1.1, -2.1, 2.2, 0.42), (1.6, -2.1, 2.0, 0.34), (0.75, -2.15, 1.95, 0.3), (1.2, -2.3, 1.6, 0.24)):
            stations.foam_bubble(fm, x, y, z, r, "foam")
        tub += sa._fresh([common.shade_smooth(fm.finalize("Foam", mat, bevel=0))])
    top, tall = 7.6, 6.3
    wide = tall * res[0] / res[1]
    box = (Vector((-wide / 2, -2.3, top - tall)), Vector((wide / 2, -2.2, top)))
    return sa.render(tub + cat, box, out, res, az=0, el=7, margin=1.0, lens=60, samples=samples)
