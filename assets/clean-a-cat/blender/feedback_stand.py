"""The feedback stand of Bubble Square (issue 2346; Design's cat-cafe-stations.md, pick 9): a red pillar post box, a
FEEDBACK board and the Postie Cat on a stack of parcels, with a glowing letter pad on the ground in front.

Ported from Derek's Catch a Cat Cafe feedback stand (derekburnz/Cat-Cafe, assets/cat-cafe/blender/feedbackstand.py,
`CatCafe_Town_FeedbackStand`, 167 parts): the same paved plinth, the pillar box with its hooded slot and a letter
going in, the teal board on two posts reading FEEDBACK over TELL US!, the two tied parcels with a small one at their
foot, and the Postie Cat in its cap. It replaces the town's first mailbox (issue 2173: one red box on a post, 10
parts) under the same name, so the game places it at `Spot_Feedback` with no code change.

  CleanACat_Prop_FeedbackMailbox   the stand. The pivot is on the ground toward the front: the plinth runs from 1
                               stud in front of it to 2.8 behind, so the pad's middle is 4 studs in front, where the
                               old mailbox's `Stand` spot was. The front (-Y here, the LookVector in Roblox) faces the
                               fountain. The board and the box read from behind too, for players coming in from
                               their spas. About 7 wide, 4 deep without the pad and 7.5 high (the lamp).
    `_Barrier`                 one invisible solid box round the plinth up to the board's top (CanQuery off: the
                               camera and taps pass through). Every visible part is walk-through, so this box is all
                               a phone collides with, and nobody stands in the keeper or on the post box.
    `_Keeper_<Piece>`          the Postie Cat (stand_cats.py, issue 2323): our own standing cat, a grey cat in a navy
                               jacket on the top parcel, waving, jointed like any cat (Head with its eyes and ears,
                               Tail, LegF1, LegF2, LegB1, LegB2) so Motion-FX can blink it and tip its cap.
    `_Keeper_Prop`             the postman's cap, inside the Head Model: it turns with the head.
    `_Bulb_Glow`               the lamp over the board (Neon).
    `_WalkCircle`              the pad on the ground in front: one flat disc, the exporter's walk-in circle (Neon,
                               0.85 see-through, CanTouch on). 0.12 high, so its top clears the ring road's curb
                               (0.08 over the square) that it lies across. The town's walk-up ring (issue 2320) may
                               draw its own and hide this one.
    `_Ring_Glow`               the pad's rim (Neon).
    `_RingIcon_Decor`          the picture on the pad: a butter card with an envelope, its red seal and two paw prints,
                               plain so the glow does not wash it out (CanQuery off).

  Attachments, in the main object's biggest part:
    PromptAnchor   the middle of the plinth's front edge, 3 studs up: where a prompt or the ring's card hangs
    Prompt         the same spot under the old mailbox's name, which FeedbackRules.MAILBOX_PROMPT reads
    BangAnchor     2 studs over the board, for the shared red "!" (UI/Components/ReadyBang)
    CatSeat        the top of the parcels under the keeper's feet, facing the front: the keeper's pivot
    Stand          the middle of the pad on the ground
  Root attributes: RingRadius (the pad's), KeeperScale (the keeper cat's).

What changed from Cat Cafe's build, and why:
  * our colours: the post office red and the teal board stay, the plinth is spa cream on a mint curb, the trims gold
  * the keeper stands on the parcels and waves (stand_cats.py, the game's own cat) where theirs sits
  * no balls: the box's domed cap is three stepped discs and a gold knob (a ball is about 430 triangles in Roblox, a
    cylinder 90, a block 12)
  * pictures for players who cannot read: an envelope plate on the box, front and back, in place of the small
    FEEDBACK plate, and the envelope again on the pad
  * the slot, its hood and the plates reach into the round body (theirs stopped at its front line, so their ends
    hung off the curve)
  * added: gold bands, a crate of letters, a label on the parcel, post caps, a lamp over the board, the words on the
    board's back, the pad, and one collision box in place of every big part colliding
  * every piece rests on another by a whole face (library/areas/model/tools/grounded.py walks the parts up from the
    ground)
"""

