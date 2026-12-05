"""Issue 1322: does a carried loaf fit between a helper's arms and head? True shapes (oriented boxes) from the
rbx model files, the carry pose from StaffPose (arms 62 deg, head pitched 8 deg down) and StaffCarry's numbers."""
import json, math, sys, itertools
import numpy as np
RBX = "/home/claude/wt/assets/clean-a-cat/rbx/"
def cf(p):
    c = p["CFrame"]; c = c.get("CFrame", c); return np.array(c["position"], float), np.array(c["orientation"], float)
def parts(node, out):
    p = node.get("properties", {})
    if node.get("className") in ("Part", "WedgePart", "MeshPart") and "CFrame" in p and p.get("Transparency", 0) < 1:
        pos, R = cf(p); out.append((node["name"], pos, R, np.array(p["Size"], float)))
    for c in node.get("children", []): parts(c, out)
def corners1(pos, R, size):
    return [pos + R @ (size * np.array(s)) for s in itertools.product((-.5, .5), repeat=3)]
def bbox(ps):
    pts = np.array([c for _, pos, R, size in ps for c in corners1(pos, R, size)]); return pts.min(0), pts.max(0)
def rx(a):
    c, s = math.cos(a), math.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a):
    c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def sat(a, b):
    """Penetration depth of two oriented boxes (0 when apart)."""
    (_, pa, Ra, sa), (_, pb, Rb, sb) = a, b
    axes = [Ra[:, i] for i in range(3)] + [Rb[:, i] for i in range(3)]
    for i in range(3):
        for j in range(3):
            c = np.cross(Ra[:, i], Rb[:, j])
            n = np.linalg.norm(c)
            if n > 1e-6: axes.append(c / n)
    depth = 1e9
    d = pb - pa
    for ax in axes:
        ra = sum(abs(ax @ Ra[:, i]) * sa[i] / 2 for i in range(3))
        rb = sum(abs(ax @ Rb[:, i]) * sb[i] / 2 for i in range(3))
        o = ra + rb - abs(ax @ d)
        if o <= 0: return 0.0
        depth = min(depth, o)
    return depth
ARM_HALF, GAP, OUT, SIDE, ROLL, CLEAR_PAST = 0.22, 0.02, 0.3, -0.2, 5, 0.25
def staff(who, pitch=-8, carry=62):
    d = json.load(open(RBX + f"CleanACat_NPC_Staff_{who}.model.json"))
    body = d["children"][0]; bpos, _ = cf(body["properties"]); bsize = np.array(body["properties"]["Size"])
    floor = np.array([bpos[0], 0, bpos[2]])       # work in the model's own frame; body frame = bpos
    m = {}
    for c in d["children"]:
        if c["className"] == "Model":
            piv = np.array(c["properties"]["WorldPivotData"]["OptionalCFrame"]["position"], float)
            ps = []; parts(c, ps); m[c["name"].split("_")[-1]] = (piv, ps, c)
    hp, hps, _ = m["Head"]
    R = rx(math.radians(pitch))
    head = [(n, hp + R @ (p - hp), R @ Rm, s) for n, p, Rm, s in hps]
    arms = []
    for k in ("ArmL", "ArmR"):
        ap, aps, node = m[k]
        grip = None
        for part in node["children"]:
            for a in part.get("children", []):
                if a["className"] == "Attachment":
                    pp, RR = cf(part["properties"]); gp, _ = cf(a["properties"]); grip = pp + RR @ gp
        Rc = rx(math.radians(carry))
        arms += [ap - bpos, ap + Rc @ (grip - ap) - bpos]
    return bpos, bsize, head, arms
def loaf(kind):
    d = json.load(open(RBX + f"CleanACat_Cat_{kind}.model.json")); ps = []; parts(d, ps)
    lo, hi = bbox(ps); return ps, (lo + hi) / 2 * np.array([1, 0, 1]) + np.array([0, lo[1], 0]), hi - lo
