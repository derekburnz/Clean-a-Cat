"""Sheets for the page video's swap cats wearing pet accessories (issue 3077): the eight swap cats (cats.OUTFIT_CATS)
in a row, front three quarters on top and back three quarters under it, drawn from the dressed Part models
accessory_fit.py writes (as Spa/PetOutfit.luau dresses a pet).

    python3 library/areas/model/tools/accessory_fit.py --cats swap --out /tmp/swap_fit
    <bpy venv>/python library/areas/model/tools/swap_accessory_sheet.py /tmp/swap_fit <out folder> [all|picks]

`picks` (the default) draws one sheet of the chosen pairs (PICKS) plus a front close-up per pair; `all` one sheet per
accessory on all eight cats.
"""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "..", "..", "assets", "clean-a-cat", "blender"))
sys.path.insert(0, HERE)

import rbx_render as R  # noqa: E402
from accessory_fit import SWAP_CATS  # noqa: E402

ALL = ("RoundSpecs", "HeartShades", "SnowGoggles", "ExplorerPack", "FairyWings", "CozyCape", "Bandana", "BellCollar")
# the pair per cat for the video take, in the swap order (old swap numbers 1, 2, 3, 4, 8, 9, 14, 16)
# Face and chest pieces read from the swap shot's front angle and keep the cat's own lit back piece (a back piece
# takes it off and hardly shows from the front). Repeats are never side by side in the swap.
PICKS = {"Phoenix": "RoundSpecs", "Prism": "HeartShades", "Djinn": "RoundSpecs", "Moonstag": "SnowGoggles",
         "Stardust": "BellCollar", "WhiteTiger": "Bandana", "Rosette": "HeartShades", "Bathtile": "RoundSpecs"}
GAP = 3.0                      # studs between cats in a row
RISE = 3.6                     # studs between the front row (top) and the back row


def row(pairs, out):
    """Front three quarters on top, back three quarters under it, drawn flat (orthographic) so no cat hides one."""
    items = []
    for i, (cat, acc) in enumerate(pairs):
        x = ((len(pairs) - 1) / 2 - i) * GAP
        items.append(R.placed(f"Fit_{acc}_{cat}", at=(x, RISE, 0), yaw=-30))
        items.append(R.placed(f"Fit_{acc}_{cat}", at=(x, 0, 0), yaw=150))
    width = GAP * len(pairs) + 0.6
    R.render(items, out, width=2000, height=int(2000 * (RISE + 3.4) / width), cam_from=(0, RISE + 3.0, -30),
             look_at=(0, RISE / 2 + 1.4, 0), ortho=width, samples=16)


def main():
    src, out = sys.argv[1], sys.argv[2]
    mode = sys.argv[3] if len(sys.argv) > 3 else "picks"
    R.RBX = src
    os.makedirs(out, exist_ok=True)
    if mode == "all":
        for acc in ALL:
            row([(c, acc) for c in SWAP_CATS], os.path.join(out, f"all-{acc}.png"))
            print("wrote", acc)
        return
    pairs = [(c, PICKS[c]) for c in SWAP_CATS]
    row(pairs, os.path.join(out, "picks.png"))
    for cat, acc in pairs:
        R.render([R.placed(f"Fit_{acc}_{cat}", yaw=-25)], os.path.join(out, f"pick-{cat}-{acc}.png"), width=800,
                 height=800, cam_from=(0, 2.6, -5.2), look_at=(0, 1.45, 0), lens=50, samples=16)
        print("wrote", cat, acc)


if __name__ == "__main__":
    main()
