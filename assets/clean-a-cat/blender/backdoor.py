"""The back door as a locked expansion (issue #1041): a friendly building site, and the same door unlocked.

Derek, 2026-11-27: "something at the backdoor if thats an expansion you have to get for some sort of upgrade maybe
its blocked off with caution tape and some construction materials etc ... when they go to it be unlocked". Two looks,
both at the plot's SpotGardenDoor (the middle of the back door's opening on the floor, front -Y in Blender, -Z in
Roblox, into the spa room, the yard behind), so they fit the small and the big plot:

  CleanACat_Area_BackDoorLocked  a closed mint door in the butter frame (the VIP and Garden doors' frame), two
                                 strips of yellow caution tape with ink stripes crossed over it, knotted at the
                                 frame, a warning sign where they cross, a sawhorse with an orange and cream board,
                                 three planks leant on the door, three paint pots (one up on the sawhorse), a
                                 warning lamp and an orange cone. No pink anywhere (Derek, #1063). An
                                 invisible `_Barrier` (solid, CanQuery off) keeps players
                                 out of the props; the door itself is solid. Attachment `PromptAnchor` in front of
                                 the sawhorse at chest height, for the unlock prompt.
  CleanACat_Area_BackDoorOpen    the same frame, an open doorway with no leaf and no barrier (issue 3574, Derek
                                 2026-12-19: the leaf lay flat on the wall's yard side, which is the Cat Hotel's lobby
                                 now, and showed through its lining beside the entrance as "part of an old map").

Everything stays inside the door's own 6 studs plus the frame and 2.9 studs into the room, clear of the stray box on
the left and Sam's wash stand on the right in both plots. Nothing sharp and no black: the tape's stripes are the UI
ink on yellow. Props are `_Decor` (not solid), the frame and the door collide. What is behind the door is not here:
is the Cat Hotel (hotel.py, #1050).

  CleanACat_Area_BackDoorShut    the back door's frame with the door shut, nothing else: a plot nobody has gets
                                 it in its one back doorway (#3727, switch emptyWalls).

The back wall has ONE doorway, this one. `CleanACat_Area_VipDoorFill` and `CleanACat_Area_VipDoorFillWing`, the wall
pieces the game laid in the old VIP Room doorway (#1063, #2547), are gone since issue 3962: that doorway is wall in
the plot models themselves (plot.BACK_DOORS) and its paw picture is the plot's own (plot._wall_art).
"""

import math

from mathutils import Matrix, Vector

from common import Builder
from stations import _tris

DOOR_W, DOOR_H = 6.0, 9.0         # the back door's opening (plot.BACK_DOOR, plot.DOOR_H)
FRAME_T = 0.38                    # as garden.FRAME_T: solid, so the camera stops on it
SINK = 0.02
LEAF_T = 0.4                      # the door: thick enough to be solid
LOCKED, OPEN = "CleanACat_Area_BackDoorLocked", "CleanACat_Area_BackDoorOpen"
DOOR_C, PANEL, TAPE, STRIPE = "spa_mint", "spa_cream", "fur_golden", "fur_ink"
SIGNAL = "paw_neighbourhood"      # the building site orange: the board's stripes, the cone, the lamp
WOOD, WOOD2 = "wood_light", "caramel_wood"
POTS = ("pastel_butter", "spa_sky", "spa_mint")
CONE = SIGNAL
TAPE_Y = -0.92                    # just in front of the frame's face (-0.83)
YARD_TAPE_Y = 0.6                 # the same tape across the wall's yard face (+0.5), seen from outside (Derek, 2026-11-30)
_RZ = lambda deg: Matrix.Rotation(math.radians(deg), 3, "Z")      # noqa: E731
_RY = lambda rad: Matrix.Rotation(rad, 3, "Y")                     # noqa: E731
_STAND = Matrix.Rotation(math.pi / 2, 3, "X")


