"""Lay the brand raws over backdrops and add the name. Pillow only."""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "fonts", "Fredoka.ttf")
RAW = sys.argv[1]
OUT = sys.argv[2]
os.makedirs(OUT, exist_ok=True)


def font(px, w=700):
    f = ImageFont.truetype(FONT, px)
    f.set_variation_by_axes([w, 100])
    return f


def vgrad(size, top, bot):
    w, h = size
    g = Image.new("RGBA", size)
    d = ImageDraw.Draw(g)
    for y in range(h):
        t = y / (h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)) + (255,))
    return g


def rgrad(size, inner, outer, centre=None, r=None):
    w, h = size
    cx, cy = centre or (w / 2, h / 2)
    r = r or math.hypot(w, h) / 2
    small = Image.new("RGBA", (128, 128))
    px = small.load()
    for y in range(128):
        for x in range(128):
            t = min(1.0, math.hypot(x / 127 * w - cx, y / 127 * h - cy) / r)
            t = t * t * (3 - 2 * t)
            px[x, y] = tuple(int(inner[i] + (outer[i] - inner[i]) * t) for i in range(3)) + (255,)
    return small.resize(size, Image.BICUBIC)


def crop_alpha(im, thresh=8):
    a = im.split()[3].point(lambda v: 255 if v > thresh else 0)
    return im.crop(a.getbbox())


def paw(d, x, y, s, fill):
    d.ellipse([x - 0.5 * s, y - 0.35 * s, x + 0.5 * s, y + 0.45 * s], fill=fill)
    for dx, dy in ((-0.52, -0.62), (-0.2, -0.88), (0.2, -0.88), (0.52, -0.62)):
        r = 0.17 * s
        d.ellipse([x + dx * s - r, y + dy * s - r, x + dx * s + r, y + dy * s + r], fill=fill)


def paws_layer(size, fill, seed, n=40, avoid=None):
    lay = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    rnd = random.Random(seed)
    for _ in range(n):
        x, y = rnd.uniform(0, size[0]), rnd.uniform(0, size[1])
        s = rnd.uniform(22, 40)
        if avoid and avoid[0] < x < avoid[2] and avoid[1] < y < avoid[3]:
            continue
        tile = Image.new("RGBA", (int(s * 3), int(s * 3)), (0, 0, 0, 0))
        paw(ImageDraw.Draw(tile), s * 1.5, s * 1.6, s, fill)
        tile = tile.rotate(rnd.uniform(-35, 35), resample=Image.BICUBIC)
        lay.alpha_composite(tile, (int(x - s * 1.5), int(y - s * 1.5)))
    return lay


def twinkle(d, x, y, r, fill):
    k = 0.28 * r
    d.polygon([(x, y - r), (x + k, y - k), (x + r, y), (x + k, y + k), (x, y + r), (x - k, y + k), (x - r, y),
               (x - k, y - k)], fill=fill)


def stars_layer(size, seed, n=90, avoid=None):
    lay = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    rnd = random.Random(seed)
    for i in range(n):
        x, y = rnd.uniform(0, size[0]), rnd.uniform(0, size[1] * 0.75)
        if avoid and avoid[0] < x < avoid[2] and avoid[1] < y < avoid[3]:
            continue
        a = rnd.randint(120, 240)
        if i % 6 == 0:
            twinkle(d, x, y, rnd.uniform(9, 16), (255, 240, 190, a))
        else:
            r = rnd.uniform(1.5, 3.5)
            d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 250, 235, a))
    return lay


