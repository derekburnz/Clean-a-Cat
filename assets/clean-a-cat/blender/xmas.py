"""Winter Bells (#2052, Design's christmas-bells.md, Derek 2026-12-08): the town's winter dressing and the five spa
looks bought with bells.

  CleanACat_Area_TownWinter   placed at the town ring's own pivot (the fountain's middle), shown while the event
                              runs. Since #2173 it makes the square a snowy town circle: a big lit tree, about 52
                              tall, stands in the very middle on a snow mound over the pool, its tiers closed
                              round the fountain so none of it shows (the main object, with `_Tree_Glow`: bulbs
                              and the star), presents round the mound, snow over the island, the grass, the hills,
                              the hedges and every tree top and three snow cats on the island (`_Snow_Decor`),
                              green garlands with bulbs from lantern post to lantern post round the island and
                              candy cane stripes on those posts, and string lights from lamp post to lamp post
                              round the square and across every walk (`_Lights_Decor`, `_Lights_Glow`). Both
                              `_Glow` Models have Twinkle = true for Motion-FX's slow twinkle. The paths stay clear.
                              Since issue 2365 the street's own pieces wear winter too (`winter_kit.street`, read
                              from `town.PLACED`): `_Street_Decor`, `_Street_Glow` (Twinkle) and `_Windows_Glow`
                              (the cottages' warm panes, steady). The spa fronts and the stalls get their own
                              layers in `winter_dress.py`.

The spa looks are built in the walk-in plot's frame (CleanACat_Area_SpaPlotInside, pivot at the plot's pivot): the
game puts a look at the plot's pivot. Root attributes Theme true, ThemeId, Event "Christmas" and Plots (the plots it
fits). Every `_Glow` child Model has Twinkle = true.

  CleanACat_Theme_Wreath              a holly wreath with a red bow on the front wall right of the entrance, over
                                      the pot (fits the big and walk-in plots: their fronts are the same)
  CleanACat_Theme_StringLights        a line of bulbs under the roof's front eave, hooked into the front wall's top,
                                      over the awnings and the sign, and (issue 3034) bulbs up every gable edge of
                                      the roof boards (big and walk-in)
  CleanACat_Theme_SnowyRoof           (issue 3034) round snow drifts with the roof colour between them, a rolled
                                      edge over each eave, a ridge cap and icicles along the front eave (walk-in);
                                      `CleanACat_Theme_SnowyRoof_Big` for the big plot
  CleanACat_Theme_LitTree             a small lit tree in a pink pot with two presents, in the lobby left of the
                                      counter's pickup end (walk-in)
  CleanACat_Theme_GingerbreadCounter  gingerbread fronts with white icing and candy buttons over the counter's lobby
                                      side panels, one child Model a place: the main object is the pickup place,
                                      `_Place1` to `_Place6` the others, each with the attribute Place, so the game
                                      shows a place's front only while that counter place stands (walk-in)
"""

import math

from mathutils import Matrix, Vector

import gates
import plot
import town
import winter_kit
from common import Builder
from stations import _tris

AREA = "CleanACat_Area_TownWinter"
PREFIX = "CleanACat_Theme_"
SNOW = "spa_tile"
BULBS = ("shirt_red", "gold_light", "fur_emerald", "eye_sky", "neon_pink")


