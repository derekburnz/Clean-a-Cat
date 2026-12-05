#!/usr/bin/env python3
"""Text contrast audit over UI gate scene dumps (issue 1446).

  contrast.py <label>=<scenes folder> [...] [--profile phone] [--out report.json]

Each scene file is the gate's own list of drawn pieces in draw order. For every piece of text the script works
out what is painted behind it (every earlier piece that covers the words, blended by its transparency) and the
WCAG contrast of the text colour against that. Text with an outline is judged by the better of fill against the
background and fill against its outline. What is behind HUD text with no box is the 3D world, which the script cannot
see: that text passes only when it has an outline that stands 3 to 1 against its fill.
"""
import json
import os
import sys
from collections import defaultdict


def lum(rgb):
    out = []
    for c in rgb:
        c = c / 255
        out.append(c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4)
    return 0.2126 * out[0] + 0.7152 * out[1] + 0.0722 * out[2]


def ratio(a, b):
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def rgb(hexs):
    return tuple(int(hexs[i:i + 2], 16) for i in (0, 2, 4))


def hexs(c):
    return "%02X%02X%02X" % tuple(int(round(v)) for v in c)


def blend(top, under, alpha):
    return tuple(top[i] * alpha + under[i] * (1 - alpha) for i in range(3))


def rect(n):
    x1, y1, x2, y2 = n["x"], n["y"], n["x"] + n["w"], n["y"] + n["h"]
    if "clip" in n:
        c = n["clip"]
        x1, y1, x2, y2 = max(x1, c[0]), max(y1, c[1]), min(x2, c[2]), min(y2, c[3])
    return (x1, y1, x2, y2) if x2 > x1 and y2 > y1 else None


def words(n):
    """Where the words sit inside the label, from its alignment."""
    pad = n.get("pad", [0, 0, 0, 0])
    x1, x2 = n["x"] + pad[0], n["x"] + n["w"] - pad[1]
    y1, y2 = n["y"] + pad[2], n["y"] + n["h"] - pad[3]
    tw, th = min(n["tw"], x2 - x1), min(n["th"], y2 - y1)
    tx = n.get("tx", "Center")
    if tx == "Left":
        wx = x1
    elif tx == "Right":
        wx = x2 - tw
    else:
        wx = (x1 + x2 - tw) / 2
    ty = n.get("ty", "Center")
    if ty == "Top":
        wy = y1
    elif ty == "Bottom":
        wy = y2 - th
    else:
        wy = (y1 + y2 - th) / 2
    return wx, wy, wx + tw, wy + th


def behind(nodes, index, point):
    """(colour or None when the world shows, share of the world still showing, over an image?)"""
    colour, world, image = None, 1.0, False
    px, py = point
    for k in range(index + 1):
        n = nodes[k]
        r = rect(n)
        if r is None or not (r[0] <= px <= r[2] and r[1] <= py <= r[3]):
            continue
        a = 1 - n.get("bgT", 1)
        if a > 0.01:
            base = colour if colour is not None else rgb(n["bg"])
            colour = blend(rgb(n["bg"]), base, a)
            world *= 1 - a
            if a > 0.9:
                image = False
        if n.get("image") and k != index and 1 - n.get("imageT", 0) > 0.3:
            image = True
    return colour, world, image


def big(n):
    return n["ts"] >= 24 or (n["ts"] >= 18.5 and n.get("font") == "FredokaOne")


def audit(folder, profile):
    found = []
    for name in sorted(os.listdir(folder)):
        if not name.startswith(profile + "-") or not name.endswith(".json"):
            continue
        scene = name[len(profile) + 1:-5]
        nodes = json.load(open(os.path.join(folder, name)))
        for i, n in enumerate(nodes):
            if "text" not in n or rect(n) is None:
                continue
            wx1, wy1, wx2, wy2 = words(n)
            cy = (wy1 + wy2) / 2
            tc = rgb(n["tc"])
            need = 3.0 if big(n) else 4.5
            stroke = n.get("ts2")
            outline = None
            if stroke and stroke[2] >= 0.5 and stroke[1] >= 1:
                outline = ratio(tc, rgb(stroke[0]))
            worst = None
            for px in (wx1 + 2, (wx1 + wx2) / 2, wx2 - 2):
                colour, world, image = behind(nodes, i, (px, cy))
                if colour is None or world > 0.5:
                    kind = "world"
                    got = outline or 0
                    bg = None
                else:
                    kind = "image" if image else "flat"
                    shown = blend(tc, colour, n.get("ta", 1))
                    got = max(ratio(shown, colour), outline or 0)
                    bg = hexs(colour)
                if worst is None or got < worst[0]:
                    worst = (got, kind, bg)
            got, kind, bg = worst
            floor = 3.0 if kind == "world" else need
            if got + 0.05 < floor:
                found.append({
                    "scene": scene,
                    "path": n["path"],
                    "text": n["text"][:60],
                    "ts": n["ts"],
                    "font": n.get("font"),
                    "tc": n["tc"],
                    "ta": n.get("ta", 1),
                    "bg": bg,
                    "kind": kind,
                    "outline": stroke[0] if stroke else None,
                    "got": round(got, 2),
                    "need": floor,
                })
    return found


def main():
    args = sys.argv[1:]
    profile, out, sets = "phone", None, []
    while args:
        a = args.pop(0)
        if a == "--profile":
            profile = args.pop(0)
        elif a == "--out":
            out = args.pop(0)
        else:
            label, folder = a.split("=", 1)
            sets.append((label, folder))
    report = {}
    for label, folder in sets:
        found = audit(folder, profile)
        report[label] = found
        groups = defaultdict(list)
        for f in found:
            # one line per piece of UI and colour pair, whatever scene shows it
            key = (f["path"].split("/")[1] if f["path"].count("/") else f["path"], f["path"], f["tc"], f["bg"], f["kind"])
            groups[key].append(f)
        print(f"== {label} ({profile}): {len(found)} text pieces under the floor, {len(groups)} distinct")
        for key in sorted(groups, key=lambda k: (k[0], groups[k][0]["got"])):
            fs = groups[key]
            f = fs[0]
            scenes = sorted({x["scene"] for x in fs})
            print(
                f"  {f['got']:>5} (needs {f['need']}) {f['kind']:5} {f['tc']} on {f['bg']} "
                f"{f['ts']}px {f['font']} \"{f['text'][:34]}\" {f['path']} [{len(scenes)}: {', '.join(scenes[:3])}]"
            )
    if out:
        json.dump(report, open(out, "w"), indent=1)


main()
