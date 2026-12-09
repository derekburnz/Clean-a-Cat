"""The town's leaderboard row (issues 2345 and 2321; Design's cat-cafe-stations.md, pick 8).

Derek, 2026-12-08: "the leaderboards ... very much poorly designed and look a little bit ugly, and the setup of
where they're oriented looks a little bit off ... look into Catch a Cat Cafe to see how it's done well ... you can
copy them from there because that's my game and my models."

Ported from Derek's Catch a Cat Cafe row (derekburnz/Cat-Cafe, assets/cat-cafe/blender/leaderboards.py,
`CatCafe_Town_LeaderboardRow`, 300 parts): one low plinth with a cream cap, the boards standing on it in a straight
row, each a framed face on two posts with feet and gold finials, a ledge under it, a header plank with the board's
name, and a round crest in a gold ring with laurels on top; a planter with a clipped bush and a lantern post at
each end; a cat asleep on one header. It replaces our first three boards (#2049: three loose frames, the outer two
turned in, 76 parts) under the same name, so the game places it with no code change.

  CleanACat_Prop_Leaderboards       the row of three: Washers, Collectors, Best spa (LeaderboardRules.BOARDS, in
                                    screen order, Board1 on the left for a player facing the row). Pivot at the
                                    plinth's base centre on the ground, the front (-Z in Roblox) toward the players.
                                    33 studs long, 3.6 deep, about 16 high.
  CleanACat_Prop_LeaderboardsWide   the same row with a fourth board, Supporters (issue 2351, Top Supporters), at
                                    the right end: 42 studs long. Not placed by the game yet. It fits the same
                                    Spot_Leaderboards: see "Room at the spot" below.
    `_Board<k>`                     one board (a child Model, tag Leaderboard, attributes Board = k and Ranks = the
                                    board's key): frame, back, posts, ledge, header plank with the name, crest.
                                    Its pivot is its own base centre on the plinth.
    `_Board<k>_Screen`              the board's face, a child Model inside `_Board<k>` holding one part named
                                    Screen, 7 by 8.6 studs (LeaderboardController draws 350 by 430 px on it at 50 px
                                    a stud), its Front (-Z) face looking at the player and nothing in front of it.
                                    The same names and size as the first boards, so the code finds them unchanged.
    `_Sleeper_<Piece>`              our own cat asleep on Board 2's header, beside the crest (loaf.build_sleep, the
                                    hotel guests' sleeping loaf): `_Sleeper_Body`, `_Sleeper_Head`, `_Sleeper_Paws`
                                    and the head's own pieces inside the Head.
    `_Lamp_Glow`                    the two lanterns' panes (Neon).
    `_Flowers`                      the flowers on the two bushes.
    `_Barrier`                      invisible solid boxes (CanQuery off: the camera and taps pass through): the
                                    plinth, a slab inside each board behind its Screen's face, and the two planters.
                                    Every visible part is walk-through, so these are all a player collides with:
                                    nobody walks through a board, and a tap on a Screen's buttons meets nothing.

  Attachments, in the plinth:
    Board1 to Board<n>   in front of each Screen's middle, facing the way the Screen faces
    PromptAnchor         in front of the middle of the row, 3 studs up
    BangAnchor           2 studs over the middle of the row's crests, for the shared red "!"
    CatSeat              the sleeping cat's pivot on Board 2's header
  Root attributes: Boards (how many), ScreenWidth, ScreenHeight.

What changed from Cat Cafe's build, and why:
  * our colours: caramel frames on a lilac plinth with a cream cap, pastel header planks (sky, butter, mint,
    bubblegum) with ink letters, bubblegum planters, the town's slate lantern posts
  * our pictures on the crests, the ones the first boards had on top: the butter sponge with foam and a bubble
    (Washers), the lilac Index book with the white cat face and pink ribbon (Collectors), the pink spa front with a
    mint awning and a gold star (Best spa), and a gold heart with sparkles (Supporters)
  * the Screen stays 7 by 8.6 (theirs is 5 by 6.4), so the screens' drawing code fits as it is and reads from the
    fountain; everything else is their build grown 1.4 times
  * a cream paper face where theirs is green chalk: the screens draw cream paper over the whole face, and past 120
    studs (where the drawing is switched off) a green face would flip to cream as a player walks up
  * no balls but the two bushes: finials, laurel leaves and lanterns are blocks (a ball is about 430 triangles in
    Roblox, a block 12); the sleeping cat is the light sleeping loaf
  * invisible boxes do the colliding instead of the frames (a frame on posts reads as a ladder rung to a Roblox
    character, Cat Cafe issue 4073)
  * every flat piece of a crest's picture has its own depth, front and back, so no two faces share a plane

Room at the spot (town.py: Spot_Leaderboards at radius 52, bearing 210, between the walks to spa 1 at 180 and spa 2
at 240, each 20 wide; the square's edge at radius 60). A row end `d` studs from the spot is 26 - 0.866 d studs from
the nearer walk's middle line. Three boards: d = 16.4, so 11.8, which is 1.8 clear of the walk's edge. Four boards:
d = 21.1, so 7.7: the end planter stands 2.3 studs inside the line of the walk's edge where the walk opens onto the
square, on the square's own paving (radius 56.2), leaving 15.5 studs of clear way at that corner. Both rows stay on
the paving. From the fountain's rim the outer Screens are 18 degrees off square on (26 with four boards).
"""