def _bar(b, p0, p1, t, sw):
    """A thin straight block from p0 to p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    q = d.to_track_quat("X", "Z")
    b.box(tuple((p0 + p1) / 2), (d.length + t * 0.5, t, t), sw, bevel=False, rot=q.to_matrix())


def _swag(b, g, a, c, z, sag, n, k0=0, t=0.09, size=0.26, sw="fur_charcoal", pieces=None):
    """A sagging cord from a to c (x, y) hung at height z in `pieces` straight pieces (n when left out), n bulbs
    under it, each under the cord's own piece at (i + 0.5) / n of the way (issue 3652, as winter_kit.swag). Returns
    the next bulb number."""
    m_ = pieces or n

    def on_curve(s):
        return Vector((a[0] + (c[0] - a[0]) * s, a[1] + (c[1] - a[1]) * s, z - sag * 4 * s * (1 - s)))

    pts = [on_curve(i / m_) for i in range(m_ + 1)]
    for i in range(m_):
        _bar(b, pts[i], pts[i + 1], t, sw)
    for i in range(n):
        s = (i + 0.5) / n
        j = min(int(s * m_), m_ - 1)
        m = pts[j].lerp(pts[j + 1], s * m_ - j)
        zc = m.z - t / 2 - size * 0.6 + 0.03 - 0.004 * (i % 2)     # the bulb's top tucked into the cord
        g.box((m.x, m.y, zc), (size, size, size * 1.2), BULBS[(k0 + i) % len(BULBS)],
              bevel=False)
    return k0 + n


# -- the town's winter dressing -----------------------------------------------------------------------------------
TREE_AT = (0.0, 0.0)               # radius and bearing: the very middle, over the fountain (#2173)
# The town's tree (#2173, redrawn for issue 2324): tiers (r0, r1, z0, h). A tier is three plain cylinder steps, since
# a cone reaches Roblox as stacked cylinders anyway (rbx_export._cyl_parts) and this way the Blender look is the
# Roblox look. What makes it a fir and not a stack of plates: every tier is one green, its steps grow taller toward
# the top, it starts well under the top of the tier below (a saw tooth outline), and a ring of drooping bough tips
# with snow on them breaks its bottom edge. The low tiers are wide enough to close round the fountain: the tub's
# ends (7.8 out, up to 9.3), the gold cat (to about 15.5) and the bubbles (to 21.6, at most 7.6 out).
MOUND = ((15.2, 2.6), (14.0, 4.2))      # the snow mound over the pool: radius, top
TIERS = ((15.0, 9.4, 4.0, 9.2), (13.2, 8.0, 10.9, 8.8), (11.4, 6.6, 17.6, 8.4), (9.5, 5.2, 24.0, 8.0),
         (7.6, 3.8, 30.1, 7.5), (5.6, 2.4, 35.8, 7.0), (3.7, 0.8, 41.0, 6.6))
STEPS = ((0.0, 0.26, 0.0), (0.26, 0.60, 0.42), (0.60, 1.0, 1.0))    # a tier's steps: from, to (of its height), taper
TIER_GREENS = ("leaf_dark", "fur_emerald")
GARLAND_TIERS = (0, 1, 2)               # tiers with a gold garland round the middle step. Not 3 and 4 (issue 2800,
#                                         Derek 2026-12-10): their middle steps reach past the boughs of the tier above,
#                                         so from above their garland showed between those boughs as a ring that read as
#                                         something clipping through the tree; the lower garlands are covered from above
BOUGH_DROOP = math.radians(16.0)
SNOW_CLEAR = 0.08                       # studs a bough's snow top stays above the tier's first green step (issue 3418)
TREE_TOP = TIERS[-1][2] + TIERS[-1][3]
SNOW_CATS = (0.0, 120.0, 240.0)         # bearings on the island, 18 out, between the benches
PRESENTS = (("spa_bubblegum", "gold_mid", 2.2), ("pastel_sky", "offwhite", 1.7), ("pastel_butter", "shirt_red", 1.4),
            ("fur_emerald", "gold_light", 1.9), ("shirt_red", "offwhite", 1.5), ("pastel_lilac", "gold_mid", 1.3))
CONES = ((4.6, 0.7, 1.6, 5.6), (3.8, 0.5, 5.2, 4.8), (3.0, 0.4, 8.6, 4.2), (2.1, 0.2, 11.6, 3.8))   # r0, r1, z0, h


CONE_BANDS = 3          # a cone this tapered reaches Roblox as three stacked cylinders (rbx_export._cyl_parts)
BAND_OVERLAP = 0.05     # each band but the top reaches this far (times k) into the one above: no shared planes
BULB_BURY = 0.012       # how far a bulb's back sits inside its band's flat sides, the shallowest spot on 12 sides


def big_tree(b, g, x, y, z, k=1.0, presents=True, bands=False):
    """A Christmas tree standing at (x, y, z): a cream pot with a gold band, four green cones, bulbs on the cones'
    skins and a gold star on top (bulbs and star in g). `k` scales it.

    bands=True (the lit tree spa look, issue 2460) builds each cone as the three plain cylinder bands Roblox draws
    for it, and seats every bulb on the side of the band at its height: on a smooth cone the bulbs over a band's
    middle floated off the narrower band in Roblox and the ones low in a band were buried in it. The shop card
    keeps the smooth cones its uploaded picture was drawn from."""
    b.cyl_base((x, y, z - 0.02), 1.7 * k, 1.1 * k, "spa_cream", segments=12, bevel=False, radius2=1.9 * k)
    b.cyl_base((x, y, z + 0.75 * k), 1.88 * k, 0.22 * k, "gold_mid", segments=12, bevel=False)
    b.cyl_base((x, y, z + 1.0 * k), 0.55 * k, 1.0 * k, "dark_wood", segments=8, bevel=False)
    n = 0
    half = 0.18 * k
    for i, (r0, r1, z0, h) in enumerate(CONES):
        green = ("leaf_dark", "fur_emerald")[i % 2]
        if bands:
            for m in range(CONE_BANDS):
                over = BAND_OVERLAP * k if m < CONE_BANDS - 1 else 0.0
                b.cyl_base((x, y, z + (z0 + h * m / CONE_BANDS) * k), (r0 + (r1 - r0) * (m + 0.5) / CONE_BANDS) * k,
                           h / CONE_BANDS * k + over, green, segments=12, bevel=False)
        else:
            b.cyl_base((x, y, z + z0 * k), r0 * k, h * k, green, segments=12, bevel=False, radius2=r1 * k)
        for j in range(9 - 2 * i):                    # bulbs on the cone's skin, a ring round its lower half
            a = 2 * math.pi * (j + 0.5 * i) / (9 - 2 * i)
            s = 0.3 + 0.12 * (j % 2)
            if bands:                                 # on a band's side, its back just inside the flat sides, and
                s = 0.5 if j % 2 else 0.2             # well clear of the band's ends (a face near another flickers)
                m = min(int(s * CONE_BANDS), CONE_BANDS - 1)
                rb = (r0 + (r1 - r0) * (m + 0.5) / CONE_BANDS) * k
                rr = rb * math.cos(math.pi / 12) + half - BULB_BURY
            else:
                rr = (r0 + (r1 - r0) * s) * k + 0.08 * k
            g.box((x + rr * math.cos(a), y + rr * math.sin(a), z + (z0 + h * s) * k), (0.36 * k, 0.36 * k, 0.36 * k),
                  BULBS[n % len(BULBS)], bevel=False, rot=Matrix.Rotation(a, 3, "Z"))
            n += 1
    top = z + (CONES[-1][2] + CONES[-1][3]) * k
    g.star((x, y, top + 0.4 * k), 1.0 * k, 0.45 * k, 0.35 * k, "gold_light", rot=(math.pi / 2, "X"))
    if presents:
        for j, (sw, rib, d, ang, s) in enumerate((("spa_bubblegum", "gold_mid", 2.9, 200, 1.1),
                                                   ("pastel_sky", "offwhite", 2.8, 250, 0.9),
                                                   ("pastel_butter", "shirt_red", 3.0, 300, 0.8))):
            a = math.radians(ang)
            px, py = x + d * k * math.cos(a), y + d * k * math.sin(a)
            R = Matrix.Rotation(a + 0.3, 3, "Z")
            b.box_base((px, py, z - 0.02 + 0.003 * j), (s * k, s * k, s * k), sw, bevel=False, rot=R)
            b.box_base((px, py, z - 0.01 + 0.003 * j), (s * k + 0.04, 0.2 * k, s * k + 0.03), rib, bevel=False, rot=R)
            b.box_base((px, py, z - 0.005 + 0.003 * j), (0.2 * k, s * k + 0.06, s * k + 0.05), rib, bevel=False, rot=R)


def _tier(b, g, snow, i, n0):
    """One tier of the town's tree: three green steps, bough tips round the bottom one with snow on each and a bulb
    under each, and a gold garland in zigzag round the middle one. Returns the next bulb number."""
    r0, r1, tz, h = TIERS[i]
    green = TIER_GREENS[i % 2]
    radii = []
    for j, (fa, fb, taper) in enumerate(STEPS):
        r = r0 + (r1 - r0) * taper
        radii.append(r)
        b.cyl_base((0, 0, tz + h * fa - (0.3 if j else 0.0)), r, h * (fb - fa) + (0.3 if j else 0.0), green, segments=16,
                   bevel=False)
    # the boughs: square blocks set corner out and tipped down, so the tier's edge is a ring of points
    tips = max(5, round(r0 * 1.05))
    side = 2 * math.pi * r0 / tips * 0.66
    thick = h * STEPS[0][1] * 0.8
    zc = tz + h * STEPS[0][1] * 0.5
    rc = r0 * math.cos(math.pi / 16) - side * 0.12
    for j in range(tips):
        a = 2 * math.pi * (j + 0.5 * (i % 2)) / tips
        R = Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(BOUGH_DROOP, 3, "Y")
        out, up = R @ Vector((1, 0, 0)), R @ Vector((0, 0, 1))
        c = Vector((rc * math.cos(a), rc * math.sin(a), zc))
        b.box(tuple(c), (side, side, thick), green, bevel=False, rot=R @ Matrix.Rotation(math.pi / 4, 3, "Z"))
        s = c + up * (thick / 2 + 0.08) + out * (side * 0.12)                    # snow lying on the bough
        # The snow's top must clear the tier's first step all over: that step is a flat green top (at 0.26 of the
        # tier's height) wider than the bough, and the drooping bough's cap dips under it at its outer end, so a
        # thin green wedge cut across the snow on every tier (issue 3418). Thicken the cap upward by what its lowest
        # top corner is short, the bottom stays where it was, sunk into the bough.
        w = side * 0.8
        Rs = R @ Matrix.Rotation(math.pi / 4, 3, "Z")
        low = min((s + up * 0.18 + Rs @ Vector((ca * w / 2, cb * w / 2, 0))).z for ca in (-1, 1) for cb in (-1, 1))
        lift = max(0.0, tz + h * STEPS[0][1] + SNOW_CLEAR - low)
        snow.box(tuple(s + up * (lift / 2)), (w, w, 0.36 + lift), SNOW, bevel=False, rot=Rs)
        size = 0.85 if r0 > 8 else 0.65
        u = c + out * (side * 0.42) - up * (thick / 2 + size * 0.6 - 0.14)       # a bulb hung under its point
        g.box(tuple(u), (size, size, size * 1.2), BULBS[(n0 + j) % len(BULBS)], bevel=False, rot=Matrix.Rotation(a, 3, "Z"))
    if i in GARLAND_TIERS:                                 # the garland: sunk into the middle step's flat sides
        swags = 2 * max(4, round(radii[1] * 0.75))
        zg = tz + h * (STEPS[1][0] + STEPS[1][1]) / 2
        rg = radii[1] * math.cos(math.pi / 16) / math.cos(math.pi / swags) + 0.02
        pts = [Vector((rg * math.cos(2 * math.pi * j / swags), rg * math.sin(2 * math.pi * j / swags),
                       zg + (0.38 if j % 2 else -0.38) * h / 9.0)) for j in range(swags)]
        for j in range(swags):
            _bar(b, pts[j], pts[(j + 1) % swags], 0.34, "gold_mid")
    return n0 + tips


def town_tree(b, g, snow=None):
    """The town circle's big tree (#2173, redrawn for issue 2324), at the pivot: a snow mound over the pool, seven
    tiers of fir boughs with snow on their tips, a bulb under every tip, gold garlands, a tall gold star, and
    presents round the mound on the island. `snow` takes the boughs' snow (the main object when left out)."""
    snow = snow or b
    z0 = town.Z_ISLAND - 0.1
    for r, top in MOUND:
        b.cyl_base((0, 0, z0), r, top - z0, SNOW, segments=24, bevel=False)
        z0 = top - 0.2
    n = 0
    for i in range(len(TIERS)):
        n = _tier(b, g, snow, i, n)
    b.cyl_base((0, 0, TREE_TOP - 0.35), TIERS[-1][1] + 0.5, 0.7, SNOW, segments=8, bevel=False)      # snow on the tip
    b.cyl_base((0, 0, TREE_TOP + 0.2), 0.34, 2.6, "gold_mid", segments=8, bevel=False)             # the star's stem
    g.star((0, 0, TREE_TOP + 4.0), 3.4, 1.5, 1.0, "gold_light", rot=(math.pi / 2, "X"))
    zi = town.Z_ISLAND + 0.06                              # presents, three by each of three sides of the mound
    k = 0
    for brg in (60.0, 180.0, 300.0):
        for d, dr in ((-5.5, 16.9), (0.0, 17.2), (5.5, 16.7)):
            sw, rib, s = PRESENTS[k % len(PRESENTS)]
            px, py = town.at(dr, brg + d)
            R = Matrix.Rotation(town.facing(brg + d) + 0.3 * (k % 3 - 1), 3, "Z")
            e = 0.003 * k
            b.box_base((px, py, zi - e), (s, s, s), sw, bevel=False, rot=R)
            b.box_base((px, py, zi + 0.01 - e), (s + 0.06, 0.24, s + 0.05), rib, bevel=False, rot=R)
            b.box_base((px, py, zi + 0.02 - e), (0.24, s + 0.1, s + 0.09), rib, bevel=False, rot=R)
            k += 1


