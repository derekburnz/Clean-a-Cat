"""After a partial build (`build_all.py --only X`), put X's rows into exports/manifest.json and rewrite
exports/gates.md, which a partial build leaves alone (issue 2342). It builds each named asset again the way
build_all does, without writing its model or FBX, and replaces or adds its manifest row.

    cd assets/clean-a-cat/blender && ../../../.venv/bin/python ../../../library/areas/model/tools/manifest_row.py CleanACat_Prop_CodeStall [more names]

Not for cats (their rows carry coats and joints; run the full build for those). Needs bpy.
"""

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER = os.path.abspath(os.path.join(HERE, "..", "..", "..", "..", "assets", "clean-a-cat", "blender"))
sys.path.insert(0, BLENDER)

import build_all  # noqa: E402  (imports bpy first)
import common  # noqa: E402
import gates  # noqa: E402
import palette  # noqa: E402
import rbx_export  # noqa: E402


def main(names):
    out = os.path.join(build_all.ROOT, "assets", build_all.SLUG, "exports")
    path = os.path.join(out, "manifest.json")
    with open(path, encoding="utf-8") as f:
        manifest = json.load(f)
    assets = build_all.all_assets()
    common.reset_scene()
    mat = common.palette_material(os.path.join(out, palette.TEXTURE_NAME + ".png"))
    for name in names:
        if name.startswith("CleanACat_Cat_"):
            sys.exit(f"{name}: a cat's row needs the full build")
        fn, budget, module = assets[name]
        common.hide_all_meshes()
        objs = fn(mat)
        tris = common.tri_count(objs)
        lo, hi = common.bounds(objs)
        size = [round(v, 2) for v in (hi - lo)]
        old = next((e for e in manifest if e["name"] == name), {})
        rbx = os.path.join(build_all.ROOT, "assets", build_all.SLUG, "rbx", name + ".model.json")
        with open(rbx, encoding="utf-8") as f:
            parts = rbx_export.count_parts(json.load(f))     # the count build_all prints
        entry = {
            "name": name, "category": name.split("_")[1], "module": module,
            "objects": [o.name for o in objs], "triangles": tris, "budget": budget, "parts": parts,
            "size_studs": {"x": size[0], "y": size[1], "z": size[2]},
            "size_roblox": [size[0], size[2], size[1]],
            "pivot": "base center (floor contact)", "front": "-Z in Roblox, the LookVector (Blender -Y)",
            "gates": gates.check(objs, name, budget, tris, lo, hi, mat=mat),
        }
        if "preview" in old or os.path.exists(os.path.join(build_all.ROOT, "docs", "concepts", build_all.SLUG, "previews", name + ".png")):
            entry["preview"] = f"docs/concepts/{build_all.SLUG}/previews/{name}.png"
        at = next((i for i, e in enumerate(manifest) if e["name"] == name), None)
        if at is None:                                       # a new asset goes at the end; rows keep their order,
            manifest.append(entry)                           # so two model PRs do not reorder the file under each other
        else:
            manifest[at] = entry
        print(f"{name}: {tris} tris, {parts} parts, {'PASS' if entry['gates']['pass'] else 'FAIL'}")
    with open(path, "w") as f:
        json.dump(manifest, f, indent=1)
        f.write("\n")
    gates.write_report(os.path.join(out, "gates.md"), manifest, build_all.ROOT)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
