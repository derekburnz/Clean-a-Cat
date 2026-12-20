"""The new town (#2048, Design's town-map.md, Derek 2026-12-08): `CleanACat_Area_TownRing`.

Six spas stand on a ring round Bubble Square, every front door facing the fountain in the middle, so from any door a
player sees the square, its stations and every other spa. This model is everything but the spas and the stations:

  * Bubble Square: a round paved plaza, radius 60, laid out as a town circle (#2173): a round island (radius 22, a
    lawn with a cream curb) in the middle with the fountain on it, twelve lantern posts and six benches round its
    edge, a tan ring road (radius 26 to 42) round the island and the stations on the outer paving, with a paw stripe
    from each spa's walk in to the ring road.
  * The fountain (the hero piece): the game's sky blue claw-foot tub grown to about 16 long, up on an oval pedestal
    in a round mint pool, overflowing with foam that runs down into the pool, clear bubbles over it and a gold cat
    statue on its rim looking south.
  * Six front walks (20 wide) from the square to each spa, a forecourt in front of each plot and a promenade ring
    (radius 111 to 121) that joins all six fronts.
  * Six garden paths (12 wide) between the spas, from the promenade out to the map's edge: the customers' ways in,
    with round trees and lamps beside them. Customers never cross the square.
  * Lawns with trees, beds, benches and lamps between the walks; a hedge and trees behind each plot; low hills and a
    ring of trees out to radius 360; an invisible wall at 350.

Pivot: the middle of the fountain on the ground. North (Roblox -Z) is the model's front (-Y here). Attachments:
  Plot1 to Plot6       each spa's plot pivot, radius 150, every 60 degrees from south (Plot1, nearest the spawn
                       camera) going clockwise seen from above, turned so the plot's front faces the fountain. Place
                       CleanACat_Area_SpaPlotInside (or Big) with its pivot on the attachment's WorldCFrame.
  Spot_Leaderboards (south west), Spot_Stall (west), Spot_EventBooth (north west), Spot_Codes (north east),
  Spot_Board (east), Spot_Gift (south east)
                       on the square's edge in the gaps between the spas, each facing the fountain: a station's pivot
                       goes here and its front (LookVector) faces the middle.
  PathIn1 to PathIn6   where customers come in: the outer end of garden path k (between Plot k and Plot k+1),
                       facing in. PathJoin1 to PathJoin6: where that path meets the promenade.
  Spot_Feedback        radius 47, bearing 285 (west north west, between the Stall and spa 3's walk), facing the
                       fountain: the feedback stand (CleanACat_Prop_FeedbackMailbox, feedback_stand.py).
  Spot_Advent          radius 50, bearing 314 (north west, between spa 3's walk and the Event Booth), facing the
                       fountain: the advent board (CleanACat_Prop_AdventBoard, advent.py; issue 2343).
  Fountain             over the tub's water, for the bubbles' effects.
Child Models `_Gate1_Screen` to `_Gate6_Screen` (#2186): each holds the part Screen, the cream face of spa k's name
sign at its gate, with the attribute Slot (k); SpaSignController writes the owner's name on it.
Attributes: RingRadius 150, SquareRadius 60, PlotCount 6, MapRadius 360.
"""

import math

from mathutils import Matrix, Vector

import common
import rbx_export
import stations
import town_kit as kit
from common import Builder
from stations import _tris

NAME = "CleanACat_Area_TownRing"
RING_R = 150.0                    # plot pivots
SQUARE_R = 60.0
MAP_R = 360.0
WALL_R = 350.0
PLOTS = 6
PLOT_HALF_W = 28.0                # plot.INSIDE's PLOT_X
PLOT_Y = (-24.0, 46.0)            # plot.INSIDE's PLOT_Y about its pivot
HEDGE_BACK = 15.0                 # the hedge behind each plot: its middle this far past PLOT_Y's end
WALK_W, GARDEN_W = 20.0, 12.0
PROM = (111.0, 121.0)             # the promenade's inner and outer radius
FORE = 12.0                       # the forecourt's depth in front of a plot
# Heights of the ground layers' tops, far enough apart that no two of them fight (rbx_zfight NEAR is 0.015)
Z_GRASS, Z_PROM, Z_GARDEN, Z_FORE, Z_WALK, Z_SQUARE = -0.03, 0.40, 0.42, 0.44, 0.47, 0.50
STATION_R = 52.0
FEEDBACK_AT = (47.0, 285.0)      # the feedback mailbox (issue 2185): between the Stall and spa 3's walk, on the
#                                   ring road's outer edge, clear of both
ADVENT_AT = (50.0, 314.0)        # the advent board (issue 2343): between spa 3's walk and the Event Booth, 4 studs
#                                   clear of the walk's paw stripe and of the booth's canopy; from spa 1's gate it
#                                   shows beside the winter tree, not behind it
# The town circle (#2173): the island in the middle of the square, the ring road round it and what stands on it.
ISLAND_R = 22.0
Z_ISLAND = Z_SQUARE + 0.5         # the island's lawn; its curb stands 0.15 over it
ROAD = (26.0, 42.0)               # the ring road's inner and outer radius
POSTS, POST_R = 12, 20.6          # lantern posts on the island's edge, at bearings 15, 45, ... (clear of every
#                                   walk's line at 0, 60, ... and every station's at 30, 90, ...)
POST_H = 7.8                      # a post's lantern plate over its foot: garlands hang just under it (xmas.py)
BENCH_R = 18.0                    # the island's benches, one facing each station
# The ways to the spas (#2186): lantern posts both sides of every front walk, and a wooden name sign at each spa's
# gate, on its forecourt right of the walk for a player coming from the circle. Numbers in the plot's own frame
# (x along its front, y out from its pivot, -y toward the circle), so the plot's SpotHeartSign (plot.py) is beside it.
WALK_POSTS = (80.0, 100.0)        # radii of the posts along a walk
GATE_AT = (14.0, -27.0)           # a gate sign's middle in its plot's frame
GATE_SCREEN = (5.5, 1.9)          # its cream face: the window sign's size, so SpaSignController draws the same card
GATE_Z = 3.4                      # the board's bottom over the forecourt
# The repaving and the kit (issue 2324).
LAWN_RINGS = ((110.5, 0.0, "paw_park"), (100.0, 0.03, "leaf_green"), (90.0, 0.06, "paw_park"),
              (80.0, 0.09, "leaf_green"), (70.0, 0.12, "paw_park"))    # the lawns' mown stripes: radius, top, swatch