import math

from mathutils import Matrix, Vector

import cats
import rbx_export
import stand_cats
from codes_stand import _envelope
from common import RB, Builder, text_width
from stations import _tris

NAME = "CleanACat_Prop_FeedbackMailbox"
rbx_export.MODEL_PROPS["_FeedbackMailbox"] = {"ModelStreamingMode": "Atomic"}   # the keeper's pieces turn about their pivots

# colours (palette.py swatches)
RED, WHITE, CREAM, WOOD, DARK = "shirt_red", "offwhite", "spa_cream", "caramel_wood", "dark_wood"
GOLD, INK, PINK, MINT, BUTTER = "rarity_legend", "fur_ink", "spa_bubblegum", "spa_mint", "pastel_butter"
TEAL, SKY, NAVY, BOX_A, BOX_B = "sign_teal", "spa_sky", "pants_navy", "cardboard", "kibble"
LETTERS = (WHITE, PINK, BUTTER, MINT, "pastel_lilac")    # the letters in the crate

# Roblox studs from the pivot: x across (a player facing the stand has +x at their left), y up, z away from them
PL_HW, PL_H, PL_Z0, PL_Z1 = 3.4, 0.3, -1.0, 2.8          # the plinth: half width, top, front and back
BOX_X, BOX_Z, BOX_R, BOX_H = -1.6, 0.9, 0.9, 3.5         # the pillar box: its middle, radius, body height on the plinth
P_X, P_Z = 1.6, 0.9                                      # the parcel stack's middle
P1, P2 = (2.0, 0.85, 1.6), (1.6, 0.62, 1.3)              # the two parcels: wide, high, deep
P2_DX, P2_DZ = -0.1, 0.06                                # the top parcel sits a little off the bottom one's middle
FEET = PL_H - 0.02 + P1[1] - 0.02 + P2[1]                # the top parcel's top: the keeper's feet
BOARD_Z, BOARD_Y0, BOARD_Y1, BOARD_HW = 2.3, 5.1, 6.9, 2.7   # the board: its middle depth, bottom, top, half width
PROMPT = (0.0, 3.0, PL_Z0 - 0.2)
RING_R = 2.4
RING_Z = PL_Z0 - 0.6 - RING_R                            # the pad's middle (-4.0), its edge 0.6 in front of the plinth
BOX = ((-PL_HW - 0.1, 0.06, PL_Z0 - 0.05), (PL_HW + 0.1, BOARD_Y1 + 0.5, PL_Z1 + 0.05))   # the collision box, lo and hi

# the keeper: Cat Cafe's Postie Cat in our build, a grey cat in a navy postman's jacket with gold trim
KEEPER = dict(rarity="Common", pattern="solid", fur="fur_grey", second="fur_grey", eyes="eye_copper",
              muzzle="fur_white", socks="fur_white", eye_k=1.08, smock=(NAVY, GOLD), scale=1.55)


