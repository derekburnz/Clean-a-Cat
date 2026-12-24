"""Ad test pictures (issue #4338): the ads drawn from our own models for the three campaigns.

    python ad_round.py <raw folder> [shot,shot] [--final]        the 3D renders (bpy venv, README.md)
    python ad_round.py <raw folder> --compose <out folder>       the finished 1920 by 1080 ads (Pillow only)

  SPA, the clean and satisfy crowd      spa-stripe   one bright clean stripe wiped through a filthy cat, the sponge at its end
                                        spa-steps    the same cat filthy, in foam, then clean, in three panels
                                        spa-bath     the store page's bath, centred and bigger, no words (the owner's pick)
  CATS, the cat collectors              cats-mystery half a plain muddy cat, half the Special cat that was under the mud
                                        cats-crowd   a tight crowd of rare cats, the Phoenix cat in front, the name on top
                                        cats-shadow  the dark shape of a cat with bright eyes and a gold question mark
  STYLE, the decorators and dressers    style-star     a tuxedo cat in a top hat and heart glasses, confetti
                                        style-makeover the same cat and tub plain on the left, dressed up on the right

Rules: one big subject, no words but the name, never "free", no hands, nothing that matters in the bottom
tenth (the player count sits there) or in the corners. Only things the game really has. The STYLE cats are posed and
dressed by ad_style.py. The owner uploads store art.
Font: TITLE_FONT (Lilita One, OFL), as in store_compose.py.
"""

import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

W, H = 1920, 1080
STEPS_CAT, STRIPE_CAT, MYSTERY_CAT = "Ginger", "Cotton", "Stardust"
SHADOW_CAT = "Ginger"                             # a plain cat shape: a Special cat's headwear hides the ears
SHADOW_EYES = ((340, 520, 550, 790), (708, 520, 920, 790))        # where its two eyes sit in the finished ad
# name, place across, back, up (the back row stands on a hidden step) and size
CROWD = (("Djinn", -2.75, 1.4, 0.62, 1.05), ("WhiteTiger", -0.98, 1.5, 0.8, 1.05), ("Moonstag", 0.98, 1.5, 0.8, 1.05),
         ("Jade", 2.75, 1.4, 0.62, 1.05), ("Clockwork", -1.75, 0.3, 0.1, 1.25), ("Phoenix", 0.0, -0.7, 0.0, 1.5),
         ("Stardust", 1.75, 0.3, 0.1, 1.25))


# ------------------------------------------------------------------ 3D: cats in cat studs (store_art.py's scene)
def _muddied(sa, cats, name, mat, at=(0, 0, 0), k=1.0):
    """The cat with its whole coat under mud: the same body with its fur in the mud's own colours, no markings, no head
    piece, and the game's dirty pieces on top. The eyes, nose and cheeks stay clear, as in the game."""
    book = next(b for b in (cats.ROSTER, cats.EXTRA_CATS, cats.NEW_COATS, cats.SPECIAL_CATS) if name in b)
    keep = book[name]
    book[name] = {**keep, "fur": "mud_wet", "second": "mud", "third": "mud", "face": (), "mark": None, "sparkle": False,
                  "ears": "mud", "tip": "mud", "socks": "mud", "muzzle": None, "pattern": "solid", "glow_eyes": False,
                  "mane": None, "ruff": None, "tiles": False}
    try:
        objs = sa.cat_state(name, mat, "sit", "dirty", at, k)
    finally:
        book[name] = keep
    out = []
    for o in objs:
        if o.get("rides"):
            sa._remove(o)
        else:
            out.append(o)
    return out


