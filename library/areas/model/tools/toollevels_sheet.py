"""Tool levels sheet (issue 2916): every tool's level 1, 2 and 3 Part models side by side, with a sitting cat for
scale, drawn as Roblox builds them (rbx_render, Cycles on the CPU).

    python library/areas/model/tools/toollevels_sheet.py <out.png>     (bpy venv, from the repo root)
"""

import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "..", "..", "assets", "clean-a-cat", "blender"))
import rbx_render as R  # noqa: E402

ROWS = [("Sponge", "CleanACat_Tool_Sponge", "CleanACat_Tool_SpongeBubble", "CleanACat_Tool_SpongeSparkle"),
        ("Brush", "CleanACat_Tool_Brush", "CleanACat_Tool_BrushFluffy", "CleanACat_Tool_BrushGolden"),
        ("Shower", "CleanACat_Tool_Shower", "CleanACat_Tool_ShowerRain", "CleanACat_Tool_ShowerGolden"),
        ("Nail Clipper", "CleanACat_Tool_ClipperSoft", "CleanACat_Tool_ClipperLoop", "CleanACat_Tool_ClipperGolden")]
GAP_X, GAP_Z = 1.9, 1.7
CAT = "CleanACat_Cat_Toadstool_Sit"


def main(out):
    """Columns level 1, 2, 3 from the left, rows Sponge to Nail Clipper from the top; the cat on the right at true
    size. The camera looks from the front (-Z) and above, so +X is on the picture's left."""
    items = [R.box((-2.6, -0.05, 2.6), (12, 0.1, 9), color=(0.96, 0.93, 0.88))]
    for r, (_, *names) in enumerate(ROWS):
        for c, n in enumerate(names):
            items.append(R.item(n, at=(-c * GAP_X, 0.5, (3 - r) * GAP_Z), yaw=200))
    items.append(R.item(CAT, at=(-6.6, 0, 2.6), yaw=180))
    R.render(items, out, width=1600, height=1300, cam_from=(-2.9, 10, -3.5), look_at=(-2.9, 0.3, 2.5), ortho=9.0)


if __name__ == "__main__":
    main(sys.argv[1])
