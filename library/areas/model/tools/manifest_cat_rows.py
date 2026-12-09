"""Put the rows of a partial cat build into exports/manifest.json and rewrite exports/gates.md (issue 2627).

`build_all.py --only <Fragment>` leaves the manifest and the gate report alone, and `manifest_row.py` is not for the
cats, whose rows carry coat, joint and dirt fields that only build_all.py's main loop writes. This runs that same
loop (`build_all.main`, so the Part models, FBX files and previews are written as by a normal partial build), takes
each row as the loop hands it to the gates, puts it in the manifest in place of the old row of that name and
writes the report again from the whole manifest.

Run from assets/clean-a-cat/blender with the bpy venv, with build_all.py's own arguments:
    python ../../../library/areas/model/tools/manifest_cat_rows.py --only Moonstag --render
"""

import json
import os
import sys

sys.path.insert(0, os.getcwd())
import build_all  # noqa: E402
import gates  # noqa: E402

rows = []
check = gates.check


def keep(*a, **kw):
    rows.append(sys._getframe(1).f_locals["entry"])        # main's row: it gets its gates and preview after this
    return check(*a, **kw)


def main():
    if "--only" not in sys.argv:
        sys.exit("a full build writes the manifest itself: pass --only")
    gates.check = keep
    try:
        build_all.main()
    finally:
        gates.check = check
    out = os.path.join(build_all.ROOT, "assets", build_all.SLUG, "exports")
    path = os.path.join(out, "manifest.json")
    with open(path, encoding="utf-8") as f:
        manifest = json.load(f)
    old = {e["name"]: i for i, e in enumerate(manifest)}
    for row in rows:                                       # the manifest keeps its own order: a small diff
        if row["name"] not in old:
            sys.exit(f"{row['name']} has no row yet: a new cat needs a full build")
        if "preview" not in row and "preview" in manifest[old[row["name"]]]:
            row["preview"] = manifest[old[row["name"]]]["preview"]
        manifest[old[row["name"]]] = row
    with open(path, "w") as f:
        json.dump(manifest, f, indent=1)
        f.write("\n")
    gates.write_report(os.path.join(out, "gates.md"), manifest, build_all.ROOT)
    print(f"{len(rows)} rows put in the manifest ({len(manifest)} assets)")


if __name__ == "__main__":
    main()