def _snow_cat(b, x, y, z, bearing):
    """A snow cat (our snowman): two snow balls, cat ears, coal eyes, a pink nose and a red scarf, looking out from
    the middle along `bearing`."""
    R = Matrix.Rotation(town.facing(bearing) + math.pi, 3, "Z")
    m = Matrix.Translation((x, y, z)) @ R.to_4x4()

    def p(lx, ly, lz):
        return tuple(m @ Vector((lx, ly, lz)))

    b.sphere(p(0, 0, 1.25), 1.6, SNOW, segments=10, rings=6, scale=(1.0, 1.0, 0.88), rot=R)
    b.sphere(p(0, 0, 3.35), 1.15, SNOW, segments=10, rings=6, scale=(1.08, 1.0, 0.92), rot=R)
    b.cyl(p(0, 0, 2.5), 1.0, 0.4, "shirt_red", segments=10, bevel=False)
    b.box(p(0.55, -0.95, 2.0), (0.45, 0.22, 1.0), "shirt_red", bevel=False, rot=R)
    for sx in (1, -1):
        b.pyramid(p(sx * 0.62, 0.0, 4.15), 0.7, 0.75, SNOW, rot=R)
        b.box(p(sx * 0.42, -1.04, 3.55), (0.2, 0.14, 0.3), "fur_charcoal", bevel=False, rot=R)
    b.box(p(0, -1.12, 3.22), (0.24, 0.14, 0.17), "nose_bubblegum", bevel=False, rot=R)


