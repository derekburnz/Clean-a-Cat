"""CatPass outfits (issue #1883): six small things a pet wears, won on the CatPass track.

A pet already wears its own piece on its head, so an outfit is a separate model the game parents to the pet, the
way a bow is parented to a cat (`props.build_bow`). Each is one Part model with one Attachment at its pivot:

  CleanACat_Outfit_BowTie       Neck, free track: a bubblegum bow tie with a cream knot on a mint collar band
  CleanACat_Outfit_SailorHat    Head, free track: a white sailor cap with a sky band and a sky bow at the back
  CleanACat_Outfit_Crown        Head, free track: a small gold crown of five points with a sky gem
  CleanACat_Outfit_FlowerCrown  Head, paid track: a ring of five blossoms in five colours on a leaf green band
  CleanACat_Outfit_Scarf        Neck, paid track: a knitted lilac scarf with cream stripes and a tail down one side
  CleanACat_Outfit_TopHat       Head, paid track: a berry top hat with a gold band and a cream star

Winter Bells (#2052), bought with bells at the Event Booth, attribute `Event` "Christmas":
  CleanACat_Outfit_SantaHat         Head: a red hat with a white fur brim flopping back to a white bobble
  CleanACat_Outfit_KnitScarf        Neck: the knitted scarf in red with white stripes and a green and white tail
  CleanACat_Outfit_ReindeerAntlers  Head: two caramel antlers with two tines each on a red band, a red bobble
  CleanACat_Outfit_ElfHat           Head: a tall green hat bending back, a red and white band, a gold bell on the tip
  CleanACat_Outfit_SnowflakeCollar  Neck: a sky collar with a big white snowflake charm under the chin

Pet accessories beyond hats (#2994, Derek 2026-12-13: "add more cat accessories/cosmetics that are not just hats").
Two new spots on a pet, each with its own Attachment on every pet (pets.py `OutfitFace`, `OutfitBack`), worn on top
of a head or neck outfit; the game scales a Face or Back piece by the pet's `OutfitScale`:
  CleanACat_Outfit_RoundSpecs      Face: round gold glasses, no lenses, so the eyes still show
  CleanACat_Outfit_HeartShades     Face: pink heart sunglasses with berry lenses and a white glint
  CleanACat_Outfit_SnowGoggles     Face, Winter Bells: white goggles with sky lenses on a red strap
  CleanACat_Outfit_ExplorerPack    Back: a mint backpack, butter flap and pocket, a rolled caramel mat on top
  CleanACat_Outfit_FairyWings      Back: two pairs of lilac and sky wings on a pearl bud, pearl veins
  CleanACat_Outfit_CozyCape        Back, Winter Bells: a red cape over the back and sides, white fur trim, gold buttons
  CleanACat_Outfit_Bandana         Chest: a sky bandana knotted under the chin, cream dots on its point
  CleanACat_Outfit_BellCollar      Chest: a bubblegum collar with a round gold bell under the chin
Chest pieces fill the outfit slot like a Neck piece, on the pet's `OutfitChest` (the fur's front under the chin).
A Face piece's pivot is the face's middle at eye height (the eyes' front is FACE_FRONT ahead of it); a Back piece's
pivot is the middle of the back's top, front -Y, and it ends before the rump (pets.BACK_END) where the star-up
stars stand. A Back piece takes the place of the pet's own back piece (`_Prop2`), as a Head outfit takes `_Prop`.

Cat Pass season 2, "Starry Nights" (#4803, catpass.md): six new pieces, attribute `Season` 2, won on the pass only:
  CleanACat_Outfit_RainbowCloud   Back, paid level 1: a big rainbow over the pet's back, each end in a white cloud
  CleanACat_Outfit_StarShades     Face, paid level 8: gold star sunglasses with violet star lenses
  CleanACat_Outfit_StargazerHat   Head, paid level 20: a tall bent night blue hat, gold band, moon and stars
  CleanACat_Outfit_MoonCollar     Neck, free level 6: a lilac collar with a gold crescent moon under the chin
  CleanACat_Outfit_NightCap       Head, free level 18: a striped sky sleeping cap flopping to one side, a star on its tip
  CleanACat_Outfit_ShootingStar   Head, free level 29: a big gold star with a three colour tail across the head

  Attachment `OutfitSlot`    the pivot: where the game puts the outfit. A Head outfit's pivot sits on the crown,
                             like a bow's `BowSlot`, with its front toward -Y (the model's front, -Z in Roblox).
                             A Neck outfit's pivot is the middle of the neck, the band closing round it.
  Attributes                 `Outfit` true, `OutfitId` (the name after the prefix), `Wear` ("Head" or "Neck"),
                             `Paid` true on a paid track outfit.

Nothing collides (the game switches collision off), nothing hangs in the air, and each reads at the size a pet is
shown in the window (about a third of a cat). Sizes are in cat studs before the pet's scale, as the bows are.
"""

import math

import bmesh
from mathutils import Matrix, Vector

import palette
import rbx_export
from common import Builder

PREFIX = "CleanACat_Outfit_"
BUDGET = 1500
NECK_R = 0.34                  # the collar's radius: a pet's neck at PetScale
GOLD, GOLD_LIGHT, NEON_SKY = "gold_mid", "gold_light", "eye_sky"
STAR_GOLD, STAR_LIGHT = palette.GOLD_PLAIN, palette.GOLD_PLAIN_LIGHT   # season 2's golds: lit in the game (SEASON_GOLD)


