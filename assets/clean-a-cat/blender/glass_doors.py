"""The spa front's glass doors (issue 2775; Derek, 2026-12-10: "glass doors that open and close smoothly with good
animations at the front of spa").

`CleanACat_Prop_GlassDoors` fills the plot's open entrance (plot.ENTRANCE, 8 studs wide and plot.DOOR_H high) the way
a shop's automatic doors do: a mint track under the opening's head, a metal sill on the floor, a fixed glass side
panel at each jamb on the street side of the wall's middle, and two sliding leaves on the room side that meet in the
middle. It is built in the plot's own frame, and the entrance is the same on all three plots, so one model stands at
the plot's pivot on each of them (as CleanACat_Prop_ClosedSpa does). Nothing in it collides (a Prop): the game never
shuts a player out.

  CleanACat_Prop_GlassDoors          the main object: the sill, the track and the two side panels
    ..._LeafL, ..._LeafR             a Model each, pivot at the leaf's foot where it stands shut. Attribute `SlideX`
                                     is how far it slides to stand open, along the model's own X in Roblox (a leaf
                                     goes behind its side panel and on into the wall, out of sight)

Motion-FX's Effects/GlassDoors.luau (issue 2776, switch glassDoors) places it and slides the leaves. No two faces
share a plane: each layer has its own depth, feet stand 0.02 in the sill and heads 0.02 in the track.
"""

import math

from mathutils import Matrix

import gates
import plot
from common import Builder
from stations import _tris

NAME = "CleanACat_Prop_GlassDoors"
F = plot.FLOOR
X0, X1 = plot.ENTRANCE
CX = (X0 + X1) / 2
YW = plot.ROOM_Y[0] - plot.WALL_T / 2      # the middle of the front wall's thickness
H = plot.DOOR_H

FRAME, GLASS, TRACK, SILL, BAND, PAW = "spa_cream", "glass", "spa_mint", "metal", "foam", "spa_bubblegum"
SIDE_W = 1.3                    # a fixed side panel, from the jamb
SLIDE = 2.7                     # how far a leaf slides: SIDE_W behind its side panel and the rest into the wall
INTO_WALL = 0.03                # the sill, the track and the side panels reach this far into the jambs
SILL_TOP = 0.05                 # above the floor
TRACK_Z = (H - 0.55, H + 0.03)  # the track, its top just inside the wall over the opening
FOOT, HEAD = SILL_TOP - 0.02, TRACK_Z[0] + 0.02     # a panel's foot in the sill and its head in the track
Y_SIDE, Y_LEAF = YW - 0.14, YW + 0.14   # the side panels toward the street, the leaves toward the room
FRAME_T, GLASS_T, BAND_T, PAW_T = 0.16, 0.06, 0.12, 0.2
STILE, KICK, TOP_RAIL = 0.2, 0.5, 0.2
BAND_Z, BAND_H = 4.05, 0.5      # the frosted band at a walker's eye height, so the glass is seen
MEET = 0.01                     # each leaf stops this short of the middle


def _span(b, x0, x1, y, t, z0, z1, swatch):
    """A block from x0 to x1 and z0 to z1 (above the floor), t deep about y."""
    b.box(((x0 + x1) / 2, y, F + (z0 + z1) / 2), (x1 - x0, t, z1 - z0), swatch, bevel=False)


def _panel(b, x0, x1, y, paw=False):
    """A glazed panel from x0 to x1: two stiles, a tall kick rail, a top rail, the glass let 0.03 into each and a
    frosted band across it, with a paw print on the band of a leaf."""
    _span(b, x0, x0 + STILE, y, FRAME_T, FOOT, HEAD, FRAME)
    _span(b, x1 - STILE, x1, y, FRAME_T, FOOT, HEAD, FRAME)
    _span(b, x0 + STILE - 0.02, x1 - STILE + 0.02, y, FRAME_T - 0.04, FOOT + 0.01, FOOT + KICK, FRAME)
    _span(b, x0 + STILE - 0.02, x1 - STILE + 0.02, y, FRAME_T - 0.04, HEAD - TOP_RAIL, HEAD - 0.01, FRAME)
    _span(b, x0 + STILE - 0.03, x1 - STILE + 0.03, y, GLASS_T, FOOT + KICK - 0.03, HEAD - TOP_RAIL + 0.03, GLASS)
    _span(b, x0 + STILE - 0.01, x1 - STILE + 0.01, y, BAND_T, BAND_Z, BAND_Z + BAND_H, BAND)
    if paw:
        cx, z = (x0 + x1) / 2, BAND_Z + 0.07
        _span(b, cx - 0.16, cx + 0.16, y, PAW_T, z, z + 0.2, PAW)                 # the pad
        for i, dx in enumerate((-0.17, 0.0, 0.17)):                               # three toes, the middle one higher
            up = 0.04 if i == 1 else 0.0
            _span(b, cx + dx - 0.055, cx + dx + 0.055, y, PAW_T - 0.02 * (i % 2), z + 0.24 + up, z + 0.35 + up, PAW)


def leaf_span(side):
    """The x span of leaf `side` (-1 left, 1 right) where it stands shut."""
    a, c = X0 + SIDE_W - 0.02, CX - MEET                # its outer stile 0.02 behind the side panel's inner one
    return (a, c) if side < 0 else (2 * CX - c, 2 * CX - a)


