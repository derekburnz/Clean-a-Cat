"""The Roblox event page picture for Winter Bells (#2280): the snowy town ring at night as the game shows it, with
the big lit tree, the string lights, falling snow, winter townsfolk, rare cats, and pets in the event's limited time outfits round Jingle, the event pet.

    python event_picture.py <out folder> [--draft]

Draws what Roblox gets: the Part-built models from ../rbx (CleanACat_Area_TownRing with CleanACat_Area_TownWinter
laid over it at the same pivot, as PlotService.refreshWinter does), under the game's night look (Effects/Sky.luau
NIGHT, #2174) with Neon parts glowing. Then Pillow adds the night sky, the glow round the bulbs, the falling snow
(Effects/WinterFx.luau), the event's name and our small logo. Only things the event really has; no counts, no
prices. 1920 by 1080, the tree in the middle, nothing that matters in the bottom edge (Roblox can cover it).

Writes CleanACat_Event_Winter.png (and -400.png, the small size check). Run with the bpy venv (README.md).
Every picture goes through Review-QA's image gate; the event page is the owner's.
"""

import math
import os
import random
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import rbx_render as R  # noqa: E402

W, H = 1920, 1080
NAME = "CleanACat_Event_Winter"
CAM_FROM = (0.0, 3.3, -95.0)   # just over the cats' heads on the south side, far enough for the whole tree
LOOK_AT = (0.0, 20.0, 0.0)
LENS = 26.0

# Who stands in front: (asset, x, z, yaw towards the camera, scale, outfit). One row on the snow south of the
# square: pets in the Winter Bells outfits (the event shop's limited time things) round Jingle, the event pet, and
# two rare cats. Behind them the townsfolk in their Winter Bells looks. Every foot is put on the ground under it.
CAST = (
    ("CleanACat_Pet_Jingle", 0.0, -78.4, 0, 1.5, "KnitScarf"),
    ("CleanACat_Pet_Halo", -2.9, -78.1, 8, 1.5, "ElfHat"),
    ("CleanACat_Pet_Dragon", 2.9, -78.1, -8, 1.5, "ReindeerAntlers"),
    ("CleanACat_Cat_Glacier_Sit", -5.8, -77.8, 12, 2.0, None),
    ("CleanACat_Cat_Peppermint_Sit", 5.8, -77.8, -12, 2.0, None),
    ("CleanACat_Pet_King", -8.7, -78.1, 16, 1.5, "SnowflakeCollar"),
    ("CleanACat_Pet_Solstice", 8.7, -78.1, -16, 1.5, "SantaHat"),
    ("CleanACat_NPC_Townsfolk_MoWinter", -7.4, -72.0, 14, 1.0, None),
    ("CleanACat_NPC_Townsfolk_BeaWinter", 7.4, -72.0, -14, 1.0, None),
    ("CleanACat_NPC_Townsfolk_PipWinter", -12.4, -73.0, 24, 1.0, None),
    ("CleanACat_NPC_Townsfolk_TheoWinter", 12.4, -73.0, -24, 1.0, None),
)


def dressed(name, outfit):
    """The model's parts at its own pivot, wearing `outfit` the way Spa/PetOutfit.luau puts it on: the outfit's
    OutfitSlot on the head's OutfitHead or OutfitNeck, a Head outfit in place of the pet's own head prop."""
    ps = R.placed(name)
    if not outfit:
        return ps
    asset = "CleanACat_Outfit_" + outfit
    wear = R.attrs(asset).get("Wear", "Head")
    head = next(p for p in ps if "Outfit" + wear in p["atts"])
    if wear == "Head":
        ps = [p for p in ps if "_Prop" not in p["path"] and "_Prop" not in p["name"]]
    fit = R.placed(asset)
    base = next(p for p in fit if "OutfitSlot" in p["atts"])
    move = head["m"] @ head["atts"]["Outfit" + wear] @ np.linalg.inv(base["m"] @ base["atts"]["OutfitSlot"])
    for p in fit:
        p["m"] = move @ p["m"]
    return ps + fit