RAYS = 36                         # sun ray joints across the square's outer paving, none within 5 degrees of a walk
WALK_JOINTS = 6                   # joints across each front walk
PATH_TREES = 4                    # trees along each garden path
OUTER_TREES = 12                  # trees in the outer ring, every 30 degrees from 15, so none stands on a garden path
HILLS = ((-11.0, 280.0, 42.0, 16.0), (9.0, 300.0, 36.0, 12.0))    # a sector's hills: bearing off its plot's, radius,
#                                   the hill's own radius and its rise
COTTAGE_AT = (215.0, 11.0)        # the cottages: radius, and degrees either side of each garden path
TOWER_AT = (246.0, 15.0)          # the clock tower, behind spa 4's right shoulder as the spawn camera sees it
FAR_R, FAR_HILLS, FAR_GROUND_R = 470.0, 10, 640.0
PEAK_R, PEAKS = 680.0, 6
FAR_RGB = (166, 204, 150)         # backdrop.py's far hills: the grass, paler
PEAK_RGB = (184, 188, 226)        # and its peaks: lavender blue, the sky's haze colour (Effects/Sky)
STATIONS = (("Leaderboards", 210), ("Stall", 270), ("EventBooth", 330), ("Codes", 30), ("Board", 90), ("Gift", 150))


def plot_bearing(k):
    """Compass bearing of Plot k (1 to 6): south, then clockwise seen from above."""
    return (180.0 + 60.0 * (k - 1)) % 360.0


def at(r, bearing, dx=0.0):
    """Blender (x, y) at radius r on a compass bearing (north -Y, east -X here), dx along the local +X of a thing
    standing there facing the middle."""
    t = math.radians(bearing)
    return (-r * math.sin(t) - dx * math.cos(t), -r * math.cos(t) + dx * math.sin(t))


def facing(bearing):
    """The turn about Z of a thing at `bearing` whose front (-Y) faces the middle."""
    return math.radians(180.0 - bearing)


def rz(bearing):
    return Matrix.Rotation(facing(bearing), 3, "Z")


def _local(x, y):
    """(radius, bearing) of a Blender point."""
    return math.hypot(x, y), math.degrees(math.atan2(-x, -y)) % 360.0


def _off(a, b):
    return abs((a - b + 180.0) % 360.0 - 180.0)


def clear(x, y, m=3.0):
    """True when (x, y) is clear of every plot, forecourt, walk, garden path and the square, by m studs."""
    r, brg = _local(x, y)
    if r < SQUARE_R + m:
        return False
    for k in range(1, PLOTS + 1):
        b = plot_bearing(k)
        d = math.radians(brg - b)
        lx, ly = r * math.sin(d), r * math.cos(d) - RING_R     # along the plot's width and outward from its pivot
        if abs(lx) < PLOT_HALF_W + 4 + m and PLOT_Y[0] - FORE - m < -ly < PLOT_Y[1] + m:
            return False
        if abs(lx) < WALK_W / 2 + m and r < PROM[1] + m:
            return False
        g = math.radians(brg - b - 30.0)
        if abs(r * math.sin(g)) < GARDEN_W / 2 + m and r * math.cos(g) > PROM[0] - m:
            return False
    if PROM[0] - m < r < PROM[1] + m:
        return False
    return True


def _slab(b, x, y, top, w, d, swatch, rot=None, depth=0.6):
    """A flat block whose top is `top`, sunk `depth` into what lies under it. Every layer has its own top, so no two
    layers share a top or a bottom plane."""
    b.box_base((x, y, top - depth), (w, d, depth), swatch, bevel=False, rot=rot)


BANK = 1.6                        # how far a lawn bank runs out from a slab's edge (issue 3608)


def _bank(b, x, y, top, length, sx, brg):
    """A lawn bank against a slab's side edge: a wedge whose high side (just under `top`) leans on the slab and whose
    slope runs down `BANK` studs to below the grass, so the paving meets the lawn without a raised edge. `sx` is the
    side (+1 the plot's local +X), `length` along the plot's depth."""
    h = top - Z_GRASS + 0.05
    turn = facing(brg) + (math.pi / 2 if sx > 0 else -math.pi / 2)
    b.wedge((x, y, Z_GRASS - 0.06 + h / 2), (length, BANK, h), "leaf_green", bevel=False,
            rot=Matrix.Rotation(turn, 3, "Z"))


def _band(b, r0, r1, z, swatch, n):
    """A flat ring from radius r0 to r1 whose top is z: n blocks, neighbours a hair apart in height."""
    rr, w = (r0 + r1) / 2, r1 - r0
    chord = 2 * r1 * math.tan(math.pi / n) + 0.1
    for i in range(n):
        brg = 360.0 * (i + 0.5) / n
        x, y = at(rr, brg)
        _slab(b, x, y, z + 0.003 * (i % 2), chord, w, swatch, rz(brg))