def arm_top(sh, hand, z):
    dz = hand[2] - sh[2]; t = 1 if abs(dz) < 1e-6 else min(max((z - sh[2]) / dz, 0), 1)
    return sh[1] + (hand[1] - sh[1]) * t + ARM_HALF
def placed(lps, basemid, at_world, scale):
    R = ry(math.radians(90)) @ rx(math.radians(ROLL))
    return [(n, at_world + R @ ((p - basemid) * scale), R @ Rm, s * scale) for n, p, Rm, s in lps]
def worst(head, cat):
    w = (0.0, "", "")
    for h in head:
        for c in cat:
            d = sat(h, c)
            if d > w[0]: w = (d, h[0].split("_")[-1] + str(np.round(h[3], 2).tolist()), c[0].split("_")[-1])
    return w
def run(who, kind, scale=1.0, past=CLEAR_PAST, side=SIDE, pitch=-8, carry=62, drop=0.0, verbose=True):
    bpos, bsize, head, arms = staff(who, pitch, carry)
    lps, basemid, size = loaf(kind); size = size * scale
    hands = min(arms[1][2], arms[3][2])
    z0 = max(-(bsize[2] / 2 + size[0] / 2 + 0.05) - OUT, hands)
    res = []
    for z in (z0, hands - past):
        on = max(z, hands)
        y = max(arm_top(arms[0], arms[1], on), arm_top(arms[2], arms[3], on)) + GAP - drop
        at = np.array([(arms[1][0] + arms[3][0]) / 2 + side, y, z])
        res.append((z, y, worst(head, placed(lps, basemid, bpos + at, scale))))
    return hands, size, res
if __name__ == "__main__":
    for who in ("Jo", "Sam", "Lou"):
        bpos, bsize, head, arms = staff(who)
        lo, hi = bbox(head)
        print(f"== {who}: hands (grip) z {arms[1][2]:.2f} y {arms[1][1]:+.2f}; arm top at the hands {arms[1][1]+ARM_HALF:+.2f}; "
              f"head box (pitched 8 down, Body frame): front {lo[2]-bpos[2]:.2f}, bottom {lo[1]-bpos[1]:+.2f}; room under the chin over the arms {lo[1]-bpos[1]-(arms[1][1]+ARM_HALF):.2f}")
        for kind in ("Muffin_Dirty_Loaf", "Muffin_Loaf", "LilacCloud_Dirty_Loaf"):
            for scale in (1.0, 0.85, 0.75):
                hands, size, res = run(who, kind, scale)
                s = "; ".join(f"z {z:.2f}: {'CLEAR' if w[0]==0 else f'in by {w[0]:.2f} ({w[1]} x cat {w[2]})'}" for z, y, w in res)
                print(f"   {kind:22} x{scale:.2f} size {np.round(size,2).tolist()}: {s}")

def margin(who, kind, scale, past, pitch, carry=62, side=SIDE):
    bpos, bsize, head, arms = staff(who, pitch, carry)
    lps, basemid, size = loaf(kind); size = size * scale
    hands = min(arms[1][2], arms[3][2]); z = hands - past
    y = max(arm_top(arms[0], arms[1], hands), arm_top(arms[2], arms[3], hands)) + GAP
    at = np.array([(arms[1][0] + arms[3][0]) / 2 + side, y, z])
    cat = placed(lps, basemid, bpos + at, scale)
    w = worst(head, cat)
    if w[0] > 0: return -w[0]
    best = 0.0
    for m in (0.02, 0.05, 0.08, 0.1, 0.15, 0.2, 0.3):
        fat = [(n, p, R, s + 2 * m) for n, p, R, s in head]
        if worst(fat, cat)[0] > 0: break
        best = m
    return best
if __name__ == "__main__":
    print("\nClearance at the CLEAR_PAST limit (negative = inside), by head pitch down:")
    for who in ("Jo", "Sam", "Lou"):
        for kind in ("Muffin_Dirty_Loaf", "LilacCloud_Dirty_Loaf"):
            for scale in (1.0, 0.85):
                row = [f"{p:>3}: {margin(who, kind, scale, CLEAR_PAST, -p):+.2f}" for p in (0, 8, 12, 16, 20)]
                print(f"  {who:3} {kind:22} x{scale:.2f}  " + "  ".join(row))