def stand(ps, x, z, yaw, k, ground):
    """Scale `ps` by k about the pivot, turn it and put its lowest point on `ground` at (x, z)."""
    turn = np.eye(4)
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    turn[:3, :3] = [[c, 0, s], [0, 1, 0], [-s, 0, c]]
    low = 1e9
    for p in ps:
        p["m"] = turn @ R._scale_about(p["m"], k, np.zeros(3))
        p["size"] = p["size"] * k
        if p["alpha"] > 0.35:
            half = np.abs(p["m"][1, :3]) @ (p["size"] / 2)   # the part's box, half its height in the world
            low = min(low, p["m"][1, 3] - half)
    for p in ps:
        p["m"][:3, 3] += (x, ground - low, z)
    return ps


def town_items():
    hide = ("Barrier", "Bubbles", "Screen")   # walls nobody sees, the fountain's bubbles stop in winter
    ring = [p for p in R.item("CleanACat_Area_TownRing") if not any(k in p["name"] for k in hide)]
    return [ring, R.item("CleanACat_Area_TownWinter")]


def render_raw(path, draft=False):
    """The scene on a clear background, night lit, Neon parts as lights."""
    import bpy
    import mathutils
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene

    def material(key, glow):
        mat = bpy.data.materials.new(key)
        nt = mat.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        info = nt.nodes.new("ShaderNodeObjectInfo")
        nt.links.new(info.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.7
        if glow:
            nt.links.new(info.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = glow
        return mat

    mats = {False: material("flat", 0.0), True: material("neon", 1.9)}
    meshes = {}

    def add(p):
        if p["alpha"] <= 0.35:
            return
        size = p["size"].copy()
        if p["shape"] == "ball":
            size[:] = size.min()
        elif p["shape"] == "cyl":
            size[1] = size[2] = min(size[1], size[2])
        key = (p["shape"], bool(p["neon"]))
        if key not in meshes:
            me = R._mesh_for(bpy, p["shape"]).copy()
            me.materials.clear()
            me.materials.append(mats[key[1]])
            meshes[key] = me
        ob = bpy.data.objects.new(p["name"] or "part", meshes[key])
        ob.matrix_world = mathutils.Matrix((R._SWAP @ p["m"] @ np.diag([size[0], size[1], size[2], 1.0])).tolist())
        ob.color = R._linear(p["color"], 1.0)
        scene.collection.objects.link(ob)

    for group in town_items():
        for p in group:
            add(p)
    # the ground under each of the cast: a ray straight down onto the town as built
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    held = []   # added after the last ray, so no ray lands on a neighbour
    for name, x, z, yaw, k, outfit in CAST:
        hit, where, *_ = scene.ray_cast(deps, mathutils.Vector((x, -z, 5.0)), mathutils.Vector((0, 0, -1)))
        if not hit:
            raise SystemExit("no ground under " + name)
        stood = stand(dressed(name, outfit), x, z, yaw, k, where.z)
        # the floating gate (skill blender-asset-qa): the lowest part must touch the ground under it
        worst = 9.0
        for p in stood:
            bottom = p["m"][1, 3] - np.abs(p["m"][1, :3]) @ (p["size"] / 2)
            if p["alpha"] > 0.35 and bottom < where.z + 0.05:
                ok, under, *_ = scene.ray_cast(deps, mathutils.Vector((p["m"][0, 3], -p["m"][2, 3], 5.0)),
                                               mathutils.Vector((0, 0, -1)))
                worst = min(worst, abs(bottom - under.z) if ok else 9.0)
        print("grounded", name, "ground", round(where.z, 2), "foot gap", round(worst, 3))
        if worst > 0.01:
            raise SystemExit(name + " floats or sinks: " + str(round(worst, 3)))
        held.extend(stood)
    for p in held:
        add(p)

    def at(v):
        return mathutils.Vector((v[0], -v[2], v[1]))

    cam_data = bpy.data.cameras.new("cam")
    cam_data.lens = LENS
    cam_data.clip_end = 2000
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.location = at(CAM_FROM)
    cam.rotation_euler = (at(LOOK_AT) - at(CAM_FROM)).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    def light(kind, name, energy, color, where=None, rot=None, **kw):
        data = bpy.data.lights.new(name, kind)
        data.energy = energy
        data.color = color
        for k, v in kw.items():
            setattr(data, k, v)
        ob = bpy.data.objects.new(name, data)
        if where:
            ob.location = at(where)
        if rot:
            ob.rotation_euler = [math.radians(a) for a in rot]
        scene.collection.objects.link(ob)

    # the moon from the back left (rim on the tree and the snow), a soft fill from the camera so faces read, and the
    # tree's own warm light on the square
    light("SUN", "moon", 1.6, (0.62, 0.7, 1.0), rot=(58, 0, 215), angle=math.radians(6))
    light("SUN", "fill", 0.45, (0.86, 0.8, 1.0), rot=(72, 0, -8), angle=math.radians(30))
    light("POINT", "tree", 9000, (1.0, 0.82, 0.55), where=(0, 18, -30), shadow_soft_size=6)
    light("POINT", "faces", 450, (1.0, 0.9, 0.82), where=(0, 9, -93), shadow_soft_size=4)

    world = bpy.data.worlds.new("w")
    scene.world = world
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.13, 0.13, 0.42, 1)   # Sky.NIGHT's ambient, blue and purple
    bg.inputs["Strength"].default_value = 1.0
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 12 if draft else 96
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    k = 0.5 if draft else 1.0
    scene.render.resolution_x, scene.render.resolution_y = int(W * k), int(H * k)
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path


def night_sky(size, seed=12):
    """Deep blue to purple to a pink glow at the horizon, stars and a big soft moon (Sky.NIGHT)."""
    from PIL import Image, ImageDraw, ImageFilter
    w, h = size
    top, mid, low = np.array((22, 20, 74.0)), np.array((70, 52, 150.0)), np.array((214, 128, 196.0))
    t = np.linspace(0, 1, h)[:, None]
    rows = np.where(t < 0.55, top + (mid - top) * (t / 0.55), mid + (low - mid) * ((t - 0.55) / 0.45))
    sky = Image.fromarray(np.repeat(rows[:, None, :], w, axis=1).astype("uint8"), "RGB").convert("RGBA")
    rnd = random.Random(seed)
    stars = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(stars)
    for _ in range(260):
        x, y = rnd.uniform(0, w), rnd.uniform(0, h * 0.62)
        r = rnd.choice((1.2, 1.4, 1.8, 2.4, 3.2)) * w / 1920
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 250, 235, rnd.randint(150, 255)))
    sky.alpha_composite(stars.filter(ImageFilter.GaussianBlur(4 * w / 1920)))
    sky.alpha_composite(stars)
    moon = Image.new("RGBA", size, (0, 0, 0, 0))
    mx, my, mr = w * 0.84, h * 0.2, h * 0.085
    ImageDraw.Draw(moon).ellipse((mx - mr, my - mr, mx + mr, my + mr), fill=(255, 248, 226, 255))
    halo = moon.filter(ImageFilter.GaussianBlur(mr * 0.9))
    sky.alpha_composite(halo)
    sky.alpha_composite(halo)
    sky.alpha_composite(moon)
    return sky


