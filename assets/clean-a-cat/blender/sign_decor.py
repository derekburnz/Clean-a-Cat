"""Spa name sign decor (issue 2580): the trims a player's cosmetics and Spa Sign upgrades put on their own gate name
sign on the town ring. Derek, 2026-12-09: "maybe remove it from sign for now and make custometics or upgrades change
player sign". Spec: docs/design/clean-a-cat/features/sign-decor.md.

Every model is built in the sign's own frame: the origin is the middle of the sign's cream face (the part Screen of
town.py's `_Gate<k>_Screen`), its front (-y here, -Z in Roblox) toward the circle, so the game puts a trim on with
`decor:PivotTo(screen.CFrame)` (client Controllers/SpaSignController). The numbers below are town._gate_sign's, read
back in that frame: the board's front is 0.01 behind the face, the little roof's top 1.51 over its middle, the posts
3.3 to each side and the forecourt 4.65 under it. All blocks (a Block is 12 triangles in Roblox), as the winter kit.

  CleanACat_Decor_SignWreath    Winter Bells look Wreath: a wreath standing on the sign's roof, its bow on top
  CleanACat_Decor_SignLights    Winter Bells look String lights: a cord of bulbs hung from post to post under the board
  CleanACat_Decor_SignIcicles   Winter Bells look Snowy roof: icicles under the board's bottom edge
  CleanACat_Decor_SignPine      Winter Bells look Lit tree: a little lit pine beside the left post
  CleanACat_Decor_SignFlowers   Spa Sign upgrade, any tier: a planter of pastel flowers in front of the sign
  CleanACat_Decor_SignNeon      Spa Sign upgrade, Neon tier: a pink neon tube round the face
  CleanACat_Decor_SignGold      Spa Sign upgrade, Gold tier: a gold frame round the face with gold corner studs

Each glowing piece is in a `_Glow` object (Neon in Roblox; `Twinkle` on the winter ones' so Effects twinkles them).
`CleanACat_Decor_SignStand` is not an asset: it is the gate sign itself in this frame, the support the gates put in
the scene, so a trim's checks see what holds it.
"""

import math

import gates
import town
import winter_kit
from common import Builder
from stations import _tris
from town_kit import Frame

PREFIX = "CleanACat_Decor_Sign"
W, H = town.GATE_SCREEN                   # 5.5 by 1.9, the face
BOARD_FRONT = 0.01                        # the board's front face, behind the face's middle
BOARD_MID = 0.21                          # the board's middle (0.4 deep)
BOARD_HALF = (W + 0.7) / 2, H / 2 + 0.3   # 3.1 across, 1.25 up and down
ROOF_TOP = H / 2 + 0.56 - 0.3 + 0.3       # 1.51
POST_X = W / 2 + 0.55                     # 3.3
POST_FRONT = BOARD_MID - 0.25             # -0.04
GROUND = -(town.GATE_Z + 0.3 + H / 2)     # -4.65, the forecourt

SNOW = winter_kit.SNOW
PETALS = ("spa_bubblegum", "pastel_lilac", "spa_sky", "bow_pink", "spa_mint", "sparkle", "spa_bubblegum")


def stand(mat):
    """The gate sign in this frame (town._gate_sign): feet, posts, board, roof and face. Support only."""
    b = Builder()
    for sx in (1, -1):
        b.box_base((sx * POST_X, BOARD_MID, GROUND - 0.05), (0.9, 0.9, 0.4), "spa_cream", bevel=False)
        b.box_base((sx * POST_X, BOARD_MID, GROUND + 0.3), (0.5, 0.5, town.GATE_Z + H + 0.75 - 0.3), "caramel_wood",
                   bevel=False)
    b.box_base((0, BOARD_MID, -BOARD_HALF[1]), (W + 0.7, 0.4, H + 0.6), "caramel_wood", bevel=False)
    b.box_base((0, BOARD_MID, ROOF_TOP - 0.3), (W + 2.1, 1.0, 0.3), "wood_light", bevel=False)
    b.box((0, 0, 0), (W, 0.04, H), "offwhite", bevel=False)
    return [b.finalize(PREFIX + "Stand", mat, bevel=0)]