def _disc(b, r, top, swatch, depth=0.5, segments=32):
    """A round plate whose top is `top`: one Cylinder part. Plates laid one on another, each smaller and 0.03 higher
    than the last, draw every ring of the ground in one part a ring where a ring of blocks took thirty (issue 2324)."""
    b.cyl_base((0, 0, top - depth), r, depth, swatch, segments=segments, bevel=False)


def lawn_z(r):
    """The lawn's top at radius r: the mown stripes step up 0.03 a ring toward the square."""
    z = Z_GRASS
    for ring_r, top, _ in LAWN_RINGS:
        if r < ring_r:
            z = top
    return z


def _ground(b):
    b.cyl_base((0, 0, Z_GRASS - 1.0), MAP_R, 1.0, "leaf_green", segments=48, bevel=False)
    for r, top, sw in LAWN_RINGS:                       # mown stripes on the six lawns, under the walks
        _disc(b, r, top, sw)
    b.cyl_base((0, 0, 0.0), SQUARE_R, Z_SQUARE, "paving_light", segments=48, bevel=False)
    _band(b, PROM[0], PROM[1], Z_PROM, "paving_sand", 36)
    # (issue 3608) a lawn bank round the promenade's outer rim, so its edge does not stand 0.4 over the grass
    n = 36
    chord = 2 * (PROM[1] + BANK) * math.tan(math.pi / n) + 0.1
    for i in range(n):
        brg = 360.0 * (i + 0.5) / n
        x, y = at(PROM[1] + BANK / 2 - 0.02, brg)
        h = Z_PROM - Z_GRASS + 0.04 + 0.003 * (i % 2)
        b.wedge((x, y, Z_GRASS - 0.06 + h / 2), (chord, BANK, h), "leaf_green", bevel=False,
                rot=Matrix.Rotation(facing(brg) + math.pi, 3, "Z"))
    for k in range(1, PLOTS + 1):
        brg = plot_bearing(k)
        # the forecourt: from the promenade to under the plot's front slab. Derek, 2026-12-19 (issue 3608): "make the
        # front of spa platform to mesh into the map better and blend in well with path not just a clear rectangle
        # front area". It is the promenade's own sand, as wide as the plot, so the promenade widens in front of the
        # spa instead of a pale box standing across it; the cream walk runs on over it to the spa's apron, and a
        # lawn bank slopes up to its sides past the promenade (`_bank`), so no slab edge stands over the grass.
        fy0, fy1 = RING_R + PLOT_Y[0] - FORE, RING_R + PLOT_Y[0] + 2.0
        x, y = at((fy0 + fy1) / 2, brg)
        _slab(b, x, y, Z_FORE, 2 * PLOT_HALF_W, fy1 - fy0, "paving_sand", rz(brg))
        for sx in (1, -1):                              # to the plot's front edge, where its own banks go on
            r0b, r1b = PROM[1] - 0.2, RING_R + PLOT_Y[0]
            x, y = at((r0b + r1b) / 2, brg, sx * (PLOT_HALF_W + BANK / 2 - 0.02))
            _bank(b, x, y, Z_FORE, r1b - r0b, sx, brg)
        # the front walk: from under the square to the spa's apron, big cream slabs with sand joints between tan
        # edge bands (Cat Cafe's kerbed walks)
        r0, r1 = SQUARE_R - 4.0, RING_R + PLOT_Y[0] + 0.5
        x, y = at((r0 + r1) / 2, brg)
        _slab(b, x, y, Z_WALK, WALK_W, r1 - r0, "paving_light", rz(brg))
        e0, e1 = SQUARE_R + 0.6, r1 - 0.6           # the bands stop short of the apron's front edge: their top is its top
        for sx in (1, -1):
            x, y = at((e0 + e1) / 2, brg, sx * (WALK_W / 2 - 0.76))
            _slab(b, x, y, Z_WALK + 0.03, 1.4, e1 - e0, "paving_tan", rz(brg), depth=0.2)
        for j in range(WALK_JOINTS):
            x, y = at(e0 + (e1 - e0) * (j + 1) / (WALK_JOINTS + 1), brg)
            _slab(b, x, y, Z_WALK + 0.03, WALK_W - 3.0, 0.4, "paving_sand", rz(brg), depth=0.2)
        # the garden path between this spa and the next, from the promenade out to the edge
        g = brg + 30.0
        r0, r1 = PROM[0] + 2.0, WALL_R - 12.0
        x, y = at((r0 + r1) / 2, g)
        _slab(b, x, y, Z_GARDEN, GARDEN_W, r1 - r0, "paving_tan", rz(g))
        # its curbs, cream, a little proud of the path, where it runs between lawns
        for sx in (1, -1):
            r0c = PROM[1] + 1.0
            x, y = at((r0c + r1) / 2, g, sx * (GARDEN_W / 2 + 0.4))
            _slab(b, x, y, Z_GARDEN + 0.12, 0.8, r1 - r0c, "spa_cream", rz(g))


