"""One picture for every thing a player can buy (#1122). Pictures only, never exported.

    blender python: ui_renders.py <raw folder> --only shop_Build,shop_Tool,shop_Bow,shop_Crate,shop_Finish,shop_Coins

Derek, 2026-11-27: "I am seeing certain items to buy sharing same icon fix that". The Build window drew one hammer
for all eleven builds, one toolbox for both tools and one pink bow for every bow, the two coin passes were the same
heap with another number, and the passes and products on Roblox had no picture at all. Each buyable thing now has
its own, different in shape and colour at card size and never only by a small tag:

  shop_Build_<Id>     the build itself: the station's model, two, three or four tubs with the number, the Garden,
                      the Cat Hotel, and a hotel room in its own colour with its own sleeping cat and number
  shop_Tool_<Id>      the tool's own model
  shop_Bow_<Tier>     that tier's bow stood up with its tails hanging (Silk the double bow, Satin the royal bow,
                      Golden the golden bow; #2720: the worn view read as glasses)
  shop_Coins2x        two stacks of coins and "2x"; shop_Coins3x a chest brimming with coins and "3x"
  shop_Coins4x        a mint wagon on big wheels heaped high with coins and "4x" (#2368)
  shop_EveryPass      a big gold crown on a lilac cushion with five coloured gems: every pass (#2475)
  shop_CatPass1       a white cat-eared pass ticket with a pink rim, a big pink paw and a gold star stub (#2720)
  shop_ThankYou       a fat gold heart on a low mint cushion with sparkles, the Shop card's gold heart (#2527)
  shop_PackStylish    the Stylish Pack (#2361): the mirror ball on a night blue stage with the cool cap and gold chain
  shop_PackRoyal      the Royal Pack (#2361): the tiara on a berry cushion, the pearl collar and the royal crown
  shop_PackAdventure  the Adventure Pack (#2995): the explorer pack, round glasses and bandana on a caramel stage
  shop_PackDreamy     the Dreamy Pack (#2995): the fairy wings, heart shades and bell collar on a lilac stage
  shop_Crate1         one pet crate; shop_Crate5 a stack of five and "x5"
  shop_Crate<Kind>    one crate of each kind (#1937): Bubble, Garden, Royal, Star and Gift
  shop_CrateCosmetic  the Cosmetic Crate (#4743), coral with a coat hanger on its lid; no model of it is exported
  shop_GiftOpen       the group gift (#4748): the gift crate open and heaped with coins, two little crates in the heap
  shop_Finish<n>      a stopwatch in its tier's colour, the hand further round each tier, with the tier's time
  shop_Build_<Id>     the Build catalogue's rows too (builds.py): the Front Garden, the counter tiers (a short stretch
                      of each and its number), three potted plants, a papered corner with a roll, the fish tank
                      with its front water taken off, the chandelier, the rug with a tub on it, each Spa Sign
                      over a stretch of shop front, each Rinser on its tub, the Towel Rack, the Cafe Corner,
                      the Grooming Room and the three Waiting Seats builds

No hands, no money signs (Review-QA's image gate). ui_compose.py trims each to 512 px and adds the ink outline.
"""

import math
import re

import bpy
from mathutils import Matrix, Vector

import common
import crates as crate_models
import outfits
import shop_art
import themes
import xmas
from shop_art import WHITE, STAR, sparkle, word

AZ = math.radians(shop_art.VIEW[0])
FACE = Matrix.Rotation(AZ, 3, "Z") @ Matrix.Rotation(math.pi / 2, 3, "X")     # a flat thing turned to the camera


def _model(makers, mat, name):
    built = makers[name][0](mat)
    objs = built[0] if isinstance(built, tuple) else built
    keep = []
    for ob in objs:
        if ob.name.endswith(("_Barrier", "_Star2", "_Star3", "_Star3_Glow")):
            bpy.data.objects.remove(ob, do_unlink=True)
        else:
            keep.append(ob)
    bpy.context.view_layer.update()
    return keep


def _move(objs, at=(0, 0, 0), turn=0.0, scale=1.0):
    m = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Scale(scale, 4)
    for ob in objs:
        ob.matrix_world = m @ ob.matrix_world
    bpy.context.view_layer.update()
    return objs


def _twinkles(objs, mat, spots, name="CleanACat_Twinkles"):
    """Sparkles in front of objs; spots are (across, up, size) as parts of the model's box."""
    lo, hi = common.bounds(objs)
    w, h = hi.x - lo.x, hi.z - lo.z
    b = common.Builder()
    for i, (fx, fz, k) in enumerate(spots):
        sparkle(b, (lo.x + fx * w, lo.y - 0.3, lo.z + fz * h), k * max(w, h), WHITE if i % 2 else STAR)
    return b.finalize(name, mat, bevel=0)


def station(name, turn=0.0):
    def make(mat, makers):
        return _move(_model(makers, mat, name), turn=turn)
    return make


def tub_look(name):
    """One tub in its look (#1864), without the loose soap bubbles: one of them hangs apart from the tub and would
    be a stray blob on the card."""
    def make(mat, makers):
        keep = []
        for ob in _model(makers, mat, name):
            if ob.name.endswith("_Bubbles"):
                bpy.data.objects.remove(ob, do_unlink=True)
            else:
                keep.append(ob)
        return keep
    return make


def tubs(n):
    """Two, three or four tubs and the number, big, in front."""
    spots = {2: ((-0.55, 0.0), (0.55, 0.35)),
             3: ((-0.55, 1.0), (0.55, 1.0), (0.0, 0.0)),
             4: ((-0.55, 1.0), (0.55, 1.0), (-0.55, 0.0), (0.55, 0.0))}[n]

    def make(mat, makers):
        objs = []
        first = _model(makers, mat, "CleanACat_Station_Tub")
        lo, hi = common.bounds(first)
        w, d = hi.x - lo.x, hi.y - lo.y
        _move(first, at=(spots[0][0] * w * 1.08, spots[0][1] * d * 1.15, 0))
        objs += first
        for fx, fy in spots[1:]:
            objs += _move(_model(makers, mat, "CleanACat_Station_Tub"), at=(fx * w * 1.08, fy * d * 1.15, 0))
        lo, hi = common.bounds(objs)
        size = (hi.z - lo.z) * 1.25
        objs += word(str(n), size, ((lo.x + hi.x) / 2 + (hi.x - lo.x) * 0.32, lo.y - 0.5, lo.z + size * 0.1), mat)
        return objs
    return make


ROOM = {3: ("spa_mint", "CleanACat_Cat_Tux_Loaf_Lite"), 4: ("pastel_butter", "CleanACat_Cat_Marble_Loaf_Lite")}


def hotel_room(n):
    """One hotel room: its arch and back wall in the room's own colour, a cat asleep on the bed and the number."""
    col, cat = ROOM[n]

    def make(mat, makers):
        b = common.Builder()
        b.box_base((0, 1.4, 0), (4.2, 0.2, 3.6), col, bevel=False)                    # back wall
        b.box_base((0, 0.0, -0.12), (4.6, 3.2, 0.12), "wood_light", bevel=False)      # floor
        for x in (-2.15, 2.15):
            b.box_base((x, -0.2, 0), (0.36, 0.36, 3.9), "offwhite", bevel=False)      # posts
        b.box((0, -0.2, 4.1), (4.9, 0.44, 0.6), col, bevel=False)                     # arch beam
        b.box_base((0, 0.2, 0.0), (2.8, 1.8, 0.07), "milk", bevel=False)              # mat
        objs = [b.finalize(f"CleanACat_RoomCard{n}", mat, bevel=0)]
        bed = _model(makers, mat, "CleanACat_Prop_Cushion")
        lo, hi = common.bounds(bed)
        k = 2.2 / (hi.x - lo.x)
        _move(bed, at=(0, 0.2, 0.07), scale=k)
        top = common.bounds(bed)[1].z
        puss = _model(makers, mat, cat)
        lo, hi = common.bounds(puss)
        _move(puss, at=(-(lo.x + hi.x) / 2 * 1.5, 0.2 - (lo.y + hi.y) / 2 * 1.5, top - 0.12 - lo.z * 1.5), scale=1.5)
        objs += bed + puss
        objs += word(str(n), 2.6, (1.25, -0.9, 2.2), mat)
        return objs
    return make


