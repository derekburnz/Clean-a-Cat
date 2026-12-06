"""Customers' things and the spa's small props (issue #16).

  CleanACat_Prop_Carrier      the pet carrier a customer holds (reworked in #449, the owner on 2026-11-25: the old
                              one with its grey bars looked "depressing"). A little house with no bars: a tray with
                              a cushion, a shell with a sloped roof, a chunky handle and an open front (-Y) the
                              cat looks out of over a low scalloped gate with a paw print. The gate is its own
                              child Model, `..._Door_Swing`, pivoted at its hinge on the cat's left side (+X in
                              Blender): turn it about its pivot's up axis by up to 110 degrees to open it.
                              Attachment `CatSeat` on the tray: a walking cat's pivot goes there, facing out of the
                              front, at ScaleTo(CatScale) (root attribute, 0.7) so its ears stay under the roof.
                              Attachment `Grip` at the handle, 1.95 up, for welding it to a customer's hand (#446:
                              it was 2.66 up and the carrier 2.3 tall, too tall to hang from a hand). 1.36 wide,
                              2.0 long, 1.75 to the roof.
  CleanACat_Prop_CarrierSky   the same carrier in two more looks (CARRIERS below), so a line of customers is not
  CleanACat_Prop_CarrierButter  three of one thing: sky with cat ears and stars, butter with a paw badge. The first
                              is cream on a bubblegum tray with a bow and hearts.
  CleanACat_Prop_CarrierRoyal   the special customers' carrier (#476): lilac and gold with a crown on the roof
  CleanACat_Prop_StrayBox     a soft cardboard box with its flaps folded out and a bubblegum blanket inside;
                              `CatSeat` on the blanket for a sitting cat.
  CleanACat_Prop_ChanceBoard  a standing board on two legs by the entrance. Its face part is named `Screen` (front,
                              -Z in Roblox) for Design-Agent's SurfaceGui with the cats and their chances. The Model is
                              tagged `ChanceBoard` and streams in whole.
  CleanACat_Prop_QueueMat     a welcome mat with two paw prints, where a customer waits (put one at each SpotQueue).
  CleanACat_Prop_Cushion      a round pastel cushion for the display window, `CatSeat` on top for a sitting cat at
                              ScaleTo(CatScale) (root attribute, 1.3); one at each SpotWindow.
  CleanACat_Prop_TipJar       the window cats' tip jar: glass, a coin `Fill` the game sizes, a `Screen` label (SpotTipJar).
  CleanACat_Prop_WindowSign   the spa's name sign on the front wall, a `Screen` face for the name (SpotSign).
  CleanACat_Prop_BuildPad     where a locked station will go (#18): a cream floor square inside a dashed pastel tape
                              border, two cones at the front corners, a stack of planks and a small sign at the back
                              whose face is a `Screen` part (front, -Z in Roblox) for the station's name and price.
                              The size of a station pad (SpotStation2, SpotStation3); remove it when the station
                              is built there.
  CleanACat_Prop_CrateCorner  where a crate the player holds waits (SpotCrateCorner, switch crateCorner, issue 1246):
                              an oval bubblegum rug the crate stands on, a gold and butter dashed border, two paw prints
                              walking up to its front, and two lilac posts behind it with gold stars and pastel bunting between
                              them, so the corner reads as the place a prize turns up. Put it on SpotCrateCorner
                              with the crate; the posts stand 2.05 behind the pivot, clear of the crate's lid when
                              it opens (110 degrees, its edge 1.7 behind). 4.0 wide, 4.4 deep, 3.6 to the stars.

  CleanACat_Prop_IdeasBoard   the street's ideas board (issue 1767): a wide notice board under a little roof, a heart and
                              a light bulb for a header, the face a `Screen` for what is new and shipped ideas.
  CleanACat_Prop_FeedbackStand  the feedback station (issue 1766): a letter box, a small `Screen` board and a round
                              step-on pad with an envelope on it (Attachment `Pad`).
  CleanACat_Prop_WaitingSign  the empty spa's sign (issue 1773): a board hung from a post with a gold key and an open
                              door for a picture and a `Screen` strip for the words. Take it away when a player
                              takes the plot.
  CleanACat_Prop_BowTable     the wash scene's bow table (issue 1720, Derek on 2026-12-04: "add a little table on the
                              side of minigame scene with the bow on it so they can grab off that instead of it
                              floating"): a low butter side table on four sky legs with a mint shelf and a rolled
                              towel under it, and three cream cradles on top. Attachments `BowSpot1`, `BowSpot2` and
                              `BowSpot3` (left to right as the player sees it) are where a bow button's pivot goes at
                              scale 1, its face to the front (-Z in Roblox); the button's disc then stands in its
                              cradle. 3.8 wide, 1.4 deep, 2.0 to the table top, 3.25 to a bow's top.

Pivots at the base centre on the floor, front -Y in Blender (-Z in Roblox), unless noted. Nothing here collides
except the chance board's legs and board.
"""

import math

from mathutils import Matrix, Vector

from common import Builder
from stations import _tris

BOW_TABLE = "CleanACat_Prop_BowTable"

# Carrier: outer size, shell and tray split
# #446: sized so a customer carries it at their side by the handle with a straight arm: the Grip is 1.95 up, under
# a 5 stud customer's hand, and the tray is low. (It was 1.6 x 2.5 x 2.3 with the Grip 2.66 up, which hung under the
# floor from any hand.)
CAR_W, CAR_L, CAR_H = 1.36, 2.0, 1.75
TRAY_H = 0.3
GRIP_H = CAR_H + 0.2    # the middle of the handle's grip, where a hand closes on it
CAT_SCALE = 0.7    # a walking cat rides at ScaleTo(0.7) so its ears stay under the roof (root attribute CatScale)


# The three carriers (#449): one build, a look each. Every look differs in shape as well as colour: the roof's
# ornament and what is on the sides. (shell, tray, gate and handle, cushion, accent, roof ornament, side shape)
CARRIERS = {
    "CleanACat_Prop_Carrier": ("spa_cream", "spa_bubblegum", "spa_mint", "pastel_butter", "bow_pink", "bow", "heart"),
    "CleanACat_Prop_CarrierSky": ("spa_sky", "spa_cream", "pastel_butter", "spa_bubblegum", "spa_cream", "ears",
                                  "star"),
    "CleanACat_Prop_CarrierButter": ("pastel_butter", "spa_mint", "spa_bubblegum", "spa_sky", "spa_cream", "none",
                                     "paw"),
    # the special customers' carrier (#476): lilac and gold, the game's prize colours. Since #486 it has no roof:
    # a special cat's head and back pieces stand taller and wider than a roof allows, and the prize shows on the way in
    "CleanACat_Prop_CarrierRoyal": ("pastel_lilac", "velvet_lilac", "gold_mid", "spa_bubblegum", "gold_mid", "open",
                                    "star"),
}
ROOF_FROM = 1.36        # where the side walls stop and the roof slopes in
ROOF_IN = 0.32         # how far each slope comes in by the top
GATE_H = 0.28          # the gate's straight part; three scallops stand on it
_FRONT = (math.radians(90), "X")           # a flat shape stood up to face the front


def _heart(b, x, y, z, size, sw, sx):
    """A heart `size` wide on the carrier's side at x: two discs and a square on its corner."""
    r = size * 0.27
    for dy in (-1, 1):                         # each piece its own depth, so no two faces share a plane
        b.cyl((x, y + dy * r * 0.86, z + r * 0.45), r, 0.05 + 0.008 * dy, sw, segments=8, bevel=False,
              rot=_on_side(sx))
    k = r * 1.7
    b.box((x, y, z - r * 0.33), (0.066, k, k), sw, bevel=False,
          rot=Matrix.Rotation(math.radians(45), 3, "X"))


def _on_side(sx):
    """Turns a flat shape drawn in (along, up) to face out of the carrier's side sx."""
    return Matrix.Rotation(math.radians(90 * sx), 3, "Z") @ Matrix.Rotation(math.radians(90), 3, "X")