def _snow(b):
    # the island: out over its lawn's edge onto the curb, so no green rim shows
    b.cyl_base((0, 0, town.Z_ISLAND - 0.3), town.ISLAND_R + 0.4, 0.38, SNOW, segments=32, bevel=False)
    for x, y, pz in town.PLACED["posts"]:                                                # a drift at every post
        b.cyl_base((x, y, pz + 0.02), 1.3, 0.34, SNOW, segments=8, bevel=False, radius2=0.8)
    for brg in SNOW_CATS:
        x, y = town.at(town.BENCH_R, brg)
        _snow_cat(b, x, y, town.Z_ISLAND, brg)
    # top 0.08 over the grass, and out over the far ground past the map's edge, so no green rim shows
    b.cyl_base((0, 0, -0.6), town.FAR_GROUND_R + 1.0, 0.68, SNOW, segments=64, bevel=False)
    # the lawns' mown stripes step up to 0.12 (town.LAWN_RINGS): one plate over them all, under the promenade
    b.cyl_base((0, 0, -0.26), town.LAWN_RINGS[0][0] - 0.2, 0.46, SNOW, segments=48, bevel=False)
    for k in range(1, town.PLOTS + 1):                                                   # the hills, all white
        brg = town.plot_bearing(k)
        for d, r, rad, h in town.HILLS:
            x, y = town.at(r, brg + d)
            b.sphere((x, y, -h * 0.25), rad * 1.012, SNOW, segments=12, rings=6, scale=(1.0, 0.8, h / rad))
    # the far ring of hills; the lavender peaks behind them stay as they are
    for x, y, along, across, rise, turn in town.far_hills()[0]:
        town._mound(b, x, y, along * 1.012, across * 1.012, rise * 1.012, turn, SNOW)
    for x, y, top, length, depth, turn in town.PLACED["hedges"]:
        b.box_base((x, y, top - 0.12), (length + 0.3, depth + 0.3, 0.42), SNOW, bevel=False,
                   rot=Matrix.Rotation(math.radians(turn), 3, "Z"))
    for x, y, cz, r in town.PLACED["trees"]:
        b.sphere((x, y, cz + 0.62 * r), 0.82 * r, SNOW, segments=8, rings=5, scale=(1.0, 1.0, 0.5))
    for x, y, top, w, d, rise, turn in town.PLACED["roofs"]:                             # a slab on each roof slope
        run = d / 2 + 0.6
        slope, pitch = math.hypot(run, rise), math.atan2(rise, run)
        m = Matrix.Translation((x, y, top)) @ Matrix.Rotation(turn, 4, "Z")
        for sy in (1, -1):
            R = Matrix.Rotation(turn, 3, "Z") @ Matrix.Rotation(-sy * pitch, 3, "X")
            c = m @ Vector((0, sy * run * 0.42, rise * 0.58)) + R @ Vector((0, 0, 0.12))
            b.box(tuple(c), (w + 1.0, slope * 0.8, 0.5), SNOW, bevel=False, rot=R)


