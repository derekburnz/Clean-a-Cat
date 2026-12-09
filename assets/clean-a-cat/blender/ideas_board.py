"""The Ideas board (issue 2347; Design's cat-cafe-stations.md, pick 11): a wooden board on two posts with a
THANK YOU header, an idea bulb on top, a shelf with two potted plants and a flower planter at each foot.

Ported from Derek's Catch a Cat Cafe Thank You board (derekburnz/Cat-Cafe, assets/cat-cafe/blender/thanksboard.py,
`CatCafe_Street_ThanksBoard`, 179 parts): the same two posts with feet and gold paw finials, the frame round a
cream face, the header plank reading THANK YOU over FOR THE IDEAS! between two paw prints, the idea bulb on a
gold stand, the ledge with two pot plants, the planters, and from behind a planked back with a painted heart and
paw. It replaces our first board (#1767: a frame under a little roof, 20 parts) under the same name, so the game
places it with no code change.

  CleanACat_Prop_IdeasBoard    the board. Pivot on the ground under its middle, the front (-Z in Roblox) toward
                               the players. 9.6 studs wide with its planters, 1.7 deep, 10 high. It stands 0.9
                               behind the pivot at most: the street's `IdeasBoardSpot` is 1.2 studs from the curb,
                               so the back stays on the pavement.
    `_Screen`                  the face: a child Model holding one part named Screen, 5.4 by 5 studs, its Front
                               (-Z) face looking at the player and nothing in front of it. BoardController puts
                               its SurfaceGui here at 90 px a stud. The first board's face was 5.4 by 2.92 (486 by
                               263 px); the drawing with three updates, the next update line and six ideas is 426
                               px tall (BoardView.draw at a 66 px picture), so this face is 450 px tall and the
                               same width.
    `_Bulb_Glow`               the idea bulb (Neon).
    `_Flowers`                 the flowers on the planters' bushes.
    `_Barrier`                 invisible solid boxes (CanQuery off: the camera and taps pass through): a slab
                               inside the board behind the Screen's face, from the ground to the header, and one
                               in each planter. Every visible part is walk-through, so these are all a player
                               collides with, and nobody walks under or through the board.

  Attachments, in the main object's biggest part:
    PromptAnchor   in front of the middle of the face, 3 studs up: where a prompt or a ring's card hangs
    BangAnchor     2 studs over the bulb, for the shared red "!" (UI/Components/ReadyBang)
    CatSeat        on the header's moulding at the viewer's right of the bulb, for a cat that may lie there later
  Root attributes: ScreenWidth, ScreenHeight.

What changed from Cat Cafe's build, and why:
  * one face where theirs has two (What's new over the credits): our board draws both lists on one SurfaceGui
  * our size: theirs is built at twice its drawing (31 studs tall, read from 80 studs off); ours stands by the
    Codes stand on the pavement and is as tall as it
  * our colours: caramel wood with mint feet and cream caps, a lilac header plank with ink letters, bubblegum
    planters and pots, a butter bulb
  * five balls where theirs has 23 (the bulb, two pot plants, two bushes): the finial paws, the paw prints and
    the heart are short cylinders and blocks (a ball is about 430 triangles in Roblox, a cylinder 90, a block 12)
  * the pot plants stand in front of the posts, not in front of the face's bottom corners
  * a pencil and three idea notes on the shelf
  * invisible boxes do the colliding instead of the frame and posts
  * every flat painted piece has its own depth, front and back, so no two faces share a plane
"""

import math

from mathutils import Matrix, Vector

import rbx_export
from common import RB, text_width
from stations import _tris

NAME = "CleanACat_Prop_IdeasBoard"
rbx_export.MODEL_PROPS["_IdeasBoard"] = {"ModelStreamingMode": "Atomic"}   # the Screen is there whenever the board is

# colours (palette.py swatches)
WOOD, PANEL, CREAM, WHITE, INK, GOLD = "caramel_wood", "treat_tan", "spa_cream", "offwhite", "fur_ink", "rarity_legend"
PINK, MINT, SKY, BUTTER, LILAC = "spa_bubblegum", "spa_mint", "spa_sky", "pastel_butter", "pastel_lilac"
LEAF, SOIL, STEEL, STEEL2 = "leaf_green", "mud", "fur_grey", "fur_slate"

