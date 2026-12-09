"""The town ring as players see it (issue 2324), drawn from the Part model files.

    .venv/bin/python library/areas/model/tools/townring_sheet.py OUT.png [--rbx DIR] [--winter] [--dress] [--only N,N]

Eight looks on one sheet: from spa 1's gate toward the fountain, from the square's edge at the fountain (inside
the winter string lights), from the fountain's island toward a spa, a lawn, along a garden path, the square and the
whole town from above, and the sky line. The six walk-in spas stand
on their Plot attachments and a customer stands by the camera's line for scale. `--rbx DIR` reads the town's model
files from another folder (a copy kept from before a change), so the same views can be laid side by side;
`--winter` adds CleanACat_Area_TownWinter. `--dress` (issue 2365) also stands the station props on their Spot
attachments with their `<Asset>Winter` layers, lays CleanACat_Area_SpaFrontWinter on every spa and adds two looks
(9 and 10): the stalls on the square's west side and a spa front. Needs bpy, numpy and pillow.
"""

import argparse
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "assets", "clean-a-cat", "blender"))

import bpy  # noqa: E402,F401
import numpy as np  # noqa: E402
import rbx_render as R  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

TOWN, WINTER, SPA = "CleanACat_Area_TownRing", "CleanACat_Area_TownWinter", "CleanACat_Area_SpaPlotInside"
FIGURE = "CleanACat_NPC_Customer_Bea"
TILE = (960, 600)


def polar(r, bearing, y=0.0):
    """Roblox (x, y, z) at radius r on a compass bearing (north is -Z, east +X)."""
    t = math.radians(bearing)
    return np.array([r * math.sin(t), y, -r * math.cos(t)])


def town_item(name, folder):
    if folder:
        keep = R.RBX
        R.RBX = folder
        R._cache.pop(name, None)
        try:
            return R.item(name)
        finally:
            R.RBX = keep
            R._cache.pop(name, None)
    return R.item(name)


def plots(town):
    """(place, yaw) of each Plot attachment in the town's parts."""
    out = []
    for p in town:
        for k, a in p["atts"].items():
            if k.startswith("Plot") and k[4:].isdigit():
                m = p["m"] @ a
                look = -m[:3, 2]
                out.append((int(k[4:]), m[:3, 3], math.degrees(math.atan2(-look[0], -look[2]))))
    return [(at, yaw) for _, at, yaw in sorted(out, key=lambda v: v[0])]


STATIONS = (("Leaderboards", "CleanACat_Prop_LeaderboardsWide"), ("Stall", "CleanACat_Prop_TravelStall"),
            ("EventBooth", "CleanACat_Prop_EventBooth"), ("Codes", "CleanACat_Prop_CodeStall"),
            ("Board", "CleanACat_Prop_IdeasBoard"), ("Feedback", "CleanACat_Prop_FeedbackMailbox"),
            ("Advent", "CleanACat_Prop_AdventBoard"))
SPA_DRESS = "CleanACat_Area_SpaFrontWinter"


def spots(town):
    """{station: (place, yaw)} of each Spot_ attachment in the town's parts."""
    out = {}
    for p in town:
        for k, a in p["atts"].items():
            if k.startswith("Spot_"):
                m = p["m"] @ a
                look = -m[:3, 2]
                out[k[5:]] = (m[:3, 3], math.degrees(math.atan2(-look[0], -look[2])))
    return out


def dressed(town):
    """The station props with their winter layers, and the spa front layer on every plot."""
    items, at = [], spots(town)
    for station, asset in STATIONS:
        if station not in at:
            continue
        place, yaw = at[station]
        for name in (asset, asset + "Winter"):
            if os.path.exists(os.path.join(R.RBX, name + ".model.json")):
                items.append(R.item(name, at=tuple(place), yaw=yaw))
    for place, yaw in plots(town):
        items.append(R.item(SPA_DRESS, at=tuple(place), yaw=yaw))
    return items


