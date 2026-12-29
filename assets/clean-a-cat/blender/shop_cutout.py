"""Turns the drawn Shop pictures (#4753) into finished cards: cut out, sized, brightened, with a fat x2, x3, x4 or +1.

    python3 shop_cutout.py <drawn folder> <out folder> <Fredoka One .ttf> [--only Coins2x,Coins3x]

Plain Python with Pillow, numpy and scipy (not Blender). The pictures are drawn by Google Flow (Nano Banana) from this
game's own renders (shop_art.py, buy_art.py), so each shows the model the player gets. DRAWN lists each one: its file
<Name>.jpg in the drawn folder, and its badge. Flow draws them on one flat green or magenta ground, with a thick ink
outline and no words; its own letters come out different every time, so the badge is set here, in the Shop's own font.

  1. the ground's colour, read from the corners, becomes see-through everywhere, in holes too
  2. bits that stand alone (loose sparkles) go: at card size they read as dirt
  3. the picture is trimmed, its colours lifted, and set in a 512 px square
  4. the badge goes on the lower right, tipped, with the same ink outline
"""

import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps
from scipy import ndimage

SIZE, WORK = 512, 1024                    # the finished picture, and the size it is put together at
INK = (45, 28, 52)                        # the outline Flow draws, measured on its pictures
MARGIN = 0.02
GOLD = ((255, 240, 70), (255, 150, 0))   # a badge's letters, top to bottom
SKY = ((120, 235, 255), (0, 130, 255))
LILAC = ((250, 150, 255), (170, 40, 255))
MINT = ((170, 255, 90), (20, 190, 50))

THIN = {"ExtraWorker": 30}                # drawn with a thin outline: how many pixels to add, of the drawing's 2048

# name: (badge text, badge colours) or None; the name is the picture's in ui/icons/shop, CleanACat_UI_ShopCard_<name>
DRAWN = {
    "Coins2x": ("x2", SKY),
    "Coins3x": ("x3", MINT),
    "Coins4x": ("x4", LILAC),
    "PetSlot2": ("+1", GOLD),
    "ExtraWorker": ("+1", GOLD),
    "GoldenSponge": None,
    "EveryPass": None,
    "CatPass1": None,
    "ThankYou": None,
    "StarterPet": None,
    "PackStylish": None,
    "PackRoyal": None,
    "PackAdventure": None,
    "PackDreamy": None,
}


def cut_out(path):
    """The picture on nothing. The ground's colour is a strong green or magenta and the outline round the object is
    dark, so how much of the ground is in a pixel says how see-through it is, and what is left there is ink."""
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(np.int16)
    h, w, _ = rgb.shape
    c = 24
    corners = np.concatenate([rgb[y:y + c, x:x + c].reshape(-1, 3) for y in (0, h - c) for x in (0, w - c)])
    green = np.median(corners, axis=0)[1] > 128
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    ground = (g - np.maximum(r, b)) if green else (np.minimum(r, b) - g)    # 255 on the ground, about 0 on the object
    full = float(np.median([ground[y, x] for y in (4, h - 5) for x in (4, w - 5)]))
    if full < 200:                                                # Flow painted a duller ground than asked for
        ground = ground * (250 / full)
    # the ground and what runs into it, such as a sparkle's glow; a green clover or a pink bow is shut in by the outline
    joined, _ = ndimage.label(ground > 40)
    touching = np.unique(joined[ground > 200])
    near = ndimage.binary_dilation(np.isin(joined, touching[touching > 0]), iterations=6)
    alpha = np.where(near, np.clip((200 - ground) / 160.0, 0, 1), 1.0)
    labels, n = ndimage.label(alpha > 0.5)
    if n > 1:                                                     # keep the object, drop what stands alone
        sizes = ndimage.sum_labels(np.ones_like(labels), labels, range(1, n + 1))
        main = labels == (1 + int(np.argmax(sizes)))
        alpha = np.where(ndimage.binary_dilation(main, iterations=3), alpha, 0.0)
    out = rgb.astype(np.uint8).copy()
    out[near & (ground > 25)] = INK                               # no green or pink fringe
    im = Image.fromarray(out).convert("RGBA")
    im.putalpha(Image.fromarray((alpha * 255).astype(np.uint8)))
    return im