def _leaf(side, mat):
    a, c = leaf_span(side)
    mid = (a + c) / 2
    b = Builder()
    _panel(b, a - mid, c - mid, 0.0, paw=True)          # drawn about its foot's middle, the object's origin
    name = NAME + ("_LeafL" if side < 0 else "_LeafR")
    ob = b.finalize(name, mat, bevel=0, location=(mid, Y_LEAF, 0.0))
    return _tris(ob)


def build_glass_doors(mat):
    b = Builder()
    a, c = X0 - INTO_WALL, X1 + INTO_WALL
    _span(b, a, c, YW, 0.9, -0.03, SILL_TOP, SILL)                               # the sill, sunk in the floor
    _span(b, a, c, YW, 0.9, TRACK_Z[0], TRACK_Z[1], TRACK)                       # the track the leaves hang in
    _span(b, X0 + 0.2, X1 - 0.2, YW, 0.96, TRACK_Z[0] + 0.14, TRACK_Z[0] + 0.3, FRAME)   # its cream stripe, both faces
    _panel(b, a + 0.01, X0 + SIDE_W, Y_SIDE)         # 0.01 short of the sill's and the track's ends
    _panel(b, X1 - SIDE_W, c - 0.01, Y_SIDE)
    return [_tris(b.finalize(NAME, mat, bevel=0)), _leaf(-1, mat), _leaf(1, mat)]


def rbx_extras():
    # Blender x is Roblox -x: the left leaf (toward -x here) slides toward the model's +X in Roblox
    return {"attributes": {"GlassDoors": {"Bool": True}, "Slide": {"Float64": SLIDE}},
            "model_attributes": {"_LeafL": {"SlideX": {"Float64": SLIDE}},
                                 "_LeafR": {"SlideX": {"Float64": -SLIDE}}}}


# -- the Empty sign of a spa nobody has (issue 3317) ---------------------------------------------------------------
# The owner, 2026-12-16, of the waiting signpost and the cat on a mat in front of every empty spa: "no need to show
# this same thing on everystore just maybe have the doors closed with a empty sign". A spa nobody has gets these same
# glass doors, shut and still, and `CleanACat_Prop_EmptySign` hung on them the way a shop hangs its sign: a gold knob
# on the glass where the leaves meet, a cord down to each top corner, and a small cream plate in a sky frame. The
# plate's face is the part `Screen` (front, -Z in Roblox: the street) for a SurfaceGui with the word. Built in the
# plot's own frame like the doors, so it stands at the plot's pivot. Each layer has its own depth, 0.035 apart, the
# knob and the plate's back reach into the leaves' middle stiles and the cords' ends into the knob and the frame.
SIGN = "CleanACat_Prop_EmptySign"
SIGN_W, SIGN_H = 3.0, 1.5       # the plate
SIGN_Z = 5.0                    # its bottom above the floor, clear of the frosted band and its paws
KNOB_Z = 7.2                    # the knob's middle
SIGN_EDGE = 0.13                # the sky frame showing round the cream face
SCREEN_W, SCREEN_H = 2.4, 0.9


def build_empty_sign(mat):
    stand = Matrix.Rotation(math.radians(90), 3, "X")
    front = Y_LEAF - FRAME_T / 2                       # the street face of the leaves' stiles
    top = SIGN_Z + SIGN_H
    b = Builder()
    b.cyl((CX, front - 0.02, F + KNOB_Z), 0.17, 0.1, "gold_mid", segments=10, bevel=False, rot=stand)   # 0.03 in the stiles
    drop, reach = KNOB_Z - top, SIGN_W / 2 - 0.25      # a cord from the knob to a spot near each top corner
    tip = math.atan2(drop, reach)
    for side in (-1, 1):
        b.box((CX + side * reach / 2, front - 0.03, F + top + drop / 2), (math.hypot(drop, reach) + 0.16, 0.02, 0.05),
              "caramel_wood", bevel=False, rot=(side * tip, "Y"))
    b.box_base((CX, front - 0.055, F + SIGN_Z), (SIGN_W, 0.14, SIGN_H), "spa_sky", bevel=False)        # 0.015 in the stiles
    b.box_base((CX, front - 0.1, F + SIGN_Z + SIGN_EDGE), (SIGN_W - 2 * SIGN_EDGE, 0.12, SIGN_H - 2 * SIGN_EDGE),
               "spa_cream", bevel=False)
    main = _tris(b.finalize(SIGN, mat, bevel=0))
    s = Builder()
    s.box((CX, front - 0.17, F + SIGN_Z + SIGN_H / 2), (SCREEN_W, 0.04, SCREEN_H), "offwhite", bevel=False)
    return [main, s.finalize(SIGN + "_Screen", mat, bevel=0)]


def sign_rbx_extras():
    return {"attributes": {"EmptySign": {"Bool": True}}}


gates.SUPPORTS[SIGN] = build_glass_doors               # the doors it hangs on, in the scene for the qa


ASSETS = {NAME: (build_glass_doors, 900), SIGN: (build_empty_sign, 200)}
EXTRAS = {NAME: rbx_extras, SIGN: sign_rbx_extras}
