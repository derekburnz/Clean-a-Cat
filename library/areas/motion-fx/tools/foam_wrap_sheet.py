"""Foam coat look sheet (issue 3336, switch foamWrap): the Foam up coat before and after, on the tub cats.

Not a Studio capture. It reads the cats Roblox gets (assets/clean-a-cat/rbx/CleanACat_Cat_<Name>_Dirty_Sit.model.json),
lays the coat on them twice with Python ports of the game's own layouts, and draws both with rbx_render (Cycles on
the CPU):

  before  Effects/FoamCoat.layout as dev runs it (foamCoat with foamSoft, foamTidy and foamCheeks): clumps on a
          grid over the twelve lather area slabs and the head's sides
  after   Effects/FoamWrap.plan (foamWrap): puffs of mixed sizes over the cat's own blocks, the face kept clear

The numbers below mirror src/client/Effects/FoamCoat.luau and FoamWrap.luau: change both. The mud, tangles, fluff
and lather slabs are left out and the fur is darkened as wet fur is (WetDarken 0.3), as on the Foam up step.

Run from assets/clean-a-cat/blender with the bpy venv (library/areas/model/CONTEXT.md):

    python ../../../library/areas/motion-fx/tools/foam_wrap_sheet.py out_dir [--cats Muffin,Djinn,Inky] [--tier high]
    python ../../../library/areas/motion-fx/tools/foam_wrap_sheet.py --check        # no picture, no bpy needed

--check lays the wrap on every tub cat on both tiers with three sets of rolls each (about three minutes) and fails if a puff touches an
eye or anything on the head's front, if a part budget is passed, or if the shoulders, the head's sides or the tail
come out bare. It prints the part counts beside the old coat's.

Writes <Cat>_<tier>.png per cat (before on top, after below; front, side and back) and sheet_<tier>.png.
"""

import argparse
import glob
import json
import math
import os
import random
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER = os.path.normpath(os.path.join(HERE, "..", "..", "..", "..", "assets", "clean-a-cat", "blender"))
RBX = os.path.join(BLENDER, "..", "rbx")

# ---- the cat ---------------------------------------------------------------------------------------------------


def _unwrap(v):
    return list(v.values())[0] if isinstance(v, dict) and len(v) == 1 else v


def _m(cf):
    cf = cf.get("CFrame", cf)
    m = np.eye(4)
    m[:3, :3] = np.array(cf["orientation"], dtype=float)
    m[:3, 3] = cf["position"]
    return m


def load(name):
    """Every Part of the model with the Models above it: [(model name, its attributes)], outermost first."""
    with open(os.path.join(RBX, name + ".model.json"), encoding="utf-8") as f:
        root = json.load(f)
    parts = []

    def walk(n, chain):
        cls, nm = n.get("className"), n.get("name") or name
        attrs = {k: _unwrap(v) for k, v in (n.get("attributes") or {}).items()}
        if cls in ("Part", "WedgePart"):
            p = n["properties"]
            col = p.get("Color", [0.6, 0.6, 0.6])
            col = col.get("Color3", col) if isinstance(col, dict) else col
            mesh = [c for c in n.get("children", []) if c.get("className") == "SpecialMesh"]
            shape = "wedge" if cls == "WedgePart" else {"Cylinder": "cyl", "Ball": "ball"}.get(p.get("Shape"), "box")
            if mesh and mesh[0]["properties"].get("MeshType") == "Sphere":
                shape = "ell"
            parts.append(dict(name=nm, chain=list(chain), m=_m(p["CFrame"]), size=np.array(p["Size"], dtype=float),
                              color=tuple(col), tr=float(_unwrap(p.get("Transparency", 0.0)) or 0.0), shape=shape))
        for c in n.get("children", []):
            walk(c, chain + ([(nm, attrs)] if cls == "Model" else []))

    walk(root, [])
    return parts


def to_local(m, p):
    return m[:3, :3].T @ (np.asarray(p) - m[:3, 3])


def to_world(m, p):
    return m[:3, :3] @ np.asarray(p) + m[:3, 3]


def outside(box, point):
    """How far the point is outside the box (0 inside). box: m (4x4), half."""
    d = np.maximum(np.abs(to_local(box["m"], point)) - box["half"], 0)
    return float(np.linalg.norm(d))


