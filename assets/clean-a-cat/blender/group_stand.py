"""The group reward stand of Bubble Square (issue 2340; Design's cat-cafe-stations.md section 4, pick 3).

Ported from Derek's Catch a Cat Cafe Bellhop stand (derekburnz/Cat-Cafe, assets/cat-cafe/blender/bellhop.py,
`CatCafe_Street_BellhopStand`): the same round carpeted dais with a gold rim, four gold stanchions with velvet
ropes down the sides, a free cat sitting on top at 1.5 times its size with hinged pieces, and a lit marquee sign
over it. Derek on 2026-12-08: "the group reward stand for the cat on top of it ... make this one even better".
What changed in the build is listed below.

  CleanACat_Prop_GroupStand    stands at the town's `Spot_Gift`, its front (-Y here, the LookVector in Roblox)
                               toward the fountain. Pivot: the middle of the dais on the ground. 9.6 studs across,
                               the star's top 11.9 up.

    The main object: a cream stone step with a gold rim and a lilac carpet, a second round step on it, and on
    that the plinth: a big pink present with a gold ribbon, a gold bow on the lid's front edge and a cream seal
    with a pink paw on its front and its back, a mint cushion on the lid. Six small presents round it. Two candy
    striped posts beside it carry a lilac beam and, on the beam, the sign: a cream board in a gold frame with the
    same picture on both faces and no word (the pet's face, a plus, three cats in a round badge: join the group,
    get the pet). Four gold stanchions, a pink velvet rope from each to the nearer post, so the front and the
    back stay open. Thin gold cords hang from the beam beside the pet and end in the lit sparkles.
    `_Cat_<Piece>`     the free pet, Starcoat in its present bow (pets.GIFT_PETS, the sitting body at CAT_SCALE):
                       child Models Body, Head (with Eye1, Eye2, EarL, EarR and the bow `_Cat_Prop` inside it),
                       Tail, LegF1 and LegF2, each pivoted at its joint, and `_Cat_Prop2`, the present on its back.
                       Walk-through. The game moves them by name (blink, wave, the claim hop).
    `_Star_Glow`       the star on top (Neon), a child Model pivoted at the star's middle with the attributes
                       Spin true and SpinSeconds 12: turn it about its pivot's Y. Two stars crossed at a right
                       angle, so it never turns edge on and vanishes.
    `_Bulbs_Glow`      the sign's marquee bulbs, both faces, and the ring of bulbs on the second step's edge
                       (Neon; Twinkle true).
    `_Sparkles_Glow`   the lit sparkles on the cords and the two on the beam's ends (Neon; Twinkle true).
    `_Barrier`         the collision box, never drawn: the two steps as low discs a player steps up on, a column
                       from the plinth up to the beam, the posts, and the beam with the sign. Every drawn part is
                       walk-through, so nothing small trips a character.

  Attachments, all in the main object's biggest part:
    CatSeat        the cushion's top, facing the front: the pet's pivot
    PromptAnchor   the front edge of the dais, 3 studs up: the walk-up ring's middle and the card's anchor
    BangAnchor     1.8 studs over the star, for the shared red "!" (UI/Components/ReadyBang)
    Sparkle        just over the pet's head, between the lit sparkles: the soft sparkle's emitter goes here
  Root attributes: CatScale 1.5, SeatHeight, Pet "Starcoat".

What changed from Cat Cafe's build, and why:
  * a gift plinth for the luggage cart: the stand gives a present, and a present reads as one in any language
  * two steps, not one: the pet sits higher and the stand has a clear front
  * a picture for the words FREE CAT! TAKE ME HOME: little kids read the picture, and we never write "free"
  * the sign stands on its own posts and beam and shows the same picture from the back: at `Spot_Gift` the back
    is what a player walking in from a spa sees first
  * a turning lit star on top and lit sparkles hung beside the pet, to draw the eye across the square
  * no ball in the stand and blocks for poles, ropes and bulbs: theirs has 41 balls (about 430 triangles each in
    Roblox) and comes to about 27,000 triangles; ours is about 10,000 with more on it, a third of that the pet
  * one invisible collision box in place of a collision on every big part
  * every piece rests on another (library/areas/model/tools/grounded.py walks the parts up from the ground)
"""

import math

from mathutils import Matrix, Vector

