"""Bubble Square from above with the station props on their spots, from the Rojo model files (issue 3307).

    python3 -I town.py '[{"title":"After","out":"/tmp/after.png","view":[-80,15,-95,0],
                          "spread":{"Advent":["EventBooth",-14.5,57],"Feedback":["Stall",-15,54]}}]'

`spread` is TownPropRules' SPREAD or ASIDE: station -> [from, turn, radius]; stations not named stand on their own
Spot_. `view` is x0, x1, z0, z1 in studs from the fountain. `"front": true` (ringFront, issue 3527) draws each walk-up
stand's ring in front of it, with its picture as a white square in the middle. TownPropRules.FRONT_SPOTS as `spread`:
{"Advent":["EventBooth",-8.5,55.1],"EventBooth":["EventBooth",8.5,54],"Feedback":["Board",-9,53.9],"Board":["Board",7.5,52]} The dashed boxes are the 20 stud spa walks carried on to
the ring road; the red circles are the walk-up rings (body plus RING_MARGIN). Winter layers and the winter town are
drawn. Parts whose bottom is over 3 studs up are left out (lights, lamp heads).
The tan road round the fountain (radius 26.3 to 41.7, issue 3598) is drawn as a brown band with its outer edge
dashed. `"back": true` (ringBack) draws each ring with TownPropRules.BACK_RINGS' size and BACK_GAP; give
TownPropRules.BACK_SPOTS as `spread`: {"Stall":["Stall",0,54.9],"EventBooth":["EventBooth",8.5,54.9],
"Codes":["Codes",0,56.5],"Feedback":["Board",-9,54.4],"Advent":["EventBooth",-8.5,57.2],"Board":["Board",7.5,52]}
`"freePet": true` (freePetStand, issue 3600) stands the new free pet stand at Gift with its body, and with `"back"` its
BACK_RINGS ring; add "Gift":["Gift",0,54.5] to `spread` (only the new stand steps back: TownPropRules.BACK_ONLY).
`"freePet": "sign"` (freePetSign, issue 4054) stands the free pet sign there instead, the same way.
"""
import sys, math, json, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from topdown import *
from matplotlib.patches import Circle, Wedge

STATIONS = {"Leaderboards": "CleanACat_Prop_LeaderboardsWide", "Stall": "CleanACat_Prop_TravelStall",
            "EventBooth": "CleanACat_Prop_EventBooth", "Codes": "CleanACat_Prop_CodeStall",
            "Board": "CleanACat_Prop_IdeasBoard", "Gift": "CleanACat_Prop_GroupStand",
            "Feedback": "CleanACat_Prop_FeedbackMailbox", "Advent": "CleanACat_Prop_AdventBoard"}
BODIES = {"Feedback": (5.8, 3.4, 0.1, 0.8), "Advent": (11.2, 4.1, 0, -1.05)}
RINGM = 3
# (ringFront, issue 3527) every walk-up stand's body (TownPropRules.BODIES: width, depth, middle x, middle z) and
# the ring in front of it: FRONT_GAP studs clear of the body's front, FRONT_RADIUS, picture ICON_SHARE of its width
WALKUP = {"Stall": (10.1, 6.5, -0.15, -0.25), "EventBooth": (8.8, 5.4, 0, 0.7), "Codes": (6.8, 3.6, 0, -0.6),
          "Feedback": (5.8, 3.4, 0.1, 0.8), "Advent": (11.2, 4.1, 0, -1.05), "Gift": (8, 7.1, 0, -0.35)}
FRONT_RADIUS, FRONT_GAP, ICON_SHARE = 6, 1, 0.42
# (ringBack, issue 3598) TownPropRules.BACK_RINGS and BACK_GAP; the road's edges (the Square's tan disk and its rim)
BACK_RINGS = {"Stall": 4.4, "EventBooth": 5.15, "Codes": 5.8, "Feedback": 5.5, "Advent": 5.8}
BACK_GAP, ROAD_IN, ROAD_OUT = 0.5, 26.3, 41.7
# (freePetStand, issue 3600) the new free pet stand at Gift: its asset, its body and its ringBack ring
FREE_PET = ("CleanACat_Prop_FreePetStand", (7.4, 7.4, 0, 0), 4.1)
# (freePetSign, issue 4054) the free pet sign over it: its step is the body, the ring is the same
FREE_PET_SIGN = ("CleanACat_Prop_FreePetSign", (10, 7, 0, 0), 4.1)

def front_ring(ax, pos, yaw, body, radius=FRONT_RADIUS, gap=FRONT_GAP):
    w, dpt, bx, bz = body
    r = yaw_rot(yaw)
    out = dpt / 2 - bz + gap + radius  # studs along the front (-Z) from the pivot to the ring's middle
    lx, lz = bx, -out
    c = (pos[0] + r[0][0] * lx + r[0][2] * lz, pos[2] + r[2][0] * lx + r[2][2] * lz)
    ax.add_patch(Circle(c, radius, fc="#ffe06655", ec="#e0b000", lw=2))
    h = radius * ICON_SHARE
    corners = [(-h, -h), (h, -h), (h, h), (-h, h)]
    pts = [(c[0] + r[0][0] * x + r[0][2] * z, c[1] + r[2][0] * x + r[2][2] * z) for x, z in corners]
    ax.add_patch(Polygon(pts, closed=True, fc="#ffffffcc", ec="#333", lw=1))
    print("  ring", [round(v, 1) for v in c], "radius", radius, "inner rim", round(math.hypot(*c) - radius, 1))
    return c

