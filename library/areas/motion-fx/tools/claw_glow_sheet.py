"""Claw glow look sheet (issue 3180, switch clawGlow): the claw close-up on a black, a white and an orange cat.

Not a Studio capture. It draws the cat and tub Roblox gets (the .model.json files, through rbx_render) from the claw
close-up's own camera (Shared/StepsFinishRules.clawShot: 32 degrees down, 1.9 studs at least, 50 degree view), with
the tub water at the see-through the step gives it on dev (clipWater with blueWater: 0.4), then paints the glow over
the picture the way AlwaysOnTop adornments draw: every box flat, over everything, in ZIndex order. Left: the switch
off (the step's own yellow mark on the next claw only, as on dev with clawOne). Right: the switch on, the next claw
at the pulse's peak. Use it to judge colours and sizes on fur; Studio stays the judge of the real thing.

Run from assets/clean-a-cat/blender with the bpy venv (library/areas/model/CONTEXT.md):

    python ../../../library/areas/motion-fx/tools/claw_glow_sheet.py out_dir [--cats Inky,Cotton,Muffin] [--water 0.85]

--water is how see-through the tub water is: 0.4 by default (blueWater's cap), 0.85 with the clawWater switch
(issue 3224, ClawSnipRules.CLAW_WATER).

Writes one <Cat>.png per cat and sheet.png (the three cats, then the glow on flat coat colours). The numbers below mirror src/client/Effects/ClawGlow.luau: change both.
"""

import argparse
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER = os.path.normpath(os.path.join(HERE, "..", "..", "..", "..", "assets", "clean-a-cat", "blender"))
sys.path.insert(0, BLENDER)

import rbx_render as R  # noqa: E402

# Effects/ClawGlow.luau
CORE = (0xFF, 0xD8, 0x4D)
HOT = (0xFF, 0xF3, 0xC4)
RIM = (0x66, 0x2E, 0x37)
CORE_PAD, RIM_PAD, SWELL = 0.2, 0.6, 0.3
CORE_SEE, WAIT_SEE, RIM_SEE = 0.05, 0.15, 0.2
# ScrubController's own mark (clawClear with clawOne): the next claw only
OLD_PAD, OLD_SEE = 0.016, 0.3
# StepsFinishRules
FOV, BAND, MIN_D, MAX_D, PITCH, RAISE = 50.0, 0.45, 1.9, 4.5, 32.0, 0.15

W, H = 844, 390  # a phone in landscape
UP = 2  # drawn at twice that
CAT_SCALE = 1.5  # the cat in the tub
WATER_SEE = 0.4


def scene(cat):
    tub = R.placed("CleanACat_Station_Tub")
    seat = R.attrs("CleanACat_Station_Tub").get("SeatHeight", 2.031)
    keep = []
    for p in tub:
        where = p["path"] + "/" + p["name"]
        if any(k in where for k in ("_Foam", "_Bubbles", "_Stream")):
            continue  # clawClear hides them for the close-up
        if "_Water" in where:
            p = dict(p)
            p["alpha"] = p["alpha"] * (1 - WATER_SEE)
        keep.append(p)
    body, claws = [], []
    for p in R.placed(f"CleanACat_Cat_{cat}_Dirty_Sit", at=(0, seat, 0), scale=CAT_SCALE):
        where = p["path"] + "/" + p["name"]
        if any(k in where for k in ("_Mud", "_Tangle", "_Lather")):
            continue  # washed off before the claw step
        if "_Claw" in p["name"]:
            q = dict(p)
            q["alpha"] = 1.0  # long claws show
            claws.append(q)
            body.append(q)
        else:
            body.append(p)
    return keep, body, claws


def camera(claws, body):
    tips = np.array([p["m"][:3, 3] for p in claws])
    mid = tips.mean(axis=0)
    spread = max(np.linalg.norm(t - mid) for t in tips)
    centre = np.array([p["m"][:3, 3] for p in body]).mean(axis=0)
    out = np.array([mid[0] - centre[0], 0.0, mid[2] - centre[2]])
    d = out / np.linalg.norm(out)
    half = math.tan(math.radians(FOV) / 2) * min(1.0, W / H)
    dist = min(max(spread / (BAND * half), MIN_D), MAX_D)
    pitch = math.radians(PITCH)
    eye = mid + d * (dist * math.cos(pitch)) + np.array([0, 1.0, 0]) * (dist * math.sin(pitch))
    f = (mid - eye) / np.linalg.norm(mid - eye)
    r = np.cross(f, [0, 1.0, 0])
    r /= np.linalg.norm(r)
    u = np.cross(r, f)
    look = mid - u * (dist * math.tan(math.radians(FOV) / 2) * RAISE)
    return eye, look