import math

import bpy
from mathutils import Matrix, Vector

import cats
import common
import loaf
import rbx_export
from common import RB, text_width
from stations import _tris

N = "CleanACat_Prop_Leaderboards"
WIDE = N + "Wide"
rbx_export.MODEL_PROPS["_Leaderboards"] = {"ModelStreamingMode": "Atomic"}       # the Screens are there whenever
rbx_export.MODEL_PROPS["_LeaderboardsWide"] = {"ModelStreamingMode": "Atomic"}   # the row is

# colours (palette.py swatches)
WOOD, CREAM, WHITE, INK, GOLD = "caramel_wood", "spa_cream", "offwhite", "fur_ink", "rarity_legend"
PINK, MINT, SKY, BUTTER, LILAC = "spa_bubblegum", "spa_mint", "spa_sky", "pastel_butter", "pastel_lilac"
SLATE, GLOW, LEAF, LEAF2 = "fur_slate", "lamp_warm", "leaf_green", "leaf_dark"

# Roblox studs from the pivot: x across (a player facing the row has +x at their left), y up, z away from them
PLINTH = 0.5                # the plinth's top: the boards and planters stand on it
W, H = 7.0, 8.6             # the Screen (LeaderboardController: 350 x 430 px at 50 px a stud)
Y0 = 2.7                    # the Screen's bottom: its middle a little over a standing player's eye line
FZ = -0.25                  # the Screen's front face
F = 0.45                    # the frame's width round the Screen
HX = W / 2 + F              # the frame's outer half width
HY = Y0 + H + F             # the frame's top
HEAD = 1.6                  # the header plank over the frame
TOP = HY + HEAD
FRONT, BACK = -0.45, 0.4    # the frame's front and back faces
PLANK_Z = -0.4              # the header plank's front face
PX = 0.18                   # a letter pixel on the plank: COLLECTORS is 7.02 wide
PW = 0.5                    # a post's width; the posts lap 0.02 onto the frame's sides
MOULD = 0.14                # the cream moulding on the plank
RING, DISC = 1.5, 1.3       # the crest's gold ring and its coloured disc
PIC = DISC / 1.15           # the pictures are drawn for a disc of 1.15 and grown to fit
CY = TOP + MOULD + RING - 0.06     # the crest's middle: the ring stands 0.06 into the moulding
ZI = -0.44                  # the crest disc's front face: the picture is laid on it
PITCH = 2 * (HX - 0.02 + PW) + 0.5    # board to board, a 0.5 gap between the posts
POT = 2.0                   # a planter's width
END = HX - 0.02 + PW + 0.35 + POT / 2   # from an end board's middle to its planter's middle
DEPTH = 1.8                 # the plinth's half depth
LAMP_Y = 9.0                # a lantern's plate over the ground
LEAF_OUT = 32.0             # degrees a laurel leaf leans out from the ring

