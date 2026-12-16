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

Both are blocks and short cylinders in the Bubble Pastel swatches, no textures, nothing uploaded, all Part-built.
The desk stays under 600 triangles and the hat under 200.
"""

import math

from mathutils import Matrix

from common import Builder
from stations import _tris

DESK = "CleanACat_Prop_ExpeditionDesk"
HAT = "CleanACat_Prop_ExplorerHat"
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


ASSETS = {DESK: (build_desk, 800), HAT: (build_hat, 300)}
EXTRAS = {DESK: desk_rbx_extras, HAT: hat_rbx_extras}
