"""CatPass spa themes (issue #1883): three dress-up sets for the spa room, won on the CatPass track.

A theme is one model the game parents to the plot at `SpotWallpaper` (the room's middle on the floor, the anchor
the Bubble Wallpaper uses), so it is built in the plot's own frame: everything hangs from a rail under the ceiling
or sits high on the two side walls. The game stands every spa in the walk-in plot (`CleanACat_Area_SpaPlotInside`,
48 wide), so the walls and the bay the banners hang in are read from that plot's numbers (issue 3084: the looks
were built for the old 36 wide room and their banners hung 6 studs off the walls). Nothing comes near the floor, the tubs, the counter or anything on the walls lower down, so
swapping a theme is one model out and one model in, with no other change to the room.

  CleanACat_Theme_Mint          free track: mint cloth, cream trim, sky lanterns
  CleanACat_Theme_Peach         paid track: peach cloth, cream trim, butter lanterns
  CleanACat_Theme_Lilac         paid track: lilac cloth, pearl trim, velvet lanterns
  CleanACat_Theme_Disco         Stylish Pack (#2361): night cloth, silver trim, pink lights, a mirror ball in the middle
  CleanACat_Theme_Royal         Royal Pack (#2361): berry cloth, gold trim, gold lights, a big gold crown in the middle

  CleanACat_Theme_Moonbeam      Cat Pass season 2 (#4803), free track: butter cloth, cream trim, sky lanterns, a moon
  CleanACat_Theme_Rainbow       season 2, paid track: sky cloth, white trim, flags and lanterns in five colours, a
                                rainbow between two clouds in the middle
  CleanACat_Theme_StarryNight   season 2, paid track: violet cloth, gold trim, gold lights, a gold crescent moon in
                                the middle with three stars hung under it

Each holds, in its three colours:
  - a rail under the ceiling down the room's middle (the one part that collides, as the Chandelier's plate does)
  - two bunting lines across the room over the middle, corner to corner, with a triangular flag at each knot
  - five round paper lanterns hung from the rail, lit inside
  - a cloth banner high on each side wall, with a scalloped bottom edge and a paw in the middle (a pack theme: a star)

No words anywhere: a theme is told by its colours and its shapes, so a young player reads it from a picture.

  CleanACat_Theme_AdventStar    door 24 of the advent calendar (#2225), kept for good: one big gold star hung from
                                a gold plate under the ceiling over the room's middle. Two stars crossed at right
                                angles, so it reads as a star from every side, each face with a smaller lit star
                                on it (`_Glow`, Twinkle) and a short gold cord to the plate. Nothing else. No Metal
                                on it (#4830, STAR_FACE).

No theme has Metal gold (#4830, #4859): under the ceiling it mirrors the grey blue room and reads olive brown. A gold
look is built in GOLD and GOLD_SHADE, plain in its pictures and lit in the game (palette.LIT_GOLD_ROOM), and what holds it
up (the long rail and the banners' posts) takes the cloth's colour, so no big piece glares at night.
"""

import math

from mathutils import Matrix, Vector

import palette
import plot
from common import Builder
from stations import _tris

PREFIX = "CleanACat_Theme_"
BUDGET = 2600
GOLD, GOLD_SHADE = palette.GOLD_PLAIN, palette.GOLD_PLAIN_DEEP      # never Metal here (#4859)

CEIL = plot.FLOOR + plot.INSIDE_WALL_H       # the ceiling's underside (the walk-in room's, 16 tall since issue 3607)
with plot.inside_layout():                   # (#3084) the walk-in plot, the room every spa is now
    X0, X1 = plot.ROOM_X                     # the side walls' inner faces
    _ROWS = sorted(plot.beam_rows())         # the ceiling's tie beams, each over a pilaster on both side walls
# the banners hang in the bay between the counter's beam (the row nearest the spot) and the next one back: on both
# side walls that bay is bare (the tier 2 swags hang in front of the counter's beam, the tier 3 shelves past the next)
_NEAR = min(range(len(_ROWS)), key=lambda i: abs(_ROWS[i]))
BANNER_Y = (_ROWS[_NEAR] + _ROWS[_NEAR + 1]) / 2
RAIL_H = 0.6                                 # the rail is deep enough for both bunting lines to meet it
RAIL_Z = CEIL - RAIL_H / 2
BUNTING_Z = (CEIL - 0.25, CEIL - 0.4)        # the two lines hang at different heights, so no two flags line up (the low
                                             # one clear of the crown band's and tie beam's undersides, #3084)