def _carrier(name, mat):
    """A cosy carrier with no bars: the cat looks out of an open house-shaped front over a low scalloped gate."""
    shell, tray, trim, cushion, accent, roof, side = CARRIERS[name]
    w, ln, h = CAR_W, CAR_L, CAR_H
    wt = 0.12
    b = Builder()
    b.box_base((0, 0, 0), (w, ln, TRAY_H), tray)                                    # the tray
    b.box_base((0, 0, TRAY_H - 0.12), (w + 0.08, ln + 0.08, 0.1), "spa_cream")      # a cream lip round its top
    b.box_base((0, 0.0, TRAY_H - 0.06), (w - 0.36, ln - 0.4, 0.1), cushion)          # the cushion the cat stands on
    # the shell: two sides, two roof slopes, the roof and a back the shape of the front opening
    for sx in (1, -1):
        b.box_base((sx * (w / 2 - 0.02 - wt / 2), 0.06, TRAY_H - 0.05), (wt, ln - 0.14, ROOF_FROM - TRAY_H + 0.07),
                   shell, bevel=False)
        if roof == "open":                 # no roof (#486): a gold rail caps each wall and carries the handle's hoop
            b.box_base((sx * (w / 2 - 0.02 - wt / 2 + 0.035), 0.06, ROOF_FROM + 0.01), (wt + 0.07, ln - 0.08, 0.08), trim)
            b.box_base((sx * (w / 2 - 0.02 - wt / 2), 0.06, ROOF_FROM + 0.05), (0.15, 0.2, GRIP_H - ROOF_FROM - 0.07),
                       trim, bevel=False)
            continue
        run, rise = ROOF_IN, h - ROOF_FROM
        slope = math.atan2(rise, run)
        mid = (sx * (w / 2 - 0.02 - run / 2 - 0.045), 0.06, ROOF_FROM + rise / 2 - 0.03)
        b.box(mid, (math.hypot(run, rise) + 0.16, ln - 0.13, wt), shell, bevel=False,
              rot=Matrix.Rotation(sx * slope, 3, "Y"))
    if roof != "open":
        b.box_base((0, 0.06, h - wt), (w - 2 * ROOF_IN + 0.1, ln - 0.12, wt), shell)             # the roof
    x0, x1 = w / 2 - 0.08, w / 2 - ROOF_IN - 0.02
    z0, zs, z1 = TRAY_H - 0.06, ROOF_FROM, h - 0.06
    zm = (z0 + z1) / 2
    back = [(x0, z0 - zm), (x0, zs - zm), (x1, z1 - zm), (-x1, z1 - zm), (-x0, zs - zm), (-x0, z0 - zm)]
    b.prism((0, ln / 2 - wt / 2 - 0.02, zm), [(-x, z) for x, z in reversed(back)], wt, shell, rot=_FRONT)
    # the handle: two posts and a chunky grip
    if roof == "open":                     # the hoop's top bar: the same grip, as wide as the carrier
        b.box((0, 0.06, GRIP_H), (w + 0.06, 0.26, 0.16), trim)
        y, z = ln / 2 - wt / 2 - 0.02, h - 0.07                                    # a little crown on the headboard
        b.box_base((0, y, z), (0.5, 0.2, 0.13), accent, bevel=False)
        for dx, ht in ((-0.17, 0.16), (0.0, 0.24), (0.17, 0.16)):
            b.pyramid((dx, y, z + 0.13), 0.16, ht, accent)
        b.box((0, y - 0.105, z + 0.07), (0.09, 0.03, 0.09), "royal_berry", bevel=False,
              rot=Matrix.Rotation(math.radians(45), 3, "Y"))
    else:
        for sx in (1, -1):
            b.box_base((sx * 0.33, 0.06, h - 0.02), (0.15, 0.2, 0.17), trim, bevel=False)
        b.box((0, 0.06, GRIP_H), (0.9, 0.26, 0.16), trim)
    if roof == "bow":                                                              # a bow on the front of the roof
        y, z = -ln / 2 + 0.18, h + 0.09
        b.box((0, y, z), (0.18, 0.16, 0.18), accent)
        for sx in (1, -1):
            b.sphere((sx * 0.23, y, z + 0.03), 0.2, accent, segments=8, rings=4, scale=(1.0, 0.55, 0.75),
                     rot=Matrix.Rotation(math.radians(-16 * sx), 3, "Y"))
    elif roof == "ears":                                                           # two cat ears on the slopes
        for sx in (1, -1):
            tilt = Matrix.Rotation(math.radians(-14 * sx), 3, "Y")
            b.pyramid((sx * 0.34, -ln / 2 + 0.42, h - 0.08), 0.4, 0.44, shell, rot=tilt)
            b.pyramid((sx * 0.34, -ln / 2 + 0.31, h - 0.07), 0.23, 0.28, "spa_bubblegum", rot=tilt)
    elif roof == "crown":                                                          # a little crown on the roof's front
        y, z = -ln / 2 + 0.3, h - 0.01
        b.box_base((0, y, z), (0.5, 0.3, 0.13), accent, bevel=False)
        for dx, ht in ((-0.17, 0.16), (0.0, 0.24), (0.17, 0.16)):
            b.pyramid((dx, y, z + 0.13), 0.16, ht, accent)
        b.box((0, y - 0.155, z + 0.07), (0.09, 0.03, 0.09), "royal_berry", bevel=False,
              rot=Matrix.Rotation(math.radians(45), 3, "Y"))
    for sx in (1, -1):                                                             # what is on each side
        x, zc = sx * (w / 2 - 0.02 + 0.025), TRAY_H + 0.52
        if side == "heart":
            _heart(b, x, 0.12, zc, 0.52, accent, sx)
            _heart(b, x, -0.5, zc + 0.17, 0.26, "spa_mint", sx)
        elif side == "star":
            b.star((x, 0.0, zc), 0.36, 0.17, 0.05, accent, rot=_on_side(sx))
        else:                                                                      # a round badge with a paw print
            b.cyl((x, 0.1, zc), 0.36, 0.05, accent, segments=14, bevel=False, rot=_on_side(sx))
            px = sx * (w / 2 - 0.02 + 0.06)
            b.box((px, 0.1, zc - 0.07), (0.03, 0.26, 0.17), trim, bevel=False)
            for dy, dz in ((-0.18, 0.07), (-0.06, 0.16), (0.06, 0.16), (0.18, 0.07)):
                b.box((px, 0.1 + dy, zc + dz), (0.03, 0.095, 0.095), trim, bevel=False)
    main = _tris(b.finalize(name, mat))
    # the gate: built from its hinge (the cat's left front corner, +X), the far side at -dw. Low, so the cat's face
    # is in the open above it, with a scalloped top and a paw print
    d = Builder()
    dw = w - 0.24
    d.box((-dw / 2, 0, 0), (dw, 0.09, GATE_H), trim)
    for i in range(3):
        d.cyl((-dw * (2 * i + 1) / 6, 0.0, GATE_H / 2 - 0.02), dw / 6, 0.07, trim, segments=12, bevel=False,
              rot=_FRONT)
    d.box((-dw / 2, -0.055, -0.05), (0.22, 0.03, 0.15), "spa_cream", bevel=False)
    for dx, dz in ((-0.17, 0.05), (-0.06, 0.13), (0.06, 0.13), (0.17, 0.05)):
        d.box((-dw / 2 + dx, -0.055, -0.05 + dz), (0.08, 0.03, 0.08), "spa_cream", bevel=False)
    hinge = (w / 2 - 0.12, -ln / 2 + 0.075, TRAY_H + 0.03 + GATE_H / 2)              # on the shell's front face
    door = _tris(d.finalize(name + "_Door_Swing", mat, bevel=0, location=hinge))
    return [main, door]


def build_carrier(mat):
    return _carrier("CleanACat_Prop_Carrier", mat)


def carrier_rbx_extras(name="CleanACat_Prop_Carrier"):
    return {"attachments": [(name, "CatSeat", Matrix.Translation((0.0, 0.06, TRAY_H))),
                            (name, "Grip", Matrix.Translation((0.0, 0.06, GRIP_H)))],
            "attributes": {"DoorOpenDegrees": {"Float64": 110.0}, "CatScale": {"Float64": CAT_SCALE}}}


BOX = 1.8          # the stray box's outer width and depth
BOX_H = 0.85


def build_stray_box(mat):
    name = "CleanACat_Prop_StrayBox"
    b = Builder()
    t = 0.08
    b.box_base((0, 0, 0), (BOX - 0.04, BOX - 0.04, 0.1), "cardboard", bevel=False)  # floor, inside the walls
    for sy in (1, -1):
        b.box_base((0, sy * (BOX / 2 - t / 2), 0.02), (BOX - 0.02, t, BOX_H), "cardboard", bevel=False)
    for sx in (1, -1):
        b.box_base((sx * (BOX / 2 - t / 2), 0, 0.03), (t, BOX - 2 * t + 0.04, BOX_H - 0.02), "cardboard", bevel=False)
    for sx, sy, ax in ((0, -1, "X"), (0, 1, "X"), (-1, 0, "Y"), (1, 0, "Y")):      # flaps folded out and down
        ang = math.radians(-35 if ax == "X" else 35) * (sy or sx)
        rot = Matrix.Rotation(ang * (-1 if ax == "Y" else 1), 3, ax)
        flap = (BOX - 0.06, 0.55, 0.05) if ax == "X" else (0.55, BOX - 0.1, 0.05)
        off = 0.2                                                                   # hinged on the wall top
        b.box((sx * (BOX / 2 + off), sy * (BOX / 2 + off), BOX_H - 0.14), flap, "cardboard", bevel=False, rot=rot)
    b.box_base((0, 0, 0.09), (BOX - 2 * t - 0.04, BOX - 2 * t - 0.04, 0.22), "spa_bubblegum")      # the blanket
    b.box((0.35, -0.6, 0.38), (0.6, 0.3, 0.2), "spa_bubblegum", rot=Matrix.Rotation(math.radians(20), 3, "Z"))  # a fold
    return [_tris(b.finalize(name, mat))]


