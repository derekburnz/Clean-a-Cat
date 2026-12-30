"""Tile pictures for the pattern looks (switch patternLooks, issue 2997): one wallpaper roll per look, its sheet hanging
down to show the pattern, from the icon family's front right view. Pictures only, never exported.

    python pattern_swatches.py <raw folder> [<Look> ...]     (Blender's Python: bpy)
    python3 ui_compose.py <raw folder> <out folder> <sheet.png>

Writes shop_Theme<Look>.png for each of LOOKS (raw, twice the final size); ui_compose trims them to 512 px and adds the ink outline (the _ink copy is the one to
upload, as for the other Theme pictures). The pattern is real geometry standing just off the sheet, in the game's own
colours (WallPatternRules, ThemeInsideRules.INSIDE), so the picture shows what the walls will show. No words, no
hands, nothing that reads as money.
"""

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import common  # noqa: E402

VIEW = (24, 14)
SHEET_W, SHEET_H = 3.0, 4.2      # the hanging sheet, in Blender units
ROLL_R = 0.42
LIFT = 0.012                     # pattern pieces stand this far off the sheet (never in its plane)


def rgb(r, g, b):
    return tuple(pow(c / 255, 2.2) for c in (r, g, b)) + (1.0,)    # sRGB to linear


LOOKS = {
    "CandyStripes": {"paper": (255, 238, 243), "ink": (255, 179, 199)},
    "PicnicPlaid": {"paper": (236, 248, 241), "ink": (190, 232, 214), "ink2": (140, 214, 184)},
    "Diamonds": {"paper": (240, 233, 252), "ink": (201, 184, 232), "ink2": (255, 214, 140)},
    "PawPrints": {"paper": (255, 243, 226), "ink": (232, 118, 152)},
    # (moreWalls, issue 5199)
    "Hearts": {"paper": (255, 224, 232), "inks": ((232, 72, 108), (255, 140, 170))},
    "Clouds": {"paper": (134, 200, 246), "inks": ((255, 255, 255),)},
    "Daisies": {"paper": (255, 206, 110), "inks": ((255, 255, 255),)},
    "Checkers": {"paper": (255, 249, 242), "ink": (150, 112, 214)},
    "Fish": {"paper": (98, 206, 200), "inks": ((255, 138, 92), (255, 206, 110))},
    "RainbowStripes": {"paper": (255, 249, 242)},
}
RAINBOW = ((244, 104, 118), (255, 166, 92), (255, 206, 110), (120, 206, 140), (94, 176, 240), (168, 134, 226))
# A small picture's dots as in WallPatternRules.MOTIFS: x, y, width, height (None: a disk), layer, colour, turn; then
# the pictures' places on the sheet and their size. Bigger and fewer than on the wall, to read at tile size.
MOTIFS = {
    "Hearts": (((0, 0, 1, 1, 0, None, 45), (-0.354, 0.354, 1, None, 1, None, 0), (0.354, 0.354, 1, None, 2, None, 0)),
               ((-0.72, 1.2), (0.72, 0.65), (-0.72, -0.25), (0.72, -0.8), (-0.72, -1.6)), 0.72),
    "Clouds": (((0, -0.2, 2, 0.9, 0, None, 0), (-1, -0.2, 0.9, None, 1, None, 0), (1, -0.1, 1.1, None, 1, None, 0),
                (0.05, 0.2, 1.5, None, 2, None, 0)),
               ((-0.35, 1.15), (0.35, 0.05), (-0.35, -1.2)), 0.62),
    "Daisies": (((0, 0, 0.72, None, 1, (244, 140, 60), 0),)
                + tuple((math.sin(math.radians(72 * k)) * 0.66, math.cos(math.radians(72 * k)) * 0.66, 0.76, None, 0,
                         None, 0) for k in range(5)),
                ((-0.68, 1.15), (0.68, 0.3), (-0.68, -0.5), (0.68, -1.35)), 0.62),
    "Fish": (((0.25, 0, 1.3, None, 1, None, 0), (-0.62, 0.26, 0.42, 0.9, 0, None, -55),
              (-0.62, -0.26, 0.42, 0.9, 2, None, -125), (0.1, 0, 0.24, 1.1, 3, (255, 249, 242), 0),
              (0.56, 0.16, 0.24, None, 3, (47, 62, 92), 0)),
             ((-0.3, 1.2), (0.3, 0.1), (-0.3, -1.05)), 0.76),
}
ROLL_END = (255, 249, 242)       # the plot's cream: the roll's ends and core


_mats = {}


def mat(colour):
    if colour in _mats:
        return _mats[colour]
    m = bpy.data.materials.new("M_%d_%d_%d" % colour)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgb(*colour)
    bsdf.inputs["Roughness"].default_value = 0.7
    _mats[colour] = m
    return m


