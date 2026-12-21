"""The free pet stand of Bubble Square, rebuilt (issue 3600; Derek on 2026-12-19: "the station/pet for it kind of sucks
put on opus 5.5 extra and have it go through and re-work that area/menu").

The group stand (group_stand.py) showed Starcoat sitting on a present while the gift was a gift crate (giftCrate on
since 2026-11-26), under a busy lilac beam and a sign that took words to read. This stand shows what the player gets:
the gift crate itself, big and open, with the pets that can come out of it popping up out of it in turn (the game's
client does that with the real pet models, GroupStandController and FreePetShowRules). It stands in place of the group
stand while the switch freePetStand is on (TownPropRules' swap).

  CleanACat_Prop_FreePetStand  stands at the town's `Spot_Gift`, its front (-Y here, the LookVector in Roblox) toward
                               the fountain. Pivot: the middle of the dais on the ground. 7.4 studs across, the star's
                               top 10.1 up.

    The main object: a round cream step with a gold rim and a mint carpet, three gold paw prints leading in from the
    front; on it the gift crate 1.55 times the size of the one the player opens (crates.py's CleanACat_Prop_GiftCrate:
    a pink frame, cream slats, a gold ribbon down every side, a gold paw medallion on the front), a pink cushion
    inside; four candy striped posts on gold feet at the corners, carrying a round striped canopy (cream, pink,
    cream) with a scalloped edge in pink and cream, a gold ball on its top.
    `_Lid_Swing`       the crate's lid, opened back over the hinge (LID_OPEN): a pink lid with the gold ribbon cross
                       and a big gold bow; pivot on the hinge line, so the game can bounce it a few degrees as a pet
                       pops out (root attribute LidPopDegrees; turn about the pivot's X in Roblox).
    `_Glow`            a warm light plate inside the crate, under the rim (Neon): the crate glows from inside.
    `_Bulbs_Glow`      a bulb at each scallop's tip (Neon; Twinkle true).
    `_Star_Glow`       the turning star over the canopy (Neon), a child Model pivoted at its middle with Spin true
                       and SpinSeconds 12, two stars crossed so it never turns edge on.
    `_Barrier`         the collision box, never drawn: the step as a low disc, a column from the crate up to the
                       canopy (the pets pop inside it), the four posts and the canopy. Every drawn part is
                       walk-through.

  Attachments, all in the main object's biggest part:
    ShowSeat       the crate's floor inside, facing the front: a popping pet's pivot starts here, hidden
    PromptAnchor   the front edge of the dais, 3 studs up: the walk-up ring's middle and the card's anchor
    BangAnchor     1.8 studs over the star, for the shared red "!"
    Sparkle        over the crate's open top
  Root attributes: ShowScale (the popping pet's size over its PetScale), ShowRise (studs from ShowSeat to where a
  popped pet's feet stand, over the rim), LidPopDegrees.

What changed from the group stand, and why:
  * the gift crate is the stand: the stand shows the very thing the player gets, as the card does
  * real pets pop out of it in turn, so a player sees from across the square that pets come from it
  * one clear shape with one colour story (cream, pink, mint, gold): no lilac beam, no sign to decode, no ropes,
    stanchions or six presents round it
  * smaller (7.4 across, was 9.6) so its walk-up ring in front can sit back off the road round the fountain
  * every piece rests on another (library/areas/model/tools/grounded.py walks the parts up from the ground)

Issue 3760 (Derek 2026-12-21: "i can see the z fighting on the free pet crate when walking"): the slats and rails ran
0.02 into the corner posts, so the export's unfight pushed the top and bottom slats back 0.02, right into the plane of
the brown wall behind them, on all four sides. The walls now sit WALL_IN (0.09) in from the sides, behind the slats'
backs, and the slats and rails end at the posts, so no face of theirs meets a post's or a wall's.
"""

import math

from mathutils import Matrix, Vector

import rbx_export
from common import Builder
from stations import _tris

NAME = "CleanACat_Prop_FreePetStand"
rbx_export.MODEL_PROPS["_FreePetStand"] = {"ModelStreamingMode": "Atomic"}   # the lid, the star and the show arrive together

