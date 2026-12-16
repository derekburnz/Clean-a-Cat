"""The Top Players look for the leaderboard row's first board (issue 3343; switch playBoard, issue 3319).

Derek, 2026-12-16: "missing leaderboard for playtime maybe swap washers to be playtime instead". With the switch on,
Board 1's screen shows Top Players (time played), but the board itself still wore the Washers name and the sponge
crest. This is a layer the game stands on that board while the switch is on, the way a winter dress lies on a
stall: it covers the name and the crest's picture, and the row's own model is not changed.

  CleanACat_Prop_LeaderboardsPlay   built in the three board row's own frame (leaderboards.N), on its Board 1:
    a name plate on the header plank, in the plank's sky, with PLAYERS in ink where WASHERS was. It is thicker
      than the old letters and takes them in whole.
    a sky disc over the crest's own disc, a little wider, deep enough to take the sponge picture in whole, and on
      it a clock: a mint rim, a white face, four ink marks, the hands at three o'clock and a gold pin.
  One object, `_Decor` (walk-through; no part is solid). Root attribute BoardAt: Board 1's own pivot in this
  model's frame. The game pivots the layer to `Board1:GetPivot() * CFrame.new(-BoardAt)`, so the one model fits
  the three board row and the four board row (LeaderboardService).

No two faces share a plane, with the row's own pieces or with each other (the qa counts hidden faces too): the
plate's back is 0.03 inside the plank and its edges stop short of the plank's; the disc is 0.04 wider than the
crest's and its back 0.01 inside it; every flat piece of the clock has its own front and back depth (_flat), and no
two pieces end on one line. The clock's hands are straight up and straight across, so nothing is turned.
"""

from mathutils import Matrix, Vector  # noqa: F401

import gates
import leaderboards as lb
from common import RB, text_width
from stations import _tris

NAME = lb.N + "Play"
BOARD = 1                      # the board it stands on (LeaderboardRules.PLAY_TAKES: Washers)
WORD = "PLAYERS"
PLATE_IN = 0.14                # the plate stops this far inside the plank's edges
PLATE_F, PLATE_B = -0.49, -0.37    # its front and back: the old letters lie from -0.46 to -0.39, the plank's face at -0.4
COVER = lb.DISC + 0.04         # the sky disc's radius, inside the gold ring (1.5)
ZC = -0.6                      # its front face: the sponge picture's front is at -0.545
COVER_B = lb.ZI + 0.01         # its back, 0.01 inside the crest's own disc
STEP = 0.03                    # a picture layer's rise


def board_at():
    """Board 1's pivot in the row's frame, Roblox studs."""
    return (lb.board_x(lb.THREE)[BOARD - 1], lb.PLINTH, 0.0)


def _flat(k):
    """Front and back depth of layer k of the clock (1 lies on the sky disc), each layer its own of both."""
    return ZC - STEP * k, ZC + 0.03 - 0.004 * k


def _tile(b, k, x0, y0, x1, y1, swatch):
    zf, zb = _flat(k)
    b.span((x0 * lb.PIC, lb.CY + y0 * lb.PIC, zf), (x1 * lb.PIC, lb.CY + y1 * lb.PIC, zb), swatch)


def _dot(b, k, x, y, r, swatch, segments=16):
    zf, zb = _flat(k)
    b.cyl((x * lb.PIC, lb.CY + y * lb.PIC, (zf + zb) / 2), r * lb.PIC, zb - zf, swatch, axis="Z", segments=segments)


def _clock(b):
    """A round clock at three o'clock. +x is the viewer's left, so the hour hand runs to -x."""
    _dot(b, 1, 0.0, 0.0, 0.8, lb.MINT)                                # the rim
    _dot(b, 2, 0.0, 0.0, 0.64, lb.WHITE)                              # the face
    _tile(b, 3, -0.04, 0.47, 0.04, 0.59, lb.INK)                      # marks: twelve,
    _tile(b, 3, -0.04, -0.59, 0.04, -0.47, lb.INK)                    # six,
    _tile(b, 3, -0.59, -0.04, -0.47, 0.04, lb.INK)                    # three
    _tile(b, 3, 0.47, -0.04, 0.59, 0.04, lb.INK)                      # and nine
    _tile(b, 4, -0.34, -0.055, 0.05, 0.055, lb.INK)                   # the hour hand, to the three
    _tile(b, 5, -0.045, -0.06, 0.045, 0.42, lb.INK)                   # the minute hand, to the twelve
    _dot(b, 6, 0.0, 0.0, 0.1, lb.GOLD, segments=10)                   # the pin


def build(mat, name=NAME):
    b = RB()
    bx = lb.board_x(lb.THREE)[BOARD - 1]
    at = lb._At(b, bx, 0)
    # the name plate
    at.span((-lb.HX + PLATE_IN, lb.HY + PLATE_IN, PLATE_F), (lb.HX - PLATE_IN, lb.TOP - PLATE_IN, PLATE_B), lb.SKY)
    tw = text_width(WORD, lb.PX)
    at.text(WORD, (tw / 2, lb.HY + (lb.HEAD - 5 * lb.PX) / 2, PLATE_F + 0.01), lb.PX, 0.07, lb.INK, right=(-1, 0, 0))
    # the crest: a sky disc over the old picture, and the clock on it
    at.cyl((0, lb.CY, (ZC + COVER_B) / 2), COVER, COVER_B - ZC, lb.SKY, axis="Z", segments=16)
    _clock(at)
    return [_tris(b.finalize(name + "_Decor", mat))]


def rbx_extras():
    x, y, z = board_at()
    return {"attributes": {"LayerOf": lb.N, "Board": {"Float64": BOARD}, "BoardAt": {"Vector3": [x, y, z]}}}


ASSETS = {NAME: (build, 1200)}
EXTRAS = {NAME: rbx_extras}
gates.SUPPORTS[NAME] = lb.ASSETS[lb.N][0]      # checked standing on the row
