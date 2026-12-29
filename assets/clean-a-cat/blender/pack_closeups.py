"""The looks packs' close-ups in the Shop's Looks section (issue 5178): a pet showing off the pack it wears.

    python pack_closeups.py [--only StylishPack,RoyalPack] [--samples 96] [--out DIR]

Run from this folder with the bpy venv (library/areas/model/CONTEXT.md). Writes CleanACat_UI_PackCloseup_<Pack>.png,
512 px square. Drawn from the exported Part models the game loads (pack_previews.dressed), so the pet wears the pack's
own pieces and nothing else. What makes it a show picture and not a snapshot:

  1. the pet fills the frame, its head turned to the eye and its body side on, so back pieces show too
  2. rounded edges, a glossy skin, a warm key light and a coloured rim
  3. ink round the whole pet and thinner ink round each piece, from a second render with one flat colour per piece
  4. light rays in a strong colour the pet and its pieces stand out on, and a few sparkles on the pieces
"""
import argparse
import math
import os

import bpy
import mathutils
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter
from scipy import ndimage

import pack_previews as P
import rbx_render as R

SIZE, WORK = 512, 1024
INK = (45, 28, 52)                      # shop_cutout.INK, the Shop cards' outline
OUTER, INNER = 17, 5                    # ink, px of WORK

# pack: pet, body yaw, head yaw, head tilt, head lift, (zoom, shift right, shift up in frames, eye height), ray colours (deep, bright,
# middle), sparkles (x, y, reach)
LOOKS = {
    "StylishPack": ("Ooze", -42, -26, 5, 4, (1.0, 0, 0, 1.7), ("#1557E8", "#22B8FF", "#B8FBFF"), ((.90, .14, 60), (.10, .84, 48))),
    "RoyalPack": ("Nebula", -36, -18, 5, 9, (1.0, 0, 0, 0.8), ("#FF8A00", "#FFC21A", "#FFF6A8"), ((.88, .16, 60), (.10, .84, 48))),
    "AdventurePack": ("Tassel", -84, -24, 5, 9, (1.0, 0, 0, 1.1), ("#0FA34A", "#5BE03A", "#EEFF9A"), ((.90, .13, 56), (.10, .86, 44))),
    "DreamyPack": ("Starcoat", -62, -22, 5, 9, (1.0, 0, 0, 0.9), ("#7A22E8", "#C04CFF", "#FFC6FF"), ((.08, .12, 50), (.10, .86, 44))),
}


def turned(m, about, yaw, tilt=0, lift=0):
    """`m` turned about the point `about`: `yaw` round the upright, `tilt` round the way it looks, chin up by `lift`."""
    cy, sy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    ct, st = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
    cl, sl = math.cos(math.radians(lift)), math.sin(math.radians(lift))
    turn = np.eye(4)
    turn[:3, :3] = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[ct, -st, 0], [st, ct, 0], [0, 0, 1]]) @ np.array(
        [[1, 0, 0], [0, cl, -sl], [0, sl, cl]])
    to, back = np.eye(4), np.eye(4)
    to[:3, 3], back[:3, 3] = about, -np.asarray(about)
    return to @ turn @ back @ m


def posed(pack):
    """The dressed pet, its body at the body's yaw and its head, with what is worn on it, at the head's."""
    pet, body_yaw, head_yaw, tilt, lift = LOOKS[pack][:5]
    # no tail: behind the head it reads as one more thing in the pack
    parts = [p for p in P.dressed(pet, P.PACKS[pack][1]) if "_Tail" not in p["path"]]
    head = next(p for p in parts if "OutfitHead" in p["atts"])
    neck = head["m"][:3, 3] - np.array([0, head["size"][1] / 2, 0])
    wears = {piece: R.attrs("CleanACat_Outfit_" + piece).get("Wear", "Head") for piece in P.PACKS[pack][1]}
    out = []
    for p in parts:
        q = dict(p)
        words = p["path"] + "/" + p["name"]
        piece = next((k for k in wears if "Outfit_" + k in words), None)
        on_head = (wears[piece] != "Back") if piece else "_Head" in words
        m = p["m"]
        if on_head:
            # a collar turns with the head but stays level, so the lifted chin shows it
            low = piece is not None and wears[piece] in ("Neck", "Chest")
            m = turned(m, neck, head_yaw - body_yaw, 0 if low else tilt, 0 if low else lift)
        q["m"] = turned(m, (0, 0, 0), body_yaw)
        q["group"] = piece or ("Eye" if "_Eye" in words else "Head" if on_head else words.split("/")[-1])
        out.append(q)
    return out


