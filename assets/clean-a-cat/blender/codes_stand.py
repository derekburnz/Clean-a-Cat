"""The Codes stand (issue 2342; Design's cat-cafe-stations.md, pick 5): a little red post office kiosk with a
keeper cat in a postman's cap behind the desk, and a ticket on the walk-in ring in front.

Ported from Derek's Catch a Cat Cafe Codes Cat (derekburnz/Cat-Cafe, assets/cat-cafe/blender/stations.py,
`CatCafe_Street_CodesCat`, 219 parts): the same desk with an envelope front and a gold paw seal, the bell, the
letters and the rubber stamp on the counter, the pigeonhole wall, the striped awning with a scalloped edge, the
CODES sign with a ticket at each end and a lamp over it. It replaces our first stall (#1769: a counter under a
flat roof, 28 parts) under the same name, so the game places it with no code change.

  CleanACat_Prop_CodeStall     the kiosk. Pivot on the ground, the front (-Y here, the LookVector in Roblox) toward
                               the players. Corner posts frame the wall, and its back has an envelope and a
                               gold letter slot for players coming from behind. The kiosk stands from 2.45 studs in front of the pivot to 1.25 behind
                               it: the street's `CodeStallSpot` is 1.2 studs from the curb, so the back stays on
                               the pavement. About 5.9 wide and 8.6 high.
    `_Barrier`                 one invisible solid box round the whole kiosk (CanQuery off: the camera and taps pass
                               through). Every visible part is walk-through, so this box is all a phone collides
                               with, and nobody climbs the counter or stands in the keeper.
    `_Keeper_<Piece>`          the keeper (stand_cats.py, issue 2323): our own standing cat on a step behind the
                               desk, waving, jointed like any cat (Head with its eyes and ears, Tail, LegF1, LegF2,
                               LegB1, LegB2) so Motion-FX can blink it, flick its ears and tip its cap.
    `_Keeper_Prop`             the postman's cap, inside the Head Model: it turns with the head.
    `_Keeper_Step`             the cushioned stool the keeper stands on.
    `_Bulb_Glow`               the lamp over the sign (Neon).
    `_CodesCircle`             the walk-in ring on the ground in front: one flat disc, the exporter's walk-in circle
                               (Neon, 0.85 see-through, CanTouch on). 4 studs across here so it fits the street's
                               pavement; the town's walk-up ring (issue 2335) may draw its own and hide this one.
    `_Ring_Glow`               the ring's rim (Neon).
    `_Ticket_Decor`            the code ticket in the middle of the ring with a paw stamp, plain so the glow does
                               not wash it out.

  Attachments, in the main object's biggest part:
    PromptAnchor   the middle of the desk front, 3 studs up: where a prompt or the ring's card hangs
    Prompt         the same spot under the old stall's name, which StreetDressRules.STALL_PROMPT reads
    BangAnchor     2 studs over the sign, for the shared red "!" (UI/Components/ReadyBang)
    CatSeat        the top of the keeper's stool, facing the front: the keeper's pivot
    Stand          the middle of the walk-in ring on the ground
  Root attributes: RingRadius (the ring's), KeeperScale (the keeper cat's).

What changed from Cat Cafe's build, and why:
  * our colours: the post office red stays (it is the feedback mailbox's red), the awning is our bubblegum and
    white, the wall spa cream, the trims butter and mint, the keeper our marmalade stand keeper
  * the keeper stands on a stool (stand_cats.py, the game's own cat) where theirs sits: same hinged pieces
  * no balls: the bell, the stamp's knob and the bulb are blocks and short cylinders (a ball is about 430 triangles
    in Roblox, a block 12), and the lamp's shade is one block instead of a cone of stacked bands
  * the pivot is toward the back and the ring is 4 studs across, to fit our street's pavement
  * one collision box instead of every big part colliding
  * every piece rests on another by a whole face (library/areas/model/tools/grounded.py walks the parts up from the
    ground)
"""

import math

from mathutils import Matrix, Vector

import cats
import rbx_export
import stand_cats
from common import RB, Builder, text_width
from stations import _tris

NAME = "CleanACat_Prop_CodeStall"
rbx_export.MODEL_PROPS["_CodeStall"] = {"ModelStreamingMode": "Atomic"}   # the keeper's pieces turn about their pivots