def _square(b):
    """Bubble Square's pattern, a town circle (#2173, repaved in issue 2324): a pink rim round its edge, sun ray
    joints across the outer paving (a long and a short one by turns, none on a walk's line), a tan ring road between
    two cream lines, and in the middle the round island: a cream curb and a lawn one step up, the pool standing in
    it. A paw stripe runs from each spa's walk in to the ring road, so every door has a straight way in. The rings
    are round plates laid one on another, each 0.03 higher than the one it lies on."""
    _band(b, SQUARE_R - 3.0, SQUARE_R, Z_SQUARE + 0.06, "fur_rose", 24)
    _disc(b, ROAD[1] + 1.2, Z_SQUARE + 0.03, "spa_cream")
    _disc(b, ROAD[1] - 0.3, Z_SQUARE + 0.06, "paving_tan")
    _disc(b, ROAD[0] + 0.3, Z_SQUARE + 0.09, "spa_cream")
    _disc(b, ROAD[0] - 1.2, Z_SQUARE + 0.12, "paving_light")
    _disc(b, ISLAND_R + 1.2, Z_ISLAND - 0.1, "spa_cream", depth=0.6)
    _disc(b, ISLAND_R, Z_ISLAND, "leaf_green", depth=0.57)
    for i in range(RAYS):
        brg = 360.0 * (i + 0.5) / RAYS
        r0, r1 = (ROAD[1] + 1.5 if i % 2 == 0 else 50.2), SQUARE_R - 3.2
        x, y = at((r0 + r1) / 2, brg)
        _slab(b, x, y, Z_SQUARE + 0.03, 0.42, r1 - r0, "paving_tan", rz(brg), depth=0.2)
    for k in range(1, PLOTS + 1):
        brg = plot_bearing(k)
        r0, r1 = ROAD[1] + 1.4, SQUARE_R - 3.0
        x, y = at((r0 + r1) / 2, brg)
        _slab(b, x, y, Z_SQUARE + 0.03, 6.0, r1 - r0, "paving_sand", rz(brg))
        # a paw print at the stripe's outer end: a pad and four toes, tan on the sand
        px, py = at(50.0, brg)
        b.cyl_base((px, py, Z_SQUARE - 0.6), 1.6, 0.67, "paving_tan", segments=12, bevel=False, scale=(1.15, 0.9, 1.0))
        for dx, dr in ((-1.9, 2.3), (-0.7, 3.0), (0.7, 3.0), (1.9, 2.3)):     # the toes, clear of the pad
            tx, ty = at(50.0 - dr, brg, dx)
            b.cyl_base((tx, ty, Z_SQUARE - 0.4), 0.55, 0.48, "paving_tan", segments=8, bevel=False)


# -- the fountain ---------------------------------------------------------------------------------------------------
FK = 3.4                          # the tub grown this many times: 15.6 long, its rim 6.2 over its feet
POOL_R, POOL_WALL, POOL_TOP, POOL_WATER = 13.0, 1.2, 2.0, 1.5
PED = (7.5, 1.15, 0.85)           # the oval pedestal in the pool: radius, then its stretch along x and y
TUB_Z = Z_SQUARE + 2.6            # the tub stands on the pedestal, so it reads from every spa's door
WZ = TUB_Z + stations.WATER_Z * FK    # the tub's water
RZ = TUB_Z + stations.RIM_Z * FK      # the tub's rim top
TUB_HALF = (stations.HALF + stations.END_R) * FK
TUB_SIDE = stations.BODY_R * FK


def _grow(ob):
    ob.matrix_world = Matrix.Translation((0, 0, TUB_Z)) @ Matrix.Scale(FK, 4)
    common.bake_transform(ob)
    return ob


def _blocks(b, r0, r1, z0, z1, swatch, n):
    """A ring of n blocks from radius r0 to r1 and height z0 to z1, wide enough at r1 that no notch shows between
    them; neighbours differ a hair in height so their overlaps share no plane."""
    w = 2 * r1 * math.tan(math.pi / n) + 0.04
    for i in range(n):
        brg = 360.0 * (i + 0.5) / n
        x, y = at((r0 + r1) / 2, brg)
        e = 0.004 * (i % 2)
        b.box_base((x, y, z0 - e), (w, r1 - r0, z1 - z0 + 2 * e), swatch, bevel=False, rot=rz(brg))


def _pool(b):
    _blocks(b, POOL_R - POOL_WALL, POOL_R, -0.2, POOL_TOP - 0.1, "spa_mint", 30)       # the wall
    _blocks(b, POOL_R - POOL_WALL - 0.6, POOL_R + 0.3, POOL_TOP - 0.1, POOL_TOP + 0.3, "spa_cream", 30)   # its coping
    r, sx, sy = PED
    b.cyl_base((0, 0, Z_SQUARE - 0.1), r, TUB_Z - Z_SQUARE + 0.1, "spa_cream", segments=32, bevel=False,
               scale=(sx, sy, 1.0))
    b.cyl_base((0, 0, TUB_Z - 0.55), r + 0.12, 0.3, "gold_mid", segments=32, bevel=False, scale=(sx, sy, 1.0))
    b.cyl_base((0, 0, POOL_WATER - 0.2), r + 0.18, 0.5, "spa_mint", segments=32, bevel=False, scale=(sx, sy, 1.0))


