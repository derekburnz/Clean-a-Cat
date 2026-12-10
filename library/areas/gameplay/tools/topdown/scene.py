import sys, math, json, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from topdown import *

PI = math.pi
def counter_piece(n):
    import re
    return bool(re.search(r"_Counter$|_Counter_Decor$|_Counter_Barrier$|_PickupMat$|_CounterPlace\d|_CounterMat\d", n))

PLOTS = {
    "small": dict(asset="CleanACat_Area_SpaPlot", room=(-18, 18, -16, 10), tub=(5, -2), builder=(-16, 3.5),
                  hotel=12, front=(-9.4, -0.6), stands={"Jo": (-10.8, 5.9), "Lou": (-3.6, 5.9), "Sam": (3.6, 5.9)}),
    "big": dict(asset="CleanACat_Area_SpaPlotBig", room=(-24, 24, -16, 16), tub=(5, 1), builder=(-22.5, 5),
                hotel=12, front=(-9.4, -0.6), stands={"Jo": (-16, 11.8), "Lou": (-7, 11.8), "Sam": (2, 11.8)}),
    "inside": dict(asset="CleanACat_Area_SpaPlotInside", room=(-24, 24, -16, 32), tub=(5, 17), builder=(-22.5, 21),
                   hotel=12, front=(-9.4, -0.6), stands={"Jo": (-16, 27.8), "Lou": (-7, 27.8), "Sam": (2, 27.8)},
                   extras=[("CleanACat_Build_GroomingRoom", (21.2, 0.5, 22.5), PI / 2, "Grooming"),
                           ("CleanACat_Build_TowelRack", (-24, 0.5, 16.9), -PI / 2, "Towels")]),
}

def render(key, stands, title, out, route=None):
    P = PLOTS[key]
    fig, ax = plt.subplots(figsize=(9, 9 * (P["room"][3] - P["room"][2] + 12) / (P["room"][1] - P["room"][0] + 12)))
    wall = key == "inside"
    skip = (lambda n: counter_piece(n)) if wall else (lambda n: False)
    draw(ax, place(P["asset"], (0, 0, 0), 0, skip), max_bottom=6)
    if wall:
        draw(ax, place("CleanACat_Area_SpaCounterWall", (0, 0, 0), 0), max_bottom=6)
    tx, tz = P["tub"]
    draw(ax, place("CleanACat_Station_Tub", (tx, 0.5, tz), 0))
    ax.text(tx, tz, "Your tub", ha="center", va="center", fontsize=8, weight="bold",
            bbox=dict(fc="white", ec="none", alpha=0.75, pad=1))
    for extra in P.get("extras", []):
        m, pos, yaw, label = extra
        draw(ax, place(m, pos, yaw))
        ax.text(pos[0], pos[2], label, ha="center", va="center", fontsize=7, bbox=dict(fc="white", ec="none", alpha=0.7, pad=1))
    bx, bz = P["builder"]
    draw(ax, place("CleanACat_NPC_Builder", (bx, 0.5, bz + 4.5), -PI / 2))
    for who, (x, z) in stands.items():
        draw(ax, place(f"CleanACat_Station_WashStand{who}", (x, 0.5, z), 0))
        # the helper beside the stand (WorkerService STAFF_OFFSET)
        ox, oz = -2.6, 0.4
        draw(ax, place(f"CleanACat_NPC_Staff_{who}", (x + ox, 0.5, z + oz), math.radians(-70)))
        ax.text(x, z, f"{who}'s tub", ha="center", va="center", fontsize=8, weight="bold", color="#0b5d4a",
                bbox=dict(fc="white", ec="#0b5d4a", alpha=0.8, pad=1))
    x0, x1, z0, z1 = P["room"]
    # clear door paths (the spec's boxes)
    hx = P["hotel"]
    ax.add_patch(Rectangle((hx - 4.1, z1 - 5), 8.2, 5, fc="#ffcc0040", ec="#b08800", ls="--", lw=1))
    ax.text(hx, z1 - 2.5, "Cat Hotel door path", ha="center", va="center", fontsize=7, color="#6b5200")
    fx0, fx1 = P["front"]
    ax.add_patch(Rectangle((fx0 - 0.5, z0), fx1 - fx0 + 1, 5, fc="#ffcc0040", ec="#b08800", ls="--", lw=1))
    ax.text((fx0 + fx1) / 2, z0 + 2.5, "Front door path", ha="center", va="center", fontsize=7, color="#6b5200")
    if route:
        for pts in route:
            xs = [p[0] for p in pts]; zs = [p[1] for p in pts]
            ax.plot(xs, zs, color="#d6336c", lw=1.4, ls="-", marker="o", ms=2.5)
    ax.set_xlim(x1 + 6, x0 - 6)  # seen from above: +Z up, so +X runs left
    ax.set_ylim(z0 - 6, z1 + 6)
    ax.set_aspect("equal")
    ax.set_title(title, fontsize=11)
    ax.text(0, z0 - 4.5, "street side (front)", ha="center", fontsize=8, color="#555")
    ax.text(0, z1 + 4, "back wall", ha="center", fontsize=8, color="#555")
    ax.set_xticks([]); ax.set_yticks([])
    fig.tight_layout()
    fig.savefig(out, dpi=110)
    plt.close(fig)

if __name__ == "__main__":
    cfg = json.loads(sys.argv[1])
    for key, spec in cfg.items():
        render(key, {k: tuple(v) for k, v in spec["stands"].items()}, spec["title"], spec["out"],
               [[tuple(p) for p in r] for r in spec.get("route", [])])