DRESS_SHOTS = (
    ("the stall and the feedback stand, from the square", polar(24, 258) + [0.0, 6.5, 0.0], polar(52, 276, 5.0), 34, None,
     polar(38, 262)),
    ("spa 1's front", polar(96, 174) + [0.0, 6.5, 0.0], polar(128, 180, 6.0), 30, None, polar(108, 172)),
)


def shots():
    eye = np.array([0.0, 6.5, 0.0])
    return (
        ("from spa 1's gate, toward the fountain", polar(112, 180) + eye, polar(0, 0, 9.0), 30, None, polar(98, 176)),
        ("at the square's edge", polar(56, 200) + eye, polar(0, 0, 7.0), 28, None, polar(43, 196)),
        ("from the island, toward spa 2", polar(15, 240) + eye + [0, 1, 0], polar(150, 240, 9.0), 28, None,
         polar(30, 236)),
        ("a lawn between two spas", polar(63, 208) + eye, polar(95, 212, 4.0), 26, None, polar(76, 205)),
        ("along a garden path, to the map's edge", polar(125, 210) + eye, polar(330, 210, 10.0), 32, None,
         polar(140, 211.5)),
        ("the square from above", polar(120, 180, 95.0), polar(8, 180, 0.0), 30, None, polar(48, 200)),
        ("the whole town from above", np.array([0.0, 600.0, 0.5]), np.array([0.0, 0.0, 0.0]), None, 740.0, None),
        ("the sky line behind spa 4", polar(40, 180) + eye, polar(200, 0, 22.0), 30, None, polar(20, 6)),
    )


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--rbx", default="")
    ap.add_argument("--winter", action="store_true")
    ap.add_argument("--dress", action="store_true")
    ap.add_argument("--only", default="")
    ap.add_argument("--samples", type=int, default=32)
    a = ap.parse_args()
    town = town_item(TOWN, a.rbx)
    base = [R.box((0, -1.2, 0), (1400, 1.0, 1400), (0.55, 0.74, 0.5)), town]
    if a.winter:
        base.append(town_item(WINTER, a.rbx))
    for at, yaw in plots(town):
        base.append(R.item(SPA, at=tuple(at), yaw=yaw))
    looks = shots()
    if a.dress:
        base += dressed(town)
        eye = np.array([0.0, 6.5, 0.0])                # look 2's place is inside the board row once that stands
        looks = (looks[:1] + (("at the square's edge", polar(56, 186) + eye, polar(0, 0, 7.0), 28, None, polar(43, 182)),)
                 + looks[2:] + DRESS_SHOTS)
    todo = [int(v) for v in a.only.split(",") if v] or list(range(len(looks)))
    w, h = TILE
    cols = 2 if len(todo) > 1 else 1
    rows = (len(todo) + cols - 1) // cols
    sheet = Image.new("RGB", (w * cols, h * rows), (250, 248, 244))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 26)
    except OSError:
        font = ImageFont.load_default()
    tmp = os.path.splitext(a.out)[0] + "-tile.png"
    for n, i in enumerate(todo):
        text, eye, target, lens, ortho, stand = looks[i]
        items = list(base)
        if stand is not None:
            look = target - eye
            items.append(R.item(FIGURE, at=(stand[0], 0.5, stand[2]),
                                yaw=math.degrees(math.atan2(-look[0], -look[2])) + 180))
        R.render(items, tmp, width=w, height=h, cam_from=tuple(eye), look_at=tuple(target), lens=lens or 50,
                 ortho=ortho, samples=a.samples)
        x, y = (n % cols) * w, (n // cols) * h
        sheet.paste(Image.open(tmp).convert("RGB"), (x, y))
        os.remove(tmp)
        d.text((x + 14, y + 10), text, fill=(60, 50, 70), font=font, stroke_width=3, stroke_fill=(255, 255, 255))
    sheet.save(a.out, optimize=True)
    print("wrote", a.out, sheet.size, os.path.getsize(a.out) // 1024, "KB")


if __name__ == "__main__":
    main()