def bloom(im, cut=205, radius=(6, 18, 44), gain=(0.9, 0.7, 0.55)):
    """A soft glow round everything bright (the bulbs, the star, the moon)."""
    from PIL import Image, ImageChops, ImageFilter
    rgb = im.convert("RGB")
    a = np.asarray(rgb).astype("float32")
    peak = a.max(axis=2, keepdims=True)
    sat = peak - a.min(axis=2, keepdims=True)
    # bright and coloured (a bulb), or very bright (the star and the moon); white snow alone does not glow
    keep = np.clip((peak - cut) / (255 - cut), 0, 1) * np.clip(sat / 70 + (peak > 250) * 0.4, 0, 1)
    hot = Image.fromarray((a * keep).astype("uint8"), "RGB")
    out = rgb
    k = im.width / 1920
    for r, g in zip(radius, gain):
        layer = hot.filter(ImageFilter.GaussianBlur(r * k)).point(lambda v, g=g: min(255, int(v * g * 2.2)))
        out = ImageChops.screen(out, layer)
    return out.convert("RGBA")


def snowfall(size, seed=5):
    """Soft flakes drifting down, bigger and blurrier near the camera."""
    from PIL import Image, ImageDraw, ImageFilter
    w, h = size
    rnd = random.Random(seed)
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    for count, r0, r1, blur, alpha in ((260, 1.6, 3.2, 0.8, 215), (90, 3.5, 6.5, 1.8, 200), (26, 9, 16, 5.5, 150)):
        layer = Image.new("RGBA", size, (255, 255, 255, 0))
        d = ImageDraw.Draw(layer)
        for _ in range(count):
            x, y, r = rnd.uniform(0, w), rnd.uniform(0, h), rnd.uniform(r0, r1) * w / 1920
            if blur > 3 and abs(x - w / 2) < w * 0.2 and y > h * 0.45:
                continue   # no big flake over the faces in the middle
            d.ellipse((x - r, y - r * 1.08, x + r, y + r * 1.08), fill=(255, 255, 255, alpha))
        out.alpha_composite(layer.filter(ImageFilter.GaussianBlur(blur * w / 1920)))
    return out


