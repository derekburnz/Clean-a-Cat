"""The Expedition Desk (issues 3414 to 3417, switch hotelExpeditions): where a player sends pets out on expeditions.

  CleanACat_Prop_ExpeditionDesk  a low counter in sky and cream with a mint trim, a pennant pole at one end, a
                                 chart board on posts behind it (a bubblegum compass and a butter route), a little
                                 backpack and a lantern on top. Pivot at the middle of the foot on the floor, front
                                 -Y in Blender (-Z in Roblox). Attachments: `GuideSpot` behind the counter where the
                                 guide cat stands (line up the cat's pivot with it) and `PromptSpot` in front of it,
                                 where the walk-up prompt sits. Nothing here collides except the counter itself.
  CleanACat_Prop_ExplorerHat     a butter explorer hat: a wide round brim, a domed crown, a mint band and a bubblegum
                                 feather. Attachment `HatSlot` at its pivot, the middle of the brim: line it up with
                                 the guide cat's `HatSlot` (as the builder kitten's hard hat).

  CleanACat_Prop_ExpeditionDeskCheckIn   (issue 3573, switch expeditionDesk; Derek 2026-12-19: "this front desk
                                 area of the hotel room sucks rework design make a clear check in area with sign and
                                 maybe a semi circle outline like the other stations") the Expedition Desk rebuilt as
                                 a check-in station at full size (no scaling in game): a sky counter with a cream top
                                 and a pink paw on its front, a backpack and lantern on it, a map board and a compass
                                 on the wall behind, two posts holding a cream sign board with pennants under it (its
                                 `_SignFace` is where the game writes "Expeditions"), and on the floor in front a cream
                                 half-round mat edged by a glowing mint half ring (`_Glow`, Neon like the town stands'
                                 rings) with a pink paw in its middle. Pivot on the floor at the middle of its back,
                                 front -Y (Blender), -Z (Roblox). Attachments: `GuideSpot` on the counter's middle
                                 (the guide cat sits there), `PromptSpot` over the mat's middle, `BangAnchor` over the
                                 sign (the red "!"). Only the counter, posts and boards collide.

  CleanACat_Prop_ExpeditionGuide         (issue 3909, switch expeditionGuide; Derek 2026-12-22: "make the expiditions
                                 cat model look more like an adventurer cat") the cat who keeps the check-in, in full
                                 kit: the Marble cat standing up (cats.py body S, as every stand keeper), an explorer
                                 hat with its ears up through the brim, a khaki vest with a belt, a coral neckerchief,
                                 hiking boots, a big pack with a bedroll, a map and a rope on its back, one paw waving
                                 and the other holding a staff with a mountain pennant. Pivot between its feet, front
                                 -Y, at full size: it stands on the check-in's `GuideSpot`. The pieces stay jointed
                                 like any cat's (`_Head`, `_LegF1` the waving arm, `_LegF2` the staff's arm, `_Tail`):
                                 `_Hat` rides the head and `_Staff` its arm. Before, the game put a plain Marble cat
                                 there and looked for a `HatSlot` on it, which no wash cat has, so no hat ever showed.

All are blocks and short cylinders in the Bubble Pastel swatches, no textures, nothing uploaded, all Part-built.
The desk stays under 600 triangles and the hat under 200.
"""

import math

import bpy
from mathutils import Matrix, Vector

import cats
import common
import stand_cats
from common import Builder
from stations import _tris

DESK = "CleanACat_Prop_ExpeditionDesk"
CHECKIN = "CleanACat_Prop_ExpeditionDeskCheckIn"
HAT = "CleanACat_Prop_ExplorerHat"
GUIDE = "CleanACat_Prop_ExpeditionGuide"
_STAND = Matrix.Rotation(math.pi / 2, 3, "X")

W, D, H = 2.8, 1.0, 1.1          # the counter


