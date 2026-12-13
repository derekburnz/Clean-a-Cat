"""Do the pet accessories fit every pet? (issue 2994: Face and Back pieces, and the new Neck pieces)

Dresses every pet (assets/clean-a-cat/rbx/CleanACat_Pet_*.model.json) in each accessory the way Spa/PetOutfit.luau
does: the accessory's OutfitSlot on the pet's Outfit<Wear> Attachment, a Face or Back piece scaled by the pet's
OutfitScale about that slot, a Back piece in place of the pet's own back piece (`_Prop2`), a Head piece in place of
its head piece (`_Prop`). Each dressed pet is written to a scratch folder as one model, then:

  * held     grounded.py's walk (with the pet as the base): every accessory part touches a held part
  * flicker  rbx_zfight.find on the dressed model: no new coplanar pair between the accessory and the pet
  * buried   how deep any accessory part's corner goes inside a pet Block (an arm sunk into the head is fine up to
             SINK; deeper means it pokes through the fur somewhere else). Not for Neck and Chest pieces: a collar's
             ring runs through the head and body by design, as every collar's does. Nor for a ball (a SpecialMesh
             sphere) whose middle is outside the pet's Blocks: only a cap of it sits in the fur, and its box corners
             are not on it (the Cool cap's dome on the crown read 0.11 deep, though no point of it leaves the head
             below the crown; #3048).

By default every outfit (assets/clean-a-cat/rbx/CleanACat_Outfit_*.model.json), so a new pet or outfit is checked
against all of them (#3048: the older collars and scarves were never run and flickered on 30 pets).

    python3 library/areas/model/tools/accessory_fit.py [--only RoundSpecs,FairyWings] [--pets Clover,Blaze]
                                                         [--cats swap|Stardust,Prism] [--out /tmp/fit]

--cats checks cats that carry the same spots (#3077: the page video's swap cats, cats.OUTFIT_CATS) instead of pets.

Ends "every accessory fits every pet" and exits 0, or lists the problems and exits 1. Needs numpy.
"""

import argparse
import copy
import glob
import json
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
RBX = os.path.join(ROOT, "assets", "clean-a-cat", "rbx")
BLENDER = os.path.join(ROOT, "assets", "clean-a-cat", "blender")
sys.path.insert(0, HERE)
sys.path.insert(0, BLENDER)

import grounded  # noqa: E402
import rbx_zfight  # noqa: E402

# (#3077) the page video's swap cats, as cats.OUTFIT_CATS lists them (no bpy here to import cats)
SWAP_CATS = ("Phoenix", "Prism", "Djinn", "Moonstag", "Stardust", "WhiteTiger", "Rosette", "Bathtile")
SINK = 0.09                    # studs at pet size: the deepest an accessory corner may sit inside a pet Block


def outfits():
    """Every outfit's name after the prefix, sorted."""
    return sorted(os.path.basename(f)[len("CleanACat_Outfit_"):-len(".model.json")]
                  for f in glob.glob(os.path.join(RBX, "CleanACat_Outfit_*.model.json")))


def _m(cf):
    cf = cf.get("CFrame", cf)
    m = np.eye(4)
    m[:3, :3] = np.array(cf["orientation"], dtype=float)
    m[:3, 3] = cf["position"]
    return m


def _cf(m):
    return {"CFrame": {"position": [round(float(v), 5) for v in m[:3, 3]],
                       "orientation": [[round(float(v), 6) for v in row] for row in m[:3, :3]]}}


def _attr(v):
    return list(v.values())[0] if isinstance(v, dict) and len(v) == 1 else v


def _walk_parts(node, out):
    for c in node.get("children", []):
        if c.get("className") in ("Part", "WedgePart"):
            out.append(c)
        _walk_parts(c, out)
    return out


def _slot(tree, name):
    """World matrix of the Attachment `name` under any Part of `tree`."""
    for p in _walk_parts(tree, []):
        for c in p.get("children", []):
            if c.get("className") == "Attachment" and c.get("name") == name:
                return _m(p["properties"]["CFrame"]) @ _m(c["properties"]["CFrame"])
    return None


