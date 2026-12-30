"""The Roblox event page picture for the First Update (#5345): one big Legendary cat (Starcoat) with Galaxy and
Jade behind, on sun rays with confetti. Only real game models, no counts and no prices. 1920 by 1080; nothing that
matters is in the bottom edge, or in the top fifth: the game page puts the date or category tag there.

    python first_update_picture.py <out folder> [--draft]

Writes CleanACat_Event_FirstUpdate.png (and -400.png, the small size check). Run with the bpy venv (README.md).
"""

import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import numpy as np  # noqa: E402
import rbx_render as R  # noqa: E402

W, H = 1920, 1080
NAME = "CleanACat_Event_FirstUpdate"
CATS = (("Starcoat", 0.0, 0.0, 1.62, 0), ("Galaxy", 3.05, 1.6, 1.3, 12), ("Jade", -3.05, 1.6, 1.3, -12))


def grounded(name, x, z, k, yaw):
    """The cat with its lowest solid part on y = 0, so nothing floats."""
    ps = R.item("CleanACat_Cat_" + name + "_Sit", at=(x, 0, z), yaw=yaw, scale=k)
    low = min(p["m"][1, 3] - np.abs(p["m"][1, :3]) @ (p["size"] / 2) for p in ps if p["alpha"] > 0.35)
    for p in ps:
        p["m"][1, 3] -= low
    return ps


def render_raw(path, draft):
    import bpy
    # rbx_render.render has no see-through background, so switch it on just before it draws
    real = bpy.ops.render.render

    def drawn(**kw):
        s = bpy.context.scene
        s.render.film_transparent = True
        s.render.image_settings.color_mode = "RGBA"
        return real(**kw)

    class Ops:
        render = staticmethod(drawn)

    bpy.ops.render = Ops
    k = 0.5 if draft else 1.0
    R.render([grounded(*c) for c in CATS], path, int(W * k), int(H * k), cam_from=(0, 3.4, -20), look_at=(0, 3.25, 0),
             lens=54, samples=16 if draft else 96)


def rays(size):
    from PIL import Image, ImageDraw, ImageFilter
    import store_compose as sc
    w, h = size
    bg = sc.backdrop(size, (150, 232, 255), (38, 140, 236))
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx, cy, n = w * 0.5, h * 0.62, 18
    for i in range(n):
        a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 0.5) / n
        d.polygon([(cx, cy), (cx + 2 * w * math.cos(a), cy + 2 * w * math.sin(a)),
                   (cx + 2 * w * math.cos(b), cy + 2 * w * math.sin(b))], fill=(255, 255, 255, 62))
    bg.alpha_composite(layer.filter(ImageFilter.GaussianBlur(1.5)))
    glow = Image.new("RGBA", size, (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((cx - 560, cy - 460, cx + 560, cy + 460), fill=(255, 250, 200, 190))
    bg.alpha_composite(glow.filter(ImageFilter.GaussianBlur(150)))
    return bg


def confetti(size, seed=7):
    """Paper squares and four-point sparkles, kept off the middle where the faces are."""
    from PIL import Image, ImageDraw
    import store_compose as sc
    w, h = size
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    rnd = random.Random(seed)
    colours = ((255, 92, 138), (255, 208, 64), (120, 226, 120), (170, 120, 255), (255, 255, 255))
    for _ in range(120):
        x, y = rnd.uniform(0, w), rnd.uniform(0, h * 0.9)
        if abs(x - w / 2) < w * 0.33 and y > h * 0.3:
            continue
        s = rnd.uniform(12, 26)
        bit = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        ImageDraw.Draw(bit).rectangle((32 - s / 2, 32 - s / 3, 32 + s / 2, 32 + s / 3), fill=rnd.choice(colours) + (255,))
        out.alpha_composite(bit.rotate(rnd.uniform(0, 180), Image.BICUBIC), (int(min(x, w - 64)), int(y)))
    d = ImageDraw.Draw(out)
    for x, y, r in ((0.09, 0.42, 34), (0.91, 0.4, 38), (0.06, 0.72, 26), (0.95, 0.7, 24)):
        sc.sparkle(d, w * x, h * y, r, (255, 255, 255, 240))
    return out


def compose(raw, out_dir):
    from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
    import store_compose as sc
    art = Image.open(raw).convert("RGBA").resize((W, H), Image.LANCZOS)
    im = rays((W, H))
    im.alpha_composite(confetti((W, H)))
    ground = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(ground).ellipse((-W * 0.2, H * 0.83, W * 1.2, H * 1.5), fill=(126, 216, 112, 255))
    im.alpha_composite(ground)
    shade = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(shade)
    for x0, x1 in ((0.0, 0.39), (0.39, 0.62), (0.62, 1.0)):   # a soft shadow under each cat, at its own feet
        box = art.crop((int(W * x0), 0, int(W * x1), H)).getchannel("A").getbbox()
        left, right, foot = W * x0 + box[0], W * x0 + box[2], box[3]
        d.ellipse((left - 10, foot - 60, right + 10, foot + 22), fill=(24, 84, 54, 150))
    im.alpha_composite(shade.filter(ImageFilter.GaussianBlur(16)))
    im.alpha_composite(art)
    title = sc.fit(sc.title_block(1500, lines=(("FIRST UPDATE", (255, 255, 255), (255, 214, 74)),), tilt=0),
                   W * 0.7, H * 0.21)
    im.alpha_composite(title, ((W - title.width) // 2, int(H * 0.2)))
    os.makedirs(out_dir, exist_ok=True)
    out = os.path.join(out_dir, NAME + ".png")
    im = ImageEnhance.Color(ImageEnhance.Brightness(im.convert("RGB")).enhance(1.05)).enhance(1.15)
    im.convert("RGB").save(out, optimize=True)
    im.convert("RGB").resize((400, 225), Image.LANCZOS).save(os.path.join(out_dir, NAME + "-400.png"), optimize=True)
    print(out, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    folder = sys.argv[1]
    os.makedirs(folder, exist_ok=True)
    raw_file = os.path.join(folder, "raw-first-update.png")
    render_raw(raw_file, "--draft" in sys.argv)
    compose(raw_file, folder)
