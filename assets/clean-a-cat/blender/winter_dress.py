"""Winter dress for the spa fronts and the town's stalls (issue 2365): layers that go on while the winter town stands.

A dress is a model of its own that the game lays on the piece it dresses, pivot on pivot, and takes away again. The
piece itself is not touched, so every attachment, name and screen the code reads stays as it is, and a change to the
piece never has to be made twice. Every object is `_Decor` or `_Glow`: walk-through, no query, and the `_Glow` child
Models have Twinkle = true for Motion-FX's slow twinkle. Root attributes: Event "Christmas", Dress "Winter" and
DressOf (the asset it lies on).

  CleanACat_Area_SpaFrontWinter         on a spa plot's pivot (the walk-in plot and the big plot: their fronts are
                                        the same, attribute Plots). Only what stands at every tier and in a closed
                                        spa is dressed, and nothing the Winter Bells shop sells (the wreath beside
                                        the door, the string lights on the roof's edge, the snowy roof): candy cane
                                        stripes up both sides of the entrance, a string of lights across the top of
                                        each window, snow on both windows' heads and the display window's sill.
  CleanACat_Prop_TravelStallWinter      on the Travelling Stall
  CleanACat_Prop_CodeStallWinter        on the codes stall
  CleanACat_Prop_IdeasBoardWinter       on the ideas board
  CleanACat_Prop_FeedbackMailboxWinter  on the feedback stand
  CleanACat_Prop_LeaderboardsWinter     on the three board row; CleanACat_Prop_LeaderboardsWideWinter on the four
                                        board row
The Event Booth and the advent board have their own Christmas looks already.

A stall's snow is fitted to the stall's exported Part model (assets/clean-a-cat/rbx/<Stall>.model.json), not to its
Blender build: `snow_caps` lays a snow slab on every part's top face that is open to the sky, sunk 0.04 into it, so
the fit is the Roblox fit (model area guide: a Blender look is not a Roblox look). Build a stall before its dress.
The rest of each dress (garlands, wreaths, little firs, drifts, presents) is placed by hand from winter_kit.py.
"""

import math
import os

import numpy as np
from mathutils import Matrix, Vector

import codes_stand
import feedback_stand
import gates
import ideas_board
import leaderboards
import plot
import rbx_render
import town_props
import winter_kit as wk
from common import Builder
from stations import _tris
from town_kit import Frame

SNOW = wk.SNOW
TO_BLENDER = np.array(((-1.0, 0.0, 0.0), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0)))    # Roblox (x, y, z) to Blender (-x, z, y)
UP = np.array((0.0, 0.0, 1.0))
SKIP = ("_Keeper", "_Sleeper", "_Glow", "_Barrier", "_WalkCircle", "_RingIcon", "_Screen", "_Bubble")


# -- reading a stall's Part model ---------------------------------------------------------------------------------
def read(name):
    """The parts of assets/clean-a-cat/rbx/<name>.model.json in Blender's frame: each a dict with `c` (centre),
    `A` (3x3, its columns the part's own axes), `size` (along those axes), `shape`, `path` (its Model's name), `name`,
    `alpha` and `neon`."""
    out = []
    for p in rbx_render.parts(rbx_render.load(name)):
        out.append(dict(c=TO_BLENDER @ p["m"][:3, 3], A=TO_BLENDER @ p["m"][:3, :3], size=np.array(p["size"], dtype=float),
                        shape=p["shape"], path=p["path"], name=p["name"], alpha=p["alpha"], neon=p["neon"]))
    return out


def _covered(points, parts, skip):
    """For each point: does a part other than parts[skip] stand over it (a ray straight up meets its box)?"""
    hit = np.zeros(len(points), dtype=bool)
    for k, q in enumerate(parts):
        if k == skip or q["alpha"] < 0.05:
            continue
        half = q["size"] / 2
        foot = np.abs(q["A"][:2, :]) @ half                    # its footprint's half size along x and y
        if min(foot) < 0.13:                                   # a cord, a strap or a bulb keeps no snow off
            continue
        o = (points - q["c"]) @ q["A"]                         # the points in the part's own frame
        d = q["A"][2, :]                                       # the way up, in that frame
        tmin = np.full(len(points), -np.inf)
        tmax = np.full(len(points), np.inf)
        ok = np.ones(len(points), dtype=bool)
        for j in range(3):
            if abs(d[j]) < 1e-9:
                ok &= np.abs(o[:, j]) <= half[j]
            else:
                t1, t2 = (-half[j] - o[:, j]) / d[j], (half[j] - o[:, j]) / d[j]
                tmin = np.maximum(tmin, np.minimum(t1, t2))
                tmax = np.minimum(tmax, np.maximum(t1, t2))
        hit |= ok & (tmax >= np.maximum(tmin, 0.0))
    return hit


