"""CatPass spa themes (issue #1883): three dress-up sets for the spa room, won on the CatPass track.

A theme is one model the game parents to the plot at `SpotWallpaper` (the room's middle on the floor, the anchor
the Bubble Wallpaper uses), so it is built in the plot's own frame and fits every plot, the walk-in one included:
everything hangs from a rail under the ceiling or sits high on the two side walls, where every plot is the same
width (`plot.ROOM_X`). Nothing comes near the floor, the tubs, the counter or anything on the walls lower down, so
swapping a theme is one model out and one model in, with no other change to the room.

  CleanACat_Theme_Mint          free track: mint cloth, cream trim, sky lanterns
  CleanACat_Theme_Peach         paid track: peach cloth, cream trim, butter lanterns
  CleanACat_Theme_Lilac         paid track: lilac cloth, pearl trim, velvet lanterns

Each holds, in its three colours:
  - a rail under the ceiling down the room's middle (the one part that collides, as the Chandelier's plate does)
  - two bunting lines across the room over the middle, corner to corner, with a triangular flag at each knot
  - five round paper lanterns hung from the rail, lit inside
  - a cloth banner high on each side wall, with a scalloped bottom edge and a paw in the middle

No words anywhere: a theme is told by its colours and its shapes, so a young player reads it from a picture.

  CleanACat_Theme_AdventStar    door 24 of the advent calendar (#2225), kept for good: one big gold star hung from
                                a gold plate under the ceiling over the room's middle. Two stars crossed at right
                                angles, so it reads as a star from every side, each face with a smaller lit star
                                on it (`_Glow`, Twinkle) and a short gold cord to the plate. Nothing else.
"""

import math

from mathutils import Matrix

import plot
from common import Builder
from stations import _tris

PREFIX = "CleanACat_Theme_"
BUDGET = 2600

CEIL = plot.FLOOR + plot.WALL_H              # the ceiling's underside
X0, X1 = plot.ROOM_X                         # the side walls' inner faces, the same in every plot
RAIL_H = 0.6                                 # the rail is deep enough for both bunting lines to meet it
RAIL_Z = CEIL - RAIL_H / 2
BUNTING_Z = (CEIL - 0.25, CEIL - 0.5)        # the two lines hang at different heights, so no two flags line up
LANTERN_Z = CEIL - 2.1                       # a lantern's middle: well over a standing player
LANTERN_R = 0.78
BANNER_TOP = plot.FLOOR + 8.8                # the banner's rail: over the framed cats and everything else on a wall
BANNER_H, BANNER_W = 3.2, 2.6

# name: (cloth, trim, light, paid track)
THEMES = {
    "Mint": ("spa_mint", "spa_cream", "pastel_sky", False),
    "Peach": ("fur_apricot", "spa_cream", "pastel_butter", True),
    "Lilac": ("pastel_lilac", "pearl", "velvet_lilac", True),
}


def _cord(b, a, c, z, sw, t=0.08):
    """A straight cord from a to c at height z, turned to lie along the line. Returns the knots on it."""
    dx, dy = c[0] - a[0], c[1] - a[1]
    length = math.sqrt(dx * dx + dy * dy)
    mid = ((a[0] + c[0]) / 2, (a[1] + c[1]) / 2, z)
    b.box(mid, (length, t, t), sw, rot=Matrix.Rotation(math.atan2(dy, dx), 3, "Z"), bevel=False)
    return [(a[0] + dx * (i + 0.5) / 8, a[1] + dy * (i + 0.5) / 8, z) for i in range(8)]


def _flags(b, knots, z, cols):
    """A flag at each knot: a pyramid turned over, its base inside the cord and its point hanging down."""
    over = Matrix.Rotation(math.pi, 3, "X")
    for i, (x, y, _z) in enumerate(knots):
        b.pyramid((x, y, z - 0.86), 0.56, 0.86, cols[i % len(cols)], rot=over)


def _lantern(b, g, at, cloth, trim, light):
    """A round paper lantern: a squashed ball with trim caps, hung from the rail and lit inside."""
    x, y, z = at
    r = LANTERN_R
    top = z + 0.82 * r
    b.sphere((x, y, z), r, cloth, segments=10, rings=6, scale=(1.0, 1.0, 0.82))
    b.cyl((x, y, top - 0.08), r * 0.34, 0.2, trim, segments=8, bevel=False)
    b.cyl((x, y, z - 0.82 * r + 0.06), r * 0.3, 0.16, trim, segments=8, bevel=False)
    b.box((x, y, (top + CEIL - RAIL_H) / 2 + 0.1), (0.09, 0.09, CEIL - RAIL_H - top + 0.4), trim, bevel=False)
    g.sphere((x, y, z), r * 0.52, light, segments=8, rings=4)


