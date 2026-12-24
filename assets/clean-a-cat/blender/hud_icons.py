"""Five of the six HUD button pictures (#185), thirteen small screen pictures (#251, #259) and five tiny ones (#255):
CleanACat_Icon_Hud_<Name>, 512 px, see-through, with a thick ink outline.

    python hud_icons.py <out folder> [--only Index,Tools]

Runs in Blender's Python (bpy). The blend the owner picked "for now" (2026-11-24): our look mixed with his
library's HUD icons. Each picture is one bold object you can name at 48 px (ours), built fat with rounded
edges, soft light and a slight three-quarter tilt (his library's; the camera, the two lights and the outline pass are
ported from its icons.py), in Bubble Pastel colours with the UI's ink outline.

  Index     the Cat Index: a purple book with a cream cat's face on the cover and a pink bookmark
  Settings  a blue grey gear with a cream middle
  Tools     a pink toolbox thrown open, a scrub brush standing in it and a soap bottle beside it (the owner asked
            for a toolbox in place of the scrub brush, whose soap bubbles "makes no sense"; shut, it could pass for a
            lunchbox)
  Helper    a member of the human staff: head and shoulders in the spa uniform, the first look in staff.py
  Build     a blue hammer with a wooden handle (no paw on it: the owner, 2026-11-24, "the toolbox and hammer paw is
            not needed")

Ten small pictures in the same style follow them (#251), for names the UI otherwise draws as a system emoji: Camera,
Paw, Heart, Gift, Music, Speaker, Shake, Sparkle, Dice and Check. They are used in rows and badges, smaller than the
buttons, so each is one plain shape. Three more joined them (#259), the last names that drew an emoji: Pointer (the
tutorial's arrow), Star (a star earned for a wash) and Station (a bath, for the recap card's bonus row).

Six more in the button pictures' build joined them for milestone 1 (#527): Quests (a lilac clipboard with a green
tick), Shop (a little shopfront under a pink and white awning), Pets (a lilac cat's head in a pink collar with a gold
bell), Crate (the pet crate of crates.py, simplified: slats, a lilac lid with cat ears, a gold paw latch), Bow (a pink
bow) and Helpers (Jo of the real staff, spa_staff.py, in the headband and the bib apron; the Helpers button used the
older Helper picture, which has neither). Each was checked at 36 px.

Drop (#2494) is the Drop pill's picture: a butter arrow pointing down onto a sky-blue pad. Checked at 28 px.

Three for the build menu's tabs (#1716): TabBuildings (a little house with a pointed pink roof), TabDecor (a potted
pink flower) and TabUpgrades (a fat green up arrow with a gold star). Each was checked at 32 px.

TabUpgrades was redrawn for the Upgrade button (#2718: "make upgrade icon look much better"): two arrows in two
greens with a fat gold star. Friends (#2718) is the friend bonus circle: two cats' heads and a red heart. Checked at
30 and 24 px in a dark circle.

Six for the quest rows (#1718), each showing what the quest asks: QuestWash (a cat in a bath), QuestBow (a cat with
a bow), QuestMuddy (a cat with grey blue smudges and a sponge), QuestStars (three stars), QuestEarly (a cat and a clock with time left) and
QuestSpecial (a cat in a crown). Each was checked at 24 px.

Bell (#2052) is Winter Bells' currency: a gold bell with a red bow and holly, for the HUD counter and the prices.
GachaGlobe (#2242) is the Winter Bells snow globe, for the Gacha window's roll cards and the Christmas Pass: a blue
globe on a wide red stand, a tiny snowy spa and a tree inside. Checked at 48 and 24 px.

CatPassTicket (#2565) is the CatPass top bar button, in place of the paw: a mint ticket with cat ears, a gold star
and a bubblegum stub. Checked at 48 and 28 px.

Finish (#2464) is Finish now, on the CatPass credits and a build's pill: a little house under a scaffold with a gold
fast-forward badge. Checked at 48 and 28 px.

HelpersTeam (#1110) is the Helpers button: two staff heads side by side, so it is never one helper. The apron (#929)
and the other #1110 options were removed on 2026-11-28.

Five tiny pictures came before those (#255), for the queue window: Crown (a VIP), Lock (a need whose station is not built) and
the three needs Mud, Tangles and Wet. A need draws at about 18 to 21 px on a phone, inside a round white chip, and the
lock badge at about 13 to 16 px. So each is one flat shape seen almost straight on (TINY_VIEW), in one colour that
stands off white, with at most one mark on it, and its outline is nearly twice as thick (TINY_OUTLINE), which leaves
about one pixel of ink at 20 px. Check them at 18 px in the chip, not on a big tile.

Four for the wash step list joined them (2026-11-29), where the steps drew emoji: Sponge and Brush in the button
pictures' build, Smell (lilac bubbles) and Claws (a paw with claw tips) in the tiny build, as they are also needs.

Four for the spa supplies followed (#1654, 2026-12-04), which drew emoji: SupplyShampoo (a squat mint tub with three
bubbles on its label), SupplySoap (a blue bar with a gold lightning bolt), SupplyRibbon (a spool of gold ribbon with
a V-cut tail) and SupplyBomb (a lilac bath ball with a cat's head on it, in suds). Button build, each in its own
colour so a child who cannot read tells them apart. Checked at 28 px.

There is no coin here on purpose. The owner picked his library's own coin picture for the HUD (2026-11-24: "use
library coin ... the other new coin doesn't look as good", the paw on it was done badly), then asked for it to be
re-outlined to match. hud_coin.py does that from the library's CatCafe_Icon_Coins.png; a rebuild here must not bring a
rendered coin back.

Nothing here is a game model and nothing is uploaded: the ui-designer decides what goes into the game.
"""

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import common  # noqa: E402
import palette  # noqa: E402
import staff  # noqa: E402
from common import Builder  # noqa: E402

SIZE, PAD = 512, 0.07
INK = (0x45 / 255, 0x22 / 255, 0x6B / 255)     # the UI's ink, #45226B
OUTLINE = 13                                   # px at 512: thick, so the shape holds at 48 px
SOFT = (0.1, 3)                                # bevel width and segments: rounder edges than a game model's
X = (math.radians(90), "X")                    # stands a flat shape up so it faces the camera (-Y)


def _lean(deg):
    """A flat shape stood up and turned by `deg` in the picture's own plane."""
    return Matrix.Rotation(math.radians(90), 3, "X") @ Matrix.Rotation(math.radians(deg), 3, "Z")


def _ink_mat():
    """The outline's own colour as a flat, unlit material, for a detail drawn in ink (the book cat's eyes)."""
    m = bpy.data.materials.get("_HudInk")
    if m:
        return m
    m = bpy.data.materials.new("_HudInk")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*[palette.srgb_to_linear(c) for c in INK], 1.0)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


def _fin(b, name, mat, tilt=0.0, ink=None):
    """One soft-edged mesh, leaned `tilt` degrees to the right (a tool held at an angle). `ink` is a second
    Builder holding what is drawn flat in the outline's colour."""
    old = common.BEVEL_SEGMENTS
    common.BEVEL_SEGMENTS = SOFT[1]
    try:
        objs = [b.finalize("CleanACat_IconArt_Hud_" + name, mat, bevel=SOFT[0])]
    finally:
        common.BEVEL_SEGMENTS = old
    if ink is not None:
        objs.append(ink.finalize("CleanACat_IconArt_Hud_" + name + "_Ink", _ink_mat(), bevel=0))
    for ob in objs:
        ob.rotation_euler = (0, math.radians(tilt), 0)
    bpy.context.view_layer.update()
    return objs


def _paw(b, x, y, z, r, swatch, rot=None, depth=0.05):
    """A paw print lying flat at (x, y, z), toes toward +Y: one pad and three toes. `rot` turns it to face out."""
    m = rot or Matrix.Identity(3)
    for dx, dy, k, sc in ((0, -0.42, 1.0, (1.2, 0.9, 1)), (-0.95, 0.5, 0.46, (1, 1, 1)), (0, 0.98, 0.46, (1, 1, 1)),
                          (0.95, 0.5, 0.46, (1, 1, 1))):
        c = Vector((x, y, z)) + m @ Vector((dx * r, dy * r, 0))
        b.cyl(tuple(c), r * k, depth, swatch, segments=14, bevel=False, rot=rot, scale=sc)


def _twinkle(b, x, y, z, r):
    """The white four-point twinkle from the library's coin picture: the set's shared highlight."""
    b.star((x, y, z), r, r * 0.3, 0.07, "foam", points=4, rot=X)


def index(mat):
    """The Cat Index: a closed book standing up, a cat's face on the cover so it is a cat collection and not just
    a book. The eyes are drawn flat in the outline's ink."""
    b, k = Builder(), Builder()
    w, h, d = 1.9, 2.4, 0.6
    b.box((0.1, 0.02, h / 2), (w - 0.14, d - 0.18, h - 0.2), "spa_cream")               # the pages
    b.box((0, d / 2 - 0.05, h / 2), (w, 0.1, h), "velvet_lilac")                        # the back cover
    b.box((0, -d / 2 + 0.05, h / 2), (w, 0.1, h), "velvet_lilac")                       # the front cover
    b.box((-w / 2 + 0.05, 0, h / 2), (0.26, d + 0.06, h + 0.04), "coat_lilac")          # the spine
    fy = -d / 2 - 0.02
    cx, cz = 0.18, 1.1
    b.cyl((cx, fy, cz), 0.64, 0.08, "spa_cream", segments=20, rot=X, scale=(1.0, 0.86, 1.0))   # the face
    for sx in (-1, 1):                                                                   # the ears
        b.prism((cx + sx * 0.38, fy + 0.01, cz + 0.44), [(-0.27, -0.12), (0.27, -0.12), (sx * 0.1, 0.46)], 0.08,
                "spa_cream", rot=X)
        b.prism((cx + sx * 0.37, fy - 0.02, cz + 0.47), [(-0.12, -0.06), (0.12, -0.06), (sx * 0.05, 0.22)], 0.04,
                "nose_bubblegum", rot=X)
        k.box((cx + sx * 0.26, fy - 0.05, cz + 0.05), (0.18, 0.04, 0.3), "coat_inky", bevel=False)   # the eyes
    b.box((cx, fy - 0.05, cz - 0.2), (0.17, 0.04, 0.11), "nose_bubblegum")               # the nose
    b.box((0.5, 0.08, -0.14), (0.26, 0.05, 0.5), "bow_pink")                             # the bookmark
    _twinkle(b, 0.82, fy - 0.02, 2.26, 0.34)
    return _fin(b, "Index", mat, ink=k)


def settings(mat):
    """A gear: eight square teeth, a darker hub and a cream middle."""
    b = Builder()
    b.cyl((0, 0, 0), 0.84, 0.44, "fur_blue", segments=24, rot=X)
    for i in range(8):
        a = math.radians(45 * i)
        b.box((0.94 * math.sin(a), 0, 0.94 * math.cos(a)), (0.46, 0.38, 0.44), "fur_blue", rot=(a, "Y"))
    b.cyl((0, -0.05, 0), 0.45, 0.44, "fur_slate", segments=20, rot=X)
    b.cyl((0, -0.09, 0), 0.22, 0.44, "spa_cream", segments=16, rot=X)
    return _fin(b, "Settings", mat)


def tools(mat):
    """The wash tools: a fat pink toolbox with its lid thrown open, a scrub brush standing in it with its white
    bristles to the front and a soap bottle with a pump beside it, and a gold latch. No paw on the front: the owner
    asked for it to go (2026-11-24, "the toolbox and hammer paw is not needed"). (The first draft was
    a scrub brush with soap bubbles; the owner: "the bubbles on the back of brush makes no sense ... a toolbox would
    be better". Shut, the toolbox could pass for a lunchbox at 48 px (Review-QA, #234), so #242 opened it. On a phone
    the button is about 36 pt, where a brush lying inside the box blurred into it, so #247 stood the brush up to
    break the outline, and made the carry handle tall so it still shows above the lid: that handle is what says
    "toolbox".) Nothing may poke through the lid: it opens 44 degrees, and the tools stand in front of its edge."""
    b = Builder()
    w, d = 2.4, 1.4
    b.box((0, 0, 0.62), (w, d, 1.24), "spa_bubblegum")                                   # the box
    up = Matrix.Rotation(math.radians(-44), 3, "X")                                      # the lid, hinged at the back
    hinge = Vector((0, d / 2 + 0.07, 1.26))

    def lid(c, size, swatch):
        b.box(tuple(hinge + up @ (Vector(c) - hinge)), size, swatch, rot=up)

    lid((0, 0, 1.54), (w + 0.14, d + 0.14, 0.56), "nose_bubblegum")
    for sx in (-1, 1):                                                                   # the carry handle: tall
        lid((sx * 0.66, -0.3, 2.1), (0.26, 0.32, 0.64), "spa_cream")                     # and near the lid's front, so
    lid((0, -0.3, 2.5), (1.8, 0.38, 0.28), "spa_cream")                                  # it shows above the open lid
    b.box((0, -d / 2 - 0.1, 0.9), (0.5, 0.14, 0.5), "gold_mid")                          # the latch
    lean = Matrix.Rotation(math.radians(-20), 3, "Y") @ Matrix.Rotation(math.radians(12), 3, "X")
    foot = Vector((-0.72, -0.45, 0.9))                                                    # a scrub brush standing at

    def brush(c, size, swatch):                                                          # the left end, leaning out
        b.box(tuple(foot + lean @ Vector(c)), size, swatch, rot=lean)

    brush((0, 0, 0.7), (0.3, 0.26, 1.4), "spa_sky")                                      # its handle,
    brush((0, 0, 1.8), (0.86, 0.34, 1.0), "spa_sky")                                     # its back
    brush((0, -0.22, 1.8), (0.72, 0.2, 0.84), "foam")                                    # and its bristles
    b.cyl((0.6, -0.42, 1.65), 0.28, 0.9, "spa_mint", segments=14)                        # a soap bottle and its pump
    b.cyl((0.6, -0.52, 2.22), 0.12, 0.26, "spa_cream", segments=12)
    b.box((0.52, -0.6, 2.4), (0.42, 0.2, 0.14), "spa_cream")
    return _fin(b, "Tools", mat)


def build(mat):
    """Build mode: a fat hammer with a wooden handle, a flat face one side and a claw the other. Plain: the owner
    asked for the white paw on its head to go (2026-11-24)."""
    b = Builder()
    b.box((0, 0, 0.8), (0.6, 0.6, 1.6), "caramel_wood")                                  # the handle
    b.box((0, 0, 2.1), (1.5, 0.9, 1.0), "bow_sky")                                       # the head
    b.box((-0.95, 0, 2.1), (0.38, 1.06, 1.2), "bow_sky")                                 # its flat face
    b.prism((1.05, 0, 2.1), [(-0.3, 0.5), (-0.3, -0.5), (0.42, -0.42), (0.42, -0.1)], 0.84, "bow_sky",
            rot=X)                                                                       # the claw
    return _fin(b, "Build", mat, tilt=22)


def helper(mat):
    """The helper: a person on the spa's staff. The owner, 2026-11-24: "helpers are likely going to be staff like
    humans", then a split: human staff do the washing and the kitten stays as the mascot. A chunky head and shoulders
    of the first staff look in staff.py, in the same uniform as the staff portraits (mint smock, cream collar, paw
    name badge, no hat). The kitten head this button had before is in git history (#211)."""
    _, skin, hair, _, blush = staff.LOOKS[0]
    b, k = Builder(), Builder()
    b.box((0, 0, 0.5), (2.2, 1.2, 0.68), staff.SMOCK)                                    # the smock's shoulders
    b.box((0, 0, 0.86), (1.8, 1.3, 0.12), staff.TRIM)                                    # its collar and two points
    for sx in (-1, 1):
        b.prism((sx * 0.3, -0.62, 0.6), [(-0.28, 0.2), (0.0, -0.22), (0.28, 0.2)], 0.08, staff.TRIM, rot=X)
    b.box((0.76, -0.61, 0.47), (0.48, 0.06, 0.36), staff.TRIM)                           # the name badge
    _paw(b, 0.76, -0.65, 0.46, 0.11, staff.BADGE_PAW, rot=Matrix.Rotation(math.radians(90), 3, "X"), depth=0.04)
    b.box((0, 0, 1.62), (1.5, 1.4, 1.5), skin)                                           # the head
    b.box((0, 0, 2.36), (1.7, 1.6, 0.42), hair)                                          # hair: top, swept fringe,
    b.prism((0, -0.79, 2.12), [(-0.9, 0.22), (-0.9, -0.3), (0.9, -0.02), (0.9, 0.22)], 0.14, hair, rot=X)
    for sx in (-1, 1):                                                                   # a lock each side, sides,
        b.box((sx * 0.72, -0.7, 1.5), (0.3, 0.24, 1.1), hair)
        b.box((sx * 0.8, 0.08, 1.58), (0.14, 1.46, 1.26), hair)
    b.box((0, 0.78, 1.6), (1.7, 0.14, 1.3), hair)                                        # back
    b.sphere((0, 0.4, 2.62), 0.44, hair, segments=10, rings=6)                           # and a bun
    fy = -0.72
    for sx in (-1, 1):
        k.box((sx * 0.3, fy, 1.6), (0.19, 0.04, 0.34), "coat_inky", bevel=False)         # the eyes
        b.box((sx * 0.3 + 0.04, fy - 0.03, 1.7), (0.07, 0.04, 0.09), "foam", bevel=False)
        k.box((sx * 0.21, fy, 1.24), (0.09, 0.04, 0.09), "coat_inky", bevel=False)       # the smile's corners
    k.box((0, fy, 1.15), (0.42, 0.04, 0.09), "coat_inky", bevel=False)                   # the smile
    return _fin(b, "Helper", mat, ink=k)


