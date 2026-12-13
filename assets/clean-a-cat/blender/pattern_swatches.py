"""Tile pictures for the pattern looks (switch patternLooks, issue 2997): one wallpaper roll per look, its sheet hanging
down to show the pattern, from the icon family's front right view. Pictures only, never exported.

    python pattern_swatches.py <raw folder>          (Blender's Python: bpy)
    python3 ui_compose.py <raw folder> <out folder> <sheet.png>

Writes shop_ThemeCandyStripes.png, shop_ThemePicnicPlaid.png, shop_ThemeDiamonds.png and shop_ThemePawPrints.png
(raw, twice the final size); ui_compose trims them to 512 px and adds the ink outline (the _ink copy is the one to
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
    "PawPrints": {"paper": (255, 243, 226), "ink": (196, 140, 104)},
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


def disk(name, centre, diameter, colour):
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=diameter / 2, depth=0.02, location=centre,
                                        rotation=(math.radians(90), 0, 0))
    ob = bpy.context.active_object
    ob.name = name
    ob.data.materials.append(mat(colour))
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
    return objs


def main(argv):
    out = os.path.abspath(argv[0]) if argv else os.path.join(HERE, "raw_patterns")
    os.makedirs(out, exist_ok=True)
    import ui_renders                          # the icon family's camera and lights
    for look in LOOKS:
        common.reset_scene()
        _mats.clear()
        objs = roll(look)
        path = os.path.join(out, "shop_Theme%s.png" % look)
        ui_renders.shot(objs, path, 1024, VIEW, samples=48)
        print("wrote", path)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    main(args)
