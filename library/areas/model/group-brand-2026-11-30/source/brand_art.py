"""Creampuff Games group art raws: original chibi cats (the shared cat generator, plain coats), cream puffs and
yarn balls, see-through background. Not Clean a Cat scenes: no tubs, no foam, no spa."""
import math, os, sys
BL = "/home/claude/wt/assets/clean-a-cat/blender"
sys.path.insert(0, BL)
import bpy  # noqa
from mathutils import Vector, Euler  # noqa
import common, palette, store_art  # noqa
from common import Builder  # noqa
from store_art import cat_state, render, clear, _fresh  # noqa


def puff(mat, at, s=1.0, berry=True):
    """A cream puff: golden choux bun, a fat ring of cream, a smaller bun cap, a sugar dusting and a berry."""
    x, y, z = at
    b = Builder()
    b.sphere((x, y, z + 0.30 * s), 0.62 * s, "treat_tan", segments=28, rings=16, scale=(1, 1, 0.55))
    for i in range(10):                                        # piped cream: a ring of rosettes
        a = i * math.tau / 10
        b.sphere((x + 0.5 * s * math.cos(a), y + 0.5 * s * math.sin(a), z + 0.56 * s), 0.2 * s, "milk",
                 segments=16, rings=10)
    b.sphere((x, y, z + 0.6 * s), 0.5 * s, "milk", segments=24, rings=12, scale=(1, 1, 0.45))
    b.sphere((x, y, z + 0.78 * s), 0.5 * s, "treat_tan", segments=28, rings=16, scale=(1, 1, 0.6))
    b.sphere((x, y, z + 0.99 * s), 0.36 * s, "cream", segments=24, rings=12, scale=(1, 1, 0.35))
    if berry:
        b.sphere((x, y, z + 1.17 * s), 0.17 * s, "shirt_red", segments=16, rings=10, scale=(1, 1, 1.15))
        b.sphere((x, y, z + 1.36 * s), 0.05 * s, "leaf_green", segments=8, rings=5)
    return _fresh([common.shade_smooth(b.finalize("Puff", mat, bevel=0))])


def yarn(mat, at, r, swatch, turn=0.0):
    """A yarn ball: a ball wound with raised strands and a loose end on the floor."""
    x, y, z = at
    b = Builder()
    b.sphere((x, y, z + r), r, swatch, segments=24, rings=14)
    for k, (ax, ay) in enumerate(((0, 0), (60, 20), (-50, 35), (90, -30))):
        for j in range(3):
            rr = r * (1.0 - 0.0) + 0.012
            b.ring((x, y, z + r), rr - 0.03 * j * r, 0.025, 0.06 * r, swatch, segments=32, bevel=False,
                   rot=Euler((math.radians(ax + 18 * j), math.radians(ay + turn + 12 * j), 0)).to_matrix())
    b.cyl((x + r * 1.3, y - r * 0.4, z + 0.03), 0.035, r * 1.4, swatch, segments=8, bevel=False, rot=Euler((0, math.radians(90), math.radians(20))).to_matrix())
    return _fresh([common.shade_smooth(b.finalize("Yarn", mat, bevel=0))])


def banner_row(mat, out, res, names, lay, extras, el=6, lens=60, margin=1.0):
    objs = []
    for name, (x, y, k, rz, body) in zip(names, lay):
        objs += cat_state(name, mat, body, "plain", (x, y, 0), k, rot_z=rz)
    for kind, a in extras:
        objs += puff(mat, *a) if kind == "puff" else yarn(mat, *a)
    lo, hi = common.bounds(objs)
    focus = (Vector((lo.x - 0.2, lo.y, 0.0)), Vector((hi.x + 0.2, hi.y, hi.z + 0.05)))
    return render(objs, focus, out, res, az=0, el=el, margin=margin, lens=lens, samples=64)


XS = (-6.3, -4.55, -2.8, -1.1, 1.1, 2.8, 4.55, 6.3)
def lay(xs, turns, ks, bodies=None):
    return [(x, 0.35 if abs(x) < 2 else 0.0, k, t, (bodies or {}).get(i, "sit")) for i, (x, t, k) in enumerate(zip(xs, turns, ks))]
TURN = (28, 18, 10, 4, -4, -10, -18, -28)
KS = (1.0, 1.05, 1.0, 0.95, 0.95, 1.0, 1.05, 1.0)
ROW_A = ("Patches", "Muffin", "Smudge", "Cotton", "Tux", "Toffee", "Biscuit", "Peaches")
EXTRA_A = [("puff", ((0, -0.8, 0), 0.8)), ("yarn", ((-3.7, -1.0, 0), 0.36, "spa_bubblegum")),
           ("yarn", ((3.7, -1.0, 0), 0.36, "spa_sky"))]
ROW_B = ("Inky", "LilacCloud", "Misty", "Pumpkin", "Bluebell", "Marble", "Cosmo", "Domino")
EXTRA_B = [("puff", ((0, -0.8, 0), 0.8)), ("yarn", ((-3.7, -1.0, 0), 0.36, "pastel_lilac")),
           ("yarn", ((3.7, -1.0, 0), 0.36, "spa_mint"))]


def shot_banner(row, extra):
    def fn(mat, out, res):
        return banner_row(mat, out, res, row, lay(XS, TURN, KS), extra, el=7, lens=55)
    return fn


def shot_icon(name, extra=None, az=8, el=6, bust=0.42):
    def fn(mat, out, res):
        cat = cat_state(name, mat, "sit", "plain", (0, 0, 0), 1.0)
        objs = list(cat)
        if extra == "puff_head":
            lo, hi = common.bounds(cat)
            objs += puff(mat, (0.0, (lo.y + hi.y) / 2 + 0.05, hi.z - 0.42), 0.55)
        elif extra == "puff_hold":
            objs += puff(mat, (0.0, -0.95, 0.0), 0.62)
        elif extra == "yarn":
            objs += yarn(mat, (0.75, -0.85, 0), 0.38, "pastel_lilac")
        lo, hi = common.bounds(objs)
        h = hi.z - lo.z
        focus = (Vector((lo.x, lo.y, lo.z + bust * h)), Vector((hi.x, hi.y, hi.z)))
        return render(objs, focus, out, res, az=az, el=el, margin=1.1, lens=70, samples=64)
    return fn


SHOTS = {
    "banner-a": (shot_banner(ROW_A, EXTRA_A), (960, 200), (1920, 440)),
    "banner-b": (shot_banner(ROW_B, EXTRA_B), (960, 200), (1920, 440)),
    "icon-muffin-puff": (shot_icon("Muffin", "puff_head", bust=0.3), (400, 400), (1024, 1024)),
    "icon-cotton-puff": (shot_icon("Cotton", "puff_hold", az=-8, bust=0.0), (400, 400), (1024, 1024)),
    "icon-cosmo": (shot_icon("Cosmo", None, bust=0.3), (400, 400), (1024, 1024)),
    "icon-smudge": (shot_icon("Smudge", None, bust=0.3), (400, 400), (1024, 1024)),
}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    final = "--final" in args
    args = [a for a in args if a != "--final"]
    out_dir = args[0]
    only = args[1].split(",") if len(args) > 1 else list(SHOTS)
    os.makedirs(out_dir, exist_ok=True)
    common.reset_scene()
    mat = common.palette_material(os.path.join(BL, "..", "exports", palette.TEXTURE_NAME + ".png"))
    store_art.TUFTS = False
    for key in only:
        fn, draft, big = SHOTS[key]
        clear(mat)
        fn(mat, os.path.join(out_dir, f"raw-{key}.png"), big if final else draft)
        print("SHOT", key)