def dress(pet_name, acc_name):
    pet = json.load(open(os.path.join(RBX, pet_name + ".model.json")))
    acc = json.load(open(os.path.join(RBX, acc_name + ".model.json")))
    wear = _attr(acc["attributes"].get("Wear", "Head"))
    target = _slot(pet, "Outfit" + wear)
    own = _slot(acc, "OutfitSlot")
    if target is None or own is None:
        raise SystemExit(f"{pet_name} or {acc_name} has no slot for {wear}")
    k = float(_attr(pet["attributes"].get("OutfitScale", 1.0))) if wear in ("Face", "Back") else 1.0
    drop = {"Head": "_Prop", "Back": "_Prop2"}.get(wear)

    def keep(node):
        node["children"] = [c for c in node.get("children", [])
                            if not (c.get("className") == "Model" and drop and c.get("name", "").endswith(drop))]
        for c in node["children"]:
            keep(c)
    keep(pet)
    S = np.eye(4)
    S[:3, :3] *= k
    T = target @ S @ np.linalg.inv(own)
    for p in _walk_parts(acc, []):
        m = _m(p["properties"]["CFrame"])
        new = T @ m
        R = new[:3, :3] / k
        out = np.eye(4)
        out[:3, :3] = R
        out[:3, 3] = new[:3, 3]
        p["properties"]["CFrame"] = _cf(out)
        p["properties"]["Size"] = [v * k for v in p["properties"]["Size"]]
        for c in p.get("children", []):
            if c.get("className") == "Attachment":
                a = _m(c["properties"]["CFrame"])
                a[:3, 3] *= k
                c["properties"]["CFrame"] = _cf(a)
        p.setdefault("attributes", {})["Accessory"] = True
    acc["name"] = "Accessory"
    acc["attributes"] = {"Accessory": True}
    pet["children"].append(acc)
    return pet, wear


def _corners(p):
    m = _m(p["properties"]["CFrame"])
    h = np.array(p["properties"]["Size"]) / 2
    pts = [m[:3, 3]]
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                pts.append(m[:3, 3] + m[:3, :3] @ (h * (sx, sy, sz)))
    return pts


def _depth(q, p):
    """How deep point q is inside Block p (negative when outside)."""
    m = _m(p["properties"]["CFrame"])
    h = np.array(p["properties"]["Size"]) / 2
    local = m[:3, :3].T @ (q - m[:3, 3])
    return float(np.min(h - np.abs(local)))


def buried(tree):
    accs = [p for p in _walk_parts(tree, []) if (p.get("attributes") or {}).get("Accessory")]
    pets = [p for p in _walk_parts(tree, []) if not (p.get("attributes") or {}).get("Accessory")
            and p.get("className") == "Part" and p["properties"].get("Shape", "Block") == "Block"
            and not any(c.get("className") == "SpecialMesh" for c in p.get("children", []))]
    worst = (0.0, None, None)
    for a in accs:
        ball = any(c.get("className") == "SpecialMesh" for c in a.get("children", []))
        if ball and all(_depth(_m(a["properties"]["CFrame"])[:3, 3], p) <= 0 for p in pets):
            continue
        for q in _corners(a):
            for p in pets:
                d = _depth(q, p)
                if d > worst[0]:
                    worst = (d, a["name"], p["name"])
    return worst


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="", help="outfit names, comma separated (default: every outfit)")
    ap.add_argument("--pets", default="")
    ap.add_argument("--cats", default="", help="(#3077) cats with accessory spots instead of pets, comma separated "
                    "(Stardust,Prism) or 'swap' for the page video's swap cats (cats.OUTFIT_CATS)")
    ap.add_argument("--out", default="/tmp/accessory_fit")
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)
    pets = sorted(os.path.basename(f)[:-11] for f in glob.glob(os.path.join(RBX, "CleanACat_Pet_*.model.json")))
    if args.pets:
        want = args.pets.split(",")
        pets = [p for p in pets if p.split("_")[-1] in want]
    if args.cats:
        want = SWAP_CATS if args.cats == "swap" else tuple(args.cats.split(","))
        pets = ["CleanACat_Cat_" + c for c in want]
    problems = []
    for acc in (args.only.split(",") if args.only else outfits()):
        acc_name = "CleanACat_Outfit_" + acc
        for pet in pets:
            tree, wear = dress(pet, acc_name)
            name = f"Fit_{acc}_{pet.split('_')[-1]}"
            with open(os.path.join(args.out, name + ".model.json"), "w") as f:
                json.dump(tree, f)
            path = os.path.join(args.out, name + ".model.json")
            for n in grounded.loose(name, rbx=args.out)[0]:
                if "Accessory" in n["name"]:
                    problems.append(f"{acc} on {pet}: loose {n["name"]}")
            found, _count, glass = rbx_zfight.check(path, [])
            for _area, f1, f2, c, _n in found:
                if "Accessory" in str(f1[0]) or "Accessory" in str(f2[0]):
                    problems.append(f"{acc} on {pet}: flicker at ({c[0]:.2f}, {c[1]:.2f}, {c[2]:.2f}) "
                                    f"{rbx_zfight._short(f1[0])} / {rbx_zfight._short(f2[0])}")
            d, a, p = buried(tree) if wear in ("Face", "Back", "Head") else (0.0, None, None)
            if d > SINK:
                problems.append(f"{acc} on {pet}: {a} goes {d:.2f} into {p}")
        print(f"{acc}: dressed {len(pets)} pets")
    if problems:
        print("\n".join(problems))
        sys.exit(1)
    print("every accessory fits every pet")


if __name__ == "__main__":
    main()