def _rz(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Z")


def _ry(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Y")


STAND = (math.radians(90), "X")        # a ring stood up round a neck that runs front to back


def _collar(b, sw, r=NECK_R, t=0.07, h=0.17):
    """A band round the neck at the pivot: a ring standing in the XZ plane, the neck running through it."""
    b.ring((0, 0, 0), r, t, h, sw, segments=12, bevel=False, rot=STAND)


def _bow(b, sw, knot_sw, c, k=1.0, lean=0.0):
    """A bow at c with its loops out to the sides: two squashed balls, a knot and two short tails."""
    c = Vector(c)
    R = _ry(lean)
    for sx in (1, -1):
        b.sphere(tuple(c + R @ Vector((sx * 0.21 * k, 0, 0))), 0.19 * k, sw, segments=8, rings=4,
                 scale=(1.0, 0.55, 0.78), rot=R @ _ry(-14 * sx))
        b.box(tuple(c + R @ Vector((sx * 0.1 * k, 0.04 * k, -0.17 * k))), (0.09 * k, 0.05 * k, 0.22 * k), sw,
              rot=R @ _rz(18 * sx))
    b.box(tuple(c + R @ Vector((0, -0.01 * k, 0))), (0.14 * k, 0.15 * k, 0.15 * k), knot_sw, rot=R)


BOWTIE_H, SNOWFLAKE_H, CHAIN_H, PEARL_H = 0.17, 0.17, 0.09, 0.15


def bow_tie(b):
    """A bubblegum bow tie with a cream knot on a mint collar band, the bow under the chin (-Y)."""
    _collar(b, "spa_mint", h=BOWTIE_H)
    _bow(b, "spa_bubblegum", "spa_cream", (0, 0.0, -NECK_R - 0.02), k=0.85)


def sailor_hat(b):
    """A white sailor cap: a round crown with a turned up brim, a sky band and a sky bow at the back."""
    b.cyl((0, 0, 0.19), 0.34, 0.34, "offwhite", segments=12, radius2=0.3)               # the crown
    b.cyl((0, 0, 0.06), 0.44, 0.1, "offwhite", segments=12, radius2=0.4)                # the brim, turned up
    b.ring((0, 0, 0.1), 0.45, 0.05, 0.12, "pastel_sky", segments=12, bevel=False)       # the band round the brim
    b.cyl((0, 0, 0.37), 0.29, 0.06, "offwhite", segments=12)                            # the flat top
    b.ring((0, 0, 0.17), 0.355, 0.05, 0.12, "pastel_sky", segments=12, bevel=False)     # a band on the crown
    _bow(b, "pastel_sky", "spa_sky", (0, 0.36, 0.17), k=0.6)                            # at the back
    b.sphere((0, 0, 0.42), 0.09, "pastel_sky", segments=6, rings=4)                     # the button on top


def crown(b):
    """A small gold crown: a band, five points with a ball on each and a sky gem on the front."""
    r = 0.3
    b.ring((0, 0, 0.07), r, 0.06, 0.14, GOLD, segments=12, bevel=False)
    for k in range(5):
        a = math.radians(72 * k - 90)
        at = Vector((r * math.cos(a), r * math.sin(a), 0.11))
        b.pyramid(tuple(at), 0.13, 0.22, GOLD, rot=_rz(math.degrees(a) + 45))
        b.sphere(tuple(at + Vector((0, 0, 0.19))), 0.05, GOLD_LIGHT, segments=6, rings=4)
    b.sphere((0, -r - 0.03, 0.07), 0.06, NEON_SKY, segments=8, rings=5)                 # the gem on the front


def flower_crown(b):
    """A ring of five blossoms in five colours on a leaf green band."""
    r = 0.31
    b.ring((0, 0, 0.05), r, 0.055, 0.11, "leaf_green", segments=12, bevel=False)
    sws = ("spa_bubblegum", "pastel_butter", "pastel_lilac", "pastel_sky", "spa_cream")
    for k in range(5):
        a = math.radians(72 * k - 90)
        c = Vector((r * math.cos(a), r * math.sin(a), 0.11))
        for p in range(5):                                                              # the petals
            pa = math.radians(72 * p + 36)
            b.sphere(tuple(c + Vector((0.09 * math.cos(pa), 0.09 * math.sin(pa), 0.01 * p))), 0.07, sws[k],
                     segments=6, rings=4, scale=(1, 1, 0.6))
        b.sphere(tuple(c + Vector((0, 0, 0.04))), 0.055, "fur_golden", segments=6, rings=4, scale=(1, 1, 0.7))
    for k in range(5):                                                                  # leaves between them
        a = math.radians(72 * k - 54)
        b.sphere((r * math.cos(a), r * math.sin(a), 0.1), 0.1, "leaf_dark", segments=6, rings=4,
                 scale=(1.2, 0.4, 0.35), rot=_rz(math.degrees(a)))


SCARF_H, SCARF_STRIPE_Y, SCARF_STRIPE_H = 0.26, 0.07, 0.06


def scarf(b, cloth="pastel_lilac", stripe="spa_cream", knot_sw="velvet_lilac", tail=("pastel_lilac", "spa_cream")):
    """A knitted lilac scarf: a thick band round the neck with cream stripes, a knot on one side and a tail hanging
    from it with a fringe at the end. The colours are arguments, so the Winter Bells knit scarf shares the shape."""
    b.ring((0, 0, 0.0), NECK_R, 0.11, SCARF_H, cloth, segments=12, bevel=False, rot=STAND)
    for y in (-SCARF_STRIPE_Y, SCARF_STRIPE_Y):                                         # the knitted stripes
        b.ring((0, y, 0), NECK_R + 0.0425, 0.085, SCARF_STRIPE_H, stripe, segments=12, bevel=False, rot=STAND)
    knot = Vector((NECK_R - 0.03, -0.03, -0.18))
    R = _rz(-12)                                    # the knot and tail turned in a little, off the fur's sides
    b.box(tuple(knot), (0.22, 0.22, 0.2), knot_sw, rot=R)                               # the knot
    for dy, w, t, sw in ((-0.22, 0.2, 0.14, tail[0]), (-0.42, 0.15, 0.1, tail[1])):  # the tail, narrowing to its end
        b.box(tuple(knot + R @ Vector((0.0, dy, 0.0))), (w, 0.22, t), sw, rot=R)
    for k in range(4):                                                                  # the fringe, off the end
        b.box(tuple(knot + R @ Vector((-0.07 + 0.047 * k, -0.57, 0.0))), (0.035, 0.14, 0.08), stripe, bevel=False,
              rot=R)


def top_hat(b):
    """A berry top hat: a tall round crown on a wide brim, a gold band and a cream star on the front."""
    b.cyl((0, 0, 0.03), 0.46, 0.08, "royal_berry", segments=14)                         # the brim
    b.cyl((0, 0, 0.3), 0.3, 0.52, "royal_berry", segments=14)                           # the crown
    b.ring((0, 0, 0.14), 0.315, 0.05, 0.13, GOLD, segments=14, bevel=False)             # the band
    b.cyl((0, 0, 0.56), 0.27, 0.05, "fur_rust_red", segments=14)                        # the flat top
    b.star((0, -0.3, 0.33), 0.11, 0.05, 0.05, "spa_cream", rot=(math.radians(90), "X"))


# -- Winter Bells (#2052, christmas-bells.md): five outfits bought with bells at the Event Booth --------------------
RED, RED_DARK, WHITE = "shirt_red", "nose_brick", "offwhite"


def santa_hat(b):
    """A red Santa hat: a white fur brim, a red cone flopping over to the back and a white bobble on its tip."""
    b.ring((0, 0, 0.07), 0.36, 0.1, 0.15, WHITE, segments=12, bevel=False)                # the fur brim
    b.cyl((0, 0.0, 0.3), 0.31, 0.36, RED, segments=12, radius2=0.17)                     # the cone
    tip = Vector((0, 0.1, 0.5))
    R = Matrix.Rotation(math.radians(-60), 3, "X")                                       # flopping back
    b.cyl(tuple(tip + R @ Vector((0, 0, 0.1))), 0.17, 0.26, RED, segments=10, radius2=0.06, rot=R)
    b.sphere(tuple(tip + R @ Vector((0, 0, 0.25))), 0.1, WHITE, segments=8, rings=5)       # the bobble


def knit_scarf(b):
    """A knitted red scarf with white and green stripes, a knot on one side and a tail with a white fringe."""
    scarf(b, RED, WHITE, RED_DARK, ("fur_emerald", WHITE))


def reindeer_antlers(b):
    """Two caramel antlers on a red band over the crown, two tines each, and a red bobble between them."""
    b.ring((0, 0, 0.05), 0.31, 0.055, 0.1, RED, segments=12, bevel=False)
    for sx in (1, -1):
        base = Vector((sx * 0.22, 0.02, 0.08))
        R = _ry(sx * 26)                                   # each beam leans out over its own side
        b.cyl(tuple(base + R @ Vector((0, 0, 0.2))), 0.06, 0.42, "caramel_wood", segments=8, rot=R)
        top = base + R @ Vector((0, 0, 0.4))
        for k, (deg, ln, z) in enumerate(((-sx * 8, 0.2, 0.18), (sx * 4, 0.16, 0.32))):    # tines point up
            T = _ry(deg)
            at = base + R @ Vector((0, 0, z))
            b.cyl(tuple(at + T @ Vector((0, 0, ln / 2))), 0.04 + 0.002 * k, ln, "caramel_wood", segments=6, rot=T)
        b.sphere(tuple(top), 0.078, "caramel_wood", segments=8, rings=5)
    b.sphere((0, -0.3, 0.07), 0.08, RED, segments=8, rings=5)                            # a bobble on the band


def elf_hat(b):
    """A green elf hat: a red and white striped band, a tall green cone bending back and a gold bell on its tip."""
    b.ring((0, 0, 0.06), 0.34, 0.08, 0.12, RED, segments=12, bevel=False)
    b.ring((0, 0, 0.165), 0.33, 0.07, 0.09, WHITE, segments=12, bevel=False)
    b.cyl((0, 0, 0.36), 0.3, 0.42, "fur_emerald", segments=12, radius2=0.14)
    tip = Vector((0, 0.03, 0.57))
    R = Matrix.Rotation(math.radians(-38), 3, "X")
    b.cyl(tuple(tip + R @ Vector((0, 0, 0.13))), 0.14, 0.3, "fur_emerald", segments=10, radius2=0.04, rot=R)
    b.sphere(tuple(tip + R @ Vector((0, 0, 0.3))), 0.075, GOLD, segments=8, rings=5)     # the bell


def snowflake_collar(b):
    """A sky collar with a big white snowflake charm under the chin: six arms, each with two little branches."""
    _collar(b, "pastel_sky", h=SNOWFLAKE_H)
    c = Vector((0, -NECK_R - 0.06, -0.14))
    # a sky tab from the band's bottom out to the flake's lowest arm: the flake stands ahead of the band, and only the
    # pet's chest held it (#3048: turned with NECK_TILT it hung from nothing on its own)
    b.box((0, (c.y - 0.075) / 2, -NECK_R + 0.01), (0.05, -c.y - 0.075 + 0.01, 0.03), "pastel_sky", bevel=False)
    face = Matrix.Rotation(math.radians(90), 3, "X")
    for k in range(6):
        R = _rz(0) @ Matrix.Rotation(math.radians(60 * k), 3, "Y")
        t = 0.03 + 0.006 * k                       # each arm a touch thicker, so no two faces share a plane
        b.box(tuple(c + R @ Vector((0, 0, 0.1))), (0.035 + 0.002 * (k % 2), t, 0.2), WHITE, rot=R, bevel=False)
        for sx in (1, -1):
            T = R @ Matrix.Rotation(math.radians(sx * 45), 3, "Y")
            b.box(tuple(c + R @ Vector((0, 0, 0.13)) + T @ Vector((0, 0, 0.04))), (0.025, t - 0.01 - 0.004 * (sx > 0), 0.08),
                  WHITE, rot=T, bevel=False)
    b.cyl(tuple(c), 0.05, 0.075, GOLD_LIGHT, segments=8, rot=face, bevel=False)           # its middle


# -- Looks packs (#2361, docs/design/clean-a-cat/features/looks-packs.md): sold for Robux in a pack, looks only -----
INK, PINK = "fur_ink", "neon_pink"


def cool_cap(b):
    """Stylish Pack: an ink cap worn backwards, a pink band, a pink brim out over the back and a gold star on top."""
    b.sphere((0, 0, 0.04), 0.35, INK, segments=12, rings=6, scale=(1.0, 1.0, 0.72))      # the crown of the cap
    b.ring((0, 0, 0.06), 0.355, 0.05, 0.1, PINK, segments=12, bevel=False)               # the band
    b.cyl((0, 0.42, 0.07), 0.24, 0.05, PINK, segments=10, scale=(1.15, 1.0, 1.0))        # the brim, at the back
    b.star((0, 0, 0.3), 0.11, 0.05, 0.05, GOLD)                                           # a gold star on the top


def gold_chain(b):
    """Stylish Pack: a chunky gold chain round the neck, beads on a band, and a big gold star under the chin with a
    pink gem in its middle."""
    _collar(b, GOLD, r=NECK_R, t=0.05, h=CHAIN_H)
    for k in range(12):                                                  # the links, one over each joint of the band
        a = math.radians(30 * k)
        b.sphere(((NECK_R - 0.012) * math.cos(a), 0.0, (NECK_R - 0.012) * math.sin(a)), 0.06 + 0.002 * (k % 2), GOLD_LIGHT,
                 segments=6, rings=4)
    c = Vector((0, -0.08, -NECK_R - 0.2))
    face = (math.radians(90), "X")
    b.box(tuple(c + Vector((0, 0, 0.13))), (0.04, 0.04, 0.12), GOLD, bevel=False)           # the loop
    b.star(tuple(c), 0.19, 0.09, 0.06, GOLD, rot=face)                                     # the star, facing out
    b.sphere(tuple(c + Vector((0, -0.045, 0))), 0.055, PINK, segments=8, rings=5)          # its gem


def tiara(b):
    """Royal Pack: a silver tiara: a thin band and, on its front half, a crest of five flat pointed arches standing
    up like a crown's front (tallest in the middle, a berry gem set in it), small pearls along the band between them.
    Flat plates, not cones with balls on top, so it reads as a tiara and not as chess pawns (Review-QA, 2026-12-10)."""
    r = 0.3
    b.ring((0, 0, 0.05), r, 0.05, 0.1, "fur_silver", segments=12, bevel=False)
    up = Matrix.Rotation(math.pi / 2, 3, "X")                                             # local y up, z outward
    step = 26
    half = r * math.sin(math.radians(step / 2)) + 0.004                                   # neighbours meet at the base
    for k, h in enumerate((0.17, 0.25, 0.38, 0.25, 0.17)):
        a = math.radians(-90 + step * (k - 2))
        rr = r - 0.025 + 0.002 * (k % 2)                                                  # in the band, no shared plane
        at = (rr * math.cos(a), rr * math.sin(a), 0.07)
        w = half * (1.15 if k == 2 else 1.0)
        lo = -0.03 - 0.006 * k                                                            # no shared base plane
        pts = [(-w, lo), (w, lo), (w * 0.78, h * 0.45), (w * 0.3, h * 0.82), (0.0, h),
               (-w * 0.3, h * 0.82), (-w * 0.78, h * 0.45)]
        b.prism(at, pts, 0.035, "fur_silver", rot=_rz(math.degrees(a) + 90) @ up)
    for k in range(4):                                                                    # pearls between the arches
        a = math.radians(-90 + step * (k - 1.5))
        b.sphere(((r + 0.01) * math.cos(a), (r + 0.01) * math.sin(a), 0.05), 0.035, "pearl", segments=6, rings=4)
    gr = r + 0.005                                                                        # the gem in the middle arch
    b.sphere((0, -gr, 0.21), 0.055, "royal_berry", segments=8, rings=5, scale=(1, 0.6, 1.2))


def pearl_collar(b):
    """Royal Pack: a berry velvet band with a ring of pearls on it and a gold heart drop with a berry gem under the
    chin."""
    _collar(b, "royal_berry", r=NECK_R, t=0.06, h=PEARL_H)
    for k in range(14):
        a = math.radians(360 / 14 * k + 6)
        rr = NECK_R + 0.012
        b.sphere((rr * math.cos(a), -0.02, rr * math.sin(a)), 0.05 + 0.002 * (k % 2), "pearl", segments=6, rings=4)
    c = Vector((0, -0.06, -NECK_R - 0.17))
    b.box(tuple(c + Vector((0, 0, 0.11))), (0.035, 0.035, 0.1), GOLD, bevel=False)
    # a heart: a block standing on its corner, a lobe on each upper side, the corner its point (#5248: a cone drawn
    # inside the lobes left two balls)
    b.box(tuple(c + Vector((0, 0, -0.02))), (0.14, 0.10, 0.14), GOLD, bevel=False, rot=_ry(45))
    for sx in (1, -1):
        b.sphere(tuple(c + Vector((sx * 0.05, 0, 0.03))), 0.07 + 0.003 * (sx > 0), GOLD, segments=8, rings=5)
    b.sphere(tuple(c + Vector((0, -0.06, -0.005))), 0.036, "royal_berry", segments=8, rings=5)


# -- Pet accessories beyond hats (#2994): Face and Back spots, two more neck pieces ----------------------------------
FACE_FRONT = 0.095              # the eyes' front, ahead of the face pivot (pets: eye front 0.09 before cats' fy)
EYE_X = 0.253                   # each eye's middle across the face (cats eye_dx 0.22 times the head's k 1.15)
LENS_R = 0.19                   # a lens ring's outer radius: round the eye's white (0.127 by 0.164 half sizes)
FRAME_Y = -FACE_FRONT - 0.045   # a frame's middle, its back 0.02 clear of the eyes' front
TEMPLE_X = 0.505                # the head's side (cats head half width 0.5); arms sink 0.015 into it
FACE_UP = (math.radians(90), "X")


def _temples(b, sw, front_x, z=0.03, back=0.24, t=0.04):
    """The glasses' arms: a hinge from the frame's outer edge to the head's side, then an arm back along the side
    into the hair over the ear. Their inner faces sink into the head, so they hold the frame on."""
    for sx in (1, -1):
        hx = (front_x + TEMPLE_X) / 2
        b.box((sx * hx, FRAME_Y, z), (TEMPLE_X - front_x + 0.03, 0.05, t + 0.01), sw)
        b.box((sx * TEMPLE_X, (FRAME_Y + back) / 2, z), (t, back - FRAME_Y, t), sw)


def round_specs(b):
    """Round gold glasses: two thin rings round the eyes, a bridge and two arms. No lenses, so the eyes still show
    (Cat Cafe's ReadingGlasses, made for a pet's face)."""
    for sx in (1, -1):
        b.ring((sx * EYE_X, FRAME_Y, 0), LENS_R, 0.038, 0.045, GOLD, segments=14, bevel=False, rot=FACE_UP)
    b.box((0, FRAME_Y, 0.06), (2 * (EYE_X - LENS_R) + 0.06, 0.04, 0.035), GOLD)            # the bridge
    _temples(b, GOLD, EYE_X + LENS_R - 0.01)


def _heart(n=12, w=0.2, h=0.19, dy=-0.02):
    """A heart's outline round its middle, counter-clockwise, point down: the classic heart curve, scaled."""
    pts = []
    for k in range(n):
        t = 2 * math.pi * k / n
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x / 16 * w, y / 16 * h + dy))
    return list(reversed(pts)) if _area(pts) < 0 else pts


