import sys; sys.path.insert(0, ".")
import rbx_render as R
items = []
names = "Flurry Mitten Pom Tassel Frost Sleet Icicle Snowball".split()
for i, n in enumerate(names):
    items.append(R.item("CleanACat_Pet_" + n, at=(-10.5 + i * 3.0, 0, 0), yaw=20, scale=0.7))
items.append(R.item("CleanACat_Cat_Muffin", at=(13.5, 0, 0), yaw=20, scale=1.0))
items.append(R.item("CleanACat_Prop_CrateSnow", at=(17.5, 0, 0), yaw=20, scale=1.0))
items.append(R.box((3.5, -0.05, 0), (34, 0.1, 6), color=(0.92, 0.9, 0.86)))
R.render(items, sys.argv[1], width=2400, height=640, cam_from=(3.5, 8, -44), look_at=(3.5, 1.2, 0), lens=50, samples=32)