# Roblox studs from the pivot: x across (a player facing the board has +x at their left), y up, z away from them
W, H = 5.4, 5.0             # the Screen (BoardController: 486 x 450 px at 90 px a stud)
Y0 = 1.9                    # the Screen's bottom: its middle at a standing player's eye line
FZ = -0.15                  # the Screen's front face
F = 0.32                    # the frame's width round the Screen
HX = W / 2 + F              # the frame's outer half width
HY = Y0 + H + F             # the frame's top
HEAD = 1.5                  # the header plank over the frame
TOP = HY + HEAD
FRONT, BACK = -0.3, 0.3     # the frame's front and back faces
PLANK_Z, PLANK_B = -0.4, 0.36   # the header plank's front and back faces
MOULD = 0.14                # the cream moulding on the plank
PW = 0.46                   # a post's width; the posts lap 0.02 onto the frame's sides
POST_X = HX - 0.02 + PW / 2     # a post's middle
POST_OUT = HX - 0.02 + PW       # and its outer face
FOOT_OUT = POST_OUT + 0.08
BIG, SMALL = 0.11, 0.075    # a letter pixel of THANK YOU and of FOR THE IDEAS!
LEDGE_Y = Y0 - 0.12         # the shelf's top
POT = 1.2                   # a planter's width
POT_X = FOOT_OUT + POT / 2  # a planter's middle: it stands against the post's foot
BULB_R = 0.44
STAND_Y = TOP + MOULD       # the bulb's stand sits on the moulding
BULB_Y = STAND_Y + 0.16 + 0.3 - 0.08 + BULB_R * 0.8     # the bulb's middle: its foot is in the screw base
SEAT = (-1.9, TOP + MOULD, 0.0)


