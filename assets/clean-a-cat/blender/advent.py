"""The advent board of Bubble Square (issue 2343; Design's cat-cafe-stations.md section 5, pick 6).

Ported from Derek's Catch a Cat Cafe board (derekburnz/Cat-Cafe, assets/cat-cafe/blender/advent.py,
`CatCafe_Square_AdventBoard`): the same calendar of 24 numbered doors in six rows of four, every door its own
Model on a hinge with a prize nook behind it, under a snowy gable with a lit star. Ours is 1.2 times the size for
the bigger square, in Winter Bells' colours (xmas.py), and what changed in the build is listed below.

  CleanACat_Prop_AdventBoard   stands at the town's `Spot_Advent` (town.ADVENT_AT), its front (-Y here, the
                               LookVector in Roblox) toward the fountain. Pivot: the middle of the footprint on the
                               ground. Walk-through, like every station of the square.

    The main object: a cream planter with a gold band and snow on top, two candy cane posts, a red case between
    them whose front is a dark green lattice of 24 open nooks with cream backs (0.46 deep, so a prize sits inside
    the board and the door closes over it), a red beam with a garland on top and a red gable with snow on its
    slopes, a wreath with a bow and a gold stem for the star. A big cream paw print on the back, which is what a
    player walking in from a spa sees first. Three presents at its feet: the big pink one at the left has a flat
    top for a cat (`CatSeat`).
    `_Door_1` to `_Door_24`   one child Model a door, door 1 at the top left reading across then down, each with
                              the attribute Door (its number). A door's pivot is its hinge: the front left edge of
                              its opening for a player facing the board, half way up. Turn the Model about its
                              pivot's Y axis by a negative angle to swing it out toward the player (root attribute
                              DoorOpenDegrees, -100: it then stands clear of the post, the lattice and the door
                              beside it). Doors are red, cream and mint with gold rims, a gold knob and two gold
                              hinge straps that reach over the lattice; door 24, the big star's, is gold with red
                              rims and a red star over its number.
    `_Star_Glow`              the lit star on top (Neon; Twinkle = true for Motion-FX's slow twinkle).
    `_Bulbs_Glow`             the bulbs under the garland (Neon; Twinkle = true).

  Attachments, all in the main object's biggest part:
    Prize_1 to Prize_24   the middle of each nook, for the prize's picture or model
    PromptAnchor          chest height in front of the board's middle: the ring that opens the card
    BangAnchor            2 studs over the star, for the shared red "!" (UI/Components/ReadyBang)
    CatSeat               the top of the big present, facing the front: a sitting cat's pivot goes here
  Root attributes: Doors 24, DoorOpenDegrees -100, Event "Christmas".

What changed from Cat Cafe's build, and why:
  * real nooks: theirs are 0.17 deep behind a flat face; ours is a lattice over a cream back, 0.46 deep
  * no balls and no cylinders on the front: the knobs, bulbs and berries are blocks (a ball is about 430 triangles
    in Roblox, a block 12), so the board costs about a third of theirs with more on it
  * no word on it: theirs says ADVENT; ours shows a wreath, so it reads from the picture alone in any language
  * doors 6, 12 and 18 are plain: our calendar has one special door, 24 (AdventRules.STAR_DOOR)
  * every piece rests on another by a whole face (the check in library/areas/model/tools/grounded.py walks the
    parts up from the ground)
"""

import math

from mathutils import Matrix

import rbx_export
from common import Builder, _glyph_rects
from stations import _tris

NAME = "CleanACat_Prop_AdventBoard"
rbx_export.MODEL_PROPS["_AdventBoard"] = {"ModelStreamingMode": "Atomic"}   # the doors turn about their pivots

DIGITS = {"0": ("111", "101", "101", "101", "111"), "1": ("010", "110", "010", "010", "111"),
          "2": ("111", "001", "111", "100", "111"), "3": ("111", "001", "011", "001", "111"),
          "4": ("101", "101", "111", "001", "001"), "5": ("111", "100", "111", "001", "111"),
          "6": ("111", "100", "111", "101", "111"), "7": ("111", "001", "010", "010", "010"),
          "8": ("111", "101", "111", "101", "111"), "9": ("111", "101", "111", "001", "111")}