import cats
import pets
import rbx_export
from common import Builder
from stations import _tris

NAME = "CleanACat_Prop_GroupStand"
rbx_export.MODEL_PROPS["_GroupStand"] = {"ModelStreamingMode": "Atomic"}   # the pet's pieces and the star turn

PET = "Starcoat"
CAT_SCALE = 1.5
DAIS_R = 4.8
STONE, RIM, CARPET = 0.36, 0.08, 0.06
FLOOR = STONE + RIM + CARPET                    # the carpet's top, 0.5
TIER_R = 2.6
TIER = FLOOR + 0.36 + 0.06 + 0.06               # the second step's top, 0.98
BOX, BOX_H = 3.0, 1.35                          # the present: its width and its body's height
LID, LID_H = 3.3, 0.36
LID_TOP = TIER + BOX_H + LID_H                  # 2.69
SEAT = LID_TOP + 0.2                            # the cushion's top, 2.89
POST_X, POST_W, POST_TOP = 3.5, 0.56, 6.5
BEAM_H = 0.5
SIGN_Z0 = POST_TOP + BEAM_H                     # the board's foot, 7.5
SIGN_H, SIGN_W, SIGN_T = 2.5, 6.4, 0.16         # its height, its width and half its thickness
PIC = 1.25                                      # the picture's size over its first drawing
SIGN_Z1 = SIGN_Z0 + SIGN_H
SIGN_ZC = (SIGN_Z0 + SIGN_Z1) / 2
FRAME = 0.22                                    # half the frame's depth
STAR_R = 0.95
STAR_Z = SIGN_Z1 + 0.07 + 1.3
STANCHIONS = [(sx * 3.1, sy * 2.75) for sy in (-1, 1) for sx in (-1, 1)]
ROPE_Z = 1.95
GOLD, CREAM = "gold_mid", "spa_cream"
RUG, ROPE = "velvet_lilac", "bow_pink"
PINK, PINK_DEEP = "spa_bubblegum", "fur_strawberry"
BULBS = ("sparkle", "lamp_warm", "neon_pink")
SPIN_SECONDS = 12.0
# the lit sparkles hung from the beam: (x, how far the cord hangs, which side of the beam's middle)
HANGS = ((2.35, 1.3, -1), (1.6, 0.5, 1), (-1.6, 0.5, 1), (-2.35, 1.3, -1))
_UP = (math.pi / 2, "X")                        # a flat shape stood up, its face to the front


def _span(b, lo, hi, swatch):
    """A block from corner lo to corner hi."""
    b.box(tuple((a + c) / 2 for a, c in zip(lo, hi)), tuple(abs(c - a) for a, c in zip(lo, hi)), swatch, bevel=False)


def _rod(b, p0, p1, t, swatch, over=0.1):
    """A square rod t thick from p0 to p1, `over` longer so it laps the next one."""
    a, c = Vector(p0), Vector(p1)
    d = c - a
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix()
    b.box(tuple((a + c) / 2), (t, t, d.length + over), swatch, bevel=False, rot=rot)


def _dais(b, g):
    """Two round steps: cream stone, a gold rim and the carpet; then cream, gold and mint, bulbs round its edge."""
    b.cyl_base((0, 0, 0), DAIS_R, STONE, CREAM, segments=28, bevel=False)
    b.cyl_base((0, 0, STONE), DAIS_R - 0.18, RIM, GOLD, segments=28, bevel=False)
    b.cyl_base((0, 0, STONE + RIM), DAIS_R - 0.36, CARPET, RUG, segments=28, bevel=False)
    b.cyl_base((0, 0, FLOOR), TIER_R, 0.36, CREAM, segments=24, bevel=False)
    b.cyl_base((0, 0, FLOOR + 0.36), TIER_R - 0.14, 0.06, GOLD, segments=24, bevel=False)
    b.cyl_base((0, 0, FLOOR + 0.42), TIER_R - 0.28, 0.06, "spa_mint", segments=24, bevel=False)
    n = 16
    for k in range(n):                                   # a ring of bulbs on the second step's edge
        a = 2 * math.pi * (k + 0.5) / n
        g.box((2.53 * math.cos(a), 2.53 * math.sin(a), FLOOR + 0.42), (0.18, 0.18, 0.16), BULBS[k % len(BULBS)],
              bevel=False, rot=Matrix.Rotation(a, 3, "Z"))
    for k in range(3):                                   # pale stars set in the carpet, leading up to the front
        a = math.radians(-90 + (k - 1) * 20)
        b.star((3.62 * math.cos(a), 3.62 * math.sin(a), FLOOR + 0.005), 0.3, 0.13, 0.03, "pastel_lilac",
               rot=Matrix.Rotation(a + math.pi / 2, 3, "Z"))


