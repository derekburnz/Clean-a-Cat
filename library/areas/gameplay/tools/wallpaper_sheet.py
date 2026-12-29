"""Every pattern look on the walk-in room's walls as a picture, before it is in the game (issue 5199).

    python wallpaper_sheet.py <out dir> [--looks Hearts,Fish] [--views door,back] [--width 960]   (the bpy venv)

The pieces come from the game's own WallPatternRules (wallpaper_pieces.mjs), the room, the look's overhead model, the
tub and two people from their model files. The ceiling is off so the sun lights the room. Writes one picture per look
and view, and a contact sheet wallpaper-<view>.jpg.
"""
import argparse
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "..", "..", "assets", "clean-a-cat", "blender"))
import numpy as np  # noqa: E402
import rbx_render as R  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

PLOT = "CleanACat_Area_SpaPlotInside"
LEFT_OUT = ("_Barrier", "_Roof", "_Ceiling", "Outside", "_Canopy")
VIEWS = {"door": ((-5.0, 6.0, -14.5), (0.0, 7.0, 20.0), 16), "back": ((20.0, 9.0, 30.0), (-4.0, 6.0, -4.0), 18)}


def is_wall(p):
    return p["path"].split("/")[-1].endswith("_Wall")


def at_spot(asset, m):
    return [dict(p, m=m @ p["m"]) for p in R.placed(asset) if "_Barrier" not in p["path"] + p["name"]]


def pieces(plot):
    walls = []
    for p in plot:
        if is_wall(p):
            reach = np.abs(p["m"][:3, :3]) @ (p["size"] / 2)
            walls.append([*(p["m"][:3, 3] - reach).tolist(), *(p["m"][:3, 3] + reach).tolist()])
    run = subprocess.run(["node", os.path.join(HERE, "wallpaper_pieces.mjs")], input=json.dumps(walls), text=True,
                         capture_output=True)
    if run.returncode:
        sys.exit(run.stderr)
    return json.loads(run.stdout)


def drawn(p):
    m = np.eye(4)
    right, up = np.array(p["right"]), np.array(p["up"])
    m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = right, up, np.cross(right, up), p["at"]
    return dict(path="", name="pattern", m=m, size=np.array(p["size"]), color=tuple(p["color"]), alpha=1.0,
                shape="cyl" if p["round"] else "box", neon=False, atts={})


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--looks", default="")
    ap.add_argument("--views", default="door,back")
    ap.add_argument("--width", type=int, default=960)
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)
    plot = R.placed(PLOT)
    spots = {k: p["m"] @ m for p in R.parts(R.load(PLOT)) for k, m in p["atts"].items()}
    looks = pieces(plot)
    names = [x for x in args.looks.split(",") if x] or list(looks)
    for view in args.views.split(","):
        eye, look_at, lens = VIEWS[view]
        tiles = []
        for look in names:
            room = [dict(p, color=tuple(looks[look]["wall"])) if is_wall(p) else p for p in plot
                    if not any(t in p["path"] + "/" + p["name"] for t in LEFT_OUT)]
            items = [room, [drawn(p) for p in looks[look]["pieces"]], R.placed("CleanACat_Theme_%sOverhead" % look),
                     at_spot("CleanACat_Station_Tub", spots["SpotTub"]),
                     at_spot("CleanACat_NPC_Builder", spots["SpotBuilder"]),
                     at_spot("CleanACat_NPC_Customer_Bea", spots["SpotCounter1"])]
            path = os.path.join(args.out, "%s-%s.png" % (look, view))
            R.render(items, path, width=args.width, height=int(args.width * 0.5625), cam_from=eye, look_at=look_at,
                     lens=lens, samples=16)
            print(look, view, len(looks[look]["pieces"]), "pieces", flush=True)
            tiles.append((look, path))
        cols = min(2, len(tiles))
        w, h = 720, 405
        sheet = Image.new("RGB", (cols * w, (len(tiles) + cols - 1) // cols * (h + 24)), (250, 246, 240))
        draw = ImageDraw.Draw(sheet)
        for i, (look, path) in enumerate(tiles):
            x, y = i % cols * w, i // cols * (h + 24)
            sheet.paste(Image.open(path).convert("RGB").resize((w, h)), (x, y + 24))
            draw.text((x + 6, y + 6), look, fill=(60, 50, 50))
        sheet.save(os.path.join(args.out, "wallpaper-%s.jpg" % view), quality=88)


if __name__ == "__main__":
    main()
