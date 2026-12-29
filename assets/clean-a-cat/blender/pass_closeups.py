"""The CatPass prizes' pictures, close up and bright (#5177): the drawn prize, large, on a strong colour with light rays.

    python3 pass_closeups.py <drawn folder> [--only TopHat,Peach] [--out DIR]

Plain Python with Pillow, numpy and scipy (not Blender). Google Flow draws each picture from this game's own render
(library/areas/model/traps/drawn-pictures.md), so it shows the prize the pass gives. A worn prize or pet is drawn on one
flat green or magenta ground: it is cut out here (shop_cutout.cut_out) and set on rays. A wall or roof look is drawn
with its room: it is only cropped and its colours lifted.

  ui/icons/pass/CleanACat_UI_PassPreview_<Item>.png   384 x 256, opaque (shared/PassPitchRules.PICS)
  ui/icons/pass/CleanACat_UI_PassPet_<Pet>.png        512 x 512, the pet alone, see-through (shared/PassPitchRules.PETS)

The game crops a picture to its card, down to 1.9 wide to 1 high: what matters stays clear of the top ninth.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
from scipy import ndimage

from shop_cutout import INK, cut_out, lifted, thicker

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "ui", "icons", "pass")
W, H = 384, 256
K = 4                                     # put together this many times larger
TOP = 0.115                               # the ground left over the prize, of the height

BLUE = ((90, 215, 255), (0, 95, 235))     # a ground: its middle, its edge
VIOLET = ((205, 130, 255), (95, 25, 215))
RED = ((255, 120, 95), (205, 15, 50))
ORANGE = ((255, 215, 80), (250, 105, 0))

# item: its ground, how much of the drawn height shows (the rest is under the picture's foot)
WORN = {
    "FlowerCrown": (VIOLET, 0.76),
    "Scarf": (BLUE, 0.90),
    "TopHat": (ORANGE, 0.70),
    "SnowflakeCollar": (BLUE, 0.88),
    "Pompom": (VIOLET, 0.72),
    "LitTree": (RED, 0.96),
    "Snooze": (BLUE, 0.76),
    "RainbowCloud": (VIOLET, 0.80),
    "StarShades": (ORANGE, 0.70),
    "StargazerHat": (RED, 0.76),
}
PETS = ("Pompom", "Snooze")
PET_EDGE = 7                              # px of light edge round the pet alone
# item: the part of the drawing that shows, left, top, width as shares of the drawing's width
ROOMS = {
    "StringLights": (0.05, 0.095, 0.93),
    "SnowyRoof": (0.05, 0.065, 0.93),
    "Peach": (0.05, 0.085, 0.93),
    "Lilac": (0.05, 0.085, 0.93),
    "Rainbow": (0.0, 0.012, 1.0),
    "StarryNight": (0.0, 0.012, 1.0),
}
VIOLET_WALL = ("SnowyRoof",)              # drawn on a pink wall: a large pink field fails the image gate


def rays(ground, at, w, h):
    """Light rays from `at` (shares of the picture) on a ground that darkens to its edge."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    dx, dy = x - at[0] * w, y - at[1] * h
    far = np.clip(np.hypot(dx, dy) / (0.72 * w), 0, 1)[..., None]
    mid, edge = (np.array(c, np.float32) for c in ground)
    out = mid * (1 - far) + edge * far
    ray = np.clip(np.sin(np.arctan2(dy, dx) * 11 + 0.4) * 9 + 0.5, 0, 1)[..., None]
    out += (255 - out) * ray * (0.30 - 0.14 * far)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).convert("RGBA")


def sparkle(im, x, y, r):
    """A four-pointed star with an ink edge."""
    draw = ImageDraw.Draw(im)
    for size, colour in ((r * 1.35, INK), (r, (255, 250, 200))):
        points = []
        for i in range(8):
            reach = size if i % 2 == 0 else size * (0.42 if colour == INK else 0.28)
            turn = np.pi / 4 * i
            points.append((x + reach * np.sin(turn), y - reach * np.cos(turn)))
        draw.polygon(points, fill=colour + (255,))


def trimmed(im):
    return im.crop(im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox())


def pair(path):
    """The lit tree and its cat, drawn apart: each cut out, then stood close together."""
    drawn = Image.open(path).convert("RGB")
    w, h = drawn.size
    split = round(w * 0.505)              # the ground between the cat's cheek and the tree's lowest tier
    both = []
    for box in ((0, 0, split, h), (split, 0, w, h)):
        half = drawn.crop(box)
        if box[0]:                        # the present that reaches over the line stays with the tree
            half = drawn.copy()
            half.paste(drawn.getpixel((4, 4)), (0, 0, split, round(h * 0.85)))
            half.paste(drawn.getpixel((4, 4)), (0, round(h * 0.85), round(w * 0.47), h))
        framed = Image.new("RGB", (half.width + 80, h + 80), drawn.getpixel((4, 4)))
        framed.paste(half, (40, 40))
        tmp = path + ".part.png"
        framed.save(tmp)
        both.append(trimmed(cut_out(tmp)))
        os.remove(tmp)
    cat, tree = both[0], thicker(both[1], 22)
    out = Image.new("RGBA", (cat.width + tree.width, tree.height), INK + (0,))
    out.alpha_composite(tree, (round(cat.width * 0.80), 0))
    out.alpha_composite(cat, (0, tree.height - cat.height))
    return trimmed(out)


