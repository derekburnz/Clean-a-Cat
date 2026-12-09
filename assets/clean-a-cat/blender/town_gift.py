"""The Christmas town gift (issue 2561, for the game's town gifts 2560): `CleanACat_Prop_TownGift`.

Derek, 2026-12-09: little gifts that appear around the map during the Christmas event, picked up for a random reward.
So the gift must read as a present from across the town: a white box with a pink ribbon cross and a big pink bow,
the event's white and pink look (no purple). Plain blocks for the box and the ribbon, four squashed loops and a knot
for the bow, so it reads from every side. About 2.2 studs wide and 2.6 tall with the bow.

    CleanACat_Prop_TownGift     one Model; its biggest part (the box body) is named `Box` and is the PrimaryPart.
                                Pivot at the floor in the middle of the box, front to -Y here (-Z in Roblox).

TownGiftService clones it, anchors every part and turns collisions and queries off, so nothing here needs to be
walk-through. The ribbon layers keep 0.03 or more between parallel faces, so nothing flickers at a distance.
"""
import math

from mathutils import Matrix

import rbx_export
from common import Builder
from stations import _tris

NAME = "CleanACat_Prop_TownGift"
BUDGET = 1000                        # the issue: under 1,000 triangles
BOX, RIBBON, KNOT = "milk", "bow_pink", "neon_pink"
W, H = 2.0, 1.5                      # the box body
LID_W, LID_Z, LID_H = 2.24, 1.42, 0.42
LID_TOP = LID_Z + LID_H              # 1.84
RIBBON_TOP = 1.92                    # the top of the higher lid band; the bow sits on it

rbx_export.RENAME_BIGGEST[NAME] = "Box"     # the game's PrimaryPart (the issue names it Box)


def build_town_gift(mat):
    b = Builder()
    b.box_base((0, 0, 0), (W, W, H), BOX)                                               # the box
    # the ribbon on the body: front to back and side to side, tops 0.04 apart and under the lid
    b.box_base((0, 0, 0.02), (0.44, W + 0.06, 1.28), RIBBON, bevel=False)
    b.box_base((0, 0, 0.03), (W + 0.08, 0.40, 1.23), RIBBON, bevel=False)
    b.box_base((0, 0, LID_Z), (LID_W, LID_W, LID_H), BOX)                               # the lid
    # the ribbon on the lid, a little wider than the body's, each band's top and bottom in its own plane
    b.box_base((0, 0, 1.36), (0.48, LID_W + 0.06, 0.52), RIBBON, bevel=False)           # top 1.88
    b.box_base((0, 0, 1.39), (LID_W + 0.08, 0.44, RIBBON_TOP - 1.39), RIBBON, bevel=False)
    # the bow: two big loops side to side, two smaller front to back, all rising out of the knot
    for sx in (-1, 1):
        lean = Matrix.Rotation(math.radians(-28 * sx), 3, "Y")
        b.sphere((sx * 0.46, 0, 2.22), 0.44, RIBBON, segments=12, rings=6, scale=(1.0, 0.45, 0.68), rot=lean)
    for sy in (-1, 1):
        lean = Matrix.Rotation(math.radians(28 * sy), 3, "X")
        b.sphere((0, sy * 0.42, 2.15), 0.38, RIBBON, segments=12, rings=6, scale=(0.45, 1.0, 0.68), rot=lean)
    b.box_base((0, 0, 1.8), (0.38, 0.38, 0.42), KNOT)                                  # the knot
    return [_tris(b.finalize(NAME, mat))]


ASSETS = {NAME: (build_town_gift, BUDGET)}
EXTRAS = {}