# ---- StaffCarry.clear, ported (settled carry), with the head's bounding box as place() measures it
HEAD_GAP, CLEAR_STEP, DROP_MOST = 0.15, 0.05, 0.3
def hits(at, size, head, gap):
    hd, hw = size[0] / 2, size[2] / 2
    rise = size[2] / 2 * math.sin(math.radians(ROLL))
    return (at[2] + hd > head["front"] - gap and at[2] - hd < head["back"] + gap and at[1] + size[1] + rise > head["bottom"] - gap
            and at[0] + hw > head["left"] - gap and at[0] - hw < head["right"] + gap)
def clear(at, arms, size, head):
    if not hits(at, size, head, HEAD_GAP): return at, "on the arms, no move"
    hands = min(arms[1][2], arms[3][2]); limit = hands - CLEAR_PAST
    z = at[2]; out = at
    while z > limit:
        z = max(z - CLEAR_STEP, limit); on = max(z, hands)
        y = max(arm_top(arms[0], arms[1], on), arm_top(arms[2], arms[3], on)) + GAP
        out = np.array([at[0], y, z])
        if not hits(out, size, head, HEAD_GAP): return out, f"out along the arms to z {z:.2f}"
    rise = size[2] / 2 * math.sin(math.radians(ROLL))
    under = head["bottom"] - HEAD_GAP - size[1] - rise - 1e-3
    if under < out[1] and under >= out[1] - DROP_MOST:
        d = np.array([out[0], under, out[2]])
        if not hits(d, size, head, HEAD_GAP): return d, f"at the limit and dropped {out[1]-under:.2f} under the chin"
    return out, "at the CLEAR_PAST limit, box test never clear" + (" (box says touching)" if hits(out, size, head, 0) else "")
def game(who, kind, scale, pitch):
    bpos, bsize, head, arms = staff(who, pitch)
    lo, hi = bbox(head); lo -= bpos; hi -= bpos
    hb = dict(front=lo[2], back=hi[2], bottom=lo[1], left=lo[0], right=hi[0])
    lps, basemid, size = loaf(kind); size = size * scale
    hands = min(arms[1][2], arms[3][2])
    z = max(-(bsize[2] / 2 + size[0] / 2 + 0.05) - OUT, hands)
    y = max(arm_top(arms[0], arms[1], z), arm_top(arms[2], arms[3], z)) + GAP
    at = np.array([(arms[1][0] + arms[3][0]) / 2 + SIDE, y, z])
    at, how = clear(at, arms, size, hb)
    cat = placed(lps, basemid, bpos + at, scale)
    w = worst(head, cat)
    m = -w[0]
    if w[0] == 0:
        m = 0.0
        for k in (0.02, 0.05, 0.08, 0.1, 0.15, 0.2, 0.3):
            if worst([(n, p, R, s + 2 * k) for n, p, R, s in head], cat)[0] > 0: break
            m = k
    return how, m, w, at[2] - size[0] / 2 - hands
if __name__ == "__main__":
    print("\nWhere StaffCarry.clear puts a settled loaf, and its true-shape clearance from the head (negative = inside):")
    for pitch, label in ((8, "head 8 deg UP (what Angles(-headPitch) does with headPitch = -CARRY_LOOK)"), (-8, "head 8 deg DOWN (what the pose means to do)")):
        print(" --", label)
        for who in ("Jo", "Sam", "Lou"):
            for scale in (0.9, 0.8):
                for kind in ("Muffin_Dirty_Loaf", "LilacCloud_Dirty_Loaf"):
                    how, m, w, front = game(who, kind, scale, pitch)
                    hit = f" [{w[1]} x cat {w[2]}]" if w[0] > 0 else ""
                    print(f"   {who:3} x{scale} {kind:22}: {how}; clearance {m:+.2f}{hit}; front edge {(-front):.2f} past the hands")
