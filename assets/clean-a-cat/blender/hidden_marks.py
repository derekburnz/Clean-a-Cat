"""The hidden mark decals (issue 3103, switch hiddenMarks): CleanACat_Decal_HiddenMark_<Heart|Star|Paw|Leaf>,
512 px, see-through, drawn on the cat's coat where the mud was.

    python hidden_marks.py <out folder> [--only Heart,Star]

Runs in Blender's Python (bpy). A mark is part of the cat's fur, not a sticker or a HUD icon, so it is drawn flat
(unlit emission, no bevel, no glint) and its edge is a soft row of fur tufts (a small wave along the outline), not a
hard line. Each mark is three flat layers seen straight down:

  rim     a cream halo just outside the shape, so the mark reads on the dark coats (Inky, Patches, Marble)
  fill    the mark's own colour, which carries it on the light coats (Cotton, Toffee, Lilac)
  shade   a darker edge band inside the fill's outline and a lighter patch up and left, so it looks painted into
          the fur, not cut from paper

  Heart  a bubblegum heart patch
  Star   a butter gold five point star with round tips (a star on the nose)
  Paw    a lilac paw print: one pad and four toes, each apart so the cream rim runs between them
  Leaf   a green leaf leaning up to the right with a darker midrib

Then the picture gets a thin outline in the fill's darkest tone (not the UI's ink), from its alpha, as hud_icons.py
does, so the edge holds on a cream or white coat where the rim disappears. Checked at 48 and 24 px on a white, a
cream, a grey and a near black coat swatch (tools sheet in the PR).
"""

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402  (first: it makes bmesh importable)
import bmesh  # noqa: E402
import numpy as np  # noqa: E402

SIZE = 512
VIEW = 2.9          # ortho scale: every mark is about 2.3 units across, so about 0.1 of the picture is margin
RIM = 16            # px at 512: the cream halo
LINE = 5            # px at 512: the thin dark edge outside the halo
TUFTS = 22          # fur tufts around a big shape's edge
TUFT = 0.03         # how far a tuft stands out, as a share of the radius

# Bubble Pastel tones (palette.py names in comments)
CREAM = "#FFF6EC"   # spa_cream
MARKS = {
    #        fill        shade (edge)  light       line
    "Heart": ("#F28DAE", "#D9668C", "#F9BCD0", "#9E3A62"),   # nose_bubblegum
    "Star": ("#F5C64A", "#D9A22E", "#FFE59A", "#8A5A14"),    # coat_star
    "Paw": ("#9479BE", "#7A5FA6", "#C9B8E8", "#45226B"),     # velvet_lilac, pastel_lilac
    "Leaf": ("#5FB85A", "#3E7F4E", "#9ED68F", "#24502F"),    # leaf_green, leaf_dark
}


def _lin(hex_):
    h = hex_.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


def _mat(hex_):
    name = "_Mark_" + hex_
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    nt = m.node_tree
    nt.nodes.clear()
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = _lin(hex_)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


def _flat(name, pts, z, hex_):
    """One flat polygon at height z (camera looks down -Z), a fan from its middle. Points go anticlockwise and are
    all seen from (0, 0)'s side of the shape's own centre."""
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    bm = bmesh.new()
    c = bm.verts.new((cx, cy, z))
    vs = [bm.verts.new((x, y, z)) for x, y in pts]
    for i in range(len(vs)):
        bm.faces.new((c, vs[i], vs[(i + 1) % len(vs)]))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    me.materials.append(_mat(hex_))
    bpy.context.scene.collection.objects.link(ob)
    return ob


