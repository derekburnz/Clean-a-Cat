"""The town ring's kit (issue 2324, Derek 2026-12-08: the environment "looks very shitty and poorly done ... look at
Catch a Cat Cafe again for what it would look like"): the trees, lamps, benches, hedges, beds, cottages and bunting
that town.py stands round Bubble Square. Each is Catch a Cat Cafe's piece of the same job (square.py, areakit.py,
backdrop.py there) rebuilt in Bubble Pastel inside the phone budget: a Ball draws about 430 triangles in Roblox, a
Cylinder 90 and a Block 12 (#1490), so round shapes are kept for what reads as round (crowns, a topiary cat) and
everything else is blocks.

Every piece is built in its own frame (x to its right, y to its back, z up; its front is -y) by a `Frame` standing
where the piece goes, so one builder serves a piece at any bearing on the ring. No piece has a face in another's
plane: a part that stands on another starts a hair inside it.
"""

import math

from mathutils import Matrix, Vector

TRUNK = "fur_hazel"
IRON = "sign_teal"                # lamp posts and their arms
GOLD = "gold_mid"
LEAVES = (("leaf_green", "paw_park"), ("leaf_dark", "leaf_green"), ("paw_park", "leaf_green"), ("spa_mint", "leaf_green"))
BLOSSOM = ("spa_bubblegum", "fur_rose")
CYPRESS = ("leaf_dark", "paw_woods", "fur_emerald")
BLOOMS = ("spa_bubblegum", "pastel_butter", "pastel_lilac", "spa_sky", "blush")
FLAGS = ("spa_bubblegum", "spa_mint", "pastel_butter", "spa_sky", "pastel_lilac", "blush")
WALLS = ("spa_sky", "pastel_butter", "spa_mint", "pastel_lilac", "spa_bubblegum", "spa_cream")
ROOFS = ("blush", "terracotta", "fur_slate", "nose_brick")
AWNINGS = ("spa_bubblegum", "spa_mint", "spa_sky", "pastel_butter")


class Frame:
    """A piece's own frame at (x, y, z), turned `turn` radians about Z."""

    def __init__(self, x, y, z=0.0, turn=0.0):
        self.M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(turn, 4, "Z")
        self.R = Matrix.Rotation(turn, 3, "Z")

    def p(self, lx, ly, lz):
        return tuple(self.M @ Vector((lx, ly, lz)))

    def rot(self, extra=None):
        if extra is None:
            return self.R
        if not isinstance(extra, Matrix):
            extra = Matrix.Rotation(extra[0], 3, extra[1])
        return self.R @ extra

    def box(self, b, c, size, sw, rot=None):
        b.box(self.p(*c), size, sw, bevel=False, rot=self.rot(rot))

    def base(self, b, c, size, sw, rot=None):
        """A box standing on c, its bottom face's middle."""
        self.box(b, (c[0], c[1], c[2] + size[2] / 2), size, sw, rot)

    def wedge(self, b, c, size, sw, rot=None):
        b.wedge(self.p(*c), size, sw, bevel=False, rot=self.rot(rot))

    def ball(self, b, c, r, sw, scale=(1, 1, 1)):
        b.sphere(self.p(*c), r, sw, segments=8, rings=5, scale=scale, rot=self.R)


# -- trees --------------------------------------------------------------------------------------------------------
def tree(b, placed, x, y, z, i, s=1.0, lobes=3, leaves=None):
    """A round tree after Cat Cafe's (areakit.tree_round, square._tree): a trunk with a root flare and a crown of
    one big ball with up to three smaller ones low on its sides and on top, in two greens. The trunk is blocks: a
    round trunk draws eight blocks' worth of triangles. `placed` gets (x, y, crown z, crown r) for the winter snow."""
    f = Frame(x, y, z, math.radians(47.0 * i))
    h = (5.4 + 1.1 * (i % 3)) * s
    a, c = leaves or LEAVES[i % len(LEAVES)]
    f.base(b, (0, 0, -0.05), (1.5 * s, 1.5 * s, 0.9 * s), TRUNK)
    f.base(b, (0, 0, 0.8 * s), (0.95 * s, 0.95 * s, h), TRUNK)
    r = 3.5 * s
    cz = h + 2.7 * s
    f.ball(b, (0, 0, cz), r, a)
    if lobes >= 2:
        f.ball(b, (0.62 * r, -0.2 * r, cz - 0.42 * r), 0.64 * r, c)
    if lobes >= 3:
        f.ball(b, (-0.58 * r, 0.3 * r, cz - 0.3 * r), 0.6 * r, a)
    if lobes >= 4:
        f.ball(b, (0.08 * r, 0.12 * r, cz + 0.62 * r), 0.5 * r, c)
    placed.append((x, y, z + cz + (0.5 * r if lobes >= 4 else 0.0), r * (0.62 if lobes >= 4 else 1.0)))