def _area(pts):
    return sum(x0 * y1 - x1 * y0 for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1])) / 2


def heart_shades(b):
    """Pink heart sunglasses: a bubblegum heart frame, a berry lens a step in front of it with a white glint in its
    top corner, a bridge and two arms."""
    for sx in (1, -1):
        b.prism((sx * EYE_X, FRAME_Y, 0.0), _heart(w=0.215, h=0.205), 0.04, "spa_bubblegum", rot=FACE_UP)
        b.prism((sx * EYE_X, FRAME_Y - 0.03, 0.0), _heart(n=10, w=0.15, h=0.14, dy=0.0), 0.03, "royal_berry",
                rot=FACE_UP)
        b.sphere((sx * EYE_X - 0.07, FRAME_Y - 0.05, 0.075), 0.03, "offwhite", segments=6, rings=4,
                 scale=(1, 0.5, 1))
    b.box((0, FRAME_Y, 0.06), (2 * (EYE_X - 0.2) + 0.08, 0.04, 0.04), "spa_bubblegum")
    _temples(b, "spa_bubblegum", EYE_X + 0.2)


def snow_goggles(b):
    """Winter Bells: snow goggles: two white frames round sky lenses joined by a bridge, a white glint on each lens,
    and a red strap back along the head's sides."""
    for sx in (1, -1):
        b.cyl((sx * EYE_X, FRAME_Y, 0), 0.205, 0.05, "offwhite", segments=14, rot=FACE_UP)
        b.cyl((sx * EYE_X, FRAME_Y - 0.035, 0), 0.155, 0.03, "pastel_sky", segments=14, rot=FACE_UP, bevel=False)
        b.sphere((sx * EYE_X - 0.06, FRAME_Y - 0.055, 0.06), 0.032, "offwhite", segments=6, rings=4,
                 scale=(1, 0.45, 1))
    b.box((0, FRAME_Y, 0.0), (2 * (EYE_X - 0.205) + 0.06, 0.05, 0.08), "offwhite")
    _temples(b, RED, EYE_X + 0.19, z=0.0, t=0.07)