def _biggest_rect(free):
    """The biggest all-True rectangle of a 2D bool grid: (i0, i1, j0, j1), ends inclusive, or None."""
    best, where = 0, None
    n, m = free.shape
    heights = np.zeros(m, dtype=int)
    for i in range(n):
        heights = np.where(free[i], heights + 1, 0)
        for j0 in range(m):
            h = heights[j0]
            for j1 in range(j0, m):
                h = min(h, heights[j1])
                if h == 0:
                    break
                if h * (j1 - j0 + 1) > best:
                    best, where = h * (j1 - j0 + 1), (i - h + 1, i, j0, j1)
    return where


def snow_caps(b, parts, skip=SKIP, min_z=0.9, min_side=0.34, min_area=0.5, lip=0.06, keep=None, slope=0.82,
              edge=1.0, bar=0.5):
    """Lay a snow slab on every part's top face that is open to the sky. A part counts when its most upright axis is
    within `slope` (a cosine) of straight up, it is a Block or an upright Cylinder, its top is `min_z` or more over
    the ground and neither its name nor its Model's has a word of `skip`; `keep(part)` can turn one down. Where
    something small stands on the face (under three tenths of it) the slab covers it all and the thing stands in the
    snow; where more is covered the slab covers the biggest open rectangle. A slab hangs `lip` over an open
    edge, is 0.14 to 0.3 thick by the face's size and sinks 0.04 into the part, so no face of it lies in the part's
    own planes. A board's thin top edge, `edge` or longer, gets a bar `bar` wide, as Cat Cafe's signs do; an upright
    Cylinder whose rim is open gets a round slab. Returns how many slabs it laid."""
    laid = 0
    for k, p in enumerate(parts):
        label = p["path"] + "/" + p["name"]
        if p["alpha"] < 0.5 or p["neon"] or any(w in label for w in skip) or (keep and not keep(p)):
            continue
        if p["shape"] not in ("box", "cyl"):
            continue
        A, half = p["A"], p["size"] / 2
        i = int(np.argmax(np.abs(A[2, :])))
        if abs(A[2, i]) < slope or (p["shape"] == "cyl" and i != 0):
            continue
        s = 1.0 if A[2, i] > 0 else -1.0
        u, v = [j for j in range(3) if j != i]
        top = p["c"] + s * A[:, i] * half[i]
        if top[2] < min_z:
            continue
        if p["shape"] == "cyl":                                 # an upright cylinder: a round slab where half is open
            r = min(half[u], half[v])
            if r < 0.4:
                continue
            ring = np.array([top + (A[:, u] * math.cos(a) + A[:, v] * math.sin(a)) * r * 0.88 + UP * 0.07
                             for a in np.arange(12) * math.pi / 6])
            if _covered(ring, parts, k).mean() > 0.34:
                continue
            t = float(np.clip(0.11 + 0.07 * r * 2, 0.14, 0.3))
            base = top - s * A[:, i] * 0.04
            b.cyl_base(tuple(base), r * 0.93, t, SNOW, segments=10, bevel=False)
            laid += 1
            continue
        thin = min(half[u], half[v]) * 2 < min_side
        if thin and (max(half[u], half[v]) * 2 < edge or min(half[u], half[v]) * 2 < 0.1):
            continue
        if not thin and half[u] * half[v] * 4 < min_area:
            continue
        nu, nv = (max(3, min(14, int(round(half[j] * 2 / 0.3)))) for j in (u, v))
        us = (np.arange(nu) + 0.5) / nu * 2 - 1
        vs = (np.arange(nv) + 0.5) / nv * 2 - 1
        grid = np.array([top + A[:, u] * half[u] * a + A[:, v] * half[v] * c + UP * 0.07 for a in us for c in vs])
        free = ~_covered(grid, parts, k).reshape(nu, nv)
        if free.mean() < (0.9 if thin else 0.25):
            continue
        whole = free.mean() >= 0.7
        rect = (0, nu - 1, 0, nv - 1) if whole else _biggest_rect(free)
        if rect is None:
            continue
        i0, i1, j0, j1 = rect
        su, sv = (i1 - i0 + 1) / nu * half[u] * 2, (j1 - j0 + 1) / nv * half[v] * 2
        if not thin and (min(su, sv) < min_side or su * sv < min_area):
            continue
        cu = ((i0 + i1 + 1) / nu - 1) * half[u]
        cv = ((j0 + j1 + 1) / nv - 1) * half[v]
        # hang over an open edge, stay inside by a little where the rectangle stops short of the face's edge
        over = lip + 0.012 * (laid % 4)                         # side by side slabs: no two ends in one plane
        eu = over if (i0 == 0 and i1 == nu - 1 and p["shape"] == "box") else -0.04
        ev = over if (j0 == 0 and j1 == nv - 1 and p["shape"] == "box") else -0.04
        # neighbours' slabs overlap by their lips, so no two in a row are as thick or sink as deep: no shared plane
        t = float(np.clip(0.11 + 0.07 * min(su, sv), 0.14, 0.3)) + 0.035 * (laid % 3)
        # a thin sheet's slab stays over its underside, and deeper than the patches and stars sewn on it sink
        sink = min(0.035 + 0.01 * (laid % 3), half[i] * (0.72 + 0.08 * (laid % 3)))
        size = [0.0, 0.0, 0.0]
        size[u], size[v], size[i] = su + 2 * eu, sv + 2 * ev, t
        if thin:                                                # a bar along a board's top edge, wider than the board
            j = u if su < sv else v
            size[j], t = max(bar, min(su, sv) + 0.1), 0.24 + 0.035 * (laid % 3)  # 0.05 proud of the board
            size[i] = t
        centre = top + A[:, u] * cu + A[:, v] * cv + s * A[:, i] * (t / 2 - sink)
        b.box(tuple(centre), tuple(size), SNOW, bevel=False, rot=Matrix(A.tolist()))
        laid += 1
    return laid


