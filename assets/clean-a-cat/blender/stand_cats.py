"""The cats who keep a stand (issue 2323): a real cat, not a stack of blocks, behind every town counter.

Derek on 2026-12-08: "lots of poor quality designs for cats at stands, just floating up blocks ... follow my good
models". Until now each keeper was drawn inside its stand's own generator as a tall box with a box head, two
pyramids for ears and slit eyes, no legs, arms or tail, and paws lying on the counter with nothing joining them to
the body (and on the event booth a Santa hat hanging in the air over the head). From behind it read as a coloured
pillar.

A keeper is now the game's own cat, the one the hired helpers and the builder kitten are made of (cats.py body S,
standing, with arms: the same head, eyes, ears, muzzle, chest, legs and tail as the wash cats), built the way
Derek's Catch a Cat Cafe stands its working cats at their stations (Cat Cafe cats.py body S, its role outfit on the
chest). It stands on a step behind the counter, so its shoulders clear the counter top and nothing floats:
the feet are on the step and the step is on the ground. One arm waves to players, the other hangs at its side
behind the counter. Its pieces stay jointed like any cat's (`<Stand>_Keeper_Head`, `_Tail`, `_LegF1` ...), so
Motion-FX can blink, twitch and wave it later by name.

  keeper(mat, base, spec, x, back, top, wave=1, step=STEP)
      the keeper's objects for a stand: `base` is the asset name plus "_Keeper", `spec` a cats.py coat spec (its
      `scale` sets the size), `x` the keeper's middle across the stand, `back` the y of the back edge of the
      counter's top (the keeper's chest stands just behind it), `top` the counter top's height. `wave` 1 waves the
      cat's left arm (LegF1, Blender +X), -1 its right. `step` is the step's (body, top board) swatches, or None
      for a stand that builds what the keeper stands on itself (the feedback stand's parcels): then `top` is still
      the counter height the step would serve, so pass top_for(spec, feet) for a cat whose feet are `feet` high.
      Returns (objects, head_top), head_top the Blender point on the top of the head, where a hat goes.
  step_for(spec, top)
      how high the keeper's step is for a counter `top` high: its shoulders a little over the counter.
"""

import math

import bpy
from mathutils import Matrix, Vector

import cats
import common
from common import Builder

SHOULDER_OVER = 0.45       # how far the shoulders stand over the counter top: the smock and the waving arm show
GAP = 0.12                 # between the back of the counter's top and the keeper's chest (its smock pocket stands out)
WAVE = 125.0               # degrees the waving arm is raised out to the side from hanging straight down
WAVE_FWD = 20.0            # and turned a little to the front, so the paw faces the players
TAIL_UP = 70.0             # degrees the tail is turned up about its root, so it rises behind the keeper instead of
                           # reaching back into a stand's back wall (the event booth's is under 2 studs behind it)
STEP = ("caramel_wood", "dark_wood")   # the step's body and its top board, unless a stand gives its own


def _turn_mesh(ob, R):
    """Turn an object's mesh and primitive log by R about its own origin, leaving its transform alone."""
    ob.data.transform(R)
    common.PRIMS[ob.data.name] = [(k, R @ m, sw, extra) for k, m, sw, extra in common.PRIMS.get(ob.data.name, [])]


def _k(spec):
    return cats.scale_of(spec, "work")


def step_for(spec, top):
    """The step's height under the keeper's feet for a counter `top` high."""
    return round(top + SHOULDER_OVER - cats.S_SHOULDER[2] * _k(spec), 3)


def top_for(spec, feet):
    """step_for the other way round: the counter top whose step is `feet` high."""
    return feet - SHOULDER_OVER + cats.S_SHOULDER[2] * _k(spec)


def _step(mat, name, x, y, h, w, d, colours):
    """A sturdy wooden step from the ground up to the keeper's feet, a darker board on top."""
    wood, board = colours
    b = Builder()
    b.box_base((x, y, 0.0), (w, d, h - 0.08), wood, bevel=False)
    b.box_base((x, y, h - 0.08), (w + 0.08, d + 0.08, 0.08), board, bevel=False)
    for sx in (1, -1):                                                    # two slats on the front, like a crate
        b.box((x + sx * w * 0.22, y - d / 2 - 0.015, (h - 0.08) / 2), (w * 0.3, 0.03, (h - 0.08) * 0.8),
              board, bevel=False)
    return b.finalize(name, mat, bevel=0)


def keeper(mat, base, spec, x, back, top, wave=1, step=STEP):
    k = _k(spec)
    h = step_for(spec, top)
    (_cx, cy, _cz), (_sx, sy, _sz) = cats.B_CHEST_C, cats.B_CHEST_S
    y = back + GAP + (sy / 2 - cy) * k                    # the chest's front just behind the counter top's back
    objs = cats.build_cat(base.replace("CleanACat_", ""), mat, spec=spec, base=base, body="work", held=False)
    at = Matrix.Translation((x, y, h))
    bpy.context.view_layer.update()                       # each piece's matrix_world from the location build_cat set
    arm = "_LegF1" if wave > 0 else "_LegF2"
    side = 1 if wave > 0 else -1
    raise_ = Matrix.Rotation(math.radians(-side * WAVE), 4, "Y") @ Matrix.Rotation(math.radians(-WAVE_FWD), 4, "X")
    for o in objs:
        if o.name.endswith(arm):                          # the arm turns about its shoulder, which is its origin;
            _turn_mesh(o, raise_)                         # the turn goes in its mesh so its transform stays clean
        elif o.name.endswith("_Tail"):
            _turn_mesh(o, Matrix.Rotation(math.radians(TAIL_UP), 4, "X"))
        o.matrix_world = at @ o.matrix_world
    paw_w = cats.dims(spec, "work")["leg_w"] + 0.03
    foot_x = cats.S_LEG_XY["LegB1"][0] * k
    under = [] if step is None else [_step(mat, base + "_Step", x, y + cats.S_LEG_XY["LegB1"][1] * k,
                                           h, 2 * foot_x + paw_w * k + 0.3, max(sy * k, 0.7), step)]
    j = cats.joints(spec, "work")
    hd = cats.dims(spec, "work")["head"]
    head_top = Vector((x, y, h)) + Vector(j["Head"]) + Vector((0.0, hd["c"][1], hd["top"])) * k
    return under + objs, head_top