def areas(parts):
    """{area Model: (attributes, its slab, on the body)}: FoamCoat.slabsOf."""
    out = {}
    for p in parts:
        if len(p["chain"]) < 2:
            continue
        nm, at = p["chain"][-1]
        if "LatherOrder" in at and p["shape"] != "ball":
            if nm not in out or p["size"].prod() > out[nm][1]["size"].prod():
                out[nm] = (at, p, len(p["chain"]) == 2)
    return out


def body_width(parts):
    """FoamCoat.bodyWidth."""
    body = [v[1] for v in areas(parts).values() if v[2]]
    lo = np.min([s["m"][:3, 3] - s["size"] / 2 for s in body], axis=0)
    hi = np.max([s["m"][:3, 3] + s["size"] / 2 for s in body], axis=0)
    return float(min(hi[0] - lo[0], hi[2] - lo[2]))


FACES = [np.array(v, dtype=float) for v in [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]]

# ---- before: Effects/FoamCoat.layout -----------------------------------------------------------------------------

MAX = {"low": 110, "high": 260}


def layout_before(parts, tier, rng):
    high = tier != "low"
    ar = areas(parts)
    slabs = {nm: v[1] for nm, v in ar.items()}
    middle = np.mean([v[1]["m"][:3, 3] for v in ar.values() if v[2]], axis=0)
    width = body_width(parts)
    spacing = width * (0.2 if high else 0.27) * 0.9 * 1.15     # SPACING, TIDY_SPACING, SOFT_SPACING
    rnd, keep, lump, tidy = (1.45, 2.05), 0.94, (0.6 if high else 0.15), 0.8 / 0.9
    others = {nm: dict(m=s["m"], half=s["size"] / 2 - 0.04) for nm, s in slabs.items()}
    # headOf: every part of the head but the lather area's own
    boxes, low, back = [], math.inf, -math.inf
    for p in parts:
        names = [nm for nm, _ in p["chain"]]
        if any(nm.endswith("_Head") for nm in names) and not any("LatherOrder" in at for _, at in p["chain"]):
            boxes.append(dict(m=p["m"], half=p["size"] / 2 + 0.03))
            low = min(low, p["m"][1, 3] - np.linalg.norm(p["size"]) / 2 * 0.6)
            back = max(back, p["m"][2, 3])

    def clear_of_face(world, r):
        if world[1] + r * 0.5 > low and world[2] < back:
            return False
        return all(outside(b, world) >= r for b in boxes)

    spots = []
    for nm, (at, slab, _) in ar.items():
        name = str(at.get("LatherArea"))
        kind = "Cap" if name == "Cap" else "Tuft" if name == "Tuft" else "Leg" if name.startswith("Leg") else "Body"
        fm = slab["m"][:3, 3] - middle
        fm[1] = 0
        step = spacing * (0.7 if kind == "Cap" else 1)
        for axis in FACES:
            n = slab["m"][:3, :3] @ axis
            out = (n[1] >= -0.5) and (n[1] > 0.7 if kind == "Cap" else True if kind in ("Tuft", "Leg")
                                      else n[1] > 0.7 or float(n @ fm) > 1e-3)
            if not out:
                continue
            u = np.array((0, 1, 0.0)) if abs(axis[0]) > 0.5 else np.array((1, 0, 0.0))
            v = np.cross(axis, u)
            half = slab["size"] / 2
            ru, rv, depth = abs(u @ half), abs(v @ half), abs(axis @ half)
            nu = max(1, int(math.floor(ru * 2 / step + 0.5)))
            nv = max(1, int(math.floor(rv * 2 / step + 0.5)))
            for i in range(1, nu + 1):
                for j in range(1, nv + 1):
                    if rng.random() > keep:
                        continue
                    r = step * rng.uniform(*rnd) / 2 * tidy
                    iu = min(r, ru * 0.5) if kind == "Cap" else 0
                    iv = min(r, rv * 0.5) if kind == "Cap" else 0
                    a = ((i - 0.5) / nu * 2 - 1) * (ru - iu) + rng.uniform(-0.3, 0.3) * step
                    b = ((j - 0.5) / nv * 2 - 1) * (rv - iv) + rng.uniform(-0.3, 0.3) * step
                    a = min(max(a, -(ru - iu)), ru - iu)
                    b = min(max(b, -(rv - iv)), rv - iv)
                    here = u * a + v * b + axis * (depth - 0.35 * r)
                    world = to_world(slab["m"], here)
                    if any(o != nm and outside(bx, world) <= 0 for o, bx in others.items()):
                        continue
                    if kind != "Cap" and not clear_of_face(world, r):
                        continue
                    balls = [(world, r)]
                    if rng.random() < lump:
                        side = u * rng.uniform(-1, 1) + v * rng.uniform(-1, 1)
                        side = side / np.linalg.norm(side) if np.linalg.norm(side) > 1e-3 else u
                        small = r * rng.uniform(0.55, 0.8)
                        balls.append((to_world(slab["m"], here + side * r * 0.7 + axis * r * 0.45), small))
                    spots.append(balls)
    # cheeks: a plain grid on both sides of the head's biggest part
    heads = [p for p in parts if len(p["chain"]) == 2 and p["chain"][-1][0].endswith("_Head")]
    if heads and any(v[0].get("LatherArea") == "Cap" for v in ar.values()):
        hp = max(heads, key=lambda p: p["size"].prod())
        half = hp["size"] / 2
        step = spacing * 0.7
        r0 = step * sum(rnd) / 4 * tidy
        y1, y2 = -half[1] + hp["size"][1] * 0.15, -half[1] + hp["size"][1] * 0.85
        z1, z2 = -hp["size"][2] * 0.1, half[2]
        ny = max(1, int(math.floor((y2 - y1) / step + 0.5)))
        nz = max(1, int(math.floor((z2 - z1) / step + 0.5)))
        for sgn in (-1, 1):
            for i in range(1, ny + 1):
                for j in range(1, nz + 1):
                    if rng.random() > keep:
                        continue
                    r = r0 * rng.uniform(0.85, 1.15)
                    at = (sgn * (half[0] + 0.15 * r), y1 + (i - 0.5) / ny * (y2 - y1), z1 + (j - 0.5) / nz * (z2 - z1))
                    spots.append([(to_world(hp["m"], at), r)])
    count = sum(len(s) for s in spots)
    while count > MAX[tier] and spots:
        count -= len(spots.pop(rng.randrange(len(spots))))
    return [ball for spot in spots for ball in spot]