# Chest pieces (#2994) hang on the chest's front under the chin (the pet's OutfitChest: the neck's height, the fur's
# front, which a fluffy coat's ruff puts 0.1 further out). Their backs sink CHEST_SINK into the fur; the collar ring
# goes round the neck CHEST_NECK behind, mostly hidden in the head and body, as every collar's is.
CHEST_SINK, CHEST_NECK = 0.02, 0.13


def _chest_band(b, sw, z=-0.15, w=0.44):
    """The collar where it shows: a strip across the chest's top under the chin, its back in the fur, and the ring
    round the neck behind it."""
    b.ring((0, CHEST_NECK, 0), NECK_R, 0.06, 0.12, sw, segments=12, bevel=False, rot=STAND)
    b.box((0, 0.025, z), (w, 0.1, 0.09), sw)


def bandana(b):
    """A sky bandana: its band across the chest under the chin, a knot in the middle and the point hanging down the
    chest, three cream dots on it (each its own depth, so no two faces share a plane)."""
    _chest_band(b, "pastel_sky", w=0.56)
    front = -CHEST_SINK - 0.026                                 # the point's middle: its back 0.02 into the fur
    tri = [(-0.3, 0.12), (0.0, -0.26), (0.3, 0.12)]             # round its middle, a third of the way down
    b.prism((0, front, -0.3), tri, 0.05, "pastel_sky", rot=FACE_UP)
    b.box((0, -0.06, -0.17), (0.11, 0.09, 0.1), "spa_sky")                               # the knot
    for k, (x, z) in enumerate(((-0.12, -0.26), (0.12, -0.26), (0.0, -0.42))):
        b.cyl((x, front - 0.03 - 0.002 * k, z), 0.04, 0.02, "spa_cream", segments=8, rot=FACE_UP, bevel=False)