def _statue(b, x, y, z, s, bearing):
    """A gold cat statue sitting up on the tub's rim, a bubblegum collar and a pale gold bell, looking out toward
    the spa at `bearing`."""
    m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(-bearing), 4, "Z")
    R = Matrix.Rotation(math.radians(-bearing), 3, "Z")

    def p(lx, ly, lz):
        return tuple(m @ Vector((lx * s, ly * s, lz * s)))

    b.sphere(p(0, 0.3, 0.85), 1.0 * s, "gold_mid", segments=12, rings=8, scale=(1.0, 1.05, 0.9), rot=R)     # haunches
    b.sphere(p(0, -0.2, 1.65), 0.72 * s, "gold_mid", segments=12, rings=8, scale=(1.0, 0.9, 1.35), rot=R)   # chest
    b.sphere(p(0, -0.3, 2.85), 0.78 * s, "gold_mid", segments=12, rings=8, scale=(1.12, 1.0, 0.92), rot=R)  # head
    b.sphere(p(0, -0.98, 2.68), 0.3 * s, "gold_mid", segments=8, rings=6, scale=(1.3, 0.8, 0.8), rot=R)     # muzzle
    b.box(p(0, -1.2, 2.78), (0.2 * s, 0.1 * s, 0.14 * s), "nose_bubblegum", bevel=False, rot=R)          # nose
    for sx in (1, -1):
        b.pyramid(p(sx * 0.45, -0.25, 3.42), 0.6 * s, 0.6 * s, "gold_mid", rot=R)                           # ears
        b.box(p(sx * 0.33, -0.98, 3.0), (0.3 * s, 0.1 * s, 0.07 * s), "gold_dark", bevel=False,
              rot=R @ Matrix.Rotation(math.radians(-sx * 12), 3, "Y"))                                   # happy eyes
        b.sphere(p(sx * 0.38, -0.78, 0.2), 0.3 * s, "gold_mid", segments=8, rings=6, scale=(1.0, 1.4, 0.7), rot=R)  # paws
    for i, (lx, ly, turn) in enumerate(((0.95, 0.5, 30), (0.95, -0.25, 0), (0.6, -0.8, -40))):          # the tail
        b.box(p(lx, ly, 0.14 + 0.02 * i), (0.32 * s, 0.85 * s, 0.3 * s), "gold_mid", bevel=False,
              rot=R @ Matrix.Rotation(math.radians(turn), 3, "Z"))
    b.cyl(p(0, -0.28, 2.18), 0.62 * s, 0.16 * s, "spa_bubblegum", segments=12, bevel=False,
          rot=R @ Matrix.Rotation(math.radians(-14), 3, "X"))                                            # the collar
    b.sphere(p(0, -0.88, 2.0), 0.2 * s, "gold_light", segments=8, rings=6)                              # its bell


def _foam(b):
    """Foam heaped on the tub's water, spilling over both long sides and down into the pool, and lying on the pool."""
    for x, y, r in ((-3.8, -1.6, 1.8), (0.2, 2.0, 2.0), (3.6, -0.8, 1.7), (-1.4, 3.0, 1.3), (5.4, 2.0, 1.3),
                    (-0.6, -2.8, 1.4)):
        stations.foam_pile(b, x, y, WZ - 0.4, r, ring=4, turn=0.3 * x)
    for sy in (1, -1):                                  # spills over the rim and down the side into the pool
        for x0 in (-3.2, 2.6):
            x = x0 + sy * 0.8
            b.sphere((x, sy * (TUB_SIDE + 0.2), RZ - 0.1), 1.15, "foam", segments=10, rings=6)
            for j, (z, dy, r) in enumerate(((RZ - 1.6, 0.55, 0.85), (RZ - 3.0, 0.9, 0.75))):
                b.sphere((x + 0.25 * j * sy, sy * (TUB_SIDE + dy), z), r, "foam", segments=10, rings=6)
            # then over the pedestal's edge and down its side, each ball sunk 0.4 into the pedestal
            xe = x + 0.5 * sy
            edge = PED[0] * PED[2] * math.sqrt(1.0 - (xe / (PED[0] * PED[1])) ** 2)
            b.sphere((xe, sy * (edge + 0.5), TUB_Z + 0.4), 0.9, "foam", segments=10, rings=6)
            b.sphere((xe + 0.25 * sy, sy * (edge + 0.4), TUB_Z - 1.1), 0.8, "foam", segments=10, rings=6)
            b.sphere((x + 0.8 * sy, sy * (PED[0] * PED[2] + 1.9), POOL_WATER), 1.5, "foam", segments=10, rings=5,
                     scale=(1.4, 1.0, 0.45))
    for i in range(5):                                  # lather floating round the pool
        t = 2 * math.pi * (i + 0.3) / 5
        r = 10.0 + 0.6 * (i % 3)
        b.sphere((r * math.cos(t), r * math.sin(t), POOL_WATER), 0.9 + 0.25 * (i % 2), "foam", segments=10, rings=5,
                 scale=(1.3, 1.0, 0.45))


BUBBLES = [(-5.0, -4.0, 12.5, 1.2), (4.5, 3.5, 14.0, 1.0), (1.0, -5.5, 16.0, 0.8), (-2.5, 4.5, 17.5, 1.4),
           (6.5, -2.0, 18.5, 0.7), (-6.5, 1.5, 15.0, 0.9), (0.5, 0.5, 20.5, 1.1)]


def _water(b):
    b.cyl_base((0, 0, Z_SQUARE - 0.05), POOL_R - POOL_WALL + 0.05, POOL_WATER - Z_SQUARE + 0.05, "water",
               segments=32, bevel=False)
    # shine on the pool, never under the foam
    stations.water_shine(b, POOL_WATER, [(0.0, 9.2, 2.2, 0), (-8.0, -5.0, 1.6, 60), (8.5, 5.5, 1.4, -60)])


def _fountain(mat):
    t = Builder()
    stations._tub_shell(t)
    stations._feet(t)
    stations._tap(t)
    tub = _grow(_tris(t.finalize(NAME + "_Fountain", mat, bevel=0)))
    tw = _grow(stations._water().finalize(NAME + "_Tub_Water", mat, bevel=0))
    ts = _grow(stations._stream().finalize(NAME + "_Tub_Stream", mat, bevel=0))
    p = Builder()
    _pool(p)
    _statue(p, TUB_HALF - stations.RIM_W * FK / 2, 0.0, RZ - 0.2, 1.7, 180.0)     # the end away from the tap
    pool = _tris(p.finalize(NAME + "_Pool", mat, bevel=0))
    w = Builder()
    _water(w)
    water = w.finalize(NAME + "_Pool_Water", mat, bevel=0)
    f = Builder()
    _foam(f)
    foam = common.shade_smooth(f.finalize(NAME + "_Foam", mat, bevel=0))
    bb = Builder()
    for x, y, z, r in BUBBLES:
        stations.soap_bubble(bb, x, y, z, r)
    bubbles = common.shade_smooth(bb.finalize(NAME + "_Bubbles", mat, bevel=0))
    return [tub, tw, ts, pool, water, foam, bubbles]


