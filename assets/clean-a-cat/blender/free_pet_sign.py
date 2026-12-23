"""The free pet sign of Bubble Square (issue 4054; Derek on 2026-12-22, with a picture of another game's free reward
board: "make the free pet for joining group obvious like this as it pulls lots of group joins").

The free pet stand before it (free_pet_stand.py) showed the gift crate under a candy canopy with the pets popping out
of it, and nothing on it said what to do: the only words were a small "Free Pet" name pill over the star. This stand
is the same gift crate grown into the stand itself, and its whole front is a board the game draws on (the part
`Screen`): the pet with its rarity and chance, "Join the group" with a picture, and the claim button. The lid stands
open behind it as a backdrop, the real pets pop out of the top in front of the lid (FreePetShowController, as before),
and the game hangs big FREE PET words over it (FreePetSignController). It stands in place of the free pet stand while
the switch freePetSign is on (TownPropRules' swap). Our own look: nothing here is taken from the reference picture.

  CleanACat_Prop_FreePetSign  stands at the town's `Spot_Gift`, its front (-Y here, the LookVector in Roblox) toward
                              the fountain. Pivot: the middle of the base on the ground. 10 studs across, 7 deep,
                              the bow's top 10.9 up. The sizes in this file are the drawing's; the finished objects
                              are grown GROW times about the pivot (common.scale_object), so the board is 7.25 by
                              3.5 studs: the biggest that keeps its back corners inside the kerb and its ring off
                              the tan road at the stand's spot (TownPropRules.BACK_LIMIT, ROAD_EDGE).

    The main object: a cream stone base with a gold rim and a mint carpet; on it the gift crate, 8.75 studs wide: a pink
    frame (corner posts, a rail at the foot and a rim at the top), cream slats down the two sides and the back, a
    gold ribbon down each of those, two gold hinges, and on the front a gold edge round the board.
    `_Screen`          the board: a child Model holding one part named Screen, 7.25 by 3.5 studs, its Front face
                       toward the players, its middle 3 studs up (root attributes ScreenWidth, ScreenHeight).
    `_Lid_Swing`       the crate's lid, opened back over the hinge (LID_OPEN): pink, a cream panel on the side the
                       players see, the gold ribbon over its back and a big gold bow on its top edge; pivot on the
                       hinge line, so the game can bounce it a few degrees as a pet pops out (root attribute
                       LidPopDegrees; turn about the pivot's X in Roblox).
    `_Glow`            a warm light plate inside the crate, under the rim (Neon): the pets rise out of it.
    `_Bulbs_Glow`      a row of bulbs on the rim over the board (Neon; Twinkle true).
    `_Barrier`         the collision box, never drawn: the base as a low step, and a column from the crate up to the
                       lid's top. It starts behind the Screen's face, so a tap on the board meets nothing first.
                       Every drawn part is walk-through.

  Attachments, all in the main object's biggest part:
    ShowSeat       inside the crate, facing the front: a popping pet's pivot starts here, hidden
    PromptAnchor   the front edge of the base, 3.75 studs up: the walk-up ring's middle and the card's anchor
    BangAnchor     over the bow: the big words hang on it, the shared red "!" over them
    Sparkle        over the crate's open top
  Root attributes: ShowScale (the popping pet's size over its PetScale), ShowRise (studs from ShowSeat to where a
  popped pet's feet stand, over the rim), LidPopDegrees, ScreenWidth, ScreenHeight.

Fewer parts, same story (the street count on dev stood at about 7,976 of 8,000): 55 parts where the stand before it
has 207. The crate is a dark core with three cream slabs run right through it (each shows as a slat on both sides and
the back), one pink slab for the foot rail, and no canopy, posts, scallops or star.
"""

import math

from mathutils import Matrix, Vector

import common
import rbx_export
from common import Builder
from stations import _tris

NAME = "CleanACat_Prop_FreePetSign"
rbx_export.MODEL_PROPS["_FreePetSign"] = {"ModelStreamingMode": "Atomic"}   # the Screen, the lid and the show arrive together

