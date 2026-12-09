"""The Travelling Stall of Bubble Square (issues 2344 and 2319; Design's cat-cafe-stations.md, pick 7).

Ported from Derek's Catch a Cat Cafe Mystery Market cart (derekburnz/Cat-Cafe, assets/cat-cafe/blender/
mysterymarket.py, `CatCafe_Square_MysteryCart`): a travelling cat's covered wagon on four big spoked wheels under a
round cream canvas hood on hoops with stitched patches and gold stars, a counter with a gold edge on its front
side, a sign standing on the ridge, a lantern on a pole with a string of little lanterns, a moon and stars painted
on the back, a paw print door with steps at one end, a crate with a basket of yarn and a sack at the other, and a
hooded cat keeping shop. Derek on 2026-12-08: "The traveling stall should just have a model cat there. Make it
much better quality than the ugly one it is right now."

  CleanACat_Prop_TravelStall   stands at the town's `Spot_Stall`, its front (-Y here, the LookVector in Roblox)
                               toward the fountain. Pivot: under the middle of the wagon, on the ground, where the
                               old cart's was. About 10 studs long, 5.3 deep, the sign's top 10.5 up.

    The main object: the lilac wagon (its floor is the keeper's step, so the keeper stands in it), the counter
    across its front with three round cushions in bubblegum, mint and sky (one per slot, a panel of the same
    colour under each with a cream picture: a paw, bubbles, a plant), the canvas hood on four posts, the sign
    on the ridge with the same three pictures on both faces and no word (a cat's face, a soap bar with bubbles,
    a plant in a pot: a pet, supplies and decor, over the slot that sells each), the lantern post and the string.
    `_Keeper_<Piece>`  the keeper (stand_cats.py, as at the codes stall and the event booth): our own standing
                       cat, an inky cat with gold eyes in a violet smock, waving. Child Models Body, Head (with
                       Eye1, Eye2, EarL, EarR and the hood `_Keeper_Prop` inside it), Tail, LegF1, LegF2, LegB1
                       and LegB2, each pivoted at its joint, so Motion-FX can blink, wave and nod it by name.
                       Walk-through. The hood leaves the ears out, so they can still flick.
    `_Glow`            the big lantern's light and the string's little lanterns (Neon, day and night).
    `_Barrier`         the collision box, never drawn: one block from the ground to the hood's foot round the
                       wagon and the counter. Every drawn part is walk-through, so nothing small trips a character
                       and nobody stands in the wagon with the keeper.

  Attachments, all in the main object's biggest part:
    Slot1 to Slot3   on the cushions, left to right for a player facing the stall, where they always were
                     (TownStallRules.SLOT_PREFIX): the pet, the supply bundle, the decor piece
    Prompt           in front of the counter's middle, where it always was (TownStallRules.PROMPT)
    PromptAnchor     the same spot: the walk-up ring's middle and the card's anchor (the shared rule, issue 2320)
    BangAnchor       2 studs over the sign, for the shared red "!" (UI/Components/ReadyBang)
    CatSeat          the wagon floor under the keeper, facing the front: the keeper's pivot
    Stand            on the ground 5 studs in front, where it always was
  Root attribute: Slots 3.

What changed from Cat Cafe's build, and why:
  * three slots, not one pedestal: our stall sells three things, so the counter runs the wagon's whole length
  * the wagon is open and the hood stands on posts: the keeper stands in it behind the counter (Derek, issue
    2319) and shows from every side, where Juniper sat on a stool beside a closed wagon
  * pictures for MYSTERY MARKET and THIS WEEK SALE!: little kids read the picture; the easel and the "?" board
    are left out, and so is the rug (the walk-up ring is drawn on that floor)
  * our keeper is a standing cat with arms (stand_cats.keeper), so the capelet, which sat on a sitting cat's
    shoulders, is a smock in the hood's cloth and the waving arm turns free
  * Bubble Pastel colours: lilac and cream for teal and berry, so it is the old stall's lilac, not the codes
    stall's mint
  * blocks for the hood, hoops, wheels, cords and bulbs: the only balls are three yarn balls, and it comes to
    about 10,000 triangles in Roblox
  * one invisible collision box in place of a collision on every big part
  * every piece rests on another (library/areas/model/tools/grounded.py walks the parts up from the ground)
"""

import math

import bpy
from mathutils import Matrix, Vector

import cats
import common
import stand_cats
from common import Builder
from group_stand import _rod, _span
from stations import _tris

NAME = "CleanACat_Prop_TravelStall"

C_TOP = 3.6                                  # the counter top's top: the slots stand on it, as on the old cart
SLOT_X = (-2.3, 0.0, 2.3)
SLOT_Y = -0.4
SLOT_COLOURS = ("spa_bubblegum", "spa_mint", "spa_sky")
CUSHION = 0.22                               # a cushion's top over the counter: the slots' height
# the keeper: an inky cat with gold eyes, a white muzzle and socks, in a violet smock with a gold hem
KEEPER = dict(rarity="Common", pattern="solid", fur="coat_inky", second="coat_inky", eyes="eye_gold",
              muzzle="fur_white", socks="fur_white", nose="nose_bubblegum", eye_k=1.08,
              smock=("aurora_violet", "gold_light"), scale=1.8)
