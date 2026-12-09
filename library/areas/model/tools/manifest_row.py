"""Put one prop's row into exports/manifest.json and rewrite exports/gates.md after a partial build (issue 2340).

`build_all.py --only <Fragment>` leaves the manifest and the gate report alone, so a new prop's rows were added by
hand each time. This builds the named props the way build_all does (the Part model, the gates and, with --render,
the preview), puts each row in the manifest in place of an old row of that name (or after the nearest name that
sorts before it) and writes the report again from the whole manifest.

For props, areas and stations: an asset whose extras come from its own module's EXTRAS. Not for the cats, whose
rows carry coat and joint fields that only build_all.py writes.

Run from assets/clean-a-cat/blender with the bpy venv:
    python ../../../library/areas/model/tools/manifest_row.py CleanACat_Prop_GroupStand [--render]
"""

import json
import os
import sys
import types

sys.path.insert(0, os.getcwd())
import build_all  # noqa: E402
import common  # noqa: E402
import gates  # noqa: E402
import palette  # noqa: E402
import rbx_export  # noqa: E402


def extras_for(name):
    extra = {}
    for mod in vars(build_all).values():
        if isinstance(mod, types.ModuleType) and name in getattr(mod, "EXTRAS", {}):
            extra = mod.EXTRAS[name]()
    return extra


def row(name, mat, render):
    fn, budget, module = build_all.all_assets()[name]
    common.hide_all_meshes()
    objs = fn(mat)
    out = os.path.join(build_all.ROOT, "assets", build_all.SLUG)
    _path, parts = rbx_export.write_model(objs, name, os.path.join(out, "rbx"), **extras_for(name))
    tris = common.tri_count(objs)
    lo, hi = common.bounds(objs)
    size = [round(v, 2) for v in (hi - lo)]
    entry = {"name": name, "category": name.split("_")[1], "module": module, "objects": [o.name for o in objs],
             "triangles": tris, "budget": budget, "parts": parts,
             "size_studs": {"x": size[0], "y": size[1], "z": size[2]}, "size_roblox": [size[0], size[2], size[1]],
             "pivot": "base center (floor contact)", "front": "-Z in Roblox, the LookVector (Blender -Y)",
             "gates": gates.check(objs, name, budget, tris, lo, hi, mat=mat)}
    if render:
        path = os.path.join(build_all.ROOT, "docs", "concepts", build_all.SLUG, "previews", name + ".png")
        seen = [o for o in objs if not o.name.endswith(rbx_export.INVISIBLE_OBJECTS)]   # not a `_Barrier` box
        common.render_preview(seen, path, res=(480, 480), samples=16)
        entry["preview"] = os.path.relpath(path, build_all.ROOT)
    return entry


def main(argv):
    names = [a for a in argv if not a.startswith("--")]
    if not names:
        sys.exit(__doc__)
    if any(n.startswith("CleanACat_Cat_") for n in names):
        sys.exit("not for cats: their rows come from build_all.py")
    exports = os.path.join(build_all.ROOT, "assets", build_all.SLUG, "exports")
    common.reset_scene()
    png = os.path.join(exports, palette.TEXTURE_NAME + ".png")
    palette.write_palette_png(png)
    mat = common.palette_material(png)
    path = os.path.join(exports, "manifest.json")
    with open(path) as f:
        manifest = json.load(f)
    failed = []
    for name in names:
        entry = row(name, mat, "--render" in argv)
        old = next((i for i, e in enumerate(manifest) if e["name"] == name), None)
        if old is not None and "preview" in manifest[old]:
            entry.setdefault("preview", manifest[old]["preview"])           # without --render the old picture stays
        if old is not None:
            manifest[old] = entry
        else:
            before = [i for i, e in enumerate(manifest) if e["name"] < name]      # after the nearest name before it
            manifest.insert(max(before, key=lambda i: manifest[i]["name"]) + 1 if before else 0, entry)
        g = entry["gates"]
        print(f"{name}: {entry['triangles']} tris, {entry['parts']} parts, "
              f"{'PASS' if g['pass'] else 'FAIL ' + ', '.join(g['failed'])}")
        if not g["pass"]:
            failed.append(name)
    with open(path, "w") as f:
        json.dump(manifest, f, indent=1)
        f.write("\n")
    gates.write_report(os.path.join(exports, "gates.md"), manifest, build_all.ROOT)
    if failed:
        sys.exit(1)


if __name__ == "__main__":
    main(sys.argv[1:])