def projector(eye, look):
    f = (look - eye) / np.linalg.norm(look - eye)
    r = np.cross(f, [0, 1.0, 0])
    r /= np.linalg.norm(r)
    u = np.cross(r, f)
    fpx = (H * UP / 2) / math.tan(math.radians(FOV) / 2)

    def project(point):
        v = point - eye
        z = v @ f
        return (W * UP / 2 + (v @ r) / z * fpx, H * UP / 2 - (v @ u) / z * fpx)

    return project


def hull(points):
    pts = sorted(set((round(x, 2), round(y, 2)) for x, y in points))

    def half(seq):
        out = []
        for p in seq:
            while len(out) >= 2 and (out[-1][0] - out[-2][0]) * (p[1] - out[-2][1]) - (out[-1][1] - out[-2][1]) * (
                p[0] - out[-2][0]
            ) <= 0:
                out.pop()
            out.append(p)
        return out[:-1]

    return half(pts) + half(pts[::-1])


def paint(img, project, part, pad, colour, see):
    size = part["size"] + pad
    corners = []
    for sx in (-0.5, 0.5):
        for sy in (-0.5, 0.5):
            for sz in (-0.5, 0.5):
                local = np.array([sx * size[0], sy * size[1], sz * size[2], 1.0])
                corners.append(project((part["m"] @ local)[:3]))
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).polygon(hull(corners), fill=colour + (int(255 * (1 - see)),))
    return Image.alpha_composite(img, layer)


def glow_on(img, project, claws):
    """Switch on: ZIndex 3 rims, 4 cores, then the next claw's rim (6) and core (7), at the pulse's peak."""
    order = sorted(claws, key=lambda p: p["name"])
    nxt = order[0]
    for p in order[1:]:
        img = paint(img, project, p, p["size"].min() * RIM_PAD, RIM, RIM_SEE)
    for p in order[1:]:
        img = paint(img, project, p, p["size"].min() * CORE_PAD, CORE, WAIT_SEE)
    img = paint(img, project, nxt, nxt["size"].min() * (RIM_PAD + SWELL), RIM, RIM_SEE)
    img = paint(img, project, nxt, nxt["size"].min() * (CORE_PAD + SWELL), HOT, CORE_SEE)
    return img


def glow_off(img, project, claws):
    nxt = sorted(claws, key=lambda p: p["name"])[0]
    return paint(img, project, nxt, OLD_PAD, CORE, OLD_SEE)


def panel(base, project, claws, on, label):
    img = (glow_on if on else glow_off)(base.copy(), project, claws)
    # a 4x close look at the claws, bottom right
    pts = np.array([project(p["m"][:3, 3]) for p in claws])
    cx, cy = pts.mean(axis=0)
    hw = (pts[:, 0].max() - pts[:, 0].min()) / 2 + 30
    hh = hw * 0.32
    crop = img.crop((int(cx - hw), int(cy - hh), int(cx + hw), int(cy + hh)))
    zw = int(W * UP * 0.62)
    crop = crop.resize((zw, int(zw * hh / hw)), Image.LANCZOS)
    img.paste(crop, (img.width - crop.width - 12, img.height - crop.height - 12))
    d = ImageDraw.Draw(img)
    d.rectangle(
        (img.width - crop.width - 12, img.height - crop.height - 12, img.width - 12, img.height - 12),
        outline=(255, 255, 255, 255),
        width=3,
    )
    d.rectangle((0, 0, 20 + 13 * len(label), 40), fill=(255, 255, 255, 230))
    d.text((10, 8), label, fill=(60, 30, 40, 255), font_size=24)
    return img