def build_desk(mat):
    b = Builder()
    b.box_base((0, 0, 0), (W, D, H), "spa_sky")                                          # the counter
    b.box_base((0, 0, H - 0.04), (W + 0.16, D + 0.16, 0.12), "spa_cream")                # its top
    b.box((0, -D / 2 - 0.012, 0.18), (W - 0.1, 0.04, 0.16), "spa_mint", bevel=False)     # the mint kick trim
    b.box((0, -D / 2 - 0.012, H - 0.2), (W - 0.1, 0.04, 0.1), "spa_mint", bevel=False)   # and the trim under the top
    # the chart board on two posts behind the counter
    for sx in (1, -1):
        b.box_base((sx * 0.95, 0.32, 0.02), (0.12, 0.12, 2.28), "wood_light", bevel=False)
    b.box((0, 0.32, 1.85), (2.1, 0.1, 1.0), "spa_cream")                                 # the board
    b.box((0, 0.265, 1.85), (1.9, 0.04, 0.8), "pastel_butter", bevel=False)              # its chart
    b.cyl((-0.45, 0.24, 1.95), 0.26, 0.04, "spa_bubblegum", segments=10, bevel=False, rot=_STAND)   # the compass
    b.cyl((-0.45, 0.22, 1.95), 0.1, 0.04, "offwhite", segments=8, bevel=False, rot=_STAND)
    for i, (x, z) in enumerate(((0.0, 1.6), (0.35, 1.78), (0.7, 1.68), (1.0, 1.95))):   # the route's stops
        b.box((x, 0.235, z), (0.12, 0.04, 0.12), "spa_mint", bevel=False)
    # the pennant pole at the left end
    b.cyl_base((-W / 2 + 0.1, 0.0, H + 0.06), 0.05, 1.72, "wood_light", segments=6, bevel=False)
    b.wedge((-W / 2 + 0.35, 0.0, H + 1.65), (0.5, 0.04, 0.3), "spa_bubblegum", bevel=False)
    # a little backpack and a lantern on the counter
    b.box_base((0.7, -0.05, H + 0.06), (0.46, 0.3, 0.46), "pastel_butter")
    b.box((0.7, -0.22, H + 0.22), (0.3, 0.06, 0.2), "spa_mint", bevel=False)
    b.cyl_base((1.15, -0.05, H + 0.06), 0.13, 0.32, "metal", segments=6, bevel=False)
    b.cyl_base((1.15, -0.05, H + 0.36), 0.1, 0.12, "pastel_butter", segments=6, bevel=False)
    return [_tris(b.finalize(DESK, mat))]


def desk_rbx_extras():
    return {"attachments": [(DESK, "GuideSpot", Matrix.Translation((0.0, 0.55, H + 0.08))),
                            (DESK, "PromptSpot", Matrix.Translation((0.0, -1.2, 0.5)))]}


def build_hat(mat):
    b = Builder()
    b.cyl((0, 0, 0.02), 0.62, 0.05, "pastel_butter", segments=14, bevel=False)           # the brim
    b.cyl((0, 0, 0.22), 0.38, 0.4, "pastel_butter", segments=12, bevel=False, radius2=0.3)   # the crown
    b.cyl((0, 0, 0.1), 0.4, 0.09, "spa_mint", segments=12, bevel=False)                  # the band
    b.box((0.3, -0.18, 0.3), (0.06, 0.34, 0.2), "spa_bubblegum", bevel=False, rot=Matrix.Rotation(0.5, 3, "Y"))  # a feather
    return [_tris(b.finalize(HAT, mat))]


def hat_rbx_extras():
    return {"attachments": [(HAT, "HatSlot", Matrix.Identity(4))]}


# The check-in (issue 3573). Sizes in studs, built at full size.
CW, CD, CH = 5.6, 1.5, 2.6                 # the counter
CY = -1.4 - CD / 2                         # its middle: 1.4 in front of the back, room for the posts and board
FRONT = CY - CD / 2                        # its front face, where the mat's straight edge lies
MAT_R = 3.4                                # the half-round mat; the glowing rim is its outer RIM_W
RIM_W = 0.42
POST_X = 3.05                              # the sign posts' middles
SIGN_Z0, SIGN_Z1 = 6.0, 7.6                # the sign board
SEG = 14                                   # pieces of the half ring
RIM = "bow_mint"
_PI = math.pi