def _banner(b, g, side, cloth, trim, light):
    """A cloth banner high on one side wall: a post down from the rail, a rail, the cloth, scallops and a paw."""
    wall = X1 if side > 0 else X0
    face = wall - side * 0.09                      # 0.09 off the wall, so the wallpaper stays behind it
    post_x = wall - side * 0.3
    flat = (math.radians(90), "Y")                 # a disc lying flat against the wall
    b.box((post_x, 0.0, (BANNER_TOP + CEIL) / 2), (0.14, 0.14, CEIL - BANNER_TOP + 0.3), trim, bevel=False)
    b.cyl((face - side * 0.05, 0.0, BANNER_TOP), 0.14, BANNER_W + 0.6, trim, segments=8, bevel=False,
          rot=(math.radians(90), "X"))
    b.box((face, 0.0, BANNER_TOP - 0.1 - BANNER_H / 2), (0.1, BANNER_W, BANNER_H), cloth, bevel=False)
    b.box((face - side * 0.03, 0.0, BANNER_TOP - 0.34), (0.08, BANNER_W - 0.12, 0.5), trim, bevel=False)
    for i in range(4):                             # the scalloped bottom edge, thicker than the cloth
        u = -BANNER_W / 2 + BANNER_W * (i + 0.5) / 4
        b.cyl((face, u, BANNER_TOP - 0.1 - BANNER_H), BANNER_W / 8, 0.16, cloth, segments=8, bevel=False,
              rot=flat)
    paw_z = BANNER_TOP - 0.1 - BANNER_H / 2 - 0.1
    b.cyl((face, 0.0, paw_z), 0.46, 0.18, trim, segments=10, bevel=False, rot=flat, scale=(1.0, 0.86, 1.0))
    for i in range(4):                             # four toes over the pad
        a = math.radians(-54 + 36 * i)
        # neighbouring toes touch, so each is a hair thicker than the last: no two faces end up in one plane
        b.cyl((face, -0.72 * math.sin(a), paw_z + 0.56 + 0.1 * math.cos(a)), 0.2, 0.18 + 0.02 * i, trim,
              segments=8, bevel=False, rot=flat)
    # the rail glows along its length, so the banner is lit without anything covering the paw
    g.cyl((face - side * 0.05, 0.0, BANNER_TOP), 0.1, BANNER_W + 0.9, light, segments=8, bevel=False,
          rot=(math.radians(90), "X"))


def build_theme(name, mat):
    cloth, trim, light, _paid = THEMES[name]
    cols = (cloth, trim, light)
    b, d, g = Builder(), Builder(), Builder()
    # the only part that collides: a rail under the ceiling, as the Chandelier's ceiling plate is
    b.box((0.0, 0.0, RAIL_Z), (X1 - X0 - 0.4, 0.34, RAIL_H), trim, bevel=False)
    for i, sy in enumerate((1, -1)):               # two bunting lines, corner to corner over the middle
        z = BUNTING_Z[i]
        knots = _cord(d, (X0 + 0.5, sy * 5.6), (X1 - 0.5, -sy * 5.6), z, cloth if i else trim)
        _flags(d, knots, z, cols[i:] + cols[:i])
    for i in range(5):                             # a line of lanterns hung from the rail
        _lantern(d, g, ((i - 2) * 6.4, 0.0, LANTERN_Z), cloth, trim, light)
    for side in (1, -1):
        _banner(d, g, side, cloth, trim, light)
    return [_tris(b.finalize(PREFIX + name, mat)), _tris(d.finalize(PREFIX + name + "_Decor", mat)),
            _tris(g.finalize(PREFIX + name + "_Glow", mat))]