GROW = 1.25                                     # the finished stand over the sizes drawn here (see the top)
BASE_W, BASE_D = 8.0, 5.6
STONE, RIM, CARPET = 0.3, 0.08, 0.06
FLOOR = STONE + RIM + CARPET                    # the carpet's top, 0.44
W, D, H = 7.0, 3.4, 3.9                         # the crate: across, deep, to its rim
CY = 0.35                                       # its middle, a little back so the board has carpet in front
FY, BY = CY - D / 2, CY + D / 2                 # its front and back faces
POST = 0.5                                      # a corner post's side
RAIL = 0.45                                     # the foot rail's and the rim's height
RIM_T = 0.3                                     # the rim's thickness: the crate is open inside it
EDGE = 0.1                                      # the gold edge round the board
SCREEN_W, SCREEN_H = W - 2 * POST - 2 * EDGE, H - 2 * RAIL - 2 * EDGE     # 5.8 by 2.8
SCREEN_IN = 0.05                                # the board's face this far behind the posts' fronts
SCREEN_T = 0.11
CORE_IN = 0.1                                   # the dark core's faces behind the crate's sides and back
SLAT_IN = 0.06
SLATS = 3
GAP = 0.12
HOLLOW = 0.5                                    # the crate is open this far down from its rim
SEAT = 1.0                                      # ShowSeat over the carpet, inside the core
LID_T = 0.3
LID_OVER = 0.06
LID_OPEN = 100.0                                # degrees the lid stands open past closed
LID_LEN = D + LID_OVER
RIBBON = 0.6
BULBS_N = 9
SHOW_SCALE = 3.0 * GROW                         # a popped pet this many times its PetScale
LID_POP = 6.0
TOP = FLOOR + H + (LID_LEN + 0.75) * math.cos(math.radians(LID_OPEN - 90))   # the bow's top
BANG = 9.4                                      # BangAnchor: clear of the tallest popped pet (the Angler's lure, 9.21 up)
                                                # (both before GROW: 11.75 and 11.51 in the finished stand)

GOLD, GOLD_LIGHT, GOLD_DARK = "gold_mid", "gold_light", "gold_dark"
CREAM, PINK, PINK_DEEP, MINT = "spa_cream", "spa_bubblegum", "fur_strawberry", "spa_mint"
FRAME, SLAT, DARK, PAPER = "spa_bubblegum", "spa_cream", "fur_latte", "offwhite"
BULBS = ("sparkle", "lamp_warm", "neon_pink")


def _span(b, lo, hi, swatch):
    """A block from corner lo to corner hi."""
    b.box(tuple((a + c) / 2 for a, c in zip(lo, hi)), tuple(abs(c - a) for a, c in zip(lo, hi)), swatch, bevel=False)


def _base(b):
    """The step: cream stone, a gold rim and the mint carpet."""
    b.box_base((0, 0, 0), (BASE_W, BASE_D, STONE), CREAM, bevel=False)
    b.box_base((0, 0, STONE), (BASE_W - 0.32, BASE_D - 0.32, RIM), GOLD, bevel=False)
    b.box_base((0, 0, STONE + RIM), (BASE_W - 0.64, BASE_D - 0.64, CARPET), MINT, bevel=False)


