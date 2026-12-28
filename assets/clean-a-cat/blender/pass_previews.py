"""The CatPass rewards' pictures for the Shop's CatPass tab (issue 4616, switch passPitch).

    python pass_previews.py [--only TopHat,Peach] [--size 256] [--samples 64] [--out DIR]

Run from this folder with the bpy venv (library/areas/model/CONTEXT.md). Like pack_previews.py, every picture is drawn
from the exported Part models the game itself loads, so it shows what a buyer gets and nothing more. Each is named
after its reward's item: shared/PassPitchRules.PICS.

  CleanACat_UI_PassPreview_<Item>   half as wide again as it is high (--size is the height), opaque

The subject stays clear of the top and bottom seventh, which a phone's flatter card crops away.
"""
import argparse
import os

import bpy  # noqa: F401  (before numpy: the wheel brings its own libraries)

import pack_previews as P
import rbx_render as R

OUT = os.path.join(P.HERE, "..", "ui", "icons", "pass")

# No picture of the ReindeerAntlers: small, its two knobbed rods fail the image gate (library/areas/review-qa/image-gate.md),
# so its card shows the reward's icon.
# name: the pet (a coat the piece stands out on), what it wears, the backdrop's wall and floor
PETS = {
    "SnowflakeCollar": ("Prince", ("SnowflakeCollar",), (0.66, 0.86, 0.80), (0.84, 0.95, 0.91)),
    "FlowerCrown": ("Pom", ("FlowerCrown",), (0.55, 0.83, 0.68), (0.76, 0.93, 0.84)),
    "Scarf": ("Sprout", ("Scarf",), (0.55, 0.83, 0.68), (0.76, 0.93, 0.84)),
    "TopHat": ("Sprout", ("TopHat",), (0.55, 0.80, 0.93), (0.80, 0.92, 0.98)),
    # season 2, "Starry Nights" (#4803), the free pieces too
    "RainbowCloud": ("Pom", ("RainbowCloud",), (0.55, 0.80, 0.93), (0.80, 0.92, 0.98)),
    "StarShades": ("Pom", ("StarShades",), (0.55, 0.83, 0.68), (0.76, 0.93, 0.84)),
    "StargazerHat": ("Sprout", ("StargazerHat",), (0.55, 0.83, 0.68), (0.76, 0.93, 0.84)),
    "MoonCollar": ("Prince", ("MoonCollar",), (0.66, 0.86, 0.80), (0.84, 0.95, 0.91)),
    "NightCap": ("Mitten", ("NightCap",), (0.55, 0.83, 0.68), (0.76, 0.93, 0.84)),
    "ShootingStar": ("Mitten", ("ShootingStar",), (0.55, 0.80, 0.93), (0.80, 0.92, 0.98)),
}
NECK = ("SnowflakeCollar", "Scarf", "MoonCollar")   # worn under the chin: seen from lower down and closer, or the head hides it
# name: the walk-in spa's wall look, and the pet that stands in it
WALLS = {"Peach": "Mitten", "Lilac": "Sprout", "Moonbeam": "Mitten", "Rainbow": "Sprout", "StarryNight": "Pom"}
# seen from the front door across the blue tiles, so the wall colour never fills the picture (a picture that is mostly
# peach reads as skin at the image gate); eye, aim, lens, where the pet stands: as pack_previews.SPA_VIEW
WALL_VIEW = ((-10.0, 8.0, 0.0), (2.5, 3.6, 20.0), 22, (-3.6, 0.5, 11.5))
WALL_VIEWS = {"Peach": ((-10.0, 10.0, 0.0), (1.4, -0.8, 17.0), 22, (-3.6, 0.5, 11.5))}  # wall under a third
P.INSIDE["Peach"] = (P._rgb(246, 196, 156), P._rgb(255, 249, 242), P._rgb(252, 230, 210), P._rgb(222, 150, 112))
P.INSIDE["Lilac"] = (P._rgb(201, 184, 232), P._rgb(148, 121, 190), P._rgb(232, 224, 246), P._rgb(148, 121, 190))
# season 2 (#4803): wall, trim, ceiling, beams. The game takes the same numbers (catpass.md, "Season 2")
P.INSIDE["Moonbeam"] = (P._rgb(250, 226, 140), P._rgb(255, 249, 242), P._rgb(255, 245, 210), P._rgb(143, 211, 254))
P.INSIDE["Rainbow"] = (P._rgb(150, 212, 246), P._rgb(255, 249, 242), P._rgb(222, 241, 252), P._rgb(255, 150, 180))
P.INSIDE["StarryNight"] = (P._rgb(150, 140, 220), P._rgb(255, 249, 242), P._rgb(220, 215, 245), P._rgb(142, 124, 240))
# season 2's looks hang something over the middle: seen from the front door, clear of the top seventh
SEASON2_VIEW = ((-3.0, 4.9, -15.6), (0.0, 6.3, 2.0), 16, (-2.4, 0.5, -4.6))
SEASON2 = ("Moonbeam", "Rainbow", "StarryNight")
for _n in SEASON2:
    WALL_VIEWS[_n] = SEASON2_VIEW