# colours (palette.py swatches)
RED, WHITE, CREAM, WOOD, DARK = "shirt_red", "offwhite", "spa_cream", "caramel_wood", "dark_wood"
GOLD, INK, PINK, MINT, BUTTER = "rarity_legend", "fur_ink", "spa_bubblegum", "spa_mint", "pastel_butter"
LETTERS = (WHITE, BUTTER, PINK, MINT, "pastel_lilac", WHITE, "spa_sky", PINK)   # the letters in the pigeonholes

# Roblox studs from the pivot: x across (a player facing the kiosk has +x at their left), y up, z away from them
DESK_W, DESK_H, DESK_FRONT, DESK_BACK = 4.8, 2.6, -2.2, -1.0
TOP = DESK_H + 0.25                 # the counter top's upper face
WALL_Z = 0.75                       # the pigeonhole wall's front face
WALL_HW, WALL_TOP = 2.7, 6.0
SIGN_Y0, SIGN_Y1 = WALL_TOP + 0.25, WALL_TOP + 2.0
SIGN_Z = WALL_Z - 0.05              # the sign's front face
PROMPT = (0.0, 3.0, DESK_FRONT - 0.2)
RING_R = 2.0
RING_Z = DESK_FRONT - 0.5 - RING_R  # the ring's middle, its edge half a stud in front of the desk
BOX = ((-2.95, 0.1, DESK_FRONT - 0.25), (2.95, SIGN_Y1 + 0.1, WALL_Z + 0.5))   # the collision box, lo and hi

# the keeper: our marmalade stand keeper (issue 2323) in a postman's red jacket with gold trim
KEEPER = dict(rarity="Common", pattern="solid", fur="fur_marmalade", second="fur_marmalade", eyes="eye_mint",
              muzzle="fur_cream", socks="fur_cream", eye_k=1.08, smock=(RED, GOLD), scale=1.55)
KEEPER_X = 0.0