def _rz(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Z")


def _paw(b, x, y, z, s, swatch, out):
    """A paw print of short cylinders on a face at depth z, 0.01 into it; `out` is -1 on a front face (toward the
    players) and 1 on a back face."""
    zc = z + out * 0.025
    b.cyl((x, y - 0.06 * s, zc), 0.2 * s, 0.07, swatch, axis="Z", segments=10)
    for dx, dy in ((-0.2, 0.16), (-0.07, 0.25), (0.07, 0.25), (0.2, 0.16)):
        b.cyl((x + dx * s, y + dy * s, zc), 0.07 * s, 0.07, swatch, axis="Z", segments=8)


def _block_paw(b, x, y, z0, z1, s, swatch):
    """A paw print of blocks from depth z0 to z1: a pad and four toes."""
    b.span((x - 0.2 * s, y - 0.24 * s, z0), (x + 0.2 * s, y + 0.06 * s, z1), swatch)
    for dx, dy in ((-0.25, 0.17), (-0.085, 0.27), (0.085, 0.27), (0.25, 0.17)):
        b.span((x + (dx - 0.07) * s, y + (dy - 0.07) * s, z0), (x + (dx + 0.07) * s, y + (dy + 0.07) * s, z1), swatch)


def _posts(b):
    """Two posts, each standing in a mint foot, under a cream cap with a gold paw on it."""
    for s in (-1, 1):
        x0, x1 = sorted((s * (HX - 0.02), s * POST_OUT))
        cx = (x0 + x1) / 2
        b.span((x0, 0.2, -PW / 2), (x1, TOP + 0.25, PW / 2), WOOD)                         # standing in its foot
        b.span((x0 - 0.08, 0, -0.8), (x1 + 0.08, 0.26, 0.8), MINT)                         # foot
        b.span((x0 - 0.07, TOP + 0.25, -0.3), (x1 + 0.07, TOP + 0.37, 0.3), CREAM)         # cap
        py = TOP + 0.37 + 0.19                                                             # the paw: its pad 0.03
        b.cyl((cx, py, 0), 0.22, 0.3, GOLD, axis="Z", segments=10)                         # into the cap
        for dx, dy in ((-0.15, 0.2), (0.0, 0.27), (0.15, 0.2)):
            b.cyl((cx + dx, py + dy, 0), 0.075, 0.24, GOLD, axis="Z", segments=8)          # toes, into the pad


def _board(b, screen):
    """The Screen in its frame, and behind it a planked back with a painted heart and paw."""
    screen.span((-W / 2, Y0, FZ), (W / 2, Y0 + H, 0.05), WHITE)
    b.span((-HX, Y0 - F, FRONT), (HX, Y0, BACK), WOOD)                                     # the frame: bottom,
    b.span((-HX, Y0 + H, FRONT), (HX, HY, BACK), WOOD)                                     # top
    for s in (-1, 1):                                                                      # and sides
        x0, x1 = sorted((s * W / 2, s * HX))
        b.span((x0, Y0, FRONT), (x1, Y0 + H, BACK), WOOD)
    b.span((-W / 2, Y0, 0.05), (W / 2, Y0 + H, 0.24), PANEL)                               # the back panel
    for k in range(1, 6):                                                                  # planks from behind
        x = -W / 2 + k * W / 6
        b.span((x - 0.03, Y0 + 0.05, 0.24), (x + 0.03, Y0 + H - 0.05, 0.27), WOOD)
    hy = Y0 + H / 2                                                                        # a painted heart:
    b.cyl((0.3, hy + 0.22, (0.2 + 0.31) / 2), 0.42, 0.11, PINK, axis="Z", segments=12)     # each piece has its
    b.cyl((-0.3, hy + 0.22, (0.21 + 0.32) / 2), 0.42, 0.11, PINK, axis="Z", segments=12)   # own depth
    b.box((0, hy - 0.08, (0.22 + 0.33) / 2), (0.62, 0.62, 0.11), PINK, rot=_rz(45))
    _block_paw(b, 0, hy + 0.1, 0.19, 0.36, 0.75, CREAM)                                    # and a paw on it


def _header(b):
    """The header plank over the frame: THANK YOU, FOR THE IDEAS! under it, a paw print either side; a ribbon
    and two paws on its back."""
    b.span((-HX, HY, PLANK_Z), (HX, TOP, PLANK_B), LILAC)
    b.span((-HX, TOP, -0.48), (HX, TOP + MOULD, 0.42), CREAM)                              # the moulding on top
    b.span((-HX + 0.01, HY - 0.06, -0.46), (HX - 0.01, HY + 0.1, -0.35), CREAM)            # and a rail at its foot
    zf = PLANK_Z + 0.01                                                                    # letters start in the plank
    y_small = HY + 0.22
    y_big = y_small + 5 * SMALL + 0.15
    tw = text_width("THANK YOU", BIG)
    b.text("THANK YOU", (tw / 2, y_big, zf), BIG, 0.07, INK, right=(-1, 0, 0))
    ts = text_width("FOR THE IDEAS!", SMALL)
    b.text("FOR THE IDEAS!", (ts / 2, y_small, zf), SMALL, 0.07, WHITE, right=(-1, 0, 0))
    for s in (-1, 1):
        _paw(b, s * (tw / 2 + 0.5), y_big + 2.5 * BIG - 0.04, PLANK_Z, 1.15, PINK, -1)
    b.span((-1.3, HY + 0.5, 0.33), (1.3, HY + 0.98, 0.39), PINK)                           # the back: a ribbon
    for s in (-1, 1):
        _block_paw(b, s * 2.1, HY + 0.74, 0.32, 0.395, 1.2, CREAM)


def _crest(b, bulb):
    """The idea bulb over the header: a steel screw base on a gold stand, and the bulb."""
    y = STAND_Y
    b.span((-0.62, y, -0.22), (0.62, y + 0.16, 0.22), GOLD)                                # stand
    b.cyl((0, y + 0.16 + 0.15, 0), 0.2, 0.3, STEEL, segments=10)                           # screw base
    for k in range(2):
        b.cyl((0, y + 0.24 + k * 0.12, 0), 0.23, 0.045, STEEL2, segments=10)               # its threads
    bulb.ball((0, BULB_Y, 0), BULB_R, BUTTER)


def _ledge(b):
    """A shelf under the face: a pot plant in front of each post, and a pencil and three idea notes between."""
    hw = POST_OUT - 0.1
    y = LEDGE_Y
    b.span((-hw, y - 0.14, -0.85), (hw, y, FRONT), WOOD)
    b.span((-hw - 0.04, y, -0.87), (hw + 0.04, y + 0.1, -0.79), WOOD)                      # its lip
    for s in (-1, 1):
        x = s * (HX + 0.08)
        b.cyl((x, y + 0.16, -0.56), 0.19, 0.32, PINK, segments=10)                         # pot
        b.cyl((x, y + 0.31, -0.56), 0.22, 0.07, CREAM, segments=10)                        # its rim
        b.ball((x, y + 0.31 + 0.2, -0.56), 0.26, LEAF)                                     # the plant
    b.span((0.5, y, -0.72), (1.5, y + 0.09, -0.63), BUTTER)                                # a pencil:
    b.span((0.38, y + 0.003, -0.715), (0.5, y + 0.087, -0.635), PINK)                      # its rubber
    b.span((1.5, y + 0.012, -0.705), (1.62, y + 0.078, -0.645), INK)                       # and its point
    for (x, z, sw, deg) in ((-0.55, -0.58, SKY, 10), (-1.2, -0.6, LILAC, -8), (-1.75, -0.56, WHITE, 5)):
        b.box((x, y + 0.02, z), (0.5, 0.04, 0.38), sw, rot=Matrix.Rotation(math.radians(deg), 3, "Y"))


def _bush_spots():
    """Seven flower spots on a bush, as directions from its middle."""
    return ((-0.5, 0.55, -0.6), (0.5, 0.45, -0.65), (0.0, 0.2, -1.0), (-0.7, 0.5, 0.45), (0.6, 0.5, 0.5),
            (0.95, 0.3, -0.05), (-0.95, 0.25, -0.1))


def _planters(b, flowers):
    """A bubblegum planter against each post's foot: a cream rim, soil, a clipped bush with flowers."""
    h = POT / 2
    rx, ry = 0.62, 0.46                                                                    # the bush: an ellipsoid
    for s in (-1, 1):
        cx = s * POT_X
        b.span((cx - h, 0, -h), (cx + h, 0.85, h), PINK)
        b.span((cx - h - 0.06, 0.85, -h - 0.06), (cx + h + 0.06, 0.98, h + 0.06), CREAM)   # rim
        b.span((cx - h + 0.12, 0.98, -h + 0.12), (cx + h - 0.12, 1.03, h - 0.12), SOIL)    # soil
        cy = 1.03 + ry - 0.1
        b.ball((cx, cy, 0), rx, LEAF, scale=(1, ry / rx, 1))
        for i, (dx, dy, dz) in enumerate(_bush_spots()):
            n = math.sqrt(dx * dx + dy * dy + dz * dz)
            flowers.box((cx + dx / n * rx * 0.95, cy + dy / n * ry * 0.95, dz / n * rx * 0.95), (0.22, 0.22, 0.22),
                        (PINK, BUTTER, WHITE, LILAC, PINK, WHITE, BUTTER)[i], rot=_rz(45))


def _barrier(wall):
    """What players collide with. Each box is set in from the faces round it, so none of its faces lies in theirs."""
    wall.span((-POST_OUT + 0.06, 0.05, -0.12), (POST_OUT - 0.06, TOP - 0.05, 0.2), WHITE)
    for s in (-1, 1):
        cx = s * POT_X
        wall.span((cx - POT / 2 + 0.05, 0.06, -POT / 2 + 0.05), (cx + POT / 2 - 0.05, 0.93, POT / 2 - 0.05), WHITE)


def build(mat):
    b, screen, bulb, flowers, wall = RB(), RB(), RB(), RB(), RB()
    _posts(b)
    _board(b, screen)
    _header(b)
    _crest(b, bulb)
    _ledge(b)
    _planters(b, flowers)
    _barrier(wall)
    return [_tris(b.finalize(NAME, mat)), screen.finalize(NAME + "_Screen", mat),
            bulb.finalize(NAME + "_Bulb_Glow", mat), flowers.finalize(NAME + "_Flowers", mat),
            wall.finalize(NAME + "_Barrier", mat)]


def rbx_extras():
    atts = [(NAME, "PromptAnchor", Matrix.Translation(Vector(RB.p(0.0, 3.0, -1.0)))),
            (NAME, "BangAnchor", Matrix.Translation(Vector(RB.p(0.0, BULB_Y + BULB_R + 2.0, 0.0)))),
            (NAME, "CatSeat", Matrix.Translation(Vector(RB.p(*SEAT))))]
    return {"attachments": atts, "attributes": {"ScreenWidth": {"Float64": W}, "ScreenHeight": {"Float64": H}}}


ASSETS = {NAME: (build, 4000)}
EXTRAS = {NAME: rbx_extras}