LANTERN_Z = CEIL - 2.1                       # a lantern's middle: well over a standing player
LANTERN_R = 0.78
BANNER_TOP = plot.FLOOR + 8.8                # the banner's rail: over the framed cats and everything else on a wall
BANNER_H, BANNER_W = 3.2, 2.6

# name: (cloth, trim, light, paid track)
THEMES = {
    "Mint": ("spa_mint", "spa_cream", "pastel_sky", False),
    "Peach": ("fur_apricot", "spa_cream", "pastel_butter", True),
    "Lilac": ("pastel_lilac", "pearl", "velvet_lilac", True),
    # the looks packs (#2361): the middle lantern gives way to the pack's centrepiece (CENTRE)
    "Disco": ("night_sky", "fur_silver", "neon_pink", False),
    "Royal": ("royal_berry", GOLD, GOLD_SHADE, False),
    # Cat Pass season 2, "Starry Nights" (#4803): each has its own emblem (EMBLEMS), the paid two a centrepiece too
    "Moonbeam": ("pastel_butter", "offwhite", "spa_sky", False),
    "Rainbow": ("spa_sky", "offwhite", "neon_pink", True),
    "StarryNight": ("aurora_violet", GOLD, GOLD_SHADE, True),
}
SEASONS = {"Moonbeam": 2, "Rainbow": 2, "StarryNight": 2}    # the Cat Pass season a look is won in (#4803)
# a look whose flags and lanterns run through more colours than its own three
BANDS = {"Rainbow": ("neon_pink", "fur_apricot", "pastel_butter", "spa_mint", "pastel_lilac")}
PACKS = {"Disco": "StylishPack", "Royal": "RoyalPack"}
CENTRE_Z = CEIL - 2.6                        # a centrepiece's middle: over a standing player, under the bunting


def _frame(cloth, trim):
    """The colour of what holds a look up, its rail and its banners' posts: the trim, or the cloth in a gold look."""
    return cloth if trim == GOLD else trim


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


STAR_UP = Matrix.Rotation(math.pi / 2, 3, "Z") @ Matrix.Rotation(math.pi / 2, 3, "X")   # a star on a wall facing +-X


def _moon(b, c, r, wide, depth, sw, turn=40.0, segments=9, rot=None):
    """A crescent moon in the XZ plane round c, horns open toward `turn` degrees, thin at both. Each piece a hair
    deeper than the one before, so no two share a face. `rot` turns the whole moon about c."""
    R0 = rot or Matrix.Identity(3)
    a0, step = math.radians(turn + 48), math.radians(264 / segments)
    for k in range(segments):
        t = a0 + step * (k + 0.5)
        w = wide * (0.22 + 0.78 * math.sin(math.pi * (k + 0.5) / segments))
        mid = r - w / 2
        at = R0 @ Vector((mid * math.cos(t), 0.0, mid * math.sin(t)))
        b.box((c[0] + at.x, c[1] + at.y, c[2] + at.z), (w, depth + 0.012 * (k % 3), step * r * 1.12), sw,
              rot=R0 @ Matrix.Rotation(-t, 3, "Y"), bevel=False)


TO_WALL = Matrix.Rotation(math.pi / 2, 3, "Z")        # the XZ plane turned to face along X, as a wall banner does


def _moon_emblem(b, x, y, z, trim):
    """Moonbeam's: a crescent moon."""
    _moon(b, (x, y, z), 0.86, 0.52, 0.18, trim, rot=TO_WALL)


def _cloud_emblem(b, x, y, z, trim):
    """Rainbow's: a round white cloud, three puffs on a flat foot, each its own depth."""
    flat = (math.radians(90), "Y")
    for i, (dy, dz, r) in enumerate(((0.0, 0.16, 0.56), (-0.52, -0.06, 0.38), (0.54, -0.04, 0.4))):
        b.cyl((x, y + dy, z + dz), r, 0.18 + 0.02 * i, trim, segments=12, bevel=False, rot=flat)
    b.box((x, y, z - 0.29), (0.26, 1.1, 0.3), trim, bevel=False)