def stray_box_rbx_extras():
    return {"attachments": [("CleanACat_Prop_StrayBox", "CatSeat", Matrix.Translation((0.0, 0.0, 0.31)))]}


BOARD_W, BOARD_H, BOARD_Z = 4.0, 3.2, 2.2      # the board, and how high its bottom edge stands


def build_chance_board(mat):
    name = "CleanACat_Prop_ChanceBoard"
    b = Builder()
    for sx in (1, -1):                                                              # two legs with feet
        b.box_base((sx * (BOARD_W / 2 - 0.35), 0.05, 0.02), (0.25, 0.25, BOARD_Z + BOARD_H - 0.22), "wood_light")
        b.box_base((sx * (BOARD_W / 2 - 0.35), 0.05, 0), (0.45, 1.1, 0.12), "wood_light", bevel=False)
    b.box_base((0, 0.1, BOARD_Z), (BOARD_W, 0.26, BOARD_H), "spa_bubblegum")       # the frame
    b.box_base((0, 0.1, BOARD_Z + BOARD_H - 0.02), (BOARD_W * 0.6, 0.2, 0.5), "spa_mint")   # a header
    main = b.finalize(name, mat)
    s = Builder()
    s.box_base((0, -0.04, BOARD_Z + 0.18), (BOARD_W - 0.36, 0.06, BOARD_H - 0.36), "offwhite", bevel=False)
    screen = s.finalize(name + "_Screen", mat, bevel=0)
    return [main, screen]


def build_queue_mat(mat):
    name = "CleanACat_Prop_QueueMat"
    b = Builder()
    b.box_base((0, 0, 0), (2.4, 1.6, 0.08), "spa_bubblegum")
    for x, y, turn in ((-0.45, 0.15, 10), (0.45, -0.2, -10)):                       # two paw prints
        R = Matrix.Rotation(math.radians(turn), 3, "Z")
        b.box_base((x, y, 0.06), (0.36, 0.3, 0.04), "offwhite", bevel=False, rot=R)
        for i, (tx, ty) in enumerate(((-0.17, -0.26), (0.0, -0.32), (0.17, -0.26))):
            p = R @ Vector((tx, ty, 0))
            b.box_base((x + p.x, y + p.y, 0.06), (0.11, 0.11, 0.04 + 0.002 * i), "offwhite", bevel=False, rot=R)
    return [b.finalize(name, mat)]


CUSHION_R, CUSHION_H = 1.15, 0.38
WINDOW_CAT_SCALE = 1.3   # window cats sit at ScaleTo(1.3) so they read from the street and the next plot (CatScale)


def build_cushion(mat):
    """A round pastel cushion for the display window (#17): a fat pad with a puffed top and four tassels."""
    name = "CleanACat_Prop_Cushion"
    b = Builder()
    b.cyl_base((0, 0, 0), CUSHION_R, CUSHION_H - 0.12, "spa_bubblegum", segments=12, bevel=False)
    b.cyl_base((0, 0, CUSHION_H - 0.14), CUSHION_R - 0.06, 0.13, "spa_bubblegum", segments=12, radius2=CUSHION_R - 0.32,
               bevel=False)                                                         # the puffed top
    b.cyl_base((0, 0, CUSHION_H - 0.03), 0.16, 0.04, "spa_cream", segments=8, bevel=False)   # the button
    for a in range(4):                                                              # tassels round the edge
        t = math.radians(45 + 90 * a)
        b.sphere((math.cos(t) * (CUSHION_R - 0.02), math.sin(t) * (CUSHION_R - 0.02), 0.16), 0.11, "spa_cream",
                 segments=6, rings=4)
    return [_tris(b.finalize(name, mat))]


def cushion_rbx_extras():
    return {"attachments": [("CleanACat_Prop_Cushion", "CatSeat", Matrix.Translation((0.0, 0.0, CUSHION_H - 0.03)))],
            "attributes": {"CatScale": {"Float64": WINDOW_CAT_SCALE}}}


BED_R = 1.1              # the basket's outer radius: 2.2 wide in a 2.5 stretch of wall
BED_BASE, BED_PAD = 0.14, 0.22
BED_RIM = (0.24, 0.5)    # the plush rim: how thick, how high
BED_SEAT = BED_BASE - 0.02 + BED_PAD    # the pad's top, where he sits
BED_SIT = (-0.18, -0.06) # his seat off the basket's middle: a sitting cat's tail curls round his left side, so
                         # he sits a little to his right and the tail lies inside the rim, not through it
BED_CAT_SCALE = 1.2      # the mascot sits a little bigger than life, so he reads from the tub and from the street
BED = "CleanACat_Prop_SudsBed"


def build_suds_bed(mat):
    """The mascot's bed (#297, a basket since #333): a low round basket with a cream base, a plush mint rim and a
    bubblegum pad. It stands on the floor just inside the entrance, between the door and the chance board
    (SpotMascot). The first bed stood on a post and read as a cake stand; low on the floor it reads as a cat bed at
    once. The rim is plain: a gold bell tag hung on its front until #1515, and read as a ball stuck to the side
    (Derek, 2026-12-03)."""
    rim_t, rim_h = BED_RIM
    rim_z = BED_BASE - 0.01 + rim_h / 2
    b = Builder()
    b.cyl_base((0, 0, 0), BED_R - 0.06, BED_BASE, "spa_cream", segments=14, bevel=False)             # the base
    b.ring((0, 0, rim_z), BED_R, rim_t, rim_h, "spa_mint", segments=14)                              # the rim
    b.cyl_base((0, 0, BED_BASE - 0.02), BED_R - rim_t + 0.03, BED_PAD, "spa_bubblegum", segments=14, bevel=False)   # the pad
    return [_tris(b.finalize(BED, mat))]


def suds_bed_rbx_extras():
    return {"attachments": [(BED, "CatSeat", Matrix.Translation((*BED_SIT, BED_SEAT)))],
            "attributes": {"CatScale": {"Float64": BED_CAT_SCALE}}}


JAR = (0.9, 0.9, 1.2)    # the glass jar's outer size
JAR_WALL = 0.06


def build_tip_jar(mat):
    """The tip jar (#17, redone in #1714: the owner on 2026-12-04, "redo the tipjar model ... to look much better").
    It was a bare glass box on a slab. Now a little money jar a child reads at once: a bubblegum plinth on four cream
    ball feet, the square glass (its own part, `_Glass`, 0.6 see-through, still one box: see-through parts must never
    overlap, #176, #235) held by four cream corner posts between a gold foot band and a gold collar, a bubblegum lid
    in two steps with a dark coin slot and a big gold coin standing half way into it, a pink bow under the lid and the
    cream label on the front (`Screen`, for a SurfaceGui with the count) with a gold coin over it. The coin fill
    (`Fill`) is the same Block the game sizes: its bottom stays at the root attribute FillBottom and its full height
    is FillHeight; keep it hidden when empty. Attachment `Slot` at the coin slot, +Y up, is where a tossed tip lands
    (Motion-FX's toss). Same footprint as before, 1.81 to the coin's top."""
    return _tip_jar("CleanACat_Prop_TipJar", mat)


COIN_LEVELS = 3                         # how many coin layers the coin jar has, bottom up
COIN_R = 0.16


def _coin_layer(name, mat, level):
    """One layer of the coin jar's coins (child Model `Coins<level>`): a gold heap in the middle with six big coins
    leaning on it, their round faces to the glass, two to the front. Every coin has its own lean and height, so no
    two faces share a plane, and each sinks into the heap, so the layer is one piece."""
    lo = FILL_BOTTOM + (level - 1) * FILL_HEIGHT / COIN_LEVELS
    lh = FILL_HEIGHT / COIN_LEVELS
    c = Builder()
    c.box_base((0, 0, lo + 0.004 * level), (0.44, 0.44, lh - 0.03), "fur_golden", bevel=False)      # the heap
    spots = ((-0.17, -0.25, 0, 62), (0.18, -0.26, 0, 74), (0.26, 0.02, 90, 66), (-0.26, -0.03, -90, 70),
             (0.02, 0.26, 180, 64), (0.0, 0.0, 0, 8 + 5 * level))
    for i, (x, y, turn, lean) in enumerate(spots):
        flat = i == len(spots) - 1                                     # the last coin lies on the heap's top
        z = lo + (lh - 0.02 if flat else lh / 2 + 0.012 * ((i + level) % 3 - 1))
        rot = Matrix.Rotation(math.radians(turn + 9 * ((i * 2 + level) % 3 - 1)), 3, "Z") @ \
            Matrix.Rotation(math.radians(lean), 3, "X")
        c.cyl((x, y, z), COIN_R - 0.012 * (i % 2), 0.045 + 0.004 * i, "pastel_butter" if (i + level) % 2 else "gold_mid",
              segments=10, bevel=False, rot=rot)
    return c.finalize(f"{name}_Coins{level}", mat, bevel=0)