DAIS_R = 3.7
STONE, RIM, CARPET = 0.3, 0.08, 0.06
FLOOR = STONE + RIM + CARPET                    # the carpet's top, 0.44
K = 1.55                                        # the crate over the gift crate the player opens
W, D, H = 2.4 * K, 2.0 * K, 1.55 * K            # 3.72 wide, 3.1 deep, 2.4 to the rim
CY = 0.3                                        # the crate's middle, a little back so the front has carpet
WALL = 0.1 * K
WALL_IN = 0.09                                  # the walls' outer faces this far in from the crate's sides (#3760)
POST_C = 0.22 * K                               # a corner post's side
RAIL_LO, RAIL_HI = 0.22 * K, 0.2 * K
SLATS = 3
GAP = 0.05 * K
SEAT = 0.2 * K                                  # the cushion's top inside, over the crate's floor
LID_T = 0.2 * K
LID_OVER = 0.06 * K
LID_OPEN = 100.0                                # degrees the lid stands open past closed
POST_AT = 2.4                                   # the canopy posts at (+-POST_AT, +-POST_AT)
POST_W = 0.42
POST_TOP = 7.0
CANOPY_R, CANOPY_H = 3.95, 1.9
SCALLOPS = 20
SCALLOP_R = 0.44
STAR_R = 0.8
BALL_R = 0.3
STAR_Z = POST_TOP + CANOPY_H + BALL_R * 2 + STAR_R + 0.15
SPIN_SECONDS = 12.0
SHOW_SCALE = 2.6                                # a popped pet this many times its PetScale
LID_POP = 12.0

GOLD, GOLD_LIGHT, GOLD_DARK = "gold_mid", "gold_light", "gold_dark"
CREAM, PINK, PINK_DEEP, MINT = "spa_cream", "spa_bubblegum", "fur_strawberry", "spa_mint"
FRAME, SLAT, DARK = "spa_bubblegum", "spa_cream", "fur_latte"
BULBS = ("sparkle", "lamp_warm", "neon_pink")


def _span(b, lo, hi, swatch):
    """A block from corner lo to corner hi."""
    b.box(tuple((a + c) / 2 for a, c in zip(lo, hi)), tuple(abs(c - a) for a, c in zip(lo, hi)), swatch, bevel=False)


def _paw(b, x, y, z, k, sw, turn=0.0):
    """A paw print lying flat on the carpet at (x, y), z its underside: a pad and four toes."""
    r = Matrix.Rotation(math.radians(turn), 3, "Z")

    def at(dx, dy):
        p = r @ Vector((dx * k, dy * k, 0))
        return (x + p.x, y + p.y, z)

    b.cyl_base(at(0, -0.06), 0.2 * k, 0.03, sw, segments=12, bevel=False)
    for dx, dy in ((-0.24, 0.16), (-0.09, 0.27), (0.09, 0.27), (0.24, 0.16)):
        b.cyl_base(at(dx, dy), 0.075 * k, 0.03, sw, segments=10, bevel=False)


def _dais(b):
    """The round step: cream stone, a gold rim, the mint carpet, and three gold paws leading in from the front."""
    b.cyl_base((0, 0, 0), DAIS_R, STONE, CREAM, segments=28, bevel=False)
    b.cyl_base((0, 0, STONE), DAIS_R - 0.16, RIM, GOLD, segments=28, bevel=False)
    b.cyl_base((0, 0, STONE + RIM), DAIS_R - 0.32, CARPET, MINT, segments=28, bevel=False)
    for i, (x, y) in enumerate(((0.35, -3.0), (-0.35, -2.45), (0.3, -1.9))):
        _paw(b, x, y, FLOOR - 0.005, 1.0, GOLD_LIGHT, turn=(-1) ** i * 6)