def _mat(name, flat):
    mat = bpy.data.materials.new(name)
    nt = mat.node_tree
    info = nt.nodes.new("ShaderNodeObjectInfo")
    if flat:
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        glow = nt.nodes.new("ShaderNodeEmission")
        nt.links.new(info.outputs["Color"], glow.inputs["Color"])
        nt.links.new(glow.outputs[0], out.inputs["Surface"])
        return mat
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    nt.links.new(info.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.32
    bsdf.inputs["Coat Weight"].default_value = 0.5
    bsdf.inputs["Coat Roughness"].default_value = 0.12
    return mat


def _vivid(rgb, neon):
    """A part's colour, stronger: the game's soft pastels go pale at 60 px."""
    r = np.array(rgb, dtype=float)
    if neon:                                # a lit gold is a deep brown the game shows bright
        return (1.0, 0.74, 0.08) if r[0] > 0.615 else (1.0, 0.58, 0.04)
    grey = r.mean()
    if r.max() - r.min() < 0.06:
        return tuple(r)
    return tuple(np.clip(grey + (r - grey) * 1.35, 0, 1))


def _light(scene, name, kind, energy, colour, at, size=1.0):
    data = bpy.data.lights.new(name, kind)
    data.energy, data.color = energy, colour
    if kind == "AREA":
        data.size = size
    ob = bpy.data.objects.new(name, data)
    ob.location = at
    ob.rotation_euler = (mathutils.Vector((0, 0.3, 1.0)) - ob.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(ob)


def shoot(pack, path, samples):
    """Two renders on nothing: the pet, and the same view with one flat colour per piece."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    parts = [p for p in posed(pack) if p["alpha"] > 0.01]
    shiny, flat = _mat("shiny", False), _mat("flat", True)
    groups = sorted({p["group"] for p in parts})
    obs = []
    for i, p in enumerate(parts):
        size = p["size"].copy()
        if p["shape"] == "ball":
            size[:] = size.min()
        elif p["shape"] == "cyl":
            size[1] = size[2] = min(size[1], size[2])
        me = R._mesh_for(bpy, p["shape"]).copy()
        me.transform(mathutils.Matrix.Diagonal((*size, 1)))
        me.materials.append(shiny)
        ob = bpy.data.objects.new("part%d" % i, me)
        ob.matrix_world = mathutils.Matrix((R._SWAP @ p["m"]).tolist())
        ob.color = R._linear(_vivid(p["color"], p["neon"] and p["color"][0] < 0.7 and p["color"][2] < 0.3), 1)
        scene.collection.objects.link(ob)
        if p["shape"] in ("box", "cyl"):    # wedges meet edge to edge: rounded, they show grooves
            bev = ob.modifiers.new("round", "BEVEL")
            bev.width = min(0.035, float(size.min()) * 0.22)
            bev.segments = 3
            bev.limit_method = "ANGLE"
        obs.append((ob, groups.index(p["group"])))
    shown = [p for p in parts if p["group"] in ("Head", "Eye") or p["group"] in P.PACKS[pack][1]]
    lo, hi = P.bounds(shown)
    mid = (lo + hi) / 2
    zoom, right, up, high = LOOKS[pack][5]
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    tgt = mathutils.Vector((mid[0], -mid[2], mid[1]))
    cam.location = tgt + mathutils.Vector((0, 4.6, high))
    cam.rotation_euler = (tgt - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    bpy.context.view_layer.update()
    # the head and every piece fill the frame: where their corners fall sets the lens and the shift
    corners = [R._SWAP @ p["m"] @ np.array([*(p["size"] * k / 2), 1.0]) for p in shown
               for k in np.array(np.meshgrid([-1, 1], [-1, 1], [-1, 1])).T.reshape(-1, 3)]
    into = np.array(cam.matrix_world.inverted())
    seen = np.array([(into @ c)[:2] / -(into @ c)[2] for c in corners])
    left, top = seen.min(axis=0), seen.max(axis=0)
    wide = (top - left).max() * 1.10 / zoom
    cam.data.lens = 36 / wide
    cam.data.shift_x = float((left + top)[0] / 2 / wide) - right
    cam.data.shift_y = float((left + top)[1] / 2 / wide) - up
    _light(scene, "key", "AREA", 230, (1, .96, .88), (2.6, 3.4, 4.0), 1.6)
    _light(scene, "fill", "AREA", 70, (.80, .88, 1), (-3.4, 3.2, 1.4), 3)
    _light(scene, "rim", "AREA", 260, (1, .85, 1), (-2.6, -2.8, 3.4), 1.5)
    world = scene.world = bpy.data.worlds.new("w")
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (1, 1, 1, 1)
    bg.inputs["Strength"].default_value = 0.55
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = WORK
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    shots = []
    for kind in ("shiny", "flat"):
        scene.cycles.samples = samples if kind == "shiny" else 1
        scene.cycles.use_denoising = kind == "shiny"
        if kind == "flat":
            scene.render.filter_size = 0.01
            for ob, g in obs:
                ob.modifiers.clear()
                ob.data.materials[0] = flat
                ob.color = ((g % 5) / 4, (g // 5 % 5) / 4, 0.5, 1)
        scene.render.filepath = path + "." + kind + ".png"
        bpy.ops.render.render(write_still=True)
        shots.append(Image.open(scene.render.filepath).convert("RGBA").copy())
        os.remove(scene.render.filepath)
    return shots


def _rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], dtype=float)


def rays(deep, bright, middle, n=11):
    """Light rays from the middle, white hot there and deep at the corners."""
    ys, xs = np.mgrid[0:WORK, 0:WORK]
    dx, dy = xs - WORK / 2, ys - WORK * 0.52
    far = np.hypot(dx, dy) / (WORK * 0.7)
    wave = np.sin(np.arctan2(dy, dx) * n + 0.5)
    ray = np.clip(wave * (6 + 60 * far) * 0.5 + 0.5, 0, 1)[..., None]
    out = _rgb(deep) * (1 - ray) + _rgb(bright) * ray
    glow = np.clip(1.05 - far * 1.25, 0, 1)[..., None] ** 1.3
    out = out * (1 - glow) + _rgb(middle) * glow
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).convert("RGBA")


def _fat(mask, by):
    return Image.fromarray((np.clip(by + 0.5 - ndimage.distance_transform_edt(~mask), 0, 1) * 255).astype(np.uint8))


def sparkle(im, x, y, r):
    """A four-point star with ink round it."""
    x, y = x * WORK, y * WORK
    star = Image.new("L", im.size)
    pts = [(x + math.cos(a * math.pi / 4) * (r if a % 2 == 0 else r * .27),
            y + math.sin(a * math.pi / 4) * (r if a % 2 == 0 else r * .27)) for a in range(8)]
    ImageDraw.Draw(star).polygon(pts, fill=255)
    im.paste(INK + (255,), (0, 0), _fat(np.asarray(star) > 127, 9))
    im.paste((255, 255, 255, 255), (0, 0), star)


def finished(pack, path, samples):
    pet, ids = shoot(pack, path, samples)
    alpha = np.asarray(pet.getchannel("A")) > 127
    code = np.asarray(ids).astype(int)
    code = np.where(alpha, code[..., 0] // 32 * 100 + code[..., 1] // 32 + 1, 0)
    code = ndimage.median_filter(code, size=9)      # hairline gaps between a piece's own blocks are not edges
    edge = np.zeros_like(alpha)
    edge[:, 1:] |= code[:, 1:] != code[:, :-1]
    edge[1:] |= code[1:] != code[:-1]
    rgb = ImageEnhance.Color(pet.convert("RGB")).enhance(1.2)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.06).convert("RGBA")
    rgb.putalpha(pet.getchannel("A"))
    _, _, _, _, _, _, colours, stars = LOOKS[pack]
    im = rays(*colours)
    halo = _fat(alpha, OUTER + 16).filter(ImageFilter.GaussianBlur(14))
    im.paste((255, 255, 255, 255), (0, 0), halo.point(lambda v: int(v * .75)))
    im.paste(INK + (255,), (0, 0), _fat(alpha, OUTER))
    im.alpha_composite(rgb)
    im.paste(INK + (255,), (0, 0), ImageChops.multiply(_fat(edge, INNER / 2), pet.getchannel("A")))
    for s in stars:
        sparkle(im, *s)
    im.convert("RGB").resize((SIZE, SIZE), Image.LANCZOS).save(path, optimize=True)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default=",".join(LOOKS))
    ap.add_argument("--samples", type=int, default=96)
    ap.add_argument("--out", default=P.OUT)
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for pack in args.only.split(","):
        path = os.path.join(os.path.abspath(args.out), "CleanACat_UI_PackCloseup_%s.png" % pack)
        finished(pack, path, args.samples)
        print("wrote", path)
