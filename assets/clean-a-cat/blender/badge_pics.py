"""Badge pictures (#2054): one round picture per free badge, 512 px, see-through outside the disc.

    python3 assets/clean-a-cat/blender/badge_pics.py [out folder] [sheet.png]

Plain Python with Pillow (not Blender). Roblox shows a badge's picture in a circle, so each is a disc: a soft
pastel fill, a ring in the badge's tier colour and the UI's ink round it, with the game's own pictures inside
(the HUD icons, the shop pictures and a cat portrait, all already drawn and outlined). No words and no numbers:
a child reads each from the picture. The ring tells how big the step is:

  mint    a first step: FirstWash, FirstCustomer, FirstBuild, FirstHelper, FirstPet, TutorialDone, HotelOpen
  silver  a milestone: SpaTier2, Washed100, FiveStarWash, IndexHalf (half its ring gold)
  gold    a big one: SpaTier3, Washed1000, IndexFull, FirstLegendary, CatPass30

Order and keys follow the issue (first steps, then tiers, then the rest). Writes
assets/clean-a-cat/ui/icons/badges/CleanACat_UI_Badge_<Key>.png and, when asked, a sheet at 512, 150 and 64 px.
"""

import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
UI = os.path.join(HERE, "..", "ui", "icons")
SIZE = 512
C = SIZE / 2
R_DISC = 236                                 # the disc's outer edge, ink included
RING = 30                                    # the tier ring's width
INK_W = 9
INK = (59, 45, 69)

FILLS = {   # (top, bottom) of the disc's soft fill
    "sky": ((214, 236, 252), (168, 212, 245)),
    "butter": ((255, 243, 200), (250, 222, 140)),
    "peach": ((255, 226, 206), (250, 196, 162)),
    "mint": ((214, 246, 232), (160, 224, 196)),
    "lilac": ((236, 228, 250), (201, 184, 232)),
}
RINGS = {   # (main, highlight)
    "mint": ((108, 200, 160), (170, 232, 204)),
    "silver": ((176, 188, 204), (226, 232, 240)),
    "gold": ((232, 178, 52), (252, 226, 140)),
}


def _pic(folder, name):
    return Image.open(os.path.join(UI, folder, name + ".png")).convert("RGBA")


HUD = lambda n: ("hud", "CleanACat_Icon_Hud_" + n)            # noqa: E731
SHOP = lambda n: ("shop", "CleanACat_UI_Shop_" + n)           # noqa: E731
FACE = lambda n: ("portraits", "CleanACat_UI_Portrait_" + n)  # noqa: E731