def bell_collar(b):
    """A bubblegum collar with a round gold bell under the chin: a loop, a band round the bell's middle and a dark
    slot at its bottom."""
    _chest_band(b, "spa_bubblegum", w=0.4)
    c = Vector((0, -0.13, -0.33))
    b.box(tuple(c + Vector((0, 0.05, 0.15))), (0.05, 0.12, 0.1), GOLD, bevel=False)          # the loop to the band
    b.sphere(tuple(c), 0.135, GOLD, segments=10, rings=6)
    b.ring(tuple(c + Vector((0, 0, 0.015))), 0.137, 0.025, 0.035, GOLD_LIGHT, segments=12, bevel=False)
    b.box(tuple(c + Vector((0, -0.11, -0.06))), (0.12, 0.035, 0.03), "nose_dark", bevel=False)  # the slot


# Back pieces stand on the back's top (z 0) from just behind the head (y -0.22) to BACK_END (y 0.28); the body is
# 0.78 wide (x +-0.39) and 0.58 deep under the pivot.
BACK_X, BACK_FRONT, BACK_END = 0.39, -0.2, 0.26


def explorer_pack(b):
    """A mint backpack: its body sunk a little into the back, a butter flap over the top and down its back with a
    gold buckle, a butter pocket, a rolled caramel mat strapped on top and two straps round the chest."""
    b.box((0, 0.0, 0.14), (0.4, 0.34, 0.34), "spa_mint")
    b.box((0, 0.005, 0.32), (0.47, 0.37, 0.05), "pastel_butter")                          # the flap's top
    b.box((0, 0.18, 0.24), (0.47, 0.05, 0.17), "pastel_butter")                           # and down the back
    b.box((0, 0.215, 0.2), (0.08, 0.03, 0.07), GOLD, bevel=False)                         # its buckle
    for sx in (1, -1):                                                                     # side pockets
        b.box((sx * 0.215, 0.02, 0.1), (0.05, 0.2, 0.16), "pastel_butter")
    b.cyl((0, -0.02, 0.42), 0.075, 0.52, "caramel_wood", segments=10, rot=(math.radians(90), "Y"))
    for sx in (1, -1):
        b.box((sx * 0.12, -0.02, 0.42), (0.035, 0.17, 0.17), "fur_ink", bevel=False)       # its ties
        b.box((sx * 0.12, BACK_FRONT + 0.02, 0.03), (0.075, 0.075, 0.12), "spa_sky")       # a strap's top
        b.box((sx * (BACK_X + 0.025), BACK_FRONT + 0.02, -0.17), (0.05, 0.05, 0.4), "spa_sky", bevel=False)
        b.box((sx * (BACK_X - 0.11), BACK_FRONT + 0.02, 0.06), (0.3, 0.062, 0.07), "spa_sky", bevel=False)


