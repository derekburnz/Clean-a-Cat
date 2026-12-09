"""Four Part-model shots of the hotel wing with a customer for scale (issue 2461): hall, lock, build, signs.

    cd assets/clean-a-cat/blender && python ../../../library/areas/model/tools/wing_shots.py <hall|lock|build|signs> out.png
"""
import sys, os
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "..", "assets", "clean-a-cat", "blender")
sys.path.insert(0, B)
import rbx_render as R
out = sys.argv[-1]
which = sys.argv[-2]

def wing(skip_build=True, roofless=True):
    ps = []
    for p in R.placed("CleanACat_Area_HotelWing"):
        if skip_build and "Build_Decor" in p["path"] + p.get("name", ""):
            continue
        if roofless and p["m"][1, 3] > 11.5:
            continue
        ps.append(p)
    return ps

def guest(at, yaw=180):
    return R.placed("CleanACat_NPC_Customer_Bea", at=at, yaw=yaw)

shots = {
  "hall": dict(items=lambda: [wing(), guest((-6.0, 0.08, 6.6), 200)], cam_from=(-1.0, 7.5, 1.2), look_at=(-12, 3.0, 9.5), lens=18),
  "lock": dict(items=lambda: [wing(), guest((-12.0, 0.08, 6.4), 200)], cam_from=(-14.0, 2.4, 3.2), look_at=(-15, 1.6, 7.6), lens=30),
  "build": dict(items=lambda: [wing(skip_build=False), guest((-18.0, 0.08, 6.2), 200)], cam_from=(-19.5, 3.6, 3.4), look_at=(-21.5, 1.0, 9.5), lens=26),
  "signs": dict(items=lambda: [wing(), guest((-10.6, 0.08, 6.6), 160)], cam_from=(-4.5, 4.2, 2.6), look_at=(-8.0, 5.6, 8.2), lens=28),
}
s = shots[which]
R.render(s["items"](), out, width=900, height=600, cam_from=s["cam_from"], look_at=s["look_at"], lens=s["lens"], samples=16)
