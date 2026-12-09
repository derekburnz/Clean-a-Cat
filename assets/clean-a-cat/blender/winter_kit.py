"""The winter kit (issue 2365): the pieces every winter layer is made of, and the winter dress of the town's streets.

The pieces follow Derek's Catch a Cat Cafe winter sets (snowglobeset.py, snowyset.py and christmasitems.py: snow slabs
on roofs and sills, lamps with a snow cap, garlands with bulbs, wreaths, little snowy pines, drifts and presents),
rebuilt from blocks in our colours: a Block is 12 triangles in Roblox where a Ball is about 430 and a Cylinder 90
(style guide, issue 1490), so nothing here is round but a drift's two low Cylinders.

  bar, swag            a thin straight block; a sagging cord with bulbs hung under its straight pieces
  wreath, bow          a green ring of eight blocks with red berries and a bow; a red bow with two tails
  pine                 a little snowy fir of four square tiers, each turned 45 degrees, with bulbs
  drift, present       a low snow drift; a wrapped present

The street's dress (`street`, called by xmas.build_town_winter, so it is part of CleanACat_Area_TownWinter and needs
no code): everything stands where town._greens put the piece it dresses (town.PLACED).
  walk posts           snow on each lantern's cap and a red bow on the pole, facing the walk
  twin lamps           snow on both lantern roofs and the arm, a wreath with a bow on the pole, facing the walk
  path lamps           snow on the arm
  benches              snow on the seat and along the back's top slat (the island's six and the lawns' twelve)
  flower beds          snow over the soil (the flowers stand out of it) and a red scarf on the topiary cat
  gate signs           snow on the little roof and round both feet, a wreath standing on the roof and a row of bulbs
                       under its front edge, clear of the owner's name
  cottages, the tower  warm lit windows (`_Windows_Glow`, steady), snow on the sills, the door's awning and the
                       chimney, a wreath on the door; snow on the tower's roof and ledge
  the walks            string lights from post to post along both sides of every walk, and shovelled snow banks
                       along both edges, outside the walk, so the way itself stays clear
"""

import math

from mathutils import Matrix, Vector

import town
from town_kit import Frame

SNOW = "spa_tile"
BULBS = ("shirt_red", "gold_light", "fur_emerald", "eye_sky", "neon_pink")
GREENS = ("leaf_dark", "fur_emerald")
RED, RED_DARK = "shirt_red", "nose_brick"
CORD = "fur_charcoal"
WARM = "lamp_warm"


# -- the pieces ---------------------------------------------------------------------------------------------------
def bar(b, p0, p1, t, sw, w=None):
    """A thin straight block from p0 to p1, t thick (w across, where that differs)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    q = d.to_track_quat("X", "Z")
    b.box(tuple((p0 + p1) / 2), (d.length + t * 0.5, w or t, t), sw, bevel=False, rot=q.to_matrix())


def swag(b, g, a, c, sag, n, k0=0, t=0.09, size=0.26, sw=CORD):
    """A sagging cord from a to c (x, y, z each) in n straight pieces, a bulb hung under each piece's middle (a bulb
    hangs from the cord's own piece, never from the curve the pieces follow). Returns the next bulb number."""
    a, c = Vector(a), Vector(c)
    pts = []
    for i in range(n + 1):
        s = i / n
        p = a.lerp(c, s)
        pts.append(Vector((p.x, p.y, p.z - sag * 4 * s * (1 - s))))
    for i in range(n):
        # pieces overlap at each joint: every other one is a little slimmer across, so their sides share no plane
        bar(b, pts[i], pts[i + 1], t, sw, w=t * (1.0 - 0.12 * (i % 2)))
        m = (pts[i] + pts[i + 1]) / 2
        zc = m.z - t / 2 - size * 0.6 + 0.03 - 0.004 * (i % 2)     # the bulb's top tucked into the cord
        g.box((m.x, m.y, zc), (size, size, size * 1.2), BULBS[(k0 + i) % len(BULBS)], bevel=False)
    return k0 + n


def bow(b, f, c, k=1.0, tails=True):
    """A red bow facing the frame's front (-y), its knot at c: two wings, a knot and two tails."""
    x, y, z = c
    for sx in (1, -1):
        f.box(b, (x + sx * 0.31 * k, y, z + 0.05 * k), (0.52 * k, 0.2 * k, 0.36 * k), RED,
              (math.radians(-sx * 15.0), "Y"))     # 15: a wreath's low blocks lie at 22.5, never one plane
        if tails:
            f.box(b, (x + sx * 0.17 * k, y + 0.03 * k, z - 0.38 * k), (0.17 * k, 0.12 * k, 0.56 * k), RED,
                  (math.radians(sx * 14.0), "Y"))
    f.box(b, (x, y - 0.05 * k, z), (0.25 * k, 0.25 * k, 0.25 * k), RED_DARK)