def _crate(b, g):
    """The gift crate at (0, CY) on the carpet, open at the top: its floor and cushion, three cream slats on each side
    between pink rails and corner posts, a gold ribbon down every side, the paw medallion on the front, two hinges at
    the back and the warm light inside."""
    z0 = FLOOR
    hw, hd = W / 2, D / 2
    b.box_base((0, CY, z0 + 0.012), (W - 0.1, D - 0.1, 0.088), DARK, bevel=False)                    # the floor
    b.box_base((0, CY, z0 + 0.1), (W - 2 * WALL - 0.3, D - 2 * WALL - 0.3, SEAT - 0.1), PINK_DEEP, bevel=False)
    zone = H - RAIL_LO - RAIL_HI
    slat_h = (zone - GAP * (SLATS + 1)) / SLATS
    for sy in (1, -1):                                                                             # front and back
        y = CY + sy * (hd - WALL_IN - WALL / 2)
        b.box_base((0, y, z0 + 0.02), (W - 2 * WALL_IN - 0.02, WALL, H - 0.03), DARK, bevel=False)
        for i in range(SLATS):
            z = z0 + RAIL_LO + GAP + i * (slat_h + GAP)
            b.box_base((0, CY + sy * (hd - 0.04), z), (W - 2 * POST_C, 0.06, slat_h), SLAT, bevel=False)
        b.box_base((0, CY + sy * (hd - 0.04), z0 + 0.006), (W - 2 * POST_C, 0.07, RAIL_LO - 0.006), FRAME,
                   bevel=False)
        b.box_base((0, CY + sy * (hd - 0.04), z0 + H - RAIL_HI), (W - 2 * POST_C, 0.07, RAIL_HI), FRAME,
                   bevel=False)
        # the ribbon down the middle of the front and the back, over the slats and the rails
        b.box_base((0, CY + sy * (hd + 0.005), z0 + 0.01), (0.34 * K, 0.1, H - 0.047), GOLD, bevel=False)
    for sx in (1, -1):                                                                             # the two sides
        x = sx * (hw - WALL_IN - WALL / 2)
        b.box_base((x, CY, z0 + 0.03), (WALL, D - 2 * WALL_IN - 2 * WALL - 0.004, H - 0.05), DARK, bevel=False)
        for i in range(SLATS):
            z = z0 + RAIL_LO + GAP + i * (slat_h + GAP)
            b.box_base((sx * (hw - 0.04), CY, z), (0.06, D - 2 * POST_C, slat_h), SLAT, bevel=False)
        b.box_base((sx * (hw - 0.04), CY, z0 + 0.006), (0.07, D - 2 * POST_C, RAIL_LO - 0.006), FRAME,
                   bevel=False)
        b.box_base((sx * (hw - 0.04), CY, z0 + H - RAIL_HI), (0.07, D - 2 * POST_C, RAIL_HI), FRAME,
                   bevel=False)
        b.box_base((sx * (hw + 0.005), CY, z0 + 0.01), (0.1, 0.34 * K, H - 0.047), GOLD, bevel=False)
        for sy in (1, -1):                                                                         # corner posts
            b.box_base((sx * (hw - POST_C / 2), CY + sy * (hd - POST_C / 2), z0), (POST_C, POST_C, H - 0.006), FRAME,
                       bevel=False)
    for sx in (1, -1):                                                                             # gold hinges
        b.cyl((sx * 0.62 * K, CY + hd + 0.055, z0 + H - 0.03), 0.1, 0.5, GOLD, segments=8,
              rot=(math.radians(90), "Y"), bevel=False)
    # the paw medallion on the ribbon at the front: a gold coin, a cream face and a pink paw
    y, zc = CY - hd - 0.06, z0 + H * 0.5
    b.cyl((0, y, zc), 0.5, 0.08, GOLD_DARK, segments=18, rot=(math.radians(90), "X"), bevel=False)
    b.cyl((0, y - 0.04, zc), 0.42, 0.08, CREAM, segments=18, rot=(math.radians(90), "X"), bevel=False)
    py = y - 0.085
    b.box((0, py, zc - 0.1), (0.3, 0.03, 0.22), PINK_DEEP, bevel=False)
    for x, dz in ((-0.22, 0.06), (-0.08, 0.17), (0.08, 0.17), (0.22, 0.06)):
        b.box((x, py, zc + dz), (0.11, 0.03, 0.11), PINK_DEEP, bevel=False)
    # the light inside, under the rim, inside the walls
    g.box((0, CY, z0 + H - 0.42), (W - 2 * WALL - 0.36, D - 2 * WALL - 0.36, 0.06), "sparkle", bevel=False)