def bounds(parts, skip=("_Barrier",)):
    """(lo, hi) of the drawn parts, as numpy arrays."""
    seen = [p for p in parts if p["alpha"] > 0.05 and not any(w in p["path"] + p["name"] for w in skip)]
    lo = np.min([p["c"] - np.abs(p["A"]) @ (p["size"] / 2) for p in seen], axis=0)
    hi = np.max([p["c"] + np.abs(p["A"]) @ (p["size"] / 2) for p in seen], axis=0)
    return lo, hi


def _finish(name, mat, snow, glow):
    objs = [_tris(snow.finalize(name + "_Snow_Decor", mat, bevel=0))]
    if glow.prims:
        objs.append(_tris(glow.finalize(name + "_Lights_Glow", mat, bevel=0)))
    return objs


# -- the spa front ------------------------------------------------------------------------------------------------
SPA = "CleanACat_Area_SpaFrontWinter"
CANE_TOP = 8.86                    # the candy stripes stop under the door's head rail (the Spa Sign hangs over it)


def _spa_front(b, g):
    F = plot.FLOOR
    yw = plot.ROOM_Y[0] - plot.WALL_T                   # the front wall's outer face
    # candy cane stripes up both sides of the entrance: a white sleeve round the frame's upright (the mint one and
    # tier 2's wood one, which is 0.08 bigger and 0.08 further out) and red bands round the sleeve
    for k, x in enumerate((plot.ENTRANCE[0] - 0.2, plot.ENTRANCE[1] + 0.2)):
        b.box_base((x, yw - 0.2, F - 0.02 + 0.004 * k), (0.72, 0.5, CANE_TOP), "offwhite", bevel=False)
        n = 7
        for j in range(n):
            b.box_base((x, yw - 0.21, F + 0.5 + (CANE_TOP - 1.2) * j / (n - 1)), (0.82, 0.6, 0.62), wk.RED, bevel=False)
    # a string of lights across the top of each window, hooked into the wall beside the frame, and snow on the head
    n0 = 0
    for a, c, seat, top, sill in ((plot.WINDOW[0], plot.WINDOW[1], plot.WINDOW_SEAT, plot.WINDOW_TOP, False),
                                  (plot.DISPLAY[0], plot.DISPLAY[1], plot.DISPLAY_SEAT, plot.DISPLAY_TOP, True)):
        z = F + top - 0.25
        yl = yw - 0.46
        ends = (a - 0.2, c + 0.2)
        for x in ends:                                  # a hook: from the cord's end back into the wall
            b.box((x, (yl + yw + 0.06) / 2, z), (0.14, abs(yw + 0.06 - yl) + 0.14, 0.14), wk.CORD, bevel=False)
        n0 = wk.swag(b, g, (ends[0], yl, z), (ends[1], yl, z), 0.55, max(6, round((c - a) / 1.5)), n0, size=0.3)
        b.box_base(((a + c) / 2, yw - 0.2, F + top + 0.37), (c - a + 1.1, 0.52, 0.3), SNOW, bevel=False)
        if sill:                                        # never on the counter window of the big plot
            b.box_base(((a + c) / 2, yw - 0.2, F + seat - 0.03), (c - a + 0.5, 0.5, 0.2), SNOW, bevel=False)