def wreath(b, g, f, c, r=0.8, t=0.36, depth=0.3, bowed=True, berries=True):
    """A wreath facing the frame's front (-y), its middle at c and its back `depth` / 2 behind c: eight green blocks
    round a ring of radius r, four red berries (`berries`), a red bow at the bottom and a gold glint on its knot (in g)."""
    x, y, z = c
    n = 8
    seg = 2 * r * math.tan(math.pi / n) + t * 0.42
    for j in range(n):
        a = 2 * math.pi * (j + 0.5) / n
        f.box(b, (x + r * math.cos(a), y, z + r * math.sin(a)), (seg, depth - 0.04 * (j % 2), t), GREENS[j % 2],
              (-(a + math.pi / 2), "Y"))
    for j in range(4 if berries else 0):
        a = 2 * math.pi * (j + 0.5) / 4 + 0.35
        f.box(b, (x + r * math.cos(a), y - depth / 2 - 0.03, z + r * math.sin(a)), (0.17, 0.14, 0.17), RED)
    if bowed:
        bow(b, f, (x, y - depth / 2 - 0.06, z - r), k=r / 0.8)
        if g is not None:
            f.box(g, (x, y - depth / 2 - 0.24 * r / 0.8, z - r), (0.1, 0.06, 0.1), "gold_light")


def pine(b, g, x, y, z, h=4.0, turn=0.0, k0=0):
    """A little snowy fir h tall standing at (x, y, z): a trunk, four square tiers in two greens, each turned 45
    degrees from the one under it, snow on every tier, and a bulb on four corners of the three low tiers (in g)."""
    f = Frame(x, y, z, turn)
    f.base(b, (0, 0, -0.04), (0.11 * h, 0.11 * h, 0.2 * h), "fur_hazel")
    n = k0
    for i, (t0, w) in enumerate(((0.14, 0.56), (0.34, 0.45), (0.53, 0.33), (0.70, 0.21))):
        ww, th = w * h, 0.23 * h
        q = (math.radians(45.0 * (i % 2)), "Z")
        f.base(b, (0, 0, t0 * h), (ww, ww, th), GREENS[i % 2], q)
        f.base(b, (0, 0, (t0 + 0.23) * h - 0.04), (ww * 0.78, ww * 0.78, 0.05 * h), SNOW, q)
        if g is not None and i < 3:
            for j in range(4):
                a = math.radians(45.0 * (i % 2) + 45.0 + 90.0 * j)
                rr = ww * 0.5 * math.sqrt(2) - 0.02 * h
                s = 0.055 * h
                f.box(g, (rr * math.cos(a), rr * math.sin(a), (t0 + 0.06) * h), (s, s, s * 1.2), BULBS[n % len(BULBS)],
                      (a, "Z"))
                n += 1
    f.base(b, (0, 0, 0.9 * h), (0.1 * h, 0.1 * h, 0.1 * h), SNOW, (math.radians(45.0), "Z"))
    return n


def drift(b, x, y, z, r=1.2, h=0.6, lean=(0.2, 0.0)):
    """A low snow drift on the ground at (x, y, z): two low Cylinders, the top one smaller and off to one side."""
    b.cyl_base((x, y, z - 0.05), r, h * 0.55 + 0.05, SNOW, segments=10, bevel=False)
    b.cyl_base((x + lean[0] * r, y + lean[1] * r, z + h * 0.5), r * 0.62, h * 0.5, SNOW, segments=10, bevel=False)


def present(b, f, c, s, sw, rib, turn=0.0):
    """A wrapped present standing on c (frame coordinates), s wide, turned `turn` radians: a box and two ribbons."""
    x, y, z = c
    q = (turn, "Z")
    f.base(b, (x, y, z), (s, s, s * 0.85), sw, q)
    f.base(b, (x, y, z + 0.01), (s + 0.06, s * 0.2, s * 0.85 + 0.03), rib, q)
    f.base(b, (x, y, z + 0.02), (s * 0.2, s + 0.1, s * 0.85 + 0.06), rib, q)