def _lid(mat):
    """The lid, built about its hinge (the origin) and opened LID_OPEN degrees back: the pink lid, a cream panel, the
    gold ribbon cross and a big gold bow."""
    b = Builder()
    turn = Matrix.Rotation(math.radians(-LID_OPEN), 3, "X")         # closed it reaches forward (-y); this lifts it

    def put(c):
        return tuple(turn @ Vector(c))

    ln = D + LID_OVER
    b.box(put((0, -ln / 2, LID_T / 2 + 0.004)), (W + 2 * LID_OVER, ln, LID_T), FRAME, bevel=False, rot=turn)
    b.box(put((0, -D / 2, LID_T + 0.035)), (W - 0.5 * K, D - 0.5 * K, 0.07), CREAM, bevel=False, rot=turn)
    b.box(put((0, -ln / 2, 0.012 + (LID_T + 0.088) / 2)), (0.34 * K, ln + 0.03, LID_T + 0.088), GOLD, bevel=False,
          rot=turn)
    b.box(put((0, -D / 2, 0.016 + (LID_T + 0.088) / 2)), (W + 2 * LID_OVER + 0.03, 0.34 * K, LID_T + 0.088), GOLD,
          bevel=False, rot=turn)
    top = LID_T + 0.1
    for sx in (1, -1):                                              # the bow: two loops leaned out and a knot
        loop = turn @ Matrix.Rotation(math.radians(-sx * 28), 3, "Y")
        b.box(put((sx * 0.3 * K, -D / 2, top + 0.17 * K)), (0.56 * K, 0.26 * K, 0.3 * K), GOLD, bevel=False, rot=loop)
        b.box(put((sx * 0.31 * K, -D / 2 - 0.1 * K, top + 0.18 * K)), (0.3 * K, 0.07, 0.14 * K), GOLD_LIGHT,
              bevel=False, rot=loop)
    b.box(put((0, -D / 2, top + 0.13 * K)), (0.26 * K, 0.3 * K, 0.26 * K), GOLD_DARK, bevel=False, rot=turn)
    return _tris(b.finalize(NAME + "_Lid_Swing", mat, bevel=0, location=(0, CY + D / 2, FLOOR + H)))


def _posts(b):
    """Four candy striped posts on gold feet with gold heads, at the corners, carrying the canopy."""
    for sx in (1, -1):
        for sy in (1, -1):
            x, y = sx * POST_AT, sy * POST_AT
            b.box_base((x, y, FLOOR), (POST_W + 0.26, POST_W + 0.26, 0.2), GOLD, bevel=False)
            b.box_base((x, y, FLOOR + 0.2), (POST_W, POST_W, POST_TOP - FLOOR - 0.36), "offwhite", bevel=False)
            z = FLOOR + 0.6
            while z + 0.42 < POST_TOP - 0.4:                         # candy bands
                b.box_base((x, y, z), (POST_W + 0.06, POST_W + 0.06, 0.42), PINK, bevel=False)
                z += 0.95
            b.box_base((x, y, POST_TOP - 0.16), (POST_W + 0.2, POST_W + 0.2, 0.16), GOLD, bevel=False)


def _canopy(b, g):
    """The round canopy on the posts: three bands up a cone (cream, pink, cream), a scalloped edge in pink and cream
    with a bulb at each tip, and a gold ball on top."""
    z = POST_TOP
    bands = ((0.0, 0.42, CREAM), (0.42, 0.74, PINK), (0.74, 1.0, CREAM))
    for lo, hi, sw in bands:
        r0 = CANOPY_R + (0.3 - CANOPY_R) * lo
        r1 = CANOPY_R + (0.3 - CANOPY_R) * hi
        b.cyl_base((0, 0, z + CANOPY_H * lo), r0, CANOPY_H * (hi - lo), sw, segments=24, bevel=False, radius2=r1)
    b.cyl_base((0, 0, z - 0.12), CANOPY_R - 0.05, 0.14, GOLD, segments=24, bevel=False)           # its gold hem
    for k in range(SCALLOPS):
        a = 2 * math.pi * (k + 0.5) / SCALLOPS
        c, s = math.cos(a), math.sin(a)
        r = CANOPY_R - 0.2                           # sunk into the hem, so each one hangs from it
        face = Matrix.Rotation(a + math.pi / 2, 3, "Z") @ Matrix.Rotation(math.pi / 2, 3, "X")
        b.cyl((r * c, r * s, z - 0.1), SCALLOP_R, 0.06 + 0.004 * (k % 2), (PINK, CREAM)[k % 2], segments=14,
              bevel=False, rot=face)
        g.box((r * c, r * s, z - 0.1 - SCALLOP_R - 0.04), (0.17, 0.17, 0.17), BULBS[k % len(BULBS)],
              bevel=False, rot=Matrix.Rotation(a, 3, "Z"))
    top = z + CANOPY_H
    b.cyl_base((0, 0, top - 0.04), 0.34, 0.12, GOLD, segments=12, bevel=False)
    b.sphere((0, 0, top + 0.08 + BALL_R), BALL_R, GOLD_LIGHT, segments=12, rings=8)
    b.box_base((0, 0, top + 0.08 + 2 * BALL_R - 0.04), (0.14, 0.14, STAR_Z - (top + 0.08 + 2 * BALL_R)), GOLD,
               bevel=False)


