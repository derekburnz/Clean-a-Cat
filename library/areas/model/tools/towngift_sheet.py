"""Town gift (issue 2561) as Roblox gets it, beside a customer for scale, from four sides and from afar.
Run from assets/clean-a-cat/blender with the bpy venv: python ../../../library/areas/model/tools/towngift_sheet.py <out dir>"""
import os
import sys

sys.path.insert(0, os.getcwd())
import rbx_render as R  # noqa: E402

out = sys.argv[1]
G = "CleanACat_Prop_TownGift"
near = [R.item("CleanACat_NPC_Customer_Bea", at=(-3.2, 0, 0)), R.item(G, at=(0, 0, 0)),
        R.item(G, at=(3.2, 0, 0), yaw=45), R.item(G, at=(6.4, 0, 0), yaw=180), R.box((1.6, -0.05, 0), (30, 0.1, 14))]
R.render(near, os.path.join(out, "towngift-2561-near.png"), width=1600, height=700, cam_from=(1.6, 6, -16),
         look_at=(1.6, 2.2, 0), samples=32)
far = [R.item(G, at=(0, 0, 0), yaw=20), R.item("CleanACat_NPC_Customer_Juno", at=(-4, 0, 6)),
       R.box((0, -0.05, 0), (80, 0.1, 80), color=(0.92, 0.93, 0.95))]
R.render(far, os.path.join(out, "towngift-2561-far.png"), width=1200, height=700, cam_from=(6, 14, -40),
         look_at=(0, 1.2, 0), samples=32)
top = [R.item(G, at=(0, 0, 0))]
R.render(top, os.path.join(out, "towngift-2561-top.png"), width=700, height=700, cam_from=(0.01, 14, -0.01),
         look_at=(0, 0, 0), ortho=4, samples=24)