def _wing(b, sx, at, w, h, rise, lean, sw, inner_sw):
    """One flat wing rooted at `at` on side sx: a teardrop, narrow at the root and round at its tip, out along the
    side and up by `rise` degrees, its face leaned back by `lean`; a paler inner plate a step behind it and a pearl
    vein from the root along its middle."""
    pts = []
    for i in range(10):
        t = 2 * math.pi * i / 10
        x = 0.5 * w * math.cos(t)
        y = 0.5 * h * math.sin(t) * (0.35 + 0.65 * (0.5 + 0.5 * math.cos(t)))     # narrow at the root (-x)
        pts.append((sx * x, y))
    if sx < 0:
        pts.reverse()
    R = Matrix.Rotation(math.radians(-lean), 3, "X") @ _ry(-sx * rise) @ Matrix.Rotation(math.pi / 2, 3, "X")
    at = Vector(at)
    mid = at + R @ Vector((sx * 0.5 * w, 0, 0))
    b.prism(tuple(mid), pts, 0.03, sw, rot=R)
    inner = [(x * 0.7, y * 0.6) for x, y in pts]
    b.prism(tuple(mid + R @ Vector((sx * 0.04 * w, 0, -0.022))), inner, 0.02, inner_sw, rot=R)
    b.box(tuple(at + R @ Vector((sx * 0.4 * w, 0, -0.035))), (0.7 * w, 0.025, 0.018), "pearl", bevel=False, rot=R)


def fairy_wings(b):
    """Two pairs of fairy wings on a pearl bud between the shoulders: big lilac wings up and out, small sky wings
    out and a little lower, each with a paler inner plate and a pearl vein. Thin flat plates, so they read from the
    side as wings and never as a backpack."""
    b.sphere((0, -0.04, 0.03), 0.09, "pearl", segments=8, rings=5, scale=(1.3, 1.0, 0.8))
    for sx in (1, -1):
        _wing(b, sx, (sx * 0.06, -0.04, 0.07), 0.82, 0.46, 38, 12, "pastel_lilac", "pearl")
        _wing(b, sx, (sx * 0.06, 0.0, 0.04), 0.56, 0.3, 10, 20, "pastel_sky", "spa_cream")


def cozy_cape(b):
    """Winter Bells: a red cape laid over the back and down both sides, white fur along its hem and a fur ruff over
    the shoulders behind the head and two gold buttons on the ruff; no star (#2996: on the card a star made it read as
    a flag). It stands
    clear of the widest coat (a fluffy ruff 0.485 out, sparkles 0.075 up), so on a smooth coat it hangs a little
    away from the sides, as a cape does."""
    top, drop, side = 0.06, 0.26, 0.515
    b.box((0, 0.025, top), (2 * side + 0.02, BACK_END - BACK_FRONT + 0.01, 0.08), RED)       # over the back
    for sx in (1, -1):
        b.box((sx * side, 0.03, top - drop / 2), (0.05, BACK_END - BACK_FRONT, drop), RED)
        b.box((sx * (side + 0.005), 0.03, top - drop - 0.01), (0.08, BACK_END - BACK_FRONT + 0.04, 0.07), WHITE)
    b.box((0, BACK_END + 0.025, top), (2 * side + 0.06, 0.08, 0.1), WHITE)                  # the hem at the back
    b.cyl((0, BACK_FRONT + 0.03, top + 0.03), 0.075, 2 * side + 0.09, WHITE, segments=10,
          rot=(math.radians(90), "Y"))                                                     # the ruff
    for sx in (1, -1):
        b.sphere((sx * 0.3, BACK_FRONT - 0.035, top + 0.05), 0.045, GOLD, segments=8, rings=5)


# -- Cat Pass season 2, "Starry Nights" (#4803): three free and three paid pieces -----------------------------------
NIGHT, CLOUD = "galaxy_blue", "offwhite"
RAINBOW = ("neon_pink", "fur_apricot", "pastel_butter", "spa_mint", "spa_sky")      # outside in


def _crescent(b, c, r, wide, depth, sw, turn=0.0, segments=9, rot=None):
    """A crescent moon in the XZ plane round c, its horns open toward `turn` degrees (0: +X), `wide` at its belly
    and thin at both horns. Each piece a hair deeper than the last, so no two share a face. `rot` turns it whole."""
    R0 = rot or Matrix.Identity(3)
    a0, a1 = math.radians(turn + 48), math.radians(turn + 312)
    step = (a1 - a0) / segments
    for k in range(segments):
        t = a0 + step * (k + 0.5)
        w = wide * (0.22 + 0.78 * math.sin(math.pi * (k + 0.5) / segments))
        mid = r - w / 2                                              # a round outer edge, the belly growing inward
        at = Vector(c) + R0 @ Vector((mid * math.cos(t), 0.0, mid * math.sin(t)))
        b.box(tuple(at), (w, depth + 0.004 * (k % 3), step * r * 1.12), sw, rot=R0 @ _ry(-math.degrees(t)), bevel=False)


def rainbow_cloud(b):
    """A big rainbow standing across the pet's back, behind its head: five bands, each end in a puffy white cloud,
    the clouds joined over the back by a low bank that sits in the fur. Seen from the front it frames the head, from
    behind it is a whole rainbow."""
    y, foot, n, t = 0.03, 0.1, 10, 0.085
    for i, sw in enumerate(RAINBOW):
        r = 1.0 - i * (t - 0.004)
        for k in range(n):
            a = math.pi * (k + 0.5) / n
            mid = r - t / 2
            b.box((mid * math.cos(a), y, foot + mid * math.sin(a)),
                  (t, 0.13 + 0.012 * i + 0.004 * (k % 2), math.pi / n * r * 1.04), sw, rot=_ry(-math.degrees(a)), bevel=False)
    b.box((0, y, 0.028), (1.2, 0.15, 0.126), CLOUD)                                    # the bank over the back
    b.sphere((0, y, 0.06), 0.16, CLOUD, segments=8, rings=5, scale=(1.5, 1.0, 0.7))
    for sx in (1, -1):                                                              # a cloud at each end
        for dx, dz, r in ((0.8, 0.1, 0.25), (0.56, 0.05, 0.19), (1.04, 0.04, 0.18), (0.9, 0.24, 0.16)):
            b.sphere((sx * dx, y - 0.004 * (sx > 0), dz), r, CLOUD, segments=8, rings=5, scale=(1.0, 0.86, 0.9))