# --- the small pictures (#251): row and badge icons, used smaller than the buttons, so each is one plain shape ---

def camera(mat):
    """Photo: a sky blue camera, a cream lens ring round a dark lens, a pink shutter button."""
    b, k = Builder(), Builder()
    b.box((0, 0, 0.75), (2.4, 1.0, 1.5), "spa_sky")                                      # the body
    b.box((-0.5, 0, 1.64), (0.9, 0.8, 0.32), "spa_sky")                                  # the viewfinder hump
    b.box((0.72, 0, 1.6), (0.46, 0.5, 0.24), "nose_bubblegum")                           # the shutter button
    b.cyl((0.12, -0.56, 0.72), 0.64, 0.3, "spa_cream", segments=24, rot=X)               # the lens ring
    k.cyl((0.12, -0.72, 0.72), 0.42, 0.04, "coat_inky", segments=24, bevel=False, rot=X)  # the lens
    b.cyl((0.28, -0.75, 0.88), 0.13, 0.04, "foam", segments=12, bevel=False, rot=X)      # its glint
    b.box((-0.82, -0.52, 1.14), (0.42, 0.08, 0.26), "gold_light")                        # the flash
    return _fin(b, "Camera", mat, ink=k)


def paw(mat):
    """A cat's paw print: a wide pad and four toes in an arc, each apart from the pad so the outline runs between
    them (toes that touch the pad make one blob with round ears), in the spa's deep pink."""
    b = Builder()
    b.cyl((0, 0, -0.5), 0.72, 0.5, "nose_bubblegum", segments=24, rot=X, scale=(1.3, 1, 0.82))
    for dx, dz in ((-1.02, 0.12), (-0.38, 0.74), (0.38, 0.74), (1.02, 0.12)):
        b.cyl((dx, 0, dz), 0.31, 0.5, "nose_bubblegum", segments=20, rot=X, scale=(0.9, 1, 1.15))
    return _fin(b, "Paw", mat)


def heart(mat):
    """A fat pink heart with one white glint."""
    b = Builder()
    b.prism((0, 0, 0), _heart_pts(), 0.6, "nose_bubblegum", bevel=True, rot=X)
    b.cyl((-0.52, -0.31, 0.42), 0.17, 0.04, "foam", segments=12, bevel=False, rot=X, scale=(1.5, 1, 1))
    return _fin(b, "Heart", mat)


def gift(mat):
    """A reward: a mint box with a lid, a pink ribbon both ways and a bow on top."""
    b = Builder()
    b.box((0, 0, 0.72), (1.9, 1.9, 1.44), "spa_mint")                                    # the box
    b.box((0, 0, 1.6), (2.1, 2.1, 0.4), "spa_mint")                                      # the lid
    b.box((0, 0, 0.92), (0.46, 2.14, 1.84), "nose_bubblegum")                            # the ribbon, front to back
    b.box((0, 0, 0.92), (2.14, 0.46, 1.86), "nose_bubblegum")                            # and side to side
    for sx in (-1, 1):                                                                   # the bow
        b.sphere((sx * 0.46, 0, 2.12), 0.44, "nose_bubblegum", segments=12, rings=8, scale=(1, 0.7, 0.72),
                 rot=(math.radians(sx * -18), "Y"))
    b.box((0, 0, 2.06), (0.34, 0.5, 0.36), "nose_bubblegum")
    return _fin(b, "Gift", mat)


def music(mat):
    """Music: two joined notes in purple."""
    b = Builder()
    for x, z in ((-0.7, 0.4), (0.7, 0.75)):
        b.sphere((x, 0, z), 0.46, "velvet_lilac", segments=14, rings=8, scale=(1.15, 0.7, 0.85),
                 rot=(math.radians(-20), "Y"))                                           # a note's head
        b.box((x + 0.36, 0, z + 0.98), (0.22, 0.3, 1.96), "velvet_lilac")                # and its stem
    b.prism((0.36, 0, 2.5), [(-0.82, -0.42), (0.82, -0.07), (0.82, 0.42), (-0.82, 0.07)], 0.3, "velvet_lilac",
            bevel=True, rot=X)                                                           # the beam
    return _fin(b, "Music", mat)


def speaker(mat):
    """Sound effects: a speaker and two sound waves, each wave three straight pieces. In the bath water's blue: the
    pale sky blue of the camera faded on mint and on the world's green at 36 px, and so did thinner waves (#253)."""
    b = Builder()
    b.prism((-0.75, 0, 0), [(-0.9, -0.36), (-0.35, -0.36), (0.4, -1.0), (0.4, 1.0), (-0.35, 0.36), (-0.9, 0.36)],
            0.6, "water", bevel=True, rot=X)
    for radius, span, long in ((0.74, 34, 0.52), (1.36, 30, 0.8)):
        for a in (-span, 0, span):
            t = math.radians(a)
            b.box((-0.35 + radius * math.cos(t), 0, radius * math.sin(t)), (0.34, 0.34, long), "water",
                  rot=(-t, "Y"))
    return _fin(b, "Speaker", mat)


def shake(mat):
    """Screen shake: a purple phone leaning over, with two motion marks each side."""
    b = Builder()
    b.box((0, 0, 1.1), (1.25, 0.34, 2.2), "velvet_lilac")                                # the phone
    b.box((0, -0.16, 1.2), (0.98, 0.08, 1.56), "spa_cream")                              # its screen
    b.cyl((0, -0.18, 0.2), 0.11, 0.06, "spa_cream", segments=12, bevel=False, rot=X)     # its button
    for sx in (-1, 1):
        b.box((sx * 1.0, 0, 1.1), (0.2, 0.3, 1.0), "pastel_lilac", rot=(math.radians(sx * -10), "Y"))
        b.box((sx * 1.38, 0, 1.1), (0.2, 0.3, 0.56), "pastel_lilac", rot=(math.radians(sx * -10), "Y"))
    return _fin(b, "Shake", mat, tilt=14)


def sparkle(mat):
    """Effects: one big gold four-point star and two small ones."""
    b = Builder()
    b.star((-0.1, 0, 0), 1.3, 0.44, 0.5, "fur_golden", points=4, rot=X)
    b.star((1.02, 0, 0.98), 0.56, 0.2, 0.4, "fur_golden", points=4, rot=X)
    b.star((-1.0, 0, -0.95), 0.4, 0.15, 0.4, "fur_golden", points=4, rot=X)
    return _fin(b, "Sparkle", mat)


def dice(mat):
    """Chance: a cream die showing one, two and three, the pips flat in the outline's ink."""
    b, k = Builder(), Builder()
    s = 1.8
    b.box((0, 0, s / 2), (s, s, s), "spa_cream")
    flat = Matrix.Identity(3)
    side = Matrix.Rotation(math.radians(90), 3, "Y")
    k.cyl((0, 0, s + 0.02), 0.26, 0.04, "coat_inky", segments=16, bevel=False, rot=flat)            # one, on top
    for d in (-1, 0, 1):                                                                             # three, front
        k.cyl((d * 0.48, -s / 2 - 0.02, s / 2 + d * 0.48), 0.2, 0.04, "coat_inky", segments=16, bevel=False, rot=X)
    for d in (-1, 1):                                                                                # two, the side
        k.cyl((-s / 2 - 0.02, d * 0.42, s / 2 + d * 0.42), 0.2, 0.04, "coat_inky", segments=16, bevel=False,
              rot=side)
    return _fin(b, "Dice", mat, ink=k)


def check(mat):
    """Done: a green badge with a white tick."""
    b = Builder()
    b.cyl((0, 0, 0), 1.15, 0.5, "rarity_uncommon", segments=28, rot=X)
    b.box((-0.44, -0.3, -0.2), (0.34, 0.16, 0.86), "foam", rot=(math.radians(-45), "Y"))
    b.box((0.2, -0.32, 0.06), (0.34, 0.16, 1.42), "foam", rot=(math.radians(40), "Y"))    # a hair in front of the
    # short arm, so the two fronts never share a plane where they cross
    return _fin(b, "Check", mat)


# --- the tiny pictures (#255): need chips and badges drawn at about 20 px, so one flat-on shape and a thicker outline ---

TINY_OUTLINE = 24                              # px at 512: about one pixel at 20 px, where the usual 13 is half of one
TINY_VIEW = (-8.0, 5.0)                        # almost flat on: a three-quarter tilt costs width these cannot spare


def wet(mat):
    """The Wet need: one fat water drop with a glint."""
    b = Builder()
    r, cz = 0.92, -0.32
    pts = [(0.0, 1.42)]
    for i in range(21):                              # the round bottom, anticlockwise from the upper left
        t = math.radians(148 + (392 - 148) * i / 20)
        pts.append((r * math.cos(t), cz + r * math.sin(t)))
    b.prism((0, 0, 0), pts, 0.5, "water", bevel=True, rot=X)
    b.cyl((-0.36, -0.26, -0.5), 0.2, 0.04, "foam", segments=12, bevel=False, rot=X, scale=(1, 1, 1.7))
    return _fin(b, "Wet", mat)


def mud(mat):
    """The Mud need: a brown splat with five uneven lobes and a wet highlight."""
    b = Builder()
    pts = []
    for i in range(40):
        t = 2 * math.pi * i / 40
        r = 0.98 + 0.22 * math.cos(5 * t + 0.5) + 0.07 * math.cos(3 * t)
        pts.append((r * math.cos(t), r * math.sin(t) * 0.92))
    b.prism((0, 0, 0), pts, 0.5, "mud", bevel=True, rot=X)
    b.cyl((-0.3, -0.26, 0.3), 0.26, 0.04, "mud_dust", segments=12, bevel=False, rot=X, scale=(1.5, 1, 0.8))
    return _fin(b, "Mud", mat)


def tangles(mat):
    """The Tangles need: a round ball of matted fur. Strands cross it in the outline's ink, three bowed one way and
    two the other, like a ball of wool, and one loose strand trails out low on the left, where the lock badge (low
    on the right) cannot cover it. Round on purpose: a spiky clump read as a star or a sun, too near Sparkle."""
    b, k = Builder(), Builder()
    b.cyl((0, 0, 0), 1.0, 0.5, "fur_orange", segments=28, rot=X)
    for si, (deg, bulge, offsets) in enumerate(((35, 0.3, (-0.72, -0.3, 0.12)), (120, 0.3, (-0.55, -0.08)))):
        ux, uz = math.cos(math.radians(deg)), math.sin(math.radians(deg))               # along the strand
        for off in offsets:
            n, pts = 18, []
            for i in range(n + 1):
                t = -1 + 2 * i / n
                w = off + bulge * (1 - t * t)                                            # bowed sideways
                pts.append((t * ux - w * uz, t * uz + w * ux))
            for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
                mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
                if math.hypot(mx, mz) > 0.85:                                            # cut off at the ball's edge
                    continue
                k.box((mx, -0.27 - 0.006 * si, mz), (0.17, 0.04, math.hypot(x1 - x0, z1 - z0) + 0.08), "coat_inky",
                      bevel=False, rot=(math.atan2(x1 - x0, z1 - z0), "Y"))
    cx, cz, mid, parts = -0.98, -0.6, 0.36, 6                                            # the loose strand: a hook
    for p in range(parts):                                                               # in short simple pieces
        f0, f1 = p / parts, (p + 1) / parts
        am = math.radians(15 - 215 * (f0 + f1) / 2)
        ox, oz = cx + mid * math.cos(am), cz + mid * math.sin(am)
        outer, inner = [], []
        for j in range(4):
            f = f0 + (f1 - f0) * j / 3
            t, w = math.radians(15 - 215 * f), 0.17 - 0.1 * f                            # it tapers
            outer.append((cx + (mid + w) * math.cos(t) - ox, cz + (mid + w) * math.sin(t) - oz))
            inner.append((cx + (mid - w) * math.cos(t) - ox, cz + (mid - w) * math.sin(t) - oz))
        b.prism((ox, 0.002 * (p % 2), oz), inner + outer[::-1], 0.4, "fur_orange", rot=X)
    end = math.radians(15 - 215)
    b.cyl((cx + mid * math.cos(end), 0.004, cz + mid * math.sin(end)), 0.07, 0.4, "fur_orange", segments=10, rot=X)
    return _fin(b, "Tangles", mat, ink=k)


def crown(mat):
    """A VIP: a yellow crown, three points and one pink gem."""
    b = Builder()
    b.box((0, 0, -0.45), (2.3, 0.5, 0.7), "fur_golden")                                  # the band
    for x, lean, tall in ((-0.82, -0.16, 0.9), (0.0, 0.0, 1.15), (0.82, 0.16, 0.9)):     # the points
        b.prism((x, 0, -0.12), [(-0.36, 0.0), (0.36, 0.0), (lean * 2.2, tall)], 0.5, "fur_golden", rot=X)
    b.cyl((0, -0.27, -0.45), 0.24, 0.06, "nose_bubblegum", segments=14, bevel=False, rot=X)   # the gem
    return _fin(b, "Crown", mat)


def lock(mat):
    """Not built yet: a blue grey padlock, a darker shackle, a keyhole in the outline's ink."""
    b, k = Builder(), Builder()
    b.box((0, 0, -0.4), (1.8, 0.6, 1.4), "fur_blue")                                     # the body
    for sx in (-1, 1):                                                                   # the shackle
        b.box((sx * 0.56, 0, 0.7), (0.28, 0.36, 0.9), "fur_slate")
    b.box((0, 0, 1.22), (1.4, 0.36, 0.3), "fur_slate")
    k.cyl((0, -0.32, -0.26), 0.2, 0.04, "coat_inky", segments=14, bevel=False, rot=X)    # the keyhole
    k.box((0, -0.32, -0.58), (0.16, 0.04, 0.44), "coat_inky", bevel=False)
    return _fin(b, "Lock", mat, ink=k)


def pointer(mat):
    """The tutorial's arrow: one fat yellow arrow pointing left, at the thing to tap. Yellow, like the warm ring the
    tutorial draws round that thing, and bright on the dimmed screen behind it."""
    b = Builder()
    pts = [(-1.4, 0.0), (-0.2, -1.15), (-0.2, -0.5), (1.35, -0.5), (1.35, 0.5), (-0.2, 0.5), (-0.2, 1.15)]
    b.prism((-0.5, 0, 0), [(x + 0.5, z) for x, z in pts], 0.6, "fur_golden", bevel=True, rot=X)
    b.cyl((0.6, -0.31, 0.22), 0.13, 0.04, "foam", segments=12, bevel=False, rot=X, scale=(2.6, 1, 1))   # a glint
    return _fin(b, "Pointer", mat)


def leaf(mat):
    """The Uncommon rarity gem's shape (#1851, from the rarityMark spec #1724): one plain white leaf leaning up to
    the right, widest near its base, with a short stalk and a midrib. White, because it is drawn inside a green
    gem; flat on and thick, so it still reads as a leaf at about 16 px."""
    b = Builder()
    lean = 38
    pts = []
    for sy in (1, -1):                                     # the two edges, base to tip and back
        for k in range(19):
            t = -1.0 + 2.0 * k / 18 if sy > 0 else 1.0 - 2.0 * k / 18
            w = 0.66 * (1.0 - t * t) ** 0.62 * (1.0 - 0.12 * t)
            pts.append((t * 1.15, sy * w))
    b.prism((0, 0, 0), pts, 0.62, "offwhite", bevel=True, rot=_lean(lean))
    R = _lean(lean)

    def at(u, v, d=0.0):
        p = R @ Vector((u, d, v))
        return (p.x, p.y, p.z)

    b.box(at(0.1, 0.0, -0.32), (1.75, 0.05, 0.1), "spa_tile", bevel=False, rot=R)        # the midrib
    b.box(at(-1.32, 0.0, 0.0), (0.46, 0.15, 0.15), "offwhite", bevel=False, rot=R)       # the stalk
    return _fin(b, "Leaf", mat)


