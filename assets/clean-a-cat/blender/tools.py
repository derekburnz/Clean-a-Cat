"""Hand tools (issue #13 for the sponges, #14 for the brush).

  CleanACat_Tool_Sponge        the starting sponge: butter yellow with a mint scrub top
  CleanACat_Tool_SpongeBubble  Bubble Soap (30 coins): a bigger sponge with a foam cluster on top, a wider scrub
  CleanACat_Tool_SpongeGolden  the Golden Sponge game pass: gold with a pale gold top and gold bubbles
  CleanACat_Tool_SpongeSparkle the Sponge's level 3 (#2916): the bubble sponge in lilac, a gold top, a lit star
  CleanACat_Tool_Brush         the grooming brush: a bubblegum back with cream bristles and a light wood handle
  CleanACat_Tool_BrushFluffy   its first upgrade (#142): a quarter bigger, a lilac back on a mint handle, four rows of
                               bristles in white and pink
  CleanACat_Tool_BrushGolden   its second: the fluffy brush in gold with a star on its back

Drafts for the other wash steps (#123): rinse, pick out burrs, towel dry, trim nails, blow dry and lather.

  CleanACat_Tool_Shower    a hand shower: a white grip, a sky blue head tipped forward and down, a hose stub.
                           Attachment `Nozzle` on the face plate, its +Y (Roblox) along the spray
  CleanACat_Tool_ShowerRain    its first upgrade (#142): a wide mint rain head with a broad mint rim and seven holes. Same grip and `Nozzle`
  CleanACat_Tool_ShowerGolden  its second: the rain head in gold with a pale gold plate
  CleanACat_Tool_Comb      a grooming comb: a mint handle and spine, five wide white teeth pointing down
  CleanACat_Tool_Tweezers  big tweezers: two pink arms open wide toward the front, a round metal bead on each tip
  CleanACat_Tool_Towel     a folded bubblegum towel with two cream stripes
  CleanACat_Tool_Clipper   a pet nail clipper, the plier kind (Derek 2026-11-30: "a proper clipper"): two soft mint
                           grips with cream ends, a cream leaf spring, a metal rivet, and two metal jaws that close
                           round a round cutting hole. Attachments `Tip` (the hole's middle) and `Grip`; two
                           halves as child Models `_JawTop`, `_JawBottom` pivoted on the rivet for a snip
  CleanACat_Tool_ClipperSoft  the friendly trimmer (#1732, Derek 2026-12-04: "make the trimmer smaller it looks
                           scary"): the clipper's shape at a little over half its size with nothing sharp or grey: two
                           short chunky sky handles with round cream ends, cream jaws round the hole, a pink button on
                           the rivet. Same contract as the clipper (`Tip`, `Grip`, `_JawTop`, `_JawBottom`)
  CleanACat_Tool_ClipperLoop  its level 2 (#2916): the friendly trimmer with lilac handles that end in open finger
                           loops instead of balls, a bubblegum trim band on each handle and a pink button
  CleanACat_Tool_ClipperGolden its level 3 (#2916): the loop trimmer in gold with a lit sparkle star on the rivet
  CleanACat_Tool_Dryer     a hand dryer: a bubblegum barrel, a cream nozzle, a darker pink grip. Attachment `Air`
                           at the nozzle's mouth, its +Y (Roblox) along the air
  CleanACat_Tool_DryerTurbo    its level 2 (#4729): a longer lilac barrel with a mint band and a wide flared nozzle.
                           Same grip and `Air`
  CleanACat_Tool_DryerGolden   its level 3 (#4729): the turbo dryer in gold with a lit star on each side of the barrel
  CleanACat_Tool_Shampoo   a pump bottle: lilac, a cream label with a pink paw, a white pump
  CleanACat_Tool_Sprayer   the helpers' foam and rinse sprayer (2026-11-30, Derek: "give them like foam gun/water rinser
                           to rinse so that they don't need to touch them"): a pink pistol grip with a cream trigger, a
                           mint body with a clear blue tank on top, a metal wand and a sky nozzle. Attachment `Nozzle`
                           at the nozzle's mouth, its +Y (Roblox) along the spray, which is the model's front (-Z)
  CleanACat_Tool_SoapBar   the foam step (#888, Derek 2026-11-26: "it should be like a soap bar and it be like foam up
                           the cat"): a rounded bubblegum bar of soap, a cream paw pressed into its top, a few balls
                           of white lather on one end. The sponge's size; its flat bottom is the working face
  CleanACat_Tool_ShampooMint   the foam step while Bubble Shampoo is on (#5159, Derek 2026-12-29: "can change model of
                           shampoo to match"): the squat mint tub of the SupplyShampoo picture, held lying on the fur with
                           its label to the player and mint lather under it, so the hand, the picture and the foam match

Each is one object, so the Part model is a Model of Parts whose biggest part is named `Handle` (rbx_export
RENAME_BIGGEST): the game moves the parts into a Roblox Tool and welds them to Handle. Pivot at the grip centre
(the middle of the sponge body), front -Y. Nothing collides. Sized to read in a player's hand on a phone: about
twice a real sponge.
"""

import math

from mathutils import Matrix, Vector

import common
from common import Builder

SPONGES = {
    # name: (body swatch, top swatch, bubble swatch or None, scale)
    "CleanACat_Tool_Sponge": ("pastel_butter", "spa_mint", None, 1.0),
    "CleanACat_Tool_SpongeBubble": ("pastel_butter", "spa_mint", "foam", 1.2),
    "CleanACat_Tool_SpongeGolden": ("gold_mid", "gold_light", "gold_light", 1.2),
    # #2916, the Sponge's level 3: the bubble sponge in lilac with a gold scrub top and a lit star in the foam. Not
    # all gold, so it never passes for the Golden Sponge pass
    "CleanACat_Tool_SpongeSparkle": ("pastel_lilac", "gold_light", "foam", 1.2),
}
SPONGE_SHINE = ("CleanACat_Tool_SpongeSparkle",)


def _pillow(b, z, size, corner, sw, k):
    """A block with round corners, its middle at height z: two crossed boxes and a round post in each corner, each a
    hair shorter than the last so no two share a face."""
    ln, w, h = size
    b.box((0, 0, z), (ln, w - 2 * corner, h), sw)
    b.box((0, 0, z), (ln - 2 * corner, w, h - 0.008 * k), sw)
    for sx in (1, -1):
        for sy in (1, -1):
            b.cyl((sx * (ln / 2 - corner), sy * (w / 2 - corner), z), corner, h - 0.016 * k, sw, segments=10, bevel=False)


