"""The four expedition theme pictures (issue 3622, switch expeditionBoard). Pictures only, never exported.

    blender python: ui_renders.py <raw folder> --only shop_Expedition_

Derek, 2026-12-19: "expeditions menu system needs a rework". The board's cards showed stand-in shop icons (a garden
build, a fish tank, a house, a sparkle). Each card now shows where the pets go, with a cat in the explorer hat from
the Expedition Desk (expedition.build_hat) so a child reads "a trip" from the picture alone:

  shop_Expedition_Garden    Easy: a grass mound with a low picket fence, two flowers, a ladybug and a butterfly
  shop_Expedition_Fish      Medium: a fish market stall, a crate of three fish and a striped awning on two posts
  shop_Expedition_Rooftops  Hard: a white cat on a roof ridge under a big butter moon and three stars, a lit window
  shop_Expedition_Cloud     Extreme: a grass island floating on clouds, a stone underside and a little pine tree

Image gate (library/areas/review-qa/image-gate.md): no hands, no words, no money signs; no upright rounded stubs
(the flowers' stems are short square posts under a wide head of petals, the tree is a stack of cones on a square
trunk), no brown blobs (the island's underside is grey stone, the crate is a block). ui_compose.py trims each to
512 px and grows the ink outline all round; the game shows them on the theme's own card colour.
"""

import math

import bpy
from mathutils import Matrix, Vector

import cats
import common
import expedition

VIEW = (22, 16)                  # azimuth and elevation, degrees: the cat nearly face on, a little from above
_UP = Matrix.Rotation(math.pi / 2, 3, "X")          # stands a flat prism or star up, facing -Y
HAT_AT = Vector((0.0, -0.5, 1.6))                   # on a roster cat's head (head top 1.63, ears inside the crown)


def _place(objs, at, turn=0.0):
    bpy.context.view_layer.update()
    for ob in objs:
        ob.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ ob.matrix_world
    return objs


def explorer(mat, name, at=(0, 0, 0), turn=0.0):
    """A roster cat wearing the Expedition Desk's explorer hat, tipped a little back."""
    cat = cats.build_cat(name, mat)
    hat = expedition.build_hat(mat)
    bpy.context.view_layer.update()
    for ob in hat:
        ob.matrix_world = Matrix.Translation(HAT_AT) @ Matrix.Rotation(math.radians(-8), 4, "X") @ ob.matrix_world
    return _place(cat + hat, Vector(at), turn)


def _flower(b, at, petal, r=0.15):
    x, y, z = at
    b.box_base((x, y, z), (0.07, 0.07, 0.32), "leaf_dark", bevel=False)        # a short square stem
    b.wedge((x + 0.12, y, z + 0.1), (0.2, 0.06, 0.12), "leaf_green", bevel=False)   # a leaf
    top = z + 0.36
    for k in range(5):
        a = 2 * math.pi * k / 5
        b.sphere((x + 0.17 * math.cos(a), y - 0.02, top + 0.17 * math.sin(a)), r, petal, segments=8, rings=5,
                 scale=(1, 0.5, 1))
    b.sphere((x, y - 0.08, top), r * 0.8, "pastel_butter", segments=8, rings=5, scale=(1, 0.5, 1))