def _pair(b, g, mat, name):
    out = [_tris(b.finalize(PREFIX + name, mat, bevel=0))]
    if g is not None:
        out.append(_tris(g.finalize(PREFIX + name + "_Glow", mat, bevel=0)))
    return out


# -- the Winter Bells looks -----------------------------------------------------------------------------------------
def build_wreath(mat):
    """The wreath issue 2534 sat on every sign, now one player's look: its two low blocks sunk 0.03 into the roof's
    top, a bow on its top, no tails (they hung into the roof). With the winter town on it stands in the roof's snow."""
    b, g = Builder(), Builder()
    f = Frame(0, BOARD_MID, 0)
    r, t = 0.72, 0.34
    a = math.radians(67.5)                                                 # the low blocks' angle off the upright
    seg = 2 * r * math.tan(math.pi / 8) + t * 0.42
    low = r * math.sin(a) + (t / 2) * math.sin(a) + (seg / 2) * math.cos(a)   # middle to a low block's lowest corner
    zc = ROOF_TOP - 0.03 + low
    winter_kit.wreath(b, g, f, (0, 0, zc), r=r, t=t, berries=True, bowed=False)
    winter_kit.bow(b, f, (0, -0.21, zc + r), k=r / 0.8, tails=False)
    f.box(g, (0, -0.15 - 0.24 * r / 0.8, zc + r), (0.1, 0.06, 0.1), "gold_light")
    return _pair(b, g, mat, "Wreath")


def build_lights(mat):
    """A cord of bulbs from the front of one post to the other, under the board and clear of the icicles."""
    b, g = Builder(), Builder()
    z = -BOARD_HALF[1] - 0.7
    y = POST_FRONT - 0.03                                                  # the cord's back 0.015 into each post
    winter_kit.swag(b, g, (-POST_X, y, z), (POST_X, y, z), 0.45, 8, k0=1)
    return _pair(b, g, mat, "Lights")


def build_icicles(mat):
    """Icicles hung under the board's bottom edge, each sunk 0.03 into it, long and short in turn."""
    b = Builder()
    n = 11
    for i in range(n):
        x = -2.85 + 5.7 * i / (n - 1)
        long = (0.3, 0.55, 0.4, 0.62, 0.34)[i % 5]
        s = 0.17 - 0.01 * (i % 2)
        top = -BOARD_HALF[1] + 0.03
        b.box((x, BOARD_MID + 0.02 * (i % 3 - 1), top - long / 2), (s, s, long), SNOW, bevel=False,
              rot=None)
        b.box((x, BOARD_MID + 0.02 * (i % 3 - 1), top - long - 0.07), (s * 0.55, s * 0.55, 0.16), "pastel_sky",
              bevel=False)                                                  # the tip, a little bluer
    return _pair(b, None, mat, "Icicles")


def build_pine(mat):
    """A little lit pine on the forecourt left of the sign (the viewer's left), clear of the post's foot and the
    winter town's snow round it."""
    b, g = Builder(), Builder()
    winter_kit.pine(b, g, -(POST_X + 2.0), BOARD_MID, GROUND, h=2.8, turn=0.0, k0=2)
    return _pair(b, g, mat, "Pine")