# ---- after: Effects/FoamCoat.wrapInput and Effects/FoamWrap.plan --------------------------------------------------

PITCH = {"low": 0.1, "high": 0.08}
SIZES = {"low": [(0.215, 0.245), (0.165, 0.195), (0.12, 0.15)], "high": [(0.165, 0.195), (0.12, 0.15), (0.075, 0.105)]}
FIRST = {"body": 1, "head": 2, "leg": 2, "tail": 2}
SINK = {"body": 0.4, "head": 0.25, "leg": 0.3, "tail": 0.2}
CLOSE, FACE_INSET, CHIN, EAR_GAP, BLOCK_GAP, FLOOR, PROBE = 0.6, 0.1, 0.04, 0.45, 0.2, 0.04, 0.012
LUMP = {"low": 0.0, "high": 0.35}
LUMP_SIZE = (0.5, 0.65)
WRAP_SMALL = 0.11


def wrap_input(parts):
    """FoamCoat.wrapInput: the cat's own blocks, its hats and props, its ears and the head's main block."""
    w = body_width(parts)
    small = (WRAP_SMALL * w) ** 3
    carriers, blocks, ears, head = [], [], [], None
    for p in parts:
        if p["tr"] >= 1:
            continue
        chain = [nm for nm, _ in p["chain"][1:]]
        box = dict(m=p["m"], half=p["size"] / 2)
        vol = float(p["size"].prod())
        if any(nm.rstrip("0123456789").endswith("_Prop") for nm in chain):
            role = "block"
        elif any(nm.endswith(("_EarL", "_EarR")) for nm in chain):
            role = "ear"
        elif not chain:
            role = "body" if p["name"].endswith("_Body") else None
        elif len(chain) == 1 and chain[0].endswith("_Head"):
            role = "head"
        elif len(chain) == 1 and chain[0].endswith("_Tail"):
            role = "tail"
        elif len(chain) == 1 and chain[0].rstrip("0123456789").endswith("_LegF"):
            role = "leg"
        else:
            role = None
        if role is None:
            continue
        if role == "ear":
            ears.append(box)
        elif vol < small:
            continue
        elif role == "block":
            blocks.append(box)
        else:
            box["kind"] = role
            carriers.append(box)
            if role == "head" and (head is None or vol > head["half"].prod() * 8):
                head = box
    return dict(carriers=carriers, blocks=blocks, ears=ears, head=head, width=w)


