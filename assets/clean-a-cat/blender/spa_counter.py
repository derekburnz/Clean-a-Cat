"""The walk-in spa's counter against the side wall (issue 2579, switch `counterWall`).

Derek on dev, 2026-12-09: "mismatching counter top colors and stuff also and also looks like gaps in it when it
doesn't go all the way to wall maybe make the check in side start in the very side against wall and make it not
multicolor make it expand into spa". Before, the plot's own counter (plot.py `_Counter`, `_CounterPlace1..6`) had
its check-in place at the door end and its places running to the left wall, so a spa with three places had open
floor between the counter and the wall; and the Counter line's tier builds (builds.py, 20.8 long, made for the big
plot's window) covered only the middle of it and only the wash side, so wood met mint and pink mid counter.

Three families here, all in the walk-in plot's frame (CleanACat_Area_SpaPlotInside), none of them touching plot.py:

  CleanACat_Area_SpaCounterWall     the counter itself, which the game stands at the plot's pivot in place of the
                                    plot's own counter. The check-in place (bell, butter mat) is against the left
                                    wall (Blender x -24, Roblox x 24), into the wall so no gap shows, and places 1
                                    to 6 follow it into the room, 4.2 apart as before. Six places end at x 5.4: 18.6
                                    of floor stays open to the right wall. One finish all along: mint top, cream
                                    body, bubblegum panels in white frames over a mint kick strip on both sides
                                    (the butter panel of the old pickup end is gone). Pieces are named as the
                                    plot's were, so CounterRules.pieceOf and counterGrow work unchanged: the main
                                    object is the check-in place, which always stands, then `_CounterPlace<i>`,
                                    `_CounterPlace<i>_Barrier`, `_CounterMat<i>`, `_PickupMat`, `_Barrier` and
                                    `_Decor` (the bell). A place not bought is taken off the room end, so what is
                                    left always starts at the wall. Attachments: SpotCounter<i>, SpotCounterCat<i>,
                                    SpotCounterCrate<i>, SpotPickup, SpotPickupCat, SpotDropOffSign, SpotPickupSign
                                    (as the plot's, moved with the places) and SpotCounterWall1 to 4 (below).
  CleanACat_Build_CounterWall1..4   the Counter line's four tiers for this counter (1 wood, 2 painted, 3 marble,
                                    4 gold marble: builds.LOOK). The line gives one place a tier (3 places, then 4,
                                    5, 6 and 6: BuildRules.counterPlaces), so each tier is as long as the counter
                                    is at that tier and covers all of it: a top a hair bigger than the mint one, a
                                    front on the lobby side and one on the wash side, and the room end. One finish
                                    from the wall to the end at every tier. Each stands at SpotCounterWall<tier>:
                                    the middle of its length on the floor. Top, fronts and end collide; edge
                                    strips, kick plates, boards, panels and veins are `_Decor`.
  CleanACat_Theme_GingerbreadCounterWall  xmas.py's gingerbread fronts for this counter, on the lobby side, one
                                    piece a place named `_CounterPlace<i>` so counterGrow takes a place's front
                                    away with its place. Deep enough to cover a tier's lobby front as well.
"""

import math

from mathutils import Matrix

import builds
import plot
from common import Builder
from stations import _tris

NAME = "CleanACat_Area_SpaCounterWall"
TIER = "CleanACat_Build_CounterWall%d"
GINGER = "CleanACat_Theme_GingerbreadCounterWall"

X0 = plot.BIG_ROOM_X[0]                      # the left wall's inner face
PITCH = plot.INSIDE_PITCH
PLACES = plot.PLACES
D = plot.INSIDE_LOBBY
FLOOR = plot.FLOOR
SEAT = plot.BIG_SEAT                         # the top's height over the floor
TOP_Y = (plot.COUNTER_Y[0] + D, plot.COUNTER_Y[1] + D)      # the top: -1.7 (lobby side) to 2.4 (wash side)
YL, YW = TOP_Y[0] + 0.4, TOP_Y[1] - 0.3      # the body's lobby face and wash face
WALL_H = plot.WALL_H


def span(i):
    """x span of piece `i`: 0 is the check-in place at the wall, 1 to 6 the places after it."""
    return X0 + PITCH * i, X0 + PITCH * (i + 1)


def place_x(i):
    return X0 + PITCH * (i + 0.5)