# -- greenery, lamps and benches ------------------------------------------------------------------------------------
# What _greens placed, for the winter dressing (xmas.py): trees (x, y, canopy z, canopy r), lamps (x, y, arm
# bearing), hedges (x, y, z top, length, depth, turn in degrees), the island's lantern posts (x, y, foot z) in order
# round the circle, the walks' posts the same way and the cottages' roofs (x, y, wall top z, width, depth, rise,
# turn in radians).
# What _greens stood where, for the layers that dress it (xmas.py, winter_kit.py). Besides the first six lists:
# benches (x, y, z, turn), beds (x, y, z, turn, i), twin_lamps and walk_post_frames (x, y, z, bearing, side: 1 or -1
# along the local +X of a thing at that bearing facing the middle), path_lamps (x, y, z, turn), cottages
# (x, y, z, turn, i) and tower (x, y, z, turn).
PLACED = {"trees": [], "lamps": [], "hedges": [], "posts": [], "walk_posts": [], "roofs": [], "benches": [],
          "beds": [], "twin_lamps": [], "walk_post_frames": [], "path_lamps": [], "cottages": [], "tower": []}


def _gate_xy(k, dx=0.0, dy=0.0):
    """A point in Plot k's frame near its gate sign, as town (x, y)."""
    return at(RING_R + GATE_AT[1] + dy, plot_bearing(k), GATE_AT[0] + dx)


def _gate_sign(b, k):
    """Spa k's name sign (#2186): two caramel posts on cream feet and a caramel board facing the circle. Its cream
    face is the part Screen of the child Model `_Gate<k>_Screen` (build_town_ring)."""
    brg = plot_bearing(k)
    R = rz(brg)
    w, h = GATE_SCREEN
    for sx in (1, -1):
        x, y = _gate_xy(k, sx * (w / 2 + 0.55))
        b.box_base((x, y, Z_FORE - 0.05), (0.9, 0.9, 0.4), "spa_cream", bevel=False, rot=R)
        b.box_base((x, y, Z_FORE + 0.3), (0.5, 0.5, GATE_Z + h + 0.75 - 0.3), "caramel_wood", bevel=False, rot=R)
    x, y = _gate_xy(k)
    b.box_base((x, y, Z_FORE + GATE_Z), (w + 0.7, 0.4, h + 0.6), "caramel_wood", bevel=False, rot=R)
    b.box_base((x, y, Z_FORE + GATE_Z + h + 0.56), (w + 2.1, 1.0, 0.3), "wood_light", bevel=False, rot=R)   # a little roof


def _gate_screen(k):
    brg = plot_bearing(k)
    b = Builder()
    w, h = GATE_SCREEN
    x, y = _gate_xy(k, dy=-0.21)                     # on the board's face toward the circle
    b.box((x, y, Z_FORE + GATE_Z + 0.3 + h / 2), (w, 0.04, h), "offwhite", bevel=False, rot=rz(brg))
    return b