def star_shades(b):
    """Gold star sunglasses: a big gold star round each eye, a violet star lens a step in front of it and a white
    glint, a bridge and two arms. A round gold plate behind each star covers the eye in the star's notches."""
    for sx in (1, -1):
        at = sx * EYE_X
        b.cyl((at, FRAME_Y + 0.004, 0.0), 0.2, 0.034, STAR_GOLD, segments=14, rot=FACE_UP, bevel=False)
        b.star((at, FRAME_Y - 0.012 - 0.003 * (sx > 0), 0.0), 0.31, 0.175, 0.045, STAR_GOLD, rot=FACE_UP)
        b.star((at, FRAME_Y - 0.047, 0.0), 0.215, 0.12, 0.034, "aurora_violet", rot=FACE_UP)
        b.sphere((at - 0.055, FRAME_Y - 0.068, 0.065), 0.03, "offwhite", segments=6, rings=4, scale=(1, 0.5, 1))
    b.box((0, FRAME_Y, 0.05), (0.14, 0.036, 0.05), STAR_GOLD)
    _temples(b, STAR_GOLD, EYE_X + 0.2)


def stargazer_hat(b):
    """A stargazer's hat: a wide night blue brim, a tall crown in three steps bending back to one side, a gold band,
    a crescent moon on the front, stars round it and a gold star on the tip."""
    b.cyl((0, 0, 0.035), 0.56, 0.07, NIGHT, segments=16)                                # the brim
    b.ring((0, 0, 0.115), 0.375, 0.06, 0.11, STAR_GOLD, segments=14, bevel=False)            # the band
    b.cyl((0, 0, 0.26), 0.365, 0.44, NIGHT, segments=14, radius2=0.25)
    lean = _ry(-16) @ Matrix.Rotation(math.radians(-12), 3, "X")
    low = Vector((0, 0, 0.45))
    b.cyl(tuple(low + lean @ Vector((0, 0, 0.13))), 0.25, 0.32, NIGHT, segments=12, radius2=0.14, rot=lean)
    more = _ry(-44) @ Matrix.Rotation(math.radians(-16), 3, "X")
    top = low + lean @ Vector((0, 0, 0.27))
    b.cyl(tuple(top + more @ Vector((0, 0, 0.1))), 0.145, 0.26, NIGHT, segments=10, radius2=0.05, rot=more)
    b.star(tuple(top + more @ Vector((0, 0, 0.27))), 0.13, 0.06, 0.055, STAR_GOLD, rot=_ry(-14) @ Matrix.Rotation(math.pi / 2, 3, "X"))
    slope = Matrix.Rotation(math.radians(-15), 3, "X")                                   # the crown's own slope
    _crescent(b, (0.02, -0.325, 0.3), 0.13, 0.085, 0.05, STAR_LIGHT, turn=20, segments=7, rot=slope)
    for deg, z, r, size in ((-34, 0.25, 0.325, 0.07), (-150, 0.31, 0.31, 0.085), (0, 0.33, 0.3, 0.085),
                            (90, 0.28, 0.32, 0.1), (45, 0.2, 0.335, 0.065), (140, 0.2, 0.335, 0.065)):
        a = math.radians(deg)
        b.star((r * math.cos(a), r * math.sin(a), z), size, size * 0.46, 0.05, STAR_LIGHT,
               rot=_rz(deg + 90) @ Matrix.Rotation(math.radians(75), 3, "X"))


MOON_H = 0.16


def moon_collar(b):
    """A lilac collar with a gold crescent moon under the chin, resting on a small white cloud. No star in the moon's
    arms, here or anywhere in season 2: a crescent holding a star is a flag's and a faith's sign, not a night sky."""
    _collar(b, "velvet_lilac", h=MOON_H)
    c = Vector((0, -0.075, -NECK_R - 0.17))
    b.box((0, -0.07, -NECK_R + 0.0), (0.06, 0.06, 0.12), STAR_GOLD, bevel=False)                # the loop
    _crescent(b, tuple(c), 0.19, 0.12, 0.075, STAR_GOLD, turn=35)
    for k, (dx, dz, r) in enumerate(((-0.1, -0.15, 0.075), (0.02, -0.14, 0.095), (0.13, -0.155, 0.07))):  # its cloud
        b.sphere(tuple(c + Vector((dx, -0.02 - 0.004 * k, dz))), r, CLOUD, segments=8, rings=5, scale=(1.1, 0.8, 0.85))


def night_cap(b):
    """A sleeping cap: a cream roll round the brow, a soft sky crown with a cream stripe, the long end flopping over
    one side in stripes and a gold star on its tip. Round pieces of one width each, so the end reads as soft cloth."""
    b.ring((0, 0, 0.075), 0.41, 0.12, 0.15, "spa_cream", segments=12, bevel=False)
    b.sphere((0, 0, 0.2), 0.375, "spa_sky", segments=12, rings=8, scale=(1.0, 1.0, 0.65))
    at = Vector((0.08, 0, 0.36))
    for k, (deg, ln, r) in enumerate(((68, 0.19, 0.185), (96, 0.17, 0.165), (124, 0.17, 0.14), (152, 0.16, 0.115),
                                      (170, 0.13, 0.09))):
        R = _ry(deg)
        sw = ("spa_cream", "spa_sky")[k % 2]
        b.cyl(tuple(at + R @ Vector((0, 0, ln / 2))), r, ln + 0.05, sw, segments=10, rot=R, bevel=False)
        at = at + R @ Vector((0, 0, ln))
    b.star(tuple(at + Vector((0.01, -0.01, -0.1))), 0.17, 0.08, 0.07, STAR_GOLD, rot=_ry(12) @ Matrix.Rotation(math.pi / 2, 3, "X"))


