"""Pictures of the models for the screens (#127): cat portraits and item icons, on see-through backgrounds.

    python ui_renders.py <raw folder> [--only word,word]

Runs in Blender's Python (bpy). Writes one raw PNG per picture, twice the final size, then `ui_compose.py` (plain
Python with Pillow) trims them, adds the ink outline and writes the finals and the check sheet:

  portrait_<Cat>.png, portrait_<Cat>_Dirty.png   head and shoulders of every roster cat, sitting, clean and muddy
  portrait_Helper.png, _Helper2, _Helper3        each helper look in its bath cap, same crop as the cats
  portrait_Staff_<Name>.png                      each member of the human staff and the builder as a smooth bust
                                                 (staff_busts.py, #1036): the head whole, the apron down to its paw
  shop_<Item>.png                                the Robux shop's card pictures (shop_art.py, #1030)
  portrait_Pet_<Name>.png                        each crate pet's face with its head piece (#883)
  portrait_PetWhole_<Name>.png                   each crate pet whole, framed on its own size, for a round frame
                                                 (#3511): wings, fans and tall crowns never cut off
  bowworn_<Colour><Look>.png                     each bow as a cat wears it, seen as a portrait sees it (#4165), for
                                                 the game to draw over a clean portrait; Golden also without its fan
  bowworn_places (no picture)                    where each cat's portrait wears that bow: writes the game's
                                                 src/shared/BowWornPlaces.luau
  icon_<Model name without CleanACat_>.png       one three-quarter picture of each model in ICONS
  pin_Town<Station>.png                          each Bubble Square station for its pin on the town map (#2048):
                                                 the station by itself from the front right, one look at a time
  icon_Customer_<Name>.png, icon_Visitor_<Name>.png   head and shoulders of each customer and rare visitor look, on
                                                 the stand-in block figure (the game's customers are R15 rigs)

One camera rule for every icon (from the front right, a little above) and one light setup, so the set reads as a
family. The camera has no perspective, so a picture is framed exactly on its model. Nothing is uploaded: the
ui-designer decides what goes into `assets/clean-a-cat/ui/`.
"""

import contextlib
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import build_all  # noqa: E402
import busy_spa  # noqa: E402
import cats  # noqa: E402
import common  # noqa: E402
import crates  # noqa: E402
import customers  # noqa: E402
import dirt  # noqa: E402
import feedback_stand  # noqa: E402
import gift  # noqa: E402
import palette  # noqa: E402
import pets  # noqa: E402
import scenes  # noqa: E402
import shop_art  # noqa: E402
import buy_art  # noqa: E402
import expedition_art  # noqa: E402
import staff_busts  # noqa: E402
import townsfolk  # noqa: E402

PORTRAIT_RAW, ICON_RAW = 1024, 512
PORTRAIT_VIEW = (16, 6)            # azimuth and elevation, degrees: nearly face on, so both eyes show
ICON_VIEW = (35, 24)
# model -> (azimuth, elevation) where the family view hides what the thing is; None for the family view
# (the coin stack is seen a little lower than the family view so its tops stay gold and the tall pile stands
# clear; the dryer from the side so its hood, pole and stool sit side by side; the bench from above so its three
# mats show)
ICONS = {
    "CleanACat_Tool_Sponge": None, "CleanACat_Tool_SpongeBubble": None, "CleanACat_Tool_SpongeGolden": None,
    "CleanACat_Tool_Brush": None, "CleanACat_Tool_BrushFluffy": None, "CleanACat_Tool_BrushGolden": None,
    "CleanACat_Tool_ShowerRain": None, "CleanACat_Tool_ShowerGolden": None, "CleanACat_Prop_StarPhoto": (20, 12), "CleanACat_Tool_Shower": None, "CleanACat_Tool_Comb": (-62, 16),
    "CleanACat_Tool_Tweezers": None, "CleanACat_Tool_Towel": None, "CleanACat_Tool_Clipper": (-55, 18),
    "CleanACat_Tool_Dryer": (-50, 16), "CleanACat_Tool_Shampoo": (20, 14), "CleanACat_Station_BubbleBath": (28, 26),
    "CleanACat_Station_Tub": (28, 26), "CleanACat_Station_Pawdicure": (28, 26),
    "CleanACat_Station_WashStandJo": (-24, 26), "CleanACat_Station_WashStandSam": (-24, 26),
    "CleanACat_Station_WashStandLou": (-24, 26),
    "CleanACat_Station_BrushTable": (28, 26), "CleanACat_Station_BrushTableUp": (28, 26),
    "CleanACat_Station_Dryer": (60, 10), "CleanACat_Prop_Carrier": None,
    "CleanACat_Bow_Pink": (0, 20), "CleanACat_Bow_Mint": (0, 20), "CleanACat_Bow_Sky": (0, 20),
    "CleanACat_Bow_PinkDouble": (0, 20), "CleanACat_Bow_MintDouble": (0, 20), "CleanACat_Bow_SkyDouble": (0, 20),
    "CleanACat_Bow_PinkRoyal": (0, 20), "CleanACat_Bow_MintRoyal": (0, 20), "CleanACat_Bow_SkyRoyal": (0, 20),
    "CleanACat_Bow_PinkGolden": (0, 20), "CleanACat_Bow_MintGolden": (0, 20), "CleanACat_Bow_SkyGolden": (0, 20),
    "CleanACat_Prop_Coin": (18, 8), "CleanACat_Prop_Star": (14, 6), "CleanACat_Prop_CoinStack": (35, 20),
    "CleanACat_NPC_BuilderKitten": (18, 8), "CleanACat_NPC_Helper": (18, 8),
    "CleanACat_NPC_Helper2": (18, 8), "CleanACat_NPC_Helper3": (18, 8),
    "CleanACat_Station_WaitBench": (15, 55), "CleanACat_Station_FrontDesk": (28, 26),
    "CleanACat_Prop_Burr": None, "CleanACat_Prop_Leaf": (35, 55), "CleanACat_Prop_Twig": (35, 55),
    "CleanACat_Prop_PetCrate": (26, 20),
    **{pets.PREFIX + n: (27, 12) for n in pets.ALL},
    "CleanACat_Prop_GiftStand": (24, 14),       # a pet's card: the pet at star 1 (icon leaves the stars off)
}
STAR_OBJECTS = ("_Star2", "_Star3", "_Star3_Glow")
FACE_FRONT = (0.0, -0.575, 4.175)          # R15's FaceFrontAttachment on the stand-in figure (scenes.avatar)


