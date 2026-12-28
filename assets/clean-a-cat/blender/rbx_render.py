"""Render the Part-built models (assets/clean-a-cat/rbx/*.model.json) as the game puts them together, in Blender.

The generators' own previews draw the Blender build. This draws what Roblox gets: every Part from the .model.json,
placed and scaled the way the game does it (Model:ScaleTo about the pivot, a bow on the head's BowSlot as
Spa/BowFit.luau puts it), so sizes can be compared across cats and across the places a cat sits (issue 1749).

Shapes: a Block, a Ball (its smallest side), a Cylinder along its X, a WedgePart and a SpecialMesh Sphere (the
ellipsoid filling the part). Roblox +Y is Blender +Z and Roblox -Z (a model's front) is Blender -Y.

As a module:
    import rbx_render as R
    scene = [R.item("CleanACat_Cat_Suds_Sit", at=(0, 0, 0), scale=1.5, bow="BowPink")]
    R.render(scene, "out.png", width=1600, height=700)

Run with the bpy venv (see README.md). Needs numpy.
"""

import json
import math
import os

import numpy as np

import palette

HERE = os.path.dirname(os.path.abspath(__file__))
RBX = os.path.join(HERE, "..", "rbx")

_cache = {}


def load(name):
    if name not in _cache:
        with open(os.path.join(RBX, name + ".model.json"), encoding="utf-8") as f:
            _cache[name] = json.load(f)
    return _cache[name]


def attrs(name):
    out = {}
    for k, v in (load(name).get("attributes") or {}).items():
        out[k] = list(v.values())[0] if isinstance(v, dict) and len(v) == 1 else v
    return out


def _m(cf):
    cf = cf.get("CFrame", cf)
    m = np.eye(4)
    m[:3, :3] = np.array(cf["orientation"], dtype=float)
    m[:3, 3] = cf["position"]
    return m


def _num(v, default=0.0):
    if isinstance(v, dict):
        v = list(v.values())[0]
    return float(v) if v is not None else default


def parts(node, path="", out=None):
    """Every Part and WedgePart under `node`: place (4x4), size, colour, transparency, shape and Attachments."""
    out = [] if out is None else out
    name = node.get("name") or ""
    cls = node.get("className")
    if cls in ("Part", "WedgePart"):
        p = node["properties"]
        kids = node.get("children", [])
        mesh = [c for c in kids if c.get("className") == "SpecialMesh"]
        shape = "wedge" if cls == "WedgePart" else {"Cylinder": "cyl", "Ball": "ball"}.get(p.get("Shape"), "box")
        mscale = np.ones(3)
        if mesh and mesh[0]["properties"].get("MeshType") == "Sphere":
            shape = "ell"
            if "Scale" in mesh[0]["properties"]:
                s = mesh[0]["properties"]["Scale"]
                mscale = np.array(s.get("Vector3", s) if isinstance(s, dict) else s, dtype=float)
        col = p.get("Color", [0.6, 0.6, 0.6])
        col = col.get("Color3", col) if isinstance(col, dict) else col
        if p.get("Material") == "Neon":                  # a lit gold is a deep colour that the game shows bright
            col = next((palette.hex_to_rgb(shown) for deep, shown in palette.LIT_SHOWN.items()
                        if max(abs(a - b) for a, b in zip(col, palette.hex_to_rgb(deep))) < 0.003), col)
        out.append(dict(
            path=path, name=name, m=_m(p["CFrame"]), size=np.array(p["Size"], dtype=float) * mscale,
            color=tuple(col), alpha=1.0 - _num(p.get("Transparency"), 0.0), shape=shape,
            neon=p.get("Material") == "Neon",
            atts={c["name"]: _m(c["properties"]["CFrame"]) for c in kids if c.get("className") == "Attachment"},
        ))
    for c in node.get("children", []):
        parts(c, path + "/" + name if cls == "Model" else path, out)
    return out


def _scale_about(m, k, about):
    out = m.copy()
    out[:3, 3] = about + (m[:3, 3] - about) * k
    return out


def placed(name, at=(0, 0, 0), yaw=0.0, scale=1.0):
    """The model's parts with its pivot (the origin in every generated file) moved to `at` (Roblox studs), turned
    `yaw` degrees about Y and scaled `scale` about the pivot, as Model:PivotTo and Model:ScaleTo do."""
    turn = np.eye(4)
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    turn[:3, :3] = [[c, 0, s], [0, 1, 0], [-s, 0, c]]
    turn[:3, 3] = at
    out = []
    for p in parts(load(name)):
        q = dict(p)
        q["m"] = turn @ _scale_about(p["m"], scale, np.zeros(3))
        q["size"] = p["size"] * scale
        out.append(q)
    return out


def bow_on(cat_parts, cat_name, bow_id, scale):
    """A bow placed as Spa/BowFit.luau does: scaled by the cat's Scale attribute, `scale` and its BowScale, its
    BowSlot on the head's BowSlot, the _Fan left off a cat with a head piece."""
    a = attrs(cat_name)
    k = a.get("Scale", 1.0) * scale * a.get("BowScale", 1.0)
    head = next((p for p in cat_parts if "BowSlot" in p["atts"]), None)
    asset = "CleanACat_Bow_" + (bow_id[3:] if bow_id.startswith("Bow") else bow_id)
    bow = [p for p in placed(asset, scale=k) if not (a.get("HeadPiece") and ("_Fan" in p["path"] or "_Fan" in p["name"]))]
    base = next((p for p in bow if "BowSlot" in p["atts"]), None)
    if head is None or base is None:
        return []
    target = head["m"] @ head["atts"]["BowSlot"]
    own = base["m"] @ base["atts"]["BowSlot"]
    fit = target @ np.linalg.inv(own)
    for p in bow:
        p["m"] = fit @ p["m"]
    return bow