def shooting_star(b):
    """A shooting star across the head: a big gold star low on one side, its three colour tail streaming up over the
    other, both riding a low bank of cloud between the ears that holds them."""
    c = Vector((-0.17, -0.1, 0.31))
    lean = _ry(-15)
    for k, (sw, off, ln) in enumerate((("neon_pink", 0.12, 0.72), ("pastel_butter", 0.0, 0.92), ("spa_sky", -0.12, 0.72))):
        for j, (at, part, w) in enumerate(((0.0, 0.66, 0.128), (0.6, 0.4, 0.082))):         # thinner to its end
            mid = c + lean @ Vector((ln * (at + part / 2), 0.012 * k, off * (1 - 0.38 * at)))
            b.box(tuple(mid), (ln * part, 0.12 + 0.012 * k - 0.02 * j, w), sw, rot=lean, bevel=False)
    stand = lean @ Matrix.Rotation(math.pi / 2, 3, "X")
    b.star(tuple(c), 0.32, 0.15, 0.17, STAR_GOLD, rot=stand)
    b.star(tuple(c + Vector((0, -0.09, 0))), 0.18, 0.085, 0.04, STAR_LIGHT, rot=stand)
    b.box((0.0, -0.03, 0.036), (0.3, 0.18, 0.12), CLOUD, rot=_rz(14), bevel=False)                          # the cloud's flat foot
    for x, r in ((-0.12, 0.135), (0.02, 0.17), (0.14, 0.13)):
        b.sphere((x, -0.02, 0.1), r, CLOUD, segments=8, rings=5, scale=(1.0, 1.1, 0.95))


# name: (how it is drawn, Head, Neck, Face or Back, paid track, the event it is bought in)
OUTFITS = {
    "BowTie": (bow_tie, "Neck", False, None),
    "SailorHat": (sailor_hat, "Head", False, None),
    "Crown": (crown, "Head", False, None),
    "FlowerCrown": (flower_crown, "Head", True, None),
    "Scarf": (scarf, "Neck", True, None),
    "TopHat": (top_hat, "Head", True, None),
    "SantaHat": (santa_hat, "Head", False, "Christmas"),
    "KnitScarf": (knit_scarf, "Neck", False, "Christmas"),
    "ReindeerAntlers": (reindeer_antlers, "Head", False, "Christmas"),
    "ElfHat": (elf_hat, "Head", False, "Christmas"),
    "SnowflakeCollar": (snowflake_collar, "Neck", False, "Christmas"),
    "CoolCap": (cool_cap, "Head", False, None),
    "GoldChain": (gold_chain, "Neck", False, None),
    "Tiara": (tiara, "Head", False, None),
    "PearlCollar": (pearl_collar, "Neck", False, None),
    "RoundSpecs": (round_specs, "Face", False, None),
    "HeartShades": (heart_shades, "Face", False, None),
    "SnowGoggles": (snow_goggles, "Face", False, "Christmas"),
    "ExplorerPack": (explorer_pack, "Back", False, None),
    "FairyWings": (fairy_wings, "Back", False, None),
    "CozyCape": (cozy_cape, "Back", False, "Christmas"),
    "Bandana": (bandana, "Chest", False, None),
    "BellCollar": (bell_collar, "Chest", False, None),
    "RainbowCloud": (rainbow_cloud, "Back", True, None),
    "StarShades": (star_shades, "Face", True, None),
    "StargazerHat": (stargazer_hat, "Head", True, None),
    "MoonCollar": (moon_collar, "Neck", False, None),
    "NightCap": (night_cap, "Head", False, None),
    "ShootingStar": (shooting_star, "Head", False, None),
}
# the Cat Pass season an outfit is won in, an attribute `Season` on the model (season 1's were made before it)
SEASONS = {n: 2 for n in ("RainbowCloud", "StarShades", "StargazerHat", "MoonCollar", "NightCap", "ShootingStar")}
# the looks packs (#2361): outfit -> the pack (a game pass key) it comes in, an attribute `Pack` on the model
PACKS = {"CoolCap": "StylishPack", "GoldChain": "StylishPack", "Tiara": "RoyalPack", "PearlCollar": "RoyalPack",
         "ExplorerPack": "AdventurePack", "Bandana": "AdventurePack", "RoundSpecs": "AdventurePack",
         "FairyWings": "DreamyPack", "HeartShades": "DreamyPack", "BellCollar": "DreamyPack"}


NECK_TILT = -9                 # degrees: a Neck piece rides up at the front, square to a neck leaning forward (#3048)


def _tilt(b, deg):
    """Turn everything drawn so far about the pivot's X axis by `deg` (positive: front, -Y, down). A pet's chest and
    body faces are square to its frame, so a collar band or scarf turned off it can never lie level with one of them:
    square, the bands' fronts met the chest fur's front on 30 of 40 pets (#3048)."""
    R = Matrix.Rotation(math.radians(deg), 4, "X")
    bmesh.ops.transform(b.bm, matrix=R, verts=b.bm.verts)
    b.prims = [(kind, R @ m, sw, extra) for kind, m, sw, extra in b.prims]


def build_outfit(name, mat):
    draw, wear = OUTFITS[name][:2]
    b = Builder()
    draw(b)
    if wear == "Neck":
        _tilt(b, NECK_TILT)
    return [b.finalize(PREFIX + name, mat)]


def outfit_rbx_extras(name):
    def make():
        _draw, wear, paid, event = OUTFITS[name]
        attributes = {"Outfit": True, "OutfitId": name, "Wear": wear}
        if paid:
            attributes["Paid"] = True
        if event:                                      # bought with an event's currency (Winter Bells, #2052)
            attributes["Event"] = event
        if name in PACKS:                              # sold in a looks pack (#2361)
            attributes["Pack"] = PACKS[name]
        if name in SEASONS:                            # won in a later Cat Pass season (#4803)
            attributes["Season"] = SEASONS[name]
            rbx_export.SWATCH_LOOKS[PREFIX + name] = palette.SEASON_GOLD
        return {"attachments": [(PREFIX + name, "OutfitSlot", Matrix.Identity(4))], "attributes": attributes}
    return make


ASSETS = {PREFIX + n: (lambda mat, n=n: build_outfit(n, mat), BUDGET) for n in OUTFITS}
EXTRAS = {PREFIX + n: outfit_rbx_extras(n) for n in OUTFITS}