# board key (LeaderboardRules.BOARDS) -> the name on its plank, plank and crest colour
STYLES = {"Washers": ("WASHERS", SKY), "Collectors": ("COLLECTORS", BUTTER), "BestSpa": ("BEST SPA", MINT),
          "Supporters": ("SUPPORTERS", PINK)}
THREE = ("Washers", "Collectors", "BestSpa")
FOUR = THREE + ("Supporters",)
SLEEPER, SLEEPER_ON, SLEEPER_K = "Peaches", 2, 1.15     # the sleeping cat, the board it lies on, its size
HEAD_OUT = 0.12             # how far its turned head comes out toward the players, at the cat's own size


def _rz(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Z")


def board_x(boards):
    """Each board's middle along the row, Board1 at the +X end (the viewer's left)."""
    n = len(boards)
    return [PITCH * ((n - 1) / 2 - i) for i in range(n)]


def row_half(boards):
    """The plinth's half length."""
    return board_x(boards)[0] + END + POT / 2 + 0.25


class _At:
    """An RB seen through a shift, so a board drawn in row space (round x 0) is logged relative to its own pivot."""

    def __init__(self, rb, dx, dy):
        self.rb, self.dx, self.dy = rb, dx, dy

    def _p(self, c):
        return (c[0] + self.dx, c[1] + self.dy, c[2])

    def span(self, lo, hi, swatch, rot=None):
        self.rb.span(self._p(lo), self._p(hi), swatch, rot)

    def box(self, c, s, swatch, rot=None):
        self.rb.box(self._p(c), s, swatch, rot)

    def cyl(self, c, r, h, swatch, axis="Y", segments=12):
        self.rb.cyl(self._p(c), r, h, swatch, axis=axis, segments=segments)

    def text(self, s, origin, px, depth, swatch, right=(1, 0, 0), up=(0, 1, 0)):
        return self.rb.text(s, self._p(origin), px, depth, swatch, right, up)

    def star(self, c, outer, inner, depth, swatch):
        """A five point star standing up in the XY plane, `depth` thick about c."""
        self.rb.b.star(RB.p(*self._p(c)), outer, inner, depth, swatch, rot=(math.pi / 2, "X"))


def _frame(b, screen, name, plank):
    """One board: Screen, frame, back, posts with feet and finials, the header plank with its name, the ledge."""
    screen.span((-W / 2, Y0, FZ), (W / 2, Y0 + H, 0.05), CREAM)
    b.span((-HX, Y0 - F, FRONT), (HX, Y0, BACK), WOOD)                                    # the frame: bottom,
    b.span((-HX, Y0 + H, FRONT), (HX, HY, BACK), WOOD)                                    # top
    for s in (-1, 1):                                                                     # and sides
        x0, x1 = sorted((s * W / 2, s * HX))
        b.span((x0, Y0, FRONT), (x1, Y0 + H, BACK), WOOD)
    b.span((-W / 2, Y0, 0.05), (W / 2, Y0 + H, 0.32), "treat_tan")                        # the back panel
    for y in (Y0 + 1.6, Y0 + H - 2.0):                                                    # battens on the back
        b.span((-W / 2, y, 0.32), (W / 2, y + 0.4, 0.37), WOOD)
    py = Y0 + H / 2                                                                       # a paw on the back
    b.span((-0.48, py - 0.5, 0.32), (0.48, py + 0.16, 0.36), CREAM)
    for (dx, dy) in ((-0.62, 0.48), (-0.21, 0.7), (0.21, 0.7), (0.62, 0.48)):
        b.span((dx - 0.17, py + dy - 0.17, 0.32), (dx + 0.17, py + dy + 0.17, 0.36), CREAM)
    for s in (-1, 1):                                                                     # posts
        x0, x1 = sorted((s * (HX - 0.02), s * (HX - 0.02 + PW)))
        cx = (x0 + x1) / 2
        b.span((x0, PLINTH + 0.28, -0.27), (x1, TOP + 0.3, 0.27), WOOD)                   # standing in its foot
        b.span((x0 - 0.06, PLINTH, -1.1), (x1 + 0.06, PLINTH + 0.3, 1.1), CREAM)          # foot
        b.span((x0 - 0.08, TOP + 0.3, -0.35), (x1 + 0.08, TOP + 0.44, 0.35), CREAM)       # cap
        b.span((cx - 0.17, TOP + 0.44, -0.17), (cx + 0.17, TOP + 0.76, 0.17), GOLD)       # finial: a block
        b.span((cx - 0.09, TOP + 0.76, -0.09), (cx + 0.09, TOP + 0.92, 0.09), GOLD)       # and a stud on it
    b.span((-HX, HY, PLANK_Z), (HX, TOP, 0.33), plank)                                    # header plank
    b.span((-HX, TOP, -0.5), (HX, TOP + MOULD, 0.42), CREAM)                              # moulding
    tw = text_width(name, PX)
    b.text(name, (tw / 2, HY + (HEAD - 5 * PX) / 2, PLANK_Z + 0.01), PX, 0.07, INK, right=(-1, 0, 0))
    b.span((-W / 2, Y0 - 0.3, -1.0), (W / 2, Y0 - 0.16, FRONT), WOOD)                     # the ledge
    b.span((-W / 2 - 0.04, Y0 - 0.16, -1.02), (W / 2 + 0.04, Y0 - 0.04, -0.94), WOOD)     # its lip
    ty = Y0 - 0.16                                                                        # on it, wash things:
    b.span((2.1, ty, -0.88), (2.75, ty + 0.3, -0.55), BUTTER)                             # a sponge
    b.span((1.3, ty, -0.86), (1.75, ty + 0.16, -0.58), PINK)                              # a bar of soap
    b.span((-0.4, ty, -0.84), (0.1, ty + 0.11, -0.72), WHITE)                             # three chalks
    b.span((-1.1, ty, -0.82), (-0.65, ty + 0.11, -0.7), SKY)
    b.span((-1.2, ty, -0.66), (-0.8, ty + 0.11, -0.54), LILAC)
    b.span((-2.75, ty, -0.9), (-2.0, ty + 0.1, -0.56), "fur_charcoal")                    # a duster: felt
    b.span((-2.71, ty + 0.1, -0.86), (-2.04, ty + 0.28, -0.6), "dark_wood")               # and its back


def _crest(b, colour):
    """The round crest on the header: a gold ring with a laurel of small leaves round its lower half and a disc in
    the board's colour, plain at the back."""
    b.cyl((0, CY, -0.08), RING, 0.44, GOLD, axis="Z", segments=16)                        # z -0.3 to 0.14
    b.cyl((0, CY, (ZI - 0.28) / 2), DISC, -0.28 - ZI, colour, axis="Z", segments=16)      # z ZI to -0.28
    b.cyl((0, CY, 0.17), DISC, 0.1, colour, axis="Z", segments=16)                        # z 0.12 to 0.22
    for s in (-1, 1):
        for k, a in enumerate((-68, -46, -24, -2, 20, 42)):
            t = math.radians(a)
            x, y = s * (RING + 0.03) * math.cos(t), CY + (RING + 0.03) * math.sin(t)
            # each leaf lies along the ring pointing up it and leans LEAF_OUT degrees out, as a wreath's do
            lean = math.radians(LEAF_OUT)
            dx = s * (-math.sin(t) * math.cos(lean) + math.cos(t) * math.sin(lean))
            dy = math.cos(t) * math.cos(lean) + math.sin(t) * math.sin(lean)
            d = 0.02 * (k % 2)                                                            # neighbours at two depths
            b.box((x, y, -0.27), (0.24 - 0.012 * k, 0.56 - 0.03 * k, 0.2 + 2 * d), MINT if k % 2 else LEAF,
                  rot=_rz(math.degrees(math.atan2(-dx, dy))))


def _flat(k):
    """The front and back depth of layer k (1 is on the disc) of a crest's picture. Each layer has its own of both,
    so no two faces of the picture share a plane, hidden ones included."""
    return ZI - 0.035 * k, ZI + 0.03 - 0.004 * k


def _tile(b, k, x0, y0, x1, y1, swatch):
    zf, zb = _flat(k)
    b.span((x0 * PIC, CY + y0 * PIC, zf), (x1 * PIC, CY + y1 * PIC, zb), swatch)


def _tilt(b, k, x, y, w, h, swatch, deg):
    zf, zb = _flat(k)
    b.box((x * PIC, CY + y * PIC, (zf + zb) / 2), (w * PIC, h * PIC, zb - zf), swatch, rot=_rz(deg))


def _dot(b, k, x, y, r, swatch, segments=10):
    zf, zb = _flat(k)
    b.cyl((x * PIC, CY + y * PIC, (zf + zb) / 2), r * PIC, zb - zf, swatch, axis="Z", segments=segments)


def _sponge(b):
    """Washers: the butter sponge with foam on top and a bubble."""
    _tilt(b, 1, 0.0, -0.2, 1.3, 0.8, BUTTER, 6)
    for (x, y, r) in ((0.32, -0.3, 0.1), (-0.05, -0.12, 0.08), (-0.38, -0.36, 0.11), (0.1, -0.45, 0.06)):
        _dot(b, 2, x, y, r, "fur_sand", segments=8)
    for (k, x, y, r) in ((2, 0.42, 0.28, 0.26), (3, 0.02, 0.36, 0.31), (2, -0.4, 0.3, 0.25)):
        _dot(b, k, x, y, r, "foam")
    _dot(b, 1, -0.72, 0.55, 0.17, "pastel_sky")                                           # the bubble
    _tile(b, 2, -0.72, 0.56, -0.64, 0.64, WHITE)                                          # and its shine


def _book(b):
    """Collectors: the lilac Index book with the white cat face and the pink ribbon."""
    _tile(b, 1, -0.47, -0.65, 0.5, 0.65, "aurora_violet")                                 # the cover
    _tile(b, 1, 0.5, -0.67, 0.66, 0.67, "coat_lilac_light")                               # the spine, at the left
    _tile(b, 1, -0.56, -0.6, -0.47, 0.6, WHITE)                                           # the pages
    _dot(b, 2, 0.02, -0.03, 0.33, WHITE, segments=12)                                     # the cat's face
    for s in (-1, 1):
        _tilt(b, 3, 0.02 + s * 0.2, 0.2, 0.22, 0.22, WHITE, 45)                           # ears
        _tile(b, 4, 0.02 + s * 0.13 - 0.04, -0.06, 0.02 + s * 0.13 + 0.04, 0.06, INK)     # eyes
    _tile(b, 4, -0.02, -0.17, 0.06, -0.11, PINK)                                          # nose
    _tile(b, 2, -0.3, -0.9, -0.16, -0.55, PINK)                                           # the ribbon
    _tilt(b, 1, -0.74, 0.62, 0.14, 0.14, "sparkle", 45)


def _spa(b):
    """Best spa: a little pink spa front with a mint awning, and a gold star over it."""
    _tile(b, 1, -0.65, -0.72, 0.65, 0.08, PINK)                                           # the wall
    _tile(b, 2, -0.72, 0.08, 0.72, 0.2, CREAM)                                            # the roof's edge
    _tile(b, 2, -0.15, -0.7, 0.15, -0.26, MINT)                                           # the door
    for s in (-1, 1):
        _tile(b, 2, s * 0.42 - 0.18, -0.52, s * 0.42 + 0.18, -0.2, WHITE)                 # window frames
        _tile(b, 3, s * 0.42 - 0.12, -0.46, s * 0.42 + 0.12, -0.26, "pastel_sky")         # and panes
    for i in range(5):                                                                    # the awning
        _tile(b, 3, -0.7 + 0.28 * i, -0.12, -0.42 + 0.28 * i, 0.05, MINT if i % 2 == 0 else WHITE)
    b.star((0, CY + 0.62 * PIC, ZI - 0.03), 0.36 * PIC, 0.16 * PIC, 0.1, GOLD)


def _heart(b):
    """Supporters: a gold heart with two sparkles."""
    _dot(b, 1, 0.27, 0.16, 0.32, GOLD, segments=12)
    _dot(b, 2, -0.27, 0.16, 0.32, GOLD, segments=12)
    _tilt(b, 3, 0.0, -0.13, 0.66, 0.66, GOLD, 45)
    for (x, y, r) in ((0.72, 0.58, 0.15), (-0.7, -0.5, 0.11)):
        _tilt(b, 1, x, y, r, r, WHITE, 45)


ICONS = {"Washers": _sponge, "Collectors": _book, "BestSpa": _spa, "Supporters": _heart}


def board(name, k, key, bx, mat):
    """Board k drawn round x 0, its pivot (and its Screen's) at (bx, PLINTH, 0): [board, Screen]."""
    word, plank = STYLES[key]
    b, screen = RB(), RB()
    at = _At(b, 0, -PLINTH)
    _frame(at, _At(screen, 0, -PLINTH), word, plank)
    _crest(at, plank)
    ICONS[key](at)
    return [_tris(b.finalize(f"{name}_Board{k}", mat, location=(bx, PLINTH, 0))),
            screen.finalize(f"{name}_Board{k}_Screen", mat, location=(bx, PLINTH, 0))]


def _planter(b, lamps, flowers, cx):
    """A bubblegum planter with a clipped bush and one of the town's lantern posts, at one end of the row."""
    h, y = POT / 2, PLINTH
    b.span((cx - h, y, -h), (cx + h, y + 1.2, h), PINK)
    b.span((cx - h - 0.08, y + 1.2, -h - 0.08), (cx + h + 0.08, y + 1.36, h + 0.08), CREAM)        # rim
    b.span((cx - h + 0.12, y + 1.36, -h + 0.12), (cx + h - 0.12, y + 1.42, h - 0.12), "mud")       # soil
    b.ball((cx, y + 1.42 + 0.6, 0), 0.95, LEAF, scale=(1, 0.75, 1))                                # the bush
    top = y + 1.42 + 0.6
    for (dx, dz, dy, sw) in ((-0.5, -0.55, 0.28, PINK), (0.45, -0.6, 0.2, BUTTER), (0.0, -0.8, -0.05, WHITE),
                             (-0.6, 0.5, 0.25, LILAC), (0.55, 0.5, 0.22, PINK), (0.75, -0.05, 0.1, WHITE),
                             (-0.8, -0.05, 0.05, BUTTER)):
        flowers.box((cx + dx, top + dy, dz), (0.3, 0.3, 0.3), sw, rot=_rz(45))
    b.span((cx - 0.15, y + 1.4, -0.15), (cx + 0.15, LAMP_Y, 0.15), SLATE)                          # the lamp post
    b.span((cx - 0.26, y + 3.6, -0.26), (cx + 0.26, y + 3.8, 0.26), SLATE)                         # a collar
    b.span((cx - 0.55, LAMP_Y, -0.55), (cx + 0.55, LAMP_Y + 0.14, 0.55), SLATE)                    # the lantern:
    lamps.span((cx - 0.4, LAMP_Y + 0.14, -0.4), (cx + 0.4, LAMP_Y + 1.0, 0.4), GLOW)               # its panes,
    b.span((cx - 0.6, LAMP_Y + 1.0, -0.6), (cx + 0.6, LAMP_Y + 1.18, 0.6), SLATE)                  # cap
    b.span((cx - 0.22, LAMP_Y + 1.18, -0.22), (cx + 0.22, LAMP_Y + 1.42, 0.22), SLATE)             # and knob


def sleeper_seat(boards):
    """Where the sleeping cat lies, in Roblox studs: on the moulding of board SLEEPER_ON, at the viewer's right of
    the crest."""
    return (board_x(boards)[SLEEPER_ON - 1] - 2.85, TOP + MOULD, -0.04)


def _sleeper(name, mat, boards):
    """Our own sleeping loaf (loaf.build_sleep) turned to face the players and laid on a header's moulding: its
    objects, renamed `<name>_Sleeper_<Piece>`."""
    objs, _nest, _attrs = loaf.build_sleep(SLEEPER, mat)
    old = f"CleanACat_Cat_{SLEEPER}{cats.SLEEP_SUFFIX}"
    x, y, z = sleeper_seat(boards)
    bpy.context.view_layer.update()
    lay = (Matrix.Translation(Vector(RB.p(x, y - 0.01, z))) @ Matrix.Rotation(math.radians(-90), 4, "Z")
           @ Matrix.Scale(SLEEPER_K, 4))
    # it lies along the header, its head end toward the crest, and has turned its head to the players: the head
    # and what rides it turn a quarter about the upright through the head's middle, so it still rests on the paws
    head = [ob for ob in objs if ob.name[len(old):] in loaf.HEAD_FAMILY]
    lo, hi = common.bounds([ob for ob in head if ob.name == old + "_Head"])
    mid = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, 0.0))
    turn = Matrix.Translation(mid) @ Matrix.Rotation(math.radians(90), 4, "Z") @ Matrix.Translation(-mid)
    turn = Matrix.Translation((HEAD_OUT, 0.0, 0.0)) @ turn     # and a little out past the body's side, so both cheeks show
    out = []
    for ob in objs:
        if ob in head:
            ob.matrix_world = turn @ ob.matrix_world
        ob.name = f"{name}_Sleeper" + ob.name[len(old):]
        ob.matrix_world = lay @ ob.matrix_world
        common.bake_transform(ob)
        out.append(ob)
    return out