def tier_places(tier):
    """The places the counter has once Counter<tier> is built (BuildRules.counterPlaces: 3 and one a step, at most 6)."""
    return min(3 + tier, PLACES)


def tier_span(tier):
    """x span of the tier's cover: the check-in place and its places."""
    return X0, X0 + PITCH * (1 + tier_places(tier))


def _box(b, x0, x1, y0, y1, z0, z1, swatch):
    b.box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), swatch, bevel=False)


def _piece(i):
    """One place's length of the counter, closed at both ends. The check-in place reaches into the wall, each of its
    layers to its own depth, so nothing shares a plane with the wall's trim."""
    wall = i == 0

    def build(b):
        a, c = span(i)
        top = FLOOR + SEAT
        # the body ends flush with the top and stops at its underside: at a room end the two end faces are in one
        # plane but never overlap, so the end of a short counter does not flicker
        _box(b, (X0 - 0.02) if wall else a, c, YL, YW, FLOOR - 0.02, top - plot.COUNTER_T, "spa_cream")
        _box(b, (X0 - 0.03) if wall else a, c, TOP_Y[0], TOP_Y[1], top - plot.COUNTER_T, top, "spa_mint")
        pa, fa = a + (0.75 if wall else 0.25), a + (0.61 if wall else 0.11)     # clear of the wainscot at the wall
        for sy, yf in ((1, YW), (-1, YL)):                                      # wash side, lobby side
            _box(b, pa, c - 0.25, yf + sy * 0.035 - 0.045, yf + sy * 0.035 + 0.045, FLOOR + 0.45, FLOOR + 1.95,
                 "spa_bubblegum")
            _box(b, fa, c - 0.11, yf + sy * 0.024 - 0.036, yf + sy * 0.024 + 0.036, FLOOR + 0.27, FLOOR + 2.13,
                 "offwhite")
            _box(b, (X0 - 0.01) if wall else a + 0.04, c - 0.04, yf + sy * 0.02 - 0.032, yf + sy * 0.02 + 0.032,
                 FLOOR - 0.012, FLOOR + 0.238, "mint")
    return build


def _barrier(i):
    """An invisible solid block over the piece's top, up past the walls' height, so nobody hops onto the counter. It
    starts 0.06 over the top: a tier's top (0.02 over) lies under it in no shared plane."""
    def build(b):
        a, c = span(i)
        z0 = FLOOR + SEAT + 0.06
        _box(b, a + 0.03, c - 0.03, TOP_Y[0] + 0.015, TOP_Y[1] - 0.005, z0, FLOOR + WALL_H + 0.4, "metal")
    return build


def _mat(i):
    def build(b):
        b.box_base((place_x(i), plot.CAT_Y + D, FLOOR + SEAT - 0.01), plot.MAT, "pastel_butter" if i == 0 else "spa_cream",
                   bevel=False)
    return build


BELL = (X0 + 0.95, TOP_Y[0] + 0.75)          # the desk bell: at the wall end, on the lobby side where owners ring


def _bell(b):
    bx, by, bz = BELL[0], BELL[1], FLOOR + SEAT
    b.cyl_base((bx, by, bz - 0.01), 0.32, 0.07, "gold_dark", segments=12, bevel=False)
    b.sphere((bx, by, bz + 0.06), 0.27, "gold_mid", segments=10, rings=6, scale=(1, 1, 0.8))
    b.cyl_base((bx, by, bz + 0.24), 0.06, 0.1, "gold_light", segments=8, bevel=False)


def build_counter(mat):
    parts = [("", _piece(0)), ("_Decor", _bell), ("_Barrier", _barrier(0)), ("_PickupMat", _mat(0))]
    for i in range(1, PLACES + 1):
        parts += [("_CounterPlace%d" % i, _piece(i)), ("_CounterPlace%d_Barrier" % i, _barrier(i)),
                  ("_CounterMat%d" % i, _mat(i))]
    objs = []
    for suffix, fn in parts:
        b = Builder()
        fn(b)
        ob = _tris(b.finalize(NAME + suffix, mat, bevel=0))
        ob.hide_render = suffix.endswith("_Barrier")
        objs.append(ob)
    return objs


