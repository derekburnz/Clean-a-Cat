"""Goal pictures put together from pictures the game already has (#2002): plain Python with Pillow, no Blender.

    python goal_pics.py

  CleanACat_Icon_Hud_QuestFuse.png   "Fuse three pets": three small pets in a row, an arrow down, one bigger pet
                                     with a gold star
  CleanACat_Icon_Hud_QuestJoPet.png  "Give Jo a pet": Jo's face with a pet beside her

Each is 512 square on a see-through background, made only of finished pictures (their ink outlines included), so it
matches them. The arrow is the one new shape: white with the same ink outline.
"""

import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ICONS = os.path.join(HERE, "..", "ui", "icons")
INK = (58, 46, 74, 255)
SIZE = 512


def _pic(folder, name, side):
    im = Image.open(os.path.join(ICONS, folder, name + ".png")).convert("RGBA")
    im = im.crop(im.getbbox())
    im.thumbnail((side, side), Image.LANCZOS)
    return im


def _put(sheet, im, cx, cy):
    sheet.alpha_composite(im, (int(cx - im.width / 2), int(cy - im.height / 2)))


def _arrow(w, h, ink=10):
    """A white arrow pointing down with an ink outline."""
    big = Image.new("L", (w + 4 * ink, h + 4 * ink), 0)
    d = ImageDraw.Draw(big)
    x0, y0 = 2 * ink, 2 * ink
    d.rectangle((x0 + w * 0.3, y0, x0 + w * 0.7, y0 + h * 0.5), fill=255)
    d.polygon(((x0, y0 + h * 0.45), (x0 + w, y0 + h * 0.45), (x0 + w / 2, y0 + h)), fill=255)
    edge = big.filter(ImageFilter.MaxFilter(2 * ink + 1))
    out = Image.new("RGBA", big.size, (0, 0, 0, 0))
    out.paste(Image.new("RGBA", big.size, INK), (0, 0), edge)
    out.paste(Image.new("RGBA", big.size, (255, 255, 255, 255)), (0, 0), big)
    return out


def fuse():
    s = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    small = _pic("portraits", "CleanACat_UI_Portrait_Pet_Clover", 150)
    for cx in (88, 256, 424):
        _put(s, small, cx, 82)
    _put(s, _arrow(92, 84), 256, 206)
    _put(s, _pic("portraits", "CleanACat_UI_Portrait_Pet_Clover", 250), 236, 378)
    _put(s, _pic("hud", "CleanACat_Icon_Hud_Star", 130), 404, 318)
    return s


def jo_pet():
    s = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    _put(s, _pic("portraits", "CleanACat_UI_Portrait_Staff_Jo", 380), 200, 226)
    _put(s, _pic("portraits", "CleanACat_UI_Portrait_Pet_Clover", 230), 384, 384)
    return s


if __name__ == "__main__":
    for name, im in (("QuestFuse", fuse()), ("QuestJoPet", jo_pet())):
        path = os.path.join(ICONS, "hud", f"CleanACat_Icon_Hud_{name}.png")
        im.save(path)
        print("goal:", path)