def _greens(b, fl, g, d=None):
    """Everything that stands on the town's ground (issue 2324: Catch a Cat Cafe's kit in our colours, town_kit.py).
    `d` takes the bunting, which is walk-through."""
    for v in PLACED.values():
        v.clear()
    d = d or Builder()
    trees, n = PLACED["trees"], 0
    # the town circle's island (#2173): lantern posts round its edge with a flower at the pool's foot inside each,
    # and a bench facing out toward each station
    for i in range(POSTS):
        brg = 15.0 + 360.0 * i / POSTS
        x, y = at(POST_R, brg)
        kit.post(b, g, x, y, Z_ISLAND, POST_H)
        PLACED["posts"].append((x, y, Z_ISLAND))
        x, y = at(POOL_R + 1.7, brg)
        kit.flower(fl, kit.Frame(x, y, Z_ISLAND, facing(brg) + math.pi), 0.0, 0.0, 0.45, kit.BLOOMS[i % len(kit.BLOOMS)],
                   22.5 * (i % 4))
    for _, sb in STATIONS:
        x, y = at(BENCH_R, sb)
        kit.bench(b, x, y, Z_ISLAND, facing(sb + 180.0))
        PLACED["benches"].append((x, y, Z_ISLAND, facing(sb + 180.0)))
    # the ways to the spas (#2186): lantern posts both sides of every walk, bunting across the walk from the pair
    # nearer the circle, tied to the lanterns' tops so it clears every head, and each spa's gate sign
    for k in range(1, PLOTS + 1):
        for r in WALK_POSTS:
            pair = []
            for sx in (1, -1):
                x, y = at(r, plot_bearing(k), sx * (WALK_W / 2 + 1.6))
                z = lawn_z(r)
                kit.post(b, g, x, y, z, POST_H)
                PLACED["walk_posts"].append((x, y, z))
                PLACED["walk_post_frames"].append((x, y, z, plot_bearing(k), sx))
                pair.append((x, y))
            if r == WALK_POSTS[0]:
                kit.bunting(d, pair[0], pair[1], lawn_z(r) + POST_H + 1.42, cords=3, flags=7, k0=k)
        _gate_sign(b, k)
    for k in range(1, PLOTS + 1):
        brg = plot_bearing(k)
        gap = brg + 30.0
        # the lawn behind the gap's station: a low hedge arc framing it, a bed with the topiary cat, two big trees
        # and a blossom tree at the back, a bench each side
        for j, dd in enumerate((-9.0, 0.0, 9.0)):
            x, y = at(67.0, gap + dd)
            kit.hedge(b, PLACED["hedges"], x, y, lawn_z(67.0), 8.6, 2.2, 2.4 - 0.4 * (j != 1), facing(gap + dd))
        x, y = at(74.0, gap)
        kit.bed(b, fl, x, y, lawn_z(74.0), facing(gap), k)
        PLACED["beds"].append((x, y, lawn_z(74.0), facing(gap), k))
        for sx in (1, -1):
            x, y = at(92.0, gap + sx * 11.0)
            kit.tree(b, trees, x, y, lawn_z(92.0), n, 1.0, 3)
            n += 1
            x, y = at(80.0, gap + sx * 17.0)
            kit.bench(b, x, y, lawn_z(80.0), facing(gap + sx * 17.0))
            PLACED["benches"].append((x, y, lawn_z(80.0), facing(gap + sx * 17.0)))
        x, y = at(101.0, gap)
        kit.tree(b, trees, x, y, lawn_z(101.0), n, 0.95, 3, kit.BLOSSOM)
        n += 1
        # a twin lamp each side of the walk at the square's edge, its arm along the walk so the winter lights'
        # cords pass between its lanterns, and a plain lamp where the garden path meets the promenade
        for sx in (1, -1):
            x, y = at(SQUARE_R + 2.0, brg, sx * (WALK_W / 2 + 1.5))
            kit.twin_lamp(b, g, x, y, lawn_z(SQUARE_R + 3.0), facing(brg) + math.pi / 2)
            PLACED["lamps"].append((x, y, brg))
            PLACED["twin_lamps"].append((x, y, lawn_z(SQUARE_R + 3.0), brg, sx))
        x, y = at(PROM[1] + 2.5, gap, GARDEN_W / 2 + 2.0)
        kit.path_lamp(b, g, x, y, 0.0, facing(gap))
        PLACED["path_lamps"].append((x, y, 0.0, facing(gap)))
        PLACED["lamps"].append((x, y, gap))
        # along the garden path, on alternate sides: a round tree, then a cypress by turns; two lamps
        for j in range(PATH_TREES):
            r = 140.0 + 28.0 * j
            side = 1 if j % 2 == 0 else -1
            x, y = at(r, gap, side * (GARDEN_W / 2 + 6.0))
            if clear(x, y, 1.0):
                if j == 0:
                    kit.tree(b, trees, x, y, 0.0, n, 1.0, 2)
                elif j % 2:
                    kit.cypress(b, trees, x, y, 0.0, n)
                else:
                    kit.far_tree(b, trees, x, y, 0.0, n)
                n += 1
            if j in (1, 3):
                x, y = at(r + 14.0, gap, -side * (GARDEN_W / 2 + 1.6))
                kit.path_lamp(b, g, x, y, 0.0, facing(gap + (-side) * 90.0))
                PLACED["path_lamps"].append((x, y, 0.0, facing(gap + (-side) * 90.0)))
                PLACED["lamps"].append((x, y, gap + (-side) * 90.0))
        # the edge of town: a pastel cottage either side of the garden path, seen from the square between the spas
        for sx in (1, -1):
            x, y = at(COTTAGE_AT[0], gap + sx * COTTAGE_AT[1])
            kit.cottage(b, PLACED["roofs"], x, y, 0.0, facing(gap + sx * COTTAGE_AT[1]), 2 * k + (sx > 0))
            PLACED["cottages"].append((x, y, 0.0, facing(gap + sx * COTTAGE_AT[1]), 2 * k + (sx > 0)))
        # behind the plot: a round tree and a cypress at each end, taller than the spa's roof, clear behind the Cat
        # Hotel's playroom (issue 2895: its back wall's outside is about 12.6 past PLOT_Y's end; hotel.PLAY_NAME). The
        # long hedge that stood here is gone (Derek, 2026-12-19, issue 3608: "the random bush at back of spa isnt
        # needed either"): its ends showed past the playroom's corners.
        hr = RING_R + PLOT_Y[1] + HEDGE_BACK
        for j, dx in enumerate((-22.0, 0.0, 22.0)):
            x, y = at(hr + 11.0 + 3.0 * (j % 2), brg, dx)
            if j in (0, 2):
                kit.cypress(b, trees, x, y, 0.0, n, 1.2)
            else:
                kit.far_tree(b, trees, x, y, 0.0, n, 1.1)
            n += 1
    x, y = at(*TOWER_AT)
    kit.tower(b, x, y, 0.0, facing(TOWER_AT[1]))
    PLACED["tower"].append((x, y, 0.0, facing(TOWER_AT[1])))
    # the outer ring of trees, leaving the garden paths' ends open: two round ones, then a cypress
    for i in range(OUTER_TREES):
        brg = 360.0 * (i + 0.5) / OUTER_TREES
        r = 318.0 + 10.0 * (i % 3)
        x, y = at(r, brg)
        if clear(x, y, 6.0):
            if i % 3 == 1:
                kit.cypress(b, trees, x, y, 0.0, n, 1.5)
            else:
                kit.far_tree(b, trees, x, y, 0.0, n, 1.2)
            n += 1
    return n


