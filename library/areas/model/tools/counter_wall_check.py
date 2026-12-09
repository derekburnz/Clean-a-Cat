"""The walk-in spa with the wall counter as the game builds it, checked for flicker and loose parts (issue 2579).

With the switch counterWall the game takes the plot's own counter out, stands CleanACat_Area_SpaCounterWall at the
plot's pivot with only the places bought, the Counter line's tier (CleanACat_Build_CounterWall<t>) on its
SpotCounterWall<t> and, when worn, the gingerbread fronts. This builds each of those states from the Part models
and runs rbx_zfight and grounded on it, as placed_check.py does for one placed model:

    python3 library/areas/model/tools/counter_wall_check.py [--rbx DIR] [--plot-rbx DIR] [--keep DIR]

States: no tier (3 places), tiers 1 to 4 (4, 5, 6 and 6 places), each without and with the gingerbread fronts.
Exits 1 when a flicker pair or a loose part touches the counter, a tier or the fronts. `--plot-rbx` reads the plot
from another folder (a branch that changes the room's shell); `--keep` writes each state's model there, for a render.
Needs numpy.
"""

import copy
import json
import os
import re
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..", "..", "..")
sys.path.insert(0, os.path.join(ROOT, "assets", "clean-a-cat", "blender"))
sys.path.insert(0, HERE)
import grounded  # noqa: E402
import placed_check  # noqa: E402
import rbx_zfight  # noqa: E402

PLOT = "CleanACat_Area_SpaPlotInside"
COUNTER = "CleanACat_Area_SpaCounterWall"
TIER = "CleanACat_Build_CounterWall%d"
GINGER = "CleanACat_Theme_GingerbreadCounterWall"
MARK = placed_check.MARK
OLD = re.compile(r"_Counter(_Decor|_Barrier|Place\d+(_Barrier)?|Mat\d+)?$|_PickupMat$")
OLD_SPOTS = re.compile(r"^Spot(Counter|Pickup|DropOffSign)")
PLACE = re.compile(r"_Counter(?:Place|Mat)(\d+)(?:_Barrier)?$")
PLACES = {0: 3, 1: 4, 2: 5, 3: 6, 4: 6}     # tier -> places (BuildRules.counterPlaces)


def load(rbx, name):
    with open(os.path.join(rbx, name + ".model.json"), encoding="utf-8") as f:
        return json.load(f)


def shell(plot):
    """The plot as the game leaves it: its own counter's pieces and spots gone."""
    plot = copy.deepcopy(plot)

    def strip(node):
        node["children"] = [c for c in node.get("children", [])
                            if not (c.get("className") == "Model" and OLD.search(c.get("name", "")))
                            and not (c.get("className") == "Attachment" and OLD_SPOTS.match(c.get("name", "")))]
        for c in node["children"]:
            strip(c)
    strip(plot)
    return plot


def upto(model, places):
    """`model` with the pieces of places past `places` taken out, as CounterGrowService does."""
    model = copy.deepcopy(model)
    model["children"] = [c for c in model["children"]
                         if not (PLACE.search(c.get("name", "")) and int(PLACE.search(c["name"]).group(1)) > places)]
    return model


def state(rbx, plot_rbx, tier, ginger):
    tree = shell(load(plot_rbx, PLOT))
    counter = upto(load(rbx, COUNTER), PLACES[tier])
    counter["name"] = MARK + COUNTER
    tree["children"].append(counter)
    if tier:
        at = placed_check._spot(counter, "SpotCounterWall%d" % tier)
        if at is None:
            sys.exit(f"{COUNTER} has no SpotCounterWall{tier}")
        placed = placed_check._moved(load(rbx, TIER % tier), *at)
        placed["name"] = MARK + TIER % tier
        tree["children"].append(placed)
    if ginger:
        at = placed_check._spot(tree, "SpotWallpaper")        # where the game stands a theme: on the floor
        fronts = placed_check._moved(upto(load(rbx, GINGER), PLACES[tier]), *at)
        fronts["name"] = MARK + GINGER
        tree["children"].append(fronts)
    return tree


def check(tree, label):
    parts = []
    rbx_zfight._walk(tree, parts)
    pairs = rbx_zfight.find(parts)
    mine = [p for p in pairs if MARK in p[1][0]["name"] or MARK in p[2][0]["name"]]
    for p in mine[:20]:
        a, b = p[1][0]["name"].split("/")[-1], p[2][0]["name"].split("/")[-1]
        print(f"  flicker: {a} | {b} at {[round(v, 2) for v in p[3]]}")
    with tempfile.TemporaryDirectory() as tmp:
        with open(os.path.join(tmp, "Placed.model.json"), "w", encoding="utf-8") as f:
            json.dump(tree, f)
        left, n = grounded.loose("Placed", rbx=tmp)
    loose = [p for p in left if MARK in p["name"]]
    for p in loose[:20]:
        mid = (p["lo"] + p["hi"]) / 2
        print(f"  loose: {p['name']} at ({mid[0]:.2f}, {mid[1]:.2f}, {mid[2]:.2f})")
    print(f"{label}: {len(mine)} flicker pairs and {len(loose)} loose parts with the counter "
          f"({len(pairs)} pairs and {len(left)} of {n} loose in all)")
    return len(mine) + len(loose)


def main():
    args = sys.argv[1:]
    opts = {"--rbx": grounded.RBX, "--plot-rbx": None, "--keep": None}
    for key in list(opts):
        if key in args:
            i = args.index(key)
            opts[key] = args[i + 1]
            del args[i:i + 2]
    rbx = opts["--rbx"]
    bad = 0
    for tier in range(0, 5):
        for ginger in (False, True):
            label = f"tier {tier}, {PLACES[tier]} places" + (", gingerbread" if ginger else "")
            tree = state(rbx, opts["--plot-rbx"] or rbx, tier, ginger)
            if opts["--keep"]:
                os.makedirs(opts["--keep"], exist_ok=True)
                name = f"CounterWall_T{tier}" + ("_Ginger" if ginger else "")
                with open(os.path.join(opts["--keep"], name + ".model.json"), "w", encoding="utf-8") as f:
                    json.dump(tree, f)
            bad += check(tree, label)
    print("every state is clean" if not bad else f"{bad} problems")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