BED = stand_cats.step_for(KEEPER, C_TOP)     # the wagon floor's top: the keeper's step (2.648)

BX = 3.6                                     # the wagon body's half length
Y0, Y1 = -1.55, 2.45                         # its front and back
YC = (Y0 + Y1) / 2
BY0 = 1.45                                   # its underside
FRONT = Y0 - 0.02                            # the counter front's face
WALL = 3.3                                   # the top of the boards round the floor
CTR = (-1.75, 0.55)                          # the counter top's front and back edge
WHEEL_R, WHEEL_X = 1.25, 2.5
WHEEL_Z = WHEEL_R + 0.04                     # the rim's blocks reach a hair past its radius: keep them off the floor
WHEEL_Y = (Y0 - 0.3, Y1 + 0.3)

Z0 = 6.9                                     # the hood's foot: clear over the keeper's ears (6.1)
HOOD_A, HOOD_B = 2.45, 1.5                   # its half depth and its rise
HX = 3.85                                    # its half length
HOOD_T = 0.12
SLABS = 8
RIDGE = Z0 + HOOD_B
POST_X = 3.5
MAST_Y = Y0 - 0.7                            # the two masts stand on the end beams, in front of the canvas
MAST_TOP = (7.95, 8.5)                       # the far mast and the lantern's
STRING_Z, SAG = 7.9, 0.35
LAMP = (POST_X, MAST_Y - 0.9, 7.42)          # the big lantern's middle, out in front of the counter's end

SIGN_W, SIGN_T = 4.9, 0.14                   # the sign's width and half its thickness
SIGN_Z0 = RIDGE + 0.3
SIGN_Z1 = SIGN_Z0 + 1.8
SIGN_ZC = (SIGN_Z0 + SIGN_Z1) / 2
TILE_X, TILE = (-1.55, 0.0, 1.55), 1.36

BODY, DEEP, PALE = "pastel_lilac", "velvet_lilac", "coat_lilac_light"
GOLD, WOOD, DARK, CANVAS = "gold_mid", "caramel_wood", "dark_wood", "spa_cream"
_UP = (math.pi / 2, "X")                     # a flat shape stood up, its face to the front