def _night_emblem(b, x, y, z, trim):
    """Starry night's: three stars, a big one and two small, each its own depth. Not a star in a crescent's arms:
    that is a flag's and a faith's sign."""
    for i, (dy, dz, r) in enumerate(((0.12, 0.2, 0.66), (-0.7, -0.42, 0.34), (0.62, -0.66, 0.28))):
        b.star((x, y + dy, z + dz), r, r * 0.46, 0.18 + 0.02 * i, trim, rot=STAR_UP)


EMBLEMS = {"Moonbeam": _moon_emblem, "Rainbow": _cloud_emblem, "StarryNight": _night_emblem}


def _emblem(b, x, paw_z, trim, name, y=0.0):
    """The banner's emblem: a paw, or (#2361) for a pack theme a big star, since a paw seen from the side read as a
    footprint in the shop picture."""
    if name in PACKS:
        b.star((x, y, paw_z + 0.22), 0.78, 0.36, 0.18, trim, rot=STAR_UP)
        return
    if name in EMBLEMS:
        EMBLEMS[name](b, x, y, paw_z + 0.2, trim)
        return
    flat = (math.radians(90), "Y")
    b.cyl((x, y, paw_z), 0.46, 0.18, trim, segments=10, bevel=False, rot=flat, scale=(1.0, 0.86, 1.0))
    for i in range(4):                             # four toes over the pad
        a = math.radians(-54 + 36 * i)
        # neighbouring toes touch, so each is a hair thicker than the last: no two faces end up in one plane
        b.cyl((x, y - 0.72 * math.sin(a), paw_z + 0.56 + 0.1 * math.cos(a)), 0.2, 0.18 + 0.02 * i, trim,
              segments=8, bevel=False, rot=flat)


def _banner(b, g, side, cloth, trim, light, name=""):
    """A cloth banner high on one side wall: a post down from the rail, a rail, the cloth, scallops and a paw.
    It hangs flat on the wall in the bare bay at BANNER_Y, its post up through the crown band into the ceiling."""
    wall = X1 if side > 0 else X0
    y = BANNER_Y
    face = wall - side * 0.09                      # 0.09 off the wall, so the wallpaper stays behind it
    post_x = wall - side * 0.25                    # in the crown band's two rails, so it is held where it meets them
    flat = (math.radians(90), "Y")                 # a disc lying flat against the wall
    b.box((post_x, y, (BANNER_TOP + CEIL) / 2), (0.14, 0.14, CEIL - BANNER_TOP + 0.3), _frame(cloth, trim),
          bevel=False)
    b.cyl((face - side * 0.05, y, BANNER_TOP), 0.14, BANNER_W + 0.6, trim, segments=8, bevel=False,
          rot=(math.radians(90), "X"))
    b.box((face, y, BANNER_TOP - 0.1 - BANNER_H / 2), (0.1, BANNER_W, BANNER_H), cloth, bevel=False)
    b.box((face - side * 0.03, y, BANNER_TOP - 0.34), (0.08, BANNER_W - 0.12, 0.5), trim, bevel=False)
    for i in range(4):                             # the scalloped bottom edge, thicker than the cloth
        u = -BANNER_W / 2 + BANNER_W * (i + 0.5) / 4
        b.cyl((face, y + u, BANNER_TOP - 0.1 - BANNER_H), BANNER_W / 8, 0.16, cloth, segments=8, bevel=False,
              rot=flat)
    _emblem(b, face, BANNER_TOP - 0.1 - BANNER_H / 2 - 0.1, trim, name, y)
    # the rail glows along its length, so the banner is lit without anything covering the paw
    g.cyl((face - side * 0.05, y, BANNER_TOP), 0.1, BANNER_W + 0.9, light, segments=8, bevel=False,
          rot=(math.radians(90), "X"))


def _hang(d, top, sw):
    """A cord from the rail's underside down to `top`, the top of a centrepiece."""
    d.box((0.0, 0.0, (top + CEIL - RAIL_H) / 2 + 0.05), (0.1, 0.1, CEIL - RAIL_H - top + 0.3), sw, bevel=False)