# -- the street's dress -------------------------------------------------------------------------------------------
def _toward_walk(bearing, side):
    """The turn of a frame at a walk's edge whose front (-y) faces the walk's middle line."""
    return town.facing(bearing) - side * math.pi / 2


def walk_post(b, g, x, y, z, bearing, side):
    f = Frame(x, y, z, _toward_walk(bearing, side))
    h = town.POST_H
    f.base(b, (0, 0, h + 1.25), (1.12, 1.12, 0.22), SNOW)                 # on the lantern's cap, round the finial
    bow(b, f, (0, -0.27, h - 1.75), k=1.25, tails=False)


def twin_lamp(b, g, x, y, z, bearing, side=1):
    f = Frame(x, y, z, town.facing(bearing) + math.pi / 2)               # the lamp's own frame: its arm along x
    for sx in (1, -1):
        f.base(b, (sx * 1.5, 0, 9.13), (1.0, 1.0, 0.2), SNOW)             # the lantern's roof, either side of the arm
    f.base(b, (0, 0, 9.47), (3.5, 0.52, 0.17), SNOW)                      # along the arm, 0.05 proud of the 0.42 post
    w = Frame(x, y, z, _toward_walk(bearing, side))
    wreath(b, g, w, (0, -0.33, 5.3), r=0.85, berries=False)


def path_lamp(b, g, x, y, z, turn):
    f = Frame(x, y, z, turn)
    f.base(b, (0, -0.7, 9.17), (0.64, 1.8, 0.18), SNOW)


def bench(b, g, x, y, z, turn):
    f = Frame(x, y, z, turn)
    f.base(b, (0, -0.03, 1.37), (4.0, 1.12, 0.2), SNOW)
    f.base(b, (0, 0.72, 2.97), (4.06, 0.32, 0.17), SNOW)


def bed(b, g, x, y, z, turn, i):
    f = Frame(x, y, z, turn)
    f.base(b, (0, 0, 0.93), (9.2, 3.2, 0.24), SNOW)
    f.base(b, (0, 0.12, 2.75), (2.1, 2.1, 0.36), RED)                     # the topiary cat's scarf, round its neck
    f.box(b, (0.5, -0.95, 2.45), (0.5, 0.22, 0.9), RED, (math.radians(8.0), "Y"))


def gate(b, g, k):
    """Spa k's gate sign: the frame is the board's, its front (-y) toward the circle."""
    w, h = town.GATE_SCREEN
    x, y = town._gate_xy(k)
    f = Frame(x, y, town.Z_FORE, town.facing(town.plot_bearing(k)))
    top = town.GATE_Z + h + 0.86                                           # the little roof's top
    f.base(b, (0, 0, top - 0.03), (w + 1.9, 0.86, 0.25), SNOW)
    for sx in (1, -1):
        f.base(b, (sx * (w / 2 + 0.55), 0.06, -0.02), (1.5, 1.5, 0.5), SNOW)
    # the wreath stands on the roof's snow (issue 2534: its bow and tails hung down into the roof and read as inside
    # the sign): the ring's two low blocks sunk 0.03 into the snow's top, its bow on its top, tails left off
    r, t, snow = 0.72, 0.34, top + 0.22
    a = math.radians(67.5)                                                 # the low blocks' angle off the upright
    seg = 2 * r * math.tan(math.pi / 8) + t * 0.42
    low = r * math.sin(a) + (t / 2) * math.sin(a) + (seg / 2) * math.cos(a)   # middle to a low block's lowest corner
    zc = snow - 0.03 + low
    wreath(b, g, f, (0, 0, zc), r=r, t=t, berries=False, bowed=False)
    bow(b, f, (0, -0.21, zc + r), k=r / 0.8, tails=False)
    f.box(g, (0, -0.15 - 0.24 * r / 0.8, zc + r), (0.1, 0.06, 0.1), "gold_light")
    for j in range(5):                                                     # bulbs under the roof's front edge
        lx = (j - 2) * (w + 1.0) / 5
        f.box(g, (lx, -0.36, top - 0.3 - 0.13 + 0.03), (0.26, 0.2, 0.26), BULBS[(j + k) % len(BULBS)])