def violet_wall(im):
    """The large pink pieces (the wall) as dusk violet; the cat's own pinks are far smaller and stay."""
    hsv = np.asarray(im.convert("HSV")).copy()
    hue, sat, val = hsv[..., 0].astype(int), hsv[..., 1], hsv[..., 2]
    wall = ((hue > 215) | (hue < 14)) & (sat > 40) & (val > 110)
    joined, _ = ndimage.label(wall)
    sizes = np.bincount(joined.ravel())
    sizes[0] = 0
    big = np.isin(joined, np.flatnonzero(sizes > im.width * im.height * 0.004))
    big = ndimage.binary_dilation(big, iterations=3) & ((hue > 200) | (hue < 25))
    hsv[..., 0] = np.where(big, 190, hsv[..., 0])
    hsv[..., 1] = np.where(big, np.clip(sat.astype(int) * 1.25, 0, 255), sat).astype(np.uint8)
    return Image.fromarray(hsv, "HSV").convert("RGB")


def worn(name, drawn):
    ground, share = WORN[name]
    path = os.path.join(drawn, name + ".jpg")
    im = lifted(pair(path) if name == "LitTree" else trimmed(cut_out(path)))
    w, h = W * K, H * K
    room = h * (1 - TOP)
    k = room / (im.height * share)
    k = min(k, w * 0.94 / im.width)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    at = ((w - im.width) // 2, round(h * TOP))
    out = rays(ground, (0.5, 0.52), w, h)
    glow = Image.new("RGBA", (w, h), (255, 255, 255, 0))   # a light edge, so the ink stands off a strong ground
    shape = Image.new("L", (w, h), 0)
    shape.paste(im.getchannel("A"), at)
    halo = shape.filter(ImageFilter.MaxFilter(2 * 5 * K // 2 + 1)).filter(ImageFilter.GaussianBlur(4 * K))
    glow.putalpha(halo.point(lambda a: a * 8 // 10))
    out.alpha_composite(glow)
    for x, y, r in ((0.09, 0.26, 17), (0.92, 0.22, 21), (0.07, 0.74, 12), (0.94, 0.70, 14)):
        sparkle(out, x * w, y * h, r * K)
    out.alpha_composite(im, at)
    return out.convert("RGB").resize((W, H), Image.LANCZOS)


def room(name, drawn):
    im = Image.open(os.path.join(drawn, name + ".jpg")).convert("RGB")
    left, top, wide = (round(v * im.width) for v in ROOMS[name])
    if name in VIOLET_WALL:
        im = violet_wall(im)
    im = im.crop((left, top, left + wide, top + round(wide * H / W))).resize((W * K, H * K), Image.LANCZOS)
    im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.35)).enhance(1.06)
    return im.resize((W, H), Image.LANCZOS)


def pet(name, drawn):
    """The pet alone. Its pass panel is nearly black, where an ink outline is lost: a light edge goes round it."""
    im = lifted(trimmed(cut_out(os.path.join(drawn, name + ".jpg"))))
    k = (512 - 2 * PET_EDGE - 4) * 2 / max(im.size)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    at = ((1024 - im.width) // 2, (1024 - im.height) // 2)
    shape = Image.new("L", (1024, 1024), 0)
    shape.paste(im.getchannel("A"), at)
    away = ndimage.distance_transform_edt(np.asarray(shape) < 128)
    out = Image.new("RGBA", (1024, 1024), (255, 244, 214, 0))
    out.putalpha(Image.fromarray((np.clip(2 * PET_EDGE + 0.5 - away, 0, 1) * 255).astype(np.uint8)))
    out.alpha_composite(im, at)
    return out.resize((512, 512), Image.LANCZOS)


def main(argv):
    drawn = argv[0]
    out = argv[argv.index("--out") + 1] if "--out" in argv else OUT
    only = argv[argv.index("--only") + 1].split(",") if "--only" in argv else list(WORN) + list(ROOMS)
    os.makedirs(out, exist_ok=True)
    for name in only:
        im = worn(name, drawn) if name in WORN else room(name, drawn)
        im.save(os.path.join(out, "CleanACat_UI_PassPreview_%s.png" % name), optimize=True)
        if name in PETS:
            pet(name, drawn).save(os.path.join(out, "CleanACat_UI_PassPet_%s.png" % name), optimize=True)
    print("pass pictures: %d in %s" % (len(only), out))


if __name__ == "__main__":
    main(sys.argv[1:])
