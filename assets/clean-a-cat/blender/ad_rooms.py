"""Ad test pictures from the exported Part models (issue #4338): the spa bare and dressed, and pets in outfits.
Split from ad_round.py because rbx_render.py starts its own empty Blender scene. Run through ad_round.py."""

import math

import bpy  # noqa: F401  (before numpy: the wheel brings its own libraries)
import numpy as np

import pack_previews as P
import rbx_render as R

# eye, aim and lens (Roblox studs, the walk-in spa's own frame; +x is the picture's left)
VIEW = ((-1.0, 6.0, -1.6), (-1.0, 5.6, 14.0), 22)
ROOM_PET, ROOM_WEAR = "Prince", ("Tiara", "PearlCollar")
TUBS = ("SpotTub", "SpotStation2", "SpotStation3", "SpotStation4")
# (model, its spot in the plot)
BUILDS = (("Build_Chandelier", "SpotChandelier"), ("Build_PottedPlant", "SpotPlant3"),
          ("Build_TowelRack", "SpotTowelRack"), ("Build_BubbleWallpaper_Inside", "SpotWallpaper"))
CEILING = ("_Ceiling", "_Beam")
# three dressed pets on a stage, the white one in front: pet, pieces, place across, back, size, turn and lean
LOOKS = (("Clover", ("CoolCap", "HeartShades", "GoldChain"), 1.36, 0.6, 1.06, -14, 6),
         ("Pom", ("Tiara", "FairyWings", "PearlCollar"), 0.0, -0.6, 1.22, 0, 0),
         ("Tassel", ("TopHat", "RoundSpecs", "BowTie"), -1.36, 0.6, 1.06, 14, -6))


def _at(parts, m):
    parts = [p for p in parts if "_Barrier" not in p["path"] + p["name"]]
    return [{**p, "m": m @ p["m"]} for p in parts]


def room(after, path, width, height, samples):
    """The wash room of the walk-in spa: as it starts, or in the Royal look with gold tubs and the builds.
    Both are drawn from one camera, so the halves meet."""
    out = ("_Barrier", "_Roof", "_Canopy", "Outside")
    plot = R.placed(P.PLOT)
    spot = {w: P._slot(plot, w) for w in ("SpotGardenDoor", *TUBS, *(s for _, s in BUILDS))}
    plot = [p for p in plot if not any(w in p["path"] + "/" + p["name"] for w in out)]
    if after:
        plot = P.painted(plot, "Royal")
    for p in plot:                                      # a lit room, whatever hangs over it
        if (np.abs(p["m"][1, :3]) @ p["size"] / 2 + p["m"][1, 3]) > 14:
            p["open"] = True
    tub = R.placed("CleanACat_Station_Tub" + ("_Gold" if after else ""))
    items = [_at(tub, spot[s]) for s in (TUBS if after else TUBS[:1])]
    items.append(_at(R.placed("CleanACat_Area_BackDoor" + ("Shut" if after else "Locked")), spot["SpotGardenDoor"]))
    if after:
        items.append(R.placed("CleanACat_Theme_Royal"))
        items += [_at(R.placed("CleanACat_" + m), spot[s]) for m, s in BUILDS]
    eye, aim, lens = VIEW
    R.render([plot, *items], path, width, height, cam_from=eye, look_at=aim, lens=lens, samples=samples)


def _posed(pet, pieces, x=0.0, z=0.0, scale=1.0, yaw=0.0, lean=0.0):
    c, s = math.cos(math.radians(lean)), math.sin(math.radians(lean))
    tip = np.array([[c, -s, 0, x], [s, c, 0, 0], [0, 0, 1, z], [0, 0, 0, 1]])
    return _at(P.moved(P.dressed(pet, pieces), (0, 0, 0), yaw=yaw, scale=scale), tip)


def room_pet(path, width, height, samples):
    """The pet that stands in front of both halves, on a see-through ground."""
    R.render([_posed(ROOM_PET, ROOM_WEAR, yaw=-14)], path, width, height, cam_from=(0, 2.0, -9), look_at=(0, 0.95, 0),
             lens=125, samples=samples, clear=True)


def looks(path, width, height, samples):
    """The three dressed pets, on a see-through ground."""
    R.render([_posed(*one) for one in LOOKS], path, width, height, cam_from=(0, 2.1, -11), look_at=(0, 1.42, 0), lens=91,
             samples=samples, clear=True)