def _frame(b):
    """The butter frame round the opening on the wall's room face (garden._frame)."""
    w, h = DOOR_W, DOOR_H
    fy, fo = -0.6, (FRAME_T - 0.3) / 2
    # each post 0.06 into the opening (issue 2461): level with the jamb, its inner face fought the wall's where it is
    # sunk in; the plots' mint band ends 0.03 into the opening, so the post stands 0.03 in front of that too
    for sx in (1, -1):
        b.box_base((sx * (w / 2 + 0.22), fy - fo, -SINK), (0.56, FRAME_T, h + 0.3 + SINK), "pastel_butter",
                   bevel=False)
    b.box_base((0, fy - 0.01 - fo, h - 0.02), (w + 1.2, FRAME_T + 0.02, 0.62), "pastel_butter", bevel=False)


def _door(b, at, turn):
    """The door leaf from its hinge at `at` (its left edge seen from the room), `turn` degrees about the hinge (0:
    shut across the opening). Mint with two cream panels on each face, a round sky window and a butter knob."""
    lw, lh = DOOR_W - 0.08, DOOR_H - 0.05
    R = _RZ(turn)
    hx, hy = at

    def p(u, v, z):                     # u along the leaf from the hinge, v out of its room face (-Y when shut)
        q = R @ Vector((u, -v, 0.0))
        return (hx + q.x, hy + q.y, z)

    b.box_base(p(lw / 2, 0, 0), (lw, LEAF_T, lh), DOOR_C, rot=R)
    # the panels and the window go right through the leaf and show on both faces: one part each (issue 3913)
    for z0, ph in ((0.8, 3.0), (5.0, 3.0)):
        b.box_base(p(lw / 2, 0, z0), (lw - 1.4, LEAF_T + 0.1, ph), PANEL, bevel=False, rot=R)
    b.cyl(p(lw / 2, 0, 6.5), 0.62, LEAF_T + 0.16, "spa_sky", segments=14, bevel=False, rot=R @ _STAND)
    for side in (1, -1):
        b.sphere(p(lw - 0.55, side * (LEAF_T / 2 + 0.14), 4.3), 0.2, "pastel_butter", segments=8, rings=5)


def _tape(d, x0, z0, x1, z1, ty=TAPE_Y, k=1.0, face=-1, plain=False, covered=False):
    """One strip of caution tape from (x0, z0) to (x1, z1) across the door's front: yellow with slanted ink stripes
    inside the tape's own edges, and a yellow knot where each end is tied to the frame. No pink (#1063). `k` scales
    the tape's width, stripes and knots (the hotel's room locks use a narrower tape). `face` is the side the stripes
    and knots stand out to: -1 the room (-Y), +1 the yard (+Y), for the tape across the wall's outside face. `plain`
    (issue 3913: this door stands on six plots) draws the same tape in fewer parts: bolder stripes a little further
    apart, and a knot of one block. `covered`: something hangs over the tape's middle, so no stripe is drawn there."""
    dx, dz = x1 - x0, z1 - z0
    length = math.hypot(dx, dz)
    rot = _RY(-math.atan2(dz, dx))
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    w, lean, bar = 0.7 * k, 0.5, (0.36 if plain else 0.28) * k     # each stripe is one slanted block that stays inside the tape's edges
    d.box((cx, ty, cz), (length, 0.06, w), TAPE, bevel=False, rot=rot)
    n = int((length - 1.0 * k) / ((1.0 if plain else 0.78) * k))
    for i in range(n):
        if covered and 2 * i + 1 == n:
            continue
        t = (i + 0.5) / n - 0.5
        f = t * (length - 1.0 * k) / length
        d.box((cx + dx * f, ty + face * 0.035, cz + dz * f), (bar, 0.03, 0.62 * k), STRIPE, bevel=False,
              rot=rot @ _RY(-lean))
    for x, z in ((x0, z0), (x1, z1)):                                 # the knots on the frame
        d.box((x, ty + face * 0.03, z), (0.42 * k, 0.2, 0.86 * k), TAPE, rot=rot)
        if plain:
            continue
        d.box((x, ty + face * 0.05, z), (0.5 * k, 0.2, 0.3 * k), TAPE, rot=rot)


def _yard_tape(d):
    """The crossed tape again on the yard side of the wall, so the door reads as closed off from outside too: the
    unbuilt Cat Hotel's site is out there (Derek, 2026-11-30: "caution tape on the cat hotel area not done")."""
    _tape(d, -2.95, 7.6, 2.95, 1.8, YARD_TAPE_Y, face=1, plain=True)
    _tape(d, -2.95, 1.8, 2.95, 7.6, YARD_TAPE_Y + 0.09, face=1, plain=True)