def _tufted(pts, amount=TUFT, tufts=TUFTS):
    """The outline with a soft wave of fur tufts: each point pushed out from the shape's centre by a rounded bump,
    `tufts` bumps around the whole edge (by arc length, so they stay even on long and short sides)."""
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    seg = [math.dist(pts[i], pts[(i + 1) % len(pts)]) for i in range(len(pts))]
    total = sum(seg)
    out, run = [], 0.0
    for i, (x, y) in enumerate(pts):
        dx, dy = x - cx, y - cy
        r = math.hypot(dx, dy) or 1.0
        bump = abs(math.sin(math.pi * tufts * run / total)) ** 0.6 - 0.5
        k = 1 + amount * bump
        out.append((cx + dx * k, cy + dy * k))
        run += seg[i]
    return out


def _scaled(pts, k, dx=0.0, dy=0.0):
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    return [(cx + (x - cx) * k + dx, cy + (y - cy) * k + dy) for x, y in pts]


def _layers(name, pts, colours, tufted=True, light=(0.62, -0.08, 0.1)):
    """Fill, darker edge band and a light patch up and left for one shape; returns the objects."""
    fill, shade, lite, _ = colours
    edge = _tufted(pts) if tufted else pts
    k, dx, dy = light
    return [
        _flat(name + "_Edge", edge, 0.0, shade),
        _flat(name + "_Fill", _scaled(edge, 0.88), 0.01, fill),
        _flat(name + "_Light", _scaled(pts, k, dx, dy), 0.02, lite),
    ]


def _resample(pts, n):
    """`n` points evenly spaced along a closed outline."""
    seg = [math.dist(pts[i], pts[(i + 1) % len(pts)]) for i in range(len(pts))]
    total = sum(seg)
    out, i, run = [], 0, 0.0
    for k in range(n):
        want = total * k / n
        while run + seg[i] < want:
            run += seg[i]
            i += 1
        t = (want - run) / seg[i] if seg[i] else 0.0
        a, b = pts[i], pts[(i + 1) % len(pts)]
        out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