def build_sponge(name, mat):
    """A soft sponge (#1926: the plain box read as a brick at the wash camera): a block with round corners, a scrub
    pad of the same shape on top and round pores of several sizes on the front. The same size, pivot and flat bottom
    as before."""
    body, top, bubbles, k = SPONGES[name]
    pore = "wood_light" if body != "gold_mid" else "gold_dark"
    b = Builder()
    w = 0.66 * k
    _pillow(b, 0.0, (1.04 * k, w, 0.4 * k), 0.15 * k, body, k)
    _pillow(b, 0.25 * k, (1.08 * k, w + 0.04 * k, 0.15 * k), 0.17 * k, top, k)   # overlaps the body: no shared face
    for x, z, pr in ((-0.26, 0.04, 0.05), (-0.08, -0.07, 0.036), (0.08, 0.05, 0.03), (0.25, -0.05, 0.042),
                     (0.3, 0.07, 0.022), (-0.3, -0.09, 0.024)):                # round pores on the front
        b.cyl((x * k, -w / 2 + 0.004, (z - 0.03) * k), pr * k, 0.03, pore, segments=8, rot=_ALONG_Y, bevel=False)
    if bubbles:
        for x, y, z, rr in ((-0.22, 0.0, 0.46, 0.17), (0.12, -0.08, 0.44, 0.14), (0.3, 0.12, 0.4, 0.1),
                            (-0.04, 0.12, 0.58, 0.12)):              # each sunk into the top or another bubble
            b.sphere((x * k, y * k, z * k), rr * k, bubbles, segments=8, rings=5)
    objs = [b.finalize(name, mat)]
    if name in SPONGE_SHINE:       # a lit star lying on the scrub top's front, sunk 0.01 into it
        g = Builder()
        g.star((0.3 * k, -0.15 * k, 0.325 * k + 0.01), 0.12, 0.055, 0.04, "sparkle")
        objs.append(g.finalize(name + "_Glow", mat))
    return objs


BRUSHES = {
    # name: (handle, head, bristle swatches, scale, a star on the back or None, tufts)
    # tufts False: the swatches are flat rows of bristles. True: round tufts in a 3 by 2 check of the two swatches.
    "CleanACat_Tool_Brush": ("wood_light", "spa_bubblegum", ("foam", "spa_cream", "foam"), 1.0, None, False),
    "CleanACat_Tool_BrushFluffy": ("spa_mint", "pastel_lilac", ("foam", "spa_bubblegum"), 1.25, None, True),
    "CleanACat_Tool_BrushGolden": ("gold_mid", "gold_light", ("foam", "sparkle"), 1.25, "sparkle", True),
}
TUFT = (0.15, 0.18, 0.22)                        # a tuft's half sizes: across, front to back, tall


def build_brush(mat, name="CleanACat_Tool_Brush"):
    """The brush, held by its handle: the pivot is the middle of the handle and the head points forward (-Y), the
    bristles down, so a stroke reads from the player's camera. The head is the biggest part, so it is `Handle`.
    #142: two upgrades in the sponge's pattern. The fluffy brush is a quarter bigger and its bristles are six tall
    round tufts in two colours, so it differs from the first brush in shape and not only in colour. The golden one
    is that brush in gold with a star on its back. The grip stays where it is."""
    handle, head, rows, k, star, tufts = BRUSHES[name]
    b = Builder()
    # #1926: a paddle brush, not a block on a stick. A round handle that thins toward the head with a ball on its
    # end, an oval back, a cream cushion under it and round bristles in rows.
    b.cyl((0, 0.02, 0), 0.085 * k, 0.6, handle, segments=10, rot=_ALONG_Y, radius2=0.062 * k)   # the grip
    b.sphere((0, 0.33, 0), 0.105 * k, head, segments=8, rings=5)                # the ball on its end
    n = 4 if tufts else len(rows)
    depth = 0.5 + 0.16 * (n - 3)                                               # the head grows back to front
    y0 = -0.5 - 0.08 * (n - 3)
    rx = 0.3 * k
    b.cyl((0, y0, 0.02 * k), rx, 0.14 * k, head, segments=14, scale=(1, depth / (2 * rx), 1))   # the oval back
    b.cyl((0, y0, -0.065 * k), rx - 0.05 * k, 0.06 * k, "spa_cream", segments=14,
          scale=(1, (depth - 0.1) / (2 * rx - 0.1 * k), 1), bevel=False)          # the cushion
    if tufts:
        for ix in range(3):
            for iy in range(2):                     # tops sunk in the head, sides a little past its edge
                b.sphere(((ix - 1) * 0.24, y0 + (iy - 0.5) * 0.32, -0.14), 1.0, rows[(ix + iy) % 2],
                         segments=8, rings=4, scale=TUFT)
    else:
        for i, sw in enumerate(rows):                                          # rows of round bristles
            y = y0 - 0.15 * ((n - 1) / 2 - i)
            for x in ((-0.14, 0.0, 0.14) if i == 1 else (-0.08, 0.08)):
                b.cyl((x * k, y, -0.15 * k), 0.05 * k, 0.15 * k, sw, segments=6, radius2=0.036 * k, bevel=False)
    objs = [b.finalize(name, mat)]
    if star:                       # #2916: level 3's small shine, a lit star lying flat on the back, sunk in it
        g = Builder()
        g.star((0, y0, 0.1 * k - 0.005), 0.17, 0.08, 0.03, star)
        objs.append(g.finalize(name + "_Glow", mat))
    return objs


# -- #123 drafts for the other wash steps ------------------------------------------------------------------------
_ALONG_Y = (math.radians(90), "X")              # a cylinder lying front to back: its top end toward -Y
SHOWER_TILT = math.radians(115)                 # the shower head looks forward and 25 degrees down
SHOWER_HEAD = Vector((0.0, -0.2, 0.56))         # the middle of the head
DRYER_Z = 0.52                                  # the barrel's axis above the middle of the grip
DRYER_MOUTH = -0.86                             # the nozzle's mouth