def disco_ball(d, g, trim, light, x=0.0, cz=CENTRE_Z, hang=True):
    """Stylish Pack: a big faceted silver mirror ball over the room's middle, a ring of pink lights round its waist
    and a pink cap where its cord meets it. `x`, `cz` and `hang` place it elsewhere for the shop picture."""
    r = 1.15
    d.sphere((x, 0.0, cz), r, trim, segments=14, rings=8)
    if hang:
        _hang(d, cz + r - 0.05, trim)
    d.cyl((x, 0.0, cz + r - 0.02), 0.28, 0.2, light, segments=8, bevel=False)
    for k in range(10):                            # little lit squares on the facets, just off the ball
        a = math.radians(36 * k)
        for z, rr in ((0.0, r), (0.55, r * 0.86), (-0.55, r * 0.86)):
            if z != 0.0 and k % 2:
                continue
            at = (x + math.cos(a) * (rr + 0.03), math.sin(a) * (rr + 0.03), cz + z)
            g.box(at, (0.16, 0.16, 0.16), light, rot=Matrix.Rotation(a, 3, "Z"), bevel=False)


def royal_crown(d, g, trim, light, x=0.0, cz=CENTRE_Z, hang=True):
    """Royal Pack: a big gold crown hung over the room's middle: a band, five points with a ball on each, berry gems
    round the band and a lit gold floor inside the band. `x`, `cz` and `hang` place it elsewhere for the picture."""
    r, z0 = 1.05, cz - 0.4
    d.ring((x, 0.0, z0 + 0.25), r, 0.14, 0.5, trim, segments=14, bevel=False)
    for k in range(5):
        a = math.radians(72 * k - 90)
        at = (x + r * math.cos(a), r * math.sin(a), z0 + 0.45)
        d.pyramid(at, 0.42, 0.7, trim, rot=Matrix.Rotation(a + math.radians(45), 3, "Z"))
        d.sphere((at[0], at[1], at[2] + 0.72), 0.13, light, segments=8, rings=5)
        b_at = (x + math.cos(a + math.radians(36)) * (r + 0.04), math.sin(a + math.radians(36)) * (r + 0.04), z0 + 0.25)
        d.sphere(b_at, 0.12, "royal_berry", segments=8, rings=5)
    for k in range(4 if hang else 0):              # four cords from the points up to one cord, as a crown hangs
        a = math.radians(90 * k + 45)
        lo = ((r - 0.07) * math.cos(a), (r - 0.07) * math.sin(a), z0 + 0.42)   # its foot in the band
        top = cz + 1.3
        mid = ((lo[0]) / 2, (lo[1]) / 2, (lo[2] + top) / 2)
        length = math.sqrt(lo[0] ** 2 + lo[1] ** 2 + (top - lo[2]) ** 2)
        tilt = math.atan2(math.sqrt(lo[0] ** 2 + lo[1] ** 2), top - lo[2])
        rot = Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(-tilt, 3, "Y")
        d.box(mid, (0.06 + 0.004 * k, 0.06 + 0.004 * k, length), trim, rot=rot, bevel=False)
    if hang:
        _hang(d, cz + 1.3, trim)
    g.cyl((x, 0.0, z0 + 0.08), r - 0.07, 0.12, light, segments=14, bevel=False)    # a lit floor in the band


def rainbow_arch(d, g, trim, light, x=0.0, cz=CENTRE_Z, hang=True):
    """Rainbow (#4803): five bands in an arch, each end in a white cloud, hung over the room's middle by a cord to the
    top of the arch."""
    cols, t, n, foot = BANDS["Rainbow"], 0.19, 9, cz - 0.75
    for i, sw in enumerate(cols):
        r = 1.6 - i * (t - 0.01)
        for k in range(n):
            a = math.pi * (k + 0.5) / n
            mid = r - t / 2
            d.box((x + mid * math.cos(a), 0.0, foot + mid * math.sin(a)),
                  (t, 0.3 + 0.03 * i + 0.012 * (k % 2), math.pi / n * r * 1.04), sw,
                  rot=Matrix.Rotation(-a, 3, "Y"), bevel=False)
    for sx in (1, -1):
        for dx, dz, r in ((1.2, 0.0, 0.46), (0.84, -0.06, 0.32), (1.6, -0.06, 0.34)):
            d.sphere((x + sx * dx, 0.004 * sx, foot + dz), r, trim, segments=8, rings=4, scale=(1.0, 0.9, 0.82))
    if hang:
        _hang(d, foot + 1.55, trim)