def _mound(b, x, y, along, across, rise, turn, swatch, sink=0.6):
    """A hill: a squashed ball sunk into the ground, `along` and `across` its half lengths at the ground and `rise`
    its height over it, turned `turn` radians about Z."""
    full = rise * (1 + sink)
    f = math.sqrt(1 - (sink / (1 + sink)) ** 2)
    b.sphere((x, y, Z_GRASS - rise * sink), 1.0, swatch, segments=12, rings=6, scale=(along / f, across / f, full),
             rot=Matrix.Rotation(turn, 3, "Z"))


def far_hills():
    """The far ring of hills past the map's edge and the peaks past them: (x, y, along, across, rise, turn)."""
    far, peaks = [], []
    for i in range(FAR_HILLS):
        brg = 360.0 * (i + 0.5) / FAR_HILLS
        x, y = at(FAR_R + 14.0 * (i % 3), brg)
        far.append((x, y, 168.0, 70.0 + 8.0 * (i % 2), 36.0 + 9.0 * ((i * 5) % 4), facing(brg)))
    for i in range(PEAKS):
        brg = 360.0 * i / PEAKS + 20.0
        x, y = at(PEAK_R, brg)
        peaks.append((x, y, 330.0, 110.0, 110.0 + 22.0 * ((i * 3) % 4), facing(brg)))
    return far, peaks


def _hills(b):
    """Low grassy hills past the spas, in each spa's sector, so the town reads as one round island."""
    for k in range(1, PLOTS + 1):
        brg = plot_bearing(k)
        for j, (dd, r, rad, h) in enumerate(HILLS):
            x, y = at(r, brg + dd)
            b.sphere((x, y, -h * 0.25), rad, "leaf_green" if (k + j) % 2 else "paw_park", segments=12, rings=6,
                     scale=(1.0, 0.8, h / rad))


def _far(far, peaks):
    """The sky line (issue 2324, after backdrop.py's layers): a paler plate of ground past the map's edge, a ring of
    paler hills on it and lavender peaks behind them, so the town does not end at a flat rim."""
    far.cyl_base((0, 0, Z_GRASS - 1.33), FAR_GROUND_R, 1.0, "fur_fern", segments=32, bevel=False)
    hills, tops = far_hills()
    for h in hills:
        _mound(far, *h, "fur_fern")
    for h in tops:
        _mound(peaks, *h, "pastel_lilac")


def _barrier(mat):
    b = Builder()
    b.ring((0, 0, 19.9), WALL_R + 1.0, 2.0, 40.0, "metal", segments=28, bevel=False)
    ob = b.finalize(NAME + "_Barrier", mat, bevel=0)
    ob.hide_render = True
    return ob


def build_town_ring(mat):
    objs = []
    for suffix, fn in (("", _ground), ("_Square", _square), ("_Hills", _hills)):
        b = Builder()
        fn(b)
        objs.append(_tris(b.finalize(NAME + suffix, mat, bevel=0)))
    far, peaks = Builder(), Builder()
    _far(far, peaks)
    objs += [_tris(far.finalize(NAME + "_HillsFar_Decor", mat, bevel=0)),
             _tris(peaks.finalize(NAME + "_Peaks_Decor", mat, bevel=0))]
    objs += _fountain(mat)
    b, fl, g, d = Builder(), Builder(), Builder(), Builder()
    _greens(b, fl, g, d)
    objs += [_tris(b.finalize(NAME + "_Greenery", mat, bevel=0)), _tris(fl.finalize(NAME + "_Flowers", mat, bevel=0)),
             _tris(g.finalize(NAME + "_Glow", mat, bevel=0)), _tris(d.finalize(NAME + "_Bunting_Decor", mat, bevel=0))]
    objs += [_gate_screen(k).finalize(f"{NAME}_Gate{k}_Screen", mat, bevel=0) for k in range(1, PLOTS + 1)]
    objs.append(_barrier(mat))
    return objs


def _att(name, r, bearing, z=Z_SQUARE):
    x, y = at(r, bearing)
    return (NAME, name, Matrix.Translation((x, y, z)) @ Matrix.Rotation(facing(bearing), 4, "Z"))


def town_ring_rbx_extras():
    atts = [_att(f"Plot{k}", RING_R, plot_bearing(k), 0.0) for k in range(1, PLOTS + 1)]
    atts += [_att("Spot_" + s, STATION_R, brg) for s, brg in STATIONS]
    atts.append(_att("Spot_Feedback", *FEEDBACK_AT))
    atts.append(_att("Spot_Advent", *ADVENT_AT))
    for k in range(1, PLOTS + 1):
        gap = plot_bearing(k) + 30.0
        atts += [_att(f"PathIn{k}", WALL_R - 16.0, gap, Z_GARDEN), _att(f"PathJoin{k}", (PROM[0] + PROM[1]) / 2, gap, Z_PROM)]
    atts.append((NAME, "Fountain", Matrix.Translation((0.0, 0.0, WZ + 1.0))))
    return {"attachments": atts,
            "model_attributes": {f"_Gate{k}_Screen": {"Slot": {"Float64": k}} for k in range(1, PLOTS + 1)},
            "attributes": {"RingRadius": {"Float64": RING_R}, "SquareRadius": {"Float64": SQUARE_R},
                           "PlotCount": {"Float64": PLOTS}, "MapRadius": {"Float64": MAP_R}}}


rbx_export.LOOKS[NAME + "_HillsFar_Decor"] = ([round(v / 255, 4) for v in FAR_RGB], "SmoothPlastic")
rbx_export.LOOKS[NAME + "_Peaks_Decor"] = ([round(v / 255, 4) for v in PEAK_RGB], "SmoothPlastic")

ASSETS = {NAME: (build_town_ring, 40000)}
EXTRAS = {NAME: town_ring_rbx_extras}
