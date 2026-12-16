"""Bubble Square from above with the station props on their spots, from the Rojo model files (issue 3307).

    python3 -I town.py '[{"title":"After","out":"/tmp/after.png","view":[-80,15,-95,0],
                          "spread":{"Advent":["EventBooth",-14.5,57],"Feedback":["Stall",-15,54]}}]'

`spread` is TownPropRules' SPREAD or ASIDE: station -> [from, turn, radius]; stations not named stand on their own
Spot_. `view` is x0, x1, z0, z1 in studs from the fountain. The dashed boxes are the 20 stud spa walks carried on to
the ring road; the red circles are the walk-up rings (body plus RING_MARGIN). Winter layers and the winter town are
drawn. Parts whose bottom is over 3 studs up are left out (lights, lamp heads).
"""
import sys, math, json, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from topdown import *
from matplotlib.patches import Circle

STATIONS = {"Leaderboards": "CleanACat_Prop_LeaderboardsWide", "Stall": "CleanACat_Prop_TravelStall",
            "EventBooth": "CleanACat_Prop_EventBooth", "Codes": "CleanACat_Prop_CodeStall",
            "Board": "CleanACat_Prop_IdeasBoard", "Gift": "CleanACat_Prop_GroupStand",
            "Feedback": "CleanACat_Prop_FeedbackMailbox", "Advent": "CleanACat_Prop_AdventBoard"}
BODIES = {"Feedback": (5.8, 3.4, 0.1, 0.8), "Advent": (11.2, 4.1, 0, -1.05)}
RINGM = 3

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

def render(layout, title, out, view, extra=None):
    S = spots()
    fig, ax = plt.subplots(figsize=(11, 11))
    town = [b for b in place("CleanACat_Area_TownRing", (0, 0, 0), 0)]
    draw(ax, [b for b in town if max(b[2]) < 300], max_bottom=3.0)
    try:
        draw(ax, place("CleanACat_Area_TownWinter", (0, 0, 0), 0), max_bottom=3.0)
    except Exception as e:
        print("winter", e)
    # walk corridors (20 wide) from each spa to the ring road
    for k in range(6):
        a = math.radians(60 * k)
        ux, uz = math.sin(a), math.cos(a); px, pz = uz, -ux
        pts = [(ux * r + px * s * 10, uz * r + pz * s * 10) for r, s in ((42, -1), (42, 1), (111, 1), (111, -1))]
        ax.add_patch(Polygon(pts, closed=True, fc="#ffcc0030", ec="#b08800", ls="--", lw=1))
    for st, asset in STATIONS.items():
        pos = layout.get(st) or S["Spot_" + st]
        yaw = yaw_facing_centre(pos)
        draw(ax, place(asset, pos, yaw), max_bottom=8)
        if os.path.exists(os.path.join(RBX, asset + "Winter.model.json")):
            draw(ax, place(asset + "Winter", pos, yaw), max_bottom=8)
        if st in BODIES:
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
        render(lay, c["title"], c["out"], c["view"])
