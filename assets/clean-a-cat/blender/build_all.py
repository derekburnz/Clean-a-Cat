"""Build every Clean a Cat model: FBX exports, Part-built Roblox models, the manifest, the gate report and sheets.

Run headless with the bpy pip module (no Blender install needed; Python 3.13, `pip install bpy==5.2.4`):

    python3 assets/clean-a-cat/blender/build_all.py                 # every asset
    python3 assets/clean-a-cat/blender/build_all.py --only Smudge   # name fragments, comma separated
    python3 assets/clean-a-cat/blender/build_all.py --render        # plus previews and sheets in docs/concepts

or inside Blender: blender -b -P assets/clean-a-cat/blender/build_all.py -- --render

Writes:
  assets/clean-a-cat/exports/<Name>.fbx     the mesh version (one palette material, UVs on swatch centres)
  assets/clean-a-cat/rbx/<Name>.model.json  the Part-built model Rojo syncs into ReplicatedStorage.Assets
  assets/clean-a-cat/exports/manifest.json  sizes, triangles, joints and coats per asset
  assets/clean-a-cat/exports/gates.md       PASS or FAIL per asset (exit 1 on a FAIL)
  docs/concepts/clean-a-cat/previews/       with --render: one preview per asset and the sheets

The framework (common, palette, rbx_export, rbx_zfight, gates, contact_sheet, cats) is ported from Derek's asset
library, derekburnz/Roblox-Asset-Library, models/blender-generators (the Cat Cafe generators), 2026-11-23.
"""

import argparse
import json
import math
import os
import sys
import traceback

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402,F401  (bpy first: it makes bmesh and mathutils importable)
from mathutils import Matrix, Vector  # noqa: E402

import advent  # noqa: E402
import group_stand  # noqa: E402
import free_pet_stand  # noqa: E402
import free_pet_sign  # noqa: E402
import backdoor  # noqa: E402
import builds  # noqa: E402
import hotel  # noqa: E402
import expedition  # noqa: E402
import leaderboards  # noqa: E402
import leaderboard_play  # noqa: E402
import backdrop  # noqa: E402
import boards  # noqa: E402
import build_props  # noqa: E402
import burrs  # noqa: E402
import busy_spa  # noqa: E402
import cats  # noqa: E402
import coat_table  # noqa: E402
import codes_stand  # noqa: E402
import ideas_board  # noqa: E402
import common  # noqa: E402
import contact_sheet  # noqa: E402
import crates  # noqa: E402
import wash_room  # noqa: E402
import pets  # noqa: E402
import gift  # noqa: E402
import town_gift  # noqa: E402
import garden  # noqa: E402
import townsfolk  # noqa: E402
import town  # noqa: E402
import town_props  # noqa: E402
import xmas  # noqa: E402
import overheads  # noqa: E402
import winter_dress  # noqa: E402
import sign_decor  # noqa: E402
import customers  # noqa: E402
import dirt  # noqa: E402
import feedback_stand  # noqa: E402
import foam_puffs  # noqa: E402
import stations  # noqa: E402
import tools  # noqa: E402
import vip  # noqa: E402
import worker_stations  # noqa: E402
import gates  # noqa: E402
import opening  # noqa: E402
import loaf  # noqa: E402
import palette  # noqa: E402
import plot  # noqa: E402
import props  # noqa: E402
import spa_counter  # noqa: E402
import glass_doors  # noqa: E402
import spa_props  # noqa: E402
import spa_staff  # noqa: E402
import npc_builder  # noqa: E402
import rbx_export  # noqa: E402
import rewards  # noqa: E402
import street  # noqa: E402
import outfits  # noqa: E402
import themes  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
SLUG = "clean-a-cat"


def all_assets():
    """name -> (builder(mat) -> objects, triangle budget, module name)."""
    out = {}
    for name, (fn, budget) in cats.ASSETS.items():
        out[name] = (fn, budget, "cats")
    for name, (fn, budget) in dirt.ASSETS.items():
        out[name] = (fn, budget, "dirt")
    for module in (stations, tools, props, plot, spa_props, customers, build_props, vip, street, rewards,
                   burrs, busy_spa, opening, loaf, backdrop, boards, foam_puffs, crates, townsfolk, spa_staff,
                   worker_stations, pets, gift, town_gift, garden, npc_builder, wash_room, backdoor, hotel, expedition, builds, outfits, themes, town, town_props, xmas,
                   overheads, advent, codes_stand, group_stand, free_pet_stand, free_pet_sign, leaderboards, feedback_stand, ideas_board, sign_decor, spa_counter,
                   glass_doors, leaderboard_play, winter_dress):                # last: a dress reads the Part model of the stall it lies on
        for name, (fn, budget) in module.ASSETS.items():
            out[name] = (fn, budget, module.__name__)
    return out