def _sign(d, x, z, y):
    """A warning sign hung where the tapes cross: a yellow diamond with an ink rim and an ink exclamation mark."""
    turn = _RY(math.pi / 4)
    d.box((x, y + 0.03, z), (1.74, 0.06, 1.74), STRIPE, bevel=False, rot=turn)
    d.box((x, y - 0.02, z), (1.46, 0.08, 1.46), TAPE, bevel=False, rot=turn)
    d.box((x, y - 0.075, z + 0.16), (0.22, 0.04, 0.62), STRIPE, bevel=False)
    d.box((x, y - 0.075, z - 0.38), (0.22, 0.04, 0.22), STRIPE, bevel=False)


def _sawhorse(d, y):
    """Across the doorway: a beam on two pairs of splayed legs, a striped board in front."""
    top, half = 2.5, 2.2
    d.box((0, y, top), (2 * half + 0.4, 0.4, 0.34), WOOD)
    for sx in (1, -1):
        for sy in (1, -1):
            d.box((sx * (half - 0.35 + sy * 0.04), y + sy * 0.32, top / 2 - 0.01), (0.26, 0.26, top + 0.02), WOOD2,
                  bevel=False, rot=Matrix.Rotation(sy * 0.24, 3, "X") @ _RY(-sx * 0.08))
    board_z = 1.55
    d.box((0, y - 0.32, board_z), (2 * half, 0.12, 0.62), PANEL, bevel=False)
    k = 7
    for i in range(k):
        x = -half + (i + 0.5) * 2 * half / k
        d.box((x, y - 0.39, board_z), (0.3, 0.06, 0.56), SIGNAL, bevel=False, rot=_RY(-0.5))
    # a warning lamp on the beam's left end: a yellow box with an orange dome
    d.box_base((-half + 0.25, y, top + 0.165), (0.5, 0.36, 0.34), TAPE)
    d.sphere((-half + 0.25, y, top + 0.5), 0.26, SIGNAL, segments=8, rings=5)
    return top + 0.17


def _pot(d, x, y, z, swatch, k, plain=False):
    """A paint pot: a cream tin with a coloured band, a coloured lid with a drip down the side and a wire handle
    (`plain`: folded down on the lid, one part and not three; issue 3913)."""
    r, h = 0.36, 0.62
    d.cyl_base((x, y, z), r, h, "offwhite", segments=12)
    d.cyl_base((x, y, z + 0.18), r + 0.02, 0.24, swatch, segments=12, bevel=False)
    d.cyl_base((x, y, z + h - 0.01), r + 0.03, 0.08, swatch, segments=12, bevel=False)
    a = 0.6 + k
    d.box((x + r * math.cos(a) * 1.02, y + r * math.sin(a) * 1.02, z + h - 0.12), (0.12, 0.08, 0.28), swatch,
          bevel=False, rot=_RZ(math.degrees(a) + 90))                  # a drip over the rim
    if plain:
        d.box((x, y, z + h + 0.085), (2 * r - 0.04, 0.06, 0.05), "metal", bevel=False, rot=_RZ(20 * k))
        return
    d.box((x, y, z + h + 0.32), (2 * r - 0.04, 0.05, 0.05), "metal", bevel=False, rot=_RZ(20 * k))   # the handle
    for sx in (1, -1):
        d.box((x + sx * (r - 0.04) * math.cos(math.radians(20 * k)), y + sx * (r - 0.04) * math.sin(math.radians(20 * k)),
               z + h + 0.19), (0.07, 0.07, 0.3), "metal", bevel=False, rot=_RZ(20 * k))


def _planks(d):
    """Three planks leant on the door's right half."""
    face = -LEAF_T / 2 - 0.09                          # the door's room face, less half a plank
    for i, (x, foot, top) in enumerate(((1.0, -0.95, 5.6), (1.72, -1.05, 5.2), (2.38, -0.9, 4.8))):
        lean = math.atan2(face - foot, top)            # the top leans back onto the door
        d.box(((x, (foot + face) / 2, top / 2)), (0.62, 0.14, math.hypot(top, face - foot)),
              WOOD if i % 2 == 0 else WOOD2, rot=Matrix.Rotation(-lean, 3, "X"))