FURS = [
    ("Inky", "2F2D3B"), ("Cotton", "FBF7F1"), ("Muffin", "EBA766"), ("ginger", "D9662E"), ("orange dark", "B8732B"),
    ("hazel", "A27A55"), ("slate", "6E7E98"), ("charcoal", "4A4F58"), ("silver", "CDD2DA"), ("water", "3FAEF2"),
]


def fur_strip(width):
    """The glow at phone size (a claw about 10 x 16 px, 15 px apart) on flat coat colours: four waiting claws and
    the next one at its peak, drawn 4 times bigger. The hardest coats for a yellow and brown pair are in the list."""
    k = 4
    tile_w = width // len(FURS)
    strip = Image.new("RGBA", (width, 150), (255, 255, 255, 255))
    cw, ch, gap = 10 * k, 16 * k, 15 * k
    thin = 10 * k
    for i, (name, hexa) in enumerate(FURS):
        fur = tuple(int(hexa[j:j + 2], 16) for j in (0, 2, 4))
        x0 = i * tile_w
        tile = Image.new("RGBA", (tile_w - 4, 150), fur + (255,))
        layer = Image.new("RGBA", tile.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        left = (tile.width - 3 * gap - cw) // 2
        top = 50

        def rect(n, pad, colour, see):
            x = left + n * gap
            d.rectangle((x - pad / 2, top - pad / 2, x + cw + pad / 2, top + ch + pad / 2),
                        fill=colour + (int(255 * (1 - see)),))

        for n in (1, 2, 3):
            rect(n, thin * RIM_PAD, RIM, RIM_SEE)
        for n in (1, 2, 3):
            rect(n, thin * CORE_PAD, CORE, WAIT_SEE)
        rect(0, thin * (RIM_PAD + SWELL), RIM, RIM_SEE)
        rect(0, thin * (CORE_PAD + SWELL), HOT, CORE_SEE)
        tile = Image.alpha_composite(tile, layer)
        td = ImageDraw.Draw(tile)
        dark = sum(fur) < 380
        td.text((8, 6), name, fill=(255, 255, 255, 255) if dark else (60, 30, 40, 255), font_size=22)
        strip.paste(tile, (x0 + 2, 0))
    return strip


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--cats", default="Inky,Cotton,Muffin")
    ap.add_argument("--samples", type=int, default=24)
    ap.add_argument("--water", type=float, default=WATER_SEE,
                    help="see-through of the tub water: 0.4 blueWater, 0.85 clawWater (issue 3224)")
    a = ap.parse_args()
    globals()["WATER_SEE"] = a.water
    os.makedirs(a.out, exist_ok=True)
    rows = []
    for cat in a.cats.split(","):
        tub, body, claws = scene(cat)
        eye, look = camera(claws, body)
        raw = os.path.join(a.out, f"_{cat}_base.png")
        aspect = W / H
        lens = 18.0 / (aspect * math.tan(math.radians(FOV) / 2))
        R.render([tub, body], raw, width=W * UP, height=H * UP, cam_from=tuple(eye), look_at=tuple(look), lens=lens,
                 samples=a.samples)
        base = Image.open(raw).convert("RGBA")
        os.remove(raw)
        project = projector(eye, look)
        off = panel(base, project, claws, False, f"{cat}: clawGlow off")
        on = panel(base, project, claws, True, f"{cat}: clawGlow on")
        row = Image.new("RGBA", (off.width * 2 + 8, off.height), (255, 255, 255, 255))
        row.paste(off, (0, 0))
        row.paste(on, (off.width + 8, 0))
        row.convert("RGB").save(os.path.join(a.out, f"{cat}.png"))
        rows.append(row)
        print(cat, "eye", np.round(eye, 2), "look", np.round(look, 2))
    rows.append(fur_strip(rows[0].width))
    sheet = Image.new("RGB", (rows[0].width, sum(r.height + 8 for r in rows) - 8), (255, 255, 255))
    y = 0
    for r in rows:
        sheet.paste(r.convert("RGB"), (0, y))
        y += r.height + 8
    sheet = sheet.resize((sheet.width // 2, sheet.height // 2), Image.LANCZOS)
    sheet.save(os.path.join(a.out, "sheet.png"))
    print(os.path.join(a.out, "sheet.png"))


if __name__ == "__main__":
    main()