def _half_mat(b, d, g):
    """The cream half-round mat in front of the counter, its glowing rim and a paw in its middle."""
    chain = [(MAT_R * math.cos(_PI + _PI * k / SEG), FRONT + MAT_R * math.sin(_PI + _PI * k / SEG)) for k in
             range(SEG + 1)]
    d.fan((0, 0, 0.025), (0.0, FRONT), chain, 0.07, "spa_cream")                         # floor -0.01 to 0.06
    # the rim: one block per step along the arc, on the mat's edge; every other one a hair lower and narrower, so
    # the laps at the joints share no plane (a cord's trick)
    step = _PI * (MAT_R - RIM_W / 2) / SEG + 0.06
    for k in range(SEG):
        t = _PI + _PI * (k + 0.5) / SEG
        r = MAT_R - RIM_W / 2
        odd = k % 2
        g.box((r * math.cos(t), FRONT + r * math.sin(t), 0.095 - 0.004 * odd), (RIM_W - 0.02 * odd, step, 0.08),
              RIM, bevel=False, rot=Matrix.Rotation(t, 3, "Z"))
    # the paw in the mat's middle: a pad and three toes, flat on the mat
    py = FRONT - MAT_R * 0.45
    d.cyl_base((0, py, 0.055), 0.55, 0.04, "spa_bubblegum", segments=12, bevel=False, scale=(1.15, 0.9, 1))
    for dx, dy in ((-0.62, -0.55), (0.0, -0.78), (0.62, -0.55)):
        d.cyl_base((dx, py + dy, 0.055), 0.22, 0.04, "spa_bubblegum", segments=8, bevel=False)


def _counter(b, d):
    """The counter: a sky body on a mint kick, a cream top, a pink paw badge on its front; a backpack and a lantern."""
    b.box_base((0, CY, -0.01), (CW, CD, CH - 0.11), "spa_sky")
    b.box_base((0, CY - 0.05, CH - 0.12), (CW + 0.3, CD + 0.3, 0.2), "spa_cream")              # the top, overhanging
    d.box_base((0, FRONT - 0.03, -0.012), (CW - 0.04, 0.08, 0.36), "spa_mint", bevel=False)  # the kick
    d.box((0, FRONT - 0.03, CH - 0.38), (CW - 0.2, 0.08, 0.14), "spa_mint", bevel=False)    # a trim under the top
    stand = Matrix.Rotation(_PI / 2, 3, "X")
    d.cyl((0, FRONT - 0.04, 1.25), 0.62, 0.1, "offwhite", segments=14, bevel=False, rot=stand)   # the badge
    d.cyl((0, FRONT - 0.1, 1.17), 0.24, 0.04, "spa_bubblegum", segments=10, bevel=False, rot=stand)
    for dx, dz in ((-0.26, 0.24), (0.0, 0.33), (0.26, 0.24)):
        d.cyl((dx, FRONT - 0.1, 1.17 + dz), 0.09, 0.04, "spa_bubblegum", segments=8, bevel=False, rot=stand)
    top = CH + 0.08
    # a butter backpack with a mint flap and a lantern at the right end (the guide sits in the middle)
    d.box_base((1.75, CY + 0.1, top - 0.01), (0.8, 0.55, 0.8), "pastel_butter")
    d.box((1.75, CY + 0.1 - 0.29, top + 0.52), (0.6, 0.06, 0.36), "spa_mint", bevel=False)
    d.cyl_base((2.45, CY + 0.15, top - 0.01), 0.2, 0.06, "metal", segments=8, bevel=False)
    d.cyl_base((2.45, CY + 0.15, top + 0.045), 0.15, 0.4, "lamp_warm", segments=8, bevel=False)
    d.cyl_base((2.45, CY + 0.15, top + 0.44), 0.2, 0.08, "metal", segments=8, bevel=False)