CAT_CHEST = {}       # (#3077) asset name -> its chest's front (y) under the chin, read from the built body


def cat_rbx_extras(name):
    """A cat's Part model carries Rarity and Scale attributes, a Carry Attachment in its Head part (where a carried
    thing or a name tag rests, above the ears) and a BowSlot Attachment there (where a bow goes, #14), so the game
    needs no manifest at runtime."""
    cat, _gold, body = cats.parse(name)
    spec = cats.spec_of(cat)
    k = cats.scale_of(spec, body)
    joints = cats.joints(spec, body)
    look = cats.loaf_look if body == "loaf" else Vector       # a loaf's head is turned, and its spots turn with it
    carry = Vector(joints["Head"]) + look(cats.carry_at(spec, body)) * k
    bow_spot, bow_tip = cats.bow_side(spec, body)     # the head's top corner, tipped (#764); it was the crown
    bow_turn = Matrix.Rotation(math.radians(bow_tip), 4, "Y")
    if body == "loaf":
        bow_turn = cats.loaf_look_matrix(4) @ bow_turn
    bow = Matrix.Translation(Vector(joints["Head"]) + look(bow_spot) * k) @ bow_turn
    attributes = {"Scale": {"Float64": float(spec.get("scale", 1.0))}, "Rarity": spec["rarity"], "Cat": cat}
    if spec.get("mascot"):                            # not a Cat Index cat (cats.EXTRA_CATS): the game must not list it
        attributes["Mascot"] = True
    if spec["rarity"] == "Special":                   # a special customer's cat (cats.SPECIAL_CATS): not in the Index
        attributes["Special"] = True
    if name.endswith(cats.LITE):                      # a light twin (cats.build_cat_lite): for cats seen across a room
        attributes["Lite"] = True
    if name.endswith(cats.SLEEP_SUFFIX):              # asleep in a hotel bed (cats.build_cat_sleep, #1050)
        attributes["Sleeping"] = True
    slot = props.slot(cat)
    if slot in ("Head", "Face"):                      # the game leaves a bow's `_Fan` off such a cat (BowFit): the
        attributes["HeadPiece"] = True                # Golden bow's fan would cross the head piece
    if slot in ("Head", "Face") and (body in cats.BUILT_BODIES or body == "loaf"):   # a head piece takes the crown
        shape = "walk" if body == "loaf" else body    # (#486): Carry goes above it, the bow on the head's front
        top = props.head_top(cat, spec, shape, cats.dims(spec, shape))   # corner. A loaf's head and head piece are
        carry.z = max(carry.z, joints["Head"][2] + (top + 0.03) * k)    # the walking cat's, tipped (#1138)
        at, turn = props.bow_corner(spec, shape, cat)
        attributes["BowScale"] = {"Float64": props.bow_scale(cat)}   # a smaller bow beside the head piece (#845)
        turn = turn.to_4x4()
        if body == "loaf":
            turn = cats.loaf_look_matrix(4) @ turn
        bow = Matrix.Translation(Vector(joints["Head"]) + look(Vector(at)) * k) @ turn
    extras = {"attachments": [("_Head", "Carry", Matrix.Translation(carry)), ("_Head", "BowSlot", bow)],
              "attributes": attributes}
    if cat in cats.OUTFIT_CATS and name == f"CleanACat_Cat_{cat}":   # the clean walking model only
        # (#3077) the page video's swap cats wear a pet accessory on top of their own head piece: the same
        # OutfitFace, OutfitChest (head) and OutfitBack (body) spots and OutfitScale a pet has (pets.pet_rbx_extras),
        # measured on this cat, so Spa/PetOutfit.put dresses it as it dresses a pet
        neck = Vector(joints["Head"])
        d = cats.dims(spec, body)
        face = neck + Vector((0.0, d["head"]["fy"], d["head"]["fz"])) * k
        (_bx, by0, bz0), (_bsx, _bsy, bsz) = d["body"]
        back = Vector((0.0, by0, bz0 + bsz / 2)) * k
        chest = Vector((0.0, CAT_CHEST.get(name, neck.y - 0.055 * k), neck.z))
        attributes["OutfitScale"] = {"Float64": round(k, 4)}
        extras["attachments"] += [("_Head", "OutfitFace", Matrix.Translation(face)),
                                  ("_Head", "OutfitChest", Matrix.Translation(chest)),
                                  ("_Body", "OutfitBack", Matrix.Translation(back))]
    if slot:                                          # built-in pieces (props.py): their slots, what each part follows
        rides = props.follows(slot)
        attributes["PropSlot"] = slot
        extras["part_attributes"] = {"_Prop": {"Follows": rides}, "_Prop_Glass": {"Follows": rides}}
        extras["nest"] = {"_Prop": "_Head", "_Prop_Glass": "_Head"} if rides == "Head" else {}
        slot2 = props.slot2(cat)
        if slot2:
            attributes["PropSlot2"] = slot2
            for sfx in ("_Prop2", "_Prop2_Glass"):
                extras["part_attributes"][sfx] = {"Follows": props.follows(slot2)}
                if props.follows(slot2) == "Head":
                    extras["nest"][sfx] = "_Head"
        for piece, host in props.PIECES.get(cat, {}).items():   # lit and tail pieces: inside their host's Model
            extras["nest"]["_" + piece] = "_" + host
            extras["part_attributes"]["_" + piece] = {"Follows": props.piece_follows(cat, piece)}
    return extras


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    p = argparse.ArgumentParser()
    p.add_argument("--out", default=os.path.join(ROOT, "assets", SLUG, "exports"))
    p.add_argument("--rbx", default=os.path.join(ROOT, "assets", SLUG, "rbx"))
    p.add_argument("--docs", default=os.path.join(ROOT, "docs", "concepts", SLUG))
    p.add_argument("--only", default="", help="comma list of name fragments to build")
    p.add_argument("--render", action="store_true", help="render a preview per asset and the sheets")
    p.add_argument("--samples", type=int, default=16)
    p.add_argument("--no-fbx", action="store_true", help="skip the FBX exports")
    return p.parse_args(argv)