def moon(size, cx, cy, r, fill, bg):
    lay = Image.new("RGBA", size, (0, 0, 0, 0))
    glow = Image.new("RGBA", size, (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([cx - r * 1.6, cy - r * 1.6, cx + r * 1.6, cy + r * 1.6], fill=fill[:3] + (70,))
    lay.alpha_composite(glow.filter(ImageFilter.GaussianBlur(r * 0.5)))
    m = Image.new("L", size, 0)
    md = ImageDraw.Draw(m)
    md.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    md.ellipse([cx - r + 0.42 * r, cy - r - 0.2 * r, cx + r + 0.42 * r, cy + r - 0.2 * r], fill=0)
    solid = Image.new("RGBA", size, fill)
    lay.paste(solid, (0, 0), m)
    return lay


def outlined_text(canvas, text, f, centre, fill, outline, stroke, shadow=None, spacing=0):
    """Text with a thick round outline and a soft drop shadow, centred on `centre`."""
    W, H = canvas.size
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    if spacing:
        widths = [d.textlength(c, font=f) for c in text]
        total = sum(widths) + spacing * (len(text) - 1)
    else:
        total = d.textlength(text, font=f)
    asc, desc = f.getmetrics()
    x0 = centre[0] - total / 2
    y0 = centre[1] - (asc + desc) / 2 + desc * 0.35

    def draw(dd, fill_, sw, sf):
        x = x0
        if spacing:
            for c, w in zip(text, widths):
                dd.text((x, y0), c, font=f, fill=fill_, stroke_width=sw, stroke_fill=sf)
                x += w + spacing
        else:
            dd.text((x0, y0), text, font=f, fill=fill_, stroke_width=sw, stroke_fill=sf)
    if shadow:
        sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        draw(ImageDraw.Draw(sh), shadow[0], stroke, shadow[0])
        sh = sh.filter(ImageFilter.GaussianBlur(shadow[2]))
        canvas.alpha_composite(sh, (0, shadow[1]))
    if stroke:
        draw(d, outline, stroke, outline)
    draw(d, fill, 0, None)
    canvas.alpha_composite(lay)
    return total


def pill(canvas, centre, w, h, fill, outline=None, ow=0):
    lay = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    x, y = centre
    d.rounded_rectangle([x - w / 2, y - h / 2, x + w / 2, y + h / 2], radius=h / 2, fill=fill,
                        outline=outline, width=ow)
    canvas.alpha_composite(lay)


def floor_glow(size, cx, cy, rx, ry, colour, blur):
    lay = Image.new("RGBA", size, (0, 0, 0, 0))
    ImageDraw.Draw(lay).ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=colour)
    return lay.filter(ImageFilter.GaussianBlur(blur))


# ------------------------------------------------------------------ banners
BW, BH = 1920, 608


def place_row(canvas, raw, height, bottom):
    row = crop_alpha(Image.open(os.path.join(RAW, raw)).convert("RGBA"))
    k = height / row.height
    row = row.resize((int(row.width * k), height), Image.LANCZOS)
    if row.width > BW - 40:
        k2 = (BW - 40) / row.width
        row = row.resize((BW - 40, int(row.height * k2)), Image.LANCZOS)
    canvas.alpha_composite(row, ((BW - row.width) // 2, bottom - row.height))
    return row.size


def banner_a():
    c = vgrad((BW, BH), (255, 246, 230), (250, 214, 168))
    c.alpha_composite(paws_layer((BW, BH), (226, 178, 128, 60), 7, n=70, avoid=(300, 40, 1620, 330)))
    floor = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    ImageDraw.Draw(floor).rectangle([0, 520, BW, BH], fill=(226, 164, 108, 255))
    c.alpha_composite(floor)
    c.alpha_composite(floor_glow((BW, BH), BW / 2, 560, 900, 40, (255, 226, 180, 150), 30))
    place_row(c, "raw-banner-a.png", 330, 604)
    brown = (92, 52, 28)
    outlined_text(c, "Creampuff", font(178), (BW / 2, 124), (255, 247, 232), brown, 16,
                  shadow=((92, 52, 28, 110), 8, 6))
    pill(c, (BW / 2, 246), 640, 64, brown)
    outlined_text(c, "WE MAKE CAT GAMES", font(40, 650), (BW / 2, 246), (255, 210, 110), None, 0, spacing=7)
    return c


def banner_b():
    c = vgrad((BW, BH), (24, 26, 72), (78, 54, 120))
    c.alpha_composite(stars_layer((BW, BH), 11, n=150, avoid=(330, 40, 1590, 320)))
    c.alpha_composite(moon((BW, BH), 1720, 120, 62, (255, 236, 176, 255), None))
    floor = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    ImageDraw.Draw(floor).rectangle([0, 520, BW, BH], fill=(46, 36, 92, 255))
    c.alpha_composite(floor)
    c.alpha_composite(floor_glow((BW, BH), BW / 2, 540, 920, 120, (255, 196, 140, 90), 60))
    place_row(c, "raw-banner-b.png", 330, 604)
    navy = (30, 26, 70)
    outlined_text(c, "Creampuff", font(178), (BW / 2, 124), (255, 247, 232), navy, 16,
                  shadow=((255, 214, 140, 90), 0, 18))
    pill(c, (BW / 2, 246), 640, 64, (255, 206, 104))
    outlined_text(c, "WE MAKE CAT GAMES", font(40, 650), (BW / 2, 246), navy, None, 0, spacing=7)
    return c


# ------------------------------------------------------------------ icons
IS = 1024          # drawn at 2x, saved at 512


def icon(raw, inner, outer, night=False, fit=0.80, bottom=True):
    c = rgrad((IS, IS), inner, outer, centre=(IS / 2, IS * 0.42), r=IS * 0.75)
    if night:
        c.alpha_composite(stars_layer((IS, IS), 5, n=60, avoid=(220, 160, 800, 1024)))
    else:
        c.alpha_composite(paws_layer((IS, IS), outer[:3] + (70,), 3, n=14, avoid=(170, 120, 860, 1024)))
    full = Image.open(os.path.join(RAW, raw)).convert("RGBA")
    box = full.split()[3].point(lambda v: 255 if v > 235 else 0).getbbox()     # the solid art, not its shadow
    r_, g_, b_, a_ = full.split()
    full = Image.merge("RGBA", (r_, g_, b_, a_.point(lambda v: max(0, min(255, (v - 200) * 255 // 55)))))
    art = full.crop(box)
    k = min(IS * fit / art.width, IS * fit / art.height)
    art = art.resize((int(art.width * k), int(art.height * k)), Image.LANCZOS)
    y = IS - art.height if bottom else (IS - art.height) // 2 + int(0.03 * IS)
    shadow = Image.new("RGBA", (IS, IS), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.ellipse([IS / 2 - art.width * 0.42, y + art.height - 40, IS / 2 + art.width * 0.42, y + art.height + 30],
               fill=(0, 0, 0, 0 if bottom else 60))
    c.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(18)))
    c.alpha_composite(art, ((IS - art.width) // 2, y))
    return c.resize((512, 512), Image.LANCZOS)


def main():
    a = banner_a(); a.convert("RGB").save(os.path.join(OUT, "CreampuffGames_Banner_A_WeMakeCatGames_1920x608.png"))
    b = banner_b(); b.convert("RGB").save(os.path.join(OUT, "CreampuffGames_Banner_B_CatNight_1920x608.png"))
    icons = {
        "A_CreamPuffCat": icon("raw-icon-muffin-puff.png", (255, 240, 220), (246, 176, 120), fit=0.82),
        "B_WhiteCatWithPuff": icon("raw-icon-cotton-puff.png", (255, 230, 238), (240, 140, 172), fit=0.78, bottom=False),
        "C_StarCatNight": icon("raw-icon-cosmo.png", (96, 78, 168), (22, 22, 66), night=True, fit=0.80),
    }
    for k, im in icons.items():
        im.convert("RGB").save(os.path.join(OUT, f"CreampuffGames_Icon_{k}_512.png"))
    # review sheet: banners, icons at 512, at 150 in a circle, and at 48
    sheet = Image.new("RGB", (1960, 608 * 2 + 60 + 560), (238, 236, 232))
    sheet.paste(a.convert("RGB"), (20, 20)); sheet.paste(b.convert("RGB"), (20, 648))
    x = 20
    for k, im in icons.items():
        sheet.paste(im.convert("RGB"), (x, 1290))
        sm = im.resize((150, 150), Image.LANCZOS)
        m = Image.new("L", (150, 150), 0); ImageDraw.Draw(m).ellipse([0, 0, 149, 149], fill=255)
        sheet.paste(sm.convert("RGB"), (x + 530, 1290), m) if False else None
        x += 530
    y = 1290
    for i, im in enumerate(icons.values()):
        sm = im.resize((150, 150), Image.LANCZOS)
        m = Image.new("L", (150, 150), 0); ImageDraw.Draw(m).ellipse([0, 0, 149, 149], fill=255)
        sheet.paste(sm.convert("RGB"), (1610, y + i * 170), m)
        sheet.paste(im.resize((48, 48), Image.LANCZOS).convert("RGB"), (1790, y + 50 + i * 170))
    sheet.save(os.path.join(OUT, "review-sheet.png"))


main()