def _rz(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Z")


def _ry(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Y")


def _disc(b, x, z, y0, y1, r, sw, segments=16):
    """An upright cylinder from y0 to y1."""
    b.cyl((x, (y0 + y1) / 2, z), r, y1 - y0, sw, segments=segments)


def _plinth(b):
    b.span((-PL_HW - 0.12, 0.0, PL_Z0 - 0.12), (PL_HW + 0.12, 0.14, PL_Z1 + 0.12), MINT)       # the curb
    b.span((-PL_HW, 0.1, PL_Z0), (PL_HW, PL_H, PL_Z1), CREAM)


def _post_box(b):
    """A red pillar box: a dark foot, the body with two gold bands, a rim, a stepped cap with a gold knob, the hooded
    slot with a letter going in, and an envelope plate under it and on the back."""
    x, z, r, y0 = BOX_X, BOX_Z, BOX_R, PL_H
    top = y0 + BOX_H
    _disc(b, x, z, y0 - 0.02, y0 + 0.32, r + 0.14, INK)
    _disc(b, x, z, y0 + 0.3, top, r, RED)
    _disc(b, x, z, y0 + 0.5, y0 + 0.64, r + 0.04, GOLD)
    _disc(b, x, z, top - 0.34, top - 0.22, r + 0.04, GOLD)
    _disc(b, x, z, top - 0.02, top + 0.2, r + 0.13, RED)                       # the rim
    _disc(b, x, z, top + 0.18, top + 0.44, r + 0.02, RED)                      # the cap, stepped in
    _disc(b, x, z, top + 0.42, top + 0.64, r - 0.2, RED)
    _disc(b, x, z, top + 0.62, top + 0.8, r - 0.48, RED)
    _disc(b, x, z, top + 0.78, top + 1.02, 0.16, GOLD, segments=8)             # its knob
    zf, zb = z - r, z + r
    sy = top - 0.95
    b.span((x - 0.5, sy, zf - 0.05), (x + 0.5, sy + 0.18, zf + 0.28), INK)                   # the slot
    b.span((x - 0.6, sy + 0.16, zf - 0.17), (x + 0.6, sy + 0.3, zf + 0.3), RED)             # its hood
    b.span((x - 0.3, sy + 0.05, zf - 0.36), (x + 0.34, sy + 0.11, zf + 0.2), WHITE)         # a letter going in
    b.span((x + 0.12, sy + 0.1, zf - 0.33), (x + 0.26, sy + 0.125, zf - 0.19), PINK)        # its stamp
    py = y0 + 1.15
    b.span((x - 0.68, py, zf - 0.05), (x + 0.68, py + 1.0, zf + 0.36), CREAM)               # the plate
    _envelope(b, x - 0.5, x + 0.5, py + 0.16, py + 0.84, zf - 0.05, -1)
    b.span((x - 0.68, py, zb - 0.36), (x + 0.68, py + 1.0, zb + 0.05), CREAM)               # and on the back
    _envelope(b, x - 0.5, x + 0.5, py + 0.16, py + 0.84, zb + 0.05, 1)


def _square_box(b):
    """The map pin's post box (issue 2465): a square red box with a flat top, in place of the pillar box, whose upright
    rounded body with a knob on top fails the image gate. A dark foot, the body with two gold bands, a flat lid a
    little wider than the body, the hooded slot with a letter going in, and the envelope plate. Drawn for the pin
    only: the game's stand keeps its pillar box."""
    x, z, y0 = BOX_X, BOX_Z, PL_H
    hw, hd, h = 0.95, 0.8, 2.7
    top = y0 + h
    b.span((x - hw - 0.12, y0 - 0.02, z - hd - 0.12), (x + hw + 0.12, y0 + 0.3, z + hd + 0.12), INK)   # the foot
    b.span((x - hw, y0 + 0.28, z - hd), (x + hw, top, z + hd), RED)                                    # the body
    for ya in (y0 + 0.5, top - 0.36):                                                                  # its bands
        b.span((x - hw - 0.04, ya, z - hd - 0.04), (x + hw + 0.04, ya + 0.14, z + hd + 0.04), GOLD)
    b.span((x - hw - 0.16, top - 0.02, z - hd - 0.16), (x + hw + 0.16, top + 0.26, z + hd + 0.16), RED)  # the lid
    zf = z - hd
    sy = top - 0.85
    b.span((x - 0.5, sy, zf - 0.05), (x + 0.5, sy + 0.18, zf + 0.2), INK)                             # the slot
    b.span((x - 0.6, sy + 0.16, zf - 0.17), (x + 0.6, sy + 0.3, zf + 0.2), RED)                       # its hood
    b.span((x - 0.3, sy + 0.05, zf - 0.36), (x + 0.34, sy + 0.11, zf + 0.1), WHITE)                   # a letter
    b.span((x + 0.12, sy + 0.1, zf - 0.33), (x + 0.26, sy + 0.125, zf - 0.19), PINK)                  # its stamp
    py = y0 + 0.8
    b.span((x - 0.68, py, zf - 0.05), (x + 0.68, py + 1.0, zf + 0.1), CREAM)                          # the plate
    _envelope(b, x - 0.5, x + 0.5, py + 0.16, py + 0.84, zf - 0.05, -1)


def _board(b, bulb):
    """A teal board on two dark posts with gold caps: FEEDBACK over TELL US!, read from both sides, a lamp over it."""
    z, y0, y1, hw = BOARD_Z, BOARD_Y0, BOARD_Y1, BOARD_HW
    for sx in (-1, 1):
        lo, hi = sorted((sx * (hw - 0.26), sx * hw))
        b.span((lo, PL_H - 0.02, z - 0.13), (hi, y1 + 0.3, z + 0.13), DARK)
        b.span((lo - 0.05, y1 + 0.28, z - 0.18), (hi + 0.05, y1 + 0.42, z + 0.18), GOLD)
        b.span((lo - 0.06, PL_H - 0.01, z - 0.19), (hi + 0.06, PL_H + 0.3, z + 0.19), DARK)        # a foot block
    b.span((-hw + 0.05, y0, z - 0.1), (hw - 0.05, y1, z + 0.1), CREAM)                             # the frame
    zf, zr = z - 0.15, z + 0.15
    b.span((-hw + 0.32, y0 + 0.14, zf), (hw - 0.32, y1 - 0.14, zr), TEAL)
    for text, px, y, sw in (("FEEDBACK", 0.135, y0 + 0.8, CREAM), ("TELL US!", 0.085, y0 + 0.26, GOLD)):
        tw = text_width(text, px)
        b.text(text, (tw / 2, y, zf + 0.01), px, 0.07, sw, right=(-1, 0, 0))      # for a player in front
        b.text(text, (-tw / 2, y, zr - 0.01), px, 0.07, sw, right=(1, 0, 0))      # and from behind
    b.span((-0.05, y1 - 0.02, z - 0.05), (0.05, y1 + 0.6, z + 0.05), INK)                          # the lamp's arm
    b.span((-0.05, y1 + 0.5, z - 0.8), (0.05, y1 + 0.6, z - 0.05), INK)
    b.span((-0.3, y1 + 0.32, z - 1.1), (0.3, y1 + 0.52, z - 0.5), INK)                             # its shade
    bulb.span((-0.15, y1 + 0.14, z - 0.95), (0.15, y1 + 0.33, z - 0.65), "lamp_warm")


def _tied(b, x, z, y, size, sw, wide=0.12):
    """A parcel standing on y, tied with string both ways. The two strings end at different heights, so where they
    cross no two faces lie in one plane."""
    w, h, d = size
    b.span((x - w / 2, y, z - d / 2), (x + w / 2, y + h, z + d / 2), sw)
    b.span((x - wide / 2, y - 0.005, z - d / 2 - 0.02), (x + wide / 2, y + h + 0.02, z + d / 2 + 0.02), WHITE)
    b.span((x - w / 2 - 0.02, y - 0.01, z - wide / 2), (x + w / 2 + 0.02, y + h + 0.03, z + wide / 2), WHITE)


def _parcels(b):
    """The keeper's stack: two tied parcels, a label on the big one, and a small parcel at their foot."""
    y = PL_H - 0.02
    _tied(b, P_X, P_Z, y, P1, BOX_A)
    zf = P_Z - P1[2] / 2
    b.span((P_X + 0.25, y + 0.2, zf - 0.03), (P_X + 0.85, y + 0.62, zf + 0.02), WHITE)             # the label
    b.span((P_X + 0.62, y + 0.42, zf - 0.06), (P_X + 0.78, y + 0.56, zf - 0.02), RED)              # its stamp
    for i in range(2):                                                                             # two address lines
        b.span((P_X + 0.32, y + 0.27 + 0.1 * i, zf - 0.055), (P_X + 0.56, y + 0.31 + 0.1 * i, zf - 0.02), INK)
    _tied(b, P_X + P2_DX, P_Z + P2_DZ, y + P1[1] - 0.02, P2, BOX_B, wide=0.1)
    _tied(b, 2.55, -0.45, y, (0.8, 0.5, 0.62), BOX_B, wide=0.08)


def _crate(b):
    """A wooden crate of letters at the front, between the box and the parcels."""
    x0, x1, z0, z1, y = -0.62, 0.48, -0.82, -0.16, PL_H - 0.02
    b.span((x0, y, z0), (x1, y + 0.36, z1), WOOD)
    b.span((x0 - 0.04, y + 0.3, z0 - 0.04), (x1 + 0.04, y + 0.42, z1 + 0.04), DARK)                # the rim
    for sx in (-1, 1):                                                                             # a slat each end
        xa = x0 + 0.12 if sx < 0 else x1 - 0.24
        b.span((xa, y + 0.01, z0 - 0.025), (xa + 0.12, y + 0.3, z0 + 0.02), DARK)
    for i, sw in enumerate(LETTERS):
        zc = z0 + 0.1 + 0.115 * i
        dx, up = 0.05 * ((i * 3) % 4 - 1.5), 0.12 + 0.05 * ((i * 2) % 3)
        b.box(((x0 + x1) / 2 + dx, y + 0.2 + (up + 0.46) / 2, zc), (0.78, up + 0.46, 0.05), sw, rot=_rz(4 * (i % 3 - 1)))


def _pad(pad, glow, icon):
    """The walk-in pad: a flat disc on the ground (the part WalkCircle), a glowing rim, and in the middle a card
    with an envelope, a red seal on its flap and two paw prints walking to the box."""
    z = RING_Z
    pad.cyl((0, 0.06, z), RING_R, 0.12, SKY, segments=24)
    glow.b.ring(RB.p(0, 0.09, z), RING_R + 0.03, 0.16, 0.16, "bow_sky", segments=24, bevel=False)
    icon.span((-1.45, 0.05, z - 1.05), (1.45, 0.16, z + 1.05), BUTTER)                              # the card
    hw, hd = 1.05, 0.68
    icon.span((-hw, 0.08, z - hd), (hw, 0.2, z + hd), WHITE)                                       # the envelope
    drop = hd * 1.0                                                                                # the flap, to the middle
    lean = math.degrees(math.atan2(drop, hw))
    for sx in (-1, 1):
        icon.box((sx * hw / 2, 0.21, z + hd - drop / 2), (math.hypot(hw, drop) + 0.04, 0.05, 0.1), INK,
                 rot=_ry(-sx * lean))
    icon.cyl((0, 0.225, z + hd - drop), 0.24, 0.09, RED, segments=10)                              # the seal
    for (px, pz, k) in ((0.72, z - 0.4, 1.0), (0.34, z - 0.5, 0.85)):                              # the paw prints
        icon.span((px - 0.1 * k, 0.15, pz - 0.09 * k), (px + 0.1 * k, 0.23, pz + 0.09 * k), RED)
        for dx in (-0.13, 0.0, 0.13):
            dz = 0.17 if dx else 0.2
            icon.span((px + (dx - 0.045) * k, 0.15, pz + (dz - 0.045) * k),
                      (px + (dx + 0.045) * k, 0.23, pz + (dz + 0.045) * k), RED)


def _cap(mat, name, top, k):
    """A navy postman's cap with a red band, an ink peak and a gold badge, its band on the top of the keeper's head
    at `top` (a Blender point), sized by the cat's scale k. As wide as the head and taller than the ears, so the ears
    are inside it and nothing small stands out past the cap's outline. Its origin is `top`."""
    b = Builder()
    b.cyl_base((0, 0, 0), 0.455 * k, 0.08 * k, RED, segments=12, bevel=False)                  # the band, on the head
    b.cyl_base((0, 0, 0.08 * k), 0.43 * k, 0.17 * k, NAVY, segments=12, bevel=False)           # the crown
    b.cyl_base((0, 0.02 * k, 0.25 * k), 0.5 * k, 0.07 * k, NAVY, segments=12, bevel=False)     # its wide flat top
    b.box((0, -0.53 * k, 0.03 * k), (0.6 * k, 0.26 * k, 0.045 * k), INK, bevel=False,
          rot=(math.radians(-12), "X"))                                                        # the peak, tipped down
    b.box((0, -0.435 * k, 0.15 * k), (0.2 * k, 0.04 * k, 0.13 * k), GOLD, bevel=False)         # the badge
    return _tris(b.finalize(name, mat, bevel=0, location=tuple(top)))


def _keeper_at():
    """Where stand_cats.keeper is asked to stand the keeper: (x, back, top) in its Blender terms, so that the feet
    come down on the middle of the top parcel at FEET."""
    k = cats.scale_of(KEEPER, "work")
    (_cx, cy, _cz), (_sx, sy, _sz) = cats.B_CHEST_C, cats.B_CHEST_S
    y = (P_Z + P2_DZ) - cats.S_LEG_XY["LegB1"][1] * k            # Blender y is Roblox z
    return -(P_X + P2_DX), y - stand_cats.GAP - (sy / 2 - cy) * k, stand_cats.top_for(KEEPER, FEET), y


def build(mat, square=False):
    """The stand. `square` draws the town map pin's square post box (issue 2465) in place of the pillar box."""
    b, bulb, pad, glow, icon, box = RB(), RB(), RB(), RB(), RB(), RB()
    _plinth(b)
    if square:
        _square_box(b)
    else:
        _post_box(b)
    _board(b, bulb)
    _parcels(b)
    _crate(b)
    _pad(pad, glow, icon)
    box.span(BOX[0], BOX[1], WHITE)
    out = [_tris(b.finalize(NAME, mat)), bulb.finalize(NAME + "_Bulb_Glow", mat), _tris(pad.finalize(NAME + "_WalkCircle", mat)),
           glow.finalize(NAME + "_Ring_Glow", mat), _tris(icon.finalize(NAME + "_RingIcon_Decor", mat)),
           box.finalize(NAME + "_Barrier", mat)]
    # the keeper on the top parcel, the paw nearer the post box waving. The parcels are its step, so none is built.
    x, back, top, _y = _keeper_at()
    kept, head_top = stand_cats.keeper(mat, NAME + "_Keeper", KEEPER, x, back, top, wave=1, step=None)
    cap = _cap(mat, NAME + "_Keeper_Prop", head_top, cats.scale_of(KEEPER, "work"))
    return out + kept + [cap]


def seat():
    """The keeper's pivot in Blender space: the top of the parcels under its feet."""
    x, _back, top, y = _keeper_at()
    return (x, y, stand_cats.step_for(KEEPER, top))


def rbx_extras():
    prompt = Matrix.Translation(Vector(RB.p(*PROMPT)))
    atts = [(NAME, "PromptAnchor", prompt), (NAME, "Prompt", prompt),
            (NAME, "BangAnchor", Matrix.Translation(Vector(RB.p(0.0, BOARD_Y1 + 2.0, BOARD_Z)))),
            (NAME, "CatSeat", Matrix.Translation(Vector(seat()))),
            (NAME, "Stand", Matrix.Translation(Vector(RB.p(0.0, 0.0, RING_Z))))]
    return {"attachments": atts, "nest": {"_Keeper_Prop": "_Keeper_Head"},
            "attributes": {"RingRadius": {"Float64": RING_R}, "KeeperScale": {"Float64": float(KEEPER["scale"])}}}


def build_pin(mat):
    """The town map pin's stand (ui_renders.TOWN_PINS "Feedback"): the square post box in place of the pillar box."""
    return build(mat, square=True)


ASSETS = {NAME: (build, 6000)}
EXTRAS = {NAME: rbx_extras}