def night_moon(d, g, trim, light, x=0.0, cz=CENTRE_Z, hang=True):
    """Starry night (#4803): a big gold crescent moon hung over the room's middle, three lit stars on cords of three
    lengths under it. No star in its arms (`_night_emblem`)."""
    _moon(d, (x, 0.0, cz + 0.1), 1.2, 0.64, 0.36, trim, turn=22.0, segments=11)
    stand = Matrix.Rotation(math.pi / 2, 3, "X")
    for dx, top, drop, r in ((-0.72, -0.7, 0.62, 0.3), (0.0, -1.0, 0.75, 0.38), (0.7, -0.74, 0.42, 0.27)):
        d.box((x + dx, 0.0, cz + top - drop / 2), (0.07, 0.07, drop + 0.2), trim, bevel=False)
        g.star((x + dx, 0.0, cz + top - drop - r * 0.7), r, r * 0.46, 0.2, light, rot=stand)
    if hang:
        _hang(d, cz + 1.18, trim)


CENTRES = {"Disco": disco_ball, "Royal": royal_crown, "Rainbow": rainbow_arch, "StarryNight": night_moon}


def build_theme(name, mat):
    cloth, trim, light, _paid = THEMES[name]
    cols = (cloth, trim, light)
    b, d, g = Builder(), Builder(), Builder()
    # the only part that collides: a rail under the ceiling, as the Chandelier's ceiling plate is
    b.box((0.0, 0.0, RAIL_Z), (X1 - X0 - 0.4, 0.34, RAIL_H), _frame(cloth, trim), bevel=False)
    for i, sy in enumerate((1, -1)):               # two bunting lines, corner to corner over the middle
        z = BUNTING_Z[i]
        knots = _cord(d, (X0 + 0.2, sy * 5.6), (X1 - 0.2, -sy * 5.6), z, cloth if i else trim)   # ends in the crown band
        flags = BANDS.get(name, cols)
        _flags(d, knots, z, flags[i:] + flags[:i])
    centre = CENTRES.get(name)
    for i in range(5):                             # a line of lanterns hung from the rail
        if centre and i == 2:
            centre(d, g, trim, light)              # (#2361) a pack's centrepiece in the middle one's place
            continue
        paper = BANDS[name][i] if name in BANDS else cloth
        _lantern(d, g, ((i - 2) * 6.4, 0.0, LANTERN_Z), paper, trim, light)
    for side in (1, -1):
        _banner(d, g, side, cloth, trim, light, name)
    return [_tris(b.finalize(PREFIX + name, mat)), _tris(d.finalize(PREFIX + name + "_Decor", mat)),
            _tris(g.finalize(PREFIX + name + "_Glow", mat))]


def build_card(name, mat):
    """Not an asset: a compact posy of the theme for its shop picture (buy_art), since the theme itself is as wide
    as the room and would draw as a thin line. One banner, one lantern and a short bunting line, around the origin."""
    cloth, trim, light, _paid = THEMES[name]
    cols = (cloth, trim, light)
    b, g = Builder(), Builder()
    b.box((0.0, 0.0, 3.4), (5.6, 0.3, 0.5), _frame(cloth, trim), bevel=False)  # the rail, cut to the picture
    knots = _cord(b, (-2.5, 0.0), (2.5, 0.0), 3.26, cloth)
    _flags(b, knots[1:-1:2], 3.26, BANDS.get(name, cols))
    x, z = 1.7, 1.6
    r = LANTERN_R
    if name in CENTRES:                                                        # (#2361) the pack's centrepiece
        CENTRES[name](b, g, trim, light, x=x, cz=z + 0.2, hang=False)
        b.box((x, 0.0, (z + 1.6 + 3.15) / 2), (0.09, 0.09, 3.15 - z - 1.5), trim, bevel=False)
    else:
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
    _emblem(b, bx, top - 0.1 - BANNER_H / 2 - 0.1, trim, name)
    return [b.finalize(PREFIX + name + "_Card", mat), g.finalize(PREFIX + name + "_Card_Glow", mat)]