def build_tip_jar_coins(mat):
    """The tip jar with real coins in it (issue 1867, the owner's playtest on 2026-12-06: "make it so it actually
    looks like a tip jar maybe with coins inside of it instead of just yellow grain looking stuff"). The same jar as
    `CleanACat_Prop_TipJar`, but the stretched gold block is gone: the coins are three layers, child Models
    `Coins1` (bottom) to `Coins3`, each a gold heap with six big coins leaning on it, faces to the glass. The game
    shows layers 1 to n for how full the jar is (root attribute CoinLevels = 3) and hides the rest; all hidden is
    an empty jar. The label (`Screen`) is a low banner under the collar, 0.62 by 0.25, so it hides no coin; `Slot` and
    the footprint are the old jar's, which stays for rollback."""
    return _tip_jar("CleanACat_Prop_TipJarCoins", mat, coins=True)


def _tip_jar(name, mat, coins=False):
    w, d, h = JAR
    stand = Matrix.Rotation(math.radians(90), 3, "X")          # a disc stood up to face the front
    b = Builder()
    b.box_base((0, 0, 0.06), (w + 0.14, d + 0.14, 0.08), "spa_bubblegum")                    # the plinth
    for sx in (1, -1):
        for sy in (1, -1):
            b.sphere((sx * (w / 2 - 0.02), sy * (d / 2 - 0.02), 0.07), 0.07, "spa_cream", segments=6, rings=4)
            # a corner post, proud of the glass on both faces so no face shares its plane
            b.box_base((sx * (w / 2 + 0.005), sy * (d / 2 + 0.005), 0.13), (0.07, 0.07, h - 0.09), "spa_cream",
                       bevel=False)
    b.box_base((0, 0, 0.125), (w + 0.05, d + 0.05, 0.07), "gold_mid", bevel=False)             # the foot band
    b.box_base((0, 0, h + 0.03), (w + 0.05, d + 0.05, 0.07), "gold_mid", bevel=False)          # the collar
    b.cyl_base((0, 0, h + 0.09), 0.5, 0.12, "spa_bubblegum", segments=14, bevel=False)         # the lid
    b.cyl_base((0, 0, h + 0.2), 0.4, 0.1, "spa_bubblegum", segments=14, bevel=False, radius2=0.3)
    b.box_base((0, 0, h + 0.29), (0.4, 0.09, 0.02), "fur_black", bevel=False)                  # the coin slot
    b.cyl((0, 0, h + 0.44), 0.17, 0.05, "gold_mid", segments=12, bevel=False, rot=stand)       # a coin going in
    b.cyl((0, -0.03, h + 0.44), 0.11, 0.02, "pastel_butter", segments=10, bevel=False, rot=stand)
    b.cyl((0, 0.03, h + 0.44), 0.11, 0.02, "pastel_butter", segments=10, bevel=False, rot=stand)
    y = -d / 2 - 0.075                                                                         # the bow, on the collar
    b.box((0, y, h + 0.06), (0.1, 0.08, 0.1), "bow_pink", bevel=False)
    for sx in (1, -1):
        b.sphere((sx * 0.13, y, h + 0.07), 0.1, "bow_pink", segments=6, rings=4, scale=(1.0, 0.5, 0.75),
                 rot=Matrix.Rotation(math.radians(-18 * sx), 3, "Y"))
    if not coins:                                              # the coin jar's front is clear: its coins are real
        b.cyl((0, -d / 2 - 0.012, 0.78), 0.13, 0.03, "gold_mid", segments=10, bevel=False, rot=stand)   # a coin over the label
        b.cyl((0, -d / 2 - 0.035, 0.78), 0.08, 0.02, "pastel_butter", segments=8, bevel=False, rot=stand)
    main = _tris(b.finalize(name, mat))
    g = Builder()
    g.box_base((0, 0, 0.145), (w, d, h - 0.11), "glass", bevel=False)
    glass = g.finalize(name + "_Glass", mat, bevel=0)
    s = Builder()
    if coins:                                                  # a low banner under the collar, over the coins' top
        s.box_base((0, -d / 2 - 0.012, 0.93), (0.62, 0.04, 0.25), "spa_cream", bevel=False)
    else:
        s.box_base((0, -d / 2 - 0.012, 0.22), (0.62, 0.04, 0.4), "spa_cream", bevel=False)
    screen = s.finalize(name + "_Screen", mat, bevel=0)
    if coins:
        return [main, glass, screen] + [_coin_layer(name, mat, n) for n in range(1, COIN_LEVELS + 1)]
    f = Builder()
    f.box_base((0, 0, FILL_BOTTOM), (w - 2 * JAR_WALL, d - 2 * JAR_WALL, FILL_HEIGHT), "gold_mid", bevel=False)
    fill = f.finalize(name + "_Fill", mat, bevel=0)
    return [main, glass, fill, screen]


FILL_BOTTOM = 0.15                      # a hair over the glass's floor, inside it
FILL_HEIGHT = 0.8                       # full: a little under the jar's shoulder


def tip_jar_coins_rbx_extras():
    return {"attachments": [("CleanACat_Prop_TipJarCoins", "Slot", Matrix.Translation((0.0, 0.0, JAR[2] + 0.31)))],
            "attributes": {"CoinLevels": {"Float64": float(COIN_LEVELS)}}}


def tip_jar_rbx_extras():
    return {"attachments": [("CleanACat_Prop_TipJar", "Slot", Matrix.Translation((0.0, 0.0, JAR[2] + 0.31)))],
            "attributes": {"FillBottom": {"Float64": FILL_BOTTOM}, "FillHeight": {"Float64": FILL_HEIGHT}}}


SIGN_W, SIGN_H = 6.0, 2.4


SIGN_EDGE = 0.45      # the dark frame showing round the face on every side


def build_window_sign(mat):
    """The spa's name sign on the front wall (#17): a framed board with two brackets and a cream face named `Screen`
    (front, -Z in Roblox) for a SurfaceGui with the player's spa name. Pivot at the middle of its back, which goes
    flat on the wall at the plot's SpotSign.

    The frame is navy with a thin mint lip inside it (#360). It was mint, and on the bubblegum wall the whole sign
    was pastel on pastel: a Studio check measured the cream face at 1.6 to 1 against the wall, sky on or off. No pale
    colour can reach 3 to 1 against that pink (white itself is 1.7 to 1), so the face stays cream for dark name text
    and the frame carries the contrast: navy is over 6 to 1 against the wall and over 9 to 1 against the face. The
    face is the size it was, so a SurfaceGui laid out for it still fits."""
    name = "CleanACat_Prop_WindowSign"
    fw, fh = SIGN_W - 0.5, SIGN_H - 0.5                                             # the face
    b = Builder()
    b.box((0, -0.18, 0), (fw + 2 * SIGN_EDGE, 0.3, fh + 2 * SIGN_EDGE), "pants_navy")   # the frame
    b.box((0, -0.31, 0), (fw + 0.24, 0.06, fh + 0.24), "spa_mint", bevel=False)     # the lip round the face
    for sx in (1, -1):                                                              # brackets into the wall
        b.box((sx * (SIGN_W / 2 - 0.6), -0.02, 0), (0.3, 0.06, SIGN_H - 0.6), "metal", bevel=False)
    main = b.finalize(name, mat)
    s = Builder()
    s.box((0, -0.35, 0), (fw, 0.06, fh), "spa_cream", bevel=False)
    screen = s.finalize(name + "_Screen", mat, bevel=0)
    return [main, screen]


PAD = 4.8          # the build pad's side, just inside the plot's 5 stud station pad
PAD_H = 0.1


def _cone(b, x, y):
    b.box_base((x, y, PAD_H - 0.025), (0.72, 0.72, 0.105), "spa_bubblegum", bevel=False)
    b.cyl_base((x, y, PAD_H + 0.07), 0.3, 1.0, "spa_bubblegum", segments=10, radius2=0.06, bevel=False)
    b.cyl_base((x, y, PAD_H + 0.44), 0.225, 0.18, "offwhite", segments=10, radius2=0.182, bevel=False)   # a band