def _lights(b, g):
    """String lights hung at 8.4 from the lamp posts by every walk: across the walk, and along the square's edge to
    the next walk's lamp."""
    z = 8.4
    posts = []
    for k in range(1, town.PLOTS + 1):
        brg = town.plot_bearing(k)
        posts.append([town.at(town.SQUARE_R + 2.0, brg, sx * (town.WALK_W / 2 + 1.5)) for sx in (1, -1)])
    n = 0
    for k in range(town.PLOTS):
        a, c = posts[k]
        n = _swag(b, g, a, c, z, 1.0, 10, n, pieces=5)
        nxt = posts[(k + 1) % town.PLOTS]
        # the post nearer this walk's neighbour: the one of the next pair closest to c
        far = min(nxt, key=lambda p: (p[0] - c[0]) ** 2 + (p[1] - c[1]) ** 2)
        near = min((a, c), key=lambda p: (p[0] - far[0]) ** 2 + (p[1] - far[1]) ** 2)
        n = _swag(b, g, near, far, z, 2.0, 18, n, pieces=9)
    # the town circle (#2173): a green garland with bulbs from lantern post to lantern post round the island, and
    # candy cane stripes on every post
    posts = town.PLACED["posts"]
    for i, (x, y, pz) in enumerate(posts):
        nx, ny, _ = posts[(i + 1) % len(posts)]
        n = _swag(b, g, (x, y), (nx, ny), pz + town.POST_H - 0.25, 1.0, 8, n, t=0.3, size=0.42, sw="leaf_dark",
                   pieces=4)
        b.box_base((x, y, pz + 0.38), (0.48, 0.48, town.POST_H - 1.28), "offwhite", bevel=False)   # up into the collar
        for j in range(5):
            b.box_base((x, y, pz + 0.9 + 1.15 * j), (0.56, 0.56, 0.5), "shirt_red", bevel=False)


def build_town_winter(mat):
    town._greens(Builder(), Builder(), Builder())          # where the town put its trees, lamps and hedges
    t, tg = Builder(), Builder()
    s, lc, lg = Builder(), Builder(), Builder()
    town_tree(t, tg, s)
    _snow(s)
    _lights(lc, lg)
    st, sg, sw = Builder(), Builder(), Builder()           # the streets' dress (issue 2365, winter_kit.py)
    winter_kit.street(st, sg, sw)
    return [_tris(t.finalize(AREA, mat, bevel=0)), _tris(tg.finalize(AREA + "_Tree_Glow", mat, bevel=0)),
            _tris(s.finalize(AREA + "_Snow_Decor", mat, bevel=0)), _tris(lc.finalize(AREA + "_Lights_Decor", mat, bevel=0)),
            _tris(lg.finalize(AREA + "_Lights_Glow", mat, bevel=0)),
            _tris(st.finalize(AREA + "_Street_Decor", mat, bevel=0)), _tris(sg.finalize(AREA + "_Street_Glow", mat, bevel=0)),
            _tris(sw.finalize(AREA + "_Windows_Glow", mat, bevel=0))]


def town_winter_rbx_extras():
    x, y = town.at(*TREE_AT)
    return {"attributes": {"Event": "Christmas"},
            "attachments": [(AREA, "Tree", Matrix.Translation((x, y, town.Z_SQUARE)))],
            "model_attributes": {"_Tree_Glow": {"Twinkle": True}, "_Lights_Glow": {"Twinkle": True},
                                 "_Street_Glow": {"Twinkle": True}}}


# -- the spa looks ------------------------------------------------------------------------------------------------
def _front():
    """(the front wall's outer face y, the roof slab's underside z) in the current plot layout."""
    return plot.ROOM_Y[0] - plot.WALL_T, plot.FLOOR + plot.WALL_H - 0.03


WREATH_AT = (10.8, 6.0)            # right of the entrance, over the pot, under the awning


def wreath(b, g, x, y, z, k=1.0):
    """A holly wreath facing -Y with its back on a wall at y: twelve leafy balls on a ring, a red bow at the bottom,
    red berries round it and a gold hook."""
    yc = y - 0.25 * k
    for j in range(12):
        a = 2 * math.pi * j / 12
        b.sphere((x + 0.85 * k * math.cos(a), yc + 0.003 * (j % 2), z + 0.85 * k * math.sin(a)), 0.38 * k,
                 ("leaf_dark", "fur_emerald")[j % 2], segments=8, rings=5, scale=(1.0, 0.7, 1.0))
    for j in range(6):
        a = 2 * math.pi * (j + 0.5) / 6 + 0.3
        b.sphere((x + 0.92 * k * math.cos(a), yc - 0.22 * k, z + 0.92 * k * math.sin(a)), 0.11 * k, "shirt_red",
                 segments=6, rings=4)
    for sx in (1, -1):
        b.sphere((x + sx * 0.32 * k, yc - 0.32 * k, z - 0.9 * k), 0.28 * k, "shirt_red", segments=8, rings=5,
                 scale=(1.2, 0.5, 0.8))
        b.box((x + sx * 0.18 * k, yc - 0.3 * k, z - 1.35 * k), (0.16 * k, 0.08 * k, 0.6 * k), "shirt_red", bevel=False,
              rot=Matrix.Rotation(math.radians(sx * 15), 3, "Y"))
    b.box((x, yc - 0.36 * k, z - 0.9 * k), (0.22 * k, 0.12 * k, 0.22 * k), "nose_brick", bevel=False)
    b.box((x, y - 0.06, z + 1.15 * k), (0.12 * k, 0.12, 0.5 * k), "gold_mid", bevel=False)   # the hook
    g.box((x, yc - 0.42 * k, z - 0.9 * k), (0.1 * k, 0.04 * k, 0.1 * k), "gold_light", bevel=False)   # a glint