def star(mat):
    """A star earned for a wash: one fat yellow five-point star with a white glint."""
    b = Builder()
    b.star((0, 0, 0), 1.35, 0.7, 0.6, "fur_golden", points=5, rot=X)
    b.cyl((-0.3, -0.31, 0.3), 0.15, 0.04, "foam", segments=12, bevel=False, rot=X, scale=(1.5, 1, 1))
    return _fin(b, "Star", mat)


def station(mat):
    """A station: the wash tub from the side. A blue roll-top bath with a round bottom, short gold feet, a gold tap
    at one end and white lather over the rim at the other. The tub is the bath water's deeper blue so the white
    lather and a white row behind it do not wash it out; round feet read as a cart's wheels, so these are blocks."""
    b = Builder()
    side = [(-1.35, 0.45), (-1.25, -0.1), (-1.0, -0.45), (-0.6, -0.6), (0.6, -0.6), (1.0, -0.45), (1.25, -0.1),
            (1.35, 0.45)]
    b.prism((0, 0, 0), side, 1.0, "water", bevel=True, rot=X)
    b.box((0, 0, 0.5), (3.0, 1.14, 0.24), "spa_sky")                                     # the rolled rim
    for sx in (-1, 1):                                                                   # the feet
        b.box((sx * 0.82, 0, -0.7), (0.4, 0.6, 0.3), "fur_golden", rot=(math.radians(sx * 20), "Y"))
    b.box((1.0, 0, 0.98), (0.2, 0.24, 0.72), "fur_golden")                               # the tap
    b.box((0.76, 0, 1.26), (0.68, 0.24, 0.2), "fur_golden")
    for x, z, r in ((-0.92, 0.84, 0.34), (-0.4, 0.98, 0.46), (0.14, 0.82, 0.32)):        # the lather
        b.sphere((x, 0.0, z), r, "foam", segments=12, rings=8)
    return _fin(b, "Station", mat)


# --- the menu buttons and cards of milestone 1 (#527): the same build as the button pictures above ---

def helpers(mat):
    """Helpers: Jo of the spa's staff (spa_staff.py), head and shoulders in the real uniform: the mint smock, the
    cream bib apron with its pink paw and straps, a ginger bob under the cream towelling headband with a pink paw.
    The headband and the apron are what say "works here"; the older Helper picture has neither."""
    blush = staff.LOOKS[0][4]
    skin, hair = "skin_light", "fur_ginger"
    b, k = Builder(), Builder()
    b.box((0, 0, 0.5), (2.2, 1.2, 0.68), "spa_mint")                                     # the smock's shoulders
    b.box((0, -0.6, 0.42), (1.2, 0.1, 0.56), "spa_cream")                                # the apron's bib
    for sx in (-1, 1):                                                                   # and its straps
        b.box((sx * 0.5, -0.02, 0.86), (0.24, 1.3, 0.1), "spa_cream")
    _paw(b, 0, -0.67, 0.4, 0.13, "nose_bubblegum", rot=Matrix.Rotation(math.radians(90), 3, "X"), depth=0.05)
    b.box((0, 0, 1.62), (1.5, 1.4, 1.5), skin)                                           # the head
    b.box((0, 0.02, 2.4), (1.7, 1.6, 0.36), hair)                                        # the bob: top,
    for sx in (-1, 1):
        b.box((sx * 0.8, 0.0, 1.5), (0.2, 1.56, 1.5), hair)                              # sides down to the jaw,
        b.box((sx * 0.6, -0.72, 1.92), (0.5, 0.16, 0.5), hair)                           # a fringe each side
    b.box((0, 0.78, 1.5), (1.7, 0.16, 1.5), hair)                                        # and the back
    b.box((0, 0, 2.2), (1.86, 1.76, 0.3), "spa_cream")                                   # the headband
    _paw(b, 0, -0.9, 2.19, 0.085, "nose_bubblegum", rot=Matrix.Rotation(math.radians(90), 3, "X"), depth=0.05)
    fy = -0.72
    for sx in (-1, 1):
        k.box((sx * 0.3, fy, 1.52), (0.19, 0.04, 0.34), "coat_inky", bevel=False)        # the eyes
        b.box((sx * 0.3 + 0.04, fy - 0.03, 1.62), (0.07, 0.04, 0.09), "foam", bevel=False)
        k.box((sx * 0.21, fy, 1.17), (0.09, 0.04, 0.09), "coat_inky", bevel=False)       # the smile's corners
    k.box((0, fy, 1.08), (0.42, 0.04, 0.09), "coat_inky", bevel=False)                   # the smile
    return _fin(b, "Helpers", mat, ink=k)


def _staff_head(b, k, at, s, skin, hair, bun=False, blush="nose_bubblegum"):
    """One helper for the team pictures: mint shoulders with the cream bib, a head in the cream headband, a short
    crop or a bun, eyes and a smile in ink (`k`). `at` is the foot of the shoulders, `s` the size."""
    ox, oy, oz = at
    up = Matrix.Rotation(math.radians(90), 3, "X")

    def P(x, y, z):
        return (ox + x * s, oy + y * s, oz + z * s)

    def Z(w, d, h):
        return (w * s, d * s, h * s)

    b.box(P(0, 0, 0.5), Z(2.2, 1.2, 0.68), "spa_mint")
    b.box(P(0, -0.6, 0.42), Z(1.2, 0.1, 0.56), "spa_cream")
    _paw(b, ox, oy - 0.67 * s, oz + 0.4 * s, 0.13 * s, "nose_bubblegum", rot=up, depth=0.05)
    b.box(P(0, 0, 1.62), Z(1.5, 1.4, 1.5), skin)
    b.box(P(0, 0.02, 2.42), Z(1.7, 1.6, 0.34), hair)
    for sx in (-1, 1):
        b.box(P(sx * 0.8, 0.02, 1.82), Z(0.2, 1.52, 0.9), hair)
    b.box(P(0, 0.78, 1.6), Z(1.7, 0.16, 1.3), hair)
    b.box(P(0, -0.72, 2.12), Z(1.3, 0.16, 0.2), hair)
    if bun:
        b.ico(P(0, 0.2, 2.8), 0.52 * s, hair, subdivisions=2)
    b.box(P(0, 0, 2.2), Z(1.86, 1.76, 0.3), "spa_cream")
    _paw(b, ox, oy - 0.9 * s, oz + 2.19 * s, 0.085 * s, "nose_bubblegum", rot=up, depth=0.05)
    fy = -0.72
    for sx in (-1, 1):
        k.box(P(sx * 0.3, fy, 1.5), Z(0.19, 0.04, 0.34), "coat_inky", bevel=False)
        b.box(P(sx * 0.3 + 0.04, fy - 0.03, 1.6), Z(0.07, 0.04, 0.09), "foam", bevel=False)
        k.box(P(sx * 0.21, fy, 1.15), Z(0.09, 0.04, 0.09), "coat_inky", bevel=False)
    k.box(P(0, fy, 1.06), Z(0.42, 0.04, 0.09), "coat_inky", bevel=False)


def helpers_team(mat):
    """Helpers, option A (#1110): two helpers side by side, so the button says "your staff" and is nobody in
    particular. One with brown hair in front, one with a dark crop behind and to the right. No bun and no cheek
    blush (#1140, the owner 2026-11-27: "remove the bun on the head of one of the helpers ... and it will look fine")."""
    b, k = Builder(), Builder()
    _staff_head(b, k, (1.0, 0.9, 0.3), 0.88, "skin_tan", "fur_charcoal")
    _staff_head(b, k, (-0.7, 0.0, 0.0), 1.0, "skin_light", "fur_brown")   # no bun (the owner, 2026-11-27)
    return _fin(b, "HelpersTeam", mat, ink=k)


def quests(mat):
    """Quests: a lilac clipboard with a gold clip, cream paper and one big green tick. A list of jobs to tick off."""
    b = Builder()
    b.box((0, 0, 1.25), (2.0, 0.26, 2.5), "velvet_lilac")                                # the board
    b.box((0, -0.15, 1.14), (1.6, 0.1, 1.94), "spa_cream")                               # the paper
    b.box((0, -0.2, 2.4), (0.96, 0.34, 0.42), "gold_mid")                                # the clip
    b.cyl((0, -0.2, 2.66), 0.22, 0.34, "gold_mid", segments=14, rot=X)
    b.box((-0.34, -0.25, 0.92), (0.3, 0.12, 0.72), "rarity_uncommon", rot=(math.radians(-45), "Y"))   # the tick
    b.box((0.18, -0.27, 1.16), (0.3, 0.12, 1.2), "rarity_uncommon", rot=(math.radians(40), "Y"))
    return _fin(b, "Quests", mat)


def shop(mat):
    """The shop: a little cream shopfront under a pink and white striped awning, a mint door and a sky window."""
    b = Builder()
    b.box((0, 0, 0.85), (2.2, 1.0, 1.7), "spa_cream")                                    # the front
    b.box((0, 0, 0.1), (2.4, 1.16, 0.2), "velvet_lilac")                                 # its step
    b.box((0.5, -0.5, 0.72), (0.62, 0.1, 1.06), "bow_mint")                              # the door
    b.box((-0.5, -0.5, 0.86), (0.72, 0.1, 0.62), "bow_sky")                              # the window
    for i in range(5):                                                                   # the awning: five stripes
        x, sw = (i - 2) * 0.5, ("nose_bubblegum", "foam")[i % 2]
        b.box((x, -0.34, 1.92), (0.5, 1.5, 0.3 + 0.006 * (i % 2)), sw, rot=(math.radians(-18), "X"))
        b.cyl((x, -1.0, 1.66), 0.21, 0.2 + 0.006 * (i % 2), sw, segments=12, rot=X)      # and a scallop on each
    b.box((0, 0.2, 2.16), (2.5, 0.8, 0.26), "velvet_lilac")                              # the sign board over it
    return _fin(b, "Shop", mat)


def bell(mat):
    """Winter Bells (#2052), the event's currency: a fat gold bell, flared at the mouth, its clapper peeping out
    under it, a red bow and two holly leaves on top. One plain shape that reads at 28 px."""
    b = Builder()
    b.sphere((0, 0, 1.62), 0.66, "gold_light", segments=18, rings=10, scale=(1.0, 1.0, 0.9))         # the crown
    b.cyl((0, 0, 1.0), 1.02, 1.3, "gold_light", segments=18, radius2=0.64)                           # the waist
    b.cyl((0, 0, 0.36), 1.18, 0.26, "gold_mid", segments=20)                                         # the lip
    b.sphere((0, -0.2, 0.18), 0.3, "gold_mid", segments=12, rings=8)                                 # the clapper
    b.sphere((-0.3, -0.6, 1.25), 0.12, "foam", segments=10, rings=6, scale=(1.0, 0.5, 1.8))          # a glint
    for sx in (-1, 1):                                                                                # the bow
        b.sphere((sx * 0.42, -0.1, 2.34), 0.36, "shirt_red", segments=12, rings=8, scale=(1, 0.7, 0.72),
                 rot=(math.radians(sx * -18), "Y"))
        b.sphere((sx * 0.62, 0.32, 2.12), 0.3, "fur_emerald", segments=10, rings=6, scale=(1.3, 0.55, 0.5),
                 rot=(math.radians(sx * 24), "Y"))                                                 # holly leaves
    b.box((0, -0.12, 2.32), (0.3, 0.44, 0.32), "shirt_red")
    return _fin(b, "Bell", mat)


def gacha_globe(mat):
    """The Winter Bells snow globe (eventGacha, #2242), for the Gacha window's roll cards and the Christmas Pass:
    a round sky blue globe on a low, wide red stand with a gold band, and inside it a tiny snowy spa (cream walls,
    our pink roof with snow on it, a mint door) beside a little green tree on a snow mound, snow falling. The stand
    is nearly as wide as the globe and flat under it, so the black shape is a ball on a block, never a knob on a
    stalk (the image gate). No words, no figures."""
    b = Builder()
    gz, gr = 2.05, 1.5
    b.sphere((0, 0, gz), gr, "pastel_sky", segments=32, rings=18, scale=(1, 0.4, 1))             # the glass
    b.cyl((0, 0, 0.36), 1.42, 0.72, "shirt_red", segments=28, radius2=1.2)                       # the stand
    b.cyl((0, 0, 0.1), 1.5, 0.24, "gold_mid", segments=28)                                       # its gold foot
    b.cyl((0, 0, 0.72), 1.24, 0.14, "gold_light", segments=28)                                   # and collar
    b.sphere((0, -0.3, 1.2), 1.2, "foam", segments=20, rings=10, scale=(1, 0.42, 0.45))          # the snow mound
    hx, hy, hz = 0.3, -0.62, 1.86
    b.box((hx, hy, hz), (1.0, 0.5, 0.72), "spa_cream")                                           # the spa's walls
    b.prism((hx, hy, hz + 0.3), [(-0.72, 0.0), (0.72, 0.0), (0.0, 0.62)], 0.62, "nose_bubblegum", rot=X)   # its roof
    b.sphere((hx, hy, hz + 0.9), 0.2, "foam", segments=10, rings=6, scale=(1.5, 1.6, 0.7))       # snow on the ridge
    b.box((hx, hy - 0.26, hz - 0.1), (0.3, 0.08, 0.5), "bow_mint")                               # the door
    tx, ty = -0.72, -0.6
    b.box((tx, ty, 1.5), (0.16, 0.16, 0.3), "dark_wood", bevel=False)                            # the tree
    for z, r, h in ((1.82, 0.42, 0.5), (2.14, 0.32, 0.44), (2.42, 0.22, 0.4)):
        b.cyl((tx, ty, z), r, h, "fur_emerald", segments=12, radius2=0.04)
    for x, z, r in ((-0.45, 2.75, 0.1), (-0.1, 3.2, 0.08), (0.55, 3.0, 0.1), (1.0, 2.5, 0.08), (-1.15, 2.4, 0.07),
                    (0.2, 2.7, 0.07), (1.05, 1.95, 0.07)):                                     # falling snow
        b.sphere((x, -0.62, z), r, "foam", segments=8, rings=6)
    b.sphere((-0.98, -0.42, 2.92), 0.1, "foam", segments=10, rings=6, scale=(1.0, 0.4, 3.2),
             rot=(math.radians(42), "Y"))                                                       # the glass's glint
    return _fin(b, "GachaGlobe", mat)


def pets(mat):
    """Pets: a lilac cat's head in a pink collar with a gold bell. A cat that is yours, not a customer's. The eyes
    are drawn flat in the outline's ink."""
    b, k = Builder(), Builder()
    b.sphere((0, 0, 1.1), 1.12, "coat_lilac", segments=16, rings=10, scale=(1.0, 0.72, 0.84))      # the head
    for sx in (-1, 1):
        b.prism((sx * 0.62, 0.0, 1.86), [(-0.42, -0.2), (0.42, -0.2), (sx * 0.14, 0.62)], 0.5, "coat_lilac",
                bevel=True, rot=X)                                                       # the ears
        b.prism((sx * 0.62, -0.26, 1.9), [(-0.2, -0.1), (0.2, -0.1), (sx * 0.08, 0.32)], 0.06, "nose_bubblegum",
                rot=X)
        k.box((sx * 0.4, -0.8, 1.2), (0.2, 0.04, 0.36), "coat_inky", bevel=False)        # the eyes
        b.cyl((sx * 0.72, -0.72, 0.86), 0.15, 0.05, "blush", segments=10, bevel=False, rot=X, scale=(1.3, 1, 1))
    b.box((0, -0.82, 0.92), (0.2, 0.06, 0.13), "nose_bubblegum")                         # the nose
    b.cyl((0, 0, 0.2), 0.8, 0.3, "bow_pink", segments=18, scale=(1.0, 0.72, 1.0))        # the collar
    b.sphere((0, -0.62, 0.02), 0.27, "eye_gold", segments=12, rings=8)                   # and its bell
    return _fin(b, "Pets", mat, ink=k)