def build(mat, name=N, boards=THREE):
    b, lamps, flowers, wall = RB(), RB(), RB(), RB()
    half = row_half(boards)
    xs = board_x(boards)
    b.span((-half, 0, -DEPTH), (half, PLINTH - 0.14, DEPTH), LILAC)
    b.span((-half - 0.08, PLINTH - 0.14, -DEPTH - 0.08), (half + 0.08, PLINTH, DEPTH + 0.08), CREAM)
    for s in (-1, 1):
        _planter(b, lamps, flowers, s * (xs[0] + END))
    # what players collide with: the plinth (they step up onto it), a slab inside each board behind its Screen's
    # face, and the planters. Each box is set in from the faces round it, so none of its faces lies in their planes.
    wall.span((-half + 0.06, 0.04, -DEPTH + 0.06), (half - 0.06, PLINTH - 0.04, DEPTH - 0.06), WHITE)
    for bx in xs:
        wall.span((bx - HX - PW + 0.1, PLINTH + 0.05, -0.2), (bx + HX + PW - 0.1, TOP - 0.05, 0.3), WHITE)
    for s in (-1, 1):
        cx = s * (xs[0] + END)
        wall.span((cx - POT / 2 + 0.05, PLINTH + 0.06, -POT / 2 + 0.05), (cx + POT / 2 - 0.05, PLINTH + 1.3, POT / 2 - 0.05),
                  WHITE)
    objs = [b.finalize(name, mat), flowers.finalize(name + "_Flowers", mat), lamps.finalize(name + "_Lamp_Glow", mat),
            wall.finalize(name + "_Barrier", mat)]
    for k, (key, bx) in enumerate(zip(boards, xs), start=1):
        objs += board(name, k, key, bx, mat)
    return objs + _sleeper(name, mat, boards)