class _Smooth(common.Builder):
    """A Builder whose balls are rounder: a picture is never exported, so it can afford them (#2720)."""

    def sphere(self, center, radius, swatch, segments=10, rings=6, scale=(1, 1, 1), rot=None):
        return super().sphere(center, radius, swatch, segments=20, rings=12, scale=scale, rot=rot)


BOW_LOOK = {"Double": "bow_pink", "Royal": "bow_pink", "Golden": "bow_pink"}
BOW_TILT = {"Double": -6, "Royal": 5, "Golden": -4}       # each leans its own way, so the three differ at a glance


def bow(look, twinkle=0):
    """That tier's bow as it stands on its button (props._tier_bow face=True): loops up, knot and tails hanging
    down, so it reads as a bow and never as a pair of glasses (#2720, Derek: "the glasses"). The worn model lays its
    tails back over the head, and from the front its two loops and knot looked like spectacles. Drawn big with
    rounder loops, tipped a little, and sparkles."""
    def make(mat, makers):
        import props
        sw, k = BOW_LOOK[look], 6.0
        b, g, f = _Smooth(), _Smooth(), _Smooth()
        if look == "Golden":
            props._golden_bow(b, g, sw, k=k, face=True, f=f)
        else:
            props._tier_bow(b, g, sw, look, k=k, face=True)
        objs = [b.finalize("CleanACat_BowPicture_" + look, mat, bevel=0)]
        if look in props.GEM_TIERS:
            objs.append(g.finalize("CleanACat_BowPicture_" + look + "_Gem", mat, bevel=0))
        if look == "Golden":
            objs.append(f.finalize("CleanACat_BowPicture_" + look + "_Fan", mat, bevel=0))
        tilt = Matrix.Rotation(math.radians(BOW_TILT[look]), 4, "Y")
        for ob in objs:
            ob.matrix_world = tilt @ ob.matrix_world
        bpy.context.view_layer.update()
        objs = _move(objs, turn=shop_art.VIEW[0])
        if twinkle:
            objs.append(_twinkles(objs, mat, ((-0.04, 0.95, 0.14), (1.02, 0.85, 0.11), (0.98, 0.12, 0.1))[:twinkle]))
        return objs
    return make


def tool(name, turn=0.0):
    def make(mat, makers):
        return _move(_model(makers, mat, name), turn=turn)
    return make


def shower(name):
    """A hand shower for the board (#2934). The image gate read the round head on its short upright grip as a
    mushroom, and a thin curling hose as a tadpole, so: the head face-on, the thick grip straight at 45 degrees (as
    the brush lies), and a fan of water drops spraying out past the head's rim, each overlapping the one before so
    the silhouette stays one piece."""
    def make(mat, makers):
        import tools
        objs = _model(makers, mat, name)
        tilt = Matrix.Rotation(math.radians(-45), 4, "Y") @ Matrix.Rotation(math.radians(-30), 4, "X")
        for ob in objs:
            ob.matrix_world = tilt @ ob.matrix_world
        head = tilt.to_3x3() @ tools.SHOWER_HEAD
        b = common.Builder()
        for ang in (-28, 0, 28):                           # three streams, down and out to the picture's left
            a = math.radians(225 + ang)
            v = Vector((math.cos(a), -0.6, math.sin(a))).normalized()
            for d, r in ((0.5, 0.1), (0.68, 0.085), (0.84, 0.07)):
                b.sphere(head + v * d, r, "water", segments=8, rings=5)
        objs.append(b.finalize(name + "_Drops", mat))
        bpy.context.view_layer.update()
        return objs
    return make


def coins2(mat, makers):
    """Two neat stacks of coins, one taller, and "2x"."""
    b = common.Builder()
    for x, y, n in ((-0.62, 0.15, 7), (0.62, 0.0, 10)):
        for j in range(n):
            shop_art._coin(b, (x + 0.03 * math.sin(j * 2.1), y + 0.03 * math.cos(j * 1.7), 0.08 + 0.17 * j), (0, 0), j * 0.7)
    objs = [b.finalize("CleanACat_CoinStacks", mat)]
    objs += word("2x", 1.25, (0.55, -0.95, 0.35), mat)
    s = common.Builder()
    sparkle(s, (-1.05, -0.3, 1.55), 0.26)
    sparkle(s, (1.3, -0.3, 1.95), 0.2, WHITE)
    objs.append(s.finalize("CleanACat_Sparkles", mat, bevel=0))
    return objs


def coins3(mat, makers):
    """A wooden chest, lid thrown back, heaped over the brim with coins, and "3x"."""
    b = common.Builder()
    W, D, H = 3.0, 1.9, 1.25
    b.box_base((0, 0, 0), (W, D, H), "caramel_wood", bevel=False)
    for x in (-W / 2 + 0.2, 0.0, W / 2 - 0.2):                                         # gold bands
        b.box_base((x, 0, -0.01), (0.3, D + 0.08, H + 0.03), "gold_mid", bevel=False)
    b.box((0, -D / 2 - 0.06, H * 0.72), (0.5, 0.1, 0.56), "gold_light", bevel=False)   # the lock plate
    lid = Matrix.Rotation(math.radians(-62), 3, "X")
    hinge = Vector((0, D / 2, H))
    for dx, sw, wide in ((0.0, "caramel_wood", W), (-W / 2 + 0.2, "gold_mid", 0.3), (W / 2 - 0.2, "gold_mid", 0.3)):
        up = 0.0 if sw == "caramel_wood" else 0.02
        b.box(tuple(hinge + lid @ Vector((dx, -D / 2, 0.22))), (wide, D + up * 3, 0.44 + up * 2), sw, bevel=False, rot=lid)
    heap = [(-0.95, -0.35, 0.05), (-0.3, -0.5, 0.12), (0.4, -0.45, 0.1), (1.0, -0.3, 0.04), (-0.65, 0.1, 0.3),
            (0.05, 0.0, 0.42), (0.7, 0.1, 0.3), (-0.2, 0.4, 0.3), (0.45, 0.45, 0.22), (-0.9, 0.45, 0.12),
            (1.05, 0.35, 0.1), (0.1, -0.2, 0.62)]
    for i, (x, y, z) in enumerate(heap):
        shop_art._coin(b, (x, y, H + 0.1 + z), (0.5 * math.sin(i * 1.3), 0.5 * math.cos(i * 2.1)), i * 0.9)
    for i, (x, z) in enumerate(((-1.9, 0.5), (1.95, 0.5), (-1.45, 0.16))):             # spilled in front
        shop_art._coin(b, (x, -D / 2 - 0.5, z) if z > 0.3 else (x, -D / 2 - 0.7, 0.09),
                       (math.pi / 2 - 0.25, 0) if z > 0.3 else (0, 0), AZ)
    fill = common.Builder()
    fill.sphere((0, 0, H), 1.0, "gold_mid", segments=20, rings=10, scale=(W * 0.44, D * 0.42, 0.55))
    objs = [b.finalize("CleanACat_CoinChest", mat, bevel=0), fill.finalize("CleanACat_CoinChestFill", mat, bevel=0)]
    objs += word("3x", 1.5, (0.95, -D / 2 - 0.9, 0.4), mat)
    s = common.Builder()
    sparkle(s, (-1.5, -D / 2, H + 1.35), 0.34)
    sparkle(s, (0.2, -D / 2, H + 1.7), 0.26, WHITE)
    sparkle(s, (1.75, -D / 2, H + 1.0), 0.22)
    objs.append(s.finalize("CleanACat_Sparkles", mat, bevel=0))
    return objs