def shots():
    import bpy  # noqa: F401
    from mathutils import Vector

    import ad_style
    import builds
    import cats
    import common
    import stations
    import store_art as sa

    def head(name, mat, out, res, state, span, top):
        """The cat's head and chest, straight on. Every state of a cat shares one camera, framed on the clean cat's head."""
        probe = cats.build_cat(name, mat, body="sit")
        lo, hi = common.bounds([o for o in probe if o.name.endswith("_Head")])
        for o in probe:
            sa._remove(o)
        focus = (Vector((-span, lo.y, hi.z + top - span * 2 * 9 / 16)), Vector((span, lo.y + 0.1, hi.z + top)))
        objs = _muddied(sa, cats, name, mat) if state == "mud" else sa.cat_state(name, mat, "sit", "plain")
        return sa.render(objs, focus, out, res, az=0, el=5, margin=1.0, lens=80)

    def panel(name, mat, out, res, state):
        """One panel of the three steps: the sitting cat, upright frame."""
        objs = _muddied(sa, cats, name, mat) if state == "mud" else sa.cat_state(name, mat, "sit", "plain")
        lo, hi = common.bounds([o for o in objs if "_Mud" not in o.name and "_Tail" not in o.name])
        if state == "foam":
            # a heap of small balls, most in a pale blue: the lights burn pure white lather out to a blank patch
            fm, rnd = sa.Builder(), random.Random(11)
            for row in range(9):
                f = row / 8                                        # 0 the front foot of the heap, 1 its top at the chest
                n = 13 - row // 2
                for i in range(n):
                    x = (i - (n - 1) / 2) * 0.17 + (row % 2) * 0.08 + rnd.uniform(-0.03, 0.03)
                    r = rnd.uniform(0.10, 0.155)
                    z = -0.12 + 0.62 * f + 0.10 * abs(x) + rnd.uniform(-0.03, 0.03)
                    stations.foam_bubble(fm, x, -0.95 + 0.42 * f, z, r, "foam" if rnd.random() < 0.12 else "tile_sky")
            for x, r, swatch in ((-0.3, 0.1, "tile_sky"), (-0.16, 0.13, "foam"), (0.0, 0.145, "tile_sky"), (0.16, 0.13, "foam"),
                                 (0.3, 0.1, "tile_sky")):                       # a low cap between the ears, nothing on top of it
                stations.foam_bubble(fm, x, -0.26, hi.z - 0.41, r, swatch)
            objs += sa._fresh([common.shade_smooth(fm.finalize("Foam", mat, bevel=0))])
        if state == "clean":
            import props
            spec = cats.spec_of(name)
            spot, tip = cats.bow_side(spec, "sit")
            at = Vector(cats.joints(spec, "sit")["Head"]) + Vector(spot) * cats.scale_of(spec, "sit")
            bow = props.build_bow(list(props.BOWS)[1], mat)
            turn = sa.Matrix.Translation(at) @ sa.Matrix.Rotation(math.radians(tip), 4, "Y") @ sa.Matrix.Scale(0.8, 4)
            for o in bow:
                o.matrix_world = turn @ o.matrix_basis
            objs += sa._fresh(bow)
        for o in [o for o in objs if "_Tail" in o.name]:        # beside the cat it reads as a loose lump
            objs.remove(o)
            sa._remove(o)
        side = 0.035 if state == "clean" else 0.0                      # room for the bow on the right
        focus = (Vector((side - 0.74, lo.y, hi.z + 0.42 - 2.3)), Vector((side + 0.74, lo.y + 0.3, hi.z + 0.42)))
        return sa.render(objs, focus, out, res, az=0, el=6, margin=1.0, lens=80)

    def tool_sponge(mat, out, res):
        sp = sa.sponge(mat, (0, 0, 0), rot_z=-18, tilt=-22)
        return sa.render(sp, sp, out, res, az=14, el=16, margin=1.12, lens=70)

    def foam(mat, out, res):
        """One tidy foam pile on its own, stamped along the wiped edges."""
        fm = sa.Builder()
        for x, y, z, r in ((0, 0, 0, 0.5), (0.45, 0.05, -0.04, 0.36), (-0.44, 0.02, -0.03, 0.38), (0.15, -0.2, 0.26, 0.3)):
            stations.foam_bubble(fm, x, y, z, r)
        ob = sa._fresh([common.shade_smooth(fm.finalize("Foam", mat, bevel=0))])
        return sa.render(ob, ob, out, res, az=0, el=12, margin=1.1, lens=70)

    def crowd(mat, out, res):
        objs = []
        for name, x, y, z, k in CROWD:
            objs += sa.cat_state(name, mat, "sit", "plain", (x, y, z), k, rot_z=-3.2 * x)
        focus = (Vector((-2.75, -1.4, 0.95)), Vector((2.75, 0, 0.95 + 5.5 * 9 / 16)))
        return sa.render(objs, focus, out, res, az=0, el=7, margin=1.0, lens=70)

    def thing(build, mat, out, res):
        ob = sa._fresh(build(mat))
        return sa.render(ob, ob, out, res, az=10, el=6, margin=1.05, lens=60)

    sm, big = (960, 540), (W, H)
    tall, tallb = (400, 620), (800, 1240)
    return {
        "stripe-mud": (lambda m, o, r: head(STRIPE_CAT, m, o, r, "mud", 0.98, 0.26), sm, big),
        "stripe-clean": (lambda m, o, r: head(STRIPE_CAT, m, o, r, "clean", 0.98, 0.26), sm, big),
        "mystery-mud": (lambda m, o, r: head(MYSTERY_CAT, m, o, r, "mud", 1.22, 0.58), sm, big),
        "mystery-clean": (lambda m, o, r: head(MYSTERY_CAT, m, o, r, "clean", 1.22, 0.58), sm, big),
        "steps-mud": (lambda m, o, r: panel(STEPS_CAT, m, o, r, "mud"), tall, tallb),
        "steps-foam": (lambda m, o, r: panel(STEPS_CAT, m, o, r, "foam"), tall, tallb),
        "steps-clean": (lambda m, o, r: panel(STEPS_CAT, m, o, r, "clean"), tall, tallb),
        "bath": (sa.thumb_spa, (800, 800), (1600, 1600)),
        "star": (ad_style.star, sm, big),
        "makeover-plain": (lambda m, o, r: ad_style.makeover(False, m, o, r), sm, big),
        "makeover-fancy": (lambda m, o, r: ad_style.makeover(True, m, o, r), sm, big),
        "chandelier": (lambda m, o, r: thing(builds.build_chandelier, m, o, r), (400, 400), (800, 800)),
        "plant": (lambda m, o, r: thing(builds.build_potted_plant, m, o, r), (400, 400), (800, 800)),
        "shadow": (lambda m, o, r: head(SHADOW_CAT, m, o, r, "clean", 1.08, 0.3), sm, big),
        "sponge": (tool_sponge, (400, 400), (900, 900)),
        "foam": (foam, (300, 300), (400, 400)),
        "crowd": (crowd, sm, big),
    }