def garden(mat, makers):
    objs = explorer(mat, "Muffin", (0.0, 0.1, 0.0), 12)
    b = common.Builder()
    b.cyl((0, 0, -0.2), 2.1, 0.4, "leaf_green", segments=18, scale=(1, 0.8, 1))          # the grass mound
    b.cyl((0, 0, -0.5), 2.2, 0.2, "leaf_dark", segments=18, scale=(1, 0.8, 1))
    for i in range(6):                                                                 # a low picket fence behind
        x = -1.5 + i * 0.6
        b.box_base((x, 1.05, 0.0), (0.22, 0.08, 0.9), "spa_cream", bevel=False)
        b.pyramid((x, 1.05, 0.9), 0.16, 0.16, "spa_cream")
    b.box((0, 1.0, 0.35), (3.4, 0.06, 0.12), "wood_light", bevel=False)
    b.box((0, 1.0, 0.7), (3.4, 0.06, 0.12), "wood_light", bevel=False)
    _flower(b, (-1.35, -0.55, 0.0), "spa_bubblegum")
    _flower(b, (-0.95, 0.45, 0.0), "spa_sky", r=0.13)
    # a ladybug on the grass in front, red shell with ink dots and head
    lx, ly = 1.15, -0.75
    b.sphere((lx, ly, 0.12), 0.34, "bowl_red", segments=12, rings=7, scale=(1, 1.15, 0.6))
    b.sphere((lx, ly - 0.38, 0.1), 0.16, "fur_ink", segments=8, rings=5)
    b.box((lx, ly + 0.02, 0.32), (0.04, 0.7, 0.02), "fur_ink", bevel=False)               # the line down its back
    for dx, dy in ((-0.15, -0.1), (0.15, -0.1), (-0.13, 0.17), (0.13, 0.17)):
        b.sphere((lx + dx, ly + dy, 0.28), 0.06, "fur_ink", segments=6, rings=4, scale=(1, 1, 0.5))
    # a butterfly over the mound
    bx, bz = 1.35, 1.75
    for sx in (1, -1):
        b.sphere((bx + sx * 0.2, 0.0, bz + 0.08), 0.2, "spa_sky", segments=8, rings=5, scale=(1, 0.3, 1.1))
        b.sphere((bx + sx * 0.17, 0.0, bz - 0.17), 0.13, "spa_bubblegum", segments=8, rings=5, scale=(1, 0.3, 1))
    b.box((bx, -0.02, bz - 0.04), (0.07, 0.07, 0.38), "fur_ink", bevel=False)
    return objs + [b.finalize("CleanACat_ExpArt_Garden", mat)]


def _fish(b, at, turn, body="fish_blue"):
    x, y, z = at
    rot = Matrix.Rotation(math.radians(turn), 3, "Z")
    b.sphere((x, y, z), 0.3, body, segments=10, rings=6, scale=(1.7, 0.75, 0.7), rot=rot)
    tail = rot @ Vector((0.62, 0, 0))
    b.prism((x + tail.x, y + tail.y, z), ((0.0, 0.0), (0.3, -0.24), (0.3, 0.24)), 0.12, body,
            rot=rot @ _UP)
    eye = rot @ Vector((-0.3, -0.16, 0.08))
    b.sphere((x + eye.x, y + eye.y, z + eye.z), 0.06, "fur_ink", segments=6, rings=4)
    belly = rot @ Vector((0.0, 0.0, -0.1))
    b.sphere((x + belly.x, y + belly.y, z + belly.z), 0.22, "fish_belly", segments=8, rings=5, scale=(1.5, 0.8, 0.5), rot=rot)


def fish(mat, makers):
    objs = explorer(mat, "Smudge", (0.0, 0.55, 0.0), -8)
    b = common.Builder()
    b.box_base((0, -0.85, 0.0), (2.8, 1.1, 0.85), "caramel_wood")                      # the crate
    for z in (0.22, 0.6):
        b.box((0, -1.41, z), (2.82, 0.04, 0.12), "dark_wood", bevel=False)            # its slats
    b.box((0, -0.85, 0.85), (2.5, 0.85, 0.06), "glass", bevel=False)                  # ice under the fish
    _fish(b, (-0.8, -0.95, 1.05), 18)
    _fish(b, (0.05, -1.0, 1.08), -12, "spa_sky")
    _fish(b, (0.65, -0.85, 1.05), 40)
    for sx in (1, -1):                                                                 # the stall's posts
        b.box_base((sx * 1.4, 0.75, 0.0), (0.14, 0.14, 2.95), "wood_light", bevel=False)
    tilt = Matrix.Rotation(math.radians(30), 3, "X")                                  # the front edge low
    for i in range(6):                                                                 # the striped awning
        x = -1.5 + 0.6 * i
        b.box((x, 0.2, 2.75), (0.6, 1.5, 0.12), "spa_sky" if i % 2 == 0 else "offwhite", bevel=False, rot=tilt)
    for i in range(6):                                                                 # its scalloped edge
        x = -1.5 + 0.6 * i
        b.sphere((x, -0.47, 2.33), 0.3, "spa_sky" if i % 2 == 0 else "offwhite", segments=8, rings=5,
                 scale=(1, 0.3, 0.6))
    return objs + [b.finalize("CleanACat_ExpArt_Fish", mat)]