def _awning_snow(b):
    """Snow on the striped awning's two runs: a slab on the upper part of each, the stripes' lower ends left bare, and
    a tongue of snow down every mint stripe. The awning comes with tier 2 (`plot._canopy`), so this is a show piece
    with the same word in its name: it stands from tier 2 on, never over a tier 1 front that has no awning."""
    x0, x1 = plot.ROOM_X
    y = plot.ROOM_Y[0] - plot.WALL_T
    cx = (plot.ENTRANCE[0] + plot.ENTRANCE[1]) / 2
    gap = 5.8
    rot = Matrix.Rotation(math.radians(18), 3, "X")
    mid = Vector((0.0, y - 1.6, plot.FLOOR + 10.6))
    k = 0
    for a, c in ((x0 - plot.WALL_T, cx - gap), (cx + gap, x1 + plot.WALL_T)):
        n = max(1, round((c - a) / 3.17))
        w = (c - a) / n
        at = mid + rot @ Vector((0.0, 0.33, 0.135 + 0.15))      # 0.03 into the thicker stripes' tops
        b.box(((a + c) / 2, at.y, at.z), (c - a - 0.1, 2.45, 0.3), SNOW, bevel=False, rot=rot)
        for i in range(n):
            if k % 2:                                           # a mint stripe: 0.33 thick, its top at 0.165
                at = mid + rot @ Vector((0.0, -1.15 - 0.05 * (i % 2), 0.14 + 0.11))
                b.box((a + w * (i + 0.5), at.y, at.z), (w * 0.62, 0.72, 0.22), SNOW, bevel=False, rot=rot)
            k += 1


def build_spa_front(mat):
    with plot.inside_layout():
        b, g, a = Builder(), Builder(), Builder()
        _spa_front(b, g)
        _awning_snow(a)
        return _finish(SPA, mat, b, g) + [_tris(a.finalize(SPA + "_Show_Tier2_Snow_Decor", mat, bevel=0))]


def _inside_plot(mat):
    with plot.inside_layout():
        return plot.build_plot(mat)


# -- the stalls ---------------------------------------------------------------------------------------------------
def _name(base):
    return base + "Winter"


def _garland(b, g, a, c, sag, n, k0=0):
    """A green garland with bulbs from a to c (x, y, z)."""
    return wk.swag(b, g, a, c, sag, n, k0, t=0.26, size=0.3, sw=wk.GREENS[0])


PRESENTS = (("spa_bubblegum", "gold_mid"), ("pastel_sky", "offwhite"), ("pastel_butter", "shirt_red"),
            ("fur_emerald", "gold_light"), ("shirt_red", "offwhite"))


def _edge_lights(g, x0, x1, y, z, n, k0=0, size=0.28):
    """A row of n bulbs along a top edge from x0 to x1, each half sunk in the edge at (y, z)."""
    for j in range(n):
        x = x0 + (x1 - x0) * j / (n - 1)
        g.box((x, y - 0.07, z - 0.035 - 0.004 * (j % 2)), (size, size, size * 1.1), wk.BULBS[(k0 + j) % len(wk.BULBS)],
              bevel=False)
    return k0 + n