def cypress(b, placed, x, y, z, i, s=1.0):
    """A tall narrow tree for the sky line: one stretched ball on a short block trunk, so it costs a round tree's
    single crown and stands half as high again."""
    f = Frame(x, y, z)
    hh = (11.0 + 1.6 * (i % 3)) * s
    r = 2.3 * s
    f.base(b, (0, 0, -0.05), (0.9 * s, 0.9 * s, 2.4 * s), TRUNK)
    f.ball(b, (0, 0, 1.6 * s + hh / 2), r, CYPRESS[i % len(CYPRESS)], scale=(1.0, 1.0, hh / (2 * r)))
    top, cap = z + 1.6 * s + hh, 0.62 * r
    placed.append((x, y, top - cap, cap))


def far_tree(b, placed, x, y, z, i, s=1.0):
    """A tree nobody stands near: a block trunk and one ball."""
    f = Frame(x, y, z)
    h = (6.5 + 1.5 * (i % 3)) * s
    f.base(b, (0, 0, -0.05), (1.3 * s, 1.3 * s, h), TRUNK)
    f.ball(b, (0, 0, h + 2.8 * s), 4.0 * s, LEAVES[i % len(LEAVES)][0])
    placed.append((x, y, z + h + 2.8 * s, 4.0 * s))


# -- lamps --------------------------------------------------------------------------------------------------------
def post(b, g, x, y, z, post_h):
    """A lantern post: a foot, a pole with a gold collar, and a square lantern between a plate and a cap
    with a gold finial. The pole is 0.4 wide and the lantern plate `post_h` over the foot, which the winter
    dressing's garlands and candy stripes are fitted to."""
    f = Frame(x, y, z)
    f.base(b, (0, 0, -0.05), (1.0, 1.0, 0.75), IRON)
    f.base(b, (0, 0, 0.66), (0.4, 0.4, post_h - 0.61), IRON)
    f.base(b, (0, 0, post_h - 1.0), (0.62, 0.62, 0.22), GOLD)
    f.base(b, (0, 0, post_h), (1.2, 1.2, 0.16), IRON)
    f.base(g, (0, 0, post_h + 0.12), (0.9, 0.9, 1.0), "lamp_warm")
    f.base(b, (0, 0, post_h + 1.08), (1.3, 1.3, 0.2), IRON)
    f.base(b, (0, 0, post_h + 1.24), (0.5, 0.5, 0.36), GOLD)


def twin_lamp(b, g, x, y, z, turn):
    """A street lamp after Cat Cafe's square lamp: a stepped foot, a pole with a gold collar, a cross arm with a
    lantern hanging under each end (a roof over it, a gold foot under it) and a gold finial. The arm runs along the
    frame's x."""
    f = Frame(x, y, z, turn)
    f.base(b, (0, 0, -0.05), (1.2, 1.2, 0.5), IRON)
    f.base(b, (0, 0, 0.4), (0.8, 0.8, 0.5), IRON)
    f.base(b, (0, 0, 0.85), (0.42, 0.42, 8.9), IRON)
    f.base(b, (0, 0, 6.6), (0.66, 0.66, 0.24), GOLD)
    f.base(b, (0, 0, 9.2), (3.7, 0.3, 0.3), IRON)
    for sx in (1, -1):
        f.base(g, (sx * 1.5, 0, 8.3), (0.86, 0.86, 0.94), "lamp_warm")
        f.base(b, (sx * 1.5, 0, 9.0), (1.16, 1.16, 0.16), IRON)         # the lantern's roof
        f.base(b, (sx * 1.5, 0, 8.18), (0.56, 0.56, 0.16), GOLD)        # and its gold foot
    f.base(b, (0, 0, 9.72), (0.6, 0.6, 0.5), GOLD)


def path_lamp(b, g, x, y, z, turn):
    """The plain lamp along the garden paths, far from the square: a foot, a pole, an arm toward the frame's front
    and a lantern under it."""
    f = Frame(x, y, z, turn)
    f.base(b, (0, 0, -0.05), (0.9, 0.9, 0.6), IRON)
    f.base(b, (0, 0, 0.5), (0.36, 0.36, 8.5), IRON)
    f.base(b, (0, -0.7, 8.9), (0.5, 1.9, 0.3), IRON)
    f.base(g, (0, -1.3, 8.25), (0.9, 0.9, 0.66), "lamp_warm")