def shown(parts):
    return [p for p in parts if "_Barrier" not in p["path"] + "/" + p["name"]]


def season_pet(name, path, size, samples):
    """The level 30 pet as it is given: fused to 2 stars, so its second star's pieces are on."""
    body = [p for p in R.placed("CleanACat_Pet_" + name) if "_Star3" not in p["path"]]
    stage(P.moved(body, (0, 0, 0), yaw=-24), (0.55, 0.83, 0.68), (0.76, 0.93, 0.84), path, size, samples)


def stage(cat, wall, floor, path, size, samples, neck=False):
    lo, hi = P.bounds(cat)
    mid = (lo + hi) / 2
    span = max(hi[1] - lo[1], hi[0] - lo[0])
    room = [R.box((0, -0.5, 0), (80, 1, 80), floor), R.box((0, 15, 14), (80, 40, 1), wall)]
    far = span * (5.3 if neck else 5.1)
    if neck:
        mid[1] -= span * -0.06
    R.render([cat] + room, path, size * 3 // 2, size, cam_from=(mid[0], mid[1] + far * (-0.05 if neck else 0.18), mid[2] - far),
             look_at=tuple(mid), lens=85, samples=samples)


def outside(looks, eye, aim, lens, path, size, samples):
    """The spa from the street in `looks`."""
    plot = shown(R.placed(P.PLOT))
    street = R.box((0, -0.5, 0), (900, 1, 900), (0.80, 0.90, 0.82))
    sky = R.box((0, 60, 150), (1600, 700, 1), (0.62, 0.84, 0.97))
    R.render([plot, street, sky] + [shown(R.placed("CleanACat_Theme_" + n)) for n in looks],
             path, size * 3 // 2, size, cam_from=eye, look_at=aim, lens=lens, samples=samples)


def tree(path, size, samples):
    out = ("_Roof", "_Canopy", "Outside")
    plot = [p for p in shown(R.placed(P.PLOT)) if not any(w in p["path"] + "/" + p["name"] for w in out)]
    for p in plot:
        if "Ceiling" in p["path"]:
            p["open"] = True
    at = P._slot(R.placed(P.PLOT), "SpotGardenDoor")
    door = shown(R.placed("CleanACat_Area_BackDoorLocked"))
    for p in door:
        p["m"] = at @ p["m"]
    cat = P.moved(P.dressed("Sprout", ()), (-5.6, 0.5, -5.6), yaw=20, scale=2.0)
    R.render([plot, door, shown(R.placed("CleanACat_Theme_LitTree")), cat], path, size * 3 // 2, size,
             cam_from=(-6.4, 4.6, -15.4), look_at=(-7.6, 4.2, 0.0), lens=26, samples=samples)


def draw(name, path, size, samples):
    if name in PETS:
        pet, pieces, wall, floor = PETS[name]
        stage(P.moved(P.dressed(pet, pieces), (0, 0, 0), yaw=-24), wall, floor, path, size, samples,
              neck=name in NECK)
    elif name in WALLS:
        P.PACKS[name] = (WALLS[name], (), name, None, None)
        P.SPA_VIEW = WALL_VIEWS.get(name, WALL_VIEW)
        P.spa(name, path, size, samples, turn=-20 if name in SEASON2 else 22)
    elif name in SEASON_PETS:
        season_pet(name, path, size, samples)
    elif name == "StringLights":
        outside(("StringLights",), (-38.0, 18.0, -30.0), (-22.0, 14.5, -13.0), 32, path, size, samples)
    elif name == "SnowyRoof":
        outside(("SnowyRoof",), (-36.0, 33.0, -58.0), (0.5, 9.5, 2.0), 34, path, size, samples)
    elif name == "LitTree":
        tree(path, size, samples)
    else:
        raise SystemExit("no picture " + name)


SEASON_PETS = ("Pompom", "Snooze")                # each season's level 30 pet
ALL = tuple(PETS) + tuple(WALLS) + ("StringLights", "SnowyRoof", "LitTree") + SEASON_PETS

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default=",".join(ALL))
    ap.add_argument("--size", type=int, default=256)
    ap.add_argument("--samples", type=int, default=64)
    ap.add_argument("--out", default=OUT)
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name in args.only.split(","):
        path = os.path.join(os.path.abspath(args.out), "CleanACat_UI_PassPreview_%s.png" % name)
        draw(name, path, args.size, args.samples)
        print("wrote", path)