def _shower_rot():
    return Matrix.Rotation(SHOWER_TILT, 3, "X")


SHOWERS = {
    # name: (grip, trim, face plate, head radius at the back and at the front, rim width round the plate, hole spots)
    "CleanACat_Tool_Shower": ("spa_tile", "bow_sky", "spa_tile", 0.3, 0.4, 0.07,
                              ((0, 0), (0.17, 0.0), (-0.17, 0.0), (0.0, 0.17), (0.0, -0.17))),
    "CleanACat_Tool_ShowerRain": ("spa_tile", "pastel_lilac", "foam", 0.34, 0.56, 0.15,
                                  ((0, 0),) + tuple((0.3 * math.cos(math.radians(a)), 0.3 * math.sin(math.radians(a)))
                                                    for a in range(0, 360, 60))),
    "CleanACat_Tool_ShowerGolden": ("gold_light", "gold_mid", "sparkle", 0.34, 0.56, 0.15,
                                    ((0, 0),) + tuple((0.3 * math.cos(math.radians(a)), 0.3 * math.sin(math.radians(a)))
                                                      for a in range(0, 360, 60))),
}


SHOWER_SHINE = ("CleanACat_Tool_ShowerGolden",)


def build_shower(mat, name="CleanACat_Tool_Shower"):
    """The rinse step. Held by the grip, pivot at its middle; the head sprays forward and down. #142: two upgrades in
    the sponge's pattern, a wide rain head in lilac with seven holes (lilac, not mint: mint vanished on the mint
    HUD panel), then the same in gold. Same grip and `Nozzle`."""
    grip, trim, plate, r1, r2, rim, holes = SHOWERS[name]
    b = Builder()
    b.cyl((0, 0, 0), 0.13, 0.76, grip, segments=8)                             # the grip
    b.cyl((0, 0, -0.2), 0.16, 0.12, trim, segments=8, bevel=False)             # a collar low on the grip
    b.cyl((0, 0, -0.45), 0.08, 0.16, "metal", segments=8, bevel=False)         # the hose stub
    b.sphere((0, -0.03, 0.42), 0.19, trim, segments=6, rings=4)               # the joint under the head
    rot, c = _shower_rot(), SHOWER_HEAD
    b.cyl(c, r1, 0.26, trim, segments=10, rot=rot, radius2=r2)                 # the head, flaring to the front
    b.cyl(c + rot @ Vector((0, 0, 0.14)), r2 - rim, 0.04, plate, segments=10, rot=rot, bevel=False)   # face plate
    for x, y in holes:
        b.box(c + rot @ Vector((x, y, 0.165)), (0.09, 0.09, 0.03), "water", bevel=False, rot=rot)
    objs = [b.finalize(name, mat)]
    if name in SHOWER_SHINE:       # #2916: level 3's small shine, a lit gem on the collar's front, sunk in it (a
        # star would put the shower over its 400 triangles)
        g = Builder()
        g.box((0, -0.15, -0.2), (0.07, 0.05, 0.07), "sparkle", bevel=False,      # a gem turned up on its point
              rot=Matrix.Rotation(math.radians(45), 3, "Y"))
        objs.append(g.finalize(name + "_Glow", mat))
    return objs


def shower_rbx_extras(name="CleanACat_Tool_Shower"):
    rot = _shower_rot()
    at = Matrix.Translation(SHOWER_HEAD + rot @ Vector((0, 0, 0.19))) @ rot.to_4x4()   # +Z (Roblox +Y) along the spray
    return {"attachments": [(name, "Nozzle", at)]}


def build_comb(mat):
    """Picks burrs out of fur. Held by the handle, pivot at its middle; the teeth point down and the spine forward.
    Five wide white teeth with gaps as wide as a tooth, so it still reads as a comb at 32 px."""
    b = Builder()
    # #1926: a round handle with a ball end and round tapering teeth, where it was three blocks
    b.cyl((0, 0.3, 0.04), 0.13, 0.6, "bow_mint", segments=10, rot=_ALONG_Y, scale=(0.75, 1, 1.2))   # the handle
    b.sphere((0, 0.62, 0.04), 0.15, "spa_cream", segments=8, rings=5, scale=(0.8, 0.8, 1.1))      # its ball end
    b.box((0, -0.38, 0.07), (0.16, 0.84, 0.18), "bow_mint")                    # the spine, a hair lower on top
    for i in range(5):                                                         # teeth, sunk into the spine
        b.cyl((0, -0.73 + i * 0.17, -0.17), 0.05, 0.4, "foam", segments=6, radius2=0.03, bevel=False,
              rot=(math.radians(180), "X"))
    return [b.finalize("CleanACat_Tool_Comb", mat)]


def build_tweezers(mat):
    """Lifts a burr or a leaf off the fur. Pivot at the middle; two pink arms open wide toward the front, each with a
    round metal bead at its tip, the part that picks."""
    b = Builder()
    b.box((0, 0.56, 0), (0.24, 0.18, 0.26), "bow_pink")                        # the bend at the back
    for sx in (1, -1):
        a = math.radians(14 * sx)
        rot = Matrix.Rotation(a, 3, "Z")
        b.box((sx * 0.145, 0.0, 0), (0.1, 1.16, 0.22), "bow_pink", rot=rot)    # an arm
        b.box((sx * 0.2, 0.1, 0), (0.07, 0.4, 0.28), "spa_cream", rot=rot)     # its grip pad, proud of the arm
        tip = Vector((sx * 0.145, 0, 0)) + rot @ Vector((0, -0.6, 0))
        b.sphere(tip, 0.12, "metal", segments=8, rings=5)                      # the bead
    return [b.finalize("CleanACat_Tool_Tweezers", mat)]