def _present(b, x, y, z, size, height, swatch, ribbon, bow=True):
    """A wrapped present standing at z: a block, a ribbon both ways (each band a little bigger than the last, so
    no two faces share a plane) and a bow of two loops and a knot on top."""
    b.box_base((x, y, z), (size, size, height), swatch, bevel=False)
    b.box_base((x, y, z + 0.012), (size + 0.05, size * 0.2, height + 0.018), ribbon, bevel=False)
    b.box_base((x, y, z + 0.024), (size * 0.2, size + 0.09, height + 0.016), ribbon, bevel=False)
    if bow:
        top = z + height + 0.04
        for sx in (1, -1):
            b.box((x + sx * size * 0.17, y, top + size * 0.08), (size * 0.34, size * 0.17, size * 0.17), ribbon,
                  bevel=False, rot=Matrix.Rotation(math.radians(-sx * 28), 3, "Y"))
        b.box_base((x, y, top - 0.02), (size * 0.17, size * 0.2, size * 0.2), ribbon, bevel=False)


def _seal(b, out):
    """The seal on the plinth's front (out -1) or back (1): a gold disc, a cream disc and a pink paw."""
    face = out * BOX / 2
    z = TIER + 0.66
    b.cyl((0, face + out * 0.03, z), 0.66, 0.1, "gold_light", segments=18, bevel=False, rot=_UP)
    b.cyl((0, face + out * 0.05, z), 0.56, 0.1, CREAM, segments=18, bevel=False, rot=_UP)
    y = face + out * 0.1
    _span(b, (-0.2, y - 0.03, z - 0.3), (0.2, y + 0.03, z - 0.02), PINK_DEEP)          # the pad
    for x, dz in ((-0.3, 0.06), (-0.11, 0.2), (0.11, 0.2), (0.3, 0.06)):                 # four toes
        _span(b, (x - 0.08, y - 0.03, z + dz - 0.08), (x + 0.08, y + 0.03, z + dz + 0.08), PINK_DEEP)


def _plinth(b):
    """The big present the pet sits on, its bow, its seals and the cushion."""
    h = BOX / 2
    b.box_base((0, 0, TIER), (BOX, BOX, BOX_H), PINK, bevel=False)
    b.box_base((0, 0, TIER + 0.01), (0.5, BOX + 0.05, BOX_H - 0.004), GOLD, bevel=False)      # ribbon, front to back
    b.box_base((0, 0, TIER + 0.016), (BOX + 0.07, 0.5, BOX_H - 0.03), GOLD, bevel=False)      # and side to side
    z = TIER + BOX_H
    b.box_base((0, 0, z), (LID, LID, LID_H), PINK_DEEP, bevel=False)                          # the lid
    b.box_base((0, 0, z - 0.012), (0.5, LID + 0.05, LID_H + 0.03), GOLD, bevel=False)
    b.box_base((0, 0, z - 0.018), (LID + 0.07, 0.5, LID_H + 0.044), GOLD, bevel=False)
    b.cyl_base((0, 0, LID_TOP), 1.42, 0.11, CREAM, segments=20, bevel=False)                  # the cushion's piping
    b.cyl_base((0, 0, LID_TOP - 0.01), 1.32, SEAT - LID_TOP + 0.01, "spa_mint", segments=20, bevel=False)   # and the cushion
    _seal(b, -1)
    _seal(b, 1)
    # the bow on the lid's front edge: two loops leaned out, a knot and two tails down the front
    by, bz = -LID / 2 - 0.1, z + LID_H * 0.6
    for sx in (1, -1):
        b.box((sx * 0.42, by, bz + 0.12), (0.74, 0.26, 0.4), GOLD, bevel=False,
              rot=Matrix.Rotation(math.radians(-sx * 22), 3, "Y"))
        b.box((sx * 0.44, by - 0.11, bz + 0.13), (0.4, 0.08, 0.18), "gold_light", bevel=False,
              rot=Matrix.Rotation(math.radians(-sx * 22), 3, "Y"))
        b.box((sx * 0.3, by + 0.04, bz - 0.36), (0.22, 0.1, 0.62), GOLD, bevel=False,
              rot=Matrix.Rotation(math.radians(-sx * 20), 3, "Y"))
    b.box((0, by - 0.03, bz + 0.06), (0.32, 0.34, 0.32), "gold_dark", bevel=False)