def rbx_extras(name=N, boards=THREE):
    xs = board_x(boards)
    mid = sum(xs) / len(xs)
    atts = [(name, f"Board{k}", Matrix.Translation(Vector(RB.p(bx, Y0 + H / 2, FZ - 0.3)))) for k, bx in enumerate(xs, start=1)]
    atts += [(name, "PromptAnchor", Matrix.Translation(Vector(RB.p(mid, 3.0, -DEPTH - 0.2)))),
             (name, "BangAnchor", Matrix.Translation(Vector(RB.p(mid, CY + RING + 2.0, -0.08)))),
             (name, "CatSeat", Matrix.Translation(Vector(RB.p(*sleeper_seat(boards)))))]
    models = {f"_Board{k}": {"Board": {"Float64": k}, "Ranks": key} for k, key in enumerate(boards, start=1)}
    return {"attachments": atts, "nest": {"_Screen": ""}, "model_attributes": models,
            "attributes": {"Boards": {"Float64": len(boards)}, "ScreenWidth": {"Float64": W},
                           "ScreenHeight": {"Float64": H}}}


for _name, _boards in ((N, THREE), (WIDE, FOUR)):
    for _k in range(1, len(_boards) + 1):
        rbx_export.TAGS[f"{_name}_Board{_k}"] = ["Leaderboard"]

ASSETS = {N: (build, 9000), WIDE: (lambda mat: build(mat, WIDE, FOUR), 11000)}
EXTRAS = {N: rbx_extras, WIDE: lambda: rbx_extras(WIDE, FOUR)}
