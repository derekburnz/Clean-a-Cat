"""Finishes the pictures `ui_renders.py` made (#127): trims, outlines, sizes them and draws the check sheet.

    python3 assets/clean-a-cat/blender/ui_compose.py <raw folder> <out folder> [sheet.png]

Plain Python with Pillow (not Blender). For every raw picture it writes two finals:

  <name>.png        the picture alone on a see-through background
  <name>_ink.png    the same with the ink outline round it, so it stands off any backdrop

Icons are 256 px, portraits and shop pictures 512 px. An icon is trimmed to its model and centred with a small margin; a portrait
keeps its framing (the chest runs off the bottom edge on purpose, for a round or rounded frame). The outline is the
UI's ink (dark plum, never black), about 3% of the picture wide, with no outline along a portrait's cut-off edge.
The sheet shows every final on cream and on mint, then all of them at 64 px and 32 px: an icon that does not read
there is not done.
"""

import os
import sys

from PIL import Image, ImageChops, ImageFilter

INK = (59, 45, 69)                       # the ui-designer's ink, #3B2D45
CREAM, MINT = (255, 246, 236), (168, 230, 207)
ICON, PORTRAIT = 256, 512
OUTLINE = 0.03                           # of the final size
MARGIN = 0.08                            # round a trimmed icon, of the final size