def _presents(b):
    """Six small presents round the plinth: four on the carpet at the corners, two on the second step."""
    _present(b, -2.1, -2.78, FLOOR, 0.95, 0.8, "spa_mint", PINK_DEEP)
    _present(b, 2.12, -2.74, FLOOR, 0.8, 0.62, "spa_sky", "pastel_butter", bow=False)
    _present(b, 2.08, -2.7, FLOOR + 0.64, 0.5, 0.4, "pastel_butter", ROPE)                  # a small one on top
    _present(b, 2.05, 2.75, FLOOR, 0.9, 0.7, "pastel_lilac", "gold_light")
    _present(b, -2.15, 2.72, FLOOR, 0.78, 0.6, "pastel_butter", "spa_sky")
    _present(b, 1.96, 0.3, TIER, 0.56, 0.46, "spa_sky", CREAM)
    _present(b, -1.96, -0.35, TIER, 0.5, 0.4, "pastel_lilac", "pastel_butter")


def _stanchions(b):
    """Four gold posts on the carpet and a pink velvet rope from each to the nearer candy post."""
    for x, y in STANCHIONS:
        b.cyl_base((x, y, FLOOR), 0.32, 0.1, GOLD, segments=12, bevel=False)
        b.box_base((x, y, FLOOR + 0.1), (0.16, 0.16, 1.62), GOLD, bevel=False)
        b.box_base((x, y, FLOOR + 1.62), (0.34, 0.34, 0.26), "gold_light", bevel=False)
        b.box_base((x, y, FLOOR + 1.88), (0.18, 0.18, 0.12), "gold_dark", bevel=False)
        sx, sy = (1 if x > 0 else -1), (1 if y > 0 else -1)
        p0 = Vector((x, y, ROPE_Z))
        p1 = Vector((sx * (POST_X - 0.1), sy * (POST_W / 2 - 0.08), ROPE_Z))
        n = 6
        pts = [p0.lerp(p1, k / n) - Vector((0, 0, 0.5 * math.sin(math.pi * k / n))) for k in range(n + 1)]
        for i, (a, c) in enumerate(zip(pts, pts[1:])):                             # every other one a hair thinner,
            _rod(b, a, c, 0.15 - 0.006 * (i % 2), ROPE)                                # so no two sides share a plane


def _posts(b):
    """Two candy striped posts on gold feet and the beam they carry."""
    for sx in (1, -1):
        x = sx * POST_X
        b.box_base((x, 0, FLOOR), (POST_W + 0.3, POST_W + 0.3, 0.22), GOLD, bevel=False)
        b.box_base((x, 0, FLOOR + 0.22), (POST_W, POST_W, POST_TOP - FLOOR - 0.32), "offwhite", bevel=False)
        z = FLOOR + 0.7
        while z + 0.5 < POST_TOP - 0.2:                                              # candy bands
            b.box_base((x, 0, z), (POST_W + 0.08, POST_W + 0.08, 0.5), PINK, bevel=False)
            z += 1.1
        b.box_base((x, 0, POST_TOP - 0.2), (POST_W + 0.24, POST_W + 0.24, 0.2), GOLD, bevel=False)   # its head
    w = POST_X + POST_W / 2 + 0.2
    _span(b, (-w, -0.42, POST_TOP), (w, 0.42, SIGN_Z0), RUG)                         # the beam
    _span(b, (-w - 0.06, -0.48, POST_TOP + 0.16), (w + 0.06, 0.48, POST_TOP + 0.3), GOLD)   # its gold band
    for sx in (1, -1):                                                               # a gold block on each end
        b.box_base((sx * (w - 0.3), 0, SIGN_Z0), (0.44, 0.44, 0.24), GOLD, bevel=False)