def _corner(b, g, x, y, h=4.0, side=1, k0=0):
    """A stall's winter corner on the ground: a little lit fir at (x, y) with two presents in front of it and a low
    drift behind, toward `side` along x."""
    wk.pine(b, g, x, y, 0.0, h, turn=0.3, k0=k0)
    f = Frame(x, y, 0.0)
    for j, (dx, dy, s, turn) in enumerate(((-0.55 * side, -1.25, 0.95, 0.35), (0.6 * side, -1.05, 0.7, -0.4))):
        sw, rib = PRESENTS[(k0 + j) % len(PRESENTS)]
        wk.present(b, f, (dx, dy, -0.03 - 0.004 * j), s, sw, rib, turn)
    wk.drift(b, x + side * 0.9, y + 1.0, 0.0, r=1.15, h=0.55, lean=(-0.25 * side, -0.1))


def build_travel_stall(mat):
    """The Travelling Stall: snow on the canvas hood's top and on the sign, a row of bulbs along the sign's top, a
    garland with bulbs under the counter's gold edge, a lit fir with presents past the crate and a drift by the
    steps."""
    name = _name(town_props.STALL)
    parts = read(town_props.STALL)
    b, g = Builder(), Builder()
    snow_caps(b, parts, keep=lambda p: max(p["size"]) > 4.5, slope=0.9)
    n = _edge_lights(g, -2.2, 2.2, 0.24, 10.57, 7)
    n = _garland(b, g, (-3.62, -1.9, 3.36), (3.62, -1.9, 3.36), 0.3, 9, n)
    _corner(b, g, 6.6, 0.7, 4.2, 1, n)
    wk.drift(b, -5.4, 2.1, 0.0, r=1.2, h=0.6)
    return _finish(name, mat, b, g)


def build_code_stall(mat):
    """The codes stall: snow on the awning and the sign, a row of bulbs along the sign's top, a garland with bulbs
    along the counter's front edge, a lit fir with presents at one side and a drift at the other."""
    name = _name(codes_stand.NAME)
    parts = read(codes_stand.NAME)
    b, g = Builder(), Builder()
    snow_caps(b, parts)
    n = _edge_lights(g, -3.0, 3.0, 0.62, 8.01, 8)
    n = _garland(b, g, (-2.5, -2.52, 2.6), (2.5, -2.52, 2.6), 0.3, 6, n)
    _corner(b, g, 4.6, -0.2, 4.0, 1, n)
    wk.drift(b, -3.9, 0.3, 0.0, r=1.05, h=0.55, lean=(0.2, 0.2))
    return _finish(name, mat, b, g)


def _candy_post(b, x, y, z0, z1, w, k=0):
    """Candy cane stripes on a square post w wide from z0 to z1: a white sleeve and red bands."""
    b.box_base((x, y, z0 + 0.004 * k), (w + 0.08, w + 0.08, z1 - z0), "offwhite", bevel=False)
    n = max(2, round((z1 - z0) / 0.95))
    for j in range(n):
        b.box_base((x, y, z0 + 0.3 + (z1 - z0 - 1.1) * j / (n - 1)), (w + 0.17, w + 0.17, 0.5), wk.RED, bevel=False)


def build_ideas_board(mat):
    """The ideas board: snow on the frame's top, a row of bulbs along it, candy cane stripes up both posts (clear of
    the board's face and its header), snow on the two planters' bushes and a lit fir with presents at one end."""
    name = _name(ideas_board.NAME)
    parts = read(ideas_board.NAME)
    b, g = Builder(), Builder()
    snow_caps(b, parts, min_z=3.0)
    n = _edge_lights(g, -2.6, 2.6, -0.48, 8.86, 7)
    for k, sx in enumerate((1, -1)):
        _candy_post(b, sx * 3.23, 0.0, 2.0, 8.7, 0.46, k)
        b.cyl_base((sx * 4.14, 0.0, 1.71), 0.44, 0.22, SNOW, segments=10, bevel=False)
    _corner(b, g, 6.3, 0.1, 3.8, 1, n)
    wk.drift(b, -5.7, 0.5, 0.0, r=1.0, h=0.5)
    return _finish(name, mat, b, g)