def item(name, at=(0, 0, 0), yaw=0.0, scale=1.0, bow=None):
    ps = placed(name, at, yaw, scale)
    if bow:
        ps += bow_on(ps, name, bow, scale)
    return ps


def box(at, size, color=(0.85, 0.85, 0.85), alpha=1.0):
    """A plain block (a floor, a stand-in avatar), centred at `at`."""
    m = np.eye(4)
    m[:3, 3] = at
    return [dict(path="", name="box", m=m, size=np.array(size, dtype=float), color=color, alpha=alpha, shape="box",
                 neon=False, atts={})]


# Roblox (x, y, z) -> Blender (x, -z, y)
_SWAP = np.array([[1, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1]], dtype=float)


def _mesh_for(bpy, shape):
    key = "rbx_" + shape
    if key in bpy.data.meshes:
        return bpy.data.meshes[key]
    import bmesh
    bm = bmesh.new()
    if shape == "box":
        bmesh.ops.create_cube(bm, size=1.0)
    elif shape in ("ball", "ell"):
        bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=12, radius=0.5)
    elif shape == "cyl":   # along Roblox X
        bmesh.ops.create_cone(bm, cap_ends=True, segments=20, radius1=0.5, radius2=0.5, depth=1.0)
        bmesh.ops.rotate(bm, verts=bm.verts, matrix=__import__("mathutils").Matrix.Rotation(math.pi / 2, 3, "Y"))
    elif shape == "wedge":
        # Roblox WedgePart: full bottom, full back (+Z), the slope from the back's top down to the front's bottom
        v = [(-.5, -.5, -.5), (.5, -.5, -.5), (.5, -.5, .5), (-.5, -.5, .5), (-.5, .5, .5), (.5, .5, .5)]
        vs = [bm.verts.new(c) for c in v]
        for f in ((0, 1, 2, 3), (3, 2, 5, 4), (0, 4, 5, 1), (0, 3, 4), (1, 5, 2)):
            bm.faces.new([vs[i] for i in f])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(key)
    bm.to_mesh(me)
    bm.free()
    if shape in ("ball", "ell", "cyl"):
        for poly in me.polygons:
            poly.use_smooth = True
    return me


def _linear(color, alpha):
    """A Roblox Color3 (sRGB) as the linear colour Blender's object colour takes."""
    return (*[c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in color], alpha)


def _object_colour_material(bpy):
    mat = bpy.data.materials.get("rbx_object_colour")
    if mat:
        return mat
    mat = bpy.data.materials.new("rbx_object_colour")
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    info = nt.nodes.new("ShaderNodeObjectInfo")
    nt.links.new(info.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(info.outputs["Alpha"], bsdf.inputs["Alpha"])
    bsdf.inputs["Roughness"].default_value = 0.6
    return mat


def render(items, path, width=1600, height=800, cam_from=(0, 6, -14), look_at=(0, 2, 0), ortho=None, lens=50,
           samples=24):
    """Draw `items` (lists of parts from item()/box()) to `path` with Cycles on the CPU, from `cam_from` towards
    `look_at` (Roblox studs). `ortho` is the orthographic scale in studs (None: perspective with `lens` mm)."""
    import bpy
    import mathutils
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    mat = _object_colour_material(bpy)
    meshes = {}
    for p in [q for group in items for q in group]:
        if p["alpha"] <= 0.01:
            continue
        size = p["size"].copy()
        if p["shape"] == "ball":
            size[:] = size.min()
        elif p["shape"] == "cyl":
            size[1] = size[2] = min(size[1], size[2])
        if p["shape"] not in meshes:
            meshes[p["shape"]] = _mesh_for(bpy, p["shape"])
            meshes[p["shape"]].materials.append(mat)
        ob = bpy.data.objects.new(p["name"] or "part", meshes[p["shape"]])
        ob.matrix_world = mathutils.Matrix((_SWAP @ p["m"] @ np.diag([size[0], size[1], size[2], 1.0])).tolist())
        ob.color = _linear(p["color"], p["alpha"])
        if p.get("open"):  # seen, but lets the light through (a ceiling over a lit room)
            ob.visible_shadow = ob.visible_diffuse = False
        scene.collection.objects.link(ob)
    cam_data = bpy.data.cameras.new("cam")
    if ortho:
        cam_data.type = "ORTHO"
        cam_data.ortho_scale = ortho
    else:
        cam_data.lens = lens
    cam_data.clip_end = 1000
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    eye = mathutils.Vector((cam_from[0], -cam_from[2], cam_from[1]))
    tgt = mathutils.Vector((look_at[0], -look_at[2], look_at[1]))
    cam.location = eye
    cam.rotation_euler = (tgt - eye).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.0
    sun.data.angle = math.radians(8)
    sun.rotation_euler = (math.radians(50), math.radians(-20), math.radians(-30))
    scene.collection.objects.link(sun)
    world = bpy.data.worlds.new("w")
    scene.world = world
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.85, 0.86, 0.9, 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = width, height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path