# key: (fill, ring, [(picture, width as a share of the disc, centre dx, centre dy, round)])
BADGES = {
    "FirstWash": ("sky", "mint", [(HUD("QuestWash"), 0.78, 0, 10, False)]),
    "FirstCustomer": ("butter", "mint", [(FACE("Cotton"), 0.92, 0, 46, False), (HUD("Heart"), 0.3, 120, -110, False)]),
    "FirstBuild": ("lilac", "mint", [(HUD("Build"), 0.7, 0, 6, False)]),
    "FirstHelper": ("sky", "mint", [(HUD("Helpers"), 0.72, 0, 10, False)]),
    "FirstPet": ("lilac", "mint", [(HUD("Pets"), 0.72, 0, 8, False)]),
    "TutorialDone": ("butter", "mint", [(HUD("Check"), 0.66, 0, 10, False), (HUD("Sparkle"), 0.26, 118, -118, False)]),
    "HotelOpen": ("butter", "mint", [(SHOP("Build_CatHotel"), 0.8, 0, 8, False)]),
    "SpaTier2": ("sky", "silver", [(SHOP("Build_SpaTier2"), 0.98, 0, 10, False)]),
    "SpaTier3": ("sky", "gold", [(SHOP("Build_SpaTier3"), 0.98, 0, 10, False)]),
    "Washed100": ("mint", "silver", [(HUD("QuestWash"), 0.44, -92, 50, False), (HUD("QuestWash"), 0.44, 92, 50, False),
                                     (HUD("QuestWash"), 0.46, 0, -70, False)]),
    "Washed1000": ("sky", "gold", [(HUD("QuestWash"), 0.74, 0, 40, False), (HUD("Crown"), 0.4, 0, -122, False),
                                   (HUD("Sparkle"), 0.2, -136, -60, False), (HUD("Sparkle"), 0.2, 136, -60, False)]),
    "IndexHalf": ("butter", "half", [(HUD("Index"), 0.62, 0, 8, False)]),
    "IndexFull": ("lilac", "gold", [(HUD("Index"), 0.6, 0, 24, False), (HUD("Crown"), 0.34, 0, -130, False),
                                    (HUD("Sparkle"), 0.2, -128, -40, False), (HUD("Sparkle"), 0.2, 128, -40, False)]),
    "FirstLegendary": ("lilac", "gold", [(FACE("Sunbeam"), 0.96, 0, 40, False), (HUD("Star"), 0.26, 126, -118, False)]),
    "FiveStarWash": ("sky", "silver", [(HUD("QuestWash"), 0.6, 0, 52, False)]
                     + [(HUD("Star"), 0.2, round(math.sin(a) * 118), round(-62 - math.cos(a) * 62), False)
                        for a in (math.radians(d) for d in (-64, -32, 0, 32, 64))]),
    "CatPass30": ("lilac", "gold", [(HUD("Gift"), 0.64, 0, 46, False), (HUD("Crown"), 0.36, 0, -118, False),
                                    (HUD("Star"), 0.22, -128, -60, False), (HUD("Star"), 0.22, 128, -60, False)]),
}


def _disc_mask(r, ss=4):
    """An anti-aliased disc of radius r in a SIZE square."""
    big = Image.new("L", (SIZE * ss, SIZE * ss), 0)
    d = ImageDraw.Draw(big)
    d.ellipse((C * ss - r * ss, C * ss - r * ss, C * ss + r * ss, C * ss + r * ss), fill=255)
    return big.resize((SIZE, SIZE), Image.LANCZOS)


def _gradient(top, bottom):
    g = Image.new("RGBA", (SIZE, SIZE))
    px = g.load()
    for y in range(SIZE):
        t = y / (SIZE - 1)
        col = tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        for x in range(SIZE):
            px[x, y] = col
    return g


def _ring(kind):
    """The tier ring as a full square picture, its colour by kind; "half" is silver with its right half gold."""
    if kind != "half":
        main, hi = RINGS[kind]
        return Image.new("RGBA", (SIZE, SIZE), main + (255,)), Image.new("RGBA", (SIZE, SIZE), hi + (255,))
    main, hi = Image.new("RGBA", (SIZE, SIZE), RINGS["silver"][0] + (255,)), \
        Image.new("RGBA", (SIZE, SIZE), RINGS["silver"][1] + (255,))
    gold_half = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(gold_half).rectangle((C, 0, SIZE, SIZE), fill=255)
    main.paste(Image.new("RGBA", (SIZE, SIZE), RINGS["gold"][0] + (255,)), (0, 0), gold_half)
    hi.paste(Image.new("RGBA", (SIZE, SIZE), RINGS["gold"][1] + (255,)), (0, 0), gold_half)
    return main, hi