def _house(b, at, w, d, wall_h, roof_h, wall, roof, window=True):
    x, y, z = at                                   # at: the roof ridge's middle
    b.box_base((x, y, z - roof_h - wall_h), (w * 0.9, d * 0.9, wall_h + 0.02), wall, bevel=False)
    b.prism((x, y, z - roof_h), ((-w / 2 - 0.1, 0.0), (w / 2 + 0.1, 0.0), (0.0, roof_h)), d, roof, rot=_UP)
    if window:
        b.box((x, y - d * 0.45 - 0.03, z - roof_h - wall_h * 0.5), (w * 0.28, 0.04, wall_h * 0.4), "lamp_warm", bevel=False)


def _moon(b, at, radius, thick, n=18):
    """A smooth crescent of overlapping beads, horns toward +X (Builder.crescent's blocks leave gaps the ink fills)."""
    a0, a1 = math.radians(45), math.radians(315)
    for k in range(n):
        t = a0 + (a1 - a0) * k / (n - 1)
        r = thick / 2 * (0.3 + 0.7 * math.sin(math.pi * k / (n - 1)))
        b.sphere((at[0] + radius * math.cos(t), at[1], at[2] + radius * math.sin(t)), r, "pastel_butter",
                 segments=10, rings=6, scale=(1, 0.5, 1))


def rooftops(mat, makers):
    objs = explorer(mat, "Cotton", (0.0, 0.0, 0.0), 0)
    b = common.Builder()
    _house(b, (0.0, 0.0, 0.0), 3.0, 2.2, 1.3, 1.0, "spa_cream", "galaxy_blue")
    b.box_base((0.95, 0.45, -0.85), (0.38, 0.38, 1.25), "brick", bevel=False)         # a chimney
    _house(b, (-2.4, 1.4, -0.7), 2.0, 1.6, 1.0, 0.8, "pastel_lilac", "night_sky")
    _moon(b, (-1.9, 1.6, 2.7), 0.85, 0.55)
    for at, r in (((1.6, 1.0, 2.9), 0.24), ((0.4, 1.2, 3.4), 0.17), ((2.3, 1.0, 1.9), 0.15)):
        b.star(at, r, r * 0.45, 0.08, "sparkle", rot=_UP)
    return objs + [b.finalize("CleanACat_ExpArt_Rooftops", mat)]


def cloud(mat, makers):
    objs = explorer(mat, "Toffee", (-0.25, 0.0, 0.0), 14)
    b = common.Builder()
    b.cyl((0, 0, -0.15), 1.75, 0.3, "leaf_green", segments=16)                         # the island's grass
    b.cyl((0, 0, -0.55), 1.2, 0.5, "concrete", segments=12, radius2=1.65)              # its stone underside
    b.cyl((0, 0, -1.15), 0.45, 0.7, "concrete_dark", segments=10, radius2=1.2)
    tx, ty = 1.05, 0.55                                                                # a little pine tree
    b.box_base((tx, ty, 0.0), (0.18, 0.18, 0.5), "wood_light", bevel=False)
    for i, (r, h) in enumerate(((0.6, 0.6), (0.48, 0.5), (0.34, 0.45))):
        b.cyl((tx, ty, 0.7 + i * 0.36), r, h, "leaf_dark" if i % 2 == 0 else "leaf_green", segments=8, radius2=0.04)
    # the clouds round the island's foot
    for x, y, z, r in ((-1.7, -0.6, -1.1, 0.55), (-1.15, -0.9, -1.3, 0.5), (1.55, -0.5, -1.15, 0.6),
                       (2.05, -0.2, -0.95, 0.42), (0.9, -1.0, -1.45, 0.45), (-2.2, -0.3, -0.85, 0.38),
                       (-0.3, -1.1, -1.6, 0.42)):
        b.sphere((x, y, z), r, "offwhite", segments=10, rings=6, scale=(1.4, 1, 0.75))
    return objs + [b.finalize("CleanACat_ExpArt_Cloud", mat)]


SHOTS = {
    "shop_Expedition_Garden": garden,
    "shop_Expedition_Fish": fish,
    "shop_Expedition_Rooftops": rooftops,
    "shop_Expedition_Cloud": cloud,
}
VIEWS = {key: VIEW for key in SHOTS}
