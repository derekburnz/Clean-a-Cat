"""Tangles and fluff check: python furcheck.py <module dir> <out dir> <tag>. Env CATS=Muffin,Inky,Rosette BODY=sit
MORE=1 adds two three quarter pictures of the brushed cats (issue 4125). SAMPLES=16 and ONLY=brushed draw faster.
Three cats a picture at most, or the wide picture cuts their heads off."""
import sys, os
sys.path.insert(0, sys.argv[1])
import bpy
from mathutils import Matrix, Vector
import common, palette, cats, scenes, dirt
out, tag = sys.argv[2], sys.argv[3]
png = os.path.join(out, palette.TEXTURE_NAME + ".png")
common.reset_scene(); palette.write_palette_png(png)
mat = common.palette_material(png)
names = os.environ.get("CATS", "Muffin,Inky,Rosette").split(",")
body = os.environ.get("BODY", "sit")
dirty, brushed = [], []
for row, coll in ((0, dirty), (1, brushed)):
    for c, name in enumerate(names):
        objs, nest, attrs = dirt.build_dirty(name, mat, body)
        P = Matrix.Translation(Vector((c * 1.7, row * 0.0, 0)))
        for o in objs:
            o.matrix_world = P @ o.matrix_basis
            n = o.name
            if row == 0:
                o.hide_render = "_Fluff" in n or "_Claw" in n or "_Lather" in n
            else:                                      # the brushed cat: the hidden lather coat (#2075) stays hidden
                o.hide_render = "_Mud" in n or "_Tangle" in n or "_Claw" in n or "_Lather" in n
            if "_Fluff" in n:                          # Roblox draws a puff as a smooth Sphere mesh, not as facets
                for poly in o.data.polygons:
                    poly.use_smooth = True
            o.name = f"R{row}C{c}_{n}"
        coll += [o for o in objs if not o.hide_render]
        if row == 0:
            for o in objs: o.location.z += 0
bpy.context.view_layer.update()
cx = 1.7 * (len(names) - 1) / 2
W = (int(640 * len(names)), 640)
SAMPLES = int(os.environ.get("SAMPLES", "32"))
ONLY = os.environ.get("ONLY")                        # "brushed" or "dirty": draw only those pictures
for label, objs in (("dirty", dirty), ("brushed", brushed)):
    if ONLY and label != ONLY:
        continue
    others = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    # front close (tub close up), then the play camera: high and three quarter
    scenes.shot(objs, f"{out}/{tag}-{label}-front.png", (cx, -26.0, 2.0), (cx, 0.0, 0.85), 150, res=W, samples=SAMPLES)
    scenes.shot(objs, f"{out}/{tag}-{label}-play.png", (cx + 9, -17.0, 11.0), (cx, 0.0, 0.95), 100, res=W, samples=SAMPLES)
    if label == "brushed" and os.environ.get("MORE"):  # issue 4125: three quarter from each side, at chest height
        scenes.shot(objs, f"{out}/{tag}-{label}-left.png", (cx - 16, -20.0, 3.0), (cx, 0.0, 0.85), 150, res=W, samples=SAMPLES)
        scenes.shot(objs, f"{out}/{tag}-{label}-right.png", (cx + 16, -20.0, 3.0), (cx, 0.0, 0.85), 150, res=W, samples=SAMPLES)