def _place(canvas, pic, width, dx, dy, round_it):
    box = pic.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    pic = pic.crop(box)
    w = round(2 * (R_DISC - INK_W - RING) * width)
    k = w / max(pic.size)
    pic = pic.resize((max(1, round(pic.width * k)), max(1, round(pic.height * k))), Image.LANCZOS)
    if round_it:                    # a framed portrait: cut to a circle with its own ink ring
        s = min(pic.size)
        pic = pic.crop(((pic.width - s) // 2, 0, (pic.width - s) // 2 + s, s))
        m = Image.new("L", (s * 4, s * 4), 0)
        ImageDraw.Draw(m).ellipse((0, 0, s * 4 - 1, s * 4 - 1), fill=255)
        m = m.resize((s, s), Image.LANCZOS)
        pic.putalpha(ImageChops.multiply(pic.getchannel("A"), m))
        ring = Image.new("RGBA", (s + 16, s + 16), (0, 0, 0, 0))
        ImageDraw.Draw(ring).ellipse((0, 0, s + 15, s + 15), fill=INK + (255,))
        ring.alpha_composite(pic, (8, 8))
        pic = ring
    canvas.alpha_composite(pic, (round(C + dx - pic.width / 2), round(C + dy - pic.height / 2)))


def badge(key):
    fill, ring_kind, pics = BADGES[key]
    out = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ink = Image.new("RGBA", (SIZE, SIZE), INK + (255,))
    out.paste(ink, (0, 0), _disc_mask(R_DISC))
    main, hi = _ring(ring_kind)
    out.paste(main, (0, 0), _disc_mask(R_DISC - INK_W))
    out.paste(hi, (0, 0), ImageChops.subtract(_disc_mask(R_DISC - INK_W - 6), _disc_mask(R_DISC - INK_W - 14)))
    out.paste(ink, (0, 0), _disc_mask(R_DISC - INK_W - RING + 5))
    out.paste(_gradient(*FILLS[fill]), (0, 0), _disc_mask(R_DISC - INK_W - RING))
    shine = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))      # a soft shine across the top of the fill
    m = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(m).ellipse((C - 150, C - 196, C + 150, C - 40), fill=70)
    m = ImageChops.multiply(m.filter(ImageFilter.GaussianBlur(18)), _disc_mask(R_DISC - INK_W - RING))
    shine.putalpha(m)
    out.alpha_composite(shine)
    inner = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    for (folder, name), width, dx, dy, round_it in pics:
        _place(inner, _pic(folder, name), width, dx, dy, round_it)
    inner.putalpha(ImageChops.multiply(inner.getchannel("A"), _disc_mask(R_DISC - INK_W - 2)))
    out.alpha_composite(inner)
    return out


def sheet(images, path):
    keys = list(images)
    cols = 5
    rows = math.ceil(len(keys) / cols)
    big, mid, small = 200, 150, 64
    w = cols * (big + 20) + 20
    h = rows * (big + 20) + 20 + 2 * (mid + 20) + (small + 20) + 20
    s = Image.new("RGBA", (max(w, len(keys) * (small + 8) + 20), h), (255, 246, 236, 255))
    for i, k in enumerate(keys):
        s.alpha_composite(images[k].resize((big, big), Image.LANCZOS), (20 + (i % cols) * (big + 20),
                                                                        20 + (i // cols) * (big + 20)))
    y = 20 + rows * (big + 20)
    for i, k in enumerate(keys):
        s.alpha_composite(images[k].resize((mid, mid), Image.LANCZOS),
                          (20 + (i % 8) * (mid + 10), y + (i // 8) * (mid + 20)))
    y += 2 * (mid + 20)
    for i, k in enumerate(keys):
        s.alpha_composite(images[k].resize((small, small), Image.LANCZOS), (20 + i * (small + 8), y))
    s.save(path)


def main(argv):
    out = argv[0] if argv else os.path.join(UI, "badges")
    os.makedirs(out, exist_ok=True)
    images = {}
    for key in BADGES:
        images[key] = badge(key)
        path = os.path.join(out, f"CleanACat_UI_Badge_{key}.png")
        images[key].save(path)
        print("badge:", path)
    if len(argv) > 1:
        sheet(images, argv[1])
        print("sheet:", argv[1])


if __name__ == "__main__":
    main(sys.argv[1:])