def spots():
    """name -> (x, y, z over the floor, turn): the counter's spots in the plot's frame."""
    s = {}
    cy = (TOP_Y[0] + TOP_Y[1]) / 2
    for i in range(1, PLACES + 1):
        s["SpotCounter%d" % i] = (place_x(i), plot.STAND_Y + D, 0.0, 180.0)
        s["SpotCounterCat%d" % i] = (place_x(i), plot.CAT_Y + D, SEAT + plot.MAT[2] - 0.01, 180.0)
        s["SpotCounterCrate%d" % i] = (place_x(i), plot.CRATE_Y + D, SEAT, 180.0)
    s["SpotPickup"] = (place_x(0), plot.STAND_Y + D, 0.0, 180.0)
    s["SpotPickupCat"] = (place_x(0), plot.CAT_Y + D, SEAT + plot.MAT[2] - 0.01, 0.0)
    s["SpotDropOffSign"] = (place_x(2), cy, plot.SIGN_Z, 0.0)
    s["SpotPickupSign"] = (place_x(0), cy, plot.SIGN_Z, 0.0)
    for t in range(1, 5):
        a, c = tier_span(t)
        s["SpotCounterWall%d" % t] = ((a + c) / 2, 0.0, 0.0, 0.0)
    return s


def counter_rbx_extras():
    atts = []
    for spot, (x, y, z, turn) in spots().items():
        M = Matrix.Translation((x, y, FLOOR + z)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
        atts.append((NAME, spot, M))
    return {"attachments": atts, "attributes": {"FloorHeight": {"Float64": FLOOR}}}


# ------------------------------------------------------------------------------------------------- the tiers --
TOP_Z = (2.40, 2.82)               # a tier's top over the floor (the mint top: 2.44 to 2.8)
FACE_W, FACE_L = YW + 0.13, YL - 0.12      # a tier's wash face and lobby face (the panels end at 2.18 and -1.38)


def build_tier(tier, mat):
    """Counter<tier>'s cover in its own frame: x 0 at the middle of its length, the wall at -length / 2, y as the
    plot's, z 0 on the floor."""
    L = builds.LOOK[tier]
    a0, c0 = tier_span(tier)
    ln = c0 - a0
    xa, xc = -ln / 2, ln / 2
    b, d = Builder(), Builder()
    y0, y1 = TOP_Y[0] - 0.04, TOP_Y[1] + 0.04
    z0, z1 = TOP_Z
    _box(b, xa - 0.01, xc + 0.10, y0, y1, z0, z1, L["top"])
    _box(b, xa - 0.015, xc + 0.03, YW - 0.1, FACE_W, -0.03, z0, L["front"])                # the wash side's front
    _box(b, xa - 0.015, xc + 0.03, FACE_L, YL + 0.08, -0.03, z0, L["front"])               # the lobby side's
    _box(b, xc - 0.1, xc + 0.05, FACE_L + 0.02, FACE_W - 0.02, -0.02, z0 - 0.01, L["front"])   # the room end
    # an edge strip round the top's long edges and its room end, sunk 0.01 into the top so it holds
    for y in (y0 - 0.02, y1 + 0.02):
        _box(d, xa - 0.005, xc + 0.13, y - 0.03, y + 0.03, z1 - 0.26, z1 - 0.06, L["edge"])
    _box(d, xc + 0.09, xc + 0.15, y0 - 0.03, y1 + 0.03, z1 - 0.25, z1 - 0.07, L["edge"])
    # kick plates
    for sy, yf in ((1, FACE_W), (-1, FACE_L)):
        _box(d, xa - 0.008, xc + 0.06, yf + sy * 0.02 - 0.03, yf + sy * 0.02 + 0.03, -0.02, 0.30, L["kick"])
    _box(d, xc + 0.04, xc + 0.10, FACE_L - 0.03, FACE_W + 0.03, -0.015, 0.29, L["kick"])
    if L["line"]:                                                                          # upright boards
        m = round(ln / (PITCH / 5))                     # five boards a place, one on each joint: a gingerbread
        #                                                 front's ends (0.15 off a joint) are clear of every board
        for sy, yf in ((1, FACE_W), (-1, FACE_L)):
            for i in range(1, m):
                x = xa + i * ln / m
                _box(d, x - 0.025, x + 0.025, yf + sy * 0.02 - 0.02, yf + sy * 0.02 + 0.02, 0.32, z0 - 0.04, L["line"])
        for y in (-0.55, 0.35, 1.25):
            _box(d, xc + 0.05, xc + 0.09, y - 0.025, y + 0.025, 0.32, z0 - 0.05, L["line"])
    if L["panel"]:                                                                         # a panel a place
        for k in range(round(ln / PITCH)):
            pa, pc = xa + PITCH * k + (0.6 if k == 0 else 0.3), xa + PITCH * (k + 1) - 0.3
            for sy, yf in ((1, FACE_W), (-1, FACE_L)):
                _box(d, pa, pc, yf + sy * 0.025 - 0.025, yf + sy * 0.025 + 0.025, 0.55, z0 - 0.4, L["panel"])
        _box(d, xc + 0.05, xc + 0.10, FACE_L + 0.5, FACE_W - 0.5, 0.55, z0 - 0.41, L["panel"])
    if L["vein"]:                                                                          # marble
        cy = (y0 + y1) / 2
        marks = ((2.6, 28), (3.2, -22), (2.2, 35), (3.0, -30), (2.4, 24), (1.8, -36))
        j, x = 0, xa + 1.8
        while x < xc - 1.2:
            vl, turn = marks[j % len(marks)]
            d.box((x, cy + 0.2 * (j % 2), z1 + 0.004), (vl, 0.06, 0.008), L["vein"], bevel=False,
                  rot=Matrix.Rotation(math.radians(turn), 3, "Z"))
            if tier == 3:
                for sy, yf in ((1, FACE_W), (-1, FACE_L)):
                    d.box((x + 0.4, yf + sy * 0.004, 1.3 + 0.3 * (j % 3)), (vl * 0.8, 0.008, 0.06), L["vein"],
                          bevel=False, rot=Matrix.Rotation(math.radians(turn * 0.6), 3, "Y"))
            j, x = j + 1, x + 3.7
    return [_tris(b.finalize(TIER % tier, mat)), _tris(d.finalize(TIER % tier + "_Decor", mat))]


# -------------------------------------------------------------------------------------- the gingerbread fronts --
GINGER_Y = (YL - 0.25, YL - 0.07)            # from in front of a tier's kick plate (-1.47) back into the pink panel


def _ginger_front(b, a, c):
    """xmas.gingerbread_front for this counter: a caramel slab on the lobby face with white icing zigzags along its
    top and bottom and two candy buttons, deep enough to hold a tier's lobby front inside it. The game stands a
    theme at SpotWallpaper, which is on the floor, so z 0 here is the floor (xmas.py's own fronts are built from
    plot.FLOOR and stand half a stud high in the game)."""
    w = c - a - 0.3
    xm = (a + c) / 2
    yf = GINGER_Y[0]
    _box(b, xm - w / 2, xm + w / 2, yf, GINGER_Y[1], 0.35, 2.15, "caramel_wood")
    for row, z in enumerate((2.02, 0.48)):
        m = int(w // 0.36)
        for j in range(m):
            x = xm - (m - 1) * 0.18 + 0.36 * j
            b.box((x, yf - 0.02 - 0.003 * row, z), (0.2, 0.06, 0.2), "offwhite", bevel=False,
                  rot=Matrix.Rotation(math.radians(45), 3, "Y"))
    for j, sw in enumerate(("spa_bubblegum", "spa_mint")):
        b.sphere((xm + (j - 0.5) * 1.2, yf - 0.02, 1.25), 0.16, sw, segments=8, rings=5, scale=(1.0, 0.6, 1.0))


def build_gingerbread(mat):
    objs = []
    for i in range(0, PLACES + 1):
        a, c = span(i)
        b = Builder()
        _ginger_front(b, a + (0.3 if i == 0 else 0.0), c)
        objs.append(_tris(b.finalize(GINGER + ("_CounterPlace%d" % i if i else ""), mat, bevel=0)))
    return objs


def gingerbread_rbx_extras():
    return {"attributes": {"Theme": True, "ThemeId": "GingerbreadCounter", "Event": "Christmas", "Plots": "Inside",
                           "Place": 0},
            "model_attributes": {"_CounterPlace%d" % i: {"Place": i} for i in range(1, PLACES + 1)}}


ASSETS = {NAME: (build_counter, 2500), GINGER: (build_gingerbread, 3400)}
EXTRAS = {NAME: counter_rbx_extras, GINGER: gingerbread_rbx_extras}
for _t in range(1, 5):
    ASSETS[TIER % _t] = (lambda mat, t=_t: build_tier(t, mat), 1500)