DOORS = 24
STAR_DOOR = 24                      # AdventRules.STAR_DOOR: the big star's door
OPEN_DEGREES = -100.0               # about a door Model's pivot Y in Roblox: out toward the player

COLS, ROWS = 4, 6
DOOR, GAP = 1.5, 0.26               # an opening is 1.5 studs square; the numbers are 0.7 tall
GRID_W = COLS * DOOR + (COLS + 1) * GAP          # 7.3
GRID_H = ROWS * DOOR + (ROWS + 1) * GAP          # 10.82
PLANTER = 0.95                      # the planter's top
SNOW_TOP = PLANTER + 0.2            # the snow on it: the posts and the case stand on this
Z0 = 2.1                            # the lattice's bottom
Z1 = Z0 + GRID_H                    # its top, 12.92
Y_BACK = 0.3                        # the case's back face
Y_NOOK = -0.14                      # the nooks' cream back
Y_FACE = -0.6                       # the lattice's front
Y_DOOR = -0.66                      # a door's front face, and its hinge line
DOOR_T = 0.14
POST_W = 0.9
POST_X = GRID_W / 2 + POST_W / 2    # 4.1
POST_Y = (-0.72, 0.42)
BEAM_H = 0.6
TOP = Z1 + BEAM_H                   # the gable's foot, 13.52
GABLE_H, GABLE_W = 2.5, 5.0         # its height and half width
APEX = TOP + GABLE_H
Y_MID = (Y_FACE + Y_BACK) / 2       # the case's middle, front to back
STAR_R = 0.95
STAR_Z = APEX + 1.07
SEAT = (-4.7, -2.2, 1.3)            # the big present: its middle (x, y) and its height
SNOW, RED, GOLD = "spa_tile", "shirt_red", "gold_mid"
BULBS = ("shirt_red", "gold_light", "fur_emerald", "eye_sky", "neon_pink")   # xmas.BULBS
FACES = ("shirt_red", "spa_cream", "spa_mint")
INK = {"shirt_red": "spa_cream", "spa_cream": "fur_ink", "spa_mint": "fur_ink", "gold_light": "fur_ink"}


def door_at(n):
    """Door n's opening (1 at the top left for a player facing the board, across then down): its left edge x (the
    hinge) and its middle z. +x here is the player's right."""
    col, row = (n - 1) % COLS, (n - 1) // COLS
    x = -GRID_W / 2 + GAP + col * (DOOR + GAP)
    z = Z1 - GAP - DOOR / 2 - row * (DOOR + GAP)
    return x, z


def _span(b, lo, hi, swatch):
    """A block from corner lo to corner hi."""
    b.box(tuple((a + c) / 2 for a, c in zip(lo, hi)), tuple(abs(c - a) for a, c in zip(lo, hi)), swatch, bevel=False)


def _number(b, s, cx, zc, y, px, depth, swatch):
    """Block digits centred on (cx, zc), standing `depth` proud of the face at y, read from the front."""
    cols = sum(len(DIGITS[ch][0]) + 1 for ch in s) - 1
    x0, cur = cx - cols * px / 2, 0
    for ch in s:
        g = DIGITS[ch]
        for r, c, e, h in _glyph_rects(g):
            _span(b, (x0 + (cur + c) * px, y - depth, zc + (2.5 - h) * px),
                  (x0 + (cur + e) * px, y, zc + (2.5 - r) * px), swatch)
        cur += len(g[0]) + 1