def _picture(b, out):
    """The sign's picture on its front (out -1) or back (1): the pet's face, a plus and three cats in a round
    badge. u runs to the reader's right and v up from the board's middle; each layer stands a little prouder
    than the one under it, and every piece starts inside the board, so nothing hangs in front of it."""
    L = (0.04, 0.07, 0.1, 0.13, 0.16)

    def rect(u, v, w, h, sw, layer, turn=0.0, more=0.0):
        u, v, w, h = u * PIC, v * PIC, w * PIC, h * PIC
        t = L[layer] + more + 0.012 + 0.006 * layer        # each layer's back at its own depth inside the board
        rot = Matrix.Rotation(math.radians(turn) * -out, 3, "Y") if turn else None
        b.box((-out * u, out * (SIGN_T + L[layer] + more - t / 2), SIGN_ZC + v), (w, t, h), sw, bevel=False, rot=rot)

    def tri(pts, sw, layer):
        t = L[layer] + 0.012 + 0.006 * layer
        p = [(-out * u * PIC, v * PIC) for u, v in pts]
        b.fan((0, out * (SIGN_T + L[layer] - t / 2), SIGN_ZC), p[0], p[1:], t, sw, rot=_UP)

    def ears(u, v, half, w, h, sw, layer):
        """Two ears standing on the corners of a head's top edge (at v, `half` to each side), w wide and h tall."""
        for s in (1, -1):
            tri([(u + s * (half - w * 0.5), v + h), (u + s * half, v), (u + s * (half - w), v)], sw, layer)

    # the pet: Starcoat's face with its pink present bow on the top corner at the cat's left
    U, V = -1.62, -0.14
    rect(U, V, 1.24, 0.96, "coat_star", 0)
    for s in (1, -1):
        tri([(U + s * 0.4, V + 0.86), (U + s * 0.62, V + 0.48), (U + s * 0.16, V + 0.48)], "coat_star", 0)
        tri([(U + s * 0.4, V + 0.74), (U + s * 0.53, V + 0.5), (U + s * 0.27, V + 0.5)], "nose_bubblegum", 1)
        rect(U + s * 0.3, V + 0.08, 0.24, 0.32, "fur_ink", 1)                         # eyes
        rect(U + s * 0.3, V + 0.05, 0.16, 0.2, "eye_sky", 2)
        rect(U + s * 0.3 + 0.05, V + 0.17, 0.08, 0.08, "milk", 3)
        rect(U + s * 0.5, V - 0.2, 0.16, 0.1, PINK_DEEP, 1)                           # round cheeks
    rect(U, V - 0.27, 0.5, 0.3, "coat_star_light", 1)                                 # muzzle
    rect(U, V - 0.19, 0.14, 0.1, "nose_bubblegum", 2)
    rect(U, V - 0.3, 0.05, 0.12, "nose_dark", 2)
    for s, turn in ((1, 24), (-1, -24)):                                              # the bow
        rect(U + 0.5 + s * 0.17, V + 0.56, 0.32, 0.26, ROPE, 2, turn, more=0.008 * (s > 0))
    rect(U + 0.5, V + 0.55, 0.14, 0.2, PINK_DEEP, 3)
    # the plus
    rect(-0.3, 0.0, 0.64, 0.2, RUG, 0)
    rect(-0.3, 0.0, 0.2, 0.64, RUG, 1)
    # the group: three cats in a round badge, the orange one in front under a cream puff (the group's picture)
    G = 1.42
    b.cyl((-out * G * PIC, out * (SIGN_T - 0.0075), SIGN_ZC), 0.9 * PIC, 0.075, GOLD, segments=20, bevel=False,
          rot=_UP)
    b.cyl((-out * G * PIC, out * (SIGN_T + 0.005), SIGN_ZC), 0.81 * PIC, 0.09, "spa_sky", segments=20, bevel=False,
          rot=_UP)
    for s, sw, eye in ((-1, "coat_smudge", "fur_ink"), (1, "coat_inky", "eye_gold")):  # the two behind
        u, v = G + s * 0.36, 0.12
        rect(u, v, 0.5, 0.4, sw, 1)
        ears(u, v + 0.2, 0.25, 0.2, 0.2, sw, 1)
        for e in (1, -1):
            rect(u + e * 0.11, v + 0.03, 0.08, 0.11, eye, 2)
    u, v = G, -0.24
    rect(u, v, 0.68, 0.52, "coat_muffin", 3)
    ears(u, v + 0.26, 0.34, 0.24, 0.22, "coat_muffin", 3)
    rect(u, v - 0.13, 0.3, 0.18, "fur_white", 4)
    for e in (1, -1):
        rect(u + e * 0.17, v + 0.06, 0.09, 0.13, "fur_ink", 4)
    rect(u, v + 0.3, 0.36, 0.1, "fur_croissant", 4)                                   # the puff: pastry and cream
    rect(u, v + 0.41, 0.3, 0.12, CREAM, 4)
    rect(u, v + 0.52, 0.16, 0.1, CREAM, 4)