def build_wreath(mat):
    y, _ = _front()
    b, g = Builder(), Builder()
    wreath(b, g, WREATH_AT[0], y, plot.FLOOR + WREATH_AT[1])
    return [_tris(b.finalize(PREFIX + "Wreath", mat, bevel=0)), _tris(g.finalize(PREFIX + "Wreath_Glow", mat, bevel=0))]


LIGHTS_Y, LIGHTS_Z = -0.42, -0.33  # in front of the front wall's face under the eave, and under the walls' top


def build_string_lights(mat):
    y, _ = _front()
    top = plot.roof_numbers()[4]
    yl, z = y + LIGHTS_Y, top + LIGHTS_Z
    x0 = plot.ROOM_X[0] - plot.WALL_T - 0.3
    x1 = plot.ROOM_X[1] + plot.WALL_T + 0.3
    b, g = Builder(), Builder()
    hooks = 7
    n = 0
    for i in range(hooks - 1):
        a = x0 + (x1 - x0) * i / (hooks - 1)
        c = x0 + (x1 - x0) * (i + 1) / (hooks - 1)
        n = _swag(b, g, (a, yl), (c, yl), z, 0.3, 8, n, t=0.08, size=0.24)
    for i in range(hooks):                             # hooks from the cord back into the front wall
        x = x0 + (x1 - x0) * i / (hooks - 1)
        b.box((x, (yl + y + 0.05) / 2, z), (0.12, abs(y + 0.05 - yl) + 0.12, 0.12), "fur_charcoal", bevel=False)
    _rake_lights(b, g, n)
    return [_tris(b.finalize(PREFIX + "StringLights", mat, bevel=0)),
            _tris(g.finalize(PREFIX + "StringLights_Glow", mat, bevel=0))]


RAKE_STEP = 1.5                    # a bulb about this often up each gable edge


def _rake_lights(b, g, k0=0):
    """(issue 3034; Derek 2026-12-13: "have the christmas lights lining roof like they used to") Bulbs up both gable
    edges of each roof board, so the lights line the roof's outline from the street: a cord under each board's side
    edge, sunk 0.01 into the board, and a bulb hanging from the cord every RAKE_STEP."""
    t, size = 0.08, 0.26
    for s, rot, c, length, width, _eave, _n in plot.roof_slopes():
        def at(x, u, z):
            return c + rot @ Vector((x, -s * (u - length / 2), z))

        for sx in (-1, 1):
            x = sx * (width / 2 - 0.12)
            zc = -plot.ROOF_T / 2 - t / 2 + 0.01              # the cord's top 0.01 into the board's underside
            u0, u1 = 0.25, length - 0.35 - (0.15 if s < 0 else 0.12)
            _bar(b, at(x, u0, zc), at(x, u1, zc), t, "fur_charcoal")
            m = max(4, round((u1 - u0) / RAKE_STEP))
            for i in range(m):
                u = u0 + (u1 - u0) * (i + 0.5) / m
                p = at(x, u, zc - t / 2 - size * 0.6 + 0.03 - 0.004 * (i % 2))
                g.box(tuple(p), (size, size, size * 1.2), BULBS[(k0 + i) % len(BULBS)], bevel=False, rot=rot)
            k0 += m
    return k0


# Snow on the roof, redrawn for issue 3034 (Derek, 2026-12-13: "the snow on roof with the color showing through also
# (and make the snow on roof better designed"; the flat white boards of #2830 read as paper laid on the roof). Soft
# round snow instead: each drift is a cluster of low round pads, each its own size, height and sink so no two share a
# plane, with the roof colour showing between the drifts; a rolled snow edge hangs over each eave (overlapping logs,
# each its own radius), a rounded cap runs along the ridge with mounds on it, a row of pads runs up each gable edge,
# and icicles hang from the front eave. Every piece is a cylinder (90 triangles in Roblox, no balls).
# (x as a share of the roof's width from its middle, distance up from the eave as a share of the board, radius) of
# each drift's biggest pad, per slope (the back slope mirrored): about a third of the roof under snow.
SNOW_DRIFTS = ((-0.3, 0.44, 2.7), (0.06, 0.68, 2.1), (0.31, 0.34, 2.8), (-0.04, 0.28, 1.7), (0.4, 0.76, 1.6))
# around a drift's biggest pad: (offset across, offset up the slope, radius) as shares of that radius
DRIFT_PADS = ((0.0, 0.0, 1.0), (0.8, 0.18, 0.64), (-0.76, -0.12, 0.7))
SEGMENTS = 10                      # every snow piece is a Roblox Cylinder (90 triangles) whatever this is