def _star(mat):
    """The turning star, drawn about its middle: two gold stars crossed, a pale heart in each."""
    s = Builder()
    for turn in (0.0, 90.0):
        rot = Matrix.Rotation(math.radians(turn), 3, "Z") @ Matrix.Rotation(math.pi / 2, 3, "X")
        s.star((0, 0, 0), STAR_R, 0.36, 0.26 - turn * 0.0002, GOLD_LIGHT, rot=rot)
        s.star((0, 0, 0), 0.4, 0.17, 0.36 - turn * 0.0002, "sparkle", rot=rot)
    return _tris(s.finalize(NAME + "_Star_Glow", mat, bevel=0, location=(0, 0, STAR_Z)))


def _barrier(mat):
    """The collision box: a hair inside the drawn shapes, so a foot rests on what the eye sees."""
    c = Builder()
    c.cyl_base((0, 0, 0.01), DAIS_R - 0.03, FLOOR - 0.02, CREAM, segments=28, bevel=False)
    _span(c, (-W / 2 - 0.02, CY - D / 2 - 0.02, FLOOR - 0.01), (W / 2 + 0.02, CY + D / 2 + 0.6, POST_TOP - 0.02), CREAM)
    for sx in (1, -1):
        for sy in (1, -1):
            x, y = sx * POST_AT, sy * POST_AT
            _span(c, (x - 0.2, y - 0.2, FLOOR - 0.01), (x + 0.2, y + 0.2, POST_TOP - 0.02), CREAM)
    c.cyl_base((0, 0, POST_TOP - 0.02), CANOPY_R - 0.06, CANOPY_H * 0.6, CREAM, segments=24, bevel=False)
    return _tris(c.finalize(NAME + "_Barrier", mat, bevel=0))


def build_stand(mat):
    b, g, k = Builder(), Builder(), Builder()
    _dais(b)
    _crate(b, k)
    _posts(b)
    _canopy(b, g)
    return [_tris(b.finalize(NAME, mat, bevel=0)), _lid(mat), k.finalize(NAME + "_Glow", mat, bevel=0),
            g.finalize(NAME + "_Bulbs_Glow", mat, bevel=0), _star(mat), _barrier(mat)]


def rbx_extras():
    seat = FLOOR + SEAT
    return {"attachments": [(NAME, "ShowSeat", Matrix.Translation((0.0, CY, seat))),
                            (NAME, "PromptAnchor", Matrix.Translation((0.0, -DAIS_R + 0.6, 3.0))),
                            (NAME, "BangAnchor", Matrix.Translation((0.0, 0.0, STAR_Z + STAR_R + 1.8))),
                            (NAME, "Sparkle", Matrix.Translation((0.0, CY, FLOOR + H + 1.0)))],
            "attributes": {"ShowScale": {"Float64": SHOW_SCALE},
                           "ShowRise": {"Float64": round(FLOOR + H + 0.15 - seat, 3)},
                           "LidPopDegrees": {"Float64": LID_POP}},
            "model_attributes": {"_Star_Glow": {"Spin": True, "SpinSeconds": {"Float64": SPIN_SECONDS}},
                                 "_Bulbs_Glow": {"Twinkle": True}}}


ASSETS = {NAME: (build_stand, 6000)}
EXTRAS = {NAME: rbx_extras}