def _ry(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Y")


def _spark(b, c, s, swatch, face="y", t=0.05):
    """A four point sparkle lying on a face: two crossed bars and a diamond. `face` is the axis it is flat across."""
    x, y, z = c
    if face == "y":
        b.box(c, (s, t, s * 0.22), swatch, bevel=False)
        b.box(c, (s * 0.22, t * 1.2, s), swatch, bevel=False)
        b.box(c, (s * 0.36, t * 1.4, s * 0.36), swatch, bevel=False, rot=_ry(45))
    else:
        b.box(c, (t, s, s * 0.22), swatch, bevel=False)
        b.box(c, (t * 1.2, s * 0.22, s), swatch, bevel=False)
        b.box(c, (t * 1.4, s * 0.36, s * 0.36), swatch, bevel=False, rot=Matrix.Rotation(math.radians(45), 3, "X"))


def _paw(b, c, s, swatch, face="y", t=0.05):
    """A paw print lying on a face: a round pad and four round toes."""
    x, y, z = c
    rot = _UP if face == "y" else (math.pi / 2, "Y")
    b.cyl((x, y, z - 0.12 * s), 0.25 * s, t, swatch, segments=10, bevel=False, rot=rot)
    for d, dz in ((-0.31, 0.17), (-0.11, 0.36), (0.11, 0.36), (0.31, 0.17)):
        at = (x + d * s, y, z + dz * s) if face == "y" else (x, y + d * s, z + dz * s)
        b.cyl(at, 0.1 * s, t * 0.9, swatch, segments=8, bevel=False, rot=rot)


def _bubbles(b, c, s, swatch, face="y", t=0.05):
    """Three soap bubbles lying on a face that looks to the front."""
    x, y, z = c
    for dx, dz, r, dt in ((-0.12, -0.1, 0.3, 0.0), (0.3, 0.2, 0.19, 0.006), (-0.2, 0.34, 0.12, 0.012)):
        b.cyl((x + dx * s, y, z + dz * s), r * s, t + dt, swatch, segments=10, bevel=False, rot=_UP)


def _plant(b, c, s, swatch, face="y", t=0.05):
    """A plant in a pot lying on a face that looks to the front: a pot, its rim and three leaves, in blocks."""
    x, y, z = c
    b.box((x, y, z - 0.26 * s), (0.4 * s, t, 0.3 * s), swatch, bevel=False)
    b.box((x, y, z - 0.1 * s), (0.56 * s, t * 1.1, 0.1 * s), swatch, bevel=False)
    b.box((x, y, z + 0.24 * s), (0.34 * s, t * 1.2, 0.34 * s), swatch, bevel=False, rot=_ry(45))
    for sx in (1, -1):
        b.box((x + sx * 0.25 * s, y, z + 0.1 * s), (0.26 * s, t * (1.3 + 0.1 * sx), 0.26 * s), swatch, bevel=False,
              rot=_ry(45))


# -- the wagon --------------------------------------------------------------------------------------------------------
def _wheel(b, x, y):
    out = -1 if y < YC else 1
    b.ring((x, y, WHEEL_Z), WHEEL_R, 0.24, 0.26, DARK, segments=14, bevel=False, rot=_UP)
    for k in range(4):                                             # four bars make eight spokes, each a hair
        b.box((x, y, WHEEL_Z), (2 * WHEEL_R - 0.3, 0.1 + 0.012 * k, 0.12), WOOD, bevel=False,      # deeper than the last
              rot=_ry(k * 45 + 10))
    b.cyl((x, y + out * 0.04, WHEEL_Z), 0.3, 0.36, DEEP, segments=10, bevel=False, rot=_UP)        # the hub
    b.box((x, y + out * 0.22, WHEEL_Z), (0.24, 0.1, 0.24), GOLD, bevel=False, rot=_ry(45))


def _under(b):
    """Two axles under bolsters, the four wheels and a beam along each side."""
    for sx in (1, -1):
        x = sx * WHEEL_X
        _span(b, (x - 0.09, WHEEL_Y[0] - 0.03, WHEEL_Z - 0.09), (x + 0.09, WHEEL_Y[1] + 0.03, WHEEL_Z + 0.09), DARK)
        _span(b, (x - 0.26, Y0 + 0.25, WHEEL_Z - 0.02), (x + 0.26, Y1 - 0.25, BY0 + 0.04), DARK)
        for y in WHEEL_Y:
            _wheel(b, x, y)
    for y in (YC - 0.6, YC + 0.6):
        _span(b, (-BX + 0.2, y - 0.1, BY0 - 0.16), (BX - 0.2, y + 0.1, BY0 + 0.03), DARK)


def _body(b):
    """The wagon: its floor, the counter front, the boards round the floor, the skirt and the rails."""
    _span(b, (-BX, Y0, BY0), (BX, Y1, BED), BODY)                                            # the floor box
    _span(b, (-BX - 0.06, Y0 - 0.07, BY0 - 0.03), (BX + 0.06, Y1 + 0.07, BY0 + 0.18), DEEP)  # the skirt
    _span(b, (-BX + 0.15, Y0 + 0.3, BED - 0.01), (BX - 0.15, Y1 - 0.25, BED + 0.04), "wood_light")   # floor boards
    _span(b, (-BX - 0.01, FRONT, BY0 + 0.02), (BX + 0.01, Y0 + 0.26, C_TOP - 0.2), BODY)     # the counter front
    _span(b, (-BX - 0.03, Y1 - 0.2, BED - 0.03), (BX + 0.03, Y1 + 0.02, WALL), BODY)         # the back board
    for sx in (1, -1):                                                                       # the end boards
        _span(b, (sx * (BX - 0.22), Y0 + 0.2, BED - 0.02), (sx * (BX + 0.02), Y1 - 0.15, WALL), BODY)
        _span(b, (sx * (BX - 0.27), CTR[1] - 0.05, WALL - 0.02), (sx * (BX + 0.07), Y1 - 0.24, WALL + 0.08), GOLD)
        for y in (FRONT, Y1 + 0.02):                                                         # the corner posts
            _span(b, (sx * BX - 0.11, y - 0.09, BY0 + 0.18), (sx * BX + 0.11, y + 0.09, WALL - 0.01), DEEP)
    _span(b, (-BX - 0.07, Y1 - 0.25, WALL - 0.02), (BX + 0.07, Y1 + 0.08, WALL + 0.09), GOLD)   # the back rail


def _front(b):
    """The counter front: a panel in each slot's colour with a cream picture, gold studs between, a gold rail."""
    y = FRONT - 0.02
    marks = (_paw, _bubbles, _plant)
    for x, sw, mark in zip(SLOT_X, SLOT_COLOURS, marks):
        b.box((x, y, 2.46), (1.96, 0.06, 1.46), sw, bevel=False)
        b.box((x, y + 0.01, 2.46), (2.1, 0.02, 1.56), PALE, bevel=False)                     # its pale frame
        mark(b, (x, y - 0.045, 2.84), 0.66, CANVAS, t=0.06)
    for x in (-1.15, 1.15):                                                                  # studs between panels
        for z in (2.0, 2.46, 2.92):
            b.box((x, y, z), (0.12, 0.07, 0.12), GOLD, bevel=False, rot=_ry(45))
    _span(b, (-BX - 0.04, FRONT - 0.05, 3.22), (BX + 0.04, FRONT + 0.05, 3.3), GOLD)         # the rail under the top


def _counter(b):
    """The counter top with its gold edge, a cushion with cream piping for each slot, jars on the shelf under it."""
    _span(b, (-BX - 0.15, CTR[0], C_TOP - 0.22), (BX + 0.15, CTR[1], C_TOP), WOOD)
    _span(b, (-BX - 0.19, CTR[0] - 0.04, C_TOP - 0.17), (BX + 0.19, CTR[0] + 0.05, C_TOP - 0.05), GOLD)
    for sx in (1, -1):                                                                       # brackets under it
        b.wedge((sx * 3.05, Y0 + 0.5, C_TOP - 0.47), (0.14, 0.5, 0.5), DEEP, bevel=False,
                rot=Matrix.Rotation(math.pi, 3, "Z") @ Matrix.Rotation(math.pi, 3, "Y"))
    for x, sw in zip(SLOT_X, SLOT_COLOURS):
        b.cyl_base((x, SLOT_Y, C_TOP - 0.01), 0.93, 0.11, CANVAS, segments=16, bevel=False)
        b.cyl_base((x, SLOT_Y, C_TOP + 0.02), 0.85, CUSHION - 0.02, sw, segments=16, bevel=False)
    # under the counter, seen from behind: a shelf of jars and wrapped boxes each side of the keeper
    jars = ("spa_mint", "pastel_butter", "fur_strawberry", "pastel_sky")
    for sx in (1, -1):
        for i in range(2):
            x = sx * (1.75 + 0.5 * i)
            b.cyl_base((x, -0.75, BED + 0.03), 0.17, 0.4, jars[i + (sx > 0) * 2], segments=8, bevel=False)
            b.box_base((x, -0.75, BED + 0.42), (0.22, 0.22, 0.07), WOOD, bevel=False)
        x = sx * 2.95
        b.box_base((x, -0.72, BED + 0.03), (0.5, 0.5, 0.42), ("pastel_sky", "pastel_butter")[sx > 0], bevel=False)
        b.box_base((x, -0.72, BED + 0.035), (0.14, 0.53, 0.43), ("fur_strawberry", "spa_mint")[sx > 0], bevel=False)


def _back(b):
    """The back side, what a player walking in from a spa sees: two panels, a gold moon and sparkles."""
    y = Y1 + 0.02
    for xa, xb in ((-BX + 0.3, -0.15), (0.15, BX - 0.3)):
        _span(b, (xa, y - 0.06, BY0 + 0.38), (xb, y + 0.03, WALL - 0.2), DEEP)
    n, r = 9, 0.58                                                 # the moon, its horns toward the door's end
    a0, a1 = math.radians(50), math.radians(310)
    for k in range(n):                                             # each block a hair deeper than the last
        t = a0 + (a1 - a0) * (k + 0.5) / n
        w = 0.32 * (0.3 + 0.7 * math.sin(math.pi * (k + 0.5) / n))
        b.box((1.7 - r * math.cos(t), y + 0.05, 2.42 + r * math.sin(t)), (w, 0.05 + 0.008 * (k % 2), (a1 - a0) / n * r * 1.2),
              GOLD, bevel=False, rot=(t, "Y"))
    for x, z, s in ((0.75, 2.85, 0.36), (-1.0, 2.3, 0.5), (-2.4, 2.8, 0.34), (2.85, 1.95, 0.3), (-2.75, 1.95, 0.28)):
        _spark(b, (x, y + 0.045, z), s, GOLD)


def _ends(b):
    """The far end (-X here): a door with a cream paw and two steps up to it. The near end: a panel and a sparkle."""
    x = -BX - 0.02
    _span(b, (x - 0.06, YC - 0.62, BY0 + 0.3), (x + 0.02, YC + 0.62, WALL - 0.12), WOOD)
    _span(b, (x - 0.09, YC - 0.72, WALL - 0.24), (x - 0.01, YC + 0.72, WALL - 0.08), GOLD)
    _paw(b, (x - 0.075, YC, 2.45), 0.9, CANVAS, face="x")
    b.box((x - 0.1, YC - 0.44, 2.05), (0.1, 0.12, 0.12), GOLD, bevel=False)                  # its knob
    for w, top in ((0.62, 1.86), (1.24, 0.93)):
        _span(b, (x - w - 0.04, YC - 0.6, top - 0.16), (x - w + 0.62, YC + 0.6, top), WOOD)
        for sy in (1, -1):
            _span(b, (x - w, YC + sy * 0.52 - 0.06, 0.0), (x - w + 0.14, YC + sy * 0.52 + 0.06, top - 0.14), DARK)
    x = BX + 0.02
    _span(b, (x - 0.02, Y0 + 0.5, BY0 + 0.38), (x + 0.05, Y1 - 0.4, WALL - 0.2), DEEP)
    _spark(b, (x + 0.06, YC, 2.4), 0.62, GOLD, face="x")


def _props(b):
    """Beside the near end: a crate with a lid and a basket of yarn on it, and a little sack."""
    cx, cy = BX + 1.0, 1.35
    _span(b, (cx - 0.6, cy - 0.6, 0.0), (cx + 0.6, cy + 0.6, 1.1), WOOD)
    for z in (0.26, 0.7):
        _span(b, (cx - 0.63, cy - 0.63, z), (cx + 0.63, cy + 0.63, z + 0.11), DARK)
    _span(b, (cx - 0.65, cy - 0.65, 1.08), (cx + 0.65, cy + 0.65, 1.18), DARK)
    b.cyl_base((cx, cy, 1.16), 0.42, 0.42, "wood_light", segments=10, bevel=False, radius2=0.5)   # the basket
    b.cyl_base((cx, cy, 1.54), 0.53, 0.07, WOOD, segments=10, bevel=False)
    for dx, dy, sw in ((-0.19, -0.1, "fur_strawberry"), (0.18, -0.02, "spa_mint"), (-0.02, 0.2, "pastel_lilac")):
        b.sphere((cx + dx, cy + dy, 1.68), 0.21, sw, segments=8, rings=5)
    _span(b, (cx - 0.3, cy - 1.75, 0.0), (cx + 0.35, cy - 1.2, 0.62), "fur_oat")              # the sack
    _span(b, (cx - 0.32, cy - 1.77, 0.6), (cx + 0.37, cy - 1.18, 0.7), CANVAS)
    _span(b, (cx - 0.12, cy - 1.6, 0.68), (cx + 0.16, cy - 1.36, 0.84), "fur_oat")            # its tied neck


# -- the hood ---------------------------------------------------------------------------------------------------------
def _arc():
    """The hood's outline from its back edge over the ridge to its front edge: SLABS + 1 points (y, z)."""
    return [(YC + HOOD_A * math.cos(math.pi * i / SLABS), Z0 + HOOD_B * math.sin(math.pi * i / SLABS))
            for i in range(SLABS + 1)]


def _slab(i):
    """Slab i's middle (y, z), its length, its turn about X and its outward normal (y, z)."""
    (ya, za), (yb, zb) = _arc()[i], _arc()[i + 1]
    dy, dz = yb - ya, zb - za
    length = math.hypot(dy, dz)
    return ((ya + yb) / 2, (za + zb) / 2), length, math.atan2(dz, dy), (dz / length, -dy / length)


def _on_hood(b, x, i, u, w, h, swatch, top, layer, turn=0.0):
    """A flat piece lying on slab i at x, u along the slab (-0.5 to 0.5), its face `top` over the canvas. Each
    `layer` starts at its own depth inside the canvas, so no two backs share a plane."""
    (my, mz), _length, phi, (ny, nz) = _slab(i)
    (ya, za), (yb, zb) = _arc()[i], _arc()[i + 1]
    outer, inner = HOOD_T / 2 + top, 0.03 - 0.004 * layer
    r, t = (outer + inner) / 2, outer - inner
    c = (x, my + u * (yb - ya) + ny * r, mz + u * (zb - za) + nz * r)
    rot = Matrix.Rotation(phi, 3, "X")
    if turn:
        rot = rot @ Matrix.Rotation(math.radians(turn), 3, "Z")
    b.box(c, (w, h, t), swatch, bevel=False, rot=rot)


def _hood(b):
    """Four posts, the beams on them, the canvas in eight long slabs, four lilac hoops, patches, stars, valances."""
    for sx in (1, -1):
        for y in (Y0 + 0.13, Y1 - 0.07):                                                     # the posts
            _span(b, (sx * POST_X - 0.1, y - 0.1, BED - 0.05), (sx * POST_X + 0.1, y + 0.1, Z0), WOOD)
            foot = C_TOP if y < 0 else WALL + 0.07                                           # their gold feet
            _span(b, (sx * POST_X - 0.15, y - 0.14, foot), (sx * POST_X + 0.15, y + 0.14, foot + 0.14), GOLD)
        _span(b, (sx * POST_X - 0.11, MAST_Y - 0.12, Z0 - 0.12), (sx * POST_X + 0.11, YC + HOOD_A + 0.14, Z0 + 0.1), WOOD)
    for y in (YC - HOOD_A, YC + HOOD_A):                                                     # the long rails
        _span(b, (-HX + 0.03, y - 0.1, Z0 - 0.09), (HX - 0.03, y + 0.1, Z0 + 0.08), WOOD)
    for i in range(SLABS):
        (my, mz), length, phi, _n = _slab(i)
        b.box((0, my, mz), (2 * HX - 0.008 * (i % 2), length * 1.03, HOOD_T), CANVAS, bevel=False, rot=(phi, "X"))
        for x in (-HX + 0.17, -1.3, 1.3, HX - 0.17):                                         # the hoops
            b.box((x, my, mz), (0.26 - 0.01 * (i % 2), length * 1.05, HOOD_T + 0.1), DEEP, bevel=False, rot=(phi, "X"))
    patches = ((-2.5, 6, 0.0, 0.95, 0.7, "fur_strawberry"), (2.3, 6, 0.05, 0.8, 0.66, "spa_mint"),
               (-0.2, 5, 0.0, 0.8, 0.6, "pastel_lilac"), (2.6, 3, 0.1, 0.85, 0.62, "pastel_butter"),
               (-2.2, 1, 0.0, 0.9, 0.7, "pastel_sky"), (0.2, 2, 0.0, 0.8, 0.6, "fur_strawberry"),
               (-0.3, 6, -0.05, 0.7, 0.58, "pastel_butter"), (2.4, 1, 0.0, 0.75, 0.6, "spa_mint"))
    for x, i, u, w, h, sw in patches:
        _on_hood(b, x, i, u, w + 0.16, h + 0.16, "coat_toffee", 0.03, 0)                     # the stitched edge
        _on_hood(b, x, i, u, w, h, sw, 0.06, 1)
    stars = ((-3.3, 5, 0.0, 0.4), (-2.0, 4, 0.1, 0.34), (0.6, 4, -0.1, 0.44), (2.2, 5, 0.1, 0.36), (3.2, 4, 0.0, 0.34),
             (-0.6, 2, 0.1, 0.36), (-3.2, 2, 0.0, 0.4), (1.9, 2, -0.1, 0.34), (3.3, 2, 0.1, 0.3), (-0.7, 1, 0.0, 0.36))
    for x, i, u, s in stars:
        _on_hood(b, x, i, u, s, s * 0.24, GOLD, 0.03, 2)
        _on_hood(b, x, i, u, s * 0.24, s, GOLD, 0.036, 3)
        _on_hood(b, x, i, u, s * 0.38, s * 0.38, GOLD, 0.042, 4, turn=45)
    n = 9
    pitch = 2 * HX / n
    for k in range(n):                                                                       # the valances
        x = -HX + pitch * (k + 0.5)
        for y in (YC - HOOD_A, YC + HOOD_A):
            b.box((x, y, Z0 - 0.17 + 0.02 * (k % 2)), (pitch - 0.07, 0.07, 0.42 - 0.04 * (k % 2)),
                  BODY if k % 2 == 0 else CANVAS, bevel=False)


# -- the sign ---------------------------------------------------------------------------------------------------------
def _picture(b, out):
    """The sign's three pictures on its front (out -1) or back (1), each over the slot it stands for: a cat's
    face (the pet), a soap bar with bubbles (supplies), a plant in a pot (decor). u runs to the reader's right
    and v up from a tile's middle; each layer stands a little prouder than the one under it and starts at its own
    depth inside the board, so nothing hangs in front of it and no two backs share a plane."""
    L = (0.04, 0.07, 0.1, 0.13)

    def depth(layer, more=0.0):
        t = L[layer] + more + 0.012 + 0.006 * layer - more / 2
        return YC + out * (SIGN_T + L[layer] + more - t / 2), t

    def rect(x0, u, v, w, h, sw, layer, turn=0.0, more=0.0):
        y, t = depth(layer, more)
        rot = _ry(turn * -out) if turn else None
        b.box((x0 - out * u, y, SIGN_ZC + v), (w, t, h), sw, bevel=False, rot=rot)

    def tri(x0, pts, sw, layer):
        y, t = depth(layer)
        p = [(-out * u, v) for u, v in pts]
        b.fan((x0, y, SIGN_ZC), p[0], p[1:], t, sw, rot=_UP)

    def disc(x0, u, v, r, sw, layer, more=0.0):
        y, t = depth(layer, more)
        b.cyl((x0 - out * u, y, SIGN_ZC + v), r, t, sw, segments=10, bevel=False, rot=_UP)

    for x0, sw in zip(TILE_X, SLOT_COLOURS):
        rect(x0, 0, 0, TILE, TILE, sw, 0)
    x0 = TILE_X[0]                                                  # the pet: a white cat's face
    rect(x0, 0, -0.1, 0.92, 0.66, "coat_cotton", 1)
    for s in (1, -1):
        tri(x0, [(s * 0.3, 0.52), (s * 0.46, 0.22), (s * 0.12, 0.22)], "coat_cotton", 1)
        tri(x0, [(s * 0.3, 0.42), (s * 0.39, 0.24), (s * 0.2, 0.24)], "fur_strawberry", 2)
        rect(x0, s * 0.22, -0.04, 0.14, 0.2, "fur_ink", 2)
        rect(x0, s * 0.36, -0.25, 0.14, 0.09, "fur_strawberry", 2, more=0.004)       # round cheeks
    rect(x0, 0, -0.2, 0.14, 0.1, "fur_strawberry", 3)
    x0 = TILE_X[1]                                                  # the supplies: a soap bar and three bubbles
    rect(x0, -0.1, -0.26, 0.86, 0.44, "fur_strawberry", 1)
    rect(x0, -0.1, -0.26, 0.5, 0.18, "spa_bubblegum", 2)
    disc(x0, 0.32, 0.2, 0.2, "foam", 1)
    disc(x0, -0.08, 0.34, 0.14, "foam", 1, more=0.004)
    disc(x0, 0.08, 0.1, 0.1, "foam", 2)
    x0 = TILE_X[2]                                                  # the decor: a plant in a pot
    rect(x0, 0, -0.36, 0.5, 0.36, WOOD, 1)
    rect(x0, 0, -0.17, 0.66, 0.13, DARK, 2, more=0.008)
    rect(x0, 0, 0.2, 0.36, 0.36, "leaf_green", 1, turn=45)
    for s in (1, -1):
        rect(x0, s * 0.26, 0.02, 0.3, 0.3, "leaf_dark", 2, turn=45, more=0.004 * (s > 0))
    rect(x0, 0, 0.0, 0.07, 0.3, "leaf_dark", 3)


def _sign(b):
    """The board on two legs on the ridge, a lilac frame, a gold sparkle on each top corner, both faces drawn."""
    hw = SIGN_W / 2
    for sx in (1, -1):
        _span(b, (sx * 1.9 - 0.1, YC - 0.09, RIDGE - 0.2), (sx * 1.9 + 0.1, YC + 0.09, SIGN_Z0 + 0.02), WOOD)
    _span(b, (-hw, YC - SIGN_T, SIGN_Z0), (hw, YC + SIGN_T, SIGN_Z1), CANVAS)
    for z in (SIGN_Z0, SIGN_Z1):                                                             # the frame's rails
        _span(b, (-hw - 0.13, YC - 0.21, z - 0.07), (hw + 0.13, YC + 0.21, z + 0.07), DEEP)
    for sx in (1, -1):                                                                       # and its stiles
        _span(b, (sx * hw - 0.07, YC - 0.2, SIGN_Z0 + 0.07), (sx * hw + 0.07, YC + 0.2, SIGN_Z1 - 0.07), DEEP)
        _spark(b, (sx * hw, YC, SIGN_Z1 + 0.02), 0.56, GOLD, t=0.12)
    for out in (-1, 1):
        _picture(b, out)


# -- the lights -------------------------------------------------------------------------------------------------------
def _lights(b, g):
    """A mast on each end beam's front, the string of little lanterns between them, and the big lantern on an arm
    from the taller mast, out in front of the counter's near end."""
    for sx, top in zip((-1, 1), MAST_TOP):
        x = sx * POST_X
        _span(b, (x - 0.07, MAST_Y - 0.07, Z0 + 0.08), (x + 0.07, MAST_Y + 0.07, top), WOOD)
        _span(b, (x - 0.11, MAST_Y - 0.11, top - 0.02), (x + 0.11, MAST_Y + 0.11, top + 0.1), GOLD)
    a, c = Vector((-POST_X, MAST_Y, STRING_Z)), Vector((POST_X, MAST_Y, STRING_Z))
    n = 8
    pts = [a.lerp(c, k / n) - Vector((0, 0, SAG * 4 * (k / n) * (1 - k / n))) for k in range(n + 1)]
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        _rod(b, p, q, 0.05 - 0.004 * (i % 2), "fur_ink", over=0.04)
    caps = ("fur_strawberry", "spa_mint", "pastel_butter", "pastel_lilac", "spa_sky")
    for k, p in enumerate(pts[1:-1]):
        _span(b, (p.x - 0.014, p.y - 0.014, p.z - 0.2), (p.x + 0.014, p.y + 0.014, p.z + 0.01), "fur_ink")
        _span(b, (p.x - 0.13, p.y - 0.13, p.z - 0.27), (p.x + 0.13, p.y + 0.13, p.z - 0.18), caps[k % len(caps)])
        _span(g, (p.x - 0.1, p.y - 0.1, p.z - 0.52), (p.x + 0.1, p.y + 0.1, p.z - 0.26), "lamp_warm")
    lx, ly, lz = LAMP
    top = MAST_TOP[1] - 0.12
    _span(b, (lx - 0.05, ly - 0.05, top - 0.05), (lx + 0.05, MAST_Y + 0.05, top + 0.05), "fur_ink")     # the arm
    _rod(b, (lx, MAST_Y, top - 0.55), (lx, ly + 0.3, top), 0.05, "fur_ink", over=0.06)                  # its brace
    _span(b, (lx - 0.025, ly - 0.025, lz + 0.5), (lx + 0.025, ly + 0.025, top), "fur_ink")              # the cord
    _span(b, (lx - 0.2, ly - 0.2, lz + 0.42), (lx + 0.2, ly + 0.2, lz + 0.54), DEEP)                    # the cap
    _span(b, (lx - 0.36, ly - 0.36, lz + 0.3), (lx + 0.36, ly + 0.36, lz + 0.43), DEEP)
    _span(b, (lx - 0.32, ly - 0.32, lz - 0.42), (lx + 0.32, ly + 0.32, lz - 0.31), DEEP)                # the foot
    _span(b, (lx - 0.08, ly - 0.08, lz - 0.52), (lx + 0.08, ly + 0.08, lz - 0.41), GOLD)
    for dx in (-0.25, 0.25):
        for dy in (-0.25, 0.25):
            _span(b, (lx + dx - 0.035, ly + dy - 0.035, lz - 0.33), (lx + dx + 0.035, ly + dy + 0.035, lz + 0.32), GOLD)
    _span(g, (lx - 0.23, ly - 0.23, lz - 0.325), (lx + 0.23, ly + 0.23, lz + 0.315), "lamp_warm")


# -- the keeper -------------------------------------------------------------------------------------------------------
def _hood_cloth(spec):
    """The keeper's hood in its Head's frame (unscaled; the Head's pivot is the neck): a violet shell over the
    top, the sides and the back of the head, standing a little proud of the face so it frames it, two ear points
    lined in pink over the cat's own ears (the outline stays a cat's), a gold hem and a gold sparkle on the
    back."""
    h = cats.dims(spec, "work")["head"]
    (cy, cz), (sx, sy, sz) = h["c"][1:], h["s"]
    cloth, trim = spec["smock"]
    t, lap = 0.09, 0.015                                  # the cloth's thickness; how far it sinks into the fur
    hw = sx / 2 - lap
    y0, y1 = h["fy"] - 0.04, cy + sy / 2 - lap            # its front edge, proud of the face; the fur's back
    top, bot = h["top"] - lap, cz - sz / 2 - 0.1
    b = Builder()
    _span(b, (-hw - t, y0, top), (hw + t, y1 + t, top + t), cloth)                           # over the top
    _span(b, (-hw - t + 0.004, y1, bot), (hw + t - 0.004, y1 + t - 0.004, top + 0.01), cloth)   # down the back
    for s in (1, -1):
        _span(b, (s * hw, y0 + 0.004, bot + 0.004), (s * (hw + t - 0.004), y1 + 0.01, top + 0.01), cloth)   # the sides
        ey = cy + 0.06                                                                       # the ear points
        b.fan((0, ey, top + t - 0.01), (s * 0.3, 0.5), [(s * 0.06, 0.0), (s * 0.56, 0.0)], 0.36, cloth, rot=_UP)
        b.fan((0, ey - 0.185, top + t - 0.01), (s * 0.3, 0.38), [(s * 0.17, 0.04), (s * 0.45, 0.04)], 0.03,
              "spa_bubblegum", rot=_UP)
    _span(b, (-hw - t - 0.02, y0 + 0.1, bot - 0.01), (hw + t + 0.02, y1 + t + 0.02, bot + 0.07), trim)     # the hem
    _spark(b, (0.0, y1 + t + 0.012, cz + 0.02), 0.44, trim, t=0.03)
    return b


def _keeper(mat):
    """The keeper, standing on the wagon floor behind the counter's middle, and its hood. stand_cats.keeper
    stands a keeper on a step of its own; here the wagon floor is that step (BED), so the step is left out."""
    base = NAME + "_Keeper"
    objs, _head_top = stand_cats.keeper(mat, base, KEEPER, 0.0, CTR[1], C_TOP, wave=1)
    step, objs = objs[0], objs[1:]
    common.PRIMS.pop(step.data.name, None)
    bpy.data.objects.remove(step, do_unlink=True)
    bpy.context.view_layer.update()
    head = next(o for o in objs if o.name == base + "_Head")
    hood = _hood_cloth(KEEPER).finalize(base + "_Prop", mat, bevel=0)
    common.scale_mesh(hood, cats.scale_of(KEEPER, "work"))
    hood.matrix_world = head.matrix_world.copy()
    hood["rides"] = "Head"
    bpy.context.view_layer.update()
    return objs + [hood]


def keeper_at():
    """The keeper's pivot: the wagon floor under it (stand_cats.keeper's own sum)."""
    k = cats.scale_of(KEEPER, "work")
    cy, sy = cats.B_CHEST_C[1], cats.B_CHEST_S[1]
    return (0.0, CTR[1] + stand_cats.GAP + (sy / 2 - cy) * k, BED)


def _barrier(mat):
    """The collision box: the wagon and the counter up to the hood's foot, a hair inside the counter's edge."""
    c = Builder()
    _span(c, (-BX - 0.137, CTR[0] + 0.03, 0.02), (BX + 0.137, WHEEL_Y[1] + 0.1, Z0 - 0.15), CANVAS)
    return c.finalize(NAME + "_Barrier", mat, bevel=0)


def build(mat):
    b, g = Builder(), Builder()
    _under(b)
    _body(b)
    _front(b)
    _counter(b)
    _back(b)
    _ends(b)
    _props(b)
    _hood(b)
    _sign(b)
    _lights(b, g)
    return [_tris(b.finalize(NAME, mat, bevel=0)), g.finalize(NAME + "_Glow", mat, bevel=0),
            _barrier(mat)] + _keeper(mat)


def rbx_extras():
    atts = [(NAME, f"Slot{i}", Matrix.Translation((x, SLOT_Y, C_TOP + CUSHION))) for i, x in enumerate(SLOT_X, start=1)]
    prompt = Matrix.Translation((0.0, -2.1, C_TOP))
    atts += [(NAME, "Prompt", prompt), (NAME, "PromptAnchor", prompt),
             (NAME, "Stand", Matrix.Translation((0.0, -5.0, 0.0))),
             (NAME, "BangAnchor", Matrix.Translation((0.0, YC, SIGN_Z1 + 0.07 + 2.0))),
             (NAME, "CatSeat", Matrix.Translation(keeper_at()))]
    return {"attachments": atts, "attributes": {"Slots": {"Float64": 3}},
            "nest": {"_Keeper_Prop": "_Keeper_Head"}}