def build_snowy_roof(mat, name):
    """Snow on the pitched roof (`plot.roof_slopes`; #2826, #2830, issue 3034): round drifts of pads with the roof
    colour between them, a rolled edge over each eave, a rounded ridge cap with mounds, pads up each gable edge and
    icicles under the front eave. Each piece sits on the board sunk by its own depth, so no two share a plane."""
    b = Builder()
    along_x = Matrix.Rotation(math.pi / 2, 3, "Y")      # a cylinder lying along the roof's width
    for k, (s, rot, c, length, width, eave, n) in enumerate(plot.roof_slopes()):
        def at(x, u, up):
            y = -s * (u - length / 2)                  # u: up the slope from the eave
            return c + rot @ Vector((x, y, 0.0)) + n * (plot.ROOF_T / 2 + up)

        def pad(x, u, r, t, sink):
            b.cyl(tuple(at(x, u, t / 2 - sink)), r, t, SNOW, segments=SEGMENTS, bevel=False, rot=rot)

        # the drifts: a cluster of pads, the middle one tallest
        for j, (fx, fu, r0) in enumerate(SNOW_DRIFTS):
            fx = fx if s < 0 else -fx
            x0, u0 = fx * width, fu * length
            for m, (dx, du, kr) in enumerate(DRIFT_PADS):
                r = r0 * kr
                t = 0.34 - 0.05 * m + 0.007 * j + 0.003 * k
                pad(x0 + dx * r0, u0 + du * r0, r, t, 0.04 + 0.006 * m + 0.002 * j)
            # a smaller pad stacked on the biggest, a little up the slope, so the drift has a soft top
            pad(x0 - 0.1 * r0, u0 + 0.12 * r0, r0 * 0.58, 0.52 + 0.007 * j, 0.05 + 0.002 * j)
        # up each gable edge: three logs lying up the slope, in from the board's side edge, each its own radius
        up_slope = Matrix.Rotation(math.pi / 2, 3, "X")
        for sx in (-1, 1):
            for i, (fu, fl, r) in enumerate(((0.2, 0.36, 0.38), (0.52, 0.3, 0.46), (0.8, 0.3, 0.34))):
                r += 0.02 * (sx > 0)
                centre = at(sx * (width / 2 - 0.3 - r), fu * length, r - 0.1 - 0.012 * i)
                b.cyl(tuple(centre), r, fl * length, SNOW, segments=SEGMENTS, bevel=False, rot=rot @ up_slope)
        # the rolled edge over the eave: logs along the board's low edge, each its own radius and length
        logs = 5
        for i in range(logs):
            x = -width / 2 + 0.3 + (width - 0.6) * (i + 0.5) / logs
            r = 0.48 + 0.08 * ((i * 7 + k) % 3)
            span = (width - 0.6) / logs + 0.9
            centre = at(x, 0.42 + 0.05 * (i % 2), r - 0.2 - 0.012 * (i % 3))
            b.cyl(tuple(centre), r, span, SNOW, segments=SEGMENTS, bevel=False, rot=rot @ along_x)
        if s < 0:
            # icicles under the front eave, hanging from the rolled edge
            cx, _cy, w, _d, _top = plot.roof_numbers()
            low = at(0.0, 0.42, -plot.ROOF_T)                   # under the board, below the rolled edge
            m = round(w / 1.9)
            for i in range(m):
                x = cx - w / 2 + 2.2 + (w - 4.4) * i / (m - 1)      # clear of tier 3's corner pilasters
                h = 0.6 + 0.35 * ((i * 7) % 3)
                b.pyramid((x, low.y, low.z + 0.12 - h), 0.42, h, SNOW, rot=Matrix.Rotation(math.pi, 3, "X"))
    # the ridge cap: a long rounded log on the ridge and a few mounds along it
    cx, cy, w, _d, _top = plot.roof_numbers()
    span = w + 2 * plot.EAVE[2] - 0.3
    rz = plot.ridge_z() + plot.ROOF_T * 0.5
    b.cyl((cx, cy, rz + 0.12), 0.55, span, SNOW, segments=SEGMENTS, bevel=False, rot=along_x)
    for i, (fx, r, ln) in enumerate(((-0.33, 0.78, 4.6), (0.05, 0.72, 3.8), (0.36, 0.8, 5.2))):
        b.cyl((cx + fx * w, cy + 0.03 * (i - 1), rz + 0.18 + 0.02 * i), r, ln, SNOW, segments=SEGMENTS, bevel=False,
              rot=along_x)
    return [_tris(b.finalize(name, mat, bevel=0))]


TREE_SPOT = (9.0, -2.0)            # the walk-in lobby, left of the counter's pickup end (Blender x, y)


def build_lit_tree(mat):
    b, g = Builder(), Builder()
    big_tree(b, g, TREE_SPOT[0], TREE_SPOT[1], plot.FLOOR, k=0.42, bands=True)
    return [_tris(b.finalize(PREFIX + "LitTree", mat, bevel=0)), _tris(g.finalize(PREFIX + "LitTree_Glow", mat, bevel=0))]