def build_card(name, mat):
    """Not an asset: a compact posy of the theme for its shop picture (buy_art), since the theme itself is as wide
    as the room and would draw as a thin line. One banner, one lantern and a short bunting line, around the origin."""
    cloth, trim, light, _paid = THEMES[name]
    cols = (cloth, trim, light)
    b, g = Builder(), Builder()
    b.box((0.0, 0.0, 3.4), (5.6, 0.3, 0.5), trim, bevel=False)                 # the rail, cut to the picture
    knots = _cord(b, (-2.5, 0.0), (2.5, 0.0), 3.26, cloth)
    _flags(b, knots[1:-1:2], 3.26, cols)
    x, z = 1.7, 1.6
    r = LANTERN_R
    b.sphere((x, 0.0, z), r, cloth, segments=10, rings=6, scale=(1.0, 1.0, 0.82))
    b.cyl((x, 0.0, z + 0.82 * r - 0.08), r * 0.34, 0.2, trim, segments=8, bevel=False)
    b.cyl((x, 0.0, z - 0.82 * r + 0.06), r * 0.3, 0.16, trim, segments=8, bevel=False)
    b.box((x, 0.0, (z + 0.82 * r + 3.15) / 2), (0.09, 0.09, 3.15 - z - 0.82 * r), trim, bevel=False)
    g.sphere((x, 0.0, z), r * 0.52, light, segments=8, rings=4)
    bx, top = -1.5, 3.0                                                        # the banner, hung from the rail
    b.cyl((bx, 0.0, top), 0.14, BANNER_W + 0.6, trim, segments=8, bevel=False, rot=(math.radians(90), "X"))
    b.box((bx, 0.0, top - 0.1 - BANNER_H / 2), (0.1, BANNER_W, BANNER_H), cloth, bevel=False)
    b.box((bx, 0.0, top - 0.34), (0.08, BANNER_W - 0.12, 0.5), trim, bevel=False)
    for i in range(4):
        u = -BANNER_W / 2 + BANNER_W * (i + 0.5) / 4
        b.cyl((bx, u, top - 0.1 - BANNER_H), BANNER_W / 8, 0.16, cloth, segments=8, bevel=False,
              rot=(math.radians(90), "Y"))
    paw_z = top - 0.1 - BANNER_H / 2 - 0.1
    b.cyl((bx, 0.0, paw_z), 0.46, 0.18, trim, segments=10, bevel=False, rot=(math.radians(90), "Y"),
          scale=(1.0, 0.86, 1.0))
    for i in range(4):
        a = math.radians(-54 + 36 * i)
        b.cyl((bx, -0.72 * math.sin(a), paw_z + 0.56 + 0.1 * math.cos(a)), 0.2, 0.18 + 0.02 * i, trim,
              segments=8, bevel=False, rot=(math.radians(90), "Y"))
    return [b.finalize(PREFIX + name + "_Card", mat), g.finalize(PREFIX + name + "_Card_Glow", mat)]


def theme_rbx_extras(name):
    def make():
        _cloth, _trim, _light, paid = THEMES[name]
        attributes = {"Theme": True, "ThemeId": name}
        if paid:
            attributes["Paid"] = True
        return {"attributes": attributes}
    return make


# -- the advent star (#2225) ----------------------------------------------------------------------------------------
STAR = "AdventStar"
STAR_Z = CEIL - 3.4                          # the star's middle: well over a standing player, clear of the ceiling
STAR_R, STAR_IN, STAR_T = 2.1, 0.95, 0.5     # outer and inner radius, thickness
GLOW_R, GLOW_IN, GLOW_T = 1.25, 0.56, 0.08   # the lit star on each face


def advent_star(b, g, x, y, z):
    """Two gold stars crossed at right angles round the vertical at (x, y, z), first point up, and on each of the
    four faces a smaller lit star just off the face."""
    for turn in (0.0, math.pi / 2):          # the first stands in the XZ plane (faces -Y), the second in YZ
        stand = Matrix.Rotation(turn, 3, "Z") @ Matrix.Rotation(math.pi / 2, 3, "X")
        b.star((x, y, z), STAR_R + 0.004 * (turn > 0), STAR_IN, STAR_T - 0.01 * (turn > 0), "gold_mid", rot=stand)
        for side in (1, -1):
            off = side * (STAR_T / 2 + GLOW_T / 2 + 0.02)
            at = (x - off * math.sin(turn), y - off * math.cos(turn), z)
            g.star(at, GLOW_R, GLOW_IN, GLOW_T, "gold_light", rot=stand)


def build_advent_star(mat):
    b, d, g = Builder(), Builder(), Builder()
    # the only part that collides: a round gold plate under the ceiling, as the themes' rail is
    b.cyl((0.0, 0.0, CEIL - 0.15), 0.7, 0.3, "gold_dark", segments=10, bevel=False)
    top = STAR_Z + STAR_R
    d.box((0.0, 0.0, (top + CEIL - 0.3) / 2), (0.12, 0.12, CEIL - 0.3 - top + 0.2), "gold_mid", bevel=False)
    advent_star(d, g, 0.0, 0.0, STAR_Z)
    return [_tris(b.finalize(PREFIX + STAR, mat)), _tris(d.finalize(PREFIX + STAR + "_Decor", mat)),
            _tris(g.finalize(PREFIX + STAR + "_Glow", mat))]


def advent_star_rbx_extras():
    return {"attributes": {"Theme": True, "ThemeId": STAR, "Event": "Advent"},
            "model_attributes": {"_Glow": {"Twinkle": True}}}


ASSETS = {PREFIX + n: (lambda mat, n=n: build_theme(n, mat), BUDGET) for n in THEMES}
EXTRAS = {PREFIX + n: theme_rbx_extras(n) for n in THEMES}
ASSETS[PREFIX + STAR] = (build_advent_star, 1200)
EXTRAS[PREFIX + STAR] = advent_star_rbx_extras