def build_towel(mat):
    """The towel dry step: a plush towel folded in three, each fold with a round front edge, two cream stripes that
    go over the top fold and round its edge, and a cream tag with a pink paw on the corner (#1926: the flat slabs
    read as a book). Pivot at the middle, the same footprint as before."""
    b = Builder()
    for i, (w, d) in enumerate(((1.04, 0.66), (1.0, 0.62), (0.96, 0.58))):
        z = -0.13 + i * 0.13
        b.box((0, 0.04, z), (w, d, 0.15), "spa_bubblegum")                      # each fold sunk into the one below
        b.cyl((0, 0.04 - d / 2, z), 0.064, w - 0.03, "spa_bubblegum", segments=8, rot=(math.radians(90), "Y"))
    for x in (0.2, 0.36):                                                      # stripes over the top fold
        b.box((x, 0.05, 0.14), (0.09, 0.57, 0.15), "spa_cream", bevel=False)   # its underside off the fold's (#160)
        b.cyl((x, 0.04 - 0.29, 0.13), 0.076, 0.07, "spa_cream", segments=8, rot=(math.radians(90), "Y"), bevel=False)
    b.box((-0.3, 0.1, 0.21), (0.24, 0.2, 0.05), "spa_cream")                    # the tag
    b.box((-0.3, 0.085, 0.2425), (0.09, 0.07, 0.035), "bow_pink", bevel=False)
    for dx, dy in ((-0.065, 0.045), (0.0, 0.07), (0.065, 0.045)):
        b.box((-0.3 + dx, 0.1 + dy, 0.2425), (0.04, 0.04, 0.035), "bow_pink", bevel=False)
    return [b.finalize("CleanACat_Tool_Towel", mat)]


CLIP_HOLE = (0.0, -0.34)          # the middle of the round cutting hole the claw goes through (x, y)
CLIP_PIN = (0.0, -0.06)           # the rivet the two halves turn on


