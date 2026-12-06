"""Idle poses for the waiting cats (#1139). The owner, 2026-11-27: idle cats get "a mix of poses (sit, loaf, sleep,
stretch, wash a paw) in place of one". No new models: each pose turns the pieces every cat already has (Body, Head,
Tail, LegF1, LegF2, LegB1, LegB2; Eye1, Eye2, EarL, EarR ride the Head) about their own pivots, on the walking body
(`CleanACat_Cat_<Name>`, `_Dirty`) or the sitting body (`_Sit`, `_Dirty_Sit`). The pose angles are a first set from
Derek's asset library (models/blender-generators/poses.py, CAT_POSES), checked here on every kind, clean and dirty.

    python poses.py              writes ../rbx/CleanACat_IdlePoses.json (Rojo: ReplicatedStorage.Assets.CleanACat_IdlePoses)
    python poses.py --sheet DIR  also renders every pose on a light, a dark and a special cat, clean and dirty, to DIR

The table, read by Effects/CatPose and Effects/CatMotion (Motion-FX's files):
  poses.<pose>.body          "walk" or "sit": the model the pose is played on
  poses.<pose>.pieces.<P>    CFrame.Angles degrees (x, y, z) in Roblox axes, applied in the piece's own frame:
                             piece:PivotTo(rest * CFrame.Angles(rad(x), rad(y), rad(z))). Head first; its eyes, ears,
                             head piece, mud and tangles are Models inside it and turn with it. A leg's mud and claws
                             ride the leg the same way.
  poses.<pose>.tilt          {about = "hips", deg = {x, y, z}} or nil: the whole cat turns about the middle of the
                             LegB1 and LegB2 pivots (the stretch's chest-down bow)
  poses.<pose>.eyesShut      hold the blink shut (CatPose blink = 1)
  poses.<pose>.carrier       fits in a carrier and on a wash stand (lying or sitting, no taller than the rest pose)
  lift.<Cat>.<pose>          studs the whole cat moves up (negative: down) after the turns, at the model's built size,
                             so the lowest clean piece rests on what it stands on. Times the scale the game draws it
                             at (CatScale, CarryScale and the like). Dirty models use their clean twin's number; a mud
                             drip under the belly may then sit a little below the floor, out of sight.
Reduced Motion: hold one pose, no stretch.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402,F401
from mathutils import Euler, Matrix, Vector  # noqa: E402

import cats  # noqa: E402
import common  # noqa: E402
import dirt  # noqa: E402
import palette  # noqa: E402

LYING = {"LegF1": (90, 0, -30), "LegF2": (90, 0, 30), "LegB1": (-90, 0, 26), "LegB2": (-90, 0, -26)}
# Blender XYZ degrees about each piece's pivot (Z up, -Y the cat's front).
# rest=True: the table holds a lift per cat that sets it back on the floor.
POSES = {
    "stand": dict(body="walk", parts={}, carrier=False,
                  note="The walking body at rest."),
    "loaf": dict(body="walk", rest=True, parts=dict(LYING, Tail=(-38, 0, 30)), carrier=True,
                 note="Lying down, legs folded under and turned out so the paws show at the sides."),
    "sleep": dict(body="walk", rest=True, parts=dict(LYING, Head=(24, 0, 28), Tail=(-38, 0, 75)), eyes=True,
                  carrier=True, note="The loaf with the head down and turned, tail curled round the side, eyes shut."),
    "stretch": dict(body="walk", rest=True, tilt=(26, 0, 0), carrier=False,
                    parts={"LegF1": (-64, 0, 0), "LegF2": (-64, 0, 0), "LegB1": (-20, 0, 0), "LegB2": (-20, 0, 0),
                           "Head": (-30, 0, 0), "Tail": (12, 0, 0)},
                    note="The play bow: front legs reached forward, chest down, rump and tail up, head raised."),
    "sit": dict(body="sit", parts={}, carrier=True, note="The sitting body at rest."),
    "lick": dict(body="sit", parts={"LegF1": (-128, -14, 0), "Head": (16, 0, 14)}, carrier=True,
                 note="Washing a paw: the left front paw up at the mouth, head tipped down to it."),
    "doze": dict(body="sit", parts={"Head": (34, 0, 10), "Tail": (0, 0, 40)}, eyes=True, carrier=True,
                 note="Sitting asleep: head nodded forward, tail round the paws, eyes shut."),
}
NAMES = (*cats.ROSTER, *cats.EXTRA_CATS, *cats.NEW_COATS, *cats.SPECIAL_CATS)
SINK = 0.01                     # how far the lowest clean piece may sit in the floor: no gap shows under a paw
TO_RBX = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))   # Blender (x, y, z) -> Roblox (-x, z, y)
OUT = os.path.join(HERE, "..", "rbx", "CleanACat_IdlePoses.json")


def _euler(a):
    return Euler([math.radians(v) for v in a], "XYZ")


def roblox_deg(a):
    """Blender XYZ degrees -> CFrame.Angles degrees (x, y, z) in Roblox axes (CFrame.Angles is Rx * Ry * Rz)."""
    R = TO_RBX @ _euler(a).to_matrix() @ TO_RBX.transposed()
    return [round(math.degrees(v), 2) + 0.0 for v in R.to_euler("ZYX")]


def _about(p, a):
    p = Vector(p)
    return Matrix.Translation(p) @ _euler(a).to_matrix().to_4x4() @ Matrix.Translation(-p)


def _piece(ob, base, nest):
    suf = ob.name[len(base):]
    for _ in range(5):
        if suf not in nest:
            break
        suf = nest[suf]
    if ob.get("rides"):
        suf = "_" + ob["rides"]
    return suf.lstrip("_")


def hips(spec, body):
    J = cats.joints(spec, body)
    return (Vector(J["LegB1"]) + Vector(J["LegB2"])) / 2


def pose(objs, base, nest, spec, name, lift=0.0):
    """Put a built cat in a pose in place; returns the lowest point of what is shown."""
    p = POSES[name]
    bpy.context.view_layer.update()
    J = cats.joints(spec, p["body"])
    tilt = _about(hips(spec, p["body"]), p["tilt"]) if p.get("tilt") else Matrix.Identity(4)
    turn = {k: _about(J[k], a) for k, a in p["parts"].items()}
    up = Matrix.Translation((0, 0, lift))
    for ob in objs:
        pc = _piece(ob, base, nest)
        M = up @ tilt
        if pc == "Head" or pc in cats.HEAD_PIECES:
            M = M @ turn.get("Head", Matrix.Identity(4))
        elif pc in turn:
            M = M @ turn[pc]
        ob.matrix_world = M @ ob.matrix_world
    bpy.context.view_layer.update()
    return min((ob.matrix_world @ v.co).z for ob in objs if ob.type == "MESH" and not ob.hide_render
               for v in ob.data.vertices)


def _clear():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for me in list(bpy.data.meshes):
        if not me.users:
            bpy.data.meshes.remove(me)
    common.PRIMS.clear()


def build(name, mat, body, dirty, base):
    if dirty:
        objs, nest, _ = dirt.build_dirty(name, mat, body, base=base)
        return objs, nest
    return cats.build_cat(name, mat, base=base, body=body), {}


def table(mat):
    lift = {}
    for name in NAMES:
        spec = cats.spec_of(name)
        lift[name] = {}
        for pn, p in POSES.items():
            _clear()
            base = f"P_{name}_{pn}"
            objs, nest = build(name, mat, p["body"], False, base)
            low = pose(objs, base, nest, spec, pn)
            lift[name][pn] = round(-low - SINK, 3) if p.get("rest") else 0.0
            print(f"{name:11s} {pn:8s} lift {lift[name][pn]:+.3f}")
    return {
        "note": "Idle poses (#1139), written by assets/clean-a-cat/blender/poses.py; see its docstring.",
        "poses": {pn: {k: v for k, v in {
            "body": p["body"],
            "pieces": {k: roblox_deg(a) for k, a in p["parts"].items()},
            "tilt": {"about": "hips", "deg": roblox_deg(p["tilt"])} if p.get("tilt") else None,
            "eyesShut": bool(p.get("eyes")),
            "carrier": p["carrier"],
        }.items() if v is not None} for pn, p in POSES.items()},
        "lift": lift,
    }


def sheet(mat, data, out, kinds=(("Toffee", False), ("Inky", True), ("Phoenix", False), ("Jade", True))):
    import contact_sheet
    paths = []
    for name, dirty in kinds:
        spec = cats.spec_of(name)
        for pn, p in POSES.items():
            _clear()
            base = f"S_{name}_{pn}"
            objs, nest = build(name, mat, p["body"], dirty, base)
            pose(objs, base, nest, spec, pn, data["lift"][name][pn])
            path = os.path.join(out, f"{name}_{'dirty' if dirty else 'clean'}_{pn}.png")
            common.render_preview([o for o in objs if not o.hide_render], path, res=(320, 320), samples=12,
                                  azimuth=60, elevation=12)
            paths.append(path)
    return contact_sheet.sheet(paths, os.path.join(out, "idle-poses-sheet.png"), cols=len(POSES), factor=1)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    png = os.path.join(HERE, "..", "exports", palette.TEXTURE_NAME + ".png")
    common.reset_scene()
    mat = common.palette_material(png)
    data = table(mat)
    with open(OUT, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")
    print("wrote", os.path.relpath(OUT, HERE))
    if "--sheet" in argv:
        out = argv[argv.index("--sheet") + 1]
        os.makedirs(out, exist_ok=True)
        print("sheet:", sheet(mat, data, out))


if __name__ == "__main__":
    main()