def build_build_pad(mat):
    name = "CleanACat_Prop_BuildPad"
    b = Builder()
    b.box_base((0, 0, 0), (PAD, PAD, PAD_H), "spa_cream", bevel=False)            # the floor square
    n, t = 5, 0.28                                                                  # tape: 5 dashes a side
    for side in range(4):
        ln = PAD - 0.2 if side < 2 else PAD - 0.2 - 2 * t - 0.08                    # left and right stop short
        step = ln / n
        for i in range(n):
            c = -ln / 2 + step * (i + 0.5)
            sw = "spa_bubblegum" if (i + side) % 2 else "pastel_butter"
            off = PAD / 2 - 0.1 - t / 2
            if side < 2:
                at, size = (c, (1 if side else -1) * off, PAD_H - 0.01), (step - 0.05, t, 0.04)
            else:
                at, size = ((1 if side == 3 else -1) * off, c, PAD_H - 0.01), (t, step - 0.05, 0.04)
            b.box_base(at, size, sw, bevel=False)
    for sx in (1, -1):
        _cone(b, sx * 1.75, -1.75)
    for i in range(3):                                                              # a stack of planks
        rot = Matrix.Rotation(math.radians(8 * (i - 1)), 3, "Z")
        b.box_base((1.3, 0.75, PAD_H + 0.015 + 0.15 * i), (1.6, 0.42, 0.16), "wood_light", bevel=False,
                   rot=rot)
    for sx in (1, -1):                                                              # the sign's posts
        b.box_base((sx * 0.85, 1.75, PAD_H - 0.02), (0.16, 0.16, 1.96), "wood_light", bevel=False)
    b.box_base((0, 1.75, 0.95), (2.1, 0.18, 1.15), "spa_mint")                      # the board
    main = _tris(b.finalize(name, mat))
    s = Builder()
    s.box_base((0, 1.64, 1.04), (1.86, 0.05, 0.97), "offwhite", bevel=False)
    screen = s.finalize(name + "_Screen", mat, bevel=0)
    return [main, screen]


CRATE_CORNER = "CleanACat_Prop_CrateCorner"
CC_RX, CC_RY = 2.0, 1.9      # the rug's half width and half depth: 2.0 keeps it off the Pawdicure pad next to it
CC_POST_X, CC_POST_Y, CC_POST_H = 1.6, 2.05, 3.3
CC_FLAGS = ("spa_bubblegum", "pastel_butter", "spa_mint", "spa_sky", "pastel_lilac")


def _cc_paw(b, x, y, z, turn):
    R = Matrix.Rotation(math.radians(turn), 3, "Z")
    b.box_base((x, y, z), (0.36, 0.3, 0.03), "offwhite", bevel=False, rot=R)
    for i, (tx, ty) in enumerate(((-0.17, -0.26), (0.0, -0.32), (0.17, -0.26))):
        p = R @ Vector((tx, ty, 0))
        b.box_base((x + p.x, y + p.y, z), (0.11, 0.11, 0.03 + 0.002 * (i + 1)), "offwhite", bevel=False, rot=R)


def build_crate_corner(mat):
    """The crate's corner (issue 1246): a bubblegum rug under the lilac crate with a dashed gold border, two paw
    prints walking up to its front, and a little arch of two posts with gold stars and bunting at the back."""
    b = Builder()
    b.cyl_base((0, 0, 0), CC_RY, 0.04, "spa_bubblegum", segments=20, bevel=False, scale=(CC_RX / CC_RY, 1, 1))
    n = 18                                                                          # the dashed border
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        x, y = (CC_RX - 0.2) * math.cos(a), (CC_RY - 0.2) * math.sin(a)
        t = math.atan2((CC_RY - 0.2) * math.cos(a), -(CC_RX - 0.2) * math.sin(a))
        b.box_base((x, y, 0.035), (0.36, 0.14, 0.03 + 0.004 * (i % 2)), "gold_mid" if i % 2 else "pastel_butter",
                   bevel=False, rot=Matrix.Rotation(t, 3, "Z"))
    for x, y, turn in ((-0.38, -1.36, 188), (0.38, -1.42, 172)):                       # paw prints to the front
        _cc_paw(b, x, y, 0.038, turn)
    for sx in (-1, 1):                                                              # the arch's posts
        x = sx * CC_POST_X
        b.cyl_base((x, CC_POST_Y, 0), 0.24, 0.12, "gold_mid", segments=10, bevel=False)
        b.box_base((x, CC_POST_Y, 0.1), (0.16, 0.16, CC_POST_H - 0.1), "pastel_lilac", bevel=False)
        b.sphere((x, CC_POST_Y, CC_POST_H + 0.04), 0.13, "gold_mid", segments=8, rings=5)
        b.star((x, CC_POST_Y, CC_POST_H + 0.3), 0.3, 0.14, 0.08, "gold_mid", rot=(math.pi / 2, "X"))
    top, sag, k = CC_POST_H - 0.12, 0.3, 7                                          # bunting between the posts
    x0, x1 = -CC_POST_X + 0.08, CC_POST_X - 0.08
    pts = [(x0 + (x1 - x0) * j / k, top - sag * 4 * (j / k) * (1 - j / k)) for j in range(k + 1)]
    for j in range(k):
        (xa, za), (xb, zb) = pts[j], pts[j + 1]
        ln = math.hypot(xb - xa, zb - za)
        t = math.atan2(zb - za, xb - xa)
        b.box(((xa + xb) / 2, CC_POST_Y, (za + zb) / 2), (ln + 0.02, 0.03, 0.03), "offwhite", bevel=False,
              rot=Matrix.Rotation(-t, 3, "Y"))
        b.cyl(((xa + xb) / 2, CC_POST_Y, (za + zb) / 2 - 0.17), 0.17, 0.34, CC_FLAGS[j % 5], segments=3,
              bevel=False, radius2=0.0, rot=Matrix.Rotation(math.pi, 3, "X"))
    return [_tris(b.finalize(CRATE_CORNER, mat))]


CAMERA = "CleanACat_Prop_PhotoCamera"
CAM_BODY = (1.4, 0.7, 0.9)       # the camera's body: wide, deep, high (the placeholder block was 1.4 x 1 x 1)
CAM_Z = 2.45                     # the body's middle over the floor: where the placeholder's middle was
CAM_FEET = 0.72                  # how far each tripod foot stands from the middle


def build_photo_camera(mat):
    """The photo step's camera (#344): a small friendly camera on a short tripod beside the tub, the thing the
    player taps to take the after photo. It stood in as a plain block (PH_Buttons.Camera), which the owner saw on dev
    as a black block. Cream body with a bubblegum top, a mint lens ring round a dark lens with a glint, a butter
    flash and a gold shutter button. No writing, no brand. Pivot at the base centre, the lens at the front (-Z in
    Roblox). Attachment `Tap` at the body's middle."""
    w, d, h = CAM_BODY
    top, bottom, front = CAM_Z + h / 2, CAM_Z - h / 2, -d / 2
    quarter = (math.radians(90), "X")                  # lays a cylinder along the front to back line
    b = Builder()
    hub = Vector((0.0, 0.0, bottom - 0.3))
    for i in range(3):                                 # one leg to the back, two to the front corners
        a = math.radians(90 + 120 * i)
        foot = Vector((CAM_FEET * math.cos(a), CAM_FEET * math.sin(a), 0.0))
        end = foot + Vector((0.0, 0.0, 0.09))          # the leg stops inside its foot, clear of the floor
        way = (end - hub).normalized()
        side = Vector((0, 0, 1)).cross(way).normalized()
        rot = Matrix((side, way.cross(side), way)).transposed().to_4x4()
        length = (end - hub).length
        b.box(tuple(hub + way * (length / 2)), (0.13, 0.13, length), "wood_light", bevel=False, rot=rot)
        b.cyl_base((foot.x, foot.y, 0.0), 0.13, 0.14, "spa_mint", segments=8, bevel=False)
    b.cyl_base((0, 0, hub.z - 0.1), 0.2, 0.2, "spa_mint", segments=10, bevel=False)             # the tripod's head
    b.cyl_base((0, 0, hub.z + 0.08), 0.1, bottom - hub.z - 0.07, "spa_cream", segments=8, bevel=False)   # its post
    b.box((0, 0, CAM_Z), (w, d, h), "spa_cream")
    b.box((0, 0, top - 0.11), (w + 0.04, d + 0.04, 0.24), "spa_bubblegum")                      # the top band
    b.cyl((0.12, front - 0.07, CAM_Z - 0.08), 0.36, 0.18, "spa_mint", segments=14, rot=quarter)  # the lens ring
    b.cyl((0.12, front - 0.2, CAM_Z - 0.08), 0.27, 0.14, "spa_sky", segments=14, bevel=False, rot=quarter)
    b.cyl((0.12, front - 0.28, CAM_Z - 0.08), 0.19, 0.05, "fur_black", segments=14, bevel=False, rot=quarter)
    b.box((0.05, front - 0.31, CAM_Z - 0.01), (0.08, 0.02, 0.08), "fur_white", bevel=False)     # the glint
    b.box((-0.48, front - 0.02, top - 0.11), (0.26, 0.05, 0.14), "spa_sky", bevel=False)        # the viewfinder
    b.box_base((-0.4, 0.02, top), (0.42, 0.36, 0.2), "pastel_butter")                           # the flash
    b.box((-0.4, -0.17, top + 0.1), (0.3, 0.03, 0.12), "fur_white", bevel=False)                # its face
    b.cyl_base((0.42, 0.0, top), 0.12, 0.1, "fur_golden", segments=10, bevel=False)             # the shutter button
    return [_tris(b.finalize(CAMERA, mat))]