def compose(raw_path, out_dir):
    from PIL import Image, ImageDraw, ImageFilter
    import store_compose as sc
    raw = Image.open(raw_path).convert("RGBA").resize((W, H), Image.LANCZOS)
    im = night_sky((W, H))
    # a warm halo behind the tree's top so the star reads against the sky
    halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse((W * 0.5 - 300, H * 0.02, W * 0.5 + 300, H * 0.62), fill=(255, 206, 150, 70))
    im.alpha_composite(halo.filter(ImageFilter.GaussianBlur(120)))
    im.alpha_composite(raw)
    im = bloom(im)
    from PIL import ImageEnhance
    im = ImageEnhance.Color(ImageEnhance.Contrast(im.convert("RGB")).enhance(1.08)).enhance(1.15).convert("RGBA")
    # darker corners pull the eye to the tree
    vig = Image.new("L", (W, H), 0)
    ImageDraw.Draw(vig).ellipse((-W * 0.18, -H * 0.3, W * 1.18, H * 1.25), fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(220))
    dark = Image.new("RGBA", (W, H), (14, 10, 46, 255))
    im = Image.composite(im, Image.blend(im, dark, 0.5), vig)
    im.alpha_composite(snowfall((W, H)))
    # the event's name, big, top left; our logo small under it. Both off the bottom edge.
    title = sc.fit(sc.title_block(int(W * 0.5), lines=(("WINTER", (255, 255, 255), (232, 64, 84)),
                                                       ("BELLS", (255, 232, 130), (232, 64, 84))), tilt=4),
                   W * 0.3, H * 0.44)
    im.alpha_composite(title, (int(W * 0.035), int(H * 0.05)))
    logo = sc.fit(sc.title_block(int(W * 0.3), lines=(("CLEAN A CAT", (255, 255, 255), (255, 132, 180)),), tilt=0),
                  W * 0.17, H * 0.08)
    im.alpha_composite(logo, (int(W * 0.035) + (title.width - logo.width) // 2, int(H * 0.05) + title.height + 6))
    os.makedirs(out_dir, exist_ok=True)
    out = os.path.join(out_dir, NAME + ".png")
    im.convert("RGB").save(out, optimize=True)
    im.convert("RGB").resize((400, 225), Image.LANCZOS).save(os.path.join(out_dir, NAME + "-400.png"))
    print(out, os.path.getsize(out) // 1024, "KB")
    return out


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    out_dir = args[0] if args else os.path.join(HERE, "..", "store", "event")
    draft = "--draft" in sys.argv
    raw = os.path.join(out_dir, "raw-event-winter.png")
    os.makedirs(out_dir, exist_ok=True)
    if "--compose-only" not in sys.argv:
        render_raw(raw, draft)
    compose(raw, out_dir)