def _crate(b, glow, bulbs):
    """The gift crate on the carpet, open at the top. A dark core up to the hollow; three cream slabs through it, each
    a slat on the two sides and the back; one pink slab as the foot rail; four corner posts; the rim as four pink bars
    with the hollow inside them; a gold ribbon down the two sides and the back; two hinges; the light in the hollow
    and the bulbs on the rim over the board."""
    z0 = FLOOR
    hw = W / 2
    top = z0 + H
    core_top = top - HOLLOW
    _span(b, (-hw + CORE_IN, FY + SCREEN_IN + SCREEN_T, z0 + 0.012), (hw - CORE_IN, BY - CORE_IN, core_top), DARK)
    _span(b, (-hw + 0.02, FY + 0.02, z0 + 0.006), (hw - 0.02, BY - 0.02, z0 + RAIL), FRAME)        # the foot rail
    zone = H - 2 * RAIL
    slat_h = (zone - GAP * (SLATS + 1)) / SLATS
    for i in range(SLATS):                                           # each slab ends inside the core at the front
        z = z0 + RAIL + GAP + i * (slat_h + GAP)
        _span(b, (-hw + SLAT_IN, FY + 0.45 + 0.01 * i, z), (hw - SLAT_IN, BY - SLAT_IN, z + slat_h), SLAT)
    for sx in (1, -1):
        for y0, y1 in ((FY, FY + POST), (BY - POST, BY)):                                          # corner posts
            _span(b, (sx * (hw - POST), y0, z0), (sx * hw, y1, top - 0.006), FRAME)
        # the rim's side bar between the posts, and the ribbon down this side
        _span(b, (sx * (hw - RIM_T), FY + POST, top - RAIL), (sx * (hw - 0.02), BY - POST, top), FRAME)
        _span(b, (sx * (hw - 0.09), CY - RIBBON / 2, z0 + 0.01), (sx * (hw + 0.025), CY + RIBBON / 2, top - 0.037),
              GOLD)
    _span(b, (-hw + POST, FY + 0.02, top - RAIL), (hw - POST, FY + RIM_T, top), FRAME)             # the rim: front
    _span(b, (-hw + POST, BY - RIM_T, top - RAIL), (hw - POST, BY - 0.02, top), FRAME)             # and back
    _span(b, (-RIBBON / 2, BY - 0.09, z0 + 0.01), (RIBBON / 2, BY + 0.025, top - 0.037), GOLD)     # the back's ribbon
    for sx in (1, -1):                                                                             # gold hinges
        b.cyl((sx * 2.1, BY + 0.055, top - 0.03), 0.12, 0.7, GOLD, segments=8, rot=(math.radians(90), "Y"),
              bevel=False)
    # the gold edge round the board, between the frame and the Screen
    sw, z_lo, z_hi = SCREEN_W / 2, z0 + RAIL, top - RAIL
    y0, y1 = FY + 0.035, FY + SCREEN_IN + SCREEN_T
    _span(b, (-sw - EDGE, y0, z_lo), (sw + EDGE, y1, z_lo + EDGE), GOLD)
    _span(b, (-sw - EDGE, y0, z_hi - EDGE), (sw + EDGE, y1, z_hi), GOLD)
    for sx in (1, -1):
        _span(b, (sx * sw, y0 + 0.004, z_lo + EDGE), (sx * (sw + EDGE), y1, z_hi - EDGE), GOLD)
    # the light in the hollow, on the core, clear of the rim's inner faces
    _span(glow, (-hw + RIM_T + 0.03, FY + RIM_T + 0.03, core_top - 0.01), (hw - RIM_T - 0.03, BY - RIM_T - 0.03,
                                                                            core_top + 0.06), "sparkle")
    for k in range(BULBS_N):                                                                       # the rim's bulbs
        x = (k - (BULBS_N - 1) / 2) * (2 * (hw - POST - 0.35) / (BULBS_N - 1))
        bulbs.box((x, FY - 0.05, top - RAIL / 2), (0.2, 0.2, 0.2), BULBS[k % len(BULBS)], bevel=False)


def _screen(mat):
    """The board: one cream plate inside the gold edge, its face SCREEN_IN behind the posts' fronts."""
    s = Builder()
    z_lo = FLOOR + RAIL + EDGE
    _span(s, (-SCREEN_W / 2, FY + SCREEN_IN, z_lo), (SCREEN_W / 2, FY + SCREEN_IN + SCREEN_T, z_lo + SCREEN_H), PAPER)
    return s.finalize(NAME + "_Screen", mat, bevel=0)