def photo_camera_rbx_extras():
    return {"attachments": [(CAMERA, "Tap", Matrix.Translation((0.0, 0.0, CAM_Z)))]}


TABLE_W, TABLE_D = 3.8, 1.4      # the top: three bow buttons (1.1 across) side by side with room round them
TABLE_TOP = 2.0                  # the top's upper face over the floor
TABLE_GAP = 1.25                 # between two bow spots, middle to middle
CRADLE_H = 0.12                  # a cradle's base on the table top
DISC_R = 0.55                    # props.BUTTON_R: a bow button's rim radius at scale 1
BOW_SEAT = TABLE_TOP + CRADLE_H + DISC_R + 0.03      # a bow button's middle: its rim's foot a hair over the cradle


def build_bow_table(mat):
    """The wash scene's bow table (issue 1720): the bows wait on it beside the tub, so a child sees where to grab one
    instead of a bow floating in the air. A butter top on a cream apron, four sky legs on mint ball feet, a mint shelf
    with a rolled bubblegum towel and a folded sky one, and on top three cream cradles: each a base with a low front
    lip and a back lip, the button's rim standing between them. No writing, nothing that moves."""
    top_t, apron_h = 0.16, 0.22
    leg_x, leg_y = TABLE_W / 2 - 0.32, TABLE_D / 2 - 0.22
    shelf_z = 0.5
    b = Builder()
    b.box_base((0, 0, TABLE_TOP - top_t), (TABLE_W, TABLE_D, top_t), "pastel_butter")                  # the top
    b.box_base((0, 0, TABLE_TOP - top_t - apron_h + 0.01), (TABLE_W - 0.3, TABLE_D - 0.3, apron_h), "spa_cream",
               bevel=False)                                                                            # the apron
    for sx in (1, -1):
        for sy in (1, -1):
            b.cyl_base((sx * leg_x, sy * leg_y, 0.16), 0.1, TABLE_TOP - top_t - apron_h - 0.15, "spa_sky",
                       segments=8, bevel=False, radius2=0.13)                                          # a leg
            b.sphere((sx * leg_x, sy * leg_y, 0.13), 0.13, "spa_mint", segments=6, rings=4)            # its foot
    b.box_base((0, 0, shelf_z), (2 * leg_x + 0.08, 2 * leg_y + 0.08, 0.1), "spa_mint", bevel=False)    # the shelf
    lie = Matrix.Rotation(math.radians(90), 3, "Y")                                                    # along x
    b.cyl((-0.55, -0.02, shelf_z + 0.29), 0.19, 1.0, "spa_bubblegum", segments=10, rot=lie)            # a rolled towel
    b.cyl((-0.55, -0.02, shelf_z + 0.29), 0.07, 1.04, "spa_cream", segments=8, bevel=False, rot=lie)   # its curl
    b.box_base((0.75, 0.0, shelf_z + 0.09), (0.9, 0.6, 0.16), "spa_sky", bevel=False)                               # a folded towel
    b.box_base((0.75, 0.0, shelf_z + 0.24), (0.8, 0.52, 0.14), "spa_cream", bevel=False)                            # and another
    for i in (-1, 0, 1):                                                                               # the cradles
        x = i * TABLE_GAP
        b.box_base((x, 0.03, TABLE_TOP - 0.01), (0.86, 0.5, CRADLE_H + 0.01), "spa_cream", bevel=False)
        b.box_base((x, -0.17, TABLE_TOP + CRADLE_H - 0.01), (0.7, 0.08, 0.14), "spa_cream", bevel=False)  # front lip
        b.box_base((x, 0.23, TABLE_TOP + CRADLE_H - 0.01), (0.7, 0.08, 0.3), "spa_cream", bevel=False)    # back lip
    return [_tris(b.finalize(BOW_TABLE, mat))]


def bow_table_rbx_extras():
    # BowSpot1 is the player's left: the front faces the player, so their left is +X in Roblox, -X in Blender
    return {"attachments": [(BOW_TABLE, "BowSpot%d" % (n + 1), Matrix.Translation(((n - 1) * TABLE_GAP, 0.03, BOW_SEAT)))
                            for n in range(3)]}


RENT = "CleanACat_Prop_WaitingSign"
RENT_W, RENT_H, RENT_Z = 3.0, 2.6, 2.3     # the board: how wide, how tall, its bottom over the floor


def build_waiting_sign(mat):
    """The empty spa's sign (issue 1773, the owner on 2026-12-04: "have a for rent or waiting for owner sign on it so
    that people don't get confused with which are real players and which are waiting for someone to join"). A cream
    board in a sky frame hung from a light wood post with an arm, a mint foot and a gold ball on top. The picture is a
    big gold key over an open door shape (a bubblegum door in a cream frame with a gold knob), so a child who cannot
    read sees "nobody lives here yet, come in". The strip under the picture is the part `Screen` (front, -Z in Roblox)
    for a SurfaceGui with the words. Pivot on the floor under the board's middle; the post stands at the board's right as the player
    sees it. Remove it when a player takes the plot. 3.8 wide, 5.7 tall."""
    stand = Matrix.Rotation(math.radians(90), 3, "X")
    px = -RENT_W / 2 - 0.3                                   # the post, left of the board as the player sees it (+X Blender)
    top = RENT_Z + RENT_H
    b = Builder()
    b.cyl_base((-px, 0, 0), 0.42, 0.16, "spa_mint", segments=10, bevel=False)                  # the foot
    b.box_base((-px, 0, 0.14), (0.24, 0.24, top + 0.36), "wood_light", bevel=False)            # the post
    b.sphere((-px, 0, top + 0.6), 0.2, "gold_mid", segments=8, rings=5)                        # its ball
    b.box_base((-px - RENT_W / 2 - 0.05, 0, top + 0.16), (RENT_W + 0.75, 0.2, 0.2), "wood_light", bevel=False)  # the arm
    for sx in (1, -1):                                                                         # two hangers
        b.box_base((sx * (RENT_W / 2 - 0.5), 0, top - 0.02), (0.08, 0.08, 0.2), "gold_mid", bevel=False)
    b.box_base((0, 0, RENT_Z), (RENT_W, 0.22, RENT_H), "spa_sky")                              # the frame
    b.box_base((0, -0.03, RENT_Z + 0.16), (RENT_W - 0.32, 0.2, RENT_H - 0.32), "spa_cream", bevel=False)   # the face
    f = -0.13                                                                                  # the face's front
    # the door: a cream frame, a bubblegum leaf, a gold knob
    dx, dz, dw, dh = -0.72, RENT_Z + 0.78, 0.86, 1.1
    b.box_base((dx, f - 0.02, dz), (dw + 0.16, 0.05, dh + 0.08), "foam", bevel=False)
    b.box_base((dx, f - 0.045, dz + 0.012), (dw, 0.05, dh - 0.012), "spa_bubblegum", bevel=False)
    b.cyl((dx, f - 0.045, dz + dh - 0.02), dw / 2 - 0.01, 0.056, "spa_bubblegum", segments=12, bevel=False, rot=stand)   # its round top
    b.cyl((dx + 0.27, f - 0.08, dz + 0.7), 0.08, 0.04, "gold_mid", segments=8, bevel=False, rot=stand)
    # the key: a ring, a shaft and two teeth, tipped a little
    kx, kz = 0.72, RENT_Z + 1.9
    b.ring((kx, f - 0.03, kz), 0.3, 0.12, 0.06, "gold_mid", segments=12, rot=stand)
    b.box((kx, f - 0.03, kz - 0.62), (0.12, 0.05, 0.7), "gold_mid", bevel=False)
    for dzz in (0.0, 0.2):
        b.box((kx + 0.13, f - 0.03, kz - 0.9 + dzz), (0.16, 0.04, 0.1), "gold_mid", bevel=False)
    main = _tris(b.finalize(RENT, mat))
    s = Builder()
    s.box_base((0, f - 0.01, RENT_Z + 0.24), (RENT_W - 0.6, 0.04, 0.44), "offwhite", bevel=False)
    screen = s.finalize(RENT + "_Screen", mat, bevel=0)
    return [main, screen]