def cottage(b, g, x, y, z, turn, i, panes=None):
    """A cottage's winter: `panes` takes the lit windows (steady, not twinkling); g when left out."""
    panes = g if panes is None else panes
    f = Frame(x, y, z, turn)
    w, d = 20.0, 13.0
    h = 9.5 + 1.2 * (i % 3)
    rise = 0.44 * d
    fy = -(d / 2 + 0.08)
    for sx in (1, -1):
        f.base(panes, (sx * w * 0.31, fy - 0.03, 3.85), (2.9, 0.3, 2.5), WARM)
        f.base(b, (sx * w * 0.31, fy - 0.07, 3.57), (3.8, 0.56, 0.18), SNOW)
    tip = math.atan2(0.9, 1.8)                                             # the door's awning: a slab on its slope
    n = Vector((0, -math.sin(tip), math.cos(tip)))
    c = Vector((0, fy - 0.8, 6.9)) + n * 0.05
    f.box(b, tuple(c), (4.2, 1.85, 0.16), SNOW, (tip, "X"))
    f.base(b, (w * 0.27, d * 0.14, h + rise * 1.2 - 0.03), (1.9, 1.9, 0.26), SNOW)
    f.box(b, (0, fy - 0.2, 4.9), (1.25, 0.14, 1.25), GREENS[0], (math.radians(45.0), "Y"))   # the door's wreath
    f.box(b, (0, fy - 0.29, 4.9), (0.5, 0.14, 0.5), RED, (math.radians(45.0), "Y"))


def tower(b, g, x, y, z, turn):
    f = Frame(x, y, z, turn)
    f.base(b, (0, 0, 26.95), (8.0, 8.0, 0.22), SNOW)                       # on the ledge, round the belfry
    tip = math.atan2(4.0, 3.8)
    long = math.hypot(4.0, 3.8)
    for s in (1, -1):                                                      # a slab on each roof slope
        n = Vector((0, s * math.sin(tip), math.cos(tip)))
        c = Vector((0, s * 1.9, 34.9)) + n * 0.07
        f.box(b, tuple(c), (7.3, long * 0.84, 0.2), SNOW, (-s * tip, "X"))


LAWN_SNOW = 0.2                     # the top of the winter town's snow plate over the lawns (xmas._snow)
WALK_LIGHTS = 8                     # bulbs in the string between a walk's two posts on one side
BANK = ((63.6, 78.2), (81.8, 98.2), (101.8, 108.6))   # the snow banks beside a walk: from and to radius


def walk(b, g, k, n0=0):
    """Walk k's lights and banks: a string from the post at 80 to the post at 100 on both sides, and banks between
    the lamps and posts along both edges, 0.5 clear of the walk's own edge."""
    brg = town.plot_bearing(k)
    r0, r1 = town.WALK_POSTS
    dx = town.WALK_W / 2 + 1.6
    n = n0
    for sx in (1, -1):
        a = town.at(r0, brg, sx * dx)
        c = town.at(r1, brg, sx * dx)
        n = swag(b, g, (a[0], a[1], town.lawn_z(r0) + town.POST_H - 0.3), (c[0], c[1], town.lawn_z(r1) + town.POST_H - 0.3),
                 1.1, WALK_LIGHTS, n)
        for j, (ra, rb) in enumerate(BANK):
            rm = (ra + rb) / 2
            x, y = town.at(rm, brg, sx * (dx + 0.1))
            f = Frame(x, y, LAWN_SNOW, town.facing(brg))
            e = 0.004 * (j + (sx > 0))
            f.base(b, (0, 0, -0.1 - e), (1.9, rb - ra, 0.75), SNOW)
            if j < 2:
                f.base(b, (-sx * 0.12, 0.3 * (j % 2), 0.55), (1.15, (rb - ra) * 0.8, 0.5), SNOW)
    return n


def street(b, g, panes):
    """The whole street's dress: b the snow, bows and wreaths, g the twinkling bulbs, panes the cottages' windows.
    Call after town._greens has run, so town.PLACED is filled."""
    P = town.PLACED
    for x, y, z, brg, side in P["walk_post_frames"]:
        walk_post(b, g, x, y, z, brg, side)
    for x, y, z, brg, side in P["twin_lamps"]:
        twin_lamp(b, g, x, y, z, brg, side)
    for x, y, z, turn in P["path_lamps"]:
        path_lamp(b, g, x, y, z, turn)
    for x, y, z, turn in P["benches"]:
        bench(b, g, x, y, z, turn)
    for x, y, z, turn, i in P["beds"]:
        bed(b, g, x, y, z, turn, i)
    for x, y, z, turn, i in P["cottages"]:
        cottage(b, g, x, y, z, turn, i, panes)
    for x, y, z, turn in P["tower"]:
        tower(b, g, x, y, z, turn)
    n = 0
    for k in range(1, town.PLOTS + 1):
        gate(b, g, k)
        n = walk(b, g, k, n)