def _back(b, d, f):
    """Two posts holding the sign board, pennants under it, a map board and a compass on the wall behind."""
    for sx in (-1, 1):
        b.box_base((sx * POST_X, -0.3, -0.01), (0.34, 0.34, SIGN_Z1 + 0.2), "wood_light", bevel=False)
        d.box_base((sx * POST_X, -0.3, SIGN_Z1 + 0.18), (0.46, 0.46, 0.14), "spa_mint", bevel=False)   # caps
    # the sign board: a cream board in a bubblegum frame, between the posts and 0.05 into each
    b.box(((0, -0.3, (SIGN_Z0 + SIGN_Z1) / 2)), (2 * POST_X - 0.24, 0.26, SIGN_Z1 - SIGN_Z0), "spa_bubblegum",
          bevel=False)
    f.box((0, -0.3 - 0.14, (SIGN_Z0 + SIGN_Z1) / 2), (2 * POST_X - 0.6, 0.04, SIGN_Z1 - SIGN_Z0 - 0.3), "spa_cream",
          bevel=False)
    # pennants hung from the board's foot, between the posts
    n = 7
    for k in range(n):
        x = -POST_X + 0.5 + (2 * POST_X - 1.0) * k / (n - 1)
        col = ("spa_mint", "pastel_butter", "spa_sky")[k % 3]
        d.wedge((x, -0.3, SIGN_Z0 - 0.26), (0.42, 0.06, 0.54), col, bevel=False,
                rot=Matrix.Rotation(_PI, 3, "Y") @ Matrix.Rotation(_PI / 2, 3, "Z"))
    # a compass on the back panel at the left and a map with a route at the right, clear of the guide in the middle
    b.box_base((0, -0.15, -0.01), (2 * POST_X - 0.3, 0.2, 5.41), "spa_mint", bevel=False)  # the back panel, into the posts
    d.box((1.75, -0.27, 4.2), (1.9, 0.06, 1.5), "pastel_butter", bevel=False)                      # the map
    for x, z in ((1.05, 3.8), (1.5, 4.15), (1.95, 3.95), (2.45, 4.55)):                              # its route
        d.box((x, -0.31, z), (0.18, 0.04, 0.18), "spa_bubblegum", bevel=False)
    stand = Matrix.Rotation(_PI / 2, 3, "X")
    d.cyl((-1.9, -0.28, 4.2), 0.62, 0.08, "offwhite", segments=14, bevel=False, rot=stand)          # the compass
    d.cyl((-1.9, -0.32, 4.2), 0.1, 0.04, "spa_bubblegum", segments=8, bevel=False, rot=stand)
    d.box((-1.9, -0.335, 4.47), (0.12, 0.03, 0.42), "spa_bubblegum", bevel=False)                   # its needle
    d.box((-1.9, -0.337, 3.93), (0.12, 0.034, 0.42), "spa_sky", bevel=False)


def build_checkin(mat):
    b, d, g, f = Builder(), Builder(), Builder(), Builder()
    _counter(b, d)
    _back(b, d, f)
    _half_mat(b, d, g)
    return [_tris(b.finalize(CHECKIN, mat)), _tris(d.finalize(CHECKIN + "_Decor", mat)),
            _tris(f.finalize(CHECKIN + "_SignFace", mat)), _tris(g.finalize(CHECKIN + "_Glow", mat))]


def checkin_rbx_extras():
    return {"attachments": [(CHECKIN, "GuideSpot", Matrix.Translation((-0.2, CY + 0.15, CH + 0.08))),
                            (CHECKIN, "PromptSpot", Matrix.Translation((0.0, FRONT - MAT_R / 2, 1.5))),
                            (CHECKIN, "BangAnchor", Matrix.Translation((0.0, -0.3, SIGN_Z1 + 0.9)))],
            "attributes": {"FullSize": {"Bool": True}, "MatRadius": {"Float64": MAT_R}}}


# The guide (issue 3909). Its kit is drawn in the cat's own unscaled frame (the feet at z 0) and grows with it.
VEST, LEATHER, BOOT = "treat_tan", "fur_acorn", "fur_brown"
SCARF, FELT, CANVAS = "neon_pink", "fur_sand", "sign_teal"
GUIDE_CAT = dict(cats.ROSTER["Marble"], smock=(VEST, LEATHER), socks=BOOT, cuff="spa_cream", eye_k=1.08, ear_k=1.25,
                 ear_tufts=False, scale=1.4)
EAR_OUT, EAR_UP = 0.2, 0.07                             # how far each ear moves out, and up, so it stands clear of the hat
STAFF_ARM, STAFF_FWD = 62.0, 14.0          # the staff's arm: degrees out from hanging down, and to the front
STAFF_H = 2.2                              # the staff's length, a head over the hat
HAT_TIP = -7.0                             # degrees the hat sits back, so its brim never hides the eyes
_UP3 = Matrix.Rotation(math.pi / 2, 3, "X")          # stands a flat shape up, its face to the front
_SIDE3 = Matrix.Rotation(math.pi / 2, 3, "Y")        # lays a cylinder across