# -- seats, hedges and beds ---------------------------------------------------------------------------------------
def bench(b, x, y, z, turn, slats="spa_bubblegum", frame="spa_cream"):
    """A slatted bench after Cat Cafe's square bench: two seat slats and two back slats in a pastel on cream end
    frames, each a side panel whose top is the arm rest and a back post. 5 long, the seat 1.4 up, front -y."""
    f = Frame(x, y, z, turn)
    for ly in (-0.36, 0.3):
        f.base(b, (0, ly, 1.2), (5.0, 0.58, 0.2), slats)
    for lz in (1.8, 2.5):
        f.base(b, (0, 0.72, lz), (5.0, 0.2, 0.5), slats)
    for sx in (1, -1):
        f.base(b, (sx * 2.2, -0.02, -0.04), (0.3, 1.5, 2.05), frame)
        f.base(b, (sx * 2.2, 0.72, -0.03), (0.26, 0.3, 3.15), frame)


def hedge(b, placed, x, y, z, length, depth, h, turn):
    """A clipped hedge in two greens: a dark body and a narrower, lighter top. `placed` gets the top for the snow:
    (x, y, top z, length, depth, turn in degrees)."""
    f = Frame(x, y, z, turn)
    f.base(b, (0, 0, -0.05), (length, depth, h - 0.4), "leaf_dark")
    f.base(b, (0, 0, h - 0.5), (length - 0.5, depth - 0.5, 0.45), "leaf_green")
    placed.append((x, y, z + h - 0.05, length - 0.5, depth - 0.5, math.degrees(turn)))


def flower(fl, f, lx, ly, lz, sw, quarter=0.0):
    """A garden flower of three blocks (#1490): two flat petals crossed and a centre proud of them, its face tipped
    up toward the frame's front."""
    tip = Matrix.Rotation(math.radians(-32.0), 3, "X")
    for k, q in enumerate((0.0, 90.0)):
        f.box(fl, (lx, ly, lz), (1.5, 0.5, 0.24 + 0.02 * k), sw, tip @ Matrix.Rotation(math.radians(quarter + q), 3, "Z"))
    f.box(fl, (lx, ly, lz), (0.46, 0.46, 0.44), "spa_cream" if sw == "pastel_butter" else "pastel_butter",
          tip @ Matrix.Rotation(math.radians(quarter), 3, "Z"))


def topiary_cat(b, f, lx, ly, lz, s=1.0):
    """Cat Cafe's topiary cat (square.build_garden): a clipped bush sitting up with a round head, two ears and a
    tail, looking to the frame's front."""
    f.ball(b, (lx, ly + 0.1 * s, lz + 1.0 * s), 1.25 * s, "leaf_green")
    f.ball(b, (lx, ly - 0.25 * s, lz + 2.65 * s), 0.9 * s, "leaf_green")
    for sx in (1, -1):
        f.box(b, (lx + sx * 0.56 * s, ly - 0.25 * s, lz + 3.3 * s), (0.74 * s, 0.36 * s, 0.74 * s), "leaf_green",
              (math.radians(45.0), "Y"))
    f.box(b, (lx + 1.2 * s, ly + 0.55 * s, lz + 0.42 * s), (0.4 * s, 1.5 * s, 0.4 * s), "leaf_dark",
          (math.radians(-25.0), "Z"))


def bed(b, fl, x, y, z, turn, i, w=10.0, d=4.0):
    """A raised flower bed after Cat Cafe's square gardens: a cream kerb with a pink cap, soil, the topiary cat in
    the middle and two flowers either side of it."""
    f = Frame(x, y, z, turn)
    f.base(b, (0, 0, -0.04), (w, d, 0.8), "spa_cream")
    f.base(b, (0, 0, 0.74), (w + 0.3, d + 0.3, 0.16), "fur_rose")
    f.base(b, (0, 0, 0.84), (w - 0.6, d - 0.6, 0.12), "dark_wood")
    topiary_cat(b, f, 0.0, 0.2, 0.9)
    for k, lx in enumerate((-3.9, -2.4, 2.4, 3.9)):
        flower(fl, f, lx, -0.5 if k % 2 else 0.5, 1.34, BLOOMS[(i + k) % len(BLOOMS)], 22.5 * ((i + k) % 4))