def thicker(im, by):
    """A fatter ink outline, for a picture Flow drew with a thin one."""
    alpha = ImageOps.expand(im, border=by + 4, fill=INK + (0,)).getchannel("A")
    fat = ndimage.distance_transform_edt(np.asarray(alpha) < 128)
    out = Image.new("RGBA", alpha.size, INK + (0,))
    out.putalpha(Image.fromarray((np.clip(by + 0.5 - fat, 0, 1) * 255).astype(np.uint8)))
    out.alpha_composite(im, (by + 4, by + 4))
    return out


def lifted(im):
    """Brighter, stronger colours; the ink and the see-through part stay."""
    alpha = im.getchannel("A")
    rgb = ImageEnhance.Color(im.convert("RGB")).enhance(1.22)
    rgb = ImageEnhance.Brightness(rgb).enhance(1.05)
    rgb.putalpha(alpha)
    return rgb


def badge(text, colours, font_path, height):
    """Fat tipped letters: a top to bottom blend, a white shine on the upper half, a thick ink outline."""
    font = ImageFont.truetype(font_path, height)
    pad = height // 3
    box = font.getbbox(text)
    w, h = box[2] - box[0] + 2 * pad, box[3] - box[1] + 2 * pad
    at = (pad - box[0], pad - box[1])
    fat = Image.new("L", (w, h), 0)
    ImageDraw.Draw(fat).text(at, text, font=font, fill=255, stroke_width=round(height * 0.035), stroke_fill=255)
    top, low = colours
    ramp = np.linspace(0, 1, h - 2 * pad)
    ramp = np.concatenate([np.zeros(pad), ramp, np.ones(pad)])[:, None, None]
    face = (np.array(top) * (1 - ramp) + np.array(low) * ramp).repeat(w, axis=1).astype(np.uint8)
    face = Image.fromarray(face).convert("RGBA")
    rim = height * 0.035                                          # the shine: the letters less themselves moved down
    inner = fat.filter(ImageFilter.MinFilter(2 * round(rim) + 1))
    shine = ImageChops.subtract(inner, ImageChops.offset(inner, 0, round(height * 0.05)))
    white = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    white.putalpha(shine.point(lambda a: a * 9 // 10))
    face.alpha_composite(white)
    ink = Image.new("RGBA", (w, h), INK + (0,))
    grow = 2 * round(height * 0.065) + 1
    ink.putalpha(fat.filter(ImageFilter.MaxFilter(grow)).filter(ImageFilter.GaussianBlur(1.2)))
    ink.paste(face, (0, 0), fat)
    turned = ink.rotate(8, resample=Image.BICUBIC, expand=True)
    return turned.crop(turned.getbbox())


def finish(name, drawn, font_path):
    im = lifted(cut_out(os.path.join(drawn, name + ".jpg")))
    if name in THIN:
        im = thicker(im, THIN[name])
    im = im.crop(im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox())
    inner = round(WORK * (1 - 2 * MARGIN))
    k = inner / max(im.size)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", (WORK, WORK), (0, 0, 0, 0))
    out.alpha_composite(im, ((WORK - im.width) // 2, (WORK - im.height) // 2))
    mark = DRAWN[name]
    if mark:
        tag = badge(mark[0], mark[1], font_path, round(WORK * (0.42 if mark[0] != "+1" else 0.34)))
        low = min(WORK, (WORK + im.height) // 2 + round(WORK * 0.05))
        out.alpha_composite(tag, (WORK - tag.width, low - tag.height))
    return out.resize((SIZE, SIZE), Image.LANCZOS)


def main(argv):
    drawn, out_dir, font_path = argv[0], argv[1], argv[2]
    only = argv[argv.index("--only") + 1].split(",") if "--only" in argv else list(DRAWN)
    os.makedirs(out_dir, exist_ok=True)
    for name in only:
        finish(name, drawn, font_path).save(os.path.join(out_dir, f"CleanACat_UI_ShopCard_{name}.png"))
    print(f"shop pictures: {len(only)} in {out_dir}")


if __name__ == "__main__":
    main(sys.argv[1:])