def _door(n, mat):
    """One door, drawn about its hinge (the object's origin): the slab fills its opening from x 0.02 to 1.48 and
    stands 0.06 proud of the lattice."""
    d = Builder()
    star = n == STAR_DOOR
    face = "gold_light" if star else FACES[n % 3]
    rim = RED if star else GOLD
    h = DOOR / 2 - 0.02
    _span(d, (0.02, 0.0, -h), (DOOR - 0.02, DOOR_T, h), face)
    for za, zb in ((h - 0.14, h), (-h, -h + 0.14)):                    # a rim along the top and the bottom
        _span(d, (0.02, -0.03, za), (DOOR - 0.02, 0.0, zb), rim)
    _number(d, str(n), 0.69, -0.15 if star else 0.02, 0.0, 0.14, 0.035, INK[face])
    if star:                                                           # the big star's door: a red star over 24
        d.star((0.69, -0.02, 0.38), 0.18, 0.08, 0.04, RED, rot=(math.pi / 2, "X"))
    _span(d, (1.27, -0.1, -0.07), (1.41, 0.0, 0.07), "gold_dark" if star else GOLD)    # the knob
    for zc in (0.45, -0.45):                                           # hinge straps, reaching over the lattice
        _span(d, (-0.12, -0.04, zc - 0.08), (0.24, 0.06, zc + 0.08), "gold_dark")
    x, z = door_at(n)
    return _tris(d.finalize(f"{NAME}_Door_{n}", mat, bevel=0, location=(x, Y_DOOR, z)))


def _present(b, x, y, size, height, swatch, ribbon, bow=True, z=0.0):
    """A wrapped present standing at z: a block with a ribbon both ways, each band a little bigger than the last
    so no two faces share a plane, and a bow of two loops and a knot on top."""
    b.box_base((x, y, z), (size, size, height), swatch, bevel=False)
    b.box_base((x, y, z + 0.012), (size + 0.05, 0.26, height + 0.018), ribbon, bevel=False)
    b.box_base((x, y, z + 0.024), (0.26, size + 0.09, height + 0.016), ribbon, bevel=False)
    if bow:
        top = z + height + 0.04
        for sx in (1, -1):
            b.box((x + sx * 0.2, y, top + 0.1), (0.42, 0.2, 0.2), ribbon, bevel=False,
                  rot=Matrix.Rotation(math.radians(-sx * 28), 3, "Y"))
        b.box_base((x, y, top - 0.02), (0.2, 0.24, 0.24), ribbon, bevel=False)


def _base(b):
    """The planter, its snow, little firs in it and the presents at its feet."""
    b.box_base((0, -0.15, 0.0), (10.0, 2.2, PLANTER), "spa_cream", bevel=False)
    b.box_base((0, -0.15, 0.5), (10.12, 2.32, 0.26), GOLD, bevel=False)                  # the gold band
    b.box_base((0, -0.15, PLANTER), (9.8, 2.0, SNOW_TOP - PLANTER), SNOW, bevel=False)
    for i, x in enumerate((-2.75, -0.95, 0.95, 2.75)):                                   # little firs in the snow:
        z = SNOW_TOP                                                                     # three steps and a gold tip,
        for w, h in ((0.56, 0.34), (0.4, 0.3), (0.24, 0.28)):                            # drawn as the blocks Roblox
            b.box_base((x, -0.92, z), (w, w * 0.8, h), ("fur_emerald", "leaf_green")[i % 2], bevel=False)   # gets
            z += h
        b.box_base((x, -0.92, z), (0.12, 0.12, 0.12), "gold_light", bevel=False)
    _present(b, SEAT[0], SEAT[1], 1.8, SEAT[2], "spa_bubblegum", GOLD, bow=False)        # the cat's seat
    _present(b, 4.45, -1.9, 1.3, 1.0, "pastel_sky", "offwhite", bow=False)
    _present(b, 4.4, -1.85, 0.8, 0.6, "pastel_butter", RED, z=1.03)                      # a small one on top of it