def _ry3(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Y")


def _guide_kit(b):
    """What it wears on its chest: the belt, the pack's straps and the neckerchief, each its own depth."""
    b.box((0, -0.06, 0.47), (0.84, 0.7, 0.09), BOOT, bevel=False)                       # the belt, front at -0.41
    b.box((0, -0.42, 0.47), (0.15, 0.06, 0.13), "gold_mid", bevel=False)                # its buckle
    for sx in (1, -1):
        b.box((sx * 0.265, -0.355, 0.75), (0.1, 0.07, 0.62), LEATHER, bevel=False)      # the straps, front at -0.39
        b.box((sx * 0.265, -0.05, 1.09), (0.11, 0.66, 0.08), LEATHER, bevel=False)      # and over the shoulders
    b.box((0, -0.06, 0.93), (0.8, 0.72, 0.1), SCARF, bevel=False)                       # the scarf round the neck
    b.fan((0, -0.41, 0), (0.0, 0.6), [(0.3, 0.94), (-0.3, 0.94)], 0.09, SCARF, rot=_UP3)   # its point down the chest
    b.box((0, -0.45, 0.87), (0.13, 0.09, 0.11), "bowl_red", bevel=False)                # the knot
    b.cyl((0.42, 0.02, 0.6), 0.15, 0.12, "spa_sky", segments=10, bevel=False, rot=_SIDE3)   # a canteen on the hip
    b.cyl((0.42, 0.02, 0.6), 0.08, 0.17, "offwhite", segments=8, bevel=False, rot=_SIDE3)
    b.box((0.42, 0.02, 0.77), (0.07, 0.08, 0.07), "metal", bevel=False)                 # its cap


def _guide_pack(b):
    """The pack: teal canvas with a leather flap and pocket, a bedroll across its top that shows past both sides of
    the head, a rolled map standing out of one side and a coil of rope on the other. It stays over the tail."""
    b.box((0, 0.4, 0.84), (0.76, 0.36, 0.44), CANVAS)
    b.box((0, 0.41, 1.07), (0.8, 0.4, 0.08), LEATHER, bevel=False)                     # the flap
    b.box((0, 0.605, 0.98), (0.62, 0.05, 0.2), LEATHER, bevel=False)
    b.box((0, 0.65, 0.9), (0.11, 0.05, 0.11), "gold_mid", bevel=False)                 # its buckle
    b.box((0, 0.6, 0.735), (0.46, 0.1, 0.17), LEATHER, bevel=False)                    # the pocket under it
    b.cyl((0, 0.42, 1.22), 0.14, 1.4, "spa_bubblegum", segments=12, bevel=False, rot=_SIDE3)   # the bedroll
    b.cyl((0, 0.42, 1.22), 0.08, 1.45, "spa_cream", segments=10, bevel=False, rot=_SIDE3)
    for sx in (1, -1):
        b.box((sx * 0.27, 0.42, 1.2), (0.07, 0.32, 0.32), BOOT, bevel=False)            # its ties
    lean = _ry3(20)                                                                     # the map, tipped outward
    at = Vector((0.44, 0.34, 0.8))
    b.cyl(tuple(at + lean @ Vector((0, 0, 0.36))), 0.075, 0.95, "spa_cream", segments=10, bevel=False, rot=lean)
    b.cyl(tuple(at + lean @ Vector((0, 0, 0.6))), 0.095, 0.09, SCARF, segments=10, bevel=False, rot=lean)
    b.ring((-0.41, 0.42, 0.84), 0.19, 0.075, 0.1, "wood_light", segments=8, bevel=False, rot=_SIDE3)   # the rope


def _guide_hat(b):
    """The explorer hat on the head's top (its origin): a wide round felt brim, a blocky crown with a crease along
    its top, a leather band and a gold compass star on the front. The ears stand up through the brim beside it."""
    R = Matrix.Rotation(math.radians(HAT_TIP), 3, "X")

    def at(x, y, z):
        return tuple(R @ Vector((x, y, z)))

    b.cyl(at(0, 0, 0.025), 0.75, 0.1, FELT, segments=16, bevel=False, rot=R)            # the brim
    b.box(at(0, 0, 0.22), (0.7, 0.64, 0.34), FELT, bevel=False, rot=R)                  # the crown
    for sx in (1, -1):                                                                  # its top, creased in the middle
        b.box(at(sx * 0.16, 0.0, 0.41), (0.28, 0.54, 0.14), FELT, bevel=False, rot=R)
    b.box(at(0, 0, 0.125), (0.76, 0.7, 0.12), BOOT, bevel=False, rot=R)                 # the band
    b.box(at(0, -0.36, 0.15), (0.17, 0.08, 0.17), "gold_mid", bevel=False, rot=R @ _ry3(45))    # the compass star
    b.box(at(0, -0.39, 0.15), (0.08, 0.09, 0.08), "spa_cream", bevel=False, rot=R @ _ry3(45))


def _guide_staff(b, x, y):
    """The staff through its paw at (x, y), and a coral pennant with two snowy peaks flying outward (no paw: on
    expeditions a paw means how hard the trip is, issue 3719)."""
    b.box_base((x, y, 0), (0.08, 0.08, STAFF_H), LEATHER, bevel=False)
    b.box((x, y, STAFF_H), (0.13, 0.13, 0.13), "gold_mid", bevel=False, rot=_ry3(45))
    z1, z0 = STAFF_H - 0.1, STAFF_H - 0.64
    zm = (z0 + z1) / 2
    b.fan((0, y, 0), (x - 0.84, zm), [(x, z1), (x, z0)], 0.05, SCARF, rot=_UP3)
    for px, half, z, h, t in ((x - 0.2, 0.15, zm - 0.12, 0.27, 0.09), (x - 0.37, 0.1, zm - 0.105, 0.16, 0.11)):
        b.fan((0, y, 0), (px, z + h), [(px + half, z), (px - half, z)], t, "spa_cream", rot=_UP3)


def build_guide(mat):
    spec = GUIDE_CAT
    k = cats.scale_of(spec, "work")
    objs = cats.build_cat(GUIDE.replace("CleanACat_", ""), mat, spec=spec, base=GUIDE, body="work", held=False)
    bpy.context.view_layer.update()
    wave = Matrix.Rotation(math.radians(-stand_cats.WAVE), 4, "Y") @ \
        Matrix.Rotation(math.radians(-stand_cats.WAVE_FWD), 4, "X")
    hold = Matrix.Rotation(math.radians(STAFF_ARM), 4, "Y") @ Matrix.Rotation(math.radians(-STAFF_FWD), 4, "X")
    for o in objs:
        if o.name == GUIDE + "_LegF1":                    # the turn goes in the mesh, about the shoulder
            stand_cats._turn_mesh(o, wave)
        elif o.name == GUIDE + "_LegF2":
            stand_cats._turn_mesh(o, hold)
        elif o.name in (GUIDE + "_EarL", GUIDE + "_EarR"):
            o.location.x += (1 if o.name.endswith("L") else -1) * EAR_OUT * k
            o.location.z += EAR_UP * k
    d = cats.dims(spec, "work")
    sx, sy, sz = cats.S_SHOULDER
    paw = Vector((-sx, sy, sz)) + hold.to_3x3() @ Vector((0.0, -0.01, cats.S_PAW_Z))
    top = Vector(d["neck"]) + Vector((0.0, d["head"]["c"][1], d["head"]["top"]))
    out = []
    for suffix, draw, at in (("_Kit", _guide_kit, None), ("_Pack", _guide_pack, None), ("_Hat", _guide_hat, top),
                             ("_Staff", lambda b: _guide_staff(b, paw.x, paw.y), None)):
        b = Builder()
        draw(b)
        ob = b.finalize(GUIDE + suffix, mat, bevel=0 if suffix != "_Pack" else 0.03)
        common.scale_mesh(ob, k)
        if at is not None:
            ob.location = at * k
        out.append(_tris(ob))
    bpy.context.view_layer.update()
    return objs + out


def guide_rbx_extras():
    return {"nest": {"_Hat": "_Head", "_Staff": "_LegF2"},
            "attributes": {"Scale": {"Float64": float(GUIDE_CAT["scale"])}, "Role": "ExpeditionGuide"}}


ASSETS = {DESK: (build_desk, 800), HAT: (build_hat, 300), CHECKIN: (build_checkin, 2400), GUIDE: (build_guide, 3000)}
EXTRAS = {DESK: desk_rbx_extras, HAT: hat_rbx_extras, CHECKIN: checkin_rbx_extras, GUIDE: guide_rbx_extras}