def build_one(name, fn, budget, module, mat, args):
    """Build one asset: its Part model, FBX, gates and preview. Returns its manifest entry."""
    common.hide_all_meshes()
    built = fn(mat)
    objs, dnest, dattrs = built if isinstance(built, tuple) else (built, {}, {})
    cats.SLEEP = name.endswith(cats.SLEEP_SUFFIX)  # a sleeping cat's head spots follow its own head tip
    if name.startswith("CleanACat_Cat_"):          # (#3077) a swap cat's chest front, read as a pet's is
        cat_, _gold, body_ = cats.parse(name)
        if cat_ in cats.OUTFIT_CATS and name == f"CleanACat_Cat_{cat_}":
            spec_ = cats.spec_of(cat_)
            CAT_CHEST[name] = pets._chest_front(objs, name, Vector(cats.joints(spec_, "walk")["Head"]),
                                                cats.scale_of(spec_, "walk"))
    extra = cat_rbx_extras(name) if name.startswith("CleanACat_Cat_") else {}
    cats.SLEEP = False
    if name in stations.EXTRAS:
        extra = stations.EXTRAS[name]()
    if name in props.EXTRAS:
        extra = props.EXTRAS[name]()
    for maker in (tools, plot, spa_props, customers, build_props, street, busy_spa, opening, backdrop,
                  boards, crates, townsfolk, vip, spa_staff, worker_stations, pets, gift, town_gift,
                  garden, npc_builder, backdoor, hotel, expedition, builds, outfits, themes, town, town_props, xmas, overheads, advent,
                  codes_stand, group_stand, free_pet_stand, free_pet_sign, leaderboards, feedback_stand, ideas_board, sign_decor, spa_counter, glass_doors,
                  leaderboard_play, winter_dress):
        if name in maker.EXTRAS:
            extra = maker.EXTRAS[name]()
    if dnest or dattrs:                           # a dirty cat: blobs and tangles ride their piece (dirt.py)
        extra["nest"] = {**extra.get("nest", {}), **dnest}
        extra["attributes"] = {**extra.get("attributes", {}), **dattrs}
        if name in dirt.MODEL_ATTRS:              # each mud piece and tangle says its dirt level
            extra["model_attributes"] = {**extra.get("model_attributes", {}), **dirt.MODEL_ATTRS[name]}
    _rbx_path, parts = rbx_export.write_model(objs, name, args.rbx, **extra)
    if not args.no_fbx:
        common.export_asset(objs, name, args.out, glb=False)
    tris = common.tri_count(objs)
    lo, hi = common.bounds(objs)
    size = [round(v, 2) for v in (hi - lo)]
    entry = {
        "name": name, "category": name.split("_")[1], "module": module,
        "objects": [o.name for o in objs], "triangles": tris, "budget": budget, "parts": parts,
        "size_studs": {"x": size[0], "y": size[1], "z": size[2]},
        "size_roblox": [size[0], size[2], size[1]],
        "pivot": "base center (floor contact)", "front": "-Z in Roblox, the LookVector (Blender -Y)",
    }
    if name.startswith("CleanACat_Cat_"):
        cat, _g, body = cats.parse(name)
        spec = cats.spec_of(cat)
        entry.update(rarity=spec["rarity"], body=body, pattern=spec["pattern"], dirty="_Dirty" in name)
        if dnest or dattrs:
            entry["dirt"] = {"attributes": {k: (v["Float64"] if isinstance(v, dict) else v) for k, v in dattrs.items()},
                             "rides": {k.lstrip("_"): v.lstrip("_") for k, v in dnest.items()}}
        entry["coat"] = {f: {"swatch": sw, "hex": palette.SWATCHES[palette.idx(sw)][1]}
                         for f, sw in cats.coat(spec).items()}
        joints = cats.joints(spec, body)
        entry["joints_roblox"] = {j: common.to_roblox(p) for j, p in joints.items() if j != "Body"}
    g = gates.check(objs, name, budget, tris, lo, hi, mat=mat)
    entry["gates"] = g
    if args.render:
        path = os.path.join(args.docs, "previews", name + ".png")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        seen = [o for o in objs if not o.name.endswith(rbx_export.INVISIBLE_OBJECTS)]   # not a `_Barrier` box
        common.render_preview(seen, path, res=(480, 480), samples=args.samples)
        entry["preview"] = os.path.relpath(path, ROOT)
    print(f"{name}: {tris} tris, {parts} parts, {'PASS' if g['pass'] else 'FAIL ' + ', '.join(g['failed'])}")
    return entry