def _rz(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Z")


CLIP_TOP, CLIP_BOTTOM = "CleanACat_Tool_Clipper_JawTop", "CleanACat_Tool_Clipper_JawBottom"


def _rebase(ob, at):
    """Move an object's origin to `at` without moving its geometry (mesh and the Part list both), so its child Model
    in Roblox pivots there."""
    T = Matrix.Translation(-Vector(at))
    ob.data.transform(T)
    ob.location = Vector(at)
    common.PRIMS[ob.data.name] = [(kind, T @ m, swatch, extra) for kind, m, swatch, extra in common.PRIMS[ob.data.name]]
    return ob


def build_clipper(mat):
    """A pet nail clipper (Derek, 2026-11-30: "make sure they are actually holding a proper clipper"): the plier kind
    groomers use. Two long handles in soft mint grips with cream ends spread back from a metal rivet, a cream leaf
    spring between them, and two short metal jaws in front that close round a round cutting hole, the notch a claw
    goes through. A sky safety stop sits behind the hole and a sky lock tab on the right handle. Lies flat (the
    handles spread in X, thickness in Z), the jaws to the front (-Y), pivot at the middle; it reads as a clipper
    from above on the fur and edge on in a hand. Only the jaws, the rivet and the spring's coil are metal (#132).

    Two halves, as on a real clipper, each a jaw and the opposite handle crossing at the rivet: `..._JawTop` (the
    jaw on the model's left from the front, over the other) and `..._JawBottom`, each a child Model pivoted on the
    rivet, so turning them a few degrees about the pivot's up axis closes the jaws for a snip (Design, #1262)."""
    base = Builder()
    halves = {1: Builder(), -1: Builder()}
    hx, hy = CLIP_HOLE
    px, py = CLIP_PIN
    r = 0.075                                          # the hole's radius
    for sx in (1, -1):
        b = halves[sx]                                 # the jaw on side sx and the handle on side -sx
        z = 0.027 * sx                                 # the two halves cross like scissors, one over the other
        # the jaw: a half ring round its side of the hole, a bright metal crescent, then a neck back to the rivet
        n = 6
        for k in range(n):
            a0 = math.radians(-90 + 180 * k / n)
            a1 = math.radians(-90 + 180 * (k + 1) / n)
            am = (a0 + a1) / 2
            rm = (r + 0.16) / 2                        # the ring from the hole's edge out to 0.16
            seg = 2 * 0.16 * math.sin((a1 - a0) / 2) + 0.012
            c = (hx + sx * rm * math.cos(am), hy + rm * math.sin(am), z)
            b.box(c, (0.16 - r - 0.004 * (k % 2), seg, 0.05 + 0.006 * (k % 2)), "metal", rot=_rz(sx * math.degrees(am)),
                  bevel=False)                   # every other one a hair thicker: no two faces in one plane
        b.box((sx * 0.085, (hy + 0.16 + py) / 2 - 0.01, z), (0.13, py - hy - 0.12, 0.044), "metal", bevel=False)
        b.box((0, py, z), (0.26, 0.18, 0.04), "metal", bevel=False)      # the plate the rivet goes through, crossing over
        # the handle on the other side: from the rivet back and out, a bare neck then the soft grip
        hs = -sx
        turn = -hs * 9                                 # each handle spreads out from the middle line
        R = _rz(turn)
        neck = Vector((hs * 0.07, py + 0.15, z * 0.4))
        b.box(neck, (0.11, 0.3, 0.06), "bow_mint", rot=R, bevel=False)
        along = R @ Vector((0, 1, 0))
        grip_mid = neck + along * 0.52 + Vector((hs * 0.02, 0, 0))
        b.box(grip_mid, (0.17, 0.78, 0.13), "spa_mint", rot=R)                                         # the soft grip
        for k in range(3):                                                                              # finger ridges
            b.box(grip_mid + along * (-0.2 + 0.2 * k) + R @ Vector((-hs * 0.08, 0, 0)), (0.04, 0.07, 0.1),
                  "bow_mint", rot=R, bevel=False)
        b.box(grip_mid + along * 0.42, (0.19, 0.1, 0.14), "spa_cream", rot=R)                          # the end cap
        if hs == 1:                                                                                     # the lock tab
            b.box((0.17, py + 0.3, 0.075 + z * 0.4), (0.09, 0.12, 0.04), "bow_sky", rot=_rz(-9), bevel=False)
    base.cyl((px, py, 0), 0.07, 0.11, "metal", segments=10, bevel=False)                               # the rivet
    base.cyl((px, py, 0.06), 0.045, 0.02, "spa_cream", segments=10, bevel=False)                       # its cap
    # the leaf spring between the handles, curled at the middle round a coil on the rivet's line
    for sx in (1, -1):
        base.box((sx * 0.065, py + 0.42, 0), (0.025, 0.36, 0.05), "spa_cream", rot=_rz(sx * 22), bevel=False)
    base.cyl((0, py + 0.26, 0), 0.04, 0.07, "metal", segments=8, bevel=False)
    # the safety stop behind the hole
    base.box((0, hy + 0.2, -0.07), (0.24, 0.06, 0.04), "bow_sky", bevel=False)
    return [base.finalize("CleanACat_Tool_Clipper", mat),
            _rebase(halves[1].finalize(CLIP_TOP, mat), (px, py, 0)),
            _rebase(halves[-1].finalize(CLIP_BOTTOM, mat), (px, py, 0))]


def clipper_rbx_extras():
    """`Tip`: the middle of the cutting hole, +Z (Roblox) up out of the clipper's top face, for where a claw goes.
    `Grip`: the middle of the handles, where a hand closes. Both on the root part, so they stay put while the halves
    turn."""
    tip = Matrix.Translation((CLIP_HOLE[0], CLIP_HOLE[1], 0))
    grip = Matrix.Translation((0, CLIP_PIN[1] + 0.68, 0))
    return {"attachments": [("CleanACat_Tool_Clipper", "Tip", tip), ("CleanACat_Tool_Clipper", "Grip", grip)]}


SOFT_K = 0.6                      # the friendly trimmer is drawn at the clipper's sizes, then shrunk this much
SOFT_TOP, SOFT_BOTTOM = "CleanACat_Tool_ClipperSoft_JawTop", "CleanACat_Tool_ClipperSoft_JawBottom"


def build_clipper_soft(mat):
    """The friendly trimmer (#1732): the clipper's two halves crossing at a rivet round the same cutting hole, so the
    game's snip (ToolOnCat.snip turns `_JawTop` and `_JawBottom` about their pivots) works the same, but short and soft:
    no metal, no spring, no ridges or lock tab, jaws as a thick cream ring with blunt ends, handles half as long in
    sky with round cream ends, and a pink button over the rivet. Built at the clipper's sizes and shrunk SOFT_K times
    about its pivot, so in a hand it is a little over half the old clipper."""
    base = Builder()
    halves = {1: Builder(), -1: Builder()}
    hx, hy = CLIP_HOLE
    px, py = CLIP_PIN
    r = 0.085                                          # the hole: a claw tip fits, nothing reads as a blade
    for sx in (1, -1):
        b = halves[sx]
        z = 0.03 * sx
        n = 5                                          # a thick, round ring: five chunky blocks a side
        for k in range(n):
            a0 = math.radians(-90 + 180 * k / n)
            a1 = math.radians(-90 + 180 * (k + 1) / n)
            am = (a0 + a1) / 2
            rm = (r + 0.2) / 2
            seg = 2 * 0.2 * math.sin((a1 - a0) / 2) + 0.02
            c = (hx + sx * rm * math.cos(am), hy + rm * math.sin(am), z)
            b.box(c, (0.2 - r - 0.004 * (k % 2), seg, 0.07 + 0.006 * (k % 2)), "spa_cream",
                  rot=_rz(sx * math.degrees(am)), bevel=False)
        b.box((sx * 0.1, (hy + 0.2 + py) / 2 - 0.01, z), (0.16, py - hy - 0.16, 0.064), "spa_cream", bevel=False)
        b.box((0, py, z), (0.28, 0.2, 0.06), "spa_cream", bevel=False)              # the plate at the rivet
        hs = -sx
        R = _rz(-hs * 12)                               # the handles spread a little wider than the clipper's
        neck = Vector((hs * 0.08, py + 0.14, z * 0.4))
        along = R @ Vector((0, 1, 0))
        b.box(neck + along * 0.18, (0.2, 0.5, 0.15), "spa_sky", rot=R)               # a short chunky grip
        b.sphere(neck + along * 0.45, 0.12, "spa_cream", segments=8, rings=5)       # its round end
    base.cyl((px, py, 0), 0.07, 0.13, "spa_cream", segments=10, bevel=False)          # the rivet, not metal
    base.sphere((px, py, 0.085), 0.075, "bow_pink", segments=10, rings=6, scale=(1, 1, 0.6))   # a soft button on it
    objs = [base.finalize("CleanACat_Tool_ClipperSoft", mat),
            _rebase(halves[1].finalize(SOFT_TOP, mat), (px, py, 0)),
            _rebase(halves[-1].finalize(SOFT_BOTTOM, mat), (px, py, 0))]
    return [common.scale_object(ob, SOFT_K) for ob in objs]


def clipper_soft_rbx_extras():
    """`Tip` and `Grip` as on the clipper, at the shrunk sizes."""
    tip = Matrix.Translation((CLIP_HOLE[0] * SOFT_K, CLIP_HOLE[1] * SOFT_K, 0))
    grip = Matrix.Translation((0, (CLIP_PIN[1] + 0.45) * SOFT_K, 0))
    return {"attachments": [("CleanACat_Tool_ClipperSoft", "Tip", tip), ("CleanACat_Tool_ClipperSoft", "Grip", grip)]}


CLIPPER_TIERS = {
    # #2916, the Nail Clipper's levels 2 and 3, drawn on the friendly trimmer (level 1) at its size and pivot:
    # name: (jaw ring, grip, finger loop, trim band, rivet, button, lit star on the rivet)
    "CleanACat_Tool_ClipperLoop": ("spa_cream", "pastel_lilac", "pastel_lilac", "spa_bubblegum", "spa_cream",
                                   "bow_pink", False),
    "CleanACat_Tool_ClipperGolden": ("gold_light", "gold_mid", "gold_light", "gold_dark", "gold_light",
                                     None, True),
}


def build_clipper_tier(mat, name):
    """A Nail Clipper level (#2916). Level 1 is the friendly trimmer; each level keeps its ring, hole, rivet and
    halves (so `Tip`, `Grip`, `_JawTop`, `_JawBottom` and the snip are the same) and changes what reads at phone size:
    the round ball ends become open finger loops like a groomer's scissors, the handles turn lilac with a bubblegum
    trim band (level 2), and level 3 is that in gold with a lit sparkle star on the rivet in place of the button.
    Built at the clipper's sizes and shrunk SOFT_K times, as the trimmer is."""
    ring, grip, loop, trim, rivet, button, shine = CLIPPER_TIERS[name]
    base = Builder()
    halves = {1: Builder(), -1: Builder()}
    hx, hy = CLIP_HOLE
    px, py = CLIP_PIN
    r = 0.085
    for sx in (1, -1):
        b = halves[sx]
        z = 0.03 * sx
        n = 5
        for k in range(n):                             # the jaw ring, as the trimmer's
            a0 = math.radians(-90 + 180 * k / n)
            a1 = math.radians(-90 + 180 * (k + 1) / n)
            am = (a0 + a1) / 2
            rm = (r + 0.2) / 2
            seg = 2 * 0.2 * math.sin((a1 - a0) / 2) + 0.02
            c = (hx + sx * rm * math.cos(am), hy + rm * math.sin(am), z)
            b.box(c, (0.2 - r - 0.004 * (k % 2), seg, 0.07 + 0.006 * (k % 2)), ring,
                  rot=_rz(sx * math.degrees(am)), bevel=False)
        b.box((sx * 0.1, (hy + 0.2 + py) / 2 - 0.01, z), (0.16, py - hy - 0.16, 0.064), ring, bevel=False)
        b.box((0, py, z), (0.28, 0.2, 0.06), ring, bevel=False)
        hs = -sx
        R = _rz(-hs * 12)
        neck = Vector((hs * 0.08, py + 0.14, z * 0.4))
        along = R @ Vector((0, 1, 0))
        b.box(neck + along * 0.18, (0.2, 0.5, 0.15), grip, rot=R)                    # the chunky grip
        b.box(neck + along * 0.1, (0.23, 0.08, 0.175), trim, rot=R, bevel=False)      # the trim band round it
        # the finger loop: an open ring of six blocks lying flat, its near side sunk into the grip's end
        lc = neck + along * 0.51
        lr, lw = 0.105, 0.06                           # the ring's middle radius and its width
        for k in range(6):
            a = math.radians(90 + 60 * k)              # k 0 at the far end, 3 at the grip
            if k == 3:
                continue                               # the grip's end stands where this block would
            v = R @ Vector((math.cos(a), math.sin(a), 0))
            seg = 2 * (lr + lw / 2) * math.sin(math.radians(30)) + 0.015
            b.box(lc + v * lr, (lw - 0.004 * (k % 2), seg, 0.12 + 0.008 * (k % 2)), loop,
                  rot=R @ _rz(90 + 60 * k), bevel=False)   # its width along v, its length round the ring
    base.cyl((px, py, 0), 0.07, 0.13, rivet, segments=10, bevel=False)
    if button:
        base.sphere((px, py, 0.085), 0.075, button, segments=10, rings=6, scale=(1, 1, 0.6))
    out = [base.finalize(name, mat),
           _rebase(halves[1].finalize(name + "_JawTop", mat), (px, py, 0)),
           _rebase(halves[-1].finalize(name + "_JawBottom", mat), (px, py, 0))]
    out = [common.scale_object(ob, SOFT_K) for ob in out]
    if shine:                  # a lit star lying on the rivet, sunk 0.01 into its top; drawn at the shrunk size (a star's
        g = Builder()          # wedges cannot be scaled)
        k = SOFT_K
        g.star((px * k, py * k, 0.075 * k), 0.105 * k, 0.048 * k, 0.04 * k, "sparkle")
        out.append(g.finalize(name + "_Glow", mat))
    return out


def clipper_tier_rbx_extras(name):
    """`Tip` and `Grip` where the trimmer has them."""
    tip = Matrix.Translation((CLIP_HOLE[0] * SOFT_K, CLIP_HOLE[1] * SOFT_K, 0))
    grip = Matrix.Translation((0, (CLIP_PIN[1] + 0.45) * SOFT_K, 0))
    return {"attachments": [(name, "Tip", tip), (name, "Grip", grip)]}


DRYERS = {
    # name: (grip, switch, barrel, band round the barrel, nozzle, the flare's lip); None: the plain level 1 dryer
    "CleanACat_Tool_Dryer": None,
    "CleanACat_Tool_DryerTurbo": ("spa_mint", "spa_cream", "pastel_lilac", "spa_mint", "spa_cream", "spa_mint"),
    "CleanACat_Tool_DryerGolden": ("gold_light", "spa_cream", "gold_mid", "gold_light", "gold_light", "gold_mid"),
}
DRYER_SHINE = ("CleanACat_Tool_DryerGolden",)


def build_dryer(mat, name="CleanACat_Tool_Dryer"):
    """The blow dry step. Held by the grip, pivot at its middle; the barrel points forward. #4729: two upgrades in the
    sponge's pattern, a longer lilac dryer whose nozzle flares wide, then the same in gold. Same grip and `Air`."""
    b = Builder()
    look = DRYERS[name]
    lean = (math.radians(-10), "X")
    if look is None:
        b.box((0, 0.03, 0), (0.24, 0.28, 0.66), "bow_pink", rot=lean)                            # the grip
        b.box((0, -0.115, 0.08), (0.1, 0.05, 0.16), "spa_cream", bevel=False, rot=lean)          # the switch
        b.cyl((0, -0.08, DRYER_Z), 0.32, 0.8, "spa_bubblegum", segments=12, rot=_ALONG_Y)        # the barrel
        b.cyl((0, 0.34, DRYER_Z), 0.26, 0.08, "metal", segments=12, rot=_ALONG_Y, bevel=False)   # the grille at the back
        b.cyl((0, -0.66, DRYER_Z), 0.27, 0.4, "spa_cream", segments=12, rot=_ALONG_Y, radius2=0.22)   # the nozzle
        return [b.finalize(name, mat)]
    grip, switch, barrel, band, nozzle, lip = look
    b.box((0, 0.03, 0), (0.24, 0.28, 0.66), grip, bevel=False, rot=lean)
    b.box((0, -0.115, 0.08), (0.1, 0.05, 0.16), switch, bevel=False, rot=lean)
    b.cyl((0, 0.02, DRYER_Z), 0.35, 0.92, barrel, segments=12, rot=_ALONG_Y, bevel=False)        # a longer barrel
    b.cyl((0, 0.28, DRYER_Z), 0.38, 0.12, band, segments=12, rot=_ALONG_Y, bevel=False)          # the band round it
    b.cyl((0, 0.5, DRYER_Z), 0.27, 0.08, "metal", segments=12, rot=_ALONG_Y, bevel=False)        # the grille
    b.cyl((0, -0.6, DRYER_Z), 0.24, 0.36, nozzle, segments=12, rot=_ALONG_Y, radius2=0.37, bevel=False)   # the flare
    b.cyl((0, -0.79, DRYER_Z), 0.41, 0.1, lip, segments=12, rot=_ALONG_Y, bevel=False)           # its lip
    b.cyl((0, -0.785, DRYER_Z), 0.3, 0.16, "metal", segments=12, rot=_ALONG_Y, bevel=False)        # the open mouth
    b.box((0, -0.83, DRYER_Z), (0.56, 0.1, 0.05), nozzle, bevel=False)                           # its guard, a cross
    b.box((0, -0.825, DRYER_Z), (0.05, 0.1, 0.56), nozzle, bevel=False)
    objs = [b.finalize(name, mat)]
    if name in DRYER_SHINE:        # level 3's small shine: a lit star each side of the barrel, sunk in it
        g = Builder()
        for sx in (1, -1):
            g.star((sx * 0.345, -0.08, DRYER_Z), 0.2, 0.09, 0.06, "sparkle", rot=(math.radians(90 * sx), "Y"),
                   light=True)
        objs.append(g.finalize(name + "_Glow", mat))
    return objs


def dryer_rbx_extras(name="CleanACat_Tool_Dryer"):
    at = Matrix.Translation((0, DRYER_MOUTH, DRYER_Z)) @ Matrix.Rotation(math.radians(90), 4, "X")   # +Z toward -Y
    return {"attachments": [(name, "Air", at)]}


def build_shampoo(mat):
    """The lather step. A pump bottle, pivot at the middle of the bottle, the spout and the label to the front."""
    b = Builder()
    b.cyl((0, 0, 0), 0.32, 0.72, "pastel_lilac", segments=14)                  # the bottle
    b.cyl((0, 0, -0.02), 0.335, 0.34, "spa_cream", segments=14, bevel=False)   # the label, proud of it
    b.box((0, -0.33, -0.07), (0.16, 0.05, 0.13), "bow_pink", bevel=False)      # a paw on the label: the pad
    for x in (-0.1, 0.0, 0.1):                                                 # and three toes
        b.box((x, -0.33 + abs(x) * 0.12, 0.06), (0.07, 0.05, 0.07), "bow_pink", bevel=False)
    b.cyl((0, 0, 0.42), 0.3, 0.14, "pastel_lilac", segments=14, radius2=0.13, bevel=False)   # the shoulder
    b.cyl((0, 0, 0.56), 0.1, 0.18, "foam", segments=10, bevel=False)           # the pump's stem
    b.box((0, -0.1, 0.68), (0.2, 0.46, 0.1), "foam")                           # the pump head
    b.box((0, -0.29, 0.61), (0.12, 0.08, 0.1), "foam", bevel=False)            # the spout, turned down
    return [b.finalize("CleanACat_Tool_Shampoo", mat)]


def build_soap_bar(mat):
    """The foam step's soap (#888). Pivot at the middle of the bar, front -Y, the flat bottom rubs the fur. The bar is
    the biggest part, so it is `Handle`. Seen from above it is a pill: a box with flat sides between two round ends,
    a hair inside them so no faces meet."""
    b = Builder()
    w, d, h = 1.1, 0.58, 0.34
    r = d / 2
    for sx in (-1, 1):                                                              # the round ends
        b.cyl((sx * (w - d) / 2, 0, 0), r, h - 0.004 * (sx + 1), "spa_bubblegum", segments=14, bevel=False)
    b.box((0, 0, 0), (w - d, 2 * r * math.cos(math.pi / 14) - 0.004, h - 0.014), "spa_bubblegum",   # flat sides
          bevel=False)
    top = h / 2
    b.box((0.04, 0.0, top - 0.01), (w - 0.36, d - 0.2, 0.045), "nose_bubblegum", bevel=False)     # a worn top panel
    z = top + 0.03                                                                  # a cream paw on the panel
    b.box((0.06, 0.05, z), (0.22, 0.13, 0.05), "spa_cream", bevel=False)            # the pad
    for x, y in ((-0.135, -0.065), (-0.045, -0.105), (0.045, -0.105), (0.135, -0.065)):   # four toes, apart
        b.box((0.06 + x, 0.05 + y, z + 0.006), (0.065, 0.065, 0.05), "spa_cream", bevel=False)
    for x, y, zz, rr in ((-0.38, -0.08, 0.2, 0.11), (-0.26, -0.16, 0.17, 0.08), (-0.42, 0.07, 0.18, 0.07)):
        b.sphere((x, y, zz + rr * 0.6), rr, "foam", segments=8, rings=5)               # lather on one end
    return [b.finalize("CleanACat_Tool_SoapBar", mat)]


def build_shampoo_mint(mat):
    """The SupplyShampoo picture (hud_icons.supply_shampoo) as a tool. Pivot at the middle of the tub; it lies on its
    round side, so the label faces up out of the fur (+Z) and the lid points up the screen (-Y). The tub is `Handle`."""
    lie = Matrix.Rotation(math.radians(90), 3, "X")
    b = Builder()
    b.cyl((0, 0, 0), 0.36, 0.4, "spa_mint", segments=14, bevel=False, rot=lie)               # the tub
    b.cyl((0, -0.215, 0), 0.372, 0.05, "bow_mint", segments=14, bevel=False, rot=lie)        # the lid's seal
    b.cyl((0, -0.29, 0), 0.385, 0.12, "spa_cream", segments=14, bevel=False, rot=lie)        # its flat lid
    b.box((0, 0.02, 0.35), (0.44, 0.27, 0.06), "spa_cream", bevel=False)                     # the label
    for x, y, r in ((-0.08, 0.05, 0.085), (0.08, -0.03, 0.055), (0.13, 0.08, 0.036)):       # three bubbles on it
        b.cyl((x, y, 0.385), r, 0.03, "eye_sky", segments=12, bevel=False)
    for x, y, z, r in ((-0.27, 0.2, -0.1, 0.15), (0.0, 0.25, -0.06, 0.17), (0.27, 0.2, -0.1, 0.14)):
        b.sphere((x, y, z), r, "spa_mint", segments=8, rings=5)                             # the lather it leaves
    return [b.finalize("CleanACat_Tool_ShampooMint", mat)]


PERFUME_MOUTH = (0.0, -0.28, 0.42)               # the nozzle's mouth: where the puff starts


def build_perfume(mat):
    """The perfume spritz for the best cats (#1721 part D, Gameplay's `rareSteps`): a squat lilac bottle with a pink
    heart on the front, a gold collar and a sky nozzle that points forward (-Y), and a mint squeeze bulb on a short
    tube at the back, the old kind of scent bottle a child reads at once. Pivot at the middle of the bottle; the
    bottle is the biggest part, so it is `Handle`. Attachment `Nozzle` at the mouth, +Z forward, for the puff."""
    stand = Matrix.Rotation(math.radians(90), 3, "X")
    b = Builder()
    b.cyl((0, 0, 0), 0.3, 0.5, "pastel_lilac", segments=14, scale=(1.15, 0.8, 1))            # the bottle
    b.cyl((0, 0, -0.27), 0.26, 0.06, "velvet_lilac", segments=12, bevel=False, scale=(1.15, 0.8, 1))   # its foot
    y = -0.25                                                                                # the heart on the front
    for sx in (1, -1):
        b.cyl((sx * 0.07, y, 0.03), 0.085, 0.07 + 0.006 * sx, "bow_pink", segments=10, bevel=False, rot=stand)
    b.box((0, y, -0.04), (0.14, 0.09, 0.14), "bow_pink", bevel=False, rot=(math.radians(45), "Y"))
    b.cyl((0, 0, 0.283), 0.16, 0.08, "gold_mid", segments=12, bevel=False)                   # the collar
    b.box((0, -0.04, 0.4), (0.2, 0.3, 0.16), "spa_sky")                                      # the spray head
    b.box((0, -0.2, 0.42), (0.1, 0.16, 0.08), "spa_cream", bevel=False)                      # the nozzle
    b.box((0, 0.2, 0.4), (0.07, 0.24, 0.07), "gold_mid", bevel=False)                        # the tube back
    b.sphere((0, 0.42, 0.38), 0.17, "spa_mint", segments=8, rings=6, scale=(1.0, 1.15, 1.0))  # the squeeze bulb
    return [b.finalize("CleanACat_Tool_Perfume", mat)]


def perfume_rbx_extras():
    at = Matrix.Translation(PERFUME_MOUTH) @ Matrix.Rotation(math.radians(90), 4, "X")       # +Z toward -Y
    return {"attachments": [("CleanACat_Tool_Perfume", "Nozzle", at)]}


SPRAY_Z = 0.36                                  # the body and wand's height over the grip's middle
SPRAY_MOUTH = -1.33                             # the nozzle's mouth


def build_sprayer(mat):
    """The helpers' foam and rinse sprayer. Held by the grip, pivot at its middle; the wand points forward (-Y) so a
    helper sprays the cat from a step away and never touches it. The grip is the biggest part, so it is `Handle`."""
    b = Builder()
    b.box((0, 0.04, 0), (0.22, 0.3, 0.62), "bow_pink", rot=(math.radians(-14), "X"))           # the grip
    b.box((0, -0.19, 0.12), (0.08, 0.08, 0.2), "spa_cream", rot=(math.radians(-14), "X"))      # the trigger
    b.box((0, -0.22, SPRAY_Z), (0.28, 0.74, 0.26), "spa_mint")                                 # the body
    b.cyl((0, -0.06, SPRAY_Z + 0.33), 0.2, 0.4, "bubble", segments=12)                        # the tank
    b.cyl((0, -0.06, SPRAY_Z + 0.57), 0.13, 0.08, "spa_cream", segments=12, bevel=False)      # its cap
    b.cyl((0, -0.84, SPRAY_Z), 0.06, 0.5, "metal", segments=8, rot=_ALONG_Y, bevel=False)     # the wand
    b.cyl((0, -1.2, SPRAY_Z), 0.11, 0.26, "bow_sky", segments=12, rot=_ALONG_Y, radius2=0.17)  # the nozzle
    return [b.finalize("CleanACat_Tool_Sprayer", mat)]


def sprayer_rbx_extras():
    at = Matrix.Translation((0, SPRAY_MOUTH, SPRAY_Z)) @ Matrix.Rotation(math.radians(90), 4, "X")   # +Z toward -Y
    return {"attachments": [("CleanACat_Tool_Sprayer", "Nozzle", at)]}


ASSETS = {n: (lambda mat, n=n: build_sponge(n, mat), 1100) for n in SPONGES}
for _n in BRUSHES:
    ASSETS[_n] = (lambda mat, n=_n: build_brush(mat, n), 800 if BRUSHES[_n][5] else 600)
for _n in SHOWERS:
    ASSETS[_n] = (lambda mat, n=_n: build_shower(mat, n), 400)
ASSETS.update({"CleanACat_Tool_Comb": (build_comb, 500),
               "CleanACat_Tool_Tweezers": (build_tweezers, 400), "CleanACat_Tool_Towel": (build_towel, 700),
               "CleanACat_Tool_Clipper": (build_clipper, 650), "CleanACat_Tool_ClipperSoft": (build_clipper_soft, 650),
               "CleanACat_Tool_Shampoo": (build_shampoo, 400), "CleanACat_Tool_SoapBar": (build_soap_bar, 500),
               "CleanACat_Tool_ShampooMint": (build_shampoo_mint, 600),
               "CleanACat_Tool_Sprayer": (build_sprayer, 500),
               "CleanACat_Tool_Perfume": (build_perfume, 500)})
EXTRAS = {"CleanACat_Tool_Perfume": perfume_rbx_extras, "CleanACat_Tool_Sprayer": sprayer_rbx_extras,
          "CleanACat_Tool_Clipper": clipper_rbx_extras, "CleanACat_Tool_ClipperSoft": clipper_soft_rbx_extras}
for _n in SHOWERS:
    EXTRAS[_n] = (lambda n=_n: shower_rbx_extras(n))
for _n in DRYERS:
    ASSETS[_n] = (lambda mat, n=_n: build_dryer(mat, n), 400)
    EXTRAS[_n] = (lambda n=_n: dryer_rbx_extras(n))
for _n in CLIPPER_TIERS:
    ASSETS[_n] = (lambda mat, n=_n: build_clipper_tier(mat, n), 650)      # the trimmer's budget (level 1)
    EXTRAS[_n] = (lambda n=_n: clipper_tier_rbx_extras(n))