FEEDBACK = "CleanACat_Prop_FeedbackStand"
PAD_R = 1.5                      # the step-on pad's radius
PAD_AT = (0.0, -2.4)             # its middle, in front of the stand


def build_feedback_stand(mat):
    """The feedback station (issue 1766, the owner on 2026-12-04: "add a feedback station like this one from catch a
    cat cafe"; ours in our own look). A mint letter box with a rounded top, a dark slot, a cream letter half way in
    and a pink flag, on a light wood post; beside it a small cream board in a sky frame whose face is the part
    `Screen` (front, -Z in Roblox) for a picture or a word; and in front a round step-on pad: a butter ring round a
    cream disc with a big sky envelope lying on it, flap and all, so a child sees "post a letter here". Attachment
    `Pad` at the pad's middle, +Y up, for the game's touch zone and its glow. Pivot under the letter box's post.
    Nothing here collides but the post and the board. 3.75 wide, 4.55 deep with the pad, 3.5 tall."""
    lie = Matrix.Rotation(math.radians(90), 3, "Y")
    b = Builder()
    # the letter box on its post
    b.cyl_base((0, 0, 0), 0.4, 0.14, "spa_mint", segments=10, bevel=False)
    b.box_base((0, 0, 0.12), (0.22, 0.22, 2.0), "wood_light", bevel=False)
    b.box_base((0, 0, 2.1), (1.0, 1.3, 0.62), "spa_mint")                                      # the box
    b.cyl((0, 0, 2.72), 0.5, 1.26, "spa_mint", segments=12, rot=Matrix.Rotation(math.radians(90), 3, "X"))   # its round top
    b.box((0, -0.66, 2.62), (0.62, 0.03, 0.12), "fur_black", bevel=False)                      # the slot
    b.box((0, -0.74, 2.62), (0.5, 0.2, 0.05), "spa_cream", bevel=False)                        # a letter going in
    b.box_base((0.54, -0.2, 2.5), (0.06, 0.1, 0.7), "bow_pink", bevel=False)                   # the flag's arm
    b.box_base((0.54, 0.02, 2.96), (0.05, 0.5, 0.26), "bow_pink", bevel=False)               # the flag
    # the little board beside it
    bx = -1.5
    b.cyl_base((bx, 0, 0), 0.34, 0.12, "spa_mint", segments=10, bevel=False)
    b.box_base((bx, 0, 0.1), (0.18, 0.18, 2.3), "wood_light", bevel=False)
    b.box_base((bx, -0.02, 2.2), (1.5, 0.2, 1.3), "spa_sky")
    b.box_base((bx, -0.05, 2.34), (1.24, 0.2, 1.02), "spa_cream", bevel=False)
    # the pad
    px, py = PAD_AT
    b.cyl_base((px, py, 0.0), PAD_R, 0.06, "pastel_butter", segments=20, bevel=False)
    b.cyl_base((px, py, 0.05), PAD_R - 0.22, 0.03, "spa_cream", segments=20, bevel=False)
    b.box_base((px, py, 0.07), (1.5, 1.0, 0.04), "spa_sky", bevel=False)                       # the envelope
    b.prism((px, py + 0.3, 0.13), [(-0.75, 0.2), (0.0, -0.35), (0.75, 0.2)], 0.03, "bow_sky")    # its flap
    b.cyl_base((px, py - 0.02, 0.105), 0.11, 0.03, "bow_pink", segments=10, bevel=False)       # a seal
    main = _tris(b.finalize(FEEDBACK, mat))
    s = Builder()
    s.box_base((bx, -0.165, 2.42), (1.08, 0.04, 0.86), "offwhite", bevel=False)
    screen = s.finalize(FEEDBACK + "_Screen", mat, bevel=0)
    return [main, screen]


def feedback_stand_rbx_extras():
    return {"attachments": [(FEEDBACK, "Pad", Matrix.Translation((PAD_AT[0], PAD_AT[1], 0.1)))]}


IDEAS = "CleanACat_Prop_IdeasBoard"
IDEAS_W, IDEAS_H, IDEAS_Z = 6.0, 3.6, 1.5      # the board: how wide, how tall, its bottom over the pavement


def build_ideas_board(mat):
    """The street's ideas board (issue 1767, the owner on 2026-12-04: "add a thank you for ideas/update board outside
    the spa's in the streets"). A wide notice board on two light wood posts with mint feet, under a little bubblegum
    roof with a cream scalloped edge; a gold heart on one top corner says "thank you" with no word, and a butter
    light bulb on the other says "ideas". The big face is the part `Screen` (front, -Z in Roblox) for a SurfaceGui with
    what is new and the ideas that shipped. Pivot on the pavement under the board's middle. The posts collide.
    7.2 wide, 5.9 tall, the face from 1.5 up, so it reads over a customer from across the street."""
    stand = Matrix.Rotation(math.radians(90), 3, "X")
    top = IDEAS_Z + IDEAS_H
    b = Builder()
    for sx in (1, -1):
        x = sx * (IDEAS_W / 2 + 0.2)
        b.cyl_base((x, 0, 0), 0.42, 0.16, "spa_mint", segments=10, bevel=False)
        b.box_base((x, 0, 0.14), (0.3, 0.3, top + 0.2), "wood_light", bevel=False)
    b.box_base((0, 0, IDEAS_Z), (IDEAS_W + 0.12, 0.24, IDEAS_H), "pastel_lilac")               # the frame
    b.box_base((0, -0.03, IDEAS_Z + 0.2), (IDEAS_W - 0.3, 0.22, IDEAS_H - 0.4), "spa_cream", bevel=False)
    # the roof: a slab tipped forward, and seven scallops along its front edge
    b.box((0, -0.1, top + 0.55), (IDEAS_W + 1.0, 1.3, 0.2), "spa_bubblegum", rot=(math.radians(-12), "X"))
    for i in range(7):
        b.cyl(((i - 3) * 0.98, -0.72, top + 0.44), 0.26, 0.1, "spa_cream", segments=10, bevel=False, rot=stand)
    # two pictures on the frame's top corners
    hz, hx = top - 0.12, IDEAS_W / 2 - 0.45
    for sx in (1, -1):                                                                         # a gold heart
        b.cyl((-hx + sx * 0.17, -0.16, hz + 0.06), 0.2, 0.08 + 0.01 * sx, "gold_mid", segments=10, bevel=False,
              rot=stand)
    b.box((-hx, -0.16, hz - 0.1), (0.34, 0.1, 0.34), "gold_mid", bevel=False, rot=(math.radians(45), "Y"))
    b.sphere((hx, -0.2, hz + 0.08), 0.26, "pastel_butter", segments=10, rings=6)              # a light bulb
    b.box((hx, -0.2, hz - 0.2), (0.22, 0.2, 0.18), "fur_grey", bevel=False)                   # its cap
    main = _tris(b.finalize(IDEAS, mat))
    s = Builder()
    s.box_base((0, -0.155, IDEAS_Z + 0.34), (IDEAS_W - 0.6, 0.04, IDEAS_H - 0.68), "offwhite", bevel=False)
    screen = s.finalize(IDEAS + "_Screen", mat, bevel=0)
    return [main, screen]


# The pickup waiting area's seats (issue 1867, the owner's playtest on 2026-12-06: "move to the left side of front,
# (where you could make an upgrade for chairs outside and have this be the waiting area for pickup of cats while they
# are getting washed)"). Three tiers of one build: more and better seats each time. Pivot at the base centre on the
# pavement, front -Y (the way a sitter faces). Attachments `Seat1`.. left to right as a player in front sees them, on
# the seat tops, facing the front; root attribute `Seats` is how many. Blocks all but the parasol's pole and the
# plant (#1490: these stand in the street's view).
WAIT = "CleanACat_Build_WaitSeats"
WAIT_SEAT_Z = 1.5                       # a seat's top: a townsfolk's lap
WAIT_PITCH = 2.7                        # seat to seat: a townsfolk is 2.2 wide
WAIT_SEATS = {1: 2, 2: 3, 3: 4}


def _wait_xs(tier):
    n = WAIT_SEATS[tier]
    return [(i - (n - 1) / 2) * WAIT_PITCH for i in range(n)]