# ------------------------------------------------------------------ 2D: the finished ads
def _paint():
    """thumb_round.py's drawing helpers (Pillow only; imported late so the 3D half needs no fonts)."""
    import thumb_round as tr
    return tr, tr.sc


def _full(raw, key):
    from PIL import Image
    im = Image.open(os.path.join(raw, f"raw-{key}.png")).convert("RGBA")
    return im if im.size == (W, H) else im.resize((W, H), Image.LANCZOS)


def _solid(im):
    """The render without its floor shadow, which is pure black and see-through (nearly solid right under a tool)."""
    from PIL import ImageChops
    r, g, b, a = im.split()
    lit = ImageChops.lighter(ImageChops.lighter(r, g), b).point(lambda v: 255 if v > 14 else 0)
    im.putalpha(ImageChops.multiply(a.point(lambda v: 0 if v < 200 else v), lit))
    return im


def _on(bg, art, at=(0, 0)):
    layer = bg.copy()
    layer.alpha_composite(art, at)
    return layer


EARTH = ((126, 98, 76), (62, 44, 34))             # the ground behind a muddy cat


def _warm(art):
    """A muddy render with its browns warmed: plain, they read as grey beside the other tiles on the page."""
    return _lively(art, 1.4, 0.93)


def _mud(raw, key):
    _, sc = _paint()
    return _on(sc.backdrop_plain((W, H), *EARTH), _warm(_solid(_full(raw, key))))