def heart(colours):
    pts = []
    for i in range(160):
        t = 2 * math.pi * i / 160
        pts.append((16 * math.sin(t) ** 3 / 15.0,
                    (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 15.0 + 0.1))
    pts.reverse()                           # anticlockwise
    pts = _resample(pts, 200)
    return _layers("Heart", pts, colours, light=(0.5, -0.32, 0.25))


def star(colours):
    """Five points with round tips: each tip a small arc, each dip a softer arc."""
    pts = []
    outer, inner = 1.18, 0.58
    for k in range(10):
        a = math.pi / 2 + math.pi * k / 5
        r = outer if k % 2 == 0 else inner
        pts.append((r * math.cos(a), r * math.sin(a) - 0.06))
    # round the corners: cut each corner with a short quadratic curve
    rounded = []
    n = len(pts)
    for i in range(n):
        p0, p1, p2 = pts[i - 1], pts[i], pts[(i + 1) % n]
        cut = 0.22 if i % 2 == 0 else 0.12
        a = (p1[0] + (p0[0] - p1[0]) * cut, p1[1] + (p0[1] - p1[1]) * cut)
        b = (p1[0] + (p2[0] - p1[0]) * cut, p1[1] + (p2[1] - p1[1]) * cut)
        for s in range(9):
            t = s / 8
            rounded.append(((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * p1[0] + t * t * b[0],
                            (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * p1[1] + t * t * b[1]))
    pts = _resample(rounded, 220)
    return _layers("Star", pts, colours, light=(0.42, -0.18, 0.18))


def _ellipse(cx, cy, rx, ry, n=64, turn=0.0):
    c, s = math.cos(turn), math.sin(turn)
    out = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x, y = rx * math.cos(t), ry * math.sin(t)
        out.append((cx + x * c - y * s, cy + x * s + y * c))
    return out


def paw(colours):
    """A paw print: a wide rounded pad (three lobes on its lower edge, as a real pad) and four toes in an arc."""
    objs = []
    pad = []
    for i in range(96):
        t = 2 * math.pi * i / 96
        x, y = 0.78 * math.cos(t), 0.6 * math.sin(t)
        if y < 0:                           # the three soft lobes along the pad's bottom
            y *= 1 - 0.1 * abs(math.sin(3 * math.pi * (x + 0.78) / 1.56))
        pad.append((x, y - 0.42))
    objs += _layers("PawPad", pad, colours, tufted=False, light=(0.5, -0.16, 0.12))
    for j, (dx, dy, turn) in enumerate(((-0.92, 0.3, 0.45), (-0.34, 0.8, 0.12), (0.34, 0.8, -0.12),
                                        (0.92, 0.3, -0.45))):
        toe = _ellipse(dx, dy, 0.27, 0.34, turn=turn)
        objs += _layers("PawToe%d" % j, toe, colours, tufted=False, light=(0.45, -0.07, 0.08))
    return objs


def leaf(colours):
    """A leaf leaning up to the right, widest near its base, with a stalk and a darker midrib."""
    lean = math.radians(40)
    c, s = math.cos(lean), math.sin(lean)

    def rot(x, y):
        return (x * c - y * s, x * s + y * c)

    pts = []
    for sy in (1, -1):
        for k in range(80):
            t = -1.0 + 2.0 * k / 79 if sy < 0 else 1.0 - 2.0 * k / 79
            w = 0.6 * (1.0 - t * t) ** 0.62 * (1.0 - 0.14 * t)
            pts.append(rot(t * 1.12, sy * w))
    pts = _resample(pts, 200)
    objs = _layers("Leaf", pts, colours, light=(0.5, -0.12, 0.14))
    fill, shade, _, _ = colours
    rib = [rot(x, y) for x, y in ((-1.42, -0.045), (0.8, -0.03), (0.8, 0.03), (-1.42, 0.045))]
    objs.append(_flat("Leaf_Rib", rib, 0.03, shade))
    return objs


BUILDERS = {"Heart": heart, "Star": star, "Paw": paw, "Leaf": leaf}


def _outline(path, colour_hex, width, alpha=1.0):
    """Paint a solid outline of `width` px behind the picture, from its alpha (as hud_icons._outline)."""
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    a = px[:, :, 3]
    grown = a.copy()
    for dy in range(-width, width + 1):
        for dx in range(-width, width + 1):
            if dx * dx + dy * dy <= width * width:
                grown = np.maximum(grown, np.roll(np.roll(a, dy, 0), dx, 1))
    colour = np.array(_lin(colour_hex)[:3], dtype=np.float32)
    out = np.empty_like(px)
    k = a[:, :, None]
    out[:, :, :3] = px[:, :, :3] * k + colour * (1 - k)
    out[:, :, 3] = np.maximum(a, grown * alpha)
    img.pixels.foreach_set(out.ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def _scene():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 16
    sc.cycles.use_denoising = False
    sc.render.resolution_x = sc.render.resolution_y = SIZE
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.filter_size = 1.2
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    cd = bpy.data.cameras.new("_MarkCam")
    cd.type = "ORTHO"
    cd.ortho_scale = VIEW
    cam = bpy.data.objects.new("_MarkCam", cd)
    cam.location = (0, 0, 5)
    sc.collection.objects.link(cam)
    sc.camera = cam


def render_mark(name, out):
    _scene()
    colours = MARKS[name]
    objs = BUILDERS[name](colours)
    os.makedirs(out, exist_ok=True)
    path = os.path.join(out, "CleanACat_Decal_HiddenMark_" + name + ".png")
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    _outline(path, CREAM, RIM, alpha=0.92)
    _outline(path, colours[3], LINE)
    tris = sum(len(ob.data.polygons) for ob in objs)
    for ob in objs:
        bpy.data.objects.remove(ob, do_unlink=True)
    return path, tris


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    out = argv[0]
    only = argv[argv.index("--only") + 1].split(",") if "--only" in argv else list(BUILDERS)
    for name in only:
        path, tris = render_mark(name, out)
        print("mark:", path, "tris", tris)


if __name__ == "__main__":
    main()