def calendar(mat):
    """The CatPass days left picture (#1883): a little wall calendar, a bubblegum top bar with two gold rings and a
    cream page with four rows of day squares, the middle one of the second row sky blue for today. No words, so a
    player who cannot read still sees a calendar."""
    b = Builder()
    w, h = 2.2, 2.0
    b.box((0, 0, 0), (w, 0.22, h), "spa_cream")                                          # the page
    b.box((0, -0.12, h / 2 - 0.3), (w, 0.08, 0.6), "spa_bubblegum", bevel=False)          # the top bar
    for sx in (-1, 1):                                                                   # the two rings
        b.ring((sx * 0.5, -0.02, h / 2 + 0.06), 0.16, 0.06, 0.1, "gold_mid", segments=10, bevel=False,
               rot=(math.radians(90), "X"))
    for row in range(3):
        for col in range(4):
            x = -0.72 + col * 0.48
            z = 0.22 - row * 0.44
            today = row == 1 and col == 2
            b.box((x, -0.13, z), (0.3, 0.07, 0.3), "pastel_sky" if today else "pastel_lilac", bevel=False)
    return _fin(b, "Calendar", mat)


def _ticket_pts(x0, x1, h, notch, corner, left_notch, right_notch, n=8):
    """A ticket's edge, anticlockwise from the bottom left: rounded corners, and a half round bite out of the
    middle of a side where asked (the notches of a torn-off pass)."""
    pts = []

    def arc(cx, cy, r, a0, a1, steps):
        for i in range(steps + 1):
            a = math.radians(a0 + (a1 - a0) * i / steps)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))

    z0, z1 = -h / 2, h / 2
    arc(x0 + corner, z0 + corner, corner, 180, 270, n // 2)            # bottom left corner
    arc(x1 - corner, z0 + corner, corner, 270, 360, n // 2)            # bottom right corner
    if right_notch:
        for i in range(n + 1):                                        # the bite in the right side, going up
            a = math.radians(270 - 180 * i / n)
            pts.append((x1 + notch * math.cos(a), notch * math.sin(a)))
    arc(x1 - corner, z1 - corner, corner, 0, 90, n // 2)               # top right corner
    arc(x0 + corner, z1 - corner, corner, 90, 180, n // 2)             # top left corner
    if left_notch:
        for i in range(n + 1):                                        # the bite in the left side, going down
            a = math.radians(90 - 180 * i / n)
            pts.append((x0 + notch * math.cos(a), notch * math.sin(a)))
    return pts


def catpass_ticket(mat):
    """The CatPass button (#2565, Derek 2026-12-09: "I don't like the paw icon. Make it more high quality one"): a
    fat mint pass ticket with two cat ears on its top edge, so it reads as the cats' pass, a big gold star on its
    face, and a bubblegum stub past a row of cream perforation dots, with a round bite out of each end. Wide and low,
    no hand, no money sign, no words. Checked at 48 and 28 px."""
    b = Builder()
    h, depth = 1.7, 0.42
    split = 0.62                                                                       # where the stub tears off
    for x0, x1, swatch, left in ((-1.5, split - 0.03, "spa_mint", True), (split + 0.03, 1.5, "spa_bubblegum", False)):
        mid = (x0 + x1) / 2                       # prism fans from its centre, so each piece is drawn about its own
        pts = _ticket_pts(x0 - mid, x1 - mid, h, 0.26, 0.2, left, not left)
        b.prism((mid, 0, 0), pts, depth, swatch, bevel=True, rot=X)                   # the pass, then the stub
    for k in range(5):                                                                 # the perforation
        b.cyl((split, -depth / 2 - 0.02, -0.6 + k * 0.3), 0.07, 0.08, "spa_cream", segments=10, bevel=False, rot=X)
    for sx in (-1, 1):                                                                 # the ears
        cx = -0.45 + sx * 0.6
        b.prism((cx, 0, h / 2 + 0.16), [(-0.36, -0.3), (0.36, -0.3), (sx * 0.08, 0.4)], depth * 0.9, "spa_mint",
                bevel=True, rot=X)
        b.prism((cx + sx * 0.02, -depth * 0.45 - 0.02, h / 2 + 0.12), [(-0.17, -0.16), (0.17, -0.16),
                (sx * 0.04, 0.2)], 0.06, "spa_bubblegum", bevel=False, rot=X)          # pink inside each ear
    b.star((-0.45, -depth / 2 - 0.08, -0.05), 0.62, 0.3, 0.2, "gold_mid", rot=X)        # the star
    b.star((1.06, -depth / 2 - 0.04, 0.0), 0.26, 0.13, 0.1, "spa_cream", rot=X)          # a small star on the stub
    _twinkle(b, -1.08, -depth / 2 - 0.1, 0.5, 0.2)
    return _fin(b, "CatPassTicket", mat, tilt=-8.0)


def pass_star(mat):
    """A CatPass point (#3777, Derek 2026-12-21: the paw "doesn't really explain stuff well"): a fat mint token in
    the CatPass ticket's colours with two cat ears on its rim, so it reads as the cats' pass, and a big gold star on
    its face, the star the ticket wears. Quests and washes give these; 100 fill a level. Round where the ticket is
    wide, so the two never pass for each other. No hand, no money sign, no words. Checked at 48 and 24 px."""
    b = Builder()
    r, depth = 1.25, 0.42
    b.cyl((0, 0, 0), r, depth, "spa_mint", segments=40, bevel=True, rot=X)                    # the token
    b.cyl((0, -depth / 2 - 0.01, 0), r * 0.8, 0.05, "spa_cream", segments=40, bevel=False, rot=X)   # its face
    for sx in (-1, 1):                                                                        # the ears
        cx = sx * 0.62
        b.prism((cx, 0, r * 0.86), [(-0.34, -0.3), (0.34, -0.3), (sx * 0.1, 0.42)], depth * 0.9, "spa_mint",
                bevel=True, rot=X)
        b.prism((cx + sx * 0.02, -depth * 0.45 - 0.02, r * 0.84), [(-0.16, -0.15), (0.16, -0.15),
                (sx * 0.05, 0.2)], 0.06, "spa_bubblegum", bevel=False, rot=X)                # pink inside each ear
    _gold_star(b, 0, -depth / 2 - 0.12, -0.04, 0.86, 0.26)                                    # the star
    return _fin(b, "PassStar", mat, tilt=-6.0)


def finish(mat):
    """Finish now (#2464): a build done at once, for the CatPass credit tiles and a build's Finish now pill. A little
    cream house under its pink roof with a sky-blue scaffold pole still at one corner (a build site, not the Home or
    TabBuildings house), and a big gold fast-forward mark, two fat arrows on a round mint badge, in front of its
    lower right, with the set's twinkle. No hands, no clock, no words: the arrows say "fast", the house says "build".
    Checked at 48 and 28 px."""
    b = Builder()
    b.box((-0.35, 0.3, 0.75), (2.0, 1.2, 1.5), "spa_cream")                               # the walls
    b.box((-0.35, 0.3, 0.1), (2.3, 1.4, 0.2), "velvet_lilac")                             # the step
    b.prism((-0.35, 0.3, 1.45), [(-1.35, 0.0), (1.35, 0.0), (0.0, 1.1)], 1.5, "nose_bubblegum", rot=X)   # the roof
    b.box((-0.85, -0.32, 0.62), (0.56, 0.1, 0.9), "bow_mint")                             # the door
    for x in (-1.5, 0.8):                                                                # the scaffold: two poles
        b.box((x, -0.35, 1.25), (0.16, 0.16, 2.5), "spa_sky")
    b.box((-0.35, -0.35, 2.42), (2.62, 0.2, 0.2), "spa_sky")                              # and its plank, over them
    c = (0.8, -0.75, 0.5)
    b.cyl(c, 1.06, 0.3, "spa_cream", segments=32, rot=X)                                  # the badge's rim
    b.cyl((c[0], c[1] - 0.06, c[2]), 0.92, 0.3, "spa_mint", segments=32, rot=X)           # the badge
    arrow = [(-0.33, -0.48), (0.3, 0.0), (-0.33, 0.48)]
    for dx in (-0.27, 0.27):                                                             # the two arrows
        b.prism((c[0] + dx, c[1] - 0.26, c[2]), arrow, 0.2, "fur_golden", bevel=True, rot=X)
    _twinkle(b, 1.55, -0.9, 1.5, 0.3)
    return _fin(b, "Finish", mat)


def crate(mat):
    """The pet crate (crates.py, simplified): wooden slats in a lilac frame, a lilac lid with two cat ears and a
    gold paw latch on the front."""
    b = Builder()
    w, d, h = 2.2, 1.7, 1.5
    b.box((0, 0, h / 2), (w - 0.1, d - 0.1, h), "wood_light")                            # the slats
    for z in (0.5, 1.0):
        b.box((0, 0, z), (w - 0.06, d - 0.06, 0.07), "caramel_wood", bevel=False)        # the gaps between them
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box((sx * (w / 2 - 0.12), sy * (d / 2 - 0.12), h / 2), (0.3, 0.3, h + 0.04), "pastel_lilac")   # posts
    b.box((0, 0, 0.1), (w + 0.08, d + 0.08, 0.2), "pastel_lilac")                        # the foot rail
    b.box((0, 0, h + 0.14), (w + 0.2, d + 0.2, 0.34), "velvet_lilac")                    # the lid
    for sx in (-1, 1):                                                                   # its ears
        b.prism((sx * 0.62, 0.1, h + 0.5), [(-0.36, -0.2), (0.36, -0.2), (sx * 0.1, 0.46)], 0.5, "velvet_lilac",
                bevel=True, rot=X)
    b.cyl((0, -d / 2 - 0.1, 1.02), 0.44, 0.12, "gold_mid", segments=18, rot=X)           # the latch
    _paw(b, 0, -d / 2 - 0.18, 1.0, 0.15, "spa_cream", rot=Matrix.Rotation(math.radians(90), 3, "X"), depth=0.05)
    return _fin(b, "Crate", mat)


def drop(mat):
    """The Drop pill's picture (#2494): a fat butter arrow pointing down onto a round sky-blue pad, the place a
    carried cat goes back to. Our own build of the drop picture in the owner's Catch a Cat Cafe (an arrow onto a
    pad), in Bubble Pastel colours, in place of the pet crate the pill used to show (Derek, 2026-12-09: "its a
    crate for some reason"). One plain shape: checked at 28 px."""
    b = Builder()
    b.cyl((0, 0, -0.12), 1.55, 0.24, "spa_sky", segments=32)                             # the pad
    b.cyl((0, 0, 0.02), 1.15, 0.04, "bubble", segments=32, bevel=False)                  # its pale top
    b.box((0, 0, 2.5), (1.0, 0.7, 1.6), "fur_golden")                                    # the shaft
    b.prism((0, 0, 1.317), [(1.3, 0.483), (-1.3, 0.483), (0.0, -0.967)], 0.7, "fur_golden", bevel=True, rot=X)
    b.box((-0.18, -0.36, 2.55), (0.2, 0.05, 1.0), "foam", bevel=False)                  # a glint down the shaft
    return _fin(b, "Drop", mat)


def bow(mat):
    """The bow a washed cat wears: two flat ribbon loops pinched at a square knot and flaring out, a crease in each,
    and two short tails with a V cut. Redrawn for issue 4187: the first one had two round puffed balls for loops and
    read as anything but a ribbon at phone size. Every piece is a flat ribbon shape, nothing round."""
    b = Builder()
    loop = [(-0.78, -0.2), (0.38, -0.86), (0.74, -0.56), (0.74, 0.56), (0.38, 0.86), (-0.78, 0.2)]
    crease = [(-0.42, -0.1), (0.3, -0.4), (0.3, 0.4), (-0.42, 0.1)]
    tail = [(-0.5, 0.55), (0.02, -0.78), (0.16, -0.42), (0.52, -0.55), (-0.08, 0.6)]
    for sx in (-1, 1):
        side = (lambda pts: pts) if sx > 0 else (lambda pts: [(-x, y) for x, y in reversed(pts)])
        b.prism((sx * 0.5, 0.16, -0.3), side(tail), 0.3, "nose_bubblegum", bevel=True, rot=X)    # the tails, behind
        b.prism((sx * 0.95, 0, 0.5), side(loop), 0.5, "bow_pink", bevel=True, rot=X)            # the loops
        b.prism((sx * 0.72, -0.28, 0.5), side(crease), 0.1, "nose_bubblegum", rot=X)            # the crease in each
    b.box((0, -0.1, 0.5), (0.56, 0.7, 0.78), "nose_bubblegum")                           # the knot
    _twinkle(b, 1.36, -0.36, 1.02, 0.26)
    return _fin(b, "Bow", mat)


def _heart_pts():
    """The usual heart curve, anticlockwise from the top notch, about 2.1 wide."""
    pts = []
    for i in range(28):
        t = -2 * math.pi * i / 28
        pts.append((16 * math.sin(t) ** 3 / 15.0,
                    (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 15.0))
    return pts


def heart_outline(mat):
    """The like how-to (#869): a heart in a soft grey with a paler inset, not yet pressed; pressed, it is the
    Heart icon. It replaced a thumbs up on 2026-11-27, so no picture in the how-to is a hand."""
    b = Builder()
    pts = _heart_pts()
    b.prism((0, 0, 0), pts, 0.6, "fur_grey", bevel=True, rot=X)
    b.prism((0, -0.3, 0.06), [(0.62 * x, 0.62 * y) for x, y in pts], 0.08, "fur_mist", bevel=False, rot=X)
    return _fin(b, "HeartOutline", mat)


def tap_dot(mat):
    """The like how-to (#869): where to tap, a soft round cream dot on a pink rim, no hand."""
    b = Builder()
    b.cyl((0, 0.06, 0), 1.0, 0.36, "spa_bubblegum", segments=32, rot=X)
    b.sphere((0, -0.1, 0), 0.74, "spa_cream", segments=24, rings=12, scale=(1, 0.45, 1))
    return _fin(b, "TapDot", mat)


def ring_puff(mat):
    """The like how-to (#869): a small ring burst where the finger taps, a pink ring and eight short butter rays."""
    b = Builder()
    b.ring((0, 0, 0), 0.82, 0.26, 0.4, "nose_bubblegum", segments=28, rot=X)
    for k in range(8):
        a = math.radians(45 * k + 22.5)
        c = (1.42 * math.cos(a), 0, 1.42 * math.sin(a))
        b.box(c, (0.46, 0.4, 0.2), "pastel_butter", rot=(-a, "Y"))
    return _fin(b, "RingPuff", mat)


def paw_hand(mat):
    """The show-how hint's "hand" (#1704): a cat's white paw seen from below, toes up, with its pink beans. It slides
    along the path a wash step wants (scrub, brush, rinse). A paw and not a hand: no hand, finger or gesture is drawn
    in this set (see the README), and four equal toes in an arc cannot read as one raised digit."""
    b = Builder()
    b.cyl((0, 0, -0.42), 1.0, 0.5, "foam", segments=28, rot=X, scale=(1.22, 1, 0.98))                 # the paw
    for dx, dz in ((-0.98, 0.3), (-0.36, 0.86), (0.36, 0.86), (0.98, 0.3)):
        b.cyl((dx, 0, dz), 0.42, 0.5, "foam", segments=22, rot=X, scale=(0.95, 1, 1.1))               # a toe
        b.cyl((dx, -0.28, dz + 0.04), 0.22, 0.1, "nose_bubblegum", segments=18, rot=X, scale=(0.95, 1, 1.15))
    b.cyl((0, 0, 0.6), 0.24, 0.5, "foam", segments=14, rot=X)       # fills the nick between the two middle toes
    b.cyl((0, -0.28, -0.5), 0.5, 0.1, "nose_bubblegum", segments=24, rot=X, scale=(1.35, 1, 0.85))    # the big pad
    return _fin(b, "PawHand", mat)


def sponge(mat):
    """The wash step Scrub the mud (#wash steps, 2026-11-29): a fat yellow bath sponge with darker pores on its
    face and a cap of white suds with one blue bubble, so it is a sponge and not a block of cheese."""
    b = Builder()
    b.box((0, 0, 0), (2.5, 1.1, 1.5), "coat_star")                                     # the sponge
    for x, z, r in ((-0.8, 0.25, 0.13), (-0.25, -0.3, 0.1), (0.35, 0.2, 0.12), (0.85, -0.35, 0.1),
                    (-0.75, -0.45, 0.08), (0.05, 0.42, 0.08), (0.7, 0.45, 0.07)):
        b.cyl((x, -0.55, z), r, 0.04, "eye_gold", segments=12, bevel=False, rot=X)      # its pores
    for x, z, r in ((-0.75, 0.86, 0.36), (-0.2, 0.98, 0.42), (0.42, 0.9, 0.36), (0.9, 0.8, 0.26)):
        b.sphere((x, -0.05, z), r, "foam", segments=16, rings=10)                       # the suds on top
    b.sphere((0.95, -0.2, 1.55), 0.24, "bubble", segments=16, rings=10)                 # one bubble
    b.cyl((0.88, -0.44, 1.62), 0.06, 0.03, "foam", segments=10, bevel=False, rot=X)     # its glint
    return _fin(b, "Sponge", mat)


def perfume(mat):
    """The wash step Perfume spritz for the best cats (#1721 part D): the scent bottle of `CleanACat_Tool_Perfume`,
    a squat lilac bottle with a pink heart, a gold collar, a sky spray head and a mint squeeze bulb, and a puff of
    three white clouds with a twinkle from its nozzle. Lilac and not pink: a large pink field does not pass the
    image gate, so the pink is the small heart only."""
    b = Builder()
    b.cyl((0.35, 0, -0.5), 1.0, 0.9, "pastel_lilac", segments=20, scale=(1.15, 1, 1.25), rot=X)    # the bottle
    for sx in (-1, 1):                                                                           # the heart
        b.cyl((0.35 + sx * 0.24, -0.62, -0.38), 0.29, 0.1, "bow_pink", segments=14, bevel=False, rot=X)
    b.box((0.35, -0.64, -0.56), (0.62, 0.1, 0.62), "bow_pink", bevel=False, rot=(math.radians(45), "Y"))
    b.box((0.35, 0, 0.82), (0.9, 0.7, 0.26), "gold_mid")                                         # the collar
    b.box((0.25, 0, 1.25), (1.1, 0.6, 0.6), "spa_sky")                                           # the spray head
    b.box((-0.45, 0, 1.3), (0.34, 0.4, 0.3), "spa_cream")                                        # the nozzle
    b.box((1.05, 0, 1.25), (0.6, 0.24, 0.2), "gold_mid", bevel=False)                            # the tube
    b.sphere((1.6, 0, 1.2), 0.46, "spa_mint", segments=14, rings=8, scale=(1.15, 1, 1))          # the squeeze bulb
    for x, z, r in ((-1.15, 1.45, 0.34), (-1.65, 1.75, 0.42), (-1.6, 1.15, 0.3)):                # the puff
        b.sphere((x, 0, z), r, "foam", segments=14, rings=8)
    _twinkle(b, -1.0, -0.44, 2.1, 0.24)
    return _fin(b, "Perfume", mat)


def brush(mat):
    """The wash step Brush the fur: a pet grooming brush, not a paint brush. A wide cream head with rows of pins
    on a sky blue pad and a short fat mint handle, leaned like the brush in the player's hand. The handle and pad
    were pink until 2026-12-04: a pink shaft under a wider head is a shape the image gate does not let through
    (issue 1698, the rule learned on the shampoo bottle in #1689), so the picture has no pink at all."""
    b, k = Builder(), Builder()
    b.box((0, 0, 0.75), (2.2, 0.5, 1.4), "spa_cream")                                   # the head
    b.box((0, -0.18, 0.75), (2.0, 0.24, 1.2), "spa_sky")                                # its pad
    for i in range(5):
        for j in range(4):
            x, z = -0.76 + 0.38 * i, 0.3 + 0.3 * j
            b.cyl((x, -0.36, z), 0.07, 0.12, "metal", segments=8, bevel=False, rot=X)   # the pins
            k.cyl((x, -0.43, z), 0.04, 0.02, "coat_inky", segments=8, bevel=False, rot=X)
    b.box((0, 0, -0.08), (0.62, 0.42, 0.4), "bow_mint")                                 # the neck
    b.cyl((0, 0, -0.9), 0.34, 1.4, "bow_mint", segments=16, scale=(1.15, 1, 1))         # the handle
    b.cyl((0, 0, -1.62), 0.36, 0.14, "spa_cream", segments=16, scale=(1.15, 1, 1))      # its cap
    return _fin(b, "Brush", mat, tilt=24.0, ink=k)


def smell(mat):
    """The Bubble Bath's need (the queue chip and the Smell step): three lilac bubbles floating apart, big, middle
    and small, each with a glint. Never two equal bubbles on top of a big one: that reads as a cartoon mouse. And
    never touching in a line, big to small (as they were until 2026-12-04): as a silhouette that is one long
    rounded body with a knob at its end, which the image gate does not let through (issue 1698)."""
    b = Builder()
    for x, z, r in ((-0.55, -0.3, 0.7), (0.98, -0.78, 0.4), (0.74, 0.76, 0.27)):
        b.cyl((x, 0.06 * r, z), r, 0.5, "pastel_lilac", segments=28, rot=X)
        b.cyl((x - 0.4 * r, -0.26, z + 0.36 * r), 0.24 * r, 0.04, "foam", segments=12, bevel=False, rot=X)
    return _fin(b, "Smell", mat)


def claws(mat):
    """The Pawdicure's need: a yellow paw print with a white claw tip over each toe."""
    b = Builder()
    b.cyl((0, 0, -0.55), 0.7, 0.5, "coat_star", segments=24, rot=X, scale=(1.3, 1, 0.82))
    for dx, dz, deg in ((-1.0, 0.05, 30), (-0.37, 0.62, 10), (0.37, 0.62, -10), (1.0, 0.05, -30)):
        b.cyl((dx, 0, dz), 0.3, 0.5, "coat_star", segments=20, rot=X, scale=(0.9, 1, 1.12))
        t = math.radians(deg)
        tip = (dx - 0.24 * math.sin(t), dz + 0.24 * math.cos(t))
        pts = [(-0.12, 0.0), (0.12, 0.0), (0.0, 0.26)]
        pts = [(px * math.cos(t) - pz * math.sin(t), px * math.sin(t) + pz * math.cos(t)) for px, pz in pts]
        b.prism((tip[0], -0.02, tip[1]), pts, 0.3, "foam", bevel=True, rot=X)
    return _fin(b, "Claws", mat)


def tab_buildings(mat):
    """The build menu's Buildings tab (#1716): a little house, cream walls under a fat pink roof, a mint door and a
    sky window. The Shop picture is a shopfront with an awning and a sign board; this has a pointed roof and a
    chimney, so the two differ as shapes."""
    b = Builder()
    b.box((0, 0, 0.8), (2.2, 1.3, 1.6), "spa_cream")                                     # the walls
    b.box((0, 0, 0.1), (2.5, 1.5, 0.2), "velvet_lilac")                                  # the step
    b.prism((0, 0, 1.55), [(-1.5, 0.0), (1.5, 0.0), (0.0, 1.25)], 1.6, "nose_bubblegum", rot=X)   # the roof
    b.box((0.7, 0.2, 2.45), (0.4, 0.4, 0.7), "velvet_lilac")                             # the chimney
    b.box((-0.45, -0.66, 0.72), (0.62, 0.1, 1.04), "bow_mint")                           # the door
    b.cyl((-0.27, -0.72, 0.72), 0.07, 0.08, "gold_mid", segments=10, rot=X)              # its knob
    b.box((0.52, -0.66, 0.95), (0.6, 0.1, 0.6), "bow_sky")                               # the window
    return _fin(b, "TabBuildings", mat)


def home(mat):
    """The town map's Home button (#2126): the player's own spa as a cosy house. Butter walls under a fat bubblegum
    roof, a mint door with a gold knob and a pink heart beside it, so it reads as "mine" and differs from the
    TabBuildings house (cream, window, chimney) at 64 px."""
    b = Builder()
    b.box((0, 0, 0.8), (2.4, 1.4, 1.6), "pastel_butter")                                        # the walls
    b.box((0, 0, 0.1), (2.7, 1.6, 0.2), "velvet_lilac")                                  # the step
    b.prism((0, 0, 1.55), [(-1.7, 0.0), (1.7, 0.0), (0.0, 1.35)], 1.7, "nose_bubblegum", rot=X)   # the roof
    b.box((-0.85, 0.2, 2.45), (0.4, 0.4, 0.7), "velvet_lilac")                           # the chimney
    b.box((0, -0.72, 0.62), (0.74, 0.1, 1.24), "bow_mint")                               # the door
    b.cyl((0.2, -0.78, 0.6), 0.07, 0.08, "gold_mid", segments=10, rot=X)                 # its knob
    b.prism((-0.8, -0.75, 0.9), [(0.3 * x, 0.3 * y) for x, y in _heart_pts()], 0.08, "shirt_red", bevel=False, rot=X)
    return _fin(b, "Home", mat)


def tab_decor(mat):
    """The build menu's Decor tab (#1716): a potted flower. A mint pot with a cream rim, two fat leaves and one big
    pink flower with a butter middle."""
    b = Builder()
    b.cyl((0, 0, 0.5), 0.62, 1.0, "bow_mint", segments=16, radius2=0.86)                 # the pot
    b.cyl((0, 0, 1.08), 0.96, 0.26, "spa_cream", segments=16)                            # its rim
    b.box((0, 0, 1.7), (0.2, 0.2, 1.1), "leaf_green")                                    # the stem
    for sx in (1, -1):                                                                   # two leaves
        b.sphere((sx * 0.55, 0, 1.6), 0.5, "leaf_green", segments=10, rings=6, scale=(1.0, 0.35, 0.5),
                 rot=Matrix.Rotation(math.radians(-28 * sx), 3, "Y"))
    for i in range(5):                                                                   # five petals
        a = math.radians(90 + 72 * i)
        b.sphere((0.5 * math.cos(a), -0.05, 2.45 + 0.5 * math.sin(a)), 0.4, "nose_bubblegum", segments=10, rings=6,
                 scale=(1.0, 0.45, 1.0))
    b.sphere((0, -0.2, 2.45), 0.3, "pastel_butter", segments=10, rings=6, scale=(1.0, 0.6, 1.0))   # the middle
    return _fin(b, "TabDecor", mat)


def _up_arrow(b, x, y, z, s, depth, swatch, bevel=True):
    """One fat up arrow as a single piece, its foot at `z`: 3.0 * s tall and 2.7 * s wide, `depth` thick."""
    cz = 1.75 * s                                  # prism fans from its centre, which must see every corner
    pts = [(-0.52, 0.0), (0.52, 0.0), (0.52, 1.5), (1.35, 1.5), (0.0, 3.0), (-1.35, 1.5), (-0.52, 1.5)]
    b.prism((x, y, z + cz), [(px * s, py * s - cz) for px, py in pts], depth, swatch, bevel=bevel, rot=X)


def _gold_star(b, x, y, z, r, depth):
    """A fat gold star with a paler star set into its face, so it is not one flat gold field."""
    b.star((x, y, z), r, r * 0.5, depth, "gold_mid", rot=X)
    b.star((x, y - depth / 2 - 0.03, z), r * 0.6, r * 0.3, 0.06, "gold_light", rot=X)


def tab_upgrades(mat):
    """The Upgrade button (#1716, redrawn for #2718; Derek 2026-12-09: "make upgrade icon look much better"): a
    chunky up arrow in two greens, a deep green body with a bright face set into it, a smaller arrow rising
    behind its shoulder, a fat gold star at its foot and a twinkle. Up is better, with no word. The first one was a
    single flat mint arrow, which went pale and thin on a button. Checked at 84, 48, 30 and 24 px."""
    b = Builder()
    _up_arrow(b, 0.7, 0.55, 0.9, 0.6, 0.5, "leaf_green")                                 # the arrow behind
    _up_arrow(b, -0.2, 0, 0, 1.0, 0.8, "leaf_green")                                     # the big arrow's body
    _up_arrow(b, -0.2, -0.42, 0.28, 0.76, 0.08, "rarity_uncommon", bevel=False)          # and its bright face
    _gold_star(b, 1.0, -0.62, 0.62, 0.7, 0.3)
    _twinkle(b, -1.3, -0.5, 2.55, 0.3)
    return _fin(b, "TabUpgrades", mat, tilt=-6)


def friends(mat):
    """The friend bonus circle (#2718), where an emoji of two people drew: two cats' heads cheek to cheek, a ginger
    one in front and a white one behind its shoulder, with a red heart over them. Cats, not people: a head on
    shoulders is the shape the image gate fails, and the staff pictures already are people. Two heads and a heart
    are not the Pets picture (one lilac head in a collar). Checked at 48, 30 and 24 px in a dark circle."""
    back, back_ink = Builder(), Builder()
    _quest_cat(back, back_ink, coat="coat_cotton", z=0.3, s=0.8)
    front, front_ink = Builder(), Builder()
    _quest_cat(front, front_ink, coat="fur_orange", z=0.0, s=0.92)
    heart = Builder()                              # hard edged: bevelled this small, its notch folds over itself
    heart.prism((0.0, -0.25, 2.2), [(0.42 * x, 0.42 * y) for x, y in _heart_pts()], 0.3, "shirt_red", bevel=False,
                rot=X)                             # set back so it rests on the ginger cat's ear
    objs_back = _fin(back, "Friends_Back", mat, ink=back_ink)
    objs_front = _fin(front, "Friends", mat, ink=front_ink)
    objs_heart = _fin(heart, "Friends_Heart", mat)
    for ob in objs_back:                                                                 # each leans to the other
        ob.location, ob.rotation_euler = (1.0, 0.9, 0), (0, math.radians(8), 0)
    for ob in objs_front:
        ob.location, ob.rotation_euler = (-0.75, 0, 0), (0, math.radians(-6), 0)
    bpy.context.view_layer.update()
    return objs_front + objs_back + objs_heart


def _quest_cat(b, k, coat="fur_orange", z=0.0, s=1.0):
    """The quest pictures' cat (#1718): the Pets picture's head without the collar, in a customer's coat, its
    bottom `z` up, `s` times the size. Eyes in ink on `k`."""
    def at(x, y, zz):
        return (x * s, y * s, z + zz * s)
    b.sphere(at(0, 0, 0.94), 1.12 * s, coat, segments=16, rings=10, scale=(1.0, 0.72, 0.84))
    for sx in (-1, 1):
        b.prism(at(sx * 0.62, 0.0, 1.7), [(-0.42 * s, -0.2 * s), (0.42 * s, -0.2 * s), (sx * 0.14 * s, 0.62 * s)],
                0.5 * s, coat, bevel=True, rot=X)
        b.prism(at(sx * 0.62, -0.26, 1.74), [(-0.2 * s, -0.1 * s), (0.2 * s, -0.1 * s), (sx * 0.08 * s, 0.32 * s)],
                0.06, "nose_bubblegum", rot=X)
        k.box(at(sx * 0.4, -0.8, 1.04), (0.2 * s, 0.04, 0.36 * s), "coat_inky", bevel=False)
        b.cyl(at(sx * 0.72, -0.72, 0.7), 0.15 * s, 0.05, "blush", segments=10, bevel=False, rot=X, scale=(1.3, 1, 1))
    b.box(at(0, -0.82, 0.76), (0.2 * s, 0.06, 0.13 * s), "nose_bubblegum")


def quest_wash(mat):
    """Quest: wash cats. A cat's head looking over the rim of a blue bath full of lather."""
    b, k = Builder(), Builder()
    _quest_cat(b, k, z=0.55, s=0.86)
    side = [(-1.5, 0.5), (-1.38, -0.2), (-1.1, -0.6), (-0.6, -0.8), (0.6, -0.8), (1.1, -0.6), (1.38, -0.2), (1.5, 0.5)]
    b.prism((0, -0.75, 0.2), side, 1.0, "water", bevel=True, rot=X)                      # the bath, in front of him
    b.box((0, -0.75, 0.72), (3.3, 1.14, 0.26), "spa_sky")                                # its rim
    for x, z, r in ((-1.1, 1.0, 0.36), (-0.62, 0.92, 0.26), (1.05, 1.02, 0.4), (0.56, 0.9, 0.24)):   # the lather
        b.sphere((x, -0.8, z), r, "foam", segments=12, rings=8)
    return _fin(b, "QuestWash", mat, ink=k)


def quest_bow(mat):
    """Quest: put a bow on a cat. The cat's head with a big pink bow on its top corner."""
    b, k = Builder(), Builder()
    _quest_cat(b, k)
    for sx in (-1, 1):
        b.sphere((0.6 + sx * 0.5, -0.5, 1.9), 0.52, "bow_pink", segments=14, rings=8, scale=(1.0, 0.5, 0.8),
                 rot=(math.radians(sx * -12), "Y"))
    b.box((0.6, -0.56, 1.9), (0.34, 0.4, 0.4), "nose_bubblegum")
    return _fin(b, "QuestBow", mat, ink=k)


def quest_muddy(mat):
    """Quest: wash very dirty cats. The cat's head with three soft grey blue smudges on its face and a small yellow
    sponge at its cheek. The first draw had brown star-shaped splats, one past the head's edge; Review-QA's image
    gate fails floating brown blobs (the upload filter's risk), so the dirt is round, grey blue and inside the outline."""
    b, k = Builder(), Builder()
    _quest_cat(b, k, coat="fur_white")
    for x, z, r, sc in ((-0.5, 1.42, 0.3, (1.3, 1, 0.8)), (0.3, 0.42, 0.24, (1.4, 1, 0.8)), (0.2, 1.5, 0.2, (1.2, 1, 0.9))):
        b.cyl((x, -0.76, z), r, 0.06, "fur_blue", segments=14, bevel=False, rot=X, scale=sc)
    b.box((0.98, -0.62, 0.42), (0.9, 0.5, 0.6), "coat_star", rot=(math.radians(-14), "Y"))   # the sponge
    for dx, dz in ((-0.2, 0.12), (0.16, -0.08), (0.2, 0.16)):                                    # its holes
        b.cyl((0.98 + dx, -0.88, 0.42 + dz), 0.07, 0.04, "eye_gold", segments=10, bevel=False, rot=X)
    for x, z, r in ((0.62, 0.92, 0.24), (1.0, 0.94, 0.3), (1.38, 0.8, 0.24)):                    # suds on top: a sponge,
        b.sphere((x, -0.74, z), r, "foam", segments=10, rings=6)                                 # not cheese
    return _fin(b, "QuestMuddy", mat, ink=k)


def quest_stars(mat):
    """Quest: get three stars. Three fat gold stars in an arc, the middle one bigger and higher."""
    b = Builder()
    for x, z, r, y in ((-1.25, 0.0, 0.78, 0.0), (1.25, 0.0, 0.78, 0.0), (0, 0.6, 1.05, -0.3)):
        b.star((x, y, z), r, r * 0.52, 0.5, "fur_golden", points=5, rot=X)
    b.cyl((-0.24, -0.57, 0.84), 0.12, 0.04, "foam", segments=12, bevel=False, rot=X, scale=(1.5, 1, 1))
    return _fin(b, "QuestStars", mat)


def quest_early(mat):
    """Quest: take a cat early, before its timer runs out. The cat's head with a round clock beside it, the clock's
    first quarter filled green: there is still time left."""
    b, k = Builder(), Builder()
    _quest_cat(b, k, coat="coat_lilac", s=0.9)
    cx, cz, r = 1.0, 0.55, 0.74
    b.cyl((cx, -0.8, cz), r, 0.3, "bow_sky", segments=20, rot=X)                         # the clock
    b.cyl((cx, -0.94, cz), r - 0.16, 0.06, "foam", segments=20, bevel=False, rot=X)
    b.prism((cx, -0.98, cz), [(0.0, 0.0)] + [((r - 0.2) * math.sin(math.radians(a)), (r - 0.2) * math.cos(math.radians(a)))
                                             for a in (90, 60, 30, 0)], 0.04, "rarity_uncommon", rot=X)
    k.box((cx, -1.0, cz + 0.22), (0.1, 0.04, 0.5), "coat_inky", bevel=False)             # the hands
    k.box((cx + 0.2, -1.0, cz), (0.44, 0.04, 0.1), "coat_inky", bevel=False)
    return _fin(b, "QuestEarly", mat, ink=k)


def quest_special(mat):
    """Quest: wash a special visitor's cat. The cat's head in a gold crown with a pink gem."""
    b, k = Builder(), Builder()
    _quest_cat(b, k, coat="fur_white")
    b.box((0, -0.1, 1.98), (1.3, 0.5, 0.34), "fur_golden")                               # the band
    for x, lean, tall in ((-0.46, -0.1, 0.5), (0.0, 0.0, 0.66), (0.46, 0.1, 0.5)):       # the points
        b.prism((x, -0.1, 2.12), [(-0.22, 0.0), (0.22, 0.0), (lean * 2.2, tall)], 0.5, "fur_golden", rot=X)
    b.cyl((0, -0.37, 1.98), 0.13, 0.06, "nose_bubblegum", segments=14, bevel=False, rot=X)
    _twinkle(b, 1.05, -0.6, 2.3, 0.24)
    return _fin(b, "QuestSpecial", mat, ink=k)


def odds(mat):
    """The odds a paid random item shows before purchase (2026-11-30, Derek wanted better than the dice): a round
    mint badge with a cream rim and a big friendly lilac percent sign standing out of it. No dice, cards or coins."""
    b = Builder()
    b.cyl((0, 0, 0), 1.3, 0.42, "spa_cream", segments=36, rot=X)                       # the rim
    b.cyl((0, -0.06, 0), 1.12, 0.42, "spa_mint", segments=36, rot=X)                   # the badge
    b.box((0, -0.3, 0), (0.3, 0.2, 2.05), "velvet_lilac", rot=Matrix.Rotation(math.radians(40), 3, "Y"))  # the bar
    for x, z in ((-0.5, 0.5), (0.5, -0.5)):
        b.cyl((x, -0.32, z), 0.36, 0.24, "velvet_lilac", segments=24, rot=X)            # the two rings,
        b.cyl((x, -0.45, z), 0.15, 0.04, "spa_mint", segments=16, bevel=False, rot=X)   # their holes
    return _fin(b, "Odds", mat)


# --- the four spa supplies (#1654): items that are used up, shown in the Supplies window, the Shop and reward rows ---
# The owner, 2026-12-03: "little kids will play everything should be possible to be understood with images". So each
# is one bold object in its own colour (mint, blue, gold, lilac), and no two share an outline.

def _bubble(b, x, y, z, r):
    """One soap bubble with its glint, the set's sign for suds."""
    b.sphere((x, y, z), r, "bubble", segments=16, rings=10)
    b.cyl((x - 0.36 * r, y - 0.9 * r, z + 0.36 * r), 0.24 * r, 0.03, "foam", segments=10, bevel=False, rot=X)


def supply_shampoo(mat):
    """Bubble Shampoo (more coins on the next wash): a squat, wide mint tub with a flat cream lid, a cream label
    that shows three bubbles, and two more bubbles rising beside it. Not a bottle and not pink (Review-QA on #1689): an
    upright pink bottle with a narrow pump on top is a knob on a big skin-toned shape as a silhouette, the same risk
    as the hand pictures of #869. So the shape is low and wide, the top is flat and the colour is mint. (An earlier
    label was one blue disc in a cream ring with a glint, which read as an eye.)"""
    b = Builder()
    flat = (1.0, 0.74, 1.0)
    b.cyl((0, 0, 0), 1.25, 1.25, "spa_mint", segments=28, scale=flat)                   # the tub
    b.cyl((0, 0, 0.78), 1.34, 0.34, "spa_cream", segments=28, scale=flat)               # its flat lid
    b.cyl((0, 0, 0.6), 1.3, 0.08, "bow_mint", segments=28, bevel=False, scale=flat)     # and the lid's seal
    b.box((0, -0.9, -0.08), (1.45, 0.1, 0.8), "spa_cream")                              # the label
    for x, z, r in ((-0.24, -0.12, 0.27), (0.24, 0.1, 0.17), (0.42, -0.2, 0.11)):       # three bubbles on it
        b.cyl((x, -0.97, z), r, 0.05, "eye_sky", segments=20, bevel=False, rot=X)
        b.cyl((x - 0.34 * r, -1.0, z + 0.34 * r), 0.26 * r, 0.03, "foam", segments=10, bevel=False, rot=X)
    _bubble(b, 1.35, -0.1, 1.25, 0.3)
    _bubble(b, 1.62, -0.1, 0.66, 0.18)
    return _fin(b, "SupplyShampoo", mat)


def supply_soap(mat):
    """Speedy Soap (a quicker wash): a blue bar of soap with a gold lightning bolt pressed into its face, and suds
    with one bubble on a corner. The bolt is the speed; without it the bar is the Sponge's cousin."""
    b = Builder()
    b.box((0, 0, 0), (2.5, 1.0, 1.5), "spa_sky")                                        # the bar
    b.box((0, -0.5, 0), (2.0, 0.08, 1.1), "tile_sky")                                   # its pressed face
    bolt = [(0.1, 0.62), (-0.42, -0.1), (-0.1, -0.1), (-0.22, -0.62), (0.42, 0.1), (0.1, 0.1), (0.34, 0.62)]
    b.prism((0, -0.58, 0), [(x * 0.98, z * 0.98) for x, z in bolt], 0.12, "coat_star", bevel=False, rot=X)
    for x, z, r in ((0.55, 0.82, 0.3), (1.0, 0.78, 0.36), (1.3, 0.45, 0.26)):
        b.sphere((x, -0.05, z), r, "foam", segments=16, rings=10)                       # the suds on a corner
    _bubble(b, 1.5, -0.2, 1.3, 0.2)
    return _fin(b, "SupplySoap", mat)


def supply_ribbon(mat):
    """Silk Ribbon (the next bow pays twice): a spool of gold ribbon standing up, cream ends and a wide gold middle,
    with one tail hanging off it, cut to a V at its end, and the set's twinkle for the silk's shine. A spool and a
    tail, never a tied bow: the Bow picture is the bow a cat wears, and a gold bow is the Golden bow. (The first draft
    showed the roll's round side, which read as a prize medal.)"""
    b = Builder()
    b.cyl((0, 0, -0.78), 1.0, 0.24, "spa_cream", segments=28)                           # the spool's foot,
    b.cyl((0, 0, 0), 0.76, 1.34, "coat_star", segments=28)                              # the wound ribbon
    for z in (-0.24, 0.24):
        b.cyl((0, 0, z), 0.78, 0.05, "eye_gold", segments=28, bevel=False)              # (its turns)
    b.cyl((0, 0, 0.78), 1.0, 0.24, "spa_cream", segments=28)                            # and the spool's top
    b.cyl((0, 0, 0.91), 0.3, 0.04, "eye_gold", segments=16, bevel=False)                # with its hole
    lean = Matrix.Rotation(math.radians(-9), 3, "Y")                                     # the tail, hanging down
    top = Vector((0.5, -0.74, 0.3))

    def tail(c, pts):
        b.prism(tuple(top + lean @ Vector(c)), pts, 0.2, "coat_star", bevel=False, rot=lean @ Matrix.Rotation(
            math.radians(90), 3, "X"))

    w = 0.3
    tail((0, 0, -0.6), [(-w, -0.75), (w, -0.75), (w, 0.75), (-w, 0.75)])
    tail((0, 0, -1.5), [(-w, 0.16), (-w, -0.42), (0.0, 0.0), (0.0, 0.16)])               # the V cut: two points
    tail((0, 0, -1.5), [(0.0, 0.16), (0.0, 0.0), (w, -0.42), (w, 0.16)])
    _twinkle(b, -0.36, -0.8, 0.3, 0.24)
    return _fin(b, "SupplyRibbon", mat)


def supply_bomb(mat):
    """Catnip Bubble Bomb (the next customer brings a rare cat): a lilac bath ball fizzing in a puddle of suds, with
    a cat's head pressed into it, a seam round its middle, a sprig of two catnip leaves on its shoulder and bubbles
    coming off it. A ball of soap, so no fuse and no spark. (The first draft's leaves stood on top with a stalk,
    which made a plum of it.)"""
    b = Builder()
    b.sphere((0, 0, 0), 1.12, "pastel_lilac", segments=32, rings=20)                    # the ball
    b.cyl((0, 0, 0), 1.14, 0.08, "coat_lilac", segments=32, bevel=False, rot=(math.radians(14), "Y"))   # its seam
    b.cyl((0, -1.1, -0.08), 0.42, 0.2, "velvet_lilac", segments=20, bevel=False, rot=X, scale=(1.12, 1, 0.9))
    for sx in (-1, 1):                                                                   # the cat's head: its ears
        b.prism((sx * 0.31, -1.08, 0.3), [(-0.19, -0.16), (0.19, -0.16), (sx * 0.1, 0.2)], 0.2, "velvet_lilac",
                bevel=False, rot=X)
    for dx, deg in ((-0.2, 62), (0.14, 18)):                                            # the catnip sprig
        b.sphere((-0.78 + dx, -0.5, 0.92 + abs(dx) * 0.4), 0.47, "leaf_green", segments=14, rings=8,
                 scale=(0.6, 0.3, 1.0), rot=(math.radians(deg), "Y"))
    for x, y, r in ((-0.95, -0.5, 0.42), (-0.3, -0.75, 0.46), (0.45, -0.7, 0.44), (1.05, -0.4, 0.38)):
        b.sphere((x, y, -1.0), r, "foam", segments=16, rings=10, scale=(1, 1, 0.8))     # the suds it sits in
    _bubble(b, 1.3, -0.2, 0.7, 0.3)
    _bubble(b, 1.52, -0.2, 0.12, 0.17)
    _bubble(b, 0.96, -0.2, 1.18, 0.16)
    return _fin(b, "SupplyBomb", mat)


# --- camera mode (#2795): the Time of day choices and the Zoom row in Settings, which drew emoji (PR 2794) ---
# A child picks the sky by picture alone, so each time is its own colour and shape: Sun a whole gold sun, Dusk an
# orange sun half sunk behind a flat lilac horizon, Moon a butter crescent on its own, Auto the day and night badge with two
# arrows turning round it, Zoom a magnifier with a plus.

def _strip(b, outer, inner, y, depth, swatch):
    """A curved band as quads between two lines of (x, z) points, each quad its own small prism, for a shape no
    one centre can see all of (a crescent, an arc)."""
    for i in range(len(outer) - 1):
        quad = [outer[i], outer[i + 1], inner[i + 1], inner[i]]
        cx = sum(p[0] for p in quad) / 4
        cz = sum(p[1] for p in quad) / 4
        pts = [(x - cx, z - cz) for x, z in quad]
        if (pts[1][0] - pts[0][0]) * (pts[2][1] - pts[0][1]) - (pts[1][1] - pts[0][1]) * (pts[2][0] - pts[0][0]) < 0:
            pts.reverse()                          # counter-clockwise for the prism
        b.prism((cx, y, cz), pts, depth, swatch, rot=X)


def _arc(cx, cz, r, a0, a1, n):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cz + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def _sun(b, x, y, z, r, rays=8, face="coat_star", ray="eye_amber", depth=0.4, ray_len=0.5, glint=True):
    """A round sun: a fat disc, a paler face set into it and `rays` short fat rays around it."""
    b.cyl((x, y, z), r, depth, face, segments=32, rot=X)
    b.cyl((x, y - depth / 2 - 0.02, z), r * 0.74, 0.05, "coat_star_light", segments=28, bevel=False, rot=X)
    for i in range(rays):
        a = math.radians(90 + 360 * i / rays)
        d = r + 0.14 + ray_len / 2
        rp = Matrix.Rotation(math.radians(90), 3, "X") @ Matrix.Rotation(a - math.radians(90), 3, "Z")
        b.prism((x + d * math.cos(a), y + 0.06, z + d * math.sin(a)),
                [(-0.2 * r, -ray_len / 2), (0.2 * r, -ray_len / 2), (0.07 * r, ray_len / 2), (-0.07 * r, ray_len / 2)],
                depth * 0.7, ray, bevel=True, rot=rp)
    if glint:
        b.cyl((x - 0.4 * r, y - depth / 2 - 0.05, z + 0.4 * r), 0.14 * r, 0.03, "foam", segments=12, bevel=False,
              rot=X, scale=(1.5, 1, 1))


def _moon(b, x, y, z, r, depth, swatch="pastel_butter", n=20):
    """A fat crescent, horns to the right: the space between the full circle and a circle set off to the right. The
    horns stop a little short of where the circles cross, so no quad is a sliver (slivers rendered dark)."""
    off, ri = 0.5 * r, 0.86 * r
    horn = math.degrees(math.acos((r * r - ri * ri + off * off) / (2 * off * r))) + 7   # past where the circles cross
    outer, inner = [], []
    for i in range(n + 1):                         # from the top horn round the left to the bottom horn
        a = math.radians(horn + (360 - 2 * horn) * i / n)
        ox, oz = r * math.cos(a), r * math.sin(a)
        outer.append((x + ox, z + oz))
        # the inner edge: the offset circle's left side at the same height, never past the outer circle's right
        right = math.sqrt(max(r * r - oz * oz, 0.0))
        ix = off - math.sqrt(ri * ri - oz * oz) if abs(oz) < ri else right
        inner.append((x + min(ix, right), z + oz))
    _strip(b, outer, inner, y, depth, swatch)


def sky_sun(mat):
    """Day: a fat gold sun with eight rays and a glint. No face, so it is a sun and not a flower."""
    b = Builder()
    _sun(b, 0, 0, 0, 1.0, rays=8, ray_len=0.55)
    return _fin(b, "Sun", mat)


def sky_dusk(mat):
    """Dusk: an orange sun half sunk behind a flat lilac horizon, its upper rays still out, and its glow in two
    pale streaks on the horizon. Flat, not hills: round hills under a sun read as clouds (cloudy, not evening)."""
    b = Builder()
    r = 0.95
    b.cyl((0, 0.1, 0.0), r, 0.36, "fur_marmalade", segments=32, rot=X)                   # the low sun
    b.cyl((0, -0.1, 0.0), r * 0.72, 0.05, "lamp_warm", segments=28, bevel=False, rot=X)
    for deg in (25, 60, 90, 120, 155):                                                   # its upper rays
        a = math.radians(deg)
        rp = Matrix.Rotation(math.radians(90), 3, "X") @ Matrix.Rotation(a - math.radians(90), 3, "Z")
        d = r + 0.42
        b.prism((d * math.cos(a), 0.14, d * math.sin(a)), [(-0.17, -0.24), (0.17, -0.24), (0.06, 0.24), (-0.06, 0.24)],
                0.26, "eye_copper", bevel=True, rot=rp)
    b.box((0, -0.3, -0.5), (3.3, 0.5, 1.0), "velvet_lilac")                             # the horizon, flat across
    b.box((0, -0.58, -0.12), (3.0, 0.06, 0.16), "coat_lilac", bevel=False)               # its light top edge
    b.box((-0.5, -0.58, -0.5), (1.4, 0.06, 0.12), "coat_lilac", bevel=False)             # and the sun's glow on it
    b.box((0.4, -0.58, -0.76), (0.9, 0.06, 0.1), "coat_lilac", bevel=False)
    return _fin(b, "Dusk", mat)


def sky_moon(mat):
    """Night: a butter crescent and two little gold stars by its horns."""
    b = Builder()
    _moon(b, 0, 0, 0, 1.2, 0.42)
    b.star((0.85, -0.05, 0.62), 0.34, 0.15, 0.22, "coat_star", rot=X)
    b.star((1.1, -0.05, -0.32), 0.22, 0.1, 0.18, "coat_star", rot=X)
    return _fin(b, "Moon", mat)


def sky_auto(mat):
    """Auto: day and night take turns. A round badge, its upper left a day sky with a small sun and its lower right a
    night sky with a small moon, and two fat mint arrows chasing each other round its rim."""
    b = Builder()
    r = 1.0
    day = [(0, 0)] + _arc(0, 0, r, 45, 225, 16)
    b.prism((0, 0, 0), [(x, z) for x, z in day[1:]], 0.3, "spa_sky", rot=X)              # the day half
    night = _arc(0, 0, r, 225, 405, 16)
    b.prism((0, 0.0, 0), night, 0.3, "galaxy_blue", rot=X)                                # the night half
    _sun(b, -0.38, -0.2, 0.36, 0.26, rays=8, depth=0.14, ray_len=0.16, glint=False)
    _moon(b, 0.42, -0.2, -0.36, 0.34, 0.14, n=10)
    for start in (100, 280):                                                              # the two arrows
        _strip(b, _arc(0, 0, 1.42, start - 125, start, 14), _arc(0, 0, 1.12, start - 125, start, 14), -0.05, 0.3,
               "bow_mint")
        a = math.radians(start)
        tip = math.radians(start + 30)
        head = [(1.62 * math.cos(a), 1.62 * math.sin(a)), (1.27 * math.cos(tip), 1.27 * math.sin(tip)),
                (0.92 * math.cos(a), 0.92 * math.sin(a))]
        cx, cz = sum(p[0] for p in head) / 3, sum(p[1] for p in head) / 3
        b.prism((cx, -0.05, cz), [(px - cx, pz - cz) for px, pz in head], 0.3, "bow_mint", rot=X)
    return _fin(b, "SkyAuto", mat)


def zoom(mat):
    """Zoom: a magnifier, a fat sky blue rim round pale glass with a cream plus, and a wooden handle down to the right."""
    b, k = Builder(), Builder()
    b.ring((-0.25, 0, 0.25), 1.0, 0.3, 0.4, "bow_sky", segments=32, rot=X)                # the rim
    b.cyl((-0.25, 0.04, 0.25), 0.74, 0.16, "pastel_sky", segments=32, bevel=False, rot=X)  # the glass
    b.box((-0.25, -0.1, 0.25), (0.8, 0.08, 0.22), "spa_cream", bevel=False)               # the plus, its bars at
    b.box((-0.25, -0.13, 0.25), (0.22, 0.08, 0.8), "spa_cream", bevel=False)              # two depths (no shared face)
    b.cyl((-0.62, -0.1, 0.62), 0.11, 0.03, "foam", segments=12, bevel=False, rot=X, scale=(1.5, 1, 1))
    lean = Matrix.Rotation(math.radians(-45), 3, "Y")
    b.box((0.72, 0, -0.72), (0.34, 0.34, 0.4), "spa_cream", rot=lean)                    # the collar
    b.box((1.12, 0, -1.12), (0.42, 0.42, 0.86), "caramel_wood", rot=lean)                # the handle
    return _fin(b, "Zoom", mat)


# -- the last twelve emoji (#3050) -------------------------------------------------------------------------------
# Eight names still drew a system emoji on live. Each is one plain shape in the set's build, checked at 48 and 28 px
# and as a black silhouette: no hands, no knob on top, no skin-tone field, no words.

def _up(deg):
    """Stands a flat shape up (faces -Y) and turns it `deg` degrees anticlockwise in the picture's plane."""
    return Matrix.Rotation(math.radians(90), 3, "X") @ Matrix.Rotation(math.radians(deg), 3, "Z")


def clock(mat):
    """Wait times (#3050, was a stopwatch emoji): a round mint clock with a cream rim, a white face, a green wedge of
    time left and two fat ink hands, on two short wide feet. A plain round clock, so nothing sticks up on top (a
    stopwatch's crown is the knob the image gate fails)."""
    b, k = Builder(), Builder()
    r = 1.2
    b.cyl((0, 0, 0), r + 0.16, 0.5, "spa_cream", segments=36, rot=X)                       # the rim
    b.cyl((0, -0.08, 0), r, 0.5, "spa_mint", segments=36, rot=X)                           # the case
    b.cyl((0, -0.34, 0), r - 0.22, 0.06, "foam", segments=36, bevel=False, rot=X)          # the face
    wedge = [(0.0, 0.0)] + [((r - 0.3) * math.sin(math.radians(a)), (r - 0.3) * math.cos(math.radians(a)))
                            for a in range(0, 125, 15)]
    b.prism((0, -0.39, 0), wedge, 0.04, "rarity_uncommon", rot=X)                         # the time left
    for sx in (-1, 1):                                                                    # the feet
        b.box((sx * 0.72, 0.0, -r - 0.08), (0.56, 0.4, 0.3), "spa_cream")
    for a in range(0, 360, 90):                                                           # four hour marks
        k.box((0.82 * math.sin(math.radians(a)), -0.44, 0.82 * math.cos(math.radians(a))), (0.12, 0.04, 0.12),
              "coat_inky", bevel=False)
    k.box((0, -0.46, 0.3), (0.14, 0.04, 0.66), "coat_inky", bevel=False)                  # the long hand, up
    k.box((0.24, -0.47, 0), (0.56, 0.04, 0.14), "coat_inky", bevel=False)                 # the short hand, right
    k.cyl((0, -0.48, 0), 0.12, 0.04, "coat_inky", segments=14, bevel=False, rot=X)
    b.cyl((-0.62, -0.42, 0.62), 0.13, 0.03, "foam", segments=12, bevel=False, rot=X, scale=(1.6, 1, 1))
    return _fin(b, "Clock", mat, ink=k)


def bolt(mat):
    """Quick (#3050, was a lightning emoji): one fat gold lightning bolt with a paler bolt set into its face and the
    set's twinkle. Two convex pieces, so its edge stays clean."""
    b = Builder()
    top = [(-0.15, 1.5), (-0.95, -0.05), (0.15, -0.05), (0.85, 1.5)]                       # the upper slab
    low = [(-0.35, 0.25), (0.85, 0.25), (-0.4, -1.55)]                                      # the lower spike
    b.prism((0, 0, 0), top, 0.5, "fur_golden", bevel=True, rot=X)
    b.prism((0, 0.04, 0), low, 0.42, "fur_golden", bevel=True, rot=X)                      # a hair behind the slab
    b.prism((0.0, -0.27, 0.2), [(x * 0.55, (zz - 0.45) * 0.55 + 0.25) for x, zz in top], 0.04, "coat_star_light",
            rot=X)                                                                          # a paler slab on top only
    _twinkle(b, 0.95, -0.35, 1.1, 0.28)
    return _fin(b, "Bolt", mat)


def hotel(mat):
    """The Cat Hotel (#3050, was a bed emoji): a cat's overnight stay. A round lilac cat bed, its thick rim round a
    cream cushion and a little pink pillow, under a butter crescent moon and two gold stars. Low and wide."""
    b = Builder()
    b.cyl((0, 0, 0.2), 1.6, 0.4, "velvet_lilac", segments=36, scale=(1, 0.8, 1))           # the bed's base
    b.ring((0, 0, 0.55), 1.6, 0.5, 0.5, "coat_lilac", segments=36)                          # its soft rim
    b.cyl((0, 0, 0.5), 1.15, 0.3, "spa_cream", segments=32, scale=(1, 0.8, 1))             # the cushion
    b.box((-0.45, 0.3, 0.75), (0.9, 0.5, 0.3), "nose_bubblegum")                            # the pillow
    _moon(b, 0.45, 0.2, 2.1, 0.62, 0.3, swatch="pastel_butter", n=16)
    b.star((-0.75, 0.2, 2.25), 0.3, 0.14, 0.2, "coat_star", rot=X)
    b.star((1.5, 0.2, 1.6), 0.2, 0.09, 0.16, "coat_star", rot=X)
    return _fin(b, "Hotel", mat)


def thank_you_heart(mat):
    """The Thank You card in the Shop (#3050, was a yellow heart emoji): a fat gold heart with a paler heart set into
    it, one glint and the set's twinkle, so it is a warm thank you and not the pink like Heart."""
    b = Builder()
    b.prism((0, 0, 0), _heart_pts(), 0.6, "fur_golden", bevel=True, rot=X)
    b.prism((0.02, -0.32, -0.05), [(x * 0.72, z * 0.72) for x, z in _heart_pts()], 0.04, "coat_star_light", rot=X)
    b.cyl((-0.52, -0.36, 0.42), 0.17, 0.03, "foam", segments=12, bevel=False, rot=X, scale=(1.5, 1, 1))
    _twinkle(b, 1.05, -0.45, 0.95, 0.32)
    return _fin(b, "ThankYouHeart", mat)


def gacha_shard(mat):
    """A snow globe shard (#3050, was a gem emoji): three ice crystals of six flat sides, each a straight body with a
    sharp point, fanned out from a little snow mound (the middle one tall and pale blue, the side ones lilac and sky,
    leaning well apart so each reads on its own), and a twinkle. Sharp tips, never a rounded stub."""
    b = Builder()
    b.sphere((0, 0, 0.1), 1.45, "foam", segments=24, rings=12, scale=(1, 0.7, 0.3))         # the snow mound
    for x, lean, body, r, sw in ((-0.72, -34, 0.8, 0.36, "coat_lilac"), (0.0, 0, 1.25, 0.46, "pastel_sky"),
                                 (0.72, 34, 0.8, 0.36, "bow_sky")):
        rot = Matrix.Rotation(math.radians(lean), 3, "Y")
        base = Vector((x, -0.05 if x == 0 else 0.1, 0.1))
        c = base + rot @ Vector((0, 0, body / 2))
        b.cyl(tuple(c), r, body, sw, segments=6, bevel=False, rot=rot)                     # its body
        t = base + rot @ Vector((0, 0, body + r * 0.9))
        b.cyl(tuple(t), r, r * 1.8, sw, segments=6, radius2=0.02, bevel=False, rot=rot)     # its point
    b.box((-0.12, -0.48, 1.0), (0.1, 0.04, 0.8), "foam", bevel=False)                      # a glint on the middle one
    _twinkle(b, 1.2, -0.6, 2.2, 0.26)
    return _fin(b, "GachaShard", mat)


def build_bell(mat):
    """The tell me bell on a long build's pill (#3050, was a bell emoji): a fat gold bell tipped as if ringing, its
    clapper peeping out, and two short sky blue ring marks each side. No bow or holly: that is the Winter Bells
    currency, which this must not be mistaken for."""
    b = Builder()
    tip = Matrix.Rotation(math.radians(-14), 3, "Y")
    def at(p):
        return tuple(tip @ Vector(p))
    b.sphere(at((0, 0, 1.62)), 0.66, "gold_light", segments=18, rings=10, scale=(1.0, 1.0, 0.9))
    b.cyl(at((0, 0, 1.0)), 1.02, 1.3, "gold_light", segments=18, radius2=0.64, rot=tip)
    b.cyl(at((0, 0, 0.36)), 1.18, 0.26, "gold_mid", segments=20, rot=tip)
    b.sphere(at((0, -0.2, 0.18)), 0.3, "gold_mid", segments=12, rings=8)
    b.sphere(at((-0.3, -0.6, 1.25)), 0.12, "foam", segments=10, rings=6, scale=(1.0, 0.5, 1.8))
    for sx in (-1, 1):                                                                        # the ring marks
        for dz, ln in ((0.35, 0.5), (-0.25, 0.42)):
            b.box((sx * 1.75, -0.2, 1.0 + dz), (ln, 0.2, 0.16), "bow_sky", rot=_up(sx * (25 if dz > 0 else -25)))
    return _fin(b, "BuildBell", mat)


def pencil(mat):
    """Rename (#3050, was a pencil emoji): a cream name tag with a mint band and a fat butter pencil laid across it
    corner to corner, its wood tip and dark lead down at the right, a pink eraser up at the left. Lying on the tag,
    never standing on its own."""
    b = Builder()
    b.box((0, 0.25, -0.2), (2.6, 0.24, 1.7), "spa_cream")                                   # the name tag
    b.box((0, 0.1, 0.42), (2.6, 0.1, 0.36), "bow_mint", bevel=False)                       # its band
    for x in (-0.7, 0.1):                                                                   # two lines to fill in
        b.box((x + 0.3, 0.1, -0.35 - (0.35 if x > 0 else 0.0)), (1.1, 0.06, 0.1), "rarity_common", bevel=False)
    lean = Matrix.Rotation(math.radians(40), 3, "Y")
    def on(t):                                                                              # a point along the pencil
        return tuple(lean @ Vector((t, 0, 0)) + Vector((0.05, -0.3, -0.05)))
    b.cyl(on(0.0), 0.3, 2.2, "fur_golden", segments=6, rot=lean @ Matrix.Rotation(math.radians(90), 3, "Y"))
    b.cyl(on(1.35), 0.3, 0.5, "treat_tan", segments=6, radius2=0.1,
          rot=lean @ Matrix.Rotation(math.radians(90), 3, "Y"))                             # the wood tip
    b.cyl(on(1.68), 0.1, 0.18, "coat_inky", segments=6, radius2=0.02,
          rot=lean @ Matrix.Rotation(math.radians(90), 3, "Y"))                             # the lead
    b.cyl(on(-1.2), 0.31, 0.2, "metal", segments=12, rot=lean @ Matrix.Rotation(math.radians(90), 3, "Y"))
    b.cyl(on(-1.5), 0.3, 0.42, "nose_bubblegum", segments=12,
          rot=lean @ Matrix.Rotation(math.radians(90), 3, "Y"))                             # the eraser
    return _fin(b, "Pencil", mat)


def _badge(b, swatch, r=1.3):
    """A round badge with a cream rim, standing up and facing the camera."""
    b.cyl((0, 0.06, 0), r + 0.16, 0.36, "spa_cream", segments=36, rot=X)
    b.cyl((0, 0, 0), r, 0.36, swatch, segments=36, rot=X)


def skip(mat):
    """Skip (#3050, was a media glyph): a round lilac badge with two fat cream arrows and a bar, pointing right."""
    b = Builder()
    _badge(b, "velvet_lilac")
    arrow = [(-0.34, -0.5), (0.34, 0.0), (-0.34, 0.5)]
    for dx in (-0.52, 0.06):
        b.prism((dx, -0.24, 0), arrow, 0.16, "spa_cream", bevel=True, rot=X)
    b.box((0.58, -0.24, 0), (0.2, 0.16, 1.0), "spa_cream")
    b.cyl((-0.72, -0.22, 0.72), 0.13, 0.03, "foam", segments=12, bevel=False, rot=X, scale=(1.6, 1, 1))
    return _fin(b, "Skip", mat)


def shuffle(mat):
    """Shuffle (#3050, was a media glyph): a round blue badge with two fat white arrows crossing, both pointing right,
    one in front of the other, each head set on the end of its shaft."""
    b = Builder()
    _badge(b, "rarity_rare")
    for ang, y in ((36, -0.24), (-36, -0.44)):                                              # up-right, then down-right
        c, sn = math.cos(math.radians(ang)), math.sin(math.radians(ang))
        mid = -0.25
        b.box((mid * c, y, mid * sn), (1.3, 0.16, 0.26), "foam", rot=Matrix.Rotation(math.radians(-ang), 3, "Y"))
        h = 0.4 + 0.2
        b.prism((h * c, y, h * sn), [(-0.2, -0.38), (0.36, 0.0), (-0.2, 0.38)], 0.16, "foam", bevel=True,
                rot=_up(ang))
    return _fin(b, "Shuffle", mat)


def stuck(mat):
    """Feedback: something is hard (#3889). The quest cat's head having a hard time: brows up in the middle, a small
    frown and a big blue drop of sweat at its temple. No question mark (the image gate fails words and signs).
    Checked at 48, 28 and 24 px."""
    b, k = Builder(), Builder()
    _quest_cat(b, k)
    for sx in (-1, 1):                                                                   # the worried brows
        k.box((sx * 0.42, -0.86, 1.42), (0.44, 0.05, 0.12), "coat_inky", bevel=False, rot=(math.radians(sx * 24), "Y"))
        k.box((sx * 0.13, -0.9, 0.46), (0.3, 0.05, 0.11), "coat_inky", bevel=False,      # the frown, two strokes
              rot=(math.radians(sx * 32), "Y"))
    r, cx, cz = 0.38, 1.36, 1.02
    pts = [(0.0, 0.92)]
    for i in range(17):                                                                  # the drop, as the Wet need's
        t = math.radians(152 + (388 - 152) * i / 16)
        pts.append((r * math.cos(t), r * math.sin(t)))
    b.prism((cx, -0.62, cz), pts, 0.36, "water", bevel=True, rot=X)
    b.cyl((cx - 0.14, -0.83, cz - 0.04), 0.08, 0.04, "foam", segments=10, bevel=False, rot=X, scale=(1, 1, 1.7))
    return _fin(b, "Stuck", mat, ink=k)


def bug(mat):
    """Feedback: I found a bug (#3889). A red ladybug walking, seen from the side: a low wide dome with ink spots, a
    dark head with one big eye, two feelers and three short feet. Low and wide on purpose: from above it is a round
    body with a knob on top, a shape the image gate fails. Checked at 48, 28 and 24 px."""
    b, k = Builder(), Builder()
    n, rx, rz = 20, 1.4, 1.42
    dome = [(rx * math.cos(math.pi * i / n), rz * math.sin(math.pi * i / n)) for i in range(n + 1)]
    b.prism((0.2, 0, 0.3), dome, 1.0, "shirt_red", bevel=True, rot=X)                    # the wing case
    b.box((0.2, 0, 0.32), (2.56, 0.86, 0.16), "fur_indigo")                              # its belly
    b.sphere((-1.18, -0.05, 0.72), 0.66, "fur_indigo", segments=18, rings=12, scale=(1.0, 0.8, 1.0))   # the head
    b.cyl((-1.36, -0.6, 0.84), 0.27, 0.08, "foam", segments=16, bevel=False, rot=X)      # its eye
    k.cyl((-1.42, -0.66, 0.82), 0.14, 0.05, "coat_inky", segments=14, bevel=False, rot=X)
    for x, z, r in ((-0.22, 1.2, 0.24), (0.5, 1.12, 0.29), (0.18, 0.62, 0.22), (1.06, 0.66, 0.22)):      # the spots
        k.cyl((x, -0.53, z), r, 0.05, "coat_inky", segments=18, bevel=False, rot=X)
    for x in (-0.6, 0.2, 1.0):                                                           # the feet
        b.box((x, -0.1, 0.12), (0.3, 0.6, 0.46), "fur_indigo")
    for x, lean in ((-1.3, -30), (-0.98, 4)):                                            # the feelers
        a = math.radians(lean)
        b.box((x + 0.3 * math.sin(a), -0.1, 1.36 + 0.3 * math.cos(a)), (0.13, 0.13, 0.7), "fur_indigo",
              bevel=False, rot=(a, "Y"))
        b.sphere((x + 0.66 * math.sin(a), -0.1, 1.36 + 0.66 * math.cos(a)), 0.15, "fur_indigo", segments=10, rings=8)
    return _fin(b, "Bug", mat, ink=k)


def idea(mat):
    """Feedback: I have an idea (#3889). A fat gold light bulb, lit, on a grey blue screw cap, with five short rays
    round its top. The rays keep it from reading as a balloon and break up its outline. Checked at 48, 28 and
    24 px."""
    b = Builder()
    cz, r = 1.5, 0.98
    b.sphere((0, 0, cz), r, "coat_star", segments=24, rings=16, scale=(1.0, 0.8, 1.0))   # the glass
    b.prism((0, 0, 0.72), [(-0.74, 0.3), (-0.46, -0.3), (0.46, -0.3), (0.74, 0.3)], 0.8, "coat_star", bevel=True,
            rot=X)                                                                       # down to its neck
    for z, w in ((0.28, 1.06), (0.0, 0.94)):                                             # the screw cap, two bands
        b.box((0, 0, z), (w, 0.8, 0.25), "fur_blue")
    b.cyl((-0.38, -0.7, cz + 0.32), 0.17, 0.05, "foam", segments=12, bevel=False, rot=X, scale=(1, 1, 1.6))
    for deg in (-84, -42, 0, 42, 84):                                                    # the rays
        a = math.radians(deg)
        b.box((1.5 * math.sin(a), 0, cz + 1.5 * math.cos(a)), (0.26, 0.3, 0.5), "eye_amber", rot=(a, "Y"))
    return _fin(b, "Idea", mat, tilt=8)


BUILDERS = {                                       # name -> (builder, (yaw, pitch)[, outline px])
    "Sun": (sky_sun, (-10.0, 6.0)),                  # camera mode's Time of day and Zoom rows (#2795)
    "Dusk": (sky_dusk, (-10.0, 6.0)),
    "Moon": (sky_moon, (-10.0, 6.0)),
    "SkyAuto": (sky_auto, (-10.0, 6.0)),
    "Zoom": (zoom, (-14.0, 8.0)),
    "Index": (index, (22.0, 12.0)),
    "Settings": (settings, (-16.0, 8.0)),
    "Tools": (tools, (-24.0, 20.0)),
    "Helper": (helper, (-18.0, 10.0)),
    "Build": (build, (-14.0, 8.0)),
    "HelpersTeam": (helpers_team, (-16.0, 10.0)),    # the Helpers button (#1110, Derek picked it)
    "Camera": (camera, (-18.0, 12.0)),               # the small pictures (#251)
    "Paw": (paw, (-14.0, 8.0)),
    "Heart": (heart, (-14.0, 8.0)),
    "Gift": (gift, (-28.0, 22.0)),
    "Bell": (bell, (-18.0, 14.0)),                   # Winter Bells' currency (#2052)
    "Music": (music, (-14.0, 8.0)),
    "Speaker": (speaker, (-14.0, 8.0)),
    "Shake": (shake, (-14.0, 8.0)),
    "Sparkle": (sparkle, (-14.0, 8.0)),
    "Dice": (dice, (-30.0, 26.0)),
    "Check": (check, (-14.0, 8.0)),
    "Pointer": (pointer, (-10.0, 6.0)),
    "Star": (star, (-14.0, 8.0)),
    "Station": (station, (-14.0, 10.0)),
    "Quests": (quests, (-20.0, 12.0)),               # the menu buttons and cards of milestone 1 (#527)
    "Shop": (shop, (-22.0, 14.0)),
    "Pets": (pets, (-14.0, 8.0)),
    "Crate": (crate, (-28.0, 20.0)),
    "Drop": (drop, (-14.0, 20.0)),                    # the Drop pill (#2494), in place of the crate
    "Calendar": (calendar, (-12.0, 8.0)),            # the CatPass days left (#1883)
    "CatPassTicket": (catpass_ticket, (-14.0, 8.0)),  # the CatPass top bar button (#2565), in place of the paw
    "PassStar": (pass_star, (-12.0, 8.0)),            # a CatPass point (#3777, pawLess), in place of the paw
    "Finish": (finish, (-14.0, 8.0)),                # Finish now on CatPass credits and the build pill (#2464)
    "Bow": (bow, (-10.0, 6.0)),
    "Helpers": (helpers, (-18.0, 10.0)),
    "HeartOutline": (heart_outline, (-14.0, 8.0)),   # the like how-to's pictures (#869), no hands
    "TapDot": (tap_dot, (-10.0, 6.0)),
    "RingPuff": (ring_puff, (0.0, 0.0)),             # the hand pictures were removed 2026-11-27
    "PawHand": (paw_hand, (-10.0, 6.0)),             # the show-how hint's paw (#1704), in place of a hand
    "Leaf": (leaf, TINY_VIEW, TINY_OUTLINE),          # the Uncommon rarity gem (#1851)
    "Crown": (crown, TINY_VIEW, TINY_OUTLINE),       # the tiny pictures (#255)
    "Lock": (lock, TINY_VIEW, TINY_OUTLINE),
    "Mud": (mud, TINY_VIEW, TINY_OUTLINE),
    "Tangles": (tangles, TINY_VIEW, TINY_OUTLINE),
    "Wet": (wet, TINY_VIEW, TINY_OUTLINE),
    "Smell": (smell, TINY_VIEW, TINY_OUTLINE),       # the last two needs (wash steps, 2026-11-29)
    "Claws": (claws, TINY_VIEW, TINY_OUTLINE),
    "Sponge": (sponge, (-20.0, 14.0)),               # the wash steps' pictures (2026-11-29)
    "Brush": (brush, (-18.0, 10.0)),
    "Perfume": (perfume, (-12.0, 8.0)),
    "Odds": (odds, (-14.0, 8.0)),                    # odds before purchase (2026-11-30), in place of the dice
    "SupplyShampoo": (supply_shampoo, (-18.0, 10.0)),   # the four spa supplies (#1654)
    "SupplySoap": (supply_soap, (-20.0, 14.0)),
    "SupplyRibbon": (supply_ribbon, (-14.0, 8.0)),
    "SupplyBomb": (supply_bomb, (-14.0, 8.0)),
    "TabBuildings": (tab_buildings, (-22.0, 14.0)),  # the build menu's three tabs (#1716)
    "Home": (home, (-22.0, 14.0)),                    # the town map's Home button (#2126)
    "GachaGlobe": (gacha_globe, (-10.0, 8.0)),       # the Winter Bells snow globe (#2242)
    "TabDecor": (tab_decor, (-14.0, 8.0)),
    "TabUpgrades": (tab_upgrades, (-14.0, 8.0)),    # redrawn for #2718
    "Friends": (friends, (-12.0, 8.0)),              # the friend bonus circle (#2718)
    "QuestWash": (quest_wash, (-14.0, 10.0)),        # the quest rows' pictures (#1718)
    "QuestBow": (quest_bow, (-14.0, 8.0)),
    "QuestMuddy": (quest_muddy, (-14.0, 8.0)),
    "QuestStars": (quest_stars, (-14.0, 8.0)),
    "QuestEarly": (quest_early, (-14.0, 8.0)),
    "QuestSpecial": (quest_special, (-14.0, 8.0)),
    "Clock": (clock, (-12.0, 6.0)),                 # the last twelve emoji (#3050)
    "Bolt": (bolt, (-12.0, 6.0)),
    "Hotel": (hotel, (-14.0, 18.0)),
    "ThankYouHeart": (thank_you_heart, (-14.0, 8.0)),
    "GachaShard": (gacha_shard, (-14.0, 10.0)),
    "BuildBell": (build_bell, (-18.0, 12.0)),
    "Pencil": (pencil, (-12.0, 8.0)),
    "Skip": (skip, (-10.0, 6.0)),
    "Shuffle": (shuffle, (-10.0, 6.0)),
    "Stuck": (stuck, (-14.0, 8.0)),                  # the feedback choices (#3889); I love it is the Heart
    "Bug": (bug, (-10.0, 6.0)),
    "Idea": (idea, (-10.0, 6.0)),
}


def _lights():
    """A bright, even studio light from the upper left front, and a white world so the colours stay true."""
    for name in ("_IconKey", "_IconFill"):
        ob = bpy.data.objects.get(name)
        if ob:
            bpy.data.objects.remove(ob, do_unlink=True)
    key = bpy.data.lights.new("_IconKey", "SUN")
    key.energy, key.angle = 2.6, math.radians(10)
    ko = bpy.data.objects.new("_IconKey", key)
    ko.rotation_euler = (math.radians(55), 0, math.radians(-30))
    bpy.context.scene.collection.objects.link(ko)
    fill = bpy.data.lights.new("_IconFill", "SUN")
    fill.energy = 0.8
    fo = bpy.data.objects.new("_IconFill", fill)
    fo.rotation_euler = (math.radians(70), 0, math.radians(40))
    bpy.context.scene.collection.objects.link(fo)
    w = bpy.context.scene.world or bpy.data.worlds.new("World")
    bpy.context.scene.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (1, 1, 1, 1)
    bg.inputs["Strength"].default_value = 0.7


def _camera(objs, view):
    """Orthographic, looking at the model's front (-Y) turned `yaw` degrees about the up axis and tilted `pitch`
    degrees down, framing every vertex with PAD around."""
    yaw, pitch = view
    cd = bpy.data.cameras.get("_IconCam") or bpy.data.cameras.new("_IconCam")
    cam = bpy.data.objects.get("_IconCam") or bpy.data.objects.new("_IconCam", cd)
    if cam.name not in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.link(cam)
    cd.type = "ORTHO"
    cd.clip_start, cd.clip_end = 0.01, 100.0
    cam.rotation_euler = (math.radians(90 - pitch), 0, math.radians(yaw))
    bpy.context.view_layer.update()
    R = cam.rotation_euler.to_matrix()
    right, up, fwd = R @ Vector((1, 0, 0)), R @ Vector((0, 1, 0)), R @ Vector((0, 0, -1))
    pts = [ob.matrix_world @ v.co for ob in objs for v in ob.data.vertices]
    us, vs = [p.dot(right) for p in pts], [p.dot(up) for p in pts]
    cu, cv = (max(us) + min(us)) / 2, (max(vs) + min(vs)) / 2
    cd.ortho_scale = max(max(us) - min(us), max(vs) - min(vs)) * (1 + 2 * PAD)
    cam.location = right * cu + up * cv + fwd * (min(p.dot(fwd) for p in pts) - 10.0)
    bpy.context.scene.camera = cam


def _outline(path, colour, width):
    """Paint a solid outline of `width` pixels behind the picture, from its alpha."""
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
    out = np.empty_like(px)
    k = a[:, :, None]
    out[:, :, :3] = px[:, :, :3] * k + np.array(colour, dtype=np.float32) * (1 - k)
    out[:, :, 3] = grown
    img.pixels.foreach_set(out.ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def render_icon(name, mat, out, samples=64):
    build, view, *rest = BUILDERS[name]
    outline = rest[0] if rest else OUTLINE
    common.hide_all_meshes()
    objs = build(mat)
    common.show(objs)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x = sc.render.resolution_y = SIZE
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    fl = bpy.data.objects.get("_PreviewFloor")
    if fl:
        fl.hide_render = True
    _lights()
    _camera(objs, view)
    os.makedirs(out, exist_ok=True)
    path = os.path.join(out, "CleanACat_Icon_Hud_" + name + ".png")
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    _outline(path, INK, outline)
    for ob in objs:
        bpy.data.objects.remove(ob, do_unlink=True)
    return path


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    out = argv[0]
    only = argv[argv.index("--only") + 1].split(",") if "--only" in argv else list(BUILDERS)
    common.reset_scene()
    png = os.path.join(HERE, "..", "exports", palette.TEXTURE_NAME + ".png")
    mat = common.palette_material(png)
    for name in only:
        print("icon:", render_icon(name, mat, out))


if __name__ == "__main__":
    main()