def main():
    args = parse_args()
    common.reset_scene()
    os.makedirs(args.out, exist_ok=True)
    png = os.path.join(args.out, palette.TEXTURE_NAME + ".png")
    palette.write_palette_png(png)
    mat = common.palette_material(png)
    wanted = [w.strip().lower() for w in args.only.split(",") if w.strip()]
    manifest, failed, crashed = [], [], []
    for name, (fn, budget, module) in all_assets().items():
        if wanted and not any(w in name.lower() for w in wanted):
            continue
        try:
            entry = build_one(name, fn, budget, module, mat, args)
        except Exception:                             # (#3138) one asset that cannot build is named, the rest go on
            cats.SLEEP = False
            traceback.print_exc()
            print(f"{name}: could not build, skipped (traceback above)")
            failed.append(name)
            crashed.append(name)
            continue
        if not entry["gates"]["pass"]:
            failed.append(name)
        manifest.append(entry)
    manifest.sort(key=lambda e: e["name"])
    if not wanted and not crashed:                    # a partial build (or one with a skipped asset) never rewrites
                                                      # the shared reports
        with open(os.path.join(args.out, "manifest.json"), "w") as f:
            json.dump(manifest, f, indent=1)
            f.write("\n")
        gates.write_report(os.path.join(args.out, "gates.md"), manifest, ROOT)
        print("coat table:", coat_table.write(args.rbx))
        if args.render:
            for made in contact_sheet.build_sheets(args.docs, [dict(e, preview=e["preview"]) for e in manifest]):
                print("sheet:", made)
    if failed:
        print("FAIL:", ", ".join(failed))
        sys.exit(1)


if __name__ == "__main__":
    main()