def coins4(mat, makers):
    """A low mint wagon on big wheels, heaped high over the brim with coins, and "4x" (#2368). Boxy and wide, so it
    reads apart from the 2x stacks and the 3x chest at card size and passes the image gate's silhouette rule; the
    heap is the tallest of the three, as it pays the most."""
    b = common.Builder()
    W, D, H, LIFT = 2.9, 1.7, 0.85, 0.5
    b.box_base((0, 0, LIFT), (W, D, H), "spa_mint", bevel=False)                         # the wagon's tub
    b.box_base((0, 0, LIFT + H - 0.01), (W + 0.12, D + 0.12, 0.16), "cream", bevel=False)  # its rim
    for x in (-W / 2 + 0.3, W / 2 - 0.3):                                                # gold bands
        b.box_base((x, 0, LIFT - 0.01), (0.24, D + 0.06, H + 0.02), "gold_mid", bevel=False)
    wheel = Matrix.Rotation(math.pi / 2, 3, "X")                                         # axles along Y
    for x in (-W / 2 + 0.55, W / 2 - 0.55):
        for y in (-D / 2 - 0.12, D / 2 + 0.12):
            b.cyl((x, y, 0.5), 0.5, 0.2, "dark_wood", segments=20, bevel=False, rot=wheel)
            b.cyl((x, y + (0.06 if y > 0 else -0.06), 0.5), 0.18, 0.14, "gold_light", segments=12, bevel=False,
                  rot=wheel)
    top = LIFT + H + 0.1
    A, B, TALL = W * 0.5, D * 0.5, 1.35                                                  # the heap's half sizes
    i = 0
    for row, y in enumerate((-0.6, -0.2, 0.2, 0.55)):
        for x in [(-1.2 + 0.4 * k + 0.2 * (row % 2)) for k in range(7)]:
            r = (x / A) ** 2 + (y / B) ** 2
            if r < 0.95:
                z = TALL * math.sqrt(1 - r)
                shop_art._coin(b, (x, y, top + z - 0.1), (0.55 * math.sin(i * 1.7), 0.55 * math.cos(i * 1.1)), i * 0.8)
                i += 1
    shop_art._coin(b, (0.0, -0.15, top + TALL), (0.2, 0.1), 0.4)                         # the one on top
    for k, x in enumerate((-1.9, 1.95)):                                                 # spilled in front
        shop_art._coin(b, (x, -D / 2 - 0.5, 0.09), (0, 0), AZ + k)
    fill = common.Builder()
    fill.sphere((0, 0, top - 0.15), 1.0, "gold_mid", segments=24, rings=12, scale=(A * 0.92, B * 0.9, TALL))
    objs = [b.finalize("CleanACat_CoinWagon", mat, bevel=0), fill.finalize("CleanACat_CoinWagonFill", mat, bevel=0)]
    objs += word("4x", 1.6, (0.95, -D / 2 - 1.0, 0.35), mat)
    s = common.Builder()
    sparkle(s, (-1.55, -D / 2, top + 1.3), 0.34)
    sparkle(s, (0.75, -D / 2, top + 1.75), 0.26, WHITE)
    sparkle(s, (1.7, -D / 2, top + 0.7), 0.22)
    objs.append(s.finalize("CleanACat_Sparkles", mat, bevel=0))
    return objs


def every_pass(mat, makers):
    """Every Pass (#2475): a big gold crown on a low lilac cushion, one gem a colour round its band and sparkles. The
    crown is the Shop's Passes tab picture, so it reads as "all the passes"; low and wide for the image gate's
    silhouette rule, no words."""
    b = common.Builder()
    W, D, H = 3.0, 2.2, 0.55
    b.box_base((0, 0, 0), (W, D, H), "velvet_lilac", bevel=True)                         # the cushion
    b.box_base((0, 0, H - 0.02), (W - 0.4, D - 0.4, 0.08), "pastel_lilac", bevel=False)   # its soft top
    for x in (-W / 2, W / 2):                                                             # gold tassels at the corners
        for y in (-D / 2, D / 2):
            b.sphere((x, y, H * 0.55), 0.15, "gold_light", segments=8, rings=5)
    r, base, band = 1.0, H + 0.06, 0.5
    b.ring((0, 0, base + band / 2), r, 0.14, band, "gold_mid", segments=24, bevel=False)  # the band
    b.ring((0, 0, base + 0.04), r + 0.04, 0.2, 0.08, "gold_light", segments=24, bevel=False)
    b.ring((0, 0, base + band - 0.03), r + 0.03, 0.18, 0.07, "gold_light", segments=24, bevel=False)
    for k in range(5):                                                                    # five flat points, ball on each
        a = math.radians(72 * k - 90)
        rot = Matrix.Rotation(a + math.pi / 2, 3, "Z")
        tip = 0.85 if k == 0 else 0.7
        at = (r * math.cos(a), r * math.sin(a), base + band - 0.05 + tip / 2)
        b.cyl(at, 0.34, tip, "gold_mid", segments=4, bevel=False, radius2=0.02, rot=rot, scale=(1, 0.32, 1))
        b.sphere((at[0], at[1], at[2] + tip / 2 + 0.06), 0.13, "gold_light", segments=8, rings=5)
    gems = ("eye_sky", "spa_mint", "royal_berry", "eye_gold", "pastel_lilac")
    for k, sw in enumerate(gems):                                                         # a gem a colour on the band
        a = math.radians(-90 + (k - 2) * 30)
        b.sphere((r * 1.03 * math.cos(a), r * 1.03 * math.sin(a), base + band / 2), 0.13, sw, segments=10, rings=6,
                 scale=(1, 0.6, 1.2))
    objs = [b.finalize("CleanACat_EveryPassCrown", mat, bevel=0)]
    s = common.Builder()
    sparkle(s, (-1.6, -D / 2, base + 1.4), 0.34)
    sparkle(s, (1.5, -D / 2, base + 1.55), 0.26, WHITE)
    sparkle(s, (1.75, -D / 2, base + 0.45), 0.2)
    objs.append(s.finalize("CleanACat_Sparkles", mat, bevel=0))
    return objs