def _camera():
    sc = bpy.context.scene
    cam = bpy.data.objects.get("_Cam")
    if cam is None:
        cam = bpy.data.objects.new("_Cam", bpy.data.cameras.new("_Cam"))
        sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def shot(objs, path, size, view, focus=None, pad=1.06, samples=48):
    """A square see-through picture of objs from `view`, framed on `focus` (a (low, high) box) or on all of objs."""
    sc = bpy.context.scene
    common.render_preview(objs[:1], path, res=(8, 8), samples=1, floor=False)        # lights and render settings
    az, el = (math.radians(v) for v in view)
    back = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))   # toward the camera
    right = Vector((math.cos(az), math.sin(az), 0.0))
    up = back.cross(right)
    lo, hi = focus or common.bounds(objs)
    corners = [Vector((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]
    us, vs = [c.dot(right) for c in corners], [c.dot(up) for c in corners]
    centre = right * (min(us) + max(us)) / 2 + up * (min(vs) + max(vs)) / 2 + back * ((lo + hi) / 2).dot(back)
    cam = _camera()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(max(us) - min(us), max(vs) - min(vs)) * pad
    cam.data.clip_start, cam.data.clip_end = 0.05, 400.0
    cam.location = centre + back * 60.0
    cam.rotation_euler = (-back).to_track_quat("-Z", "Y").to_euler()
    fl = bpy.data.objects.get("_PreviewFloor")
    if fl:
        fl.hide_render = True
    for ob in sc.objects:
        if ob.type == "MESH" and not ob.name.startswith("_"):
            ob.hide_render = ob not in objs
    sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.resolution_x = sc.render.resolution_y = size
    sc.cycles.samples = samples
    sc.render.filepath = path
    common.render_still()
    sc.render.film_transparent = False
    cam.data.type = "PERSP"
    return path


def _clear():
    for ob in list(bpy.context.scene.objects):
        if ob.type == "MESH" and not ob.name.startswith("_"):
            me = ob.data
            bpy.data.objects.remove(ob, do_unlink=True)
            if me.users == 0:
                bpy.data.meshes.remove(me)
    common.PRIMS.clear()


BROWN_PALETTE = {}                 # the textures _true_brown draws with, each made once a run: deep or not -> image


@contextlib.contextmanager
def _true_brown(name, mat, out):
    """While a dirty cat is drawn, its mud wears the browns the game paints it (palette.TRUE_BROWN, #4657), or the deep
    brown on a cat whose fur is that brown itself (palette.BROWN_FUR)."""
    tex = mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].links[0].from_node
    built = tex.image
    deep = cats.spec_of(name)["fur"] in palette.BROWN_FUR
    if deep not in BROWN_PALETTE:
        BROWN_PALETTE[deep] = palette.write_brown_png(os.path.join(out, f"palette_{'deep' if deep else 'true'}_brown.png"), deep)
    tex.image = BROWN_PALETTE[deep]
    try:
        yield
    finally:
        tex.image = built


def portrait(name, mat, out, dirty=False, level=None):
    """Head and shoulders: the whole head with its ears, and the chest down to a third of the head's height. With a
    dirt `level` (1 to dirt.LEVELS) the cat wears that level's mud and tangles (portrait_<Cat>_Dirty<level>.png).
    The mud is drawn in the true browns the game paints it (_true_brown)."""
    if dirty:
        # never the soap coat (lather.py, hidden in its own build): shot() shows every object it is given
        skip = ("_Fluff", "_Claw", "_Lather") if level else ("_Tangle", "_Fluff", "_Claw", "_Lather")
        objs = [o for o in dirt.build_dirty(name, mat, "sit")[0] if not any(s in o.name for s in skip)]
        if level:
            objs = dirt.at_level(objs, level, "sit")
        for o in bpy.context.scene.objects:
            if o.type == "MESH" and o not in objs:
                o.hide_render = True
    else:                                             # no hip bag (#2378): the crop would show only a sliver of it
        objs = cats.build_cat(name, mat, spec={**cats.spec_of(name), "bag": None}, body="sit")
    bpy.context.view_layer.update()
    lo, hi = _portrait_focus(objs)      # a special cat's head piece is part of its picture, so less chest shows
    path = os.path.join(out, f"portrait_{name}{'_Dirty' if dirty else ''}{level or ''}.png")
    with _true_brown(name, mat, out) if dirty else contextlib.nullcontext():
        shot(objs, path, PORTRAIT_RAW, PORTRAIT_VIEW, focus=(lo, hi), pad=1.1)
    _clear()
    return path


def _portrait_focus(objs):
    """The box a cat's portrait is framed on (portrait): the head with its ears and a third of its height of chest,
    and a special cat's head piece."""
    head = [o for o in objs if o.name.endswith(("_Head", "_EarL", "_EarR", "_Eye1", "_Eye2"))]
    lo, hi = common.bounds(head)
    lo = Vector((lo.x, lo.y, lo.z - (hi.z - lo.z) * 0.34))
    worn = [o for o in objs if o.get("rides") == "Head"]
    if worn:
        wlo, whi = common.bounds(worn)
        lo = Vector((min(lo.x, wlo.x), min(lo.y, wlo.y), lo.z + (hi.z - lo.z) * 0.1))
        hi = Vector((max(hi.x, whi.x), max(hi.y, whi.y), max(hi.z, whi.z)))
    return lo, hi


# The bow in a washed cat's picture (#4165; the owner, 2026-12-23: "the bow is missing from pictures of cats"). The
# game draws one of these over the cat's clean portrait, so 123 cats need 15 pictures, not 1,845. Each is the bow
# model alone, leaned as every cat wears it (cats.BOW_TIP) and seen as a portrait sees a cat (PORTRAIT_VIEW). A cat
# with a head piece wears the Golden bow without its fan (the game's BowFit), so that bow has a second picture.
WORN_PAD = 1.16                    # room round the bow for the ink outline (ui_compose.OUTLINE of the picture)
WORN_BOWS = [(a, True) for a in ICONS if a.startswith("CleanACat_Bow_")]
WORN_BOWS += [(a, False) for a, _fan in WORN_BOWS if a.endswith("Golden")]
PLACES_LUAU = os.path.join(HERE, "..", "..", "..", "games", "clean-a-cat", "src", "shared", "BowWornPlaces.luau")
PORTRAITS = os.path.join(HERE, "..", "ui", "icons", "portraits")


def _axes(view):
    az, el = (math.radians(v) for v in view)
    back = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    right = Vector((math.cos(az), math.sin(az), 0.0))
    return right, back.cross(right)


def _framing(lo, hi, view, pad):
    """What shot() frames on the box lo..hi: the picture's middle along right and up, and its width in studs."""
    right, up = _axes(view)
    corners = [Vector((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]
    us, vs = [c.dot(right) for c in corners], [c.dot(up) for c in corners]
    return (min(us) + max(us)) / 2, (min(vs) + max(vs)) / 2, max(max(us) - min(us), max(vs) - min(vs)) * pad


def _worn_name(asset, fan):
    return asset.replace("CleanACat_Bow_", "") + ("" if fan else "NoFan")


def _worn_objs(asset, fan, mat, makers):
    built = makers[asset][0](mat)
    objs = built[0] if isinstance(built, tuple) else built
    if not fan:
        objs = [o for o in objs if not o.name.endswith("_Fan")]
    turn = Matrix.Rotation(math.radians(cats.BOW_TIP), 4, "Y")
    for o in objs:
        o.matrix_world = turn @ o.matrix_world
    bpy.context.view_layer.update()
    return objs


def worn_bow(asset, fan, mat, out, makers):
    """One bow as worn (bowworn_<Colour><Look>[NoFan].png): its BowSlot is the model's origin."""
    objs = _worn_objs(asset, fan, mat, makers)
    path = os.path.join(out, f"bowworn_{_worn_name(asset, fan)}.png")
    shot(objs, path, ICON_RAW, PORTRAIT_VIEW, pad=WORN_PAD)
    _clear()
    return path


def _drawn_box(name):
    """The left, top and right of what is drawn in a cat's finished clean portrait (0 to 1), outline and all."""
    im = bpy.data.images.load(os.path.join(PORTRAITS, f"CleanACat_UI_Portrait_{name}.png"))
    w, h = im.size
    px = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(px)
    bpy.data.images.remove(im)
    ys, xs = np.where(px.reshape(h, w, 4)[..., 3] > 0.1)
    return xs.min() / w, 1 - (ys.max() + 1) / h, (xs.max() + 1) / w


def worn_places(mat, makers):
    """Writes src/shared/BowWornPlaces.luau: for each bow picture where its BowSlot is in it and how many studs it
    spans, and for each cat that is washed where its sitting portrait has its BowSlot, how big a stud is in that
    portrait (the cat's own bow size counted in), how far its bow is turned from the lean every bow picture has, and
    what the portrait draws and where its near eye is, so the game can make room for the bow (#4492).
    Nothing is rendered: the numbers come from the same boxes the pictures are framed on, and from the finished clean
    portraits (run ui_compose.py first when a cat changed)."""
    right, up = _axes(PORTRAIT_VIEW)
    bows = {}
    for asset, fan in WORN_BOWS:
        objs = _worn_objs(asset, fan, mat, makers)
        cu, cv, span = _framing(*common.bounds(objs), PORTRAIT_VIEW, WORN_PAD)
        us, vs = [], []                       # the bow's own points, for the part of the picture that is drawn
        for o in objs:
            for vert in o.data.vertices:
                at = o.matrix_world @ vert.co
                us.append(at.dot(right))
                vs.append(at.dot(up))
        ink = 0.03                            # ui_compose.OUTLINE: the outline grows the drawn part by this much
        bows[_worn_name(asset, fan)] = (
            0.5 - cu / span, 0.5 + cv / span, span,              # the slot is the origin
            max(0.0, 0.5 + (min(us) - cu) / span - ink), max(0.0, 0.5 - (max(vs) - cv) / span - ink),
            min(1.0, 0.5 + (max(us) - cu) / span + ink), min(1.0, 0.5 - (min(vs) - cv) / span + ink))
        _clear()
    lean = Matrix.Rotation(math.radians(cats.BOW_TIP), 4, "Y").to_3x3() @ Vector((1.0, 0.0, 0.0))
    rest = math.atan2(-lean.dot(up), lean.dot(right))
    places = {}
    for name in (*cats.ROSTER, *cats.NEW_COATS, *cats.SPECIAL_CATS):
        objs = cats.build_cat(name, mat, spec={**cats.spec_of(name), "bag": None}, body="sit")
        bpy.context.view_layer.update()
        cu, cv, span = _framing(*_portrait_focus(objs), PORTRAIT_VIEW, 1.1)
        extras = build_all.cat_rbx_extras(f"CleanACat_Cat_{name}_Sit")
        if callable(extras):
            extras = extras()

        def seen(parts):                      # the box these parts take in the portrait: left, top, right, bottom
            at = [o.matrix_world @ v.co for o in parts for v in o.data.vertices]
            us, vs = [c.dot(right) for c in at], [c.dot(up) for c in at]
            return (0.5 + (min(us) - cu) / span, 0.5 - (max(vs) - cv) / span,
                    0.5 + (max(us) - cu) / span, 0.5 - (min(vs) - cv) / span)

        eye = seen([o for o in objs if o.name.endswith("_Eye1")])          # the eye on the bow's side
        slot = next(m for _part, n, m in extras["attachments"] if n == "BowSlot")
        at = slot.to_translation()
        arm = slot.to_3x3() @ Vector((1.0, 0.0, 0.0))
        turn = math.degrees(math.atan2(-arm.dot(up), arm.dot(right)) - rest)
        attributes = extras["attributes"]
        size = float(cats.spec_of(name).get("scale", 1.0)) * attributes.get("BowScale", {}).get("Float64", 1.0)
        places[name] = (0.5 + (at.dot(right) - cu) / span, 0.5 - (at.dot(up) - cv) / span, size / span,
                        (turn + 180.0) % 360.0 - 180.0, bool(attributes.get("HeadPiece")), _drawn_box(name), eye)
        _clear()
    lines = [
        "--!strict",
        "-- GENERATED by assets/clean-a-cat/blender/ui_renders.py (`--only bowworn_places`, issue 4165). Do not edit by",
        "-- hand: change the bow or the portrait there and run it again. Read by BowWornRules.",
        "--   BOWS[<Colour><Look>[NoFan]] = { x, y, span, left, top, right, bottom }: where the bow's BowSlot is in its",
        "--       picture (0 to 1 from the left and from the top), how many studs the picture is across, and the box of",
        "--       the picture that is drawn on, outline and all",
        "--   CATS[<Cat>] = { x, y, stud, turn, plain, left, top, right }: where the",
        "--       cat's clean portrait has its BowSlot, how much of the portrait one stud of bow covers, the degrees its",
        "--       bow is turned clockwise from the lean every bow picture",
        "--       has, 1 when the cat has a head piece (the Golden bow goes on without its fan), and the box of the portrait",
        "--       that is drawn on, outline and all (its bottom is the picture's own)",
        "--   EYES[<Cat>] = { left, top, right, bottom }: the portrait's eye on the bow's side, for the spec",
        "return table.freeze({",
        "\tBOWS = table.freeze({",
    ]
    for key in sorted(bows):
        lines.append(f"\t\t{key} = table.freeze({{ " + ", ".join(f"{v:.4f}" for v in bows[key]) + " }),")
    lines += ["\t}) :: { [string]: { number } },", "\tCATS = table.freeze({"]
    for key in sorted(places):
        x, y, stud, turn, plain, drawn, _eye = places[key]
        box = ", ".join(f"{v:.3f}" for v in drawn)
        lines.append(f"\t\t{key} = table.freeze({{ {x:.4f}, {y:.4f}, {stud:.4f}, {round(turn, 1) + 0.0:g}, {int(plain)}, {box} }}),")
    lines += ["\t}) :: { [string]: { number } },", "\tEYES = table.freeze({"]
    for key in sorted(places):
        lines.append(f"\t\t{key} = table.freeze({{ " + ", ".join(f"{v:.3f}" for v in places[key][6]) + " }),")
    lines += ["\t}) :: { [string]: { number } },", "})", ""]
    with open(PLACES_LUAU, "w", newline="\n") as f:
        f.write("\n".join(lines))
    return PLACES_LUAU


def pet_portrait(name, mat, out):
    """A crate pet's face (#883): the head with its ears and its head piece whole, on the walk body it stands on,
    the chest down to a quarter of the head's height, the stars left off (portrait_Pet_<Name>.png)."""
    objs = [o for o in pets.build_pet(name, mat) if not o.name.endswith(STAR_OBJECTS)]
    bpy.context.view_layer.update()
    head = [o for o in objs if o.name.endswith(("_Head", "_EarL", "_EarR", "_Eye1", "_Eye2"))]
    lo, hi = common.bounds(head)
    lo = Vector((lo.x, lo.y, lo.z - (hi.z - lo.z) * 0.25))
    worn = [o for o in objs if o.get("rides") == "Head"]
    if worn:
        wlo, whi = common.bounds(worn)
        lo = Vector((min(lo.x, wlo.x), min(lo.y, wlo.y), lo.z))
        hi = Vector((max(hi.x, whi.x), max(hi.y, whi.y), max(hi.z, whi.z)))
    path = os.path.join(out, f"portrait_Pet_{name}.png")
    shot(objs, path, PORTRAIT_RAW, PORTRAIT_VIEW, focus=(lo, hi), pad=1.1)
    _clear()
    return path


# (#3511) whole-pet pictures that failed the image gate (library/areas/review-qa/image-gate.md) as first drawn: the
# picture leaves out the part a filter could misread. "hide" drops a whole part; "top" drops the highest loose piece of
# a part (a pompom on a hat); "cut" drops what a part has above the ear tips (a plume). Suffixes match a part's name
# end exactly after the pet's name, so "_Glow" is not "_Sail_Glow". Picture only: the models in the game are unchanged.
WHOLE_FIX = {
    "Angler": [("hide", "_Prop"), ("hide", "_Glow")],   # the lure on its stalk (and its glowing bulb): a knob on top
    "Bumble": [("hide", "_Prop"), ("hide", "_Glow")],   # the ball-tipped feelers read as two knobs on top
    "Knight": [("cut", "_Prop")],                  # the plume stood up off the helmet as a knob
    "Jingle": [("top", "_Prop")],                  # the hat's pompom
    "Sleet": [("top", "_Prop")],                   # the hat's pompom
    "Snowball": [("hide", "_Prop2"), ("hide", "_Arms_Glow")],   # the forked stick arm read as a hand
    "Twig": [("hide", "_Prop"), ("hide", "_Glow")],     # the forked antlers (and their berries) read as raised fingers
}


def _drop_top(ob):
    """Delete the loose piece of `ob` whose top is highest (a pompom or a plume)."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.verts.ensure_lookup_table()
    seen, pieces = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, piece = [v], []
        seen.add(v.index)
        while stack:
            cur = stack.pop()
            piece.append(cur)
            for e in cur.link_edges:
                o = e.other_vert(cur)
                if o.index not in seen:
                    seen.add(o.index)
                    stack.append(o)
        pieces.append(piece)
    if len(pieces) > 1:
        mw = ob.matrix_world
        top = max(pieces, key=lambda pc: max((mw @ v.co).z for v in pc))
        bmesh.ops.delete(bm, geom=top, context="VERTS")
        bm.to_mesh(ob.data)
    bm.free()


def _cut_above(ob, z):
    """Delete every face of `ob` with a corner above world height `z`."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    mw = ob.matrix_world
    gone = [f for f in bm.faces if any((mw @ v.co).z > z for v in f.verts)]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    bm.to_mesh(ob.data)
    bm.free()


def pet_whole(name, mat, out):
    """A crate pet whole (#3511): framed on the bounds of every part it wears, so big pets (Dragon's wings, Midas's
    crown and fan) are never cut off. `ui_compose.py` then fits it inside the circle the Pets card draws, so the
    picture is never cropped by its own edge either (portrait_PetWhole_<Name>.png)."""
    objs = [o for o in pets.build_pet(name, mat) if not o.name.endswith(STAR_OBJECTS)]
    for how, suffix in WHOLE_FIX.get(name, []):
        for ob in [o for o in objs if o.name == f"CleanACat_Pet_{name}{suffix}"]:
            if how == "hide":
                objs.remove(ob)
                ob.hide_render = True
            elif how == "cut":
                ears = [o for o in objs if o.name.endswith(("_EarL", "_EarR"))]
                _cut_above(ob, common.bounds(ears)[1].z + 0.04)
            else:
                _drop_top(ob)
    bpy.context.view_layer.update()
    path = os.path.join(out, f"portrait_PetWhole_{name}.png")
    shot(objs, path, PORTRAIT_RAW, PORTRAIT_VIEW, pad=1.08)
    _clear()
    return path


def helper_portrait(i, mat, out):
    """Helper look i in its cap, framed like a cat's portrait (the cap counts as part of the head)."""
    name, cap_name = busy_spa.HELPERS[i][0], busy_spa.HELPERS[i][2]
    objs = busy_spa.ASSETS[name][0](mat)
    cap = busy_spa.ASSETS[cap_name][0](mat)
    top = busy_spa.helper_rbx_extras(i)["attachments"][0][2].translation
    for o in cap:
        o.location = o.location + top
    bpy.context.view_layer.update()
    head = [o for o in objs if o.name.endswith(("_Head", "_EarL", "_EarR", "_Eye1", "_Eye2"))] + cap
    lo, hi = common.bounds(head)
    lo = Vector((lo.x, lo.y, lo.z - (hi.z - lo.z) * 0.3))
    path = os.path.join(out, f"portrait_{name.replace('CleanACat_NPC_', '')}.png")
    shot(objs + cap, path, PORTRAIT_RAW, PORTRAIT_VIEW, focus=(lo, hi), pad=1.1)
    _clear()
    return path


def staff_portrait(name, mat, out):
    """Head and shoulders of one member of staff (#1036): the smooth bust of staff_busts.py, not the Part model,
    the head whole and the chest cut at the apron's paw, so it reads in a small round frame."""
    objs = staff_busts.build_bust(name, mat)
    bpy.context.view_layer.update()
    path = os.path.join(out, f"portrait_Staff_{name}.png")
    shot(objs, path, PORTRAIT_RAW, PORTRAIT_VIEW, focus=staff_busts.bust_focus(name), pad=1.04)
    _clear()
    return path


def smock_picture(colour, mat, out):
    """The staff uniform in one smock colour (#1747), for the colour row of the helper look screen."""
    objs = staff_busts.build_smock(colour, mat)
    bpy.context.view_layer.update()
    path = os.path.join(out, f"portrait_StaffSmock_{colour}.png")
    shot(objs, path, PORTRAIT_RAW, PORTRAIT_VIEW, focus=(Vector((-1.5, -1.0, -1.05)), Vector((1.5, 1.0, 0.95))), pad=1.04)
    _clear()
    return path


SHOP_SHOTS = {**shop_art.SHOTS, **buy_art.SHOTS, **expedition_art.SHOTS}       # buy_art's two coin pictures replace the heaps


def shop_picture(key, mat, out, makers):
    """One shop card's picture (#1030) or one buyable thing's (#1122, buy_art.py), framed on all of it."""
    objs = SHOP_SHOTS[key](mat, makers)
    bpy.context.view_layer.update()
    path = os.path.join(out, key + ".png")
    shot(objs, path, PORTRAIT_RAW, {**buy_art.VIEWS, **expedition_art.VIEWS}.get(key, shop_art.VIEW), pad=1.04)
    _clear()
    return path


def person(kind, look, mat, out, makers):
    """Head and shoulders of one customer or visitor look on the stand-in figure, with what it wears."""
    name, skin, shirt, pants, worn = look
    worn = worn if isinstance(worn, (tuple, list)) else (worn,)
    objs = [scenes.avatar(mat, (0, 0, 0), skin, shirt, pants)]
    spots = dict(scenes.AVATAR_ATT, FaceFrontAttachment=FACE_FRONT)
    attach = {**customers.ATTACH, **busy_spa.ATTACH}
    b = common.Builder()                                   # a plain face, so the block head reads as a person
    fx, fy, fz = FACE_FRONT
    if not any(attach[a] == "FaceFrontAttachment" for a in worn):
        for sx in (-1, 1):
            b.box((sx * 0.24, fy - 0.01, fz + 0.1), (0.13, 0.03, 0.2), "choco", bevel=False)
    b.box((0, fy - 0.01, fz - 0.24), (0.36, 0.03, 0.07), "choco", bevel=False)
    for sx in (-1, 1):
        b.box((sx * 0.2, fy - 0.01, fz - 0.19), (0.07, 0.03, 0.07), "choco", bevel=False)
    objs.append(b.finalize("AvatarFace", mat, bevel=0))
    top = []
    for acc in worn:
        built = makers[acc][0](mat)
        for o in built:
            o.location = o.location + Vector(spots[attach[acc]])
        objs += built
        if attach[acc] in ("HatAttachment", "FaceFrontAttachment"):
            top += built
    bpy.context.view_layer.update()
    lo, hi = common.bounds(top) if top else (Vector((-0.6, -0.6, 3.6)), Vector((0.6, 0.6, 4.75)))
    lo = Vector((min(lo.x, -1.3), min(lo.y, -0.6), 2.9))
    hi = Vector((max(hi.x, 1.3), max(hi.y, 0.6), max(hi.z, 4.8)))
    path = os.path.join(out, f"icon_{kind}_{name}.png")
    shot(objs, path, ICON_RAW, (20, 10), focus=(lo, hi))
    _clear()
    return path


def icon(asset, mat, out, makers):
    # the gift stand's card leaves the balloon off: 7 studs of string would shrink the present to a speck
    built = gift.build_gift_stand(mat, balloon=False) if asset == gift.NAME else makers[asset][0](mat)
    objs = built[0] if isinstance(built, tuple) else built
    objs = [o for o in objs if not o.name.endswith("_Barrier")]          # a station's invisible wall is not drawn
    if asset.startswith(pets.PREFIX):
        objs = [o for o in objs if not o.name.endswith(STAR_OBJECTS)]
    bpy.context.view_layer.update()
    path = os.path.join(out, "icon_" + asset.replace("CleanACat_", "") + ".png")
    shot(objs, path, ICON_RAW, ICONS[asset] or ICON_VIEW)
    _clear()
    return path


# The town map's station pins (#2048): (asset, objects left out by name part, view). The event booth has a picture
# for each look, so the pin can follow the event.
TOWN_PINS = {
    "Leaderboards": ("CleanACat_Prop_Leaderboards", (), (22, 14)),
    "Stall": ("CleanACat_Prop_TravelStall", (), (28, 16)),
    "EventBooth": ("CleanACat_Prop_EventBooth", ("_Christmas_",), (24, 14)),
    "EventBoothChristmas": ("CleanACat_Prop_EventBooth", ("_Plain_",), (24, 14)),
    "Codes": ("CleanACat_Prop_CodeStall", ("_CodesCircle", "_Ring_Glow", "_Ticket_Decor"), (28, 16)),
    "Board": ("CleanACat_Prop_IdeasBoard", (), (24, 12)),
    "Gift": (gift.NAME, (), (28, 22)),
    # (issue 2403) the group reward stand at Spot_Gift (issue 2341) and the feedback mailbox (issue 2173)
    "GroupStand": ("CleanACat_Prop_GroupStand", (), (28, 18)),
    # (issue 2465) the pin draws the stand with a square, flat-topped post box (PIN_MAKERS): the pillar box failed the
    # image gate (issue 2403, an upright rounded column with a knob on top)
    "Feedback": ("CleanACat_Prop_FeedbackMailbox", (), (28, 16)),
}
PIN_MAKERS = {"Feedback": feedback_stand.build_pin}      # a pin drawn from a variant of its asset


def _no_words(self, s, origin, px, depth, swatch, right=(1, 0, 0), up=(0, 1, 0)):
    """common.RB.text without the letters: the same width back, nothing drawn."""
    cur = 0
    for ch in s.upper():
        g = common.GLYPHS.get(ch)
        cur += 2 if g is None else len(g[0]) + 1
    return cur * px


def town_pin(key, mat, out, makers):
    asset, leave, view = TOWN_PINS[key]
    # (issue 2403) a pin carries no words: the image gate fails any text but the title, and a sign's letters are a
    # smudge at pin size anyway. The plank or board stays, blank.
    keep = common.RB.text
    common.RB.text = _no_words
    try:
        if key in PIN_MAKERS:
            built = PIN_MAKERS[key](mat)
        else:
            built = gift.build_gift_stand(mat, balloon=False) if asset == gift.NAME else makers[asset][0](mat)
    finally:
        common.RB.text = keep
    objs = built[0] if isinstance(built, tuple) else built
    objs = [o for o in objs if not o.name.endswith("_Barrier") and not any(w in o.name for w in leave)]
    bpy.context.view_layer.update()
    path = os.path.join(out, f"pin_Town{key}.png")
    shot(objs, path, ICON_RAW, view)
    _clear()
    return path


def crate_open_icon(mat, out, makers):
    """The pet crate with its lid open (icon_Prop_PetCrateOpen.png): the lid turned LidOpenDegrees on its hinge, as
    the game opens it."""
    objs = makers[crates.NAME][0](mat)
    bpy.context.view_layer.update()
    lid = next(o for o in objs if o.name.endswith("_Lid_Swing"))
    lid.matrix_world = lid.matrix_world @ Matrix.Rotation(math.radians(-crates.LID_OPEN), 4, "X")
    bpy.context.view_layer.update()
    path = os.path.join(out, "icon_Prop_PetCrateOpen.png")
    shot(objs, path, ICON_RAW, (26, 30))
    _clear()
    return path


def main(argv):
    out = os.path.abspath(argv[0])
    only = []
    if "--only" in argv:
        only = [w.strip().lower() for w in argv[argv.index("--only") + 1].split(",") if w.strip()]
    os.makedirs(out, exist_ok=True)
    common.reset_scene()
    mat = common.palette_material(os.path.join(HERE, "..", "exports", palette.TEXTURE_NAME + ".png"))
    makers = build_all.all_assets()
    want = lambda n: not only or any(w in n.lower() for w in only)   # noqa: E731
    # the mascot too: clean in his collar, and as the muddy stray; and the special customers' cats
    for name in (*cats.ROSTER, *cats.EXTRA_CATS, *cats.NEW_COATS, *cats.SPECIAL_CATS):
        for dirty in (False, True):
            if want(f"portrait_{name}{'_dirty' if dirty else ''}"):
                print("ui:", portrait(name, mat, out, dirty))
        # a picture per dirt level for the pick menu's cards; the mascot too (issue 4131): his first wash's result
        # card shows him as he came in
        if name not in cats.EXTRA_CATS or name == "Suds":
            for level in range(1, dirt.LEVELS + 1):
                if want(f"portrait_{name}_dirty{level}"):
                    print("ui:", portrait(name, mat, out, True, level))
    for i, look in enumerate(busy_spa.HELPERS):
        if want("portrait_" + look[0].replace("CleanACat_NPC_", "")):
            print("ui:", helper_portrait(i, mat, out))
    for name in staff_busts.LOOKS:
        if want("portrait_Staff_" + name):
            print("ui:", staff_portrait(name, mat, out))
    for colour in staff_busts.SMOCK_LOOKS:
        if want("portrait_StaffSmock_" + colour):
            print("ui:", smock_picture(colour, mat, out))
    for key in SHOP_SHOTS:
        if want(key):
            print("ui:", shop_picture(key, mat, out, makers))
    for name in pets.ALL:
        if want("portrait_Pet_" + name):
            print("ui:", pet_portrait(name, mat, out))
        if want("portrait_PetWhole_" + name):
            print("ui:", pet_whole(name, mat, out))
    for asset, fan in WORN_BOWS:
        if want("bowworn_" + _worn_name(asset, fan)):
            print("ui:", worn_bow(asset, fan, mat, out, makers))
    if want("bowworn_places"):
        print("ui:", worn_places(mat, makers))
    for asset in ICONS:
        if asset in makers and want("icon_" + asset):
            print("ui:", icon(asset, mat, out, makers))
    for key in TOWN_PINS:
        if want("pin_Town" + key):
            print("ui:", town_pin(key, mat, out, makers))
    if want("icon_Prop_PetCrateOpen"):
        print("ui:", crate_open_icon(mat, out, makers))
    for kind, looks in (("Customer", customers.LOOKS), ("Visitor", busy_spa.VISITORS)):
        for look in looks:
            if want(f"icon_{kind}_{look[0]}"):
                print("ui:", person(kind, look, mat, out, makers))


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
