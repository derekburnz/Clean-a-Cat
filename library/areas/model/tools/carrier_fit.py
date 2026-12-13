"""Which dirty cats poke into a carrier's shell when they ride in it (issue 3035).

    python carrier_fit.py [Carrier ...] [--scale 0.55]

Run from assets/clean-a-cat/blender with the bpy venv (rbx_render needs numpy only, not bpy, for this). Each cat is
put on the carrier's CatSeat at the carrier's CatScale (or --scale) as FigureService.packCat does; points spread
through each of its parts are tested against every part of the carrier's shell over the cushion (the gate left out).
Prints the cats that touch the shell, special cats marked, since they ride in the open Royal carrier. A cat's feet
in the cushion are not counted (the shell starts 0.4 up).
"""

import argparse
import glob
import os
import sys

import numpy as np

sys.path.insert(0, os.getcwd())
import rbx_render as R  # noqa: E402

SPECIAL = {"Bathtile", "Sherbet", "Stardust", "Rosette", "Prism", "Jade", "Phoenix", "Moonstag", "Djinn", "WhiteTiger"}


def grid(p, n=4):
    s = p["size"] / 2
    ax = [np.linspace(-s[i] * 0.95, s[i] * 0.95, n) for i in range(3)]
    pts = np.array([[x, y, z, 1] for x in ax[0] for y in ax[1] for z in ax[2]])
    return (p["m"] @ pts.T).T[:, :3]


def inside(p, pts):
    q = (np.linalg.inv(p["m"]) @ np.c_[pts, np.ones(len(pts))].T).T[:, :3]
    return np.all(np.abs(q) < p["size"] / 2 - 1e-3, axis=1)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("carriers", nargs="*",
                    default=["CleanACat_Prop_Carrier", "CleanACat_Prop_CarrierSky", "CleanACat_Prop_CarrierButter"])
    ap.add_argument("--scale", type=float, default=None)
    args = ap.parse_args()
    files = sorted(glob.glob(os.path.join(R.RBX, "CleanACat_Cat_*_Dirty.model.json")))
    for car in args.carriers:
        parts = R.placed(car)
        seat_part = next(p for p in parts if "CatSeat" in p["atts"])
        seat = (seat_part["m"] @ seat_part["atts"]["CatSeat"])[:3, 3]
        k = args.scale or R.attrs(car).get("CatScale", 0.8)
        shell = [p for p in parts if p["alpha"] > 0.01 and p["m"][1, 3] > 0.4 and "Door" not in p["path"]]
        bad = []
        for f in files:
            n = os.path.basename(f)[: -len(".model.json")]
            cat = [p for p in R.placed(n, at=tuple(seat), scale=k * R.attrs(n).get("Scale", 1.0)) if p["alpha"] > 0.01]
            pts = np.vstack([grid(p) for p in cat])
            hit = np.zeros(len(pts), bool)
            for s in shell:
                hit |= inside(s, pts)
            if hit.any():
                kind = n[len("CleanACat_Cat_"):-len("_Dirty")]
                bad.append(kind + (" (special)" if kind in SPECIAL else ""))
        print(f"{car} at CatScale {k}: {len(bad)} of {len(files)} cats touch the shell", bad)


if __name__ == "__main__":
    main()