def box(name, centre, size, colour, rot_y=0.0):
    """A block: `size` is (x across, y depth, z up); turned `rot_y` round the sheet's normal (-Y)."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=centre)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = size
    ob.rotation_euler = (0, rot_y, 0)
    ob.data.materials.append(mat(colour))
    return ob


def disk(name, centre, diameter, colour, smooth=True):
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=diameter / 2, depth=0.02, location=centre,
                                        rotation=(math.radians(90), 0, 0))
    ob = bpy.context.active_object
    ob.name = name
    ob.data.materials.append(mat(colour))
    if smooth:                                 # a smooth disk draws as a ball; a flat one as cut paper
        common.shade_smooth(ob)
    return ob


def roll(look):
    """The roll lying along X at the top, and the sheet hanging from its front, facing -Y."""
    spec = LOOKS[look]
    objs = []
    top = SHEET_H / 2
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=ROLL_R, depth=SHEET_W + 0.1,
                                        location=(0, ROLL_R, top), rotation=(0, math.radians(90), 0))
    r = bpy.context.active_object
    r.name = "Roll"
    r.data.materials.append(mat(spec["paper"]))
    common.shade_smooth(r)
    objs.append(r)
    for side in (-1, 1):                       # the cream core showing at each end
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=ROLL_R * 0.35, depth=0.04,
                                            location=(side * (SHEET_W / 2 + 0.06), ROLL_R, top),
                                            rotation=(0, math.radians(90), 0))
        core = bpy.context.active_object
        core.name = "Core"
        core.data.materials.append(mat(ROLL_END))
        objs.append(core)
    objs.append(box("Sheet", (0, 0, 0), (SHEET_W, 0.03, SHEET_H), spec["paper"]))
    face = -0.015 - LIFT                       # the sheet's front, a little off it
    lo_x, hi_x = -SHEET_W / 2 + 0.12, SHEET_W / 2 - 0.12
    lo_z, hi_z = -SHEET_H / 2 + 0.12, SHEET_H / 2 - 0.12
    if look == "CandyStripes":
        x = lo_x + 0.18
        while x < hi_x:
            objs.append(box("Stripe", (x, face, 0), (0.36, 0.02, SHEET_H - 0.24), spec["ink"]))
            x += 0.72
    elif look == "PicnicPlaid":
        z = lo_z + 0.25
        while z < hi_z:
            objs.append(box("Band", (0, face, z), (SHEET_W - 0.24, 0.02, 0.3), spec["ink"]))
            z += 0.8
        x = lo_x + 0.2
        while x < hi_x:
            objs.append(box("Upright", (x, face - 0.02, 0), (0.3, 0.02, SHEET_H - 0.24), spec["ink2"]))
            x += 0.8
    elif look == "Diamonds":
        side = 0.42
        reach = side * math.sqrt(2) / 2
        row = 0
        z = hi_z - reach
        while z - reach > lo_z:
            x = lo_x + reach + (0.45 if row % 2 else 0)
            n = 0
            while x + reach < hi_x:
                colour = spec["ink"] if (n + row) % 2 == 0 else spec["ink2"]
                objs.append(box("Diamond", (x, face, z), (side, 0.02, side), colour, math.radians(45)))
                x += 0.9
                n += 1
            row += 1
            z -= 0.62
    elif look == "PawPrints":
        toes = ((-0.52, 0.5), (-0.19, 0.8), (0.19, 0.8), (0.52, 0.5))
        k = 0.55
        row = 0
        z = hi_z - 0.75
        count = 0
        while z - 0.6 > lo_z:
            x = lo_x + 0.55 + (0.62 if row % 2 else 0)
            while x + 0.5 < hi_x:
                count += 1
                turn = math.radians(18 if count % 2 else -18)
                c, s = math.cos(turn), math.sin(turn)
                objs.append(disk("Pad", (x, face, z), 1.0 * k, spec["ink"]))
                for tx, tz in toes:
                    dx = (tx * c + tz * s) * k
                    dz = (-tx * s + tz * c) * k
                    objs.append(disk("Toe", (x + dx, face, z + dz), 0.36 * k, spec["ink"]))
                x += 1.25
            row += 1
            z -= 1.15
    elif look == "RainbowStripes":
        wide = (hi_x - lo_x) / 6
        for i, colour in enumerate(RAINBOW):
            objs.append(box("Stripe", (lo_x + wide * (i + 0.5), face, 0), (wide * 0.72, 0.02, SHEET_H - 0.24), colour))
    elif look == "Checkers":
        side = (hi_x - lo_x) / 4
        tall = (hi_z - lo_z) / 6
        for row in range(6):
            for column in range(4):
                if (row + column) % 2 == 0:
                    objs.append(box("Check", (lo_x + side * (column + 0.5), face, hi_z - tall * (row + 0.5)),
                                    (side, 0.02, tall), spec["ink"]))
    elif look in MOTIFS:
        dots, places, k = MOTIFS[look]
        for i, (px, pz) in enumerate(places):
            way = -1 if look in ("Clouds", "Fish") and i % 2 else 1
            for x, y, w, h, layer, colour, turn in dots:
                at = (px + x * k * way, face - layer * 0.012, pz + y * k)
                ink = colour or spec["inks"][i % len(spec["inks"])]
                if h is None:
                    objs.append(disk("Dot", at, w * k, ink, smooth=False))
                else:
                    objs.append(box("Block", at, (w * k, 0.02, h * k), ink, math.radians(turn) * way))
    return objs


def main(argv):
    only = argv[1:] or list(LOOKS)
    out = os.path.abspath(argv[0]) if argv else os.path.join(HERE, "raw_patterns")
    os.makedirs(out, exist_ok=True)
    import ui_renders                          # the icon family's camera and lights
    for look in only:
        common.reset_scene()
        _mats.clear()
        objs = roll(look)
        path = os.path.join(out, "shop_Theme%s.png" % look)
        ui_renders.shot(objs, path, 1024, VIEW, samples=48)
        print("wrote", path)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    main(args)
