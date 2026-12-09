"""Home thumbnail round (issue #2502): many Home thumbnail variants from the real models, judged side by side at the
size Roblox Home shows them, on a desktop row and on a phone. Judging only, no split tests (Derek, 2026-12-02).

    python thumb_round.py <raw folder> <out folder>

Plain Python with Pillow. The raws come from `store_art.py <raw folder> <shots> --final` (the shots are listed in
RAWS). Writes every variant at 1920 by 1080, `sheet-all.png` (every variant big enough to judge, with its number),
`sheet-home.png` (each variant in a row of stand-in neighbour tiles at desktop and phone Home size) and
`sheet-phone.png` (a phone screen's Home row). Rules: one big subject, the only words are the name CLEAN A CAT (the
image gate fails any other words), never "free", no hands, nothing key in the bottom tenth (the player count covers
it) or the top right corner. Store art is Derek's to upload; nothing here uploads.
"""

import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from PIL import Image, ImageDraw, ImageFilter  # noqa: E402

import store_compose as sc  # noqa: E402

W, H = 1920, 1080
RAWS = ("split-dirty", "split-clean", "icon-a", "icon-b", "icon-c", "thumb-2", "thumb-box", "icon-box", "thumb-spa",
        "thumb-busy", "thumb-lineup")
NAME_LINE = (("CLEAN A CAT", (255, 255, 255), (255, 132, 180)),)


def _raw(raw, key):
    return Image.open(os.path.join(raw, f"raw-{key}.png")).convert("RGBA")


