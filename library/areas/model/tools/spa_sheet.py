"""The spa rooms as the game puts them together, drawn from the Part models (issue 2325).

    python spa_sheet.py <blender dir> <out dir> <tag> [--rbx DIR] [--plots Inside,Big,Small] [--tiers 1,3]
                        [--views door,wash,top] [--random]

Each picture is one plot with its roof off, the wash tub on SpotTub, the three helpers' stands on the markers
SpotWorkerJo, Sam and Lou, the hotel's locked door on the back wall, the stray box, a builder, a helper and two
customers for scale. Tier 1 leaves out the pieces a new spa does not have yet (`_Show_Tier2_...`,
`_Show_Tier3_...`); tier 3 has them all. `--rbx` reads the models from another folder (a copy taken before a change,
for the before pictures). `--random` gives every part its own colour, so a loose piece shows.

The back wall has one doorway, the hotel's (issue 3962): the plot model is drawn as it is, with no wall piece laid
over it, so a second hole in a plot model shows here. `--bare` leaves out the stands and the locked door (the plot
as a video or a spa nobody has shows it), `--hotel` opens the door and stands the Cat Hotel playroom behind it, for
the view `hotel`: from the hotel's lobby back at the spa wall (walk-in plot).
"""
import argparse
import math
import os
import random
import sys

ap = argparse.ArgumentParser()
ap.add_argument("blender")
ap.add_argument("out")
ap.add_argument("tag")
ap.add_argument("--rbx")
ap.add_argument("--plots", default="Inside,Big,Small")
ap.add_argument("--tiers", default="1,3")
ap.add_argument("--views", default="door,wash,side,lobby,top")
ap.add_argument("--random", action="store_true")
ap.add_argument("--outside", action="store_true", help="keep the roof, canopy and outside pieces (for the front view)")
ap.add_argument("--bare", action="store_true", help="the plot alone: no stands, no locked door")
ap.add_argument("--hotel", action="store_true", help="the open back door and the Cat Hotel playroom behind it")
ap.add_argument("--width", type=int, default=1280)
ap.add_argument("--samples", type=int, default=24)
args = ap.parse_args()
sys.path.insert(0, args.blender)
import bpy  # noqa: E402,F401
import numpy as np  # noqa: E402
import rbx_render as R  # noqa: E402

if args.rbx:
    R.RBX = args.rbx
OUTSIDE = args.outside
PLOTS = {"Small": "CleanACat_Area_SpaPlot", "Big": "CleanACat_Area_SpaPlotBig", "Inside": "CleanACat_Area_SpaPlotInside"}
# the back wall's inner face and the front wall's, Roblox z (the front is -16 on every plot)
BACK = {"Small": 10.0, "Big": 16.0, "Inside": 32.0}
HALF = {"Small": 18.0, "Big": 24.0, "Inside": 24.0}


def spots(name):
    out = {}
    for p in R.parts(R.load(name)):
        for k, m in p["atts"].items():
            out[k] = p["m"] @ m
    return out


def at_spot(asset, m, lift=0.0):
    """`asset` with its pivot on the Attachment whose world matrix is `m`."""
    ps = R.placed(asset)
    M = m.copy()
    M[1, 3] += lift
    for p in ps:
        p["m"] = M @ p["m"]
    return [p for p in ps if "_Barrier" not in p["path"] and "_Barrier" not in p["name"]]