def in_face(head, w, at, r):
    p = to_local(head["m"], at)
    return p[2] - r < -head["half"][2] + FACE_INSET * w and p[1] + r > -head["half"][1] - CHIN * w


def plan(inp, tier, rng, max_parts=None):
    """FoamWrap.plan. Returns [(middle, radius, kind)], lumps included."""
    w, carriers, blocks, ears, head = inp["width"], inp["carriers"], inp["blocks"], inp["ears"], inp["head"]
    high = tier != "low"
    pitch, sizes = PITCH[tier] * w, SIZES[tier]
    max_parts = MAX[tier] if max_parts is None else max_parts
    low = min(float((c["m"][:3, 3] - np.abs(c["m"][:3, :3]) @ c["half"])[1]) for c in carriers)
    floor = low + FLOOR * w
    cands = []
    for c in carriers:
        rot = c["m"][:3, :3]
        for a in range(3):
            axis, depth = rot[:, a], c["half"][a]
            ui, vi = (a + 1) % 3, (a + 2) % 3
            u, hu, v, hv = rot[:, ui], c["half"][ui], rot[:, vi], c["half"][vi]
            nu = max(1, int(math.floor(2 * hu / pitch + 0.5)))
            nv = max(1, int(math.floor(2 * hv / pitch + 0.5)))
            for sign in (1, -1):
                n = axis * sign
                if n[1] < -0.5:
                    continue
                for i in range(nu):
                    for j in range(nv):
                        s = ((i + rng.random()) / nu * 2 - 1) * hu
                        t = ((j + rng.random()) / nv * 2 - 1) * hv
                        at = c["m"][:3, 3] + u * s + v * t + n * depth
                        if at[1] < floor:
                            continue
                        probe = at + n * PROBE * w
                        if any(o is not c and outside(o, probe) <= 0 for o in carriers):
                            continue
                        if any(outside(o, probe) <= 0 for o in blocks):
                            continue
                        cands.append(dict(at=at, n=n, u=u, v=v, kind=c["kind"]))
    rng.shuffle(cands)

    def blocked(at, r):
        return (any(outside(e, at) < EAR_GAP * r for e in ears)
                or any(outside(b, at) < BLOCK_GAP * r for b in blocks))

    placed = []
    for cls, (lo, hi) in enumerate(sizes, start=1):
        for c in cands:
            if c.get("used") or FIRST[c["kind"]] > cls:
                continue
            r = (lo + (hi - lo) * rng.random()) * w
            if any(np.linalg.norm(c["at"] - q["c"]["at"]) < CLOSE * (r + q["r"]) for q in placed):
                continue
            at = c["at"] - c["n"] * SINK[c["kind"]] * r
            if (head is not None and in_face(head, w, at, r)) or blocked(at, r):
                continue
            c["used"] = True
            placed.append(dict(c=c, at=at, r=r, cls=cls))
    placed.sort(key=lambda q: -q["r"])
    placed = placed[:max_parts]
    out, count = [], len(placed)
    for q in placed:
        c = q["c"]
        out.append((q["at"], q["r"], c["kind"]))
        if q["cls"] <= 2 and count < max_parts and rng.random() < LUMP[tier]:
            side = c["u"] * (rng.random() * 2 - 1) + c["v"] * (rng.random() * 2 - 1)
            side = side / np.linalg.norm(side) if np.linalg.norm(side) > 1e-3 else c["u"]
            small = q["r"] * (LUMP_SIZE[0] + (LUMP_SIZE[1] - LUMP_SIZE[0]) * rng.random())
            at = q["at"] + side * q["r"] * 0.65 + c["n"] * q["r"] * 0.5
            if not (head is not None and in_face(head, w, at, small)) and not blocked(at, small):
                out.append((at, small, c["kind"]))
                count += 1
    return out