# -- the Spa Sign upgrades ------------------------------------------------------------------------------------------
def build_flowers(mat):
    """A wooden planter of pastel flowers on the forecourt in front of the sign, between the posts' feet."""
    b = Builder()
    y0 = POST_FRONT - 0.75                                                 # the planter's middle, in front of the posts
    b.box_base((0, y0, GROUND - 0.01), (4.4, 0.7, 0.55), "wood_light", bevel=False)
    b.box_base((0, y0 - 0.02, GROUND + 0.3), (4.5, 0.76, 0.12), "spa_mint", bevel=False)   # the rim band
    b.box_base((0, y0, GROUND + 0.5), (4.2, 0.52, 0.1), "fur_hazel", bevel=False)          # the soil
    for i in range(7):
        x = -1.8 + 0.6 * i
        dy = 0.08 * ((i % 3) - 1)
        tall = 0.45 + 0.12 * (i % 2)
        b.box_base((x, y0 + dy, GROUND + 0.55), (0.07, 0.07, tall), "fur_emerald", bevel=False)
        b.box((x + 0.1, y0 + dy - 0.01, GROUND + 0.55 + tall * 0.45), (0.16, 0.04, 0.08), "leaf_dark", bevel=False,
              rot=_turn(30.0))                                             # a leaf
        b.box((x, y0 + dy, GROUND + 0.55 + tall), (0.24, 0.24, 0.24), PETALS[i], bevel=False, rot=_turn(45.0))
        b.box((x, y0 + dy - 0.13, GROUND + 0.55 + tall), (0.09, 0.04, 0.09), "gold_light", bevel=False)
    return _pair(b, None, mat, "Flowers")


def _turn(deg, axis="Y"):
    from mathutils import Matrix
    return Matrix.Rotation(math.radians(deg), 3, axis)


def _frame(b, sw, t, studs=None):
    """Four bars on the board's margin round the face, their backs 0.01 into the board. The side bars run a little
    past the top and bottom ones and stand a hair deeper, so no two bars share a face's plane."""
    x = W / 2 + (BOARD_HALF[0] - W / 2) / 2                                # 2.925, the margin's middle
    z = H / 2 + (BOARD_HALF[1] - H / 2) / 2                                # 1.1
    for sz in (1, -1):
        b.box((0, BOARD_FRONT + 0.01 - t / 2, sz * z), (2 * x - t * 0.6, t, t), sw, bevel=False)
    for sx in (1, -1):
        b.box((sx * x, BOARD_FRONT + 0.01 - t / 2 - 0.01, 0), (t, t + 0.02, 2 * z + t + 0.04), sw, bevel=False)
    if studs:
        for sx in (1, -1):
            for sz in (1, -1):
                b.box((sx * x, BOARD_FRONT + 0.01 - t - 0.06, sz * z), (0.26, 0.14, 0.26), studs, bevel=False,
                      rot=_turn(45.0))


def build_neon(mat):
    """The neon tube in `_Glow`, held on by four cream clips across it, each clip's back 0.01 into the board."""
    b, g = Builder(), Builder()
    _frame(g, "neon_pink", 0.12)
    x = W / 2 + (BOARD_HALF[0] - W / 2) / 2
    z = H / 2 + (BOARD_HALF[1] - H / 2) / 2
    for c, size in (((0, z), (0.09, 0.2, 0.2)), ((0, -z), (0.09, 0.2, 0.2)), ((x, 0), (0.2, 0.2, 0.09)),
                    ((-x, 0), (0.2, 0.2, 0.09))):
        b.box((c[0], BOARD_FRONT + 0.01 - 0.1 + 0.003, c[1]), size, "spa_cream", bevel=False)
    return _pair(b, g, mat, "Neon")


def build_gold(mat):
    b = Builder()
    _frame(b, "gold_mid", 0.14, studs="gold_light")
    return _pair(b, None, mat, "Gold")


def rbx_extras(name):
    def make():
        attrs = {"SignDecor": name}
        if name in WINTER:
            attrs["Event"] = "Christmas"
        return {"attributes": attrs, "model_attributes": {"_Glow": {"Twinkle": True}} if name in WINTER else {}}
    return make


WINTER = ("Wreath", "Lights", "Icicles", "Pine")
BUILDERS = {"Wreath": build_wreath, "Lights": build_lights, "Icicles": build_icicles, "Pine": build_pine,
            "Flowers": build_flowers, "Neon": build_neon, "Gold": build_gold}
ASSETS = {PREFIX + n: (fn, 2400) for n, fn in BUILDERS.items()}
EXTRAS = {PREFIX + n: rbx_extras(n) for n in BUILDERS}
for _n in BUILDERS:
    gates.SUPPORTS[PREFIX + _n] = stand