def scene(kind, tier):
    name = PLOTS[kind]
    s = spots(name)
    plot = []
    for p in R.placed(name):
        tag = p["path"] + "/" + p["name"]
        if "_Barrier" in tag or (not OUTSIDE and ("_Roof" in tag or "_Ceiling" in tag or "_Canopy" in tag or "Outside" in tag)):
            continue
        if "_Show_TierOnly" in tag:                    # a piece of one tier alone (issue 3913: tier 1's mint trim)
            if int(tag.split("_Show_TierOnly")[1][0]) != tier:
                continue
        elif "_Show_Tier" in tag and int(tag.split("_Show_Tier")[1][0]) > tier:
            continue
        plot.append(p)
    items = [plot, at_spot("CleanACat_Station_Tub", s["SpotTub"])]
    if not args.bare:
        for who in ("Jo", "Sam", "Lou"):
            items.append(at_spot("CleanACat_Station_WashStand" + who, s["SpotWorker" + who]))
    if args.hotel:
        items.append(at_spot("CleanACat_Area_BackDoorOpen", s["SpotGardenDoor"]))
        items.append([p for p in at_spot("CleanACat_Area_HotelPlay", s["SpotGardenDoor"])
                      if "_Roof" not in p["path"] + "/" + p["name"]])
        guest = s["SpotGardenDoor"] @ _move(-6.0, 0.1, 5.0)          # a customer in the lobby, for scale
        items.append(at_spot("CleanACat_NPC_Customer_Theo", guest))
    elif not args.bare:
        items.append(at_spot("CleanACat_Area_BackDoorLocked", s["SpotGardenDoor"]))
    items.append(at_spot("CleanACat_Prop_StrayBox", s["SpotStray"]))
    for k in (1, 2, 3, 4):
        items.append(at_spot("CleanACat_Prop_Cushion", s["SpotWindow%d" % k]))
    b = s["SpotBuilder"].copy()
    items.append(at_spot("CleanACat_NPC_Builder", b @ _move(4.5, 0, 0)))
    tub = s["SpotTub"]
    items.append(at_spot("CleanACat_NPC_Staff_Jo", tub @ _move(4.2, 0, -1.0)))
    if "SpotCounter1" in s:
        items.append(at_spot("CleanACat_NPC_Customer_Bea", s["SpotCounter1"]))
        items.append(at_spot("CleanACat_NPC_Customer_Theo", s["SpotCounter3"]))
        items.append(at_spot("CleanACat_Cat_Marmalade_Sit", s["SpotCounterCat1"]))
    else:
        items.append(at_spot("CleanACat_NPC_Customer_Bea", s["SpotQueue1"]))
    if kind == "Inside" and tier >= 2:
        items.append(at_spot("CleanACat_Build_WaitSeats1", s["SpotWaitSeats"]))
    if args.random:
        rnd = random.Random(7)
        for group in items:
            for p in group:
                p["color"] = (rnd.random(), rnd.random(), rnd.random())
    return items, s


def _move(x, y, z):
    m = np.eye(4)
    m[:3, 3] = (x, y, z)
    return m


def cams(kind, s):
    back, half = BACK[kind], HALF[kind]
    tub = s["SpotTub"][:3, 3]
    mid = (-16.0 + back) / 2
    # the door: a player's follow camera a few steps inside the entrance (Roblox x -5), looking down the room
    yield "door", (-5.0, 9.0, -13.5), (2.0 if kind != "Small" else -2.0, 2.5, mid + 2), 20
    # the wash floor as the player stands at the tub: over the shoulder toward the back wall
    yield "wash", (tub[0] - 2.0, 8.5, tub[2] - 15.0), (tub[0] + 1.0, 3.0, back), 22
    # the far side wall and corner, from across the room
    yield "side", (-half + 5.0, 8.0, mid - 4), (half, 3.5, mid + 6), 20
    # the lobby from behind the counter: the front wall, its windows and the door
    if kind == "Inside":
        yield "lobby", (4.0, 8.5, 9.0), (2.0, 3.5, -16.0), 20
    # the front from the pavement across the street, a little left of the entrance (needs --outside)
    yield "front", (-14.0, 9.0, -44.0), (0.0, 6.0, -16.0), 22
    # from the Cat Hotel's lobby back at the spa's back wall (needs --hotel): one doorway, lined wall beside it
    if "SpotGardenDoor" in s:
        door = s["SpotGardenDoor"][:3, 3]
        yield "hotel", (door[0] - 10.0, 10.0, back + 22.5), (door[0] - 10.0, 4.0, back + 1.0), 20
    # from above, the whole room
    yield "top", (0.0, 62.0 if kind != "Small" else 46.0, -16.0 - 16.0), (0.0, 0.0, mid), 26


for kind in args.plots.split(","):
    for tier in [int(t) for t in args.tiers.split(",")]:
        items, s = scene(kind, tier)
        for view, eye, look, lens in cams(kind, s):
            if view not in args.views.split(","):
                continue
            path = os.path.join(args.out, "spa-%s-%s-t%d-%s.png" % (args.tag, kind.lower(), tier, view))
            R.render(items, path, width=args.width, height=int(args.width * 0.5625), cam_from=eye, look_at=look,
                     lens=lens, samples=args.samples)
            print("wrote", path)