def build_feedback(mat):
    """The feedback stand: snow on the board, its lamp and the post box's cap, a row of bulbs along the board's
    top, a wreath on the board's free post, a lit fir with presents behind the plinth's corner and a drift."""
    name = _name(feedback_stand.NAME)
    parts = read(feedback_stand.NAME)
    b, g = Builder(), Builder()
    snow_caps(b, parts, min_z=3.5)
    n = _edge_lights(g, -2.12, 2.12, 2.2, 6.9, 7)
    wk.wreath(b, g, Frame(-2.57, 2.17, 0.0), (0, -0.12, 3.9), r=0.62, t=0.3)
    _corner(b, g, -4.9, 1.9, 3.8, -1, n)
    wk.drift(b, 4.4, 2.0, 0.0, r=1.0, h=0.5, lean=(-0.2, -0.1))
    return _finish(name, mat, b, g)


def build_leaderboards(mat, base=leaderboards.N):
    """A board row: snow on every frame's top and both end lamps, a garland with bulbs under each board's ledge, a
    wreath on each end lamp's pole and snow on the two bushes. Everything is found on the row's own parts, so the
    three and the four board rows build the same way."""
    name = _name(base)
    parts = read(base)
    b, g = Builder(), Builder()
    snow_caps(b, parts, min_z=9.0, keep=lambda p: "Flowers" not in p["path"])
    n = 0
    for p in parts:
        ext = np.abs(p["A"]) @ (p["size"] / 2)
        lo, hi = p["c"] - ext, p["c"] + ext
        if p["shape"] == "box" and abs(hi[2] - 2.66) < 0.03 and hi[0] - lo[0] > 5.0 and hi[1] < -0.8:   # a ledge's lip
            n = _garland(b, g, (lo[0] + 0.15, lo[1] - 0.075, 2.5), (hi[0] - 0.15, lo[1] - 0.075, 2.5), 0.32, 8, n)
        elif "_Lamp_Glow" in p["path"]:                              # an end lamp: its pole is under the lantern
            x = float(p["c"][0])
            wk.wreath(b, g, Frame(x, -0.15, 0.0), (0, -0.12, 6.3), r=0.7, t=0.32)
        elif p["shape"] == "ell" and abs(hi[2] - 3.23) < 0.05:       # a planter's bush
            b.cyl_base((float(p["c"][0]), float(p["c"][1]), 3.07), 0.6, 0.24, SNOW, segments=10, bevel=False)
    return _finish(name, mat, b, g)


def rbx_extras(base, plots=None):
    def make():
        attrs = {"Event": "Christmas", "Dress": "Winter", "DressOf": base}
        if plots:
            attrs["Plots"] = plots
        return {"attributes": attrs, "model_attributes": {"_Lights_Glow": {"Twinkle": True}}}
    return make


STALLS = {
    town_props.STALL: (build_travel_stall, 2600, lambda mat: town_props.ASSETS[town_props.STALL][0](mat)),
    codes_stand.NAME: (build_code_stall, 2600, codes_stand.ASSETS[codes_stand.NAME][0]),
    ideas_board.NAME: (build_ideas_board, 2600, ideas_board.ASSETS[ideas_board.NAME][0]),
    feedback_stand.NAME: (build_feedback, 2600, feedback_stand.ASSETS[feedback_stand.NAME][0]),
    leaderboards.N: (build_leaderboards, 4200, leaderboards.ASSETS[leaderboards.N][0]),
    leaderboards.WIDE: (lambda mat: build_leaderboards(mat, leaderboards.WIDE), 5200,
                        leaderboards.ASSETS[leaderboards.WIDE][0]),
}

ASSETS = {SPA: (build_spa_front, 2600)}
EXTRAS = {SPA: rbx_extras(plot.INSIDE_NAME, "Big,Inside")}
gates.SUPPORTS[SPA] = _inside_plot
for _base, (_fn, _budget, _support) in STALLS.items():
    ASSETS[_name(_base)] = (_fn, _budget)
    EXTRAS[_name(_base)] = rbx_extras(_base)
    gates.SUPPORTS[_name(_base)] = _support