def _sparkles(bg, spots):
    fx = Image.new("RGBA", bg.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(fx)
    for fxr, fyr, r in spots:
        sc.sparkle(d, fxr * W, fyr * H, r * H, (255, 255, 255, 235))
        sc.sparkle(d, fxr * W, fyr * H, r * H * 0.5, (255, 244, 176, 255))
    bg.alpha_composite(fx)


def _name(bg, cx, cy, width, height):
    """The name on one line, centred on (cx, cy)."""
    t = sc.fit(sc.title_block(int(width * 1.05), lines=NAME_LINE, tilt=0), width, height)
    bg.alpha_composite(t, (int(cx - t.width / 2), int(cy - t.height / 2)))


def _stacked(bg, cx, cy, width, height):
    """The two line stacked name (Derek's title look, 2026-11-23), centred on (cx, cy)."""
    t = sc.fit(sc.title_block(int(width)), width, height)
    bg.alpha_composite(t, (int(cx - t.width / 2), int(cy - t.height / 2)))


def _fade_left(art, frac):
    m = Image.new("L", art.size, 255)
    d = ImageDraw.Draw(m)
    f = int(art.width * frac)
    for i in range(f):
        d.line((i, 0, i, art.height), fill=int(255 * i / f))
    art.putalpha(Image.composite(art.getchannel("A"), Image.new("L", art.size, 0), m))
    return art


def _split(raw, k, top):
    """The half muddy, half clean cat (#500) on the drab and bubble halves, the head `k` frames tall."""
    mid = W // 2
    bg = sc.bubble_backdrop((W, H))
    bg.paste(sc.mud_backdrop((W, H)).crop((0, 0, mid, H)), (0, 0))
    art, rm, solid = sc._split_art(raw)
    box = art.getchannel("A").point(lambda a: 255 if a > 60 else 0).getbbox()
    reach = max(rm - box[0], box[2] - rm)
    art = art.crop((rm - reach, box[1], rm + reach, box[3]))
    kk = H * k / (solid[3] - solid[1])
    art = art.resize((int(art.width * kk) // 2 * 2, int(art.height * kk)), Image.LANCZOS)
    bg.alpha_composite(art, (mid - art.width // 2, int(H * top)))
    line = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    lw = 8
    ImageDraw.Draw(line).rectangle((mid - lw - 3, 0, mid + lw + 3, H), fill=(40, 30, 60, 90))
    line = line.filter(ImageFilter.GaussianBlur(lw * 0.8))
    ImageDraw.Draw(line).rectangle((mid - lw, 0, mid + lw - 1, H), fill=sc.SPLIT_LINE + (255,))
    bg.alpha_composite(line)
    return bg


def v01(raw):
    """Half muddy, half clean, close, the name across the top."""
    bg = _split(raw, 1.25, 0.2)
    _name(bg, W / 2, H * 0.12, W * 0.62, H * 0.2)
    return bg


def v02(raw):
    """Half muddy, half clean, the face filling the frame, no words."""
    return _split(raw, 1.5, 0.02)


def v03(raw):
    """Half muddy, half clean, the whole sitting cat smaller, the name across the top."""
    bg = _split(raw, 0.85, 0.24)
    _name(bg, W / 2, H * 0.12, W * 0.7, H * 0.22)
    return bg


def v04(raw):
    """The sponge on the muddy cat in the tub, the frame wide and close, no words."""
    bg = sc.bubble_backdrop((W, H), seed=8)
    art = _raw(raw, "icon-a").resize((W, W), Image.LANCZOS)
    bg.alpha_composite(art, (0, -int(W * 0.08)))
    return bg


def v05(raw):
    """The sponge on the muddy cat on the right, the stacked name on the left."""
    bg = sc.bubble_backdrop((W, H), seed=6)
    side = int(H * 1.12)
    art = _fade_left(_raw(raw, "icon-a").resize((side, side), Image.LANCZOS), 0.12)
    bg.alpha_composite(art, (W - side + int(W * 0.03), int(H * 0.01)))
    _stacked(bg, W * 0.235, H * 0.48, W * 0.44, H * 0.84)
    return bg


def v06(raw):
    """The same cat muddy then fluffy with an arrow between, the name across the top."""
    bg = sc.bubble_backdrop((W, H), seed=3)
    art = sc.fit(sc.crop_to_content(_raw(raw, "thumb-2")), W * 0.94, H * 0.7)
    top = int(H * 0.9 - art.height)
    bg.alpha_composite(art, ((W - art.width) // 2, top))
    d = ImageDraw.Draw(bg)
    cx, cy, s = W * 0.5, top + art.height * 0.42, H * 0.075
    pts = [(cx - s * 1.3, cy - s * 0.35), (cx + s * 0.2, cy - s * 0.35), (cx + s * 0.2, cy - s * 0.8),
           (cx + s * 1.3, cy), (cx + s * 0.2, cy + s * 0.8), (cx + s * 0.2, cy + s * 0.35), (cx - s * 1.3, cy + s * 0.35)]
    d.polygon(pts, fill=sc.BUTTER, outline=sc.INK, width=max(4, int(s * 0.12)))
    _name(bg, W / 2, H * 0.11, W * 0.6, H * 0.19)
    return bg


def v07(raw):
    """The whole bath with a clean cat in the lather on the right, the stacked name on the left."""
    return sc.compose_spa(raw, True, "thumb-spa")


def v08(raw):
    """The muddy stray in his box from the opening, the stacked name on the left."""
    return sc.compose_box(raw, True, "thumb-box")


def v09(raw):
    """The muddy stray's face over the rim of his box, big on the right, the stacked name on the left."""
    bg = sc.bubble_backdrop((W, H), seed=9)
    side = int(H * 1.5)          # the head big and the front legs under the frame's foot (Review-QA on #2502: the
    #                              mud between them read as a lone upright rounded shape)
    glow = Image.new("L", (W, H), 0)
    gx, gy, gr = W - side * 0.36, H * 0.36, side * 0.36
    ImageDraw.Draw(glow).ellipse((gx - gr, gy - gr, gx + gr, gy + gr), fill=215)
    bg.paste(Image.new("RGBA", (W, H), (255, 255, 255, 255)), (0, 0), glow.filter(ImageFilter.GaussianBlur(gr * 0.42)))
    art = _raw(raw, "icon-box").resize((side, side), Image.LANCZOS)
    art.putalpha(art.getchannel("A").point(lambda v: v if v >= 250 else int(v * 0.5)))
    bg.alpha_composite(art, (W - side + int(side * 0.14), int(-side * 0.04)))
    _stacked(bg, W * 0.235, H * 0.48, W * 0.44, H * 0.84)
    return bg


def v10(raw):
    """The clean, fluffy cat with its bow in the foam, on pink, the name across the top."""
    bg = sc.backdrop((W, H), (255, 226, 236), (255, 150, 186))
    art = sc.fit(sc.crop_to_content(_raw(raw, "icon-c")), W * 0.7, H * 0.74)
    bg.alpha_composite(art, ((W - art.width) // 2, H - art.height))     # the render's cut edge on the frame's foot
    _sparkles(bg, ((0.2, 0.42, 0.05), (0.8, 0.5, 0.04), (0.14, 0.75, 0.03), (0.86, 0.78, 0.035)))
    _name(bg, W / 2, H * 0.11, W * 0.6, H * 0.19)
    return bg


def v11(raw):
    """The half muddy face with the sponge, as big as the frame, no words."""
    bg = sc.bubble_backdrop((W, H), seed=12)
    art = sc.crop_to_content(_raw(raw, "icon-b"))
    art = sc.fit(art, W, H * 1.25)
    bg.alpha_composite(art, ((W - art.width) // 2, int(H * 0.03)))
    return bg


def v12(raw):
    """Three helpers at their wash stands, the name across the top."""
    return sc.compose_lineup(raw, True, "thumb-busy")


def v13(raw):
    """Five special visitors' cats in a wedge, the name across the top (the control: these cats come later)."""
    return sc.compose_lineup(raw, True, "thumb-lineup")


VARIANTS = (
    ("01", "split-name-top", v01), ("02", "split-face-no-words", v02), ("03", "split-whole-cat-name", v03),
    ("04", "sponge-close-no-words", v04), ("05", "sponge-close-stacked-name", v05), ("06", "muddy-to-fluffy-arrow", v06),
    ("07", "bath-stacked-name", v07), ("08", "stray-box-stacked-name", v08), ("09", "stray-face-stacked-name", v09),
    ("10", "fluffy-cat-pink-name", v10), ("11", "half-face-sponge-no-words", v11), ("12", "helpers-name", v12),
    ("13", "special-cats-name", v13),
)


# ------------------------------------------------------------------ judging sheets
CREAM = (255, 246, 236, 255)
GREY = (90, 86, 120)


def _neighbours(n, w, h, seed=1):
    """Stand-in neighbour tiles: bright, high contrast, busy (as Home's real neighbours are), no real game's art."""
    rnd = random.Random(seed)
    out = []
    for _ in range(n):
        base = tuple(rnd.randint(20, 255) for _ in range(3))
        im = Image.new("RGBA", (w, h), base + (255,))
        d = ImageDraw.Draw(im)
        for _k in range(9):
            c = tuple(rnd.randint(0, 255) for _ in range(3)) + (255,)
            x, y, r = rnd.uniform(0, w), rnd.uniform(0, h), rnd.uniform(h * 0.15, h * 0.55)
            (d.ellipse if rnd.random() < 0.5 else d.rectangle)((x - r, y - r, x + r, y + r), fill=c)
        d.rectangle((w * 0.08, h * 0.08, w * 0.6, h * 0.26), fill=(255, 255, 255, 255), outline=(0, 0, 0, 255),
                    width=max(2, h // 40))
        out.append(im)
    return out


def _tile(im, w, h, r=0.06):
    return sc.rounded(im.resize((w, h), Image.LANCZOS).convert("RGBA"), r)


def sheet_all(made, path):
    cols, tw, th, pad = 4, 600, 338, 44
    rows = (len(made) + cols - 1) // cols
    sw, shh = pad + cols * (tw + pad), 150 + rows * (th + 70)
    sh = Image.new("RGBA", (sw, shh), CREAM)
    d = ImageDraw.Draw(sh)
    sc.label(d, (pad, 30), "Home thumbnail round (issue #2502): every variant", 40)
    sc.label(d, (pad, 86), "Made from the game's own models. Only words: the name. Next sheet: at real Home size.", 24, GREY)
    for i, (num, slug, im) in enumerate(made):
        x, y = pad + (i % cols) * (tw + pad), 150 + (i // cols) * (th + 70)
        sc.label(d, (x, y), f"{num}  {slug}", 24)
        sh.alpha_composite(_tile(im, tw, th, 0.03), (x, y + 36))
    sh.convert("RGB").save(path)


def sheet_home(made, path):
    """Each variant third in a Home row of stand-in tiles: desktop tiles 300 wide, phone tiles 150 wide."""
    pad, dw, dh, pw, ph = 40, 300, 169, 150, 84
    row_h = dh + 30
    sw = pad * 2 + 5 * (dw + 16) + 60 + 4 * (pw + 10)
    shh = 150 + len(made) * row_h
    sh = Image.new("RGBA", (sw, shh), (25, 27, 31, 255))                 # Roblox Home's dark theme
    d = ImageDraw.Draw(sh)
    sc.label(d, (pad, 30), "At Home size: desktop row (300 px tiles) and phone row (150 px tiles)", 40, (240, 240, 245))
    sc.label(d, (pad, 86), "Our tile is the third in each row; the others are bright stand-ins, not real games.", 24,
             (170, 170, 185))
    for i, (num, slug, im) in enumerate(made):
        y = 150 + i * row_h
        nb = _neighbours(6, dw, dh, seed=i + 1)
        tiles = nb[:2] + [im] + nb[2:4]
        for j, t in enumerate(tiles):
            sh.alpha_composite(_tile(t, dw, dh), (pad + j * (dw + 16), y))
        sc.label(d, (pad + 2 * (dw + 16), y + dh + 2), num, 20, (240, 240, 245))
        x0 = pad + 5 * (dw + 16) + 60
        nbp = _neighbours(3, pw, ph, seed=i + 40)
        for j, t in enumerate([nbp[0], im, nbp[1], nbp[2]]):
            sh.alpha_composite(_tile(t, pw, ph), (x0 + j * (pw + 10), y + (dh - ph) // 2))
    sh.convert("RGB").save(path)


def sheet_phone(made, path):
    """A phone screen (390 by 844 points drawn at 1x): two and a half tiles to a row, ours second in each row."""
    per, gap = 4, 60
    pw, phh = 390, 844
    groups = [made[i:i + per] for i in range(0, len(made), per)]
    sw = gap + len(groups) * (pw + 40 + gap)
    sh = Image.new("RGBA", (sw, phh + 160), CREAM)
    d = ImageDraw.Draw(sh)
    sc.label(d, (gap, 30), "On a phone (390 points wide, 1x): Home rows, ours the second tile", 36)
    tw, th = 156, 88
    for g, group in enumerate(groups):
        x0, y0 = gap + g * (pw + 40 + gap), 110
        d.rounded_rectangle((x0 - 14, y0 - 14, x0 + pw + 14, y0 + phh + 14), 48, fill=(20, 20, 24, 255))
        screen = Image.new("RGBA", (pw, phh), (25, 27, 31, 255))
        sd = ImageDraw.Draw(screen)
        for r, (num, slug, im) in enumerate(group):
            y = 60 + r * 190
            sd.text((14, y), "Recommended For You", fill=(240, 240, 245), font=sc.ImageFont.truetype(
                sc.FONT.replace("Black", "Bold"), 16))
            nb = _neighbours(2, tw, th, seed=r + g * 10 + 80)
            for j, t in enumerate([nb[0], im, nb[1]]):
                screen.alpha_composite(_tile(t, tw, th), (14 - 40 + j * (tw + 10), y + 30))
            sd.text((14 - 40 + tw + 10, y + 30 + th + 6), f"Clean a Cat  ({num})", fill=(200, 200, 210),
                    font=sc.ImageFont.truetype(sc.FONT.replace("Black", "Bold"), 13))
        sh.alpha_composite(sc.rounded(screen, 0.09), (x0, y0))
    sh.convert("RGB").save(path)


if __name__ == "__main__":
    raw_dir, out_dir = sys.argv[1], sys.argv[2]
    os.makedirs(out_dir, exist_ok=True)
    made = []
    for num, slug, fn in VARIANTS:
        im = fn(raw_dir).convert("RGB")
        assert im.size == (W, H), (num, im.size)
        im.save(os.path.join(out_dir, f"home-{num}-{slug}.png"))
        made.append((num, slug, im))
        print("VARIANT", num, slug)
    sheet_all(made, os.path.join(out_dir, "sheet-all.png"))
    sheet_home(made, os.path.join(out_dir, "sheet-home.png"))
    sheet_phone(made, os.path.join(out_dir, "sheet-phone.png"))
    print("SHEETS done")