def _case(b):
    """The posts, the case with its lattice of nooks, the beams and the paw print on the back."""
    for sx in (1, -1):
        x = sx * POST_X
        _span(b, (x - POST_W / 2, POST_Y[0], SNOW_TOP), (x + POST_W / 2, POST_Y[1], Z1), "offwhite")
        z = SNOW_TOP + 0.55
        while z + 0.5 < Z1:                                                              # candy cane bands
            b.box_base((x, (POST_Y[0] + POST_Y[1]) / 2, z), (POST_W + 0.08, POST_Y[1] - POST_Y[0] + 0.08, 0.5), RED,
                       bevel=False)
            z += 1.15
    w = GRID_W / 2
    _span(b, (-w, -0.1, Z0), (w, Y_BACK, Z1), RED)                                       # the case's back
    _span(b, (-w, Y_NOOK, Z0), (w, -0.1, Z1), "spa_cream")                               # the nooks' cream back
    for r in range(ROWS + 1):                                                            # the lattice: rails
        z = Z0 + r * (DOOR + GAP)
        _span(b, (-w, Y_FACE, z), (w, Y_NOOK, z + GAP), "leaf_dark")
    for c in range(COLS + 1):                                                            # and the bars between them
        x = -w + c * (DOOR + GAP)
        for r in range(ROWS):
            z = Z0 + GAP + r * (DOOR + GAP)
            _span(b, (x, Y_FACE, z), (x + GAP, Y_NOOK, z + DOOR), "leaf_dark")
    _span(b, (-w, -0.66, SNOW_TOP), (w, 0.36, Z0), RED)                                  # the bottom beam
    _span(b, (-w + 0.2, -0.7, Z0 - 0.56), (w - 0.2, -0.66, Z0 - 0.38), GOLD)             # its gold line
    _span(b, (-POST_X - POST_W / 2 - 0.15, -0.8, Z1), (POST_X + POST_W / 2 + 0.15, 0.5, TOP), RED)   # the top beam
    # the paw print on the back
    zc = Z0 + GRID_H / 2 - 0.9
    b.cyl((0, Y_BACK + 0.04, zc), 1.5, 0.08, "spa_cream", segments=16, bevel=False, rot=(math.pi / 2, "X"))
    for dx, dz in ((-1.9, 1.55), (-0.68, 2.45), (0.68, 2.45), (1.9, 1.55)):
        b.cyl((dx, Y_BACK + 0.04, zc + dz), 0.56, 0.08, "spa_cream", segments=12, bevel=False, rot=(math.pi / 2, "X"))


def _garland(b, g):
    """A green garland along the top beam's front and its back, bulbs hanging under it against the beam."""
    n = 9
    span = 2 * (POST_X + POST_W / 2) - 0.2
    for face, out in ((-0.8, -1), (0.5, 1)):               # the beam's front and back faces, and which way is out
        for i in range(n):
            x = -span / 2 + span * (i + 0.5) / n
            up = 0.07 * (i % 2)
            b.box((x, face + out * 0.13, Z1 + 0.34 + up), (span / n + 0.06 * (i % 2), 0.26 + 0.04 * (i % 2), 0.36),
                  ("leaf_dark", "fur_emerald")[i % 2], bevel=False)
        for i in range(n + 1):                             # a bulb under each joint, a hair into the beam
            x = -span / 2 + span * i / n
            g.box((x, face + out * 0.115, Z1 + 0.02), (0.26, 0.25, 0.28), BULBS[i % len(BULBS)], bevel=False)