def _lively(art, colour=1.25, light=1.07):
    """The Part render's coats at the strength the game's own tiles have."""
    from PIL import ImageEnhance
    lit = ImageEnhance.Brightness(ImageEnhance.Color(art.convert("RGB")).enhance(colour)).enhance(light).convert("RGBA")
    lit.putalpha(art.getchannel("A"))
    return lit


def _glow(bg, art, colour, size, strength):
    """A soft light round the edge of `art`, so the subject stands off the ground behind it."""
    from PIL import Image, ImageFilter
    small = art.getchannel("A").resize((W // 4, H // 4)).filter(ImageFilter.GaussianBlur(size / 4))
    lit = Image.new("RGBA", bg.size, colour + (0,))
    lit.putalpha(small.resize(bg.size).point(lambda v: min(255, int(v * strength))))
    bg.alpha_composite(lit)


def _split_line(bg, x, colour=(255, 255, 255), lw=9):
    from PIL import Image, ImageDraw, ImageFilter
    line = Image.new("RGBA", bg.size, (0, 0, 0, 0))
    ImageDraw.Draw(line).rectangle((x - lw - 4, 0, x + lw + 4, H), fill=(40, 30, 60, 110))
    line = line.filter(ImageFilter.GaussianBlur(lw * 0.8))
    ImageDraw.Draw(line).rectangle((x - lw, 0, x + lw - 1, H), fill=colour + (255,))
    bg.alpha_composite(line)


def _rays(inner, outer, cx, cy, n=22):
    """A bright sunburst: `inner` rays over `outer`, softened towards the edge."""
    from PIL import Image, ImageDraw
    k = 2
    im = Image.new("RGBA", (W * k, H * k), outer + (255,))
    d = ImageDraw.Draw(im)
    for i in range(n):
        a, b = (2 * math.pi * (i + f) / n for f in (0, 0.5))
        far = 3 * W * k
        d.polygon([(cx * k, cy * k), (cx * k + far * math.cos(a), cy * k + far * math.sin(a)),
                   (cx * k + far * math.cos(b), cy * k + far * math.sin(b))], fill=inner + (255,))
    return im.resize((W, H), Image.LANCZOS)


def spa_stripe(raw):
    """Everything is under mud but the one stripe the sponge has just wiped, right across the cat's face."""
    from PIL import Image, ImageDraw, ImageFilter
    tr, sc = _paint()
    dirty = _mud(raw, "stripe-mud")
    clean = _on(sc.bubble_backdrop((W, H), seed=5), _solid(_full(raw, "stripe-clean")))
    # the stripe's middle line, from off the top left to the sponge
    a, b, half = (-160, 215), (1500, 800), 235
    ln = math.hypot(b[0] - a[0], b[1] - a[1])
    ux, uy = (b[0] - a[0]) / ln, (b[1] - a[1]) / ln

    def quad(w):
        return [(a[0] - uy * w, a[1] + ux * w), (b[0] - uy * w, b[1] + ux * w), (b[0] + uy * w, b[1] - ux * w),
                (a[0] + uy * w, a[1] - ux * w)]

    edge = Image.new("L", (W, H), 0)
    ImageDraw.Draw(edge).polygon(quad(half + 13), fill=255)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(quad(half), fill=255)
    dirty.paste((255, 255, 255, 255), (0, 0), edge.filter(ImageFilter.GaussianBlur(1.2)))
    dirty.paste(clean, (0, 0), mask.filter(ImageFilter.GaussianBlur(1.2)))
    foam = sc.crop_to_content(_solid(Image.open(os.path.join(raw, "raw-foam.png")).convert("RGBA")))
    for t, side, size in ((0.80, -1, 210), (0.89, 1, 250), (0.95, -1, 270), (1.0, 1, 300), (1.03, 0, 300)):
        f = sc.fit(foam, size, size)
        x, y = a[0] + ux * ln * t + uy * half * side * 0.98, a[1] + uy * ln * t - ux * half * side * 0.98
        dirty.alpha_composite(f, (int(x - f.width / 2), int(y - f.height / 2)))
    sponge = sc.fit(sc.crop_to_content(_solid(Image.open(os.path.join(raw, "raw-sponge.png")).convert("RGBA"))), 640, 560)
    sponge = sponge.rotate(-62, resample=Image.BICUBIC, expand=True)
    dirty.alpha_composite(sponge, (int(b[0] + 25 - sponge.width / 2), int(b[1] + 10 - sponge.height / 2)))
    tr._sparkles(dirty, ((0.075, 0.2, 0.075), (0.415, 0.30, 0.05)))
    return dirty


def spa_steps(raw):
    """Filthy, in foam, clean: three panels with an arrow between each, the name on top."""
    from PIL import Image, ImageDraw
    tr, sc = _paint()
    grounds = (sc.backdrop_plain((W, H), *EARTH), sc.bubble_backdrop((W, H), seed=8), _rays((255, 226, 120), (255, 205, 70), W // 2, 700))
    out = Image.new("RGBA", (W, H))
    third = W // 3
    for i, key in enumerate(("mud", "foam", "clean")):
        cell = grounds[i].crop(((W - third) // 2, 0, (W + third) // 2, H))
        art = Image.open(os.path.join(raw, f"raw-steps-{key}.png")).convert("RGBA")
        art = _warm(art) if key == "mud" else art
        k = 1.12 * third / art.width
        art = art.resize((int(art.width * k), int(art.height * k)), Image.LANCZOS)
        lay = Image.new("RGBA", (max(art.width, third), H + art.height), (0, 0, 0, 0))
        lay.paste(art, (0, H - art.height + 60))
        x = (lay.width - third) // 2
        cell.alpha_composite(lay.crop((x, 0, x + third, H)))
        out.paste(cell, (i * third, 0))
    for i in (1, 2):
        _split_line(out, i * third)
    d = ImageDraw.Draw(out)
    for i in (1, 2):
        cx, cy, s = i * third, H * 0.60, 62
        pts = [(cx - s, cy - s * 1.15), (cx + s * 1.1, cy), (cx - s, cy + s * 1.15)]
        d.line(pts + pts[:2], fill=sc.INK + (255,) if len(sc.INK) == 3 else sc.INK, width=34, joint="curve")
        d.line(pts + pts[:2], fill=(255, 255, 255, 255), width=14, joint="curve")
        d.polygon(pts, fill=(255, 255, 255, 255))
    tr._sparkles(out, ((0.70, 0.40, 0.055), (0.965, 0.52, 0.06), (0.72, 0.80, 0.045)))
    tr._name(out, W / 2, H * 0.115, W * 0.62, H * 0.2)
    return out


def spa_bath(raw):
    """The store page's bath without the name: the cat and the whole tub in the middle, as big as the frame allows."""
    from PIL import Image, ImageChops
    _, sc = _paint()
    bg = sc.bubble_backdrop((W, H))
    art = sc.soft_shadow_edges(sc.crop_to_content(Image.open(os.path.join(raw, "raw-bath.png")).convert("RGBA")))
    art = art.resize((round(art.width * H / art.height), H), Image.LANCZOS)
    ramp = Image.new("L", art.size, 255)                          # the floor shadow fades out before the picture's edge
    reach = art.width // 4
    ramp.paste(Image.linear_gradient("L").rotate(90).resize((reach, H)), (0, 0))
    ramp.paste(Image.linear_gradient("L").rotate(-90).resize((reach, H)), (art.width - reach, 0))
    a = art.getchannel("A")
    art.putalpha(Image.composite(a, ImageChops.multiply(a, ramp), a.point(lambda v: 255 if v > 235 else 0)))
    bg.alpha_composite(art, ((W - art.width) // 2, 0))
    return bg


def cats_shadow(raw):
    """The dark shape of a cat, only its eyes lit, beside a gold question mark: the old Secret Cat ad's idea."""
    from PIL import Image, ImageChops, ImageFilter
    tr, sc = _paint()
    art = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    art.paste(_solid(_full(raw, "shadow")), (-330, 0))
    r, g, _, a = art.split()
    green = ImageChops.multiply(g.point(lambda v: 255 if v > 200 else 0), r.point(lambda v: 255 if v < 170 else 0))
    box = Image.new("L", art.size, 0)                                       # each eye whole, with its white glint
    for x0, y0, x1, y1 in SHADOW_EYES:
        found = green.crop((x0, y0, x1, y1)).getbbox()
        box.paste(255, (x0 + found[0], y0 + found[1], x0 + found[2], y0 + found[3]))
    bg = _rays((132, 74, 214), (92, 42, 170), 630, 610, 20)
    dark = Image.new("RGBA", art.size, (26, 12, 52, 255))
    dark.putalpha(a.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5)))     # no pinholes between Parts
    _glow(bg, dark, (255, 214, 120), 70, 1.5)
    _glow(bg, dark, (255, 244, 200), 16, 1.7)
    bg.alpha_composite(dark)
    lit = art.copy()
    lit.putalpha(box)
    _glow(bg, lit, (90, 255, 180), 46, 1.3)
    bg.alpha_composite(lit)
    mark = sc.title_block(900, (("?", (255, 244, 150), (255, 160, 24)),), -8)
    mark = mark.crop(mark.getbbox())
    mark = mark.resize((round(mark.width * 800 / mark.height), 800), Image.LANCZOS)
    _glow(bg, _on(Image.new("RGBA", bg.size, (0, 0, 0, 0)), mark, (1450 - mark.width // 2, 130)), (255, 206, 90), 60, 0.8)
    bg.alpha_composite(mark, (1450 - mark.width // 2, 130))
    tr._sparkles(bg, ((0.60, 0.16, 0.06), (0.92, 0.30, 0.05), (0.93, 0.76, 0.06), (0.06, 0.30, 0.05)))
    return bg


def cats_mystery(raw):
    """Half a plain muddy cat, half the glowing Special cat that was under the mud. The cut leans, so the big star on
    its head stays whole while the line falls between the eyes."""
    from PIL import Image, ImageDraw, ImageFilter
    tr, sc = _paint()
    bg = _rays((112, 62, 214), (78, 34, 170), W // 2, int(H * 0.62))
    glow = sc.backdrop_plain((W, H), (255, 176, 255), (78, 34, 170))
    glow.putalpha(130)
    bg.alpha_composite(glow)
    bg = _on(bg, _solid(_full(raw, "mystery-clean")))
    left = _mud(raw, "mystery-mud")

    def cut(shift):
        return [(-9, -9), (W / 2 - 450 + shift, -9), (W / 2 + 138 + shift, H + 9), (-9, H + 9)]

    for shift, colour in ((12, (255, 255, 255, 255)), (-12, None)):
        mask = Image.new("L", (W, H), 0)
        ImageDraw.Draw(mask).polygon(cut(shift), fill=255)
        bg.paste(colour or left, (0, 0), mask.filter(ImageFilter.GaussianBlur(1.2)))
    tr._sparkles(bg, ((0.90, 0.22, 0.08), (0.82, 0.55, 0.05), (0.945, 0.70, 0.06), (0.735, 0.10, 0.045)))
    return bg


def cats_crowd(raw):
    """The rare cats packed shoulder to shoulder, the name on top."""
    tr, sc = _paint()
    bg = _rays((120, 222, 236), (72, 196, 220), W // 2, int(H * 0.6))
    tr._name(bg, W / 2, H * 0.115, W * 0.66, H * 0.2)
    return _on(bg, _full(raw, "crowd"))


def _bubbles(inner, outer, seed):
    """store_compose.py's soap bubble ground in another colour."""
    from PIL import Image, ImageDraw, ImageFilter
    _, sc = _paint()
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d, rnd = ImageDraw.Draw(layer), random.Random(seed)
    for _ in range(46):
        r, x, y = H * rnd.uniform(0.02, 0.09), rnd.uniform(0, W), rnd.uniform(0, H)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, rnd.randint(40, 90)))
        d.ellipse((x - r * 0.55, y - r * 0.6, x - r * 0.2, y - r * 0.25), fill=(255, 255, 255, 120))
    return Image.alpha_composite(sc.backdrop((W, H), inner, outer), layer.filter(ImageFilter.GaussianBlur(3)))


def _confetti(bg, seed=3, n=70):
    from PIL import ImageDraw
    d, rnd = ImageDraw.Draw(bg), random.Random(seed)
    for _ in range(n):
        x, y, s, a = rnd.uniform(0, W), rnd.uniform(0, H * 0.9), rnd.uniform(14, 28), rnd.uniform(0, math.pi)
        fill = rnd.choice(((255, 120, 170), (120, 220, 255), (255, 255, 255), (140, 235, 175)))
        d.polygon([(x + s * math.cos(a + t), y + s * math.sin(a + t)) for t in (0.4, 2.74, 3.54, 5.88)], fill=fill + (255,))


def style_star(raw):
    """One cat dressed up as the star of the show, on a sunny burst with confetti."""
    bg = _rays((255, 226, 96), (255, 196, 40), W // 2, 560, 20)
    _confetti(bg)
    art = _solid(_full(raw, "star"))
    _glow(bg, art, (255, 255, 255), 34, 1.3)
    return _on(bg, art)


def style_makeover(raw):
    """Plain to fancy, from one camera: the cat in a tin tub on drab grey, then dressed up in the gold tub on pink, with
    the chandelier and the plant the spa can have."""
    from PIL import Image
    _, sc = _paint()
    plain = _on(sc.mud_backdrop((W, H)), _lively(_solid(_full(raw, "makeover-plain")), 0.7, 0.86))      # a dull day
    bg = _bubbles((255, 186, 220), (240, 62, 144), 5)
    for key, x, y, tall in (("plant", 1700, 470, 540), ("chandelier", 1590, -110, 560)):
        im = _solid(Image.open(os.path.join(raw, f"raw-{key}.png")).convert("RGBA"))
        im = im.crop(im.getbbox())
        im = im.resize((round(im.width * tall / im.height), tall), Image.LANCZOS)
        layer = Image.new("RGBA", bg.size, (0, 0, 0, 0))
        layer.paste(im, (x - im.width // 2, y))
        _glow(bg, layer, (255, 255, 255), 24, 0.8)
        bg.alpha_composite(layer)
    fancy = _on(bg, _solid(_full(raw, "makeover-fancy")))
    fancy.paste(plain.crop((0, 0, W // 2, H)), (0, 0))
    _split_line(fancy, W // 2)
    return fancy


ADS = {"spa-stripe": spa_stripe, "spa-steps": spa_steps, "spa-bath": spa_bath, "cats-mystery": cats_mystery,
       "cats-crowd": cats_crowd, "cats-shadow": cats_shadow, "style-star": style_star, "style-makeover": style_makeover}


if __name__ == "__main__":
    final = "--final" in sys.argv
    args = [a for a in sys.argv[1:] if a != "--final"]
    raw = args[0]
    os.makedirs(raw, exist_ok=True)
    if "--compose" in args:
        out = args[args.index("--compose") + 1]
        os.makedirs(out, exist_ok=True)
        for key in (args[3].split(",") if len(args) > 3 else ADS):
            ADS[key](raw).convert("RGB").save(os.path.join(out, key + ".png"))
            print("AD", key, flush=True)
        sys.exit()
    only = args[1].split(",") if len(args) > 1 else None
    import store_art as sa
    import common
    import palette
    book = shots()
    common.reset_scene()
    mat = common.palette_material(os.path.join(HERE, "..", "exports", palette.TEXTURE_NAME + ".png"))
    for key in [k for k in book if only is None or k in only]:
        fn, draft, big = book[key]
        sa.clear(mat)
        fn(mat, os.path.join(raw, f"raw-{key}.png"), big if final else draft)
        print("SHOT", key, flush=True)