def theme_rbx_extras(name):
    def make():
        _cloth, trim, _light, paid = THEMES[name]
        if trim == GOLD:                           # its gold is lit in the game (#4859)
            import rbx_export  # here, not at the top: rbx_export needs bpy, and this file's numbers are read without it
            rbx_export.SWATCH_LOOKS[PREFIX + name] = palette.LIT_GOLD_ROOM
        attributes = {"Theme": True, "ThemeId": name}
        if paid:
            attributes["Paid"] = True
        if name in PACKS:                          # sold in a looks pack (#2361)
            attributes["Pack"] = PACKS[name]
        if name in SEASONS:                        # won in a later Cat Pass season (#4803)
            attributes["Season"] = SEASONS[name]
        return {"attributes": attributes}
    return make


# -- the advent star (#2225) ----------------------------------------------------------------------------------------
STAR = "AdventStar"
STAR_Z = CEIL - 3.4                          # the star's middle: well over a standing player, clear of the ceiling
STAR_R, STAR_IN, STAR_T = 2.1, 0.95, 0.5     # outer and inner radius, thickness
GLOW_R, GLOW_IN, GLOW_T = 1.25, 0.56, 0.08   # the lit star on each face
# (#4830) The star was `gold_mid`, which Roblox draws as Metal: it mirrors the grey blue room and read dull brown. The
# room's own light is so blue up here that a plain gold only gets to khaki, so the two stars are lit. A lit part shows
# about three times brighter than its swatch, so these are deep golds that come out as the card's yellow gold, and two
# of them, so the star crossing in front still has an edge. The cord and the plate were plain gold, which the Studio look
# showed olive by day and brown at night, so they are lit too (#4859).
STAR_FACE = ("gold_dark", "fur_croissant_dark")


def advent_star(b, g, x, y, z):
    """Two gold stars crossed at right angles round the vertical at (x, y, z), first point up, and on each of the
    four faces a smaller lit star just off the face."""
    for turn in (0.0, math.pi / 2):          # the first stands in the XZ plane (faces -Y), the second in YZ
        stand = Matrix.Rotation(turn, 3, "Z") @ Matrix.Rotation(math.pi / 2, 3, "X")
        b.star((x, y, z), STAR_R + 0.004 * (turn > 0), STAR_IN, STAR_T - 0.01 * (turn > 0), STAR_FACE[turn > 0],
               rot=stand)
        for side in (1, -1):
            off = side * (STAR_T / 2 + GLOW_T / 2 + 0.02)
            at = (x - off * math.sin(turn), y - off * math.cos(turn), z)
            g.star(at, GLOW_R, GLOW_IN, GLOW_T, "gold_light", rot=stand)


def build_advent_star(mat):
    b, d, g = Builder(), Builder(), Builder()
    # the only part that collides: a round gold plate under the ceiling, as the themes' rail is
    b.cyl((0.0, 0.0, CEIL - 0.15), 0.7, 0.3, GOLD, segments=10, bevel=False)
    top = STAR_Z + STAR_R
    d.box((0.0, 0.0, (top + CEIL - 0.3) / 2), (0.12, 0.12, CEIL - 0.3 - top + 0.2), GOLD, bevel=False)
    advent_star(d, g, 0.0, 0.0, STAR_Z)
    return [_tris(b.finalize(PREFIX + STAR, mat)), _tris(d.finalize(PREFIX + STAR + "_Decor", mat)),
            _tris(g.finalize(PREFIX + STAR + "_Glow", mat))]


def advent_star_rbx_extras():
    import rbx_export  # here, not at the top: rbx_export needs bpy, and this file's numbers are read without it
    rbx_export.SWATCH_MATERIALS[PREFIX + STAR] = {sw: "Neon" for sw in STAR_FACE}
    rbx_export.SWATCH_LOOKS[PREFIX + STAR] = palette.LIT_GOLD_ROOM
    return {"attributes": {"Theme": True, "ThemeId": STAR, "Event": "Advent"},
            "model_attributes": {"_Glow": {"Twinkle": True}}}


ASSETS = {PREFIX + n: (lambda mat, n=n: build_theme(n, mat), BUDGET) for n in THEMES}
EXTRAS = {PREFIX + n: theme_rbx_extras(n) for n in THEMES}
ASSETS[PREFIX + STAR] = (build_advent_star, 1200)
EXTRAS[PREFIX + STAR] = advent_star_rbx_extras