def _rz(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Z")


def _rx(deg):
    return Matrix.Rotation(math.radians(deg), 3, "X")


def _ry(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Y")


def _envelope(b, x0, x1, y0, y1, z, out):
    """An envelope on a wall face at depth z, its flap folded down and a gold seal; `out` is -1 on a front face
    (toward the players) and 1 on a back face."""
    b.span((x0, y0, z + out * 0.06), (x1, y1, z - out * 0.01), WHITE)
    half, drop = (x1 - x0) / 2, (y1 - y0) * 0.46
    lean = math.degrees(math.atan2(drop, half))
    for sx in (-1, 1):                                    # the flap's two edges, from the top corners to the seal
        b.box(((x0 + x1) / 2 + sx * half / 2, y1 - drop / 2, z + out * 0.08), (math.hypot(half, drop) + 0.05, 0.1, 0.05),
              INK, rot=_rz(sx * lean))
    b.cyl(((x0 + x1) / 2, y1 - drop, z + out * 0.1), 0.22, 0.07, GOLD, axis="Z", segments=10)
    return ((x0 + x1) / 2, y1 - drop)


def _desk(b):
    hw = DESK_W / 2
    b.span((-hw, 0.05, DESK_FRONT), (hw, DESK_H, DESK_BACK), RED)                                        # inside the kick
    b.span((-hw - 0.05, 0, DESK_FRONT - 0.05), (hw + 0.05, 0.35, DESK_BACK + 0.05), WHITE)               # kick
    b.span((-hw - 0.2, DESK_H - 0.01, DESK_FRONT - 0.2), (hw + 0.2, TOP, DESK_BACK + 0.1), WOOD)           # top
    b.span((-hw - 0.22, DESK_H - 0.06, DESK_FRONT - 0.22), (hw + 0.22, DESK_H + 0.04, DESK_FRONT - 0.16), GOLD)
    z = DESK_FRONT
    sx_, sy_ = _envelope(b, -1.1, 1.1, 0.75, 2.15, z, -1)                                               # the front
    for (dx, dy, r) in ((0, -0.04, 0.08), (-0.1, 0.09, 0.035), (0, 0.12, 0.035), (0.1, 0.09, 0.035)):    # a red paw
        b.span((sx_ + dx - r, sy_ + dy - r, z - 0.155), (sx_ + dx + r, sy_ + dy + r, z - 0.13), RED)      # on the seal
    for sx in (-1, 1):                                                                                   # side panels
        b.span((sx * hw - 0.06, 0.35, z + 0.2), (sx * hw + 0.06, DESK_H - 0.2, DESK_BACK - 0.2), WHITE)
    # on the counter: a bell, a stack of letters and a rubber stamp on its pad
    zc = (DESK_FRONT + DESK_BACK) / 2
    b.cyl((1.55, TOP + 0.04, zc), 0.32, 0.08, DARK, segments=10)
    b.cyl((1.55, TOP + 0.17, zc), 0.25, 0.18, GOLD, segments=10)
    b.cyl((1.55, TOP + 0.3, zc), 0.15, 0.08, GOLD, segments=8)
    b.span((1.5, TOP + 0.34, zc - 0.05), (1.6, TOP + 0.46, zc + 0.05), GOLD)
    for i, sw in enumerate((WHITE, BUTTER, PINK, MINT)):
        b.box((-1.5 + 0.03 * (i % 2), TOP + 0.04 + 0.08 * i, zc), (0.9, 0.08, 0.6), sw, rot=_ry(6 * (i - 1.5)))
    b.span((0.8, TOP, zc - 0.35), (1.1, TOP + 0.12, zc - 0.05), INK)                 # the ink pad, clear of the keeper
    b.span((0.89, TOP + 0.12, zc - 0.26), (1.01, TOP + 0.5, zc - 0.14), DARK)
    b.span((0.84, TOP + 0.5, zc - 0.31), (1.06, TOP + 0.7, zc - 0.09), DARK)


def _wall(b):
    """The pigeonhole wall with its crown, and an envelope on its back for players coming from behind."""
    hw, top = WALL_HW, WALL_TOP
    b.span((-hw, 0.03, WALL_Z), (hw, top, WALL_Z + 0.3), CREAM)
    for sx in (-1, 1):                                                                                   # corner posts
        lo, hi = sorted((sx * (hw - 0.2), sx * (hw + 0.05)))
        b.span((lo, 0, WALL_Z - 0.05), (hi, top + 0.05, WALL_Z + 0.35), WOOD)             # up into the crown
    b.span((-hw - 0.15, top, WALL_Z - 0.15), (hw + 0.15, top + 0.25, WALL_Z + 0.45), WOOD)
    k = 0
    for sx in (-1, 1):
        for col in range(2):
            x0 = sx * (1.25 + col * 0.72)
            for row in range(4):
                y0 = 2.9 + row * 0.72
                lo, hi = sorted((x0, x0 + sx * 0.66))
                b.span((lo, y0, WALL_Z - 0.5), (hi, y0 + 0.06, WALL_Z + 0.01), WOOD)                       # shelf
                if (row + col) % 2 == 0:
                    b.span((lo + 0.1, y0 + 0.06, WALL_Z - 0.4), (hi - 0.1, y0 + 0.4, WALL_Z - 0.3), LETTERS[k % len(LETTERS)])
                    k += 1
            for x in (x0, x0 + sx * 0.66):
                b.span((x - 0.03, 2.86, WALL_Z - 0.53), (x + 0.03, 5.68, WALL_Z + 0.01), WOOD)              # dividers
    zb = WALL_Z + 0.3
    b.span((-hw + 0.2, 0, zb), (hw - 0.2, 0.6, zb + 0.04), RED)                                   # a red skirt
    _envelope(b, -1.2, 1.2, 1.9, 3.5, zb, 1)
    b.span((-0.75, 4.3, zb), (0.75, 4.9, zb + 0.05), GOLD)                                               # a letter slot
    b.span((-0.55, 4.52, zb + 0.03), (0.55, 4.68, zb + 0.07), INK)


def _awning(b, stripes):
    """A striped awning from the top of the wall out over the desk, a round scallop at the end of each stripe."""
    hw, top = WALL_HW, WALL_TOP
    n, z_in, z_out, drop = 8, WALL_Z + 0.2, DESK_FRONT - 0.1, 0.6
    depth = z_in - z_out
    tilt = math.degrees(math.atan2(drop, depth))
    wide = (2 * hw + 0.4) / n
    for i in range(n):
        x = -hw - 0.2 + wide * (i + 0.5)
        sw = stripes[i % 2]
        b.box((x, top - 0.05 - drop / 2, (z_in + z_out) / 2), (wide, 0.12, math.hypot(depth, drop)), sw, rot=_rx(-tilt))
        b.cyl((x, top - 0.05 - drop - 0.02, z_out - 0.02), wide / 2, 0.1, sw, axis="Z", segments=8)


def _ticket(b, cx, cy, z, out, w=0.9, h=0.6):
    """A small gold code ticket on the sign's face, two dark lines on it."""
    b.span((cx - w / 2, cy - h / 2, z + out * 0.05), (cx + w / 2, cy + h / 2, z - out * 0.01), GOLD)
    for dy in (-0.12, 0.12):
        b.span((cx - w * 0.31, cy + dy - 0.03, z + out * 0.08), (cx + w * 0.31, cy + dy + 0.03, z + out * 0.04), DARK)


def _sign(b, bulb):
    """The CODES sign standing on the wall's crown, read from both sides, a ticket at each end and a lamp over it."""
    text, px = "CODES", 0.22
    w = text_width(text, px) + 2.4
    y0, y1, zf, zr = SIGN_Y0, SIGN_Y1, SIGN_Z, SIGN_Z + 0.3
    b.span((-w / 2, y0 + 0.05, zf), (w / 2, y1 - 0.05, zr), WHITE)                                         # the board, in its frame
    for (xa, xb, ya, yb) in ((-w / 2 - 0.15, w / 2 + 0.15, y0 - 0.01, y0 + 0.15), (-w / 2 - 0.15, w / 2 + 0.15, y1 - 0.15, y1 + 0.01),
                             (-w / 2 - 0.15, -w / 2 + 0.01, y0 + 0.15, y1 - 0.15), (w / 2 - 0.01, w / 2 + 0.15, y0 + 0.15, y1 - 0.15)):
        b.span((xa, ya, zf - 0.08), (xb, yb, zr + 0.04), RED)                                            # the frame
    tw = text_width(text, px)
    ty = (y0 + y1) / 2 - 2.5 * px
    b.text(text, (tw / 2, ty, zf + 0.01), px, 0.07, RED, right=(-1, 0, 0))        # for a player in front
    b.text(text, (-tw / 2, ty, zr - 0.01), px, 0.07, RED, right=(1, 0, 0))        # and from behind
    for sx in (-1, 1):
        _ticket(b, sx * (w / 2 - 0.7), (y0 + y1) / 2, zf, -1)
        _ticket(b, sx * (w / 2 - 0.7), (y0 + y1) / 2, zr, 1)
    b.span((-0.05, y1, zf + 0.1), (0.05, y1 + 0.6, zf + 0.2), INK)                                       # the lamp's arm
    b.span((-0.05, y1 + 0.5, zf - 0.6), (0.05, y1 + 0.6, zf + 0.1), INK)
    b.span((-0.28, y1 + 0.32, zf - 0.88), (0.28, y1 + 0.5, zf - 0.32), INK)                              # its shade
    bulb.span((-0.14, y1 + 0.14, zf - 0.74), (0.14, y1 + 0.32, zf - 0.46), "lamp_warm")


def _ring(pad, glow, ticket):
    """The walk-in ring: a flat disc on the ground (the part CodesCircle), a glowing rim, and in the middle a code
    ticket with a paw stamp, its stub torn off along a dashed line."""
    pad.cyl((0, 0.04, RING_Z), RING_R, 0.08, BUTTER, segments=24)
    glow.b.ring(RB.p(0, 0.06, RING_Z), RING_R + 0.03, 0.14, 0.1, BUTTER, segments=24, bevel=False)
    y0, y1 = 0.08, 0.14
    k = RING_R / 6.0
    hw, hd, notch, end = 2.7 * k, 1.55 * k, 0.45 * k, 0.6 * k    # half width, half depth, the side notches, the end strips
    ticket.span((-hw + end, y0, RING_Z - hd), (hw - end, y1, RING_Z + hd), RED)
    for sx in (-1, 1):
        xa, xb = sorted((sx * (hw - end), sx * hw))
        for sz in (-1, 1):
            za, zb = sorted((RING_Z + sz * notch, RING_Z + sz * hd))
            ticket.span((xa, y0, za), (xb, y1, zb), RED)
    tx = 1.25 * k                                                                             # the tear line
    for dz in (-1.1, -0.55, 0.0, 0.55, 1.1):
        ticket.span((tx - 0.09 * k, y1, RING_Z + (dz - 0.17) * k), (tx + 0.09 * k, y1 + 0.02, RING_Z + (dz + 0.17) * k), WHITE)
    px, pz = -0.55 * k, RING_Z - 0.15 * k                               # the paw stamp, toes toward the desk
    ticket.cyl((px, y1 + 0.015, pz - 0.25 * k), 0.55 * k, 0.03, WHITE, segments=12)
    for (dx, dz) in ((-0.62, 0.38), (-0.22, 0.72), (0.22, 0.72), (0.62, 0.38)):
        ticket.cyl((px + dx * k, y1 + 0.015, pz + dz * k), 0.22 * k, 0.03, WHITE, segments=8)


def _cap(mat, name, top, k):
    """A red postman's cap with an ink band and peak and a gold badge, its band on the top of the keeper's head at
    `top` (a Blender point), sized by the cat's scale k. As wide as the head and taller than the ears, so the ears
    are inside it and nothing small stands out past the cap's outline. Its origin is `top`."""
    b = Builder()
    b.cyl_base((0, 0, 0), 0.455 * k, 0.08 * k, INK, segments=12, bevel=False)                 # the band, on the head
    b.cyl_base((0, 0, 0.08 * k), 0.43 * k, 0.17 * k, RED, segments=12, bevel=False)           # the crown
    b.cyl_base((0, 0.02 * k, 0.25 * k), 0.5 * k, 0.07 * k, RED, segments=12, bevel=False)     # its wide flat top
    b.box((0, -0.53 * k, 0.03 * k), (0.6 * k, 0.26 * k, 0.045 * k), INK, bevel=False,
          rot=(math.radians(-12), "X"))                                                       # the peak, tipped down
    b.box((0, -0.435 * k, 0.15 * k), (0.2 * k, 0.04 * k, 0.13 * k), GOLD, bevel=False)        # the badge
    return _tris(b.finalize(name, mat, bevel=0, location=tuple(top)))


def build_codes_stand(mat, stripes=(PINK, WHITE)):
    b, bulb, pad, glow, ticket, box = RB(), RB(), RB(), RB(), RB(), RB()
    _desk(b)
    _wall(b)
    _awning(b, stripes)
    _sign(b, bulb)
    _ring(pad, glow, ticket)
    box.span(BOX[0], BOX[1], WHITE)
    out = [_tris(b.finalize(NAME, mat)), bulb.finalize(NAME + "_Bulb_Glow", mat), _tris(pad.finalize(NAME + "_CodesCircle", mat)),
           glow.finalize(NAME + "_Ring_Glow", mat), _tris(ticket.finalize(NAME + "_Ticket_Decor", mat)),
           box.finalize(NAME + "_Barrier", mat)]
    # the keeper on its stool behind the desk: the chest just behind the counter top's back edge (Blender y is
    # Roblox z), the cat's left paw waving
    kept, head_top = stand_cats.keeper(mat, NAME + "_Keeper", KEEPER, -KEEPER_X, DESK_BACK + 0.1, TOP, wave=1,
                                       step=(DARK, PINK))
    cap = _cap(mat, NAME + "_Keeper_Prop", head_top, cats.scale_of(KEEPER, "work"))
    return out + kept + [cap]


def seat():
    """The keeper's pivot in Blender space: the top of its stool under its feet."""
    k = cats.scale_of(KEEPER, "work")
    (_cx, cy, _cz), (_sx, sy, _sz) = cats.B_CHEST_C, cats.B_CHEST_S
    return (-KEEPER_X, DESK_BACK + 0.1 + stand_cats.GAP + (sy / 2 - cy) * k, stand_cats.step_for(KEEPER, TOP))


def rbx_extras():
    prompt = Matrix.Translation(Vector(RB.p(*PROMPT)))
    atts = [(NAME, "PromptAnchor", prompt), (NAME, "Prompt", prompt),
            (NAME, "BangAnchor", Matrix.Translation(Vector(RB.p(0.0, SIGN_Y1 + 2.0, SIGN_Z + 0.15)))),
            (NAME, "CatSeat", Matrix.Translation(Vector(seat()))),
            (NAME, "Stand", Matrix.Translation(Vector(RB.p(0.0, 0.0, RING_Z))))]
    return {"attachments": atts, "nest": {"_Keeper_Prop": "_Keeper_Head"},
            "attributes": {"RingRadius": {"Float64": RING_R}, "KeeperScale": {"Float64": float(KEEPER["scale"])}}}


ASSETS = {NAME: (build_codes_stand, 5000)}
EXTRAS = {NAME: rbx_extras}