def _chair(b, x, wood, pad, tall=1.5):
    """One plain chair at x: four legs, a seat with a cushion and a back of two slats."""
    for sx in (1, -1):
        for sy in (1, -1):
            b.box_base((x + sx * 0.72, sy * 0.62 + 0.1, 0), (0.2, 0.2, WAIT_SEAT_Z - 0.2 + (tall + 0.25 if sy > 0 else 0)),
                       wood, bevel=False)
    b.box_base((x, 0.1, WAIT_SEAT_Z - 0.34), (1.76, 1.56, 0.22), wood)                  # the seat
    b.box_base((x, 0.04, WAIT_SEAT_Z - 0.13), (1.5, 1.3, 0.13), pad, bevel=False)       # its cushion
    for k in range(2):                                                                   # the back's slats
        b.box_base((x, 0.73 + 0.004 * k, WAIT_SEAT_Z + 0.42 + 0.62 * k), (1.5, 0.12, 0.4), wood, bevel=False)


def build_wait_seats(mat, tier):
    """Tier 1: two plain light wood chairs with mint cushions. Tier 2: a three seat bench, cream slats on a mint frame
    with arm rests and a pink, a butter and a sky cushion. Tier 3: a four seat bubblegum sofa with cream seat pads, a
    cream back with a scalloped top, gold feet, a side table with a potted plant at its right and a striped parasol
    over it all."""
    name = f"{WAIT}{tier}"
    xs = _wait_xs(tier)
    half = (len(xs) - 1) / 2 * WAIT_PITCH + 1.05
    b = Builder()
    if tier == 1:
        for x in xs:
            _chair(b, x, "wood_light", "spa_mint")
    elif tier == 2:
        for sx in (1, -1):                                                               # the frame's ends and arms
            for sy in (1, -1):
                b.box_base((sx * half, sy * 0.66 + 0.1, 0), (0.24, 0.24, WAIT_SEAT_Z + (1.75 if sy > 0 else 0.62)),
                           "spa_mint", bevel=False)
            b.box_base((sx * half, 0.1, WAIT_SEAT_Z + 0.5), (0.36, 1.7, 0.16), "spa_mint")
        b.box_base((0, 0.1, WAIT_SEAT_Z - 0.36), (2 * half + 0.1, 1.5, 0.24), "spa_cream")   # the seat
        for k in range(3):                                                               # the back's slats
            b.box_base((0, 0.78 + 0.004 * k, WAIT_SEAT_Z + 0.3 + 0.5 * k), (2 * half + 0.02, 0.12, 0.34), "spa_cream",
                       bevel=False)
        for x, pad in zip(xs, ("spa_bubblegum", "pastel_butter", "spa_sky")):
            b.box_base((x, 0.02, WAIT_SEAT_Z - 0.13), (2.1, 1.3, 0.13), pad, bevel=False)
    else:
        for sx in (1, -1):                                                               # gold feet, fat arms
            for sy in (1, -1):
                b.box_base((sx * (half - 0.1), sy * 0.6 + 0.12, 0), (0.3, 0.3, 0.36), "gold_mid", bevel=False)
            b.box_base((sx * (half + 0.18), 0.12, 0.27), (0.62, 1.86, WAIT_SEAT_Z + 0.45), "spa_bubblegum")
        b.box_base((0, 0.0, 0.3), (2 * half, 1.54, WAIT_SEAT_Z - 0.45), "spa_bubblegum")     # the base
        b.box_base((0, 0.86, 0.42), (2 * half + 0.2, 0.5, WAIT_SEAT_Z + 1.4), "spa_bubblegum")    # the back
        for i, x in enumerate(xs):
            b.box_base((x, -0.02, WAIT_SEAT_Z - 0.16), (2.46, 1.34, 0.16), "spa_cream")      # a seat pad
            b.box_base((x, 0.6 + 0.004 * i, WAIT_SEAT_Z + 0.2), (2.16, 0.16, 1.3), "spa_cream", bevel=False)   # a back pad
            b.box((x, 0.86, WAIT_SEAT_Z + 1.42), (1.1, 0.38 + 0.02 * (i % 2), 1.1), "spa_bubblegum", bevel=False,
                  rot=(math.radians(45), "Y"))                                               # the back's scallops
        tx = half + 1.5                                                                   # the side table, at the right
        b.box_base((tx, 0.1, 0.02), (0.3, 0.3, 1.48), "gold_mid", bevel=False)
        b.box_base((tx, 0.1, 0), (0.9, 0.9, 0.12), "gold_mid", bevel=False)
        b.box_base((tx, 0.1, 1.48), (1.4, 1.4, 0.14), "spa_cream")
        b.box_base((tx, 0.1, 1.6), (0.56, 0.56, 0.5), "spa_sky", bevel=False)                # the pot
        b.sphere((tx, 0.1, 2.5), 0.5, "leaf_green", segments=8, rings=5)                     # the plant
        b.box_base((0, 1.34, 0.02), (0.24, 0.24, 6.88), "wood_light", bevel=False)            # the parasol's pole
        b.box_base((0, 1.34, 0), (1.0, 0.6, 0.14), "wood_light", bevel=False)                # and its foot
        n = 6                                                                             # the shade: stripes, tipped
        w = (2 * half + 3.0) / n
        for i in range(n):
            b.box(((i - (n - 1) / 2) * w, 0.2, 6.75 + 0.03 * (i % 2)), (w + 0.02, 3.6 + 0.08 * (i % 2), 0.2 + 0.02 * (i % 2)),
                  "spa_bubblegum" if i % 2 else "spa_cream", bevel=False, rot=(math.radians(-8), "X"))
        b.box((0, 0.2, 6.98), (0.5, 0.5, 0.3), "gold_mid", bevel=False)                      # its cap
    return [_tris(b.finalize(name, mat))]


def wait_seats_rbx_extras(tier):
    face = Matrix.Identity(4)
    return {"attachments": [(f"{WAIT}{tier}", f"Seat{i + 1}", Matrix.Translation((x, -0.05, WAIT_SEAT_Z)) @ face)
                            for i, x in enumerate(_wait_xs(tier))],
            "attributes": {"Seats": {"Float64": float(WAIT_SEATS[tier])}}}


ASSETS = {
    "CleanACat_Prop_BuildPad": (build_build_pad, 600),
    "CleanACat_Prop_Cushion": (build_cushion, 300),
    "CleanACat_Prop_TipJar": (build_tip_jar, 700),
    "CleanACat_Prop_TipJarCoins": (build_tip_jar_coins, 1400),
    "CleanACat_Prop_WindowSign": (build_window_sign, 300),
    "CleanACat_Prop_Carrier": (build_carrier, 950),
    "CleanACat_Prop_CarrierSky": (lambda mat: _carrier("CleanACat_Prop_CarrierSky", mat), 950),
    "CleanACat_Prop_CarrierButter": (lambda mat: _carrier("CleanACat_Prop_CarrierButter", mat), 950),
    "CleanACat_Prop_CarrierRoyal": (lambda mat: _carrier("CleanACat_Prop_CarrierRoyal", mat), 950),
    "CleanACat_Prop_StrayBox": (build_stray_box, 200),
    "CleanACat_Prop_ChanceBoard": (build_chance_board, 400),
    "CleanACat_Prop_QueueMat": (build_queue_mat, 200),
    BED: (build_suds_bed, 800),
    CAMERA: (build_photo_camera, 700),
    CRATE_CORNER: (build_crate_corner, 900),
    BOW_TABLE: (build_bow_table, 700),
    RENT: (build_waiting_sign, 700),
    FEEDBACK: (build_feedback_stand, 800),
    IDEAS: (build_ideas_board, 800),
    WAIT + "1": (lambda mat: build_wait_seats(mat, 1), 500),
    WAIT + "2": (lambda mat: build_wait_seats(mat, 2), 500),
    WAIT + "3": (lambda mat: build_wait_seats(mat, 3), 1000),
}
EXTRAS = {"CleanACat_Prop_Carrier": carrier_rbx_extras,
          "CleanACat_Prop_CarrierSky": lambda: carrier_rbx_extras("CleanACat_Prop_CarrierSky"),
          "CleanACat_Prop_CarrierButter": lambda: carrier_rbx_extras("CleanACat_Prop_CarrierButter"),
          "CleanACat_Prop_CarrierRoyal": lambda: carrier_rbx_extras("CleanACat_Prop_CarrierRoyal"),
          "CleanACat_Prop_StrayBox": stray_box_rbx_extras,
          "CleanACat_Prop_Cushion": cushion_rbx_extras, "CleanACat_Prop_TipJar": tip_jar_rbx_extras,
          "CleanACat_Prop_TipJarCoins": tip_jar_coins_rbx_extras,
          BED: suds_bed_rbx_extras, CAMERA: photo_camera_rbx_extras,
          BOW_TABLE: bow_table_rbx_extras, FEEDBACK: feedback_stand_rbx_extras,
          WAIT + "1": lambda: wait_seats_rbx_extras(1), WAIT + "2": lambda: wait_seats_rbx_extras(2),
          WAIT + "3": lambda: wait_seats_rbx_extras(3)}