def _square(im, size, trim):
    """The picture at `size`, trimmed to its alpha and centred with a margin when `trim`."""
    if trim:
        box = im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
        im = im.crop(box)
        inner = round(size * (1 - 2 * MARGIN))
        k = inner / max(im.size)
        im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
        out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        out.alpha_composite(im, ((size - im.width) // 2, (size - im.height) // 2))
        return out
    return im.resize((size, size), Image.LANCZOS)


ROUND_EDGE = 0.035                       # of the final size: room inside the circle's edge for the frame's own rim


# (#3511) a whole-pet picture whose coat read as a skin tone field at the image gate: its peach and tan pixels turn
# to a coral pink. (#4743) The Cosmetic Crate's pinks turn to coral, a colour the palette does not have. Pictures only.
ORANGE, PINK = (8, 34), (232, 255)                     # Pillow hues, 0 to 255
RETINT = {"portrait_PetWhole_Petal": (0.96, 1.35, ORANGE),      # name: (new hue 0 to 1, saturation factor, from)
          "shop_CrateCosmetic": (0.018, 0.95, PINK)}


def _retint(im, hue, sat, hues):
    """im with its pixels of `hues` (orange: peach, tan, apricot) moved to `hue`, saturation times `sat`."""
    alpha = im.getchannel("A")
    h, s, v = im.convert("RGB").convert("HSV").split()
    hp, sp = h.load(), s.load()
    new_h = round(hue * 255)
    for y in range(im.height):
        for x in range(im.width):
            if hues[0] <= hp[x, y] <= hues[1] and sp[x, y] > 25:          # not greys or whites
                hp[x, y] = new_h
                sp[x, y] = min(255, round(sp[x, y] * sat))
    out = Image.merge("HSV", (h, s, v)).convert("RGBA")
    out.putalpha(alpha)
    return out


def _in_circle(im, size):
    """A whole pet (#3511) fitted inside the circle the Pets card draws: trimmed to its alpha, centred on its own box,
    and scaled so its farthest visible pixel, outline included, sits inside that circle. Framed by the model's size,
    so a wide or tall pet comes out a little smaller and nothing is ever cut."""
    box = im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    im = im.crop(box)
    cx, cy = im.width / 2, im.height / 2
    alpha = im.getchannel("A").point(lambda a: 255 if a > 8 else 0)
    far = 1.0
    px = alpha.load()
    step = max(1, min(im.size) // 256)
    for y in range(0, im.height, step):
        for x in range(0, im.width, step):
            if px[x, y]:
                far = max(far, ((x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2) ** 0.5)
    r = max(2, round(size * OUTLINE))
    k = (size / 2 - r - size * ROUND_EDGE) / (far + step)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.alpha_composite(im, ((size - im.width) // 2, (size - im.height) // 2))
    return out


def _inked(im, open_bottom):
    """im with an ink outline grown from its alpha. open_bottom: no outline along the bottom edge (a portrait's
    chest is cut there on purpose)."""
    size = im.width
    r = max(2, round(size * OUTLINE))
    alpha = im.getchannel("A")
    work = alpha
    if open_bottom:                                  # carry the bottom row down so the growth has nothing to round
        work = Image.new("L", (size, size + 2 * r), 0)
        work.paste(alpha, (0, 0))
        last = alpha.crop((0, size - 1, size, size))
        for y in range(size, size + 2 * r):
            work.paste(last, (0, y))
    grown = work.filter(ImageFilter.MaxFilter(2 * r + 1)).filter(ImageFilter.GaussianBlur(0.8))
    grown = grown.crop((0, 0, size, size))
    ink = Image.new("RGBA", (size, size), INK + (0,))
    ink.putalpha(ImageChops.lighter(grown, alpha))
    ink.alpha_composite(im)
    return ink


def finish(raw_path, out_dir):
    name = os.path.splitext(os.path.basename(raw_path))[0]
    is_portrait = name.startswith("portrait_")
    im = Image.open(raw_path).convert("RGBA")
    if name in RETINT:
        im = _retint(im, *RETINT[name])
    if name.startswith("shop_"):                     # a shop card's picture (#1030): trimmed like an icon, portrait size
        plain = _square(im, PORTRAIT, trim=True)
        inked = _inked(plain, open_bottom=False)
    elif name.startswith("portrait_PetWhole_"):     # a whole pet inside its round frame, outlined all round
        plain = _in_circle(im, PORTRAIT)
        inked = _inked(plain, open_bottom=False)
    elif name.startswith("bowworn_"):               # a bow as worn (#4165): kept as framed, because the game places it
        plain = _square(im, ICON, trim=False)       # by where the render put its BowSlot (BowWornPlaces.luau)
        inked = _inked(plain, open_bottom=False)
    elif is_portrait:
        plain = _square(im, PORTRAIT, trim=False)
        inked = _inked(plain, open_bottom=True)
    else:                                            # leave room for the outline inside the frame
        plain = _square(im, ICON, trim=True)
        inked = _inked(plain, open_bottom=False)
    plain.save(os.path.join(out_dir, name + ".png"))
    inked.save(os.path.join(out_dir, name + "_ink.png"))
    return name, plain, inked


def sheet(done, path):
    """Every final at 128 px on cream (plain) and on mint (inked), then the inked ones at 64 px and 32 px."""
    cols = 12
    rows = (len(done) + cols - 1) // cols
    cell = 136
    w = cols * cell
    block = rows * cell
    small = ((len(done) * 68 + w - 1) // w) * 68 + ((len(done) * 36 + w - 1) // w) * 36
    img = Image.new("RGB", (w, 2 * block + small + 24), CREAM)
    img.paste(MINT, (0, block, w, 2 * block))
    for i, (_name, plain, inked) in enumerate(done):
        x, y = (i % cols) * cell + 4, (i // cols) * cell + 4
        img.paste(plain.resize((128, 128), Image.LANCZOS), (x, y), plain.resize((128, 128), Image.LANCZOS))
        t = inked.resize((128, 128), Image.LANCZOS)
        img.paste(t, (x, block + y), t)
    y0 = 2 * block + 8
    for px in (64, 32):
        per = w // (px + 4)
        for i, (_name, _plain, inked) in enumerate(done):
            t = inked.resize((px, px), Image.LANCZOS)
            img.paste(t, ((i % per) * (px + 4) + 2, y0 + (i // per) * (px + 4)), t)
        y0 += ((len(done) + per - 1) // per) * (px + 4) + 8
    img.save(path)
    return path


def main(argv):
    raw_dir, out_dir = argv[0], argv[1]
    os.makedirs(out_dir, exist_ok=True)
    names = sorted(f for f in os.listdir(raw_dir) if f.endswith(".png") and f.startswith(("portrait_", "icon_", "shop_", "pin_", "bowworn_")))
    done = [finish(os.path.join(raw_dir, f), out_dir) for f in names]
    print(f"ui: {len(done)} pictures in {out_dir}")
    if len(argv) > 2:
        print("ui sheet:", sheet(done, argv[2]))


if __name__ == "__main__":
    main(sys.argv[1:])
