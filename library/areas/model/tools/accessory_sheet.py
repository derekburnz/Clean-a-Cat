"""Fit sheet for the pet accessories (issue 2994): each accessory on six pets (smooth, patterned, sparkly, short
legged, fluffy Epic and Legendary), front three quarters on top and back three quarters under it, drawn from the
dressed Part models accessory_fit.py writes (as Spa/PetOutfit.luau dresses a pet).

    python library/areas/model/tools/accessory_fit.py --out /tmp/accessory_fit
    <bpy venv>/python library/areas/model/tools/accessory_sheet.py /tmp/accessory_fit <out folder> [Name,...]
"""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "..", "..", "assets", "clean-a-cat", "blender"))

import rbx_render as R  # noqa: E402


def star1(ps):
    """A pet at star 1, as most are: the game takes the star-up stars off (StarLevel above the pet's star)."""
    return [p for p in ps if "_Star" not in p["path"] and "_Star" not in p["name"]]

PETS = ("Clover", "Glitch", "Nebula", "Sleet", "Dragon", "Blaze")
NEW = ("RoundSpecs", "HeartShades", "SnowGoggles", "ExplorerPack", "FairyWings", "CozyCape", "Bandana", "BellCollar")


def main():
    src, out = sys.argv[1], sys.argv[2]
    names = sys.argv[3].split(",") if len(sys.argv) > 3 else NEW
    R.RBX = src
    os.makedirs(out, exist_ok=True)
    for acc in names:
        items = []
        for i, pet in enumerate(PETS):
            x = ((len(PETS) - 1) / 2 - i) * 2.6
            items.append(star1(R.placed(f"Fit_{acc}_{pet}", at=(x, 0, 0), yaw=-30)))
            items.append(star1(R.placed(f"Fit_{acc}_{pet}", at=(x, 0, 3.2), yaw=150)))
        R.render(items, os.path.join(out, f"fit-{acc}.png"), width=1600, height=800, cam_from=(0, 5.0, -15.0),
                 look_at=(0, 1.0, 1.6), lens=40, samples=16)
        print("wrote", acc)


if __name__ == "__main__":
    main()