def _lid(mat):
    """The lid, built about its hinge (the origin) and opened LID_OPEN degrees back. Shut it reaches forward (-y) with
    its top up; open, its underside faces the players and its front edge is its top. The pink lid, a cream panel on
    the underside, the gold ribbon over its top and a big gold bow standing on its front edge, tails down the front."""
    b = Builder()
    turn = Matrix.Rotation(math.radians(-LID_OPEN), 3, "X")

    def put(c):
        return tuple(turn @ Vector(c))

    def lay(c, size, swatch, about_z=0.0):
        rot = turn @ Matrix.Rotation(math.radians(about_z), 3, "Z") if about_z else turn
        b.box(put(c), size, swatch, bevel=False, rot=rot)

    wide = W + 2 * LID_OVER
    mid = LID_T / 2 + 0.004
    lay((0, -LID_LEN / 2, mid), (wide, LID_LEN, LID_T), FRAME)
    lay((0, -LID_LEN / 2, -0.021), (wide - 0.9, LID_LEN - 0.9, 0.07), CREAM)                  # the side players see
    # the ribbon over the lid's top and down its edges: along it, and across it
    lay((0, -LID_LEN / 2, 0.02 + (LID_T + 0.07) / 2), (RIBBON, LID_LEN + 0.03, LID_T + 0.07), GOLD)
    lay((0, -LID_LEN / 2, 0.026 + (LID_T + 0.07) / 2), (wide + 0.03, RIBBON, LID_T + 0.07), GOLD)
    edge = -LID_LEN                                                                           # the bow on the edge
    for sx in (1, -1):
        lay((sx * 0.95, edge - 0.33, mid), (1.5, 0.74, 0.56), GOLD, about_z=-sx * 20)
        lay((sx * 1.0, edge - 0.37, mid - 0.29), (0.8, 0.3, 0.07), GOLD_LIGHT, about_z=-sx * 20)
        lay((sx * 0.42, edge + 0.42, -0.052), (0.34, 0.95, 0.12), GOLD, about_z=sx * 14)      # a tail
    lay((0, edge - 0.24, mid), (0.72, 0.78, 0.66), GOLD_DARK)
    return _tris(b.finalize(NAME + "_Lid_Swing", mat, bevel=0, location=(0, BY, FLOOR + H)))


def _barrier(mat):
    """The collision box: a hair inside the drawn shapes, so a foot rests on what the eye sees. The column starts
    behind the Screen's face and reaches back over the open lid."""
    c = Builder()
    _span(c, (-BASE_W / 2 + 0.03, -BASE_D / 2 + 0.03, 0.01), (BASE_W / 2 - 0.03, BASE_D / 2 - 0.03, FLOOR - 0.01),
          CREAM)
    _span(c, (-W / 2 + 0.03, FY + SCREEN_IN + 0.07, FLOOR - 0.005), (W / 2 - 0.03, BASE_D / 2 - 0.05, TOP - 0.9),
          CREAM)
    return _tris(c.finalize(NAME + "_Barrier", mat, bevel=0))


def build_sign(mat):
    b, glow, bulbs = Builder(), Builder(), Builder()
    _base(b)
    _crate(b, glow, bulbs)
    objs = [_tris(b.finalize(NAME, mat, bevel=0)), _screen(mat), _lid(mat), glow.finalize(NAME + "_Glow", mat, bevel=0),
            bulbs.finalize(NAME + "_Bulbs_Glow", mat, bevel=0), _barrier(mat)]
    return [common.scale_object(ob, GROW) for ob in objs]


def rbx_extras():
    seat = FLOOR + SEAT

    def at(x, y, z):
        return Matrix.Translation((x * GROW, y * GROW, z * GROW))

    return {"attachments": [(NAME, "ShowSeat", at(0.0, CY, seat)),
                            (NAME, "PromptAnchor", at(0.0, -BASE_D / 2 + 0.6, 3.0)),
                            (NAME, "BangAnchor", at(0.0, CY, BANG)),
                            (NAME, "Sparkle", at(0.0, CY, FLOOR + H + 1.0))],
            "attributes": {"ShowScale": {"Float64": SHOW_SCALE},
                           "ShowRise": {"Float64": round((FLOOR + H + 0.15 - seat) * GROW, 3)},
                           "LidPopDegrees": {"Float64": LID_POP},
                           "ScreenWidth": {"Float64": round(SCREEN_W * GROW, 3)},
                           "ScreenHeight": {"Float64": round(SCREEN_H * GROW, 3)}},
            "model_attributes": {"_Bulbs_Glow": {"Twinkle": True}}}


ASSETS = {NAME: (build_sign, 2000)}
EXTRAS = {NAME: rbx_extras}
