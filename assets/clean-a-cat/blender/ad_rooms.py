"""Ad test pictures from the exported Part models (issue #4338): the spa bare and dressed, and pets in outfits.
Split from ad_round.py because rbx_render.py starts its own empty Blender scene. Run through ad_round.py."""

import bpy  # noqa: F401  (before numpy: the wheel brings its own libraries)
import numpy as np

import pack_previews as P
import rbx_render as R

# eye, aim, lens and where the pet stands (Roblox studs, the walk-in spa's own frame; +x is the picture's left)
VIEW = ((-1.0, 5.8, -1.6), (-1.0, 5.4, 14.0), 19.5, (-1.0, 0.5, 8.6))
ROOM_PET, ROOM_WEAR, ROOM_SCALE = "Nebula", ("Tiara", "HeartShades", "PearlCollar"), 2.9
TUBS = ("SpotTub", "SpotStation2", "SpotStation3", "SpotStation4")
# (model, its spot in the plot)
BUILDS = (("Build_Chandelier", "SpotChandelier"), ("Build_PottedPlant", "SpotPlant3"),
          ("Build_TowelRack", "SpotTowelRack"), ("Build_BubbleWallpaper_Inside", "SpotWallpaper"))
CEILING = ("_Ceiling", "_Beam")
# the same white pet three ways, a colour each: its pieces, the backdrop and the pet's turn
LOOKS = ((("CoolCap", "HeartShades", "GoldChain"), (0.20, 0.72, 1.0), -12),
         (("Tiara", "CozyCape", "PearlCollar"), (1.0, 0.83, 0.20), 0),
         (("FlowerCrown", "FairyWings", "BellCollar"), (0.30, 0.94, 0.62), 12))


def _at(parts, m):
    parts = [p for p in parts if "_Barrier" not in p["path"] + p["name"]]
    return [{**p, "m": m @ p["m"]} for p in parts]


def room(after, path, width, height, samples):
    """The wash room of the walk-in spa: as it starts, or in the Royal look with gold tubs and the builds, a pet in
    front. Both are drawn from one camera, so the halves meet on the pet's middle line."""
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
    eye, aim, lens, stand = VIEW
    pet = P.moved(P.dressed(ROOM_PET, ROOM_WEAR if after else ()), stand, yaw=0, scale=ROOM_SCALE)
    R.render([plot, *items, pet], path, width, height, cam_from=eye, look_at=aim, lens=lens, samples=samples)


def look(i, path, width, height, samples):
    """One of the three looks on its own colour. The backdrop throws no light, so the white pet stays white."""
    pieces, wall, yaw = LOOKS[i]
    cat = P.moved(P.dressed("Pom", pieces), (0, 0, 0), yaw=yaw)
    back = R.box((0, 0, 14), (80, 80, 1), wall)
    back[0]["open"] = True
    # the picture is 1.6 studs wide: the head fills its panel
    R.render([cat, back], path, width, height, cam_from=(0, 2.2, -14), look_at=(0, 1.5, 0), ortho=1.6 * height / width,
             samples=samples)