def gingerbread_front(b, a, c, y, floor):
    """A gingerbread front from x a to c on a counter's face at y (facing -Y): a caramel slab, white icing zigzags
    along its top and bottom, and two candy buttons."""
    w = c - a - 0.3
    xm = (a + c) / 2
    b.box((xm, y - 0.05, floor + 1.25), (w, 0.1, 1.8), "caramel_wood", bevel=False)
    for row, z in enumerate((floor + 2.02, floor + 0.48)):
        m = int(w // 0.36)
        for j in range(m):
            x = xm - (m - 1) * 0.18 + 0.36 * j
            b.box((x, y - 0.12 - 0.003 * row, z), (0.2, 0.06, 0.2), "offwhite", bevel=False,
                  rot=Matrix.Rotation(math.radians(45), 3, "Y"))
    for j, sw in enumerate(("spa_bubblegum", "spa_mint")):
        b.sphere((xm + (j - 0.5) * 1.2, y - 0.12, floor + 1.25), 0.16, sw, segments=8, rings=5, scale=(1.0, 0.6, 1.0))


def build_gingerbread_counter(mat):
    objs = []
    y = plot.COUNTER_Y[0] + plot.LOBBY + 0.4 - 0.08                    # the lobby side panel's front face
    for i in range(0, plot.PLACES + 1):
        a, c = plot._place_span(i)
        b = Builder()
        gingerbread_front(b, a, c, y, plot.FLOOR)
        objs.append(_tris(b.finalize(PREFIX + "GingerbreadCounter" + (f"_Place{i}" if i else ""), mat, bevel=0)))
    return objs


def _inside(fn):
    def make(mat):
        with plot.inside_layout():
            return fn(mat)
    return make


def _big(fn):
    def make(mat):
        with plot.big_layout():
            return fn(mat)
    return make


LOOKS = {   # id: (builder, plots)
    "Wreath": (_inside(build_wreath), "Big,Inside"),
    "StringLights": (_inside(build_string_lights), "Big,Inside"),
    "SnowyRoof": (_inside(lambda mat: build_snowy_roof(mat, PREFIX + "SnowyRoof")), "Inside"),
    "SnowyRoof_Big": (_big(lambda mat: build_snowy_roof(mat, PREFIX + "SnowyRoof_Big")), "Big"),
    "LitTree": (_inside(build_lit_tree), "Inside"),
    "GingerbreadCounter": (_inside(build_gingerbread_counter), "Inside"),
}


def look_rbx_extras(name):
    def make():
        attrs = {"Theme": True, "ThemeId": name.split("_")[0], "Event": "Christmas", "Plots": LOOKS[name][1]}
        model_attributes = {"_Glow": {"Twinkle": True}}
        if name == "GingerbreadCounter":
            model_attributes = {f"_Place{i}": {"Place": i} for i in range(1, plot.PLACES + 1)}
            attrs["Place"] = 0
        return {"attributes": attrs, "model_attributes": model_attributes}
    return make


# -- shop picture posies (buy_art), not assets ----------------------------------------------------------------------
def card_lights(mat):
    b, g = Builder(), Builder()
    _swag(b, g, (-3.0, 0.0), (0.0, 0.0), 2.0, 0.5, 6, 0, t=0.1, size=0.3)
    _swag(b, g, (0.0, 0.0), (3.0, 0.0), 2.0, 0.5, 6, 6, t=0.1, size=0.3)
    return [b.finalize(PREFIX + "StringLights_Card", mat), g.finalize(PREFIX + "StringLights_Card_Glow", mat)]


def card_roof(mat):
    """A little pink spa with a snowy roof and icicles."""
    b = Builder()
    b.box_base((0, 0, 0), (4.4, 3.0, 2.8), "spa_bubblegum", bevel=False)
    b.box((0, -1.52, 1.0), (1.0, 0.06, 1.8), "spa_mint", bevel=False)
    b.box_base((0, 0, 2.78), (4.9, 3.5, 0.35), "spa_mint", bevel=False)
    b.box_base((0, 0, 3.1), (4.7, 3.3, 0.35), SNOW, bevel=False)
    for sx in (1, -1):
        b.sphere((sx * 1.4, -0.2, 3.42), 1.0, SNOW, segments=10, rings=5, scale=(1.0, 1.2, 0.3))
    for i in range(7):
        b.pyramid((-2.1 + 0.7 * i, -1.7, 2.8), 0.22, 0.35 + 0.12 * (i % 3), SNOW, rot=Matrix.Rotation(math.pi, 3, "X"))
    return [b.finalize(PREFIX + "SnowyRoof_Card", mat)]


def card_gingerbread(mat):
    """Two places of the counter with their gingerbread fronts."""
    b = Builder()
    b.box_base((0, 0.9, 0), (8.4, 1.8, 2.6), "spa_cream", bevel=False)
    b.box_base((0, 0.7, 2.6), (8.6, 2.4, 0.36), "spa_mint", bevel=False)
    for a in (-4.2, 0.0):
        gingerbread_front(b, a, a + 4.2, -0.02, 0.0)
    return [b.finalize(PREFIX + "GingerbreadCounter_Card", mat)]


def card_wreath(mat):
    b, g = Builder(), Builder()
    b.box((0, 0.1, 0), (3.2, 0.2, 3.6), "spa_bubblegum", bevel=False)      # a bit of the pink wall behind it
    wreath(b, g, 0, 0.0, 0.0)
    return [b.finalize(PREFIX + "Wreath_Card", mat), g.finalize(PREFIX + "Wreath_Card_Glow", mat)]


def card_tree(mat):
    b, g = Builder(), Builder()
    big_tree(b, g, 0, 0, 0, k=0.42)
    return [b.finalize(PREFIX + "LitTree_Card", mat), g.finalize(PREFIX + "LitTree_Card_Glow", mat)]


CARDS = {"Wreath": card_wreath, "StringLights": card_lights, "SnowyRoof": card_roof, "LitTree": card_tree,
         "GingerbreadCounter": card_gingerbread}

ASSETS = {AREA: (build_town_winter, 33000)}   # 30,000 until the streets' dress (issue 2365), all of it blocks
gates.SUPPORTS[PREFIX + "SnowyRoof"] = plot.build_plot_inside    # its patches rest on the roof boards (#2830)
gates.SUPPORTS[PREFIX + "SnowyRoof_Big"] = plot.build_plot_big
gates.SUPPORTS[AREA] = town.build_town_ring          # the snow caps rest on the town's hedges and trees
ASSETS.update({PREFIX + n: (fn, 3400 if n == "GingerbreadCounter" else 2600) for n, (fn, _plots) in LOOKS.items()})
EXTRAS = {AREA: town_winter_rbx_extras}
EXTRAS.update({PREFIX + n: look_rbx_extras(n) for n in LOOKS})