# -- the town's houses --------------------------------------------------------------------------------------------
def cottage(b, placed, x, y, z, turn, i):
    """A pastel cottage for the edge of town (backdrop.cottage and Cat Cafe's townbuildings.py at a far house's
    cost): walls on a cream foot band, a gable roof with its ridge along the front, a chimney, a door under a little
    awning and two windows with sills. Its front (-y) faces where `turn` points it. `placed` gets the roof for the
    winter snow: (x, y, wall top z, width, depth, rise, turn)."""
    f = Frame(x, y, z, turn)
    w, d = 20.0, 13.0
    h = 9.5 + 1.2 * (i % 3)
    wall, roof = WALLS[i % len(WALLS)], ROOFS[i % len(ROOFS)]
    f.base(b, (0, 0, -0.06), (w, d, h + 0.06), wall)
    f.base(b, (0, 0, -0.04), (w + 0.4, d + 0.4, 1.0), "spa_cream")
    rise = 0.44 * d
    for s in (1, -1):
        f.wedge(b, (0, s * (d / 4 + 0.3), h + rise / 2), (w + 1.6, d / 2 + 0.6, rise), roof,
                (math.radians(0.0 if s < 0 else 180.0), "Z"))
    f.base(b, (w * 0.27, d * 0.14, h + rise * 0.2), (1.7, 1.7, rise * 1.0), "nose_brick")
    fy = -(d / 2 + 0.08)
    f.base(b, (0, fy, 0.9), (3.0, 0.3, 5.2), "wood_light")
    f.wedge(b, (0, fy - 0.8, 6.9), (4.4, 1.8, 0.9), AWNINGS[(i + 1) % len(AWNINGS)])
    for sx in (1, -1):
        f.base(b, (sx * w * 0.31, fy, 3.6), (3.4, 0.3, 3.0), "tile_sky")
        f.base(b, (sx * w * 0.31, fy - 0.07, 3.3), (4.0, 0.5, 0.32), "spa_cream")
    placed.append((x, y, z + h, w, d, rise, turn))


def tower(b, x, y, z, turn):
    """The clock tower from backdrop.py for the sky line: a cream shaft, a mint ledge, a bubblegum belfry with a
    blank clock face to the front and a blush roof. No writing and no hands that tell a time."""
    f = Frame(x, y, z, turn)
    f.base(b, (0, 0, -0.06), (7.0, 7.0, 26.06), "spa_cream")
    f.base(b, (0, 0, 25.98), (8.2, 8.2, 1.0), "spa_mint")
    f.base(b, (0, 0, 26.96), (6.4, 6.4, 6.0), "spa_bubblegum")
    f.base(b, (0, -3.3, 28.6), (3.6, 0.3, 3.6), "offwhite")
    f.box(b, (0, -3.5, 30.9), (0.3, 0.14, 1.4), "fur_slate")
    f.box(b, (0.5, -3.51, 30.4), (1.2, 0.14, 0.3), "fur_slate")
    for s in (1, -1):
        f.wedge(b, (0, s * 1.9, 34.9), (7.6, 3.8, 4.0), "blush", (math.radians(0.0 if s < 0 else 180.0), "Z"))


# -- bunting ------------------------------------------------------------------------------------------------------
def bunting(d, a, c, z, sag=1.3, cords=4, flags=8, k0=0):
    """A line of pennants from a to c (x, y), tied on at height z and sagging `sag` in the middle (Cat Cafe's
    CatCafe_Square_Bunting). The cord is `cords` thin bars; each flag is one thin square block hung by a corner."""
    a, c = Vector((a[0], a[1], 0.0)), Vector((c[0], c[1], 0.0))
    span = c - a
    turn = math.atan2(span.y, span.x)

    def at(s):
        p = a + span * s
        return Vector((p.x, p.y, z - sag * 4 * s * (1 - s)))

    for i in range(cords):
        p0, p1 = at(i / cords), at((i + 1) / cords)
        seg = p1 - p0
        d.box(tuple((p0 + p1) / 2), (seg.length + 0.08, 0.1, 0.1 + 0.004 * (i % 2)), "dark_wood", bevel=False,
              rot=seg.to_track_quat("X", "Z").to_matrix())
    R = Matrix.Rotation(turn, 3, "Z") @ Matrix.Rotation(math.radians(45.0), 3, "Y")
    for i in range(flags):                              # hung from the cord itself, not from the curve it follows
        s = (i + 0.5) / flags * cords
        j = min(int(s), cords - 1)
        p = at(j / cords).lerp(at((j + 1) / cords), s - j)
        d.box((p.x, p.y, p.z - 0.62), (1.0, 0.07, 1.0), FLAGS[(k0 + i) % len(FLAGS)], bevel=False, rot=R)