def _gable(b):
    """The red gable, snow on its slopes, a wreath with a bow on its front and the star's stem."""
    b.fan((0, Y_MID, TOP), (0.0, 0.0), [(GABLE_W, 0.0), (0.0, GABLE_H), (-GABLE_W, 0.0)], Y_BACK - Y_FACE, RED,
          rot=(math.pi / 2, "X"))
    length = math.hypot(GABLE_W, GABLE_H)
    tilt = math.atan2(GABLE_H, GABLE_W)
    t = 0.3
    for sx in (1, -1):                                                 # a slab of snow lying on each slope
        nx, nz = sx * math.sin(tilt), math.cos(tilt)
        b.box((sx * GABLE_W / 2 + nx * t / 2 + sx * 0.12, -0.15, TOP + GABLE_H / 2 + nz * t / 2 - 0.06),
              (length + 0.7, 1.4 - 0.02 * (sx > 0), t), SNOW, bevel=False, rot=(sx * tilt, "Y"))
    b.box((0, -0.15, APEX + 0.16), (1.0, 1.44, 0.5), SNOW, bevel=False)                  # the ridge cap
    b.box_base((0, Y_MID, APEX + 0.1), (0.24, 0.24, 0.78), GOLD, bevel=False)            # the star's stem
    # the wreath: ten leafy blocks round a ring, their backs on the gable's front
    wz, wr = TOP + 0.98, 0.62
    for j in range(10):
        a = 2 * math.pi * j / 10
        b.box((wr * math.cos(a), Y_FACE - 0.12 - 0.009 * (j % 2), wz + wr * math.sin(a)),   # odd ones a hair
              (0.36, 0.24 + 0.03 * (j % 2), 0.46), ("leaf_dark", "fur_emerald")[j % 2], bevel=False,   # deeper
              rot=Matrix.Rotation(-a, 3, "Y"))
    for deg in (35, 90, 145, 200, 340):                                # berries
        a = math.radians(deg)
        b.box((wr * math.cos(a), Y_FACE - 0.28, wz + wr * math.sin(a)), (0.13, 0.12, 0.13), RED, bevel=False)
    for sx in (1, -1):                                                 # the bow at its foot
        b.box((sx * 0.24, Y_FACE - 0.3, wz - wr - 0.02), (0.46, 0.14, 0.26), RED, bevel=False,
              rot=Matrix.Rotation(math.radians(-sx * 24), 3, "Y"))
    b.box((0, Y_FACE - 0.33, wz - wr - 0.04), (0.2, 0.18, 0.24), "nose_brick", bevel=False)


def build_board(mat):
    b, g, s = Builder(), Builder(), Builder()
    _base(b)
    _case(b)
    _garland(b, g)
    _gable(b)
    s.star((0, Y_MID, STAR_Z), STAR_R, 0.42, 0.3, "gold_light", rot=(math.pi / 2, "X"))
    s.star((0, Y_MID, STAR_Z), 0.44, 0.19, 0.42, "sparkle", rot=(math.pi / 2, "X"))      # its pale heart, both sides
    out = [_tris(b.finalize(NAME, mat, bevel=0)), _tris(s.finalize(NAME + "_Star_Glow", mat, bevel=0)),
           g.finalize(NAME + "_Bulbs_Glow", mat, bevel=0)]
    return out + [_door(n, mat) for n in range(1, DOORS + 1)]


def rbx_extras():
    atts = []
    for n in range(1, DOORS + 1):
        x, z = door_at(n)
        atts.append((NAME, f"Prize_{n}", Matrix.Translation((x + DOOR / 2, (Y_FACE + Y_NOOK) / 2, z))))
    atts += [(NAME, "PromptAnchor", Matrix.Translation((0.0, -3.0, 3.4))),
             (NAME, "BangAnchor", Matrix.Translation((0.0, Y_MID, STAR_Z + STAR_R + 2.0))),
             (NAME, "CatSeat", Matrix.Translation((SEAT[0], SEAT[1], SEAT[2] + 0.04)))]
    doors = {f"_Door_{n}": {"Door": {"Float64": float(n)}} for n in range(1, DOORS + 1)}
    return {"attachments": atts,
            "attributes": {"Doors": {"Float64": float(DOORS)}, "DoorOpenDegrees": {"Float64": OPEN_DEGREES},
                           "Event": "Christmas"},
            "model_attributes": {**doors, "_Star_Glow": {"Twinkle": True}, "_Bulbs_Glow": {"Twinkle": True}}}


ASSETS = {NAME: (build_board, 9000)}
EXTRAS = {NAME: rbx_extras}