def _sign(b, g):
    """The board in its gold frame, the picture on both faces and the marquee bulbs; the star's stem."""
    hw = SIGN_W / 2
    _span(b, (-hw, -SIGN_T, SIGN_Z0), (hw, SIGN_T, SIGN_Z1), CREAM)
    for z in (SIGN_Z0, SIGN_Z1):                                                     # the frame's rails
        _span(b, (-hw - 0.14, -FRAME, z - 0.07), (hw + 0.14, FRAME, z + 0.07), GOLD)
    for sx in (1, -1):                                                               # and its stiles
        _span(b, (sx * hw - 0.07, -FRAME + 0.01, SIGN_Z0 + 0.07), (sx * hw + 0.07, FRAME - 0.01, SIGN_Z1 - 0.07), GOLD)
    for out in (-1, 1):
        _picture(b, out)
        n = 13
        for k in range(n):                                                           # bulbs along both rails
            x = (-hw + 0.25) + (SIGN_W - 0.5) * k / (n - 1)
            for j, z in enumerate((SIGN_Z0, SIGN_Z1)):
                g.box((x, out * (FRAME + 0.06), z), (0.2, 0.18, 0.2), BULBS[(k + j) % len(BULBS)], bevel=False)
        for sx in (1, -1):                                                           # and two on each stile
            for j, z in enumerate((SIGN_ZC - 0.45, SIGN_ZC + 0.45)):
                g.box((sx * hw, out * (FRAME + 0.05), z), (0.2, 0.18, 0.2), BULBS[(j + (sx > 0)) % len(BULBS)],
                      bevel=False)
    b.box_base((0, 0, SIGN_Z1 + 0.07), (0.5, 0.36, 0.16), GOLD, bevel=False)          # the stem's foot
    b.box_base((0, 0, SIGN_Z1 + 0.23), (0.2, 0.2, STAR_Z - SIGN_Z1 - 0.23), GOLD, bevel=False)


def _diamond(g, c, r, swatch):
    """A lit sparkle: two flat diamonds crossed, one facing the front and one the side."""
    x, y, z = c
    g.box((x, y, z), (r, 0.1, r), swatch, bevel=False, rot=Matrix.Rotation(math.radians(45), 3, "Y"))
    g.box((x, y, z), (0.1, r * 0.99, r * 0.99), swatch, bevel=False, rot=Matrix.Rotation(math.radians(45), 3, "X"))


def _sparkles(b, g):
    """Gold cords hung from the beam beside the pet, a lit sparkle on each, and one on each end of the beam."""
    for i, (x, drop, side) in enumerate(HANGS):
        y = side * 0.24
        _span(b, (x - 0.03, y - 0.03, POST_TOP - drop), (x + 0.03, y + 0.03, POST_TOP + 0.02), GOLD)
        _diamond(g, (x, y, POST_TOP - drop - 0.12), 0.36 if drop > 1 else 0.3, ("sparkle", "neon_pink")[i % 2])
    w = POST_X + POST_W / 2 + 0.2
    for sx in (1, -1):
        _diamond(g, (sx * (w - 0.3), 0, SIGN_Z0 + 0.24 + 0.2), 0.36, "sparkle")