# ---- --check -----------------------------------------------------------------------------------------------------


def tub_cats():
    return sorted(os.path.basename(f)[len("CleanACat_Cat_"):-len("_Dirty_Sit.model.json")]
                  for f in glob.glob(os.path.join(RBX, "CleanACat_Cat_*_Dirty_Sit.model.json")))


def face_features(parts, head):
    """The eyes, and everything else of the head that lies on or in front of its front: nose, mouth, whiskers."""
    out = []
    front = -head["half"][2]
    for p in parts:
        names = [nm for nm, _ in p["chain"][1:]]
        if not names or not names[0].endswith("_Head") or p["tr"] >= 1:
            continue
        if any(k in nm for nm in names for k in ("_Mud", "_Tangle", "_Fluff", "_Lather", "_Prop", "_Ear")):
            continue
        z = to_local(head["m"], p["m"][:3, 3])[2]
        if any("_Eye" in nm for nm in names) or (p["m"] is not head["m"] and z < front + 0.02):
            out.append(dict(m=p["m"], half=p["size"] / 2))
    return out


def check():
    bad, rows = [], []
    for cat in tub_cats():
        parts = load("CleanACat_Cat_%s_Dirty_Sit" % cat)
        inp = wrap_input(parts)
        if inp["head"] is None or not inp["carriers"]:
            bad.append("%s: the wrap cannot read this cat" % cat)
            continue
        features = face_features(parts, inp["head"])
        head, w = inp["head"], inp["width"]
        for tier in ("high", "low"):
            before = len(layout_before(parts, tier, random.Random(1)))
            counts = []
            for seed in range(1, 4):
                balls = plan(inp, tier, random.Random(seed))
                counts.append(len(balls))
                if len(balls) > MAX[tier]:
                    bad.append("%s %s: %d parts, over %d" % (cat, tier, len(balls), MAX[tier]))
                for at, r, _ in balls:
                    if any(outside(f, at) < r for f in features):
                        bad.append("%s %s seed %d: a puff touches the face" % (cat, tier, seed))
                        break
                # in the head's frame: its sides, and in the cat's: the shoulders (the chest's sides from a third
                # of the body's width under the chin up) and the tail
                side = {-1: 0, 1: 0}
                shoulder = {-1: 0, 1: 0}
                tail = sum(1 for _, _, k in balls if k == "tail")
                top = head["m"][1, 3] - head["half"][1]
                for at, r, kind in balls:
                    p = to_local(head["m"], at)
                    if kind == "head" and abs(p[0]) > head["half"][0] * 0.85 and abs(p[1]) < head["half"][1]:
                        side[1 if p[0] > 0 else -1] += 1
                    if kind == "body" and top - 0.35 * w < at[1] < top + 0.2 * w and abs(at[0]) > 0.25 * w:
                        shoulder[1 if at[0] > 0 else -1] += 1
                if min(side.values()) < 2:
                    bad.append("%s %s seed %d: a bare side of the head %s" % (cat, tier, seed, side))
                # phones lay few, big puffs: one may sit on the midline, so the two shoulders count together there
                if (min(shoulder.values()) < 1) if tier == "high" else (sum(shoulder.values()) < 2):
                    bad.append("%s %s seed %d: a bare shoulder %s" % (cat, tier, seed, shoulder))
                if tail < 2:
                    bad.append("%s %s seed %d: a bare tail" % (cat, tier, seed))
            rows.append((cat, tier, before, min(counts), max(counts)))
    for tier in ("high", "low"):
        mine = [r for r in rows if r[1] == tier]
        print("%-4s %3d cats: old coat %d to %d parts (mean %.0f); wrap %d to %d (mean %.0f), budget %d" % (
            tier, len(mine), min(r[2] for r in mine), max(r[2] for r in mine), np.mean([r[2] for r in mine]),
            min(r[3] for r in mine), max(r[4] for r in mine), np.mean([(r[3] + r[4]) / 2 for r in mine]), MAX[tier]))
    for line in bad[:40]:
        print("FAIL", line)
    print("PASS" if not bad else "FAIL: %d findings" % len(bad))
    return 1 if bad else 0