def _flat_heart():
    """The usual heart curve, anticlockwise from the top notch, about 2.1 wide (hud_icons._heart_pts)."""
    pts = []
    for i in range(56):
        t = -2 * math.pi * i / 56
        pts.append((16 * math.sin(t) ** 3 / 15.0,
                    (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 15.0))
    return pts


UP = (math.pi / 2, "X")                                   # stands a flat shape up, facing -Y


def cat_pass(mat, makers):
    """CatPass Season 1 (#2527, redrawn for #2720, Derek: "the terrible cat pass icon"): a thick white pass ticket
    cut in the shape of a cat's head, two ears with pink insides on its top, a pink rim all round, a big pink paw on
    its face and a gold stub on its right with a gold star, cream dots where it tears. It leans back and tips a
    little, with sparkles. White and pink, the Shop's theme; pink only as trim and the paw, never a large pink field
    (the image gate); no words. The same picture is the Shop's CatPass card and tab."""
    b = _Smooth()
    W, H, D = 3.9, 2.4, 0.34
    STUB = 1.0
    pose = Matrix.Rotation(math.radians(-14), 3, "X") @ Matrix.Rotation(math.radians(-7), 3, "Y")
    up = pose @ Matrix.Rotation(math.pi / 2, 3, "X")          # a flat disc or star stood up, facing -Y

    def at(x, y, z):
        return tuple(pose @ Vector((x, y, z)))

    body = W - STUB                                             # the white part, the stub on its right
    bx = -W / 2 + body / 2
    sx = W / 2 - STUB / 2
    b.box(at(bx, 0, H / 2), (body + 0.16, D + 0.02, H + 0.16), "bow_pink", rot=pose)          # the pink rim
    b.box(at(bx, -0.03, H / 2), (body - 0.1, D, H - 0.1), "milk", rot=pose)                  # the white face
    b.box(at(sx, 0.0, H / 2), (STUB, D - 0.04, H - 0.1), "gold_mid", rot=pose)               # the gold stub
    b.box(at(sx + 0.04, 0.0, H / 2), (STUB + 0.06, D - 0.1, H + 0.06), "gold_dark", rot=pose)  # its rim
    for k in range(7):                                                                     # where it tears
        b.cyl(at(W / 2 - STUB - 0.02, -D / 2 - 0.04, 0.22 + k * (H - 0.44) / 6), 0.065, 0.06, "spa_cream",
              segments=12, bevel=False, rot=up)
    b.star(at(sx, -D / 2 - 0.06, H / 2), 0.4, 0.18, 0.12, "gold_light", points=5, rot=up)
    for side in (-1, 1):                                                                   # the cat's ears
        ex = bx + side * (body / 2 - 0.62)
        b.prism(at(ex, 0.0, H + 0.02), [(-0.5, -0.05), (0.5, -0.05), (0.08 * side, 0.78)], D, "bow_pink",
                bevel=True, rot=up)
        b.prism(at(ex, -0.04, H + 0.03), [(-0.38, 0.0), (0.38, 0.0), (0.06 * side, 0.6)], D, "milk",
                bevel=True, rot=up)
        b.prism(at(ex + 0.02 * side, -0.09, H + 0.1), [(-0.2, 0.0), (0.2, 0.0), (0.04 * side, 0.36)], D,
                "nose_bubblegum", bevel=False, rot=up)
    cx, cz = bx, H / 2 - 0.12                                                              # the paw on its face
    b.cyl(at(cx, -D / 2 - 0.06, cz - 0.18), 0.5, 0.1, "bow_pink", segments=32, bevel=False, rot=up,
          scale=(1.25, 0.86, 1))
    for dx, dz, r in ((-0.68, 0.2, 0.2), (-0.25, 0.58, 0.22), (0.25, 0.58, 0.22), (0.68, 0.2, 0.2)):
        b.cyl(at(cx + dx, -D / 2 - 0.06, cz + dz), r, 0.1, "bow_pink", segments=24, bevel=False, rot=up,
              scale=(0.9, 1.15, 1))
    b.cyl(at(cx - 0.24, -D / 2 - 0.1, cz - 0.02), 0.11, 0.04, "milk", segments=16, bevel=False, rot=up,
          scale=(1.4, 0.8, 1))                                                             # a glint on the pad
    objs = [b.finalize("CleanACat_CatPassTicket", mat, bevel=0)]
    s = common.Builder()
    sparkle(s, (-2.25, -0.7, H + 0.75), 0.36, turn=0)
    sparkle(s, (2.2, -0.7, H + 0.3), 0.28, WHITE, turn=0)
    sparkle(s, (2.45, -0.7, 0.2), 0.22, turn=0)
    objs.append(s.finalize("CleanACat_Sparkles", mat, bevel=0))
    return _move(objs, turn=20)


def thank_you(mat, makers):
    """Thank You (#2527): a fat gold heart, the Shop card's gold heart (StoreTabRules THANK_YOU_ICON), with a white
    glint, set into a low mint cushion so it does not stand alone, and sparkles. Gold, never a
    big pink field (the image gate); no words."""
    b = common.Builder()
    W, D, H = 3.2, 1.8, 0.5
    b.box_base((0, 0, 0), (W, D, H), "spa_mint", bevel=True)                             # the cushion
    b.box_base((0, 0, H - 0.02), (W - 0.4, D - 0.4, 0.08), "bow_mint", bevel=False)      # its soft top
    for x in (-W / 2, W / 2):                                                           # cream tassels
        for y in (-D / 2, D / 2):
            b.sphere((x, y, H * 0.55), 0.14, "spa_cream", segments=8, rings=5)
    pts = _flat_heart()
    k = 1.05
    hz = H + 0.9 * k                                                                     # the heart, its tip sunk in
    b.prism((0, 0, hz), [(x * k, y * k) for x, y in pts], 0.6, "eye_gold", bevel=True, rot=UP)
    b.cyl((-0.55 * k, -0.36, hz + 0.45 * k), 0.16, 0.04, "foam", segments=12, bevel=False, rot=UP, scale=(1.5, 1, 1))
    objs = [b.finalize("CleanACat_ThankYouHeart", mat, bevel=0)]
    s = common.Builder()
    sparkle(s, (-1.6, -0.6, hz + 0.9), 0.32, turn=0)
    sparkle(s, (1.5, -0.6, hz + 1.05), 0.26, WHITE, turn=0)
    sparkle(s, (1.75, -0.6, hz - 0.2), 0.2, turn=0)
    objs.append(s.finalize("CleanACat_Sparkles", mat, bevel=0))
    return _move(objs, turn=20)


def crates(n):
    def make(mat, makers):
        if n == 1:
            objs = _move(_model(makers, mat, "CleanACat_Prop_PetCrate"), turn=-16)
            objs.append(_twinkles(objs, mat, ((-0.04, 0.98, 0.14), (1.02, 0.7, 0.1))))
            return objs
        first = _model(makers, mat, "CleanACat_Prop_PetCrate")
        lo, hi = common.bounds(first)
        w, h = (hi.x - lo.x) * 1.04, (hi.z - lo.z) * 0.8
        spots = ((-w, 0, 0, -8), (0, 0, 0, 6), (w, 0, 0, -4), (-w / 2, 0.1, h, 5), (w / 2, 0.1, h, -7))
        objs = _move(first, at=spots[0][:3], turn=spots[0][3])
        for x, y, z, t in spots[1:]:
            objs += _move(_model(makers, mat, "CleanACat_Prop_PetCrate"), at=(x, y, z), turn=t)
        lo, hi = common.bounds(objs)
        objs += word("x5", (hi.z - lo.z) * 0.42, (hi.x - (hi.x - lo.x) * 0.2, lo.y - 0.5, lo.z + (hi.z - lo.z) * 0.1), mat)
        return objs
    return make


def crate_kind(model):
    """One crate of a kind by itself (#1937): the kind's own model, turned as shop_Crate1 is, with two twinkles."""
    def make(mat, makers):
        objs = _move(_model(makers, mat, model), turn=-16)
        objs.append(_twinkles(objs, mat, ((-0.04, 0.98, 0.14), (1.02, 0.7, 0.1))))
        return objs
    return make


def gift_open(mat, makers):
    """The group gift (#4748): the gift crate thrown open and heaped high over its brim with star coins, two little
    crates sunk in the heap. It stands on the screen over the word FREE and at the corner of the reward card, so it has
    to read at 60 px: one wide boxy outline, the heap the biggest thing in it, no words and nothing thin."""
    objs = []
    for ob in _model(makers, mat, "CleanACat_Prop_GiftCrate"):
        if ob.name.endswith("_Screen"):                 # the ribbon runs where the name plate would be
            bpy.data.objects.remove(ob, do_unlink=True)
            continue
        if ob.name.endswith("_Lid_Swing"):
            ob.matrix_world = ob.matrix_world @ Matrix.Rotation(math.radians(-GIFT_LID), 4, "X")
        objs.append(ob)
    top, half_w, half_d, tall = 1.45, 1.2, 0.98, 1.25
    b = common.Builder()
    b.box_base((0, -1.02, 0.01), (0.4, 0.1, 1.53), "gold_light", bevel=False)              # the ribbon down the front
    lid = Matrix.Rotation(math.radians(-GIFT_LID), 3, "X")                                # the lid's soft lining
    b.box(tuple(Vector((0, 1.0, 1.55)) + lid @ Vector((0, -1.02, -0.02))), (2.0, 1.6, 0.05), "spa_cream", bevel=False,
          rot=lid)
    i = 0
    for row, y in enumerate((-0.82, -0.52, -0.2, 0.12, 0.44)):
        for k in range(8):
            x = -1.12 + 0.32 * k + 0.16 * (row % 2)
            r = (x / half_w) ** 2 + (y / half_d) ** 2
            if r < 0.97:
                z = tall * math.sqrt(1 - r)
                lean = 0.55 + 0.35 * math.sin(i * 1.7)                                    # faces turned to the camera
                shop_art._coin(b, (x, y, top + z), (lean, 0.7 * x + 0.25 * math.cos(i * 1.1)), 0.3 * math.sin(i * 0.8))
                i += 1
    shop_art._coin(b, (0.02, -0.42, top + tall + 0.12), (math.pi / 2 - 0.35, 0.0), AZ)     # the one on top, face on
    fill = common.Builder()
    fill.sphere((0, 0, top - 0.05), 1.0, "gold_mid", segments=24, rings=12, scale=(half_w * 0.95, half_d * 0.95, tall))
    objs += [b.finalize("CleanACat_GiftHeap", mat, bevel=0), fill.finalize("CleanACat_GiftHeapFill", mat, bevel=0)]
    for name, at, turn in (("CleanACat_Prop_CrateBubble", (-0.84, -0.62, top + 0.5), 20),
                           ("CleanACat_Prop_CrateGarden", (0.86, -0.6, top + 0.46), -14)):
        objs += _move(_model(makers, mat, name), at=at, turn=turn, scale=0.42)
    return _move(objs, turn=-6)


GIFT_LID = 128.0                # how far the group gift's lid is thrown back, in degrees


def crate_cosmetic(mat, makers):
    """The Cosmetic Crate (#4743): the coat hanger crate, turned as the others are. Built here, as no model of it is
    exported (crates.PICTURE_ONLY)."""
    objs = crate_models.build_pet_crate(mat, kind="Cosmetic")
    bpy.context.view_layer.update()
    objs = _move(objs, turn=-16)
    objs.append(_twinkles(objs, mat, ((-0.04, 0.98, 0.14), (1.02, 0.7, 0.1))))
    return objs


CRATE_KINDS = {"Bubble": "CleanACat_Prop_CrateBubble", "Garden": "CleanACat_Prop_CrateGarden",
               "Royal": "CleanACat_Prop_CrateRoyal", "Star": "CleanACat_Prop_CrateStar",
               "Gift": "CleanACat_Prop_GiftCrate", "Snow": "CleanACat_Prop_CrateSnow"}


def spa_theme(name):
    """A CatPass spa theme (#1883): a posy of the theme, since the theme itself is as wide as the room."""
    def make(mat, _makers):
        return _move(themes.build_card(name, mat), turn=-14)
    return make


def xmas_look(name):
    """A Winter Bells spa look (#2052): its posy, as a CatPass theme has one."""
    def make(mat, _makers):
        return _move(xmas.CARDS[name](mat), turn=-14)
    return make


# an outfit whose look is all on its front, turned to face the camera (front right) instead of the usual -20
FACE_TURN = {"Tiara": 40}


# (#2995) a back accessory is seen from behind, where its look is, and a flat one (the cape) tipped up toward the
# camera: (turn, tip in degrees about the across axis)
BACK_POSE = {"ExplorerPack": (160, 0), "FairyWings": (180, -15), "CozyCape": (180, -25)}


def _posed(makers, mat, name, at=(0, 0, 0), scale=1.0):
    """An outfit model turned as its picture shows it: a back piece from behind and tipped, the rest as FACE_TURN."""
    objs = _model(makers, mat, "CleanACat_Outfit_" + name)
    turn, tip = BACK_POSE.get(name, (FACE_TURN.get(name, -20), 0))
    if tip:
        m = Matrix.Rotation(math.radians(tip), 4, "X")
        for ob in objs:
            ob.matrix_world = m @ ob.matrix_world
    return _move(objs, at=at, turn=turn, scale=scale)


# (#2996) a back piece drawn worn on a pet, seen from behind; none now: the cape worn read as a whole cat (Review-QA),
# so it is drawn alone from behind like the wings and the pack.
WORN: dict = {}


def _worn(makers, mat, name, pet):
    """`name` on `pet` at its OutfitBack spot and OutfitScale (pets.pet_rbx_extras), the pet's own back piece and
    stars left off, turned to show the back."""
    import cats
    import pets
    spec = pets.ALL[pet]
    d = cats.dims(spec, "walk")
    k = cats.scale_of(spec, "walk")
    (_bx, by0, bz0), (_bsx, _bsy, bsz) = d["body"]
    back = Vector((0.0, by0, bz0 + bsz / 2)) * k
    body = []
    for ob in _model(makers, mat, pets.PREFIX + pet):
        if ob.name.endswith("_Prop2"):
            bpy.data.objects.remove(ob, do_unlink=True)
        else:
            body.append(ob)
    piece = _move(_model(makers, mat, "CleanACat_Outfit_" + name), at=tuple(back), scale=k)
    return _move(body + piece, turn=-45)


def cape_card(mat, _makers):
    """(#2996) The Cozy cape's card: the cape hung up as capes are drawn, a red cape widening to its foot with two
    darker folds, a white fur hem along the foot, the white fur ruff across its top and the two gold buttons. Worn it
    lies over the pet's back (outfits.cozy_cape), which reads as a bench or a flag on a card; hung up it reads as a
    cape. Same colours as the model."""
    b = common.Builder()
    up = (math.radians(90), "X")
    foot = [(-0.72 + 1.44 * i / 8, -0.62 - 0.05 * math.sin(math.pi * i / 8)) for i in range(9)]   # a soft round foot
    b.prism((0, 0, 0), foot + [(0.2, 0.62), (-0.2, 0.62)], 0.08, outfits.RED, rot=up)
    for x in (-0.36, 0.0, 0.36):                                       # three folds fanning out from the neck
        tx, bx = x * 0.25, x
        length = math.hypot(bx - tx, 1.12)
        b.box(((tx + bx) / 2, -0.05, -0.02), (0.045, 0.03, length), outfits.RED_DARK, bevel=False,
              rot=(-math.atan2(bx - tx, 1.12), "Y"))
    for i in range(8):                                                 # the white fur hem along the foot
        x0, z0 = foot[i]
        x1, z1 = foot[i + 1]
        b.box(((x0 + x1) / 2, -0.01, (z0 + z1) / 2 - 0.02), (abs(x1 - x0) + 0.03, 0.14, 0.14), outfits.WHITE,
              rot=(math.atan2(z1 - z0, x1 - x0), "Y"))
    b.sphere((0, -0.01, 0.64), 0.17, outfits.WHITE, segments=10, rings=6, scale=(2.0, 1.0, 0.8))   # the fur ruff
    for x in (-0.12, 0.12):
        b.sphere((x, -0.16, 0.58), 0.05, outfits.GOLD, segments=8, rings=5)                # the buttons
    return [b.finalize("CleanACat_CapeCard", mat)]


CARDS = {"CozyCape": cape_card}    # (#2996) a picture drawn for the card where the model itself does not read


def outfit(name):
    """A CatPass outfit (#1883, #1983): the outfit by itself, turned a little, as the crates are."""
    if name in CARDS:
        return CARDS[name]

    def make(mat, makers):
        if name in WORN:
            return _worn(makers, mat, name, WORN[name])
        return _posed(makers, mat, name)
    return make


def pack(name):
    """A looks pack (#2361): what is in it together, the spa look's centrepiece behind and the two outfits in front on
    a low stage in the pack's colours, so the card shows every item. No words."""
    stage_sw, rim_sw = {"Stylish": ("night_sky", "neon_pink"), "Royal": ("royal_berry", "gold_mid")}[name]
    theme = {"Stylish": "Disco", "Royal": "Royal"}[name]
    head, neck = {"Stylish": ("CoolCap", "GoldChain"), "Royal": ("Tiara", "PearlCollar")}[name]

    def make(mat, makers):
        b, g = common.Builder(), common.Builder()
        b.cyl((0, 0, 0.15), 2.8, 0.3, stage_sw, segments=24)                                  # the stage
        b.ring((0, 0, 0.22), 2.8, 0.12, 0.16, rim_sw, segments=24, bevel=False)               # its rim
        cloth, trim, light, _paid = themes.THEMES[theme]
        themes.CENTRES[theme](b, g, trim, light, x=0.0, cz=2.9, hang=False)
        b.cyl((0, 0, 1.0), 0.12, 1.5, trim, segments=8, bevel=False)                          # a post up to it
        objs = [b.finalize("CleanACat_PackStage", mat), g.finalize("CleanACat_PackStage_Glow", mat)]
        big = head in FACE_TURN                     # the tiara, turned to the camera, a touch bigger and nearer
        objs += _move(_model(makers, mat, "CleanACat_Outfit_" + head),
                      at=(-1.4, -1.3, 0.75) if big else (-1.45, -1.2, 0.75),
                      turn=FACE_TURN.get(head, -20), scale=4.2 if big else 3.6)
        objs += _move(_model(makers, mat, "CleanACat_Outfit_" + neck), at=(1.5, -1.2, 2.25), turn=-20, scale=3.2)
        return objs
    return make


# (#2995) the accessory packs: (back piece, face piece, chest piece), the stage and rim colours
ACCESSORY_PACKS = {
    "Adventure": (("ExplorerPack", "RoundSpecs", "Bandana"), ("caramel_wood", "spa_mint")),
    "Dreamy": (("FairyWings", "HeartShades", "BellCollar"), ("pastel_lilac", "pearl")),
}


def accessory_pack(name):
    """An accessory pack (#2995): its three pet accessories on a low stage in the pack's colours, the back piece big
    behind (seen from behind, where its look is), the glasses and the chest piece in front, so the card shows every
    item. No words."""
    (back, face, chest), (stage_sw, rim_sw) = ACCESSORY_PACKS[name]

    def make(mat, makers):
        b = common.Builder()
        b.cyl((0, 0, 0.15), 3.0, 0.3, stage_sw, segments=24)                                  # the stage
        b.ring((0, 0, 0.22), 3.0, 0.12, 0.16, rim_sw, segments=24, bevel=False)               # its rim
        objs = [b.finalize("CleanACat_PackStage", mat)]
        objs += _posed(makers, mat, back, at=(0.0, 1.4, 2.0), scale=5.5)
        objs += _posed(makers, mat, face, at=(-2.0, -1.2, 0.9), scale=5.0)
        objs += _posed(makers, mat, chest, at=(2.0, -1.4, 2.2), scale=4.5)
        return objs
    return make


# tier: the stopwatch's colour, how far round the hand is, and the time left the tier covers
FINISH = {1: ("spa_mint", 60, "5m"), 2: ("pastel_sky", 130, "30m"), 3: ("pastel_lilac", 200, "2h"),
          4: ("spa_bubblegum", 270, "8h"), 5: ("gold_mid", 340, "8h+")}


def finish(tier):
    col, sweep, label = FINISH[tier]

    def at(u, v, d=0.0):                       # across, up and toward the camera, for a watch facing it
        return tuple(Matrix.Rotation(AZ, 3, "Z") @ Vector((u, -d, v)))

    def make(mat, makers):
        b = common.Builder()
        b.cyl(at(0, 0), 1.3, 0.5, col, segments=32, rot=FACE)
        b.cyl(at(0, 0, 0.26), 1.06, 0.04, "milk", segments=32, bevel=False, rot=FACE)
        b.box(at(0, 1.5), (0.5, 0.36, 0.44), col, bevel=False, rot=Matrix.Rotation(AZ, 3, "Z"))          # the crown
        b.box(at(0, 1.78), (0.8, 0.4, 0.2), "gold_mid", bevel=False, rot=Matrix.Rotation(AZ, 3, "Z"))
        for i in range(sweep // 10 + 1):                                                                    # time gone
            a = math.radians(i * 10)
            b.cyl(at(0.5 * math.sin(a), 0.5 * math.cos(a), 0.285 + 0.0006 * i), 0.5, 0.02, col, segments=12, bevel=False, rot=FACE)
        for k in range(12):                                                                                 # ticks
            a = math.radians(k * 30)
            b.cyl(at(0.92 * math.sin(a), 0.92 * math.cos(a), 0.3), 0.06, 0.03, "fur_ink", segments=8, bevel=False, rot=FACE)
        a = math.radians(sweep)
        hand = Matrix.Rotation(AZ, 3, "Z") @ Matrix.Rotation(-a, 3, "Y")
        b.box(at(0.42 * math.sin(a), 0.42 * math.cos(a), 0.33), (0.14, 0.05, 0.9), "fur_ink", bevel=False, rot=hand)
        b.cyl(at(0, 0, 0.34), 0.14, 0.06, "fur_ink", segments=12, bevel=False, rot=FACE)
        objs = [b.finalize(f"CleanACat_Stopwatch{tier}", mat, bevel=0)]
        objs += word(label, 1.0 if len(label) < 3 else 0.82, at(0.55, -1.15, 0.9), mat)
        return objs
    return make


def counter(tier):
    """A counter tier (builds.py): a short stretch of the 20 stud skin, its room side to the camera, and the tier's
    number big in front, as the tubs have theirs. The four tiers differ in colour and in the front's panels."""
    def make(mat, makers):
        objs = _model(makers, mat, f"CleanACat_Build_Counter{tier}")
        for ob in objs:
            ob.matrix_world = Matrix.Diagonal((0.32, 1.0, 1.0, 1.0)) @ ob.matrix_world
        _move(objs, turn=180)
        lo, hi = common.bounds(objs)
        size = (hi.z - lo.z) * 1.15
        words = word(str(tier), size, ((lo.x + hi.x) / 2 + (hi.x - lo.x) * 0.3, lo.y - 0.6, lo.z + size * 0.2), mat)
        if tier == 4:                                  # the gold marble twinkles, as the Golden bow does
            objs.append(_twinkles(objs, mat, ((0.08, 1.05, 0.12), (0.62, 1.12, 0.09), (0.02, 0.35, 0.08))))
        return objs + words
    return make


def plants(mat, makers):
    """Three potted plants, big to small, for the three plant spots."""
    objs = []
    for x, y, k, turn in ((-1.2, 0.8, 1.0, 0), (1.3, 0.9, 0.82, 70), (0.4, -1.5, 0.66, 150)):
        objs += _move(_model(makers, mat, "CleanACat_Build_PottedPlant"), at=(x, y, 0), turn=turn, scale=k)
    return objs


def wallpaper(mat, makers):
    """A corner of the room papered: two cream walls under a mint band with the pale sky bubble paper over it, as
    builds.build_wallpaper draws it, and a roll of the paper leaning in front."""
    import builds
    b, d = common.Builder(), common.Builder()
    W, S, H, band = 4.4, 3.0, 4.2, 1.1
    b.box_base((0, 0, 0), (W, 0.2, band), "spa_cream", bevel=False)                            # the back wall
    b.box_base((-W / 2 + 0.1, -S / 2 + 0.1, 0), (0.2, S - 0.2, band), "spa_cream", bevel=False)   # the side wall
    b.box_base((0.1, -0.13, band - 0.04), (W - 0.2, 0.06, 0.16), "spa_mint", bevel=False)      # the cap rail
    b.box_base((-W / 2 + 0.23, -S / 2 + 0.07, band - 0.04), (0.06, S - 0.34, 0.16), "spa_mint", bevel=False)
    b.box_base((0, 0, band), (W, 0.2, H - band), "tile_sky", bevel=False)                     # the paper
    b.box_base((-W / 2 + 0.1, -S / 2 + 0.1, band), (0.2, S - 0.2, H - band), "tile_sky", bevel=False)
    k = 0
    for u, z, r in ((-1.2, 2.0, 0.42), (0.1, 3.3, 0.36), (1.3, 2.2, 0.5), (0.4, 1.7, 0.28), (1.6, 3.6, 0.3)):
        k += 1
        col = builds.BUBBLES[k % len(builds.BUBBLES)]
        d.cyl((u, -0.11, z), r, 0.02, col, segments=12, bevel=False, rot=(math.pi / 2, "X"))
        d.cyl((u - 0.35 * r, -0.125, z + 0.35 * r), 0.25 * r, 0.02, "milk", segments=8, bevel=False,
              rot=(math.pi / 2, "X"))
    for v, z, r in ((-0.9, 2.6, 0.4), (-1.9, 1.7, 0.3), (-1.7, 3.5, 0.34)):
        k += 1
        col = builds.BUBBLES[k % len(builds.BUBBLES)]
        d.cyl((-W / 2 + 0.21, v, z), r, 0.02, col, segments=12, bevel=False, rot=(math.pi / 2, "Y"))
        d.cyl((-W / 2 + 0.225, v - 0.35 * r, z + 0.35 * r), 0.25 * r, 0.02, "milk", segments=8, bevel=False,
              rot=(math.pi / 2, "Y"))
    tilt = Matrix.Rotation(math.radians(-14), 3, "X")                                         # the roll, leaning
    b.cyl((0.9, -1.3, 1.25), 0.38, 2.4, "tile_sky", segments=12, bevel=False, rot=tilt)
    for z, col in ((0.75, "spa_bubblegum"), (1.35, "pastel_butter"), (1.85, "spa_mint")):
        p = tilt @ Vector((0, 0, z - 1.25))
        d.cyl((0.9 + p.x, -1.3 + p.y, 1.25 + p.z), 0.395, 0.18, col, segments=12, bevel=False, rot=tilt)
    return [b.finalize("CleanACat_WallpaperCard", mat, bevel=0), d.finalize("CleanACat_WallpaperCard_Dots", mat,
                                                                                    bevel=0)]


def fish_tank(mat, makers):
    """The fish tank with the water's front face taken off, so the fish, weed and bubbles show through."""
    import bmesh
    objs = _model(makers, mat, "CleanACat_Build_FishTank")
    for ob in objs:
        if not ob.name.endswith("_Decor"):
            continue
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        front = [f for f in bm.faces if abs(f.normal.y + 1) < 1e-3
                 and all(abs(v.co.y - (-0.7 - 0.48)) < 2e-3 for v in f.verts) and f.calc_area() > 4]
        bmesh.ops.delete(bm, geom=front, context="FACES")
        bm.to_mesh(ob.data)
        bm.free()
    return objs


def rug_set(mat, makers):
    """The rug with a tub standing on it, as the game lays one under each tub."""
    rug = _model(makers, mat, "CleanACat_Build_Rug")
    tub = _model(makers, mat, "CleanACat_Station_Tub")
    _move(tub, at=(0, 0, 0.11))
    return rug + tub


def spa_sign(tier):
    """A Spa Sign tier (builds.py) on a stretch of the pink shop front over a mint door, as it hangs over the
    entrance, and the tier's number: the sign alone is a thin strip at card size."""
    def make(mat, makers):
        b = common.Builder()
        b.box_base((0, 0.2, -4.9), (13.0, 0.4, 7.0), "spa_bubblegum", bevel=False)            # the shop front
        b.box_base((0, -0.04, -4.9), (4.8, 0.1, 4.28), "offwhite", bevel=False)              # the door's trim
        b.box_base((0, -0.1, -4.9), (4.2, 0.1, 4.0), "spa_mint", bevel=False)                # the door
        b.box((1.4, -0.2, -3.0), (0.2, 0.12, 0.7), "gold_mid", bevel=False)                  # its handle
        objs = [b.finalize(f"CleanACat_SignCard{tier}", mat, bevel=0)]
        objs += _model(makers, mat, f"CleanACat_Build_SpaSign{tier}")
        objs += word(str(tier), 3.4, (4.6, -1.2, -4.0), mat)
        return objs
    return make


def spa_tier(tier):
    """The spa at a tier (#1989): the small plot's front with the pieces that tier brings (2 the awning, wood frames,
    flowers and lamps; 3 the marble front and its bulbs), and the tier's number."""
    def make(mat, makers):
        objs = []
        for ob in _model(makers, mat, "CleanACat_Area_SpaPlot"):
            m = re.search(r"_Show_Tier(\d+)_", ob.name)
            if m and int(m.group(1)) > tier:
                bpy.data.objects.remove(ob, do_unlink=True)
            else:
                objs.append(ob)
        lo, hi = common.bounds(objs)
        objs += word(str(tier), 9.0, (hi.x - 9.0, lo.y - 3.0, lo.z + 5.5), mat)
        return objs
    return make


def rinser(tier):
    """A Rinser tier (builds.py) on the tub it stands on, turned so the rinser shows at the back of the tub, without
    the tub's foam, and the tier's number."""
    def make(mat, makers):
        tub = []
        for ob in _model(makers, mat, "CleanACat_Station_Tub"):     # no foam or bubbles: they hide a jug or a hose
            if ob.name.endswith(("_Foam", "_Bubbles", "_Stream")):
                bpy.data.objects.remove(ob, do_unlink=True)
            else:
                tub.append(ob)
        objs = _move(tub + _model(makers, mat, f"CleanACat_Build_Rinser{tier}"), turn=45)   # rinser in view
        lo, hi = common.bounds(objs)
        size = min(hi.z - lo.z, 4.0) * 0.75
        objs += word(str(tier), size, (lo.x + (hi.x - lo.x) * 0.15, lo.y - 0.6, lo.z + size * 0.25), mat)
        return objs
    return make


SHOTS = {
    "shop_Build_BrushTable": station("CleanACat_Station_BrushTable"),
    "shop_Build_Dryer": station("CleanACat_Station_Dryer"),
    "shop_Build_BubbleBath": station("CleanACat_Station_BubbleBath"),
    "shop_Build_Pawdicure": station("CleanACat_Station_Pawdicure"),
    "shop_Build_SecondTub": tubs(2),
    "shop_Build_ThirdTub": tubs(3),
    "shop_Build_FourthTub": tubs(4),
    "shop_Build_Garden": station("CleanACat_Area_Garden"),
    "shop_Build_CatHotel": station("CleanACat_Area_Hotel"),
    "shop_Build_HotelRoom3": hotel_room(3),
    "shop_Build_HotelRoom4": hotel_room(4),
    "shop_Tool_BubbleSoap": tool("CleanACat_Tool_SpongeBubble"),
    "shop_Tool_ProBrush": tool("CleanACat_Tool_BrushFluffy"),
    # the tool levels (#2916, switch toolLevels, ToolRules ids): Sponge and Brush level 2 are Bubble Soap and Pro Brush
    "shop_Tool_SpongeL3": tool("CleanACat_Tool_SpongeSparkle"),
    "shop_Tool_BrushL3": tool("CleanACat_Tool_BrushGolden"),
    "shop_Tool_ShowerL2": shower("CleanACat_Tool_ShowerRain"),
    "shop_Tool_ShowerL3": shower("CleanACat_Tool_ShowerGolden"),
    "shop_Tool_ClipperL2": tool("CleanACat_Tool_ClipperLoop"),
    "shop_Tool_ClipperL3": tool("CleanACat_Tool_ClipperGolden"),
    "shop_Tool_DryerL2": tool("CleanACat_Tool_DryerTurbo"),       # (#4729) no air out of the mouth: three waves read as fingers
    "shop_Tool_DryerL3": tool("CleanACat_Tool_DryerGolden"),
    "shop_Bow_Silk": bow("Double", 2),
    "shop_Bow_Satin": bow("Royal", 2),
    "shop_Bow_Golden": bow("Golden", 3),
    "shop_Coins2x": coins2,
    "shop_Coins3x": coins3,
    "shop_Coins4x": coins4,
    "shop_EveryPass": every_pass,
    "shop_CatPass1": cat_pass,
    "shop_ThankYou": thank_you,
    "shop_Crate1": crates(1),
    "shop_Crate5": crates(5),
    "shop_GiftOpen": gift_open,
    **{"shop_Crate" + k: crate_kind(m) for k, m in CRATE_KINDS.items()},
    "shop_CrateCosmetic": crate_cosmetic,
    **{"shop_Theme" + k: spa_theme(k) for k in themes.THEMES},
    **{"shop_Theme" + k: xmas_look(k) for k in xmas.CARDS},
    **{"shop_Outfit" + k: outfit(k) for k in outfits.OUTFITS},
    "shop_PackStylish": pack("Stylish"),
    "shop_PackRoyal": pack("Royal"),
    **{"shop_Pack" + k: accessory_pack(k) for k in ACCESSORY_PACKS},
    **{f"shop_Finish{t}": finish(t) for t in FINISH},
    # the Build catalogue's rows (builds.py, switch buildCatalogue)
    "shop_Build_FrontGarden": station("CleanACat_Build_FrontGarden"),
    **{f"shop_Build_Counter{t}": counter(t) for t in (1, 2, 3, 4)},
    "shop_Build_PottedPlants": plants,
    "shop_Build_BubbleWallpaper": wallpaper,
    "shop_Build_FishTank": fish_tank,
    "shop_Build_Chandelier": station("CleanACat_Build_Chandelier"),
    "shop_Build_RugSet": rug_set,
    **{f"shop_Build_SpaSign{t}": spa_sign(t) for t in (1, 2, 3)},
    **{f"shop_Build_SpaTier{t}": spa_tier(t) for t in (2, 3)},
    **{f"shop_Build_Rinser{t}": rinser(t) for t in (1, 2, 3, 4)},
    "shop_Build_TowelRack": station("CleanACat_Build_TowelRack"),
    "shop_Build_CafeCorner": station("CleanACat_Build_CafeCorner"),
    "shop_Build_GroomingRoom": station("CleanACat_Build_GroomingRoom"),
    # the waiting seats' three builds (#1867, the Seats line of #1864): two chairs, a bench for three, a covered
    # bench for four
    **{f"shop_Build_WaitSeats{t}": station(f"CleanACat_Build_WaitSeats{t}") for t in (1, 2, 3)},
    # the Tub look line's five steps (#1864, #2219): tin, wood, porcelain (the tub as it was), marble, gold
    **{f"shop_Build_TubLook{t}": tub_look("CleanACat_Station_Tub" + k)
       for t, k in ((0, "_Tin"), (1, "_Wood"), (2, ""), (3, "_Marble"), (4, "_Gold"))},
}

# a view of its own where the shop's low one hides the thing: (azimuth, elevation) in degrees
VIEWS = {
    "shop_Build_SecondTub": (18, 26), "shop_Build_ThirdTub": (18, 34), "shop_Build_FourthTub": (18, 34),
    "shop_Build_Garden": (28, 36), "shop_Build_CatHotel": (24, 34),
    "shop_Build_BrushTable": (24, 22), "shop_Build_Dryer": (24, 22), "shop_Build_BubbleBath": (24, 26),
    "shop_Build_Pawdicure": (24, 22), "shop_Crate5": (18, 20), "shop_Crate1": (18, 22),
    "shop_Tool_BubbleSoap": (24, 24), "shop_Tool_ProBrush": (24, 24),
    **{f"shop_Tool_{t}": (24, 24) for t in ("SpongeL3", "BrushL3", "ShowerL2", "ShowerL3")},
    **{f"shop_Tool_{t}": (24, 60) for t in ("ClipperL2", "ClipperL3")},
    **{f"shop_Tool_{t}": (-54, 14) for t in ("DryerL2", "DryerL3")},   # from the side: barrel, mouth and grip show
    "shop_Build_FrontGarden": (24, 34), "shop_Build_RugSet": (22, 36), "shop_Build_PottedPlants": (24, 20),
    "shop_Build_BubbleWallpaper": (30, 14), "shop_Build_FishTank": (18, 12), "shop_Build_Chandelier": (24, 16),
    **{f"shop_Build_Counter{t}": (20, 26) for t in (1, 2, 3, 4)},
    **{f"shop_Build_SpaSign{t}": (12, 8) for t in (1, 2, 3)},
    **{f"shop_Build_Rinser{t}": (24, 22) for t in (1, 2, 3, 4)},
    "shop_Build_TowelRack": (24, 16), "shop_Build_CafeCorner": (24, 26), "shop_Build_GroomingRoom": (24, 24),
    **{f"shop_Build_WaitSeats{t}": (24, 22) for t in (1, 2, 3)},
    **{f"shop_Build_TubLook{t}": (18, 26) for t in (0, 1, 2, 3, 4)},
    **{f"shop_Build_SpaTier{t}": (12, 7) for t in (2, 3)},
    **{"shop_Theme" + k: (20, 14) for k in themes.THEMES},
    **{"shop_Outfit" + k: (22, 20) for k in outfits.OUTFITS},
    "shop_OutfitCozyCape": (18, 10),          # (#2996) the hung cape from the front, nearly level
    **{"shop_Theme" + k: (20, 14) for k in xmas.CARDS},
    "shop_EveryPass": (20, 22),
    "shop_GiftOpen": (18, 20),
    "shop_CatPass1": (20, 14), "shop_ThankYou": (20, 16),
    "shop_ThemeSnowyRoof": (24, 26), "shop_ThemeGingerbreadCounter": (14, 12),
}