def _star(mat):
    """The turning star, drawn about its middle: two gold stars crossed, a pale heart in each."""
    s = Builder()
    for turn in (0.0, 90.0):
        rot = Matrix.Rotation(math.radians(turn), 3, "Z") @ Matrix.Rotation(math.pi / 2, 3, "X")
        s.star((0, 0, 0), STAR_R, 0.42, 0.3 - turn * 0.0002, "gold_light", rot=rot)
        s.star((0, 0, 0), 0.46, 0.2, 0.42 - turn * 0.0002, "sparkle", rot=rot)
    return _tris(s.finalize(NAME + "_Star_Glow", mat, bevel=0, location=(0, 0, STAR_Z)))


def _barrier(mat):
    """The collision box: a hair inside the drawn shapes, so a foot rests on what the eye sees."""
    c = Builder()
    c.cyl_base((0, 0, 0.01), DAIS_R - 0.03, FLOOR - 0.02, CREAM, segments=28, bevel=False)
    c.cyl_base((0, 0, FLOOR - 0.01), TIER_R - 0.03, TIER - FLOOR, CREAM, segments=24, bevel=False)
    h = BOX / 2 + 0.12
    _span(c, (-h, -h, TIER - 0.01), (h, h, POST_TOP - 0.02), CREAM)                  # the plinth and the pet's seat
    for sx in (1, -1):
        x = sx * POST_X
        _span(c, (x - 0.26, -0.26, FLOOR - 0.01), (x + 0.26, 0.26, POST_TOP - 0.02), CREAM)
    w = POST_X + POST_W / 2 + 0.18
    _span(c, (-w, -0.4, POST_TOP - 0.02), (w, 0.4, SIGN_Z0 - 0.02), CREAM)
    _span(c, (-SIGN_W / 2 - 0.05, -SIGN_T - 0.015, SIGN_Z0 - 0.02), (SIGN_W / 2 + 0.05, SIGN_T + 0.015, SIGN_Z1 + 0.05), CREAM)
    return _tris(c.finalize(NAME + "_Barrier", mat, bevel=0))


def build_cat(mat):
    """The free pet on the cushion: the gift pet's coat and present pieces on the sitting body."""
    spec = dict(pets.ALL[PET], scale=CAT_SCALE)
    cat = cats.build_cat(pets.key(PET), mat, spec=spec, base=NAME + "_Cat", body="sit")
    for ob in cat:
        ob.location = ob.location + Vector((0, 0, SEAT))
    return cat


def build_stand(mat):
    b, g, k = Builder(), Builder(), Builder()
    _dais(b, g)
    _plinth(b)
    _presents(b)
    _stanchions(b)
    _posts(b)
    _sign(b, g)
    _sparkles(b, k)
    out = [_tris(b.finalize(NAME, mat, bevel=0)), g.finalize(NAME + "_Bulbs_Glow", mat, bevel=0),
           k.finalize(NAME + "_Sparkles_Glow", mat, bevel=0), _star(mat), _barrier(mat)]
    return out + build_cat(mat)


def head_top():
    """The top of the pet's head piece, in the stand's frame."""
    spec = dict(pets.ALL[PET], scale=CAT_SCALE)
    k = cats.scale_of(spec, "sit")
    return SEAT + cats.joints(spec, "sit")["Head"][2] + cats.dims(spec, "sit")["head"]["top"] * k


def rbx_extras():
    return {"attachments": [(NAME, "CatSeat", Matrix.Translation((0.0, 0.0, SEAT))),
                            (NAME, "PromptAnchor", Matrix.Translation((0.0, -DAIS_R + 0.6, 3.0))),
                            (NAME, "BangAnchor", Matrix.Translation((0.0, 0.0, STAR_Z + STAR_R + 1.8))),
                            (NAME, "Sparkle", Matrix.Translation((0.0, 0.0, head_top() + 0.6)))],
            "attributes": {"CatScale": {"Float64": CAT_SCALE}, "SeatHeight": {"Float64": round(SEAT, 3)},
                           "Pet": PET},
            "nest": {"_Prop": "_Head"},
            "part_attributes": {"_Prop": {"Follows": "Head"}, "_Prop2": {"Follows": "Body"}},
            "model_attributes": {"_Star_Glow": {"Spin": True, "SpinSeconds": {"Float64": SPIN_SECONDS}},
                                 "_Bulbs_Glow": {"Twinkle": True}, "_Sparkles_Glow": {"Twinkle": True}}}


ASSETS = {NAME: (build_stand, 9000)}
EXTRAS = {NAME: rbx_extras}