def spots():
    d = load("CleanACat_Area_TownRing")
    out = {}
    def walk(n):
        nm = n.get("name") or ""
        if n.get("className") == "Attachment":
            p = n["properties"]["CFrame"]["CFrame"]["position"]
            out[nm] = (-p[1], p[0] - 0.53, p[2])
        for c in n.get("children", []): walk(c)
    walk(d)
    return out

def spread(frm, turn, radius):
    b = math.atan2(frm[0], frm[2]) + math.radians(turn)
    return (math.sin(b) * radius, frm[1], math.cos(b) * radius)

def yaw_facing_centre(pos):
    # the prop's -Z faces the fountain: CFrame.lookAt(pos, centre); yaw for yaw_rot
    return math.atan2(pos[0], pos[2])

def render(layout, title, out, view, extra=None, front=False, back=False, free_pet=False):
    S = spots()
    stations, walkup, back_rings = dict(STATIONS), dict(WALKUP), dict(BACK_RINGS)
    if free_pet:
        stations["Gift"], walkup["Gift"], back_rings["Gift"] = FREE_PET_SIGN if free_pet == "sign" else FREE_PET
    fig, ax = plt.subplots(figsize=(11, 11))
    town = [b for b in place("CleanACat_Area_TownRing", (0, 0, 0), 0)]
    draw(ax, [b for b in town if max(b[2]) < 300], max_bottom=3.0)
    try:
        draw(ax, place("CleanACat_Area_TownWinter", (0, 0, 0), 0), max_bottom=3.0)
    except Exception as e:
        print("winter", e)
    # (issue 3598) the tan road round the fountain: the Rojo cylinders draw as squares, so draw it as a band

    ax.add_patch(Wedge((0, 0), ROAD_OUT, 0, 360, width=ROAD_OUT - ROAD_IN, fc="#d4bc96", ec="none", alpha=0.9))
    ax.add_patch(Circle((0, 0), ROAD_OUT, fc="none", ec="#7a5c2e", ls="--", lw=1.2))
    # walk corridors (20 wide) from each spa to the ring road
    for k in range(6):
        a = math.radians(60 * k)
        ux, uz = math.sin(a), math.cos(a); px, pz = uz, -ux
        pts = [(ux * r + px * s * 10, uz * r + pz * s * 10) for r, s in ((42, -1), (42, 1), (111, 1), (111, -1))]
        ax.add_patch(Polygon(pts, closed=True, fc="#ffcc0030", ec="#b08800", ls="--", lw=1))
    for st, asset in stations.items():
        pos = layout.get(st) or S["Spot_" + st]
        yaw = yaw_facing_centre(pos)
        draw(ax, place(asset, pos, yaw), max_bottom=8)
        if os.path.exists(os.path.join(RBX, asset + "Winter.model.json")):
            draw(ax, place(asset + "Winter", pos, yaw), max_bottom=8)
        if front and st in walkup:
            print(" ", st)
            if back and st in back_rings:
                front_ring(ax, pos, yaw, walkup[st], back_rings[st], BACK_GAP)
            else:
                front_ring(ax, pos, yaw, walkup[st])
            ax.text(pos[0], pos[2], st, ha="center", va="center", fontsize=8, weight="bold",
                    bbox=dict(fc="white", ec="none", alpha=0.8, pad=1))
        elif st in BODIES:
            w, dpt, ax_, az = BODIES[st]
            r = yaw_rot(yaw)
            c = (pos[0] + r[0][0] * ax_ + r[0][2] * az, pos[2] + r[2][0] * ax_ + r[2][2] * az)
            ax.add_patch(Circle(c, max(w, dpt) / 2 + RINGM, fc="none", ec="#d6336c", lw=1.6))
            ax.text(pos[0], pos[2] , st, ha="center", va="center", fontsize=9, weight="bold", color="#d6336c",
                    bbox=dict(fc="white", ec="#d6336c", alpha=0.85, pad=1.5))
        else:
            ax.text(pos[0], pos[2], st, ha="center", va="center", fontsize=7, bbox=dict(fc="white", ec="none", alpha=0.7, pad=1))
    x0, x1, z0, z1 = view
    ax.set_xlim(x0, x1); ax.set_ylim(z0, z1); ax.set_aspect("equal"); ax.set_title(title, fontsize=12)
    ax.set_xticks([]); ax.set_yticks([])
    fig.tight_layout(); fig.savefig(out, dpi=100); plt.close(fig)

if __name__ == "__main__":
    S = spots()
    cfg = json.loads(sys.argv[1])
    for c in cfg:
        lay = {st: spread(S["Spot_" + v[0]], v[1], v[2]) for st, v in c["spread"].items()}
        for st, p in lay.items(): print(c["title"], st, [round(x, 1) for x in p])
        render(lay, c["title"], c["out"], c["view"], front=c.get("front", False), back=c.get("back", False),
               free_pet=c.get("freePet", False))
