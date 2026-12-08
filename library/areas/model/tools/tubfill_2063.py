"""Issue 2063: a Blender stand-in for the tub shot's light, before and after the fill light. Approximation only.

    python tubfill_2063.py <repo root> <Cat> <out.png> <fill watts> <world strength> <sun strength>
    (the PR's pictures: world 2.0, sun 3, fill 0 for before and 2000 for after)
"""
import math, sys, os
BL = os.path.join(os.path.abspath(sys.argv[1]), "assets", "clean-a-cat", "blender")
sys.path.insert(0, BL)
import numpy as np
import rbx_render as R

def scene_items(cat):
    return [R.item("CleanACat_Station_Tub", scale=1.3), R.item(f"CleanACat_Cat_{cat}_Sit", at=(0, 2.75, 0), scale=1.5)]

def render(cat, path, fill_w, world_strength, sun_e, size=420):
    import bpy, mathutils
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    mat = R._object_colour_material(bpy)
    meshes = {}
    for p in [q for g in scene_items(cat) for q in g]:
        if p["alpha"] <= 0.01:
            continue
        sz = p["size"].copy()
        if p["shape"] == "ball":
            sz[:] = sz.min()
        elif p["shape"] == "cyl":
            sz[1] = sz[2] = min(sz[1], sz[2])
        if p["shape"] not in meshes:
            meshes[p["shape"]] = R._mesh_for(bpy, p["shape"]); meshes[p["shape"]].materials.append(mat)
        ob = bpy.data.objects.new(p["name"] or "part", meshes[p["shape"]])
        ob.matrix_world = mathutils.Matrix((R._SWAP @ p["m"] @ np.diag([sz[0], sz[1], sz[2], 1.0])).tolist())
        ob.color = R._linear(p["color"], p["alpha"])
        scene.collection.objects.link(ob)
    # the scene's shot: pitch 38, about 7.5 studs from a look point 3.4 up; Roblox -Z (front) is Blender +Y
    d, pitch, look = 9.0, math.radians(38), (0, 3.6, 0)
    cam_from = (0, look[1] + d * math.sin(pitch), -d * math.cos(pitch))
    cd = bpy.data.cameras.new("cam"); cd.sensor_fit = "VERTICAL"; cd.angle = math.radians(50)
    cam = bpy.data.objects.new("cam", cd); scene.collection.objects.link(cam)
    eye = mathutils.Vector((cam_from[0], -cam_from[2], cam_from[1])); tgt = mathutils.Vector((look[0], -look[2], look[1]))
    cam.location = eye; cam.rotation_euler = (tgt - eye).to_track_quat("-Z", "Y").to_euler(); scene.camera = cam
    # sun high and behind the cat, as in the takes (the tub's top lit, the cat's face in its own shade)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = sun_e; sun.data.color = (1.0, 0.84, 0.72); sun.data.angle = math.radians(8)
    sun.rotation_euler = (math.radians(40), 0, math.radians(15))
    scene.collection.objects.link(sun)
    if fill_w > 0:
        fl = bpy.data.objects.new("fill", bpy.data.lights.new("fill", "POINT"))
        fl.data.energy = fill_w; fl.data.color = (1.0, 0.84, 0.72); fl.data.shadow_soft_size = 1.0
        fl.data.use_shadow = False
        fl.location = eye; scene.collection.objects.link(fl)
    w = bpy.data.worlds.new("w"); scene.world = w
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    amb = [c / 255 for c in (125, 128, 165)]
    bg.inputs["Color"].default_value = (*[x ** 2.2 for x in amb], 1); bg.inputs["Strength"].default_value = world_strength
    scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 16; scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"; scene.view_settings.exposure = -0.3
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.image_settings.file_format = "PNG"; scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

if __name__ == "__main__":
    cat, path, fill_w, ws, se = sys.argv[2], sys.argv[3], float(sys.argv[4]), float(sys.argv[5]), float(sys.argv[6])
    render(cat, path, fill_w, ws, se)