def _cone(d, x, y):
    d.box_base((x, y, -SINK), (0.9, 0.9, 0.14 + SINK), CONE)
    d.cyl_base((x, y, 0.1), 0.36, 1.3, CONE, segments=10, radius2=0.07, bevel=False)
    d.cyl_base((x, y, 0.62), 0.275, 0.26, "offwhite", segments=10, radius2=0.22, bevel=False)
    d.sphere((x, y, 1.44), 0.1, CONE, segments=6, rings=4)


def _barrier(name, mat):
    b = Builder()
    b.box_base((0.0, -1.45, -0.05), (5.5, 2.9, 12.0), "metal", bevel=False)
    ob = b.finalize(name + "_Barrier", mat, bevel=0)
    ob.hide_render = True
    return ob


def build_locked(mat):
    b, d = Builder(), Builder()
    _frame(b)
    _door(b, (-DOOR_W / 2 + 0.04, 0.0), 0)
    _tape(d, -2.95, 7.6, 2.95, 1.8, plain=True, covered=True)
    _tape(d, -2.95, 1.8, 2.95, 7.6, TAPE_Y - 0.09, plain=True, covered=True)       # in front of the first, so the crossing never flickers
    for tx, tz in ((-2.95, 1.8), (2.95, 7.6)):            # its ends wrapped back round the frame: its knots and the
        d.box((tx, TAPE_Y - 0.03, tz), (0.12, 0.34, 0.18), TAPE, bevel=False)   # sign on it hung 0.11 off it (2461)
    _sign(d, 0.0, 4.7, TAPE_Y - 0.175)                    # its back just into the front tape (it hung 0.04 off it)
    _yard_tape(d)
    beam = _sawhorse(d, -1.75)
    _planks(d)
    _pot(d, -1.95, -2.35, -SINK, POTS[0], 0, plain=True)
    _pot(d, -1.15, -2.55, -SINK + 0.002, POTS[1], 1, plain=True)
    _pot(d, 1.1, -1.75, beam - 0.01, POTS[2], 2, plain=True)
    _cone(d, 2.1, -2.35)
    return [_tris(b.finalize(LOCKED, mat)), _tris(d.finalize(LOCKED + "_Decor", mat)), _barrier(LOCKED, mat)]


def build_open(mat):
    b = Builder()
    _frame(b)
    # no leaf (issue 3574): swung flat against the wall's yard side it stood in the Cat Hotel's lobby wall
    return [_tris(b.finalize(OPEN, mat))]


def locked_rbx_extras():
    return {"attachments": [(LOCKED, "PromptAnchor", Matrix.Translation((0.0, -3.1, 3.0)))],
            "attributes": {"Expansion": "BackDoor", "Locked": {"Bool": True}}}


def open_rbx_extras():
    return {"attributes": {"Expansion": "BackDoor", "Locked": {"Bool": False}}}


SHUT = "CleanACat_Area_BackDoorShut"


def build_shut(mat):
    """CleanACat_Area_BackDoorShut (issue 3727): the back door's butter frame with its mint door shut, no tape or
    building things, for SpotGardenDoor on a plot nobody has. Derek, 2026-12-21: "empty spa's still have the 2 old
    entrance format at back of spa" and "only 1 goes to hotel so fill that gap properly". A plot nobody has draws no
    stations, so its back doorway stood open; the game lays this shut door in it (switch emptyWalls,
    StreetDressController). The old VIP doorway beside it is wall in the plot model itself (issue 3962)."""
    b = Builder()
    _frame(b)
    _door(b, (-DOOR_W / 2 + 0.04, 0.0), 0)
    return [_tris(b.finalize(SHUT, mat))]


def shut_rbx_extras():
    return {"attributes": {"Fills": "SpotGardenDoor"}}


ASSETS = {LOCKED: (build_locked, 3200), OPEN: (build_open, 800), SHUT: (build_shut, 1200)}
EXTRAS = {LOCKED: locked_rbx_extras, OPEN: open_rbx_extras, SHUT: shut_rbx_extras}