# ---- the pictures -----------------------------------------------------------------------------------------------

HIDE = ("_Mud", "_Tangle", "_Fluff", "_Lather", "_Cake")
TONES = [(1.0, 1.0, 1.0), (249 / 255, 251 / 255, 1.0), (240 / 255, 245 / 255, 252 / 255)]   # FoamCoat.SOFT_TONES
VIEWS = {"front": ((1.6, 1.7, -3.4), (0, 0.85, 0)), "side": ((-3.7, 1.5, -0.6), (0, 0.85, 0)),
         "back": ((-2.0, 1.9, 3.2), (0, 0.85, 0))}


def draw(R, parts, balls, path, view, size):
    cat = []
    for p in parts:
        names = "/".join(nm for nm, _ in p["chain"])
        if any(h in names for h in HIDE) or p["tr"] >= 0.99:
            continue
        cat.append(dict(path=names, name=p["name"], m=p["m"], size=p["size"], color=tuple(c * 0.7 for c in p["color"]),
                        alpha=1 - p["tr"], shape=p["shape"], neon=False, atts={}))
    rng = random.Random(3)
    foam = []
    for ball in balls:
        m = np.eye(4)
        m[:3, 3] = ball[0]
        u = rng.random()
        foam.append(dict(path="", name="foam", m=m, size=np.array([2 * ball[1]] * 3),
                         color=TONES[0] if u < 0.5 else TONES[1] if u < 0.85 else TONES[2], alpha=1.0, shape="ball",
                         neon=False, atts={}))
    floor = R.box((0, -0.03, 0), (9, 0.06, 9), color=(0.45, 0.72, 0.88))
    cam, look = VIEWS[view]
    R.render([cat, foam, floor], path, width=size, height=size, cam_from=cam, look_at=look, lens=62, samples=16)


def sheet(out_dir, cats, tier, size):
    sys.path.insert(0, BLENDER)
    import rbx_render as R
    from PIL import Image, ImageDraw
    os.makedirs(out_dir, exist_ok=True)
    rows = []
    for cat in cats:
        parts = load("CleanACat_Cat_%s_Dirty_Sit" % cat)
        before = layout_before(parts, tier, random.Random(1))
        after = plan(wrap_input(parts), tier, random.Random(1))
        card = Image.new("RGB", (size * 3, size * 2 + 56), (255, 255, 255))
        pen = ImageDraw.Draw(card)
        for row, (label, balls) in enumerate((("before", before), ("after", after))):
            for col, view in enumerate(("front", "side", "back")):
                tmp = os.path.join(out_dir, "_%s_%s_%s.png" % (cat, label, view))
                draw(R, parts, [(b[0], b[1]) for b in balls], tmp, view, size)
                card.paste(Image.open(tmp).convert("RGB"), (col * size, 28 + row * (size + 28)))
                os.remove(tmp)
            pen.text((8, 8 + row * (size + 28)), "%s  %s, %s tier: %d parts" % (
                cat, "before (today's coat)" if label == "before" else "after (foamWrap)", tier, len(balls)),
                fill=(40, 30, 40))
        path = os.path.join(out_dir, "%s_%s.png" % (cat, tier))
        card.save(path)
        rows.append(card)
        print(path)
    whole = Image.new("RGB", (max(r.width for r in rows), sum(r.height for r in rows)), (255, 255, 255))
    y = 0
    for r in rows:
        whole.paste(r, (0, y))
        y += r.height
    whole.save(os.path.join(out_dir, "sheet_%s.png" % tier))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out_dir", nargs="?")
    ap.add_argument("--cats", default="Muffin,Djinn,Inky")
    ap.add_argument("--tier", default="high", choices=("high", "low"))
    ap.add_argument("--size", type=int, default=520)
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    if a.check:
        sys.exit(check())
    if not a.out_dir:
        ap.error("out_dir, or --check")
    sheet(a.out_dir, a.cats.split(","), a.tier, a.size)


if __name__ == "__main__":
    main()
