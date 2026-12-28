"""The pet crate (issue #438): `CleanACat_Prop_PetCrate`, the reward crate a pet comes out of. A draft.

The owner on 2026-11-24: players "can earn crates that roll for" pets, hard to get and rewarding. The game has no
rules for crates yet, so nothing uses this model; it is here so the crate has a look when they do. It is our own
shape. The owner's library crates are themed loot crates from another game and were not ported.

It must not be taken for the customers' carrier (a little pastel house on a tray), the cardboard
delivery box or the stray box, nor for a plain present, so: wooden slats in a lilac frame, a lilac lid with two cat
ears, and a gold paw latch. Lilac and gold are what a better tool wears (style guide, tool tiers), so the crate reads
as a prize in the game's own colours.

  CleanACat_Prop_PetCrate     2.4 wide, 2.0 deep, 1.55 to the rim; pivot on the floor at the middle, front -Y here
                              (-Z in Roblox). Open at the top under the lid, a bubblegum cushion inside.
      ..._Lid_Swing           the lid with its ears and the paw latch; its pivot is on the hinge line at the back
                              of the rim. Turn it by +LidOpenDegrees about the pivot's X in Roblox to open it.
      ..._Screen              a cream plate on the front, part name `Screen`, for a name or a "?"
                              Attachments: `PetSeat` on the cushion (a sitting cat at CatScale shows its head over
                              the rim), `Burst` over the open top for the opening's effects, `Odds` above the lid
                              for the list of chances (they are shown before a crate is opened, rule 9)
"""

import math

from mathutils import Matrix, Vector

import rbx_export
from common import Builder
from stations import _tris

NAME = "CleanACat_Prop_PetCrate"

W, D, H = 2.4, 2.0, 1.55             # wide, deep, up to the rim
WALL = 0.1
WALL_IN = 0.09                       # the walls' outer faces this far in from the sides, behind the slats (#3760)
POST = 0.22                          # a corner post's side
RAIL_LO, RAIL_HI = 0.22, 0.2         # the frame's bottom and top rails: how high each is
SLATS = 3
GAP = 0.05                           # the dark gap between two slats
SEAT = 0.2                           # the cushion's top, where the pet sits
LID_T = 0.2
LID_OVER = 0.06                      # how far the lid reaches past the body on the sides and the front
LID_OPEN = 110.0
EAR = (0.66, 0.62)                   # an ear's base and height
EAR_X, EAR_Y = 0.7, -1.25            # where an ear stands on the lid, from the hinge line
CAT_SCALE = 1.25                     # a sitting cat this size has its whole head over the rim and still fits inside

FRAME, SLAT, DARK, GOLD = "pastel_lilac", "wood_light", "fur_latte", "gold_mid"
GIFT_NAME = "CleanACat_Prop_GiftCrate"
GIFT_FRAME, GIFT_SLAT, RIBBON = "spa_bubblegum", "spa_cream", "gold_mid"    # the gift stand's own pink and gold

rbx_export.MODEL_PROPS["_PetCrate"] = {"ModelStreamingMode": "Atomic"}     # the lid and the seat arrive with the crate


def _paw(b, y, z, sw, k=1.0):
    """A paw print on the latch, proud of its face at depth y: a pad and four toes, k times the coin's size."""
    b.box((0, y, z - 0.06 * k), (0.17 * k, 0.03, 0.12 * k), sw, bevel=False)
    for x, dz in ((-0.13, 0.03), (-0.045, 0.1), (0.045, 0.1), (0.13, 0.03)):
        b.box((x * k, y, z + dz * k), (0.065 * k, 0.03, 0.065 * k), sw, bevel=False)


def _gift_bow(b, x, y, z):
    """A big gold gift bow on the lid at (x, y, z): two puffed loops leaned out, a knot and two tails lying on the lid."""
    for sx in (-1, 1):
        tilt = Matrix.Rotation(math.radians(-24 * sx), 3, "Y") @ Matrix.Rotation(math.radians(90), 3, "X")
        c = Vector((x + sx * 0.36, y, z + 0.26))
        b.cyl(c, 0.34, 0.24, RIBBON, segments=14, rot=tilt, scale=(1, 0.72, 1))          # a loop, seen end on
        for fy in (-1, 1):                                                              # and its opening, both faces
            b.cyl(c + Vector((0, fy * 0.122, 0)), 0.2, 0.01, "gold_dark", segments=14, bevel=False, rot=tilt,
                  scale=(1, 0.6, 1))
        b.box((x + sx * 0.22, y - 0.3, z + 0.02), (0.16, 0.5, 0.05), RIBBON,
              rot=(math.radians(26 * sx), "Z"))                                         # a tail lying on the lid
    b.box((x, y, z + 0.18), (0.26, 0.26, 0.3), "gold_dark")                             # the knot


# -- one crate for each kind (#1937, #1892) ---------------------------------------------------------------------------------
# Derek, 2026-12-06: "make the crates have different pictures depending on what crate and look better the rarer they
# are". Four more crates on the pet crate's own size, pivot, lid hinge, Attachments and attributes, so the game opens
# each the same way. Each is told by its colour and by what stands on its lid, so the picture reads with no words:
#   CleanACat_Prop_CrateBubble   the Bubble Crate (the normal one): sky frame, cream slats, sky ears, three soap
#                                bubbles on the lid and a pearl latch
#   CleanACat_Prop_CrateGarden   the Garden Crate: mint frame, wooden slats, two leaves for ears, three flowers on the
#                                lid, a flower on each side and a butter latch
#   CleanACat_Prop_CrateRoyal    the Royal Crate (the Cute crate): deep lilac frame, lilac slats, gold feet and gold
#                                caps on the lid's corners, a gold crown with three gems between the ears
#   CleanACat_Prop_CrateStar     the Star Crate (the best one): gold frame, night blue slats with little stars, gold
#                                feet and caps, a big gold star standing on the lid and two lit stars on the front
#                                (`_Glow`, on the body)
#   CleanACat_Prop_CrateSnow     the Snow Crate (#2672, snow-crate.md): snow white slats in an ice blue frame, snow
#                                drifts on the lid round a big white snowflake standing between two ice blue ears,
#                                a snowflake on each side. No purple (that is the Royal Crate's)
#   CleanACat_Prop_CrateCosmetic the Cosmetic Crate (#4743, cosmetic-crate.md): cream slats in a coral frame, a big coat
#                                hanger standing on the lid. A picture only (PICTURE_ONLY, buy_art.py): it opens in the
#                                Crates window and never stands in the world, so no model goes to the game
CRATE = "CleanACat_Prop_Crate%s"
LOOKS = {
    "Bubble": {"frame": "spa_sky", "slat": "spa_cream", "panel": "offwhite", "coin": "pearl", "paw": "spa_sky"},
    "Garden": {"frame": "spa_mint", "slat": "wood_light", "panel": "spa_cream", "coin": "pastel_butter",
               "paw": "leaf_green"},
    "Royal": {"frame": "velvet_lilac", "slat": "pastel_lilac", "panel": "spa_cream", "coin": "gold_mid",
              "paw": "gold_dark", "trim": True},
    "Star": {"frame": "gold_mid", "slat": "galaxy_blue", "panel": "pastel_butter", "coin": "gold_light",
             "paw": "gold_dark", "trim": True, "dark": "night_sky"},
    "Snow": {"frame": "spa_sky", "slat": "offwhite", "panel": "tile_sky", "coin": "offwhite", "paw": "bow_sky"},
    "Cosmetic": {"frame": "neon_pink", "slat": "spa_cream", "panel": "spa_cream", "coin": "gold_light",
                 "paw": "gold_dark"},
}
PICTURE_ONLY = ("Cosmetic",)
EXPORTED = [k for k in LOOKS if k not in PICTURE_ONLY]
for _k in EXPORTED:
    rbx_export.MODEL_PROPS["_Crate" + _k] = {"ModelStreamingMode": "Atomic"}


def _flower(b, x, y, z, petal, r=0.17):
    """A five petal flower lying flat at (x, y, z): petals round a butter middle."""
    for i in range(5):
        a = math.radians(72 * i + 18)
        b.sphere((x + r * math.cos(a), y + r * math.sin(a), z + 0.05), r * 0.62, petal, segments=6, rings=4,
                 scale=(1, 1, 0.5))
    b.sphere((x, y, z + 0.08), r * 0.5, "pastel_butter", segments=6, rings=4, scale=(1, 1, 0.7))


def _snowflake(b, c, r, sw, up=None, t=0.08):
    """A six armed snowflake at c, lying flat (`up` stands it up): three bars through the middle and a V near each
    arm's end, each bar a hair thicker than the last so no two share a face."""
    R = up if up is not None else Matrix.Identity(3)
    c, w = Vector(c), r * 0.2
    for k in range(3):
        b.box(tuple(c), (2 * r, w, t + 0.01 * k), sw, bevel=False,
              rot=R @ Matrix.Rotation(math.radians(60 * k), 3, "Z"))
    for k in range(6):
        a = math.radians(60 * k)
        at = c + R @ Vector((r * 0.62 * math.cos(a), r * 0.62 * math.sin(a), 0.0))
        for s in (-1, 1):
            a2 = a + s * math.radians(50)
            b.box(tuple(at + R @ Vector((r * 0.14 * math.cos(a2), r * 0.14 * math.sin(a2), 0.0))),
                  (r * 0.42, w * 0.8, t + 0.035 + 0.005 * (s > 0)), sw, bevel=False,
                  rot=R @ Matrix.Rotation(a2, 3, "Z"))


def _hanger(b, c, w, t, sw):
    """A coat hanger standing at c, the middle of its bottom bar, w wide and t thick: two shoulders sloping down from
    the neck, the bar under them, round ends and a hook that opens to the left."""
    c = Vector(c)
    neck, end = Vector((0, 0, w * 0.4)), Vector((w / 2, 0, w * 0.06))

    def bar(p, q, r):
        d = q - p
        b.cyl(c + (p + q) / 2, r, d.length, sw, segments=8, bevel=False,
              rot=Matrix.Rotation(math.atan2(d.x, d.z), 3, "Y"))

    for sx in (-1, 1):
        e = Vector((sx * end.x, 0, end.z))
        bar(neck, e, t * 0.62)
        b.sphere(c + e, t * 0.66, sw, segments=8, rings=6)
    b.sphere(c + neck, t * 0.7, sw, segments=8, rings=6)
    bar(Vector((-end.x, 0, end.z)), end, t * 0.5)
    r = w * 0.15                                                        # the hook: up from the neck, round and open
    mid = neck + Vector((0, 0, t * 0.6 + 2 * r))
    pts = [neck] + [mid + Vector((r * math.sin(math.radians(a)), 0, -r * math.cos(math.radians(a))))
                    for a in range(0, 256, 25)]
    for p, q in zip(pts, pts[1:]):
        bar(p, q, t * 0.45)
        b.sphere(c + q, t * 0.45, sw, segments=8, rings=6)


def _topper(b, kind):
    """What stands on the lid of crate `kind`, in the lid's frame (the hinge line is y 0, the lid's top LID_T + 0.07
    on the cream panel)."""
    top = LID_T + 0.07
    mid = -D / 2
    if kind == "Bubble":
        for x, y, r, sw in ((-0.2, mid + 0.05, 0.34, "bubble"), (0.36, mid - 0.12, 0.24, "pastel_sky"),
                            (0.12, mid + 0.42, 0.17, "offwhite")):
            b.sphere((x, y, top + r * 0.82), r, sw, segments=12, rings=8)
            b.sphere((x - r * 0.42, y - r * 0.5, top + r * 1.3), r * 0.2, "offwhite", segments=6, rings=4)  # a glint
    elif kind == "Garden":
        for x, y, sw in ((-0.38, mid - 0.1, "spa_bubblegum"), (0.34, mid - 0.24, "pastel_lilac"),
                         (0.1, mid + 0.36, "offwhite")):
            _flower(b, x, y, top - 0.02, sw)
        for x, y, t in ((-0.02, mid - 0.42, 30), (0.5, mid + 0.22, -50), (-0.46, mid + 0.4, 110)):
            b.sphere((x, y, top + 0.03), 0.17, "leaf_green", segments=8, rings=5, scale=(1.5, 0.6, 0.3),
                     rot=(math.radians(t), "Z"))
    elif kind == "Royal":
        r = 0.36
        b.ring((0, mid, top + 0.11), r, 0.07, 0.22, "gold_mid", segments=12, bevel=False)                 # the band
        for i in range(6):
            a = math.radians(60 * i)
            x, y = r * math.cos(a), mid + r * math.sin(a)
            b.pyramid((x, y, top + 0.21), 0.2, 0.3, "gold_mid", rot=Matrix.Rotation(a, 3, "Z"))            # a point
            b.sphere((x, y, top + 0.54), 0.065, "gold_light", segments=6, rings=4)
        for i, sw in enumerate(("rarity_epic", "spa_bubblegum", "spa_sky")):                             # the gems
            a = math.radians(-90 + 60 * (i - 1))
            b.ico((r * 1.06 * math.cos(a), mid + r * 1.06 * math.sin(a), top + 0.11), 0.075, sw)
        b.sphere((0, mid, top + 0.1), r - 0.06, "royal_berry", segments=10, rings=5, scale=(1, 1, 0.5))    # the cap
    elif kind == "Snow":
        for x, y, rx, ry, h in ((-0.6, mid - 0.45, 0.34, 0.26, 0.16), (0.58, mid + 0.4, 0.3, 0.24, 0.13),
                                (0.62, mid - 0.5, 0.2, 0.17, 0.1), (-0.5, mid + 0.48, 0.22, 0.18, 0.11)):
            b.sphere((x, y, top - 0.02), 1.0, "offwhite", segments=8, rings=5, scale=(rx, ry, h))       # snow drifts
        b.cyl_base((0, mid, top - 0.01), 0.24, 0.1, "tile_sky", segments=12, bevel=False)              # its foot
        _snowflake(b, (0, mid, top + 0.56), 0.5, "offwhite",
                   up=Matrix.Rotation(math.radians(90), 3, "X") @ Matrix.Rotation(math.radians(90), 3, "Z"))   # an arm down into its foot
        b.ico((0, mid - 0.04, top + 0.56), 0.11, "spa_sky")                                             # its heart
    elif kind == "Cosmetic":
        b.box_base((0, mid, top - 0.01), (1.7, 0.42, 0.09), "gold_dark")                               # its rail
        _hanger(b, (0, mid, top + 0.12), 1.56, 0.17, "gold_mid")
    elif kind == "Star":
        for x, y in ((-0.62, mid - 0.5), (0.66, mid - 0.42), (0.5, mid + 0.52), (-0.56, mid + 0.44)):
            b.star((x, y, top + 0.03), 0.15, 0.07, 0.06, "gold_light")
        b.cyl_base((0, mid, top - 0.01), 0.3, 0.09, "gold_dark", segments=12, bevel=False)                # the star's foot
        b.star((0, mid, top + 0.47), 0.56, 0.25, 0.2, "gold_light", rot=(math.radians(90), "X"))        # the big star


def _lid(gift=False, kind=None):
    """The lid, built from the hinge line (the origin): it reaches forward along -y and lies a hair over the rim. The
    gift crate's lid has a gold ribbon cross and a bow where the ears are."""
    b = Builder()
    look = LOOKS.get(kind, {})
    frame = GIFT_FRAME if gift else look.get("frame", FRAME)
    ln = D + LID_OVER
    b.box_base((0, -ln / 2, 0.004), (W + 2 * LID_OVER, ln, LID_T), frame)
    b.box_base((0, -D / 2, LID_T), (W - 0.5, D - 0.5, 0.07), look.get("panel", "spa_cream"))   # a raised cream panel
    if look.get("trim"):                                                                # gold caps on the corners
        for sx in (1, -1):
            for y in (-0.13, -ln + 0.13):
                b.box_base((sx * (W / 2 + LID_OVER - 0.12), y, 0.0), (0.3, 0.3, LID_T + 0.03), "gold_light")
    if kind:
        _topper(b, kind)
    if kind == "Garden":                                                                # two leaves for ears
        for sx in (1, -1):
            b.sphere((sx * EAR_X, EAR_Y + 0.02, LID_T + 0.3), 0.3, "leaf_green", segments=8, rings=6,
                     scale=(0.9, 0.3, 1.25), rot=(math.radians(-16 * sx), "Y"))
            b.box((sx * EAR_X, EAR_Y - 0.075, LID_T + 0.3), (0.035, 0.03, 0.5), "leaf_dark", bevel=False,
                  rot=(math.radians(-16 * sx), "Y"))
    elif kind == "Star":
        pass                                                                            # the big star has the ears' place
    elif gift:                                                                            # the ribbon cross and the bow
        b.box_base((0, -ln / 2, 0.012), (0.34, ln + 0.03, LID_T + 0.088), RIBBON, bevel=False)
        b.box_base((0, -D / 2, 0.016), (W + 2 * LID_OVER + 0.03, 0.34, LID_T + 0.088), RIBBON, bevel=False)
        _gift_bow(b, 0, -D / 2, LID_T + 0.1)
    else:
        for sx in (1, -1):                                                              # the ears, tipped out a little
            tilt = Matrix.Rotation(math.radians(-10 * sx), 3, "Y")
            b.pyramid((sx * EAR_X, EAR_Y, LID_T + 0.02), EAR[0], EAR[1], frame, rot=tilt)
            b.pyramid((sx * EAR_X, EAR_Y - 0.17, LID_T + 0.03), EAR[0] * 0.56, EAR[1] * 0.62, "spa_bubblegum", rot=tilt)
    # the latch: a lilac tongue down the front with a gold paw medallion on it
    y = -D - 0.02 - 0.04
    b.box((0, y, -0.13), (0.8, 0.08, 0.56), frame)
    b.cyl((0, y - 0.05, -0.14), 0.31, 0.05, look.get("coin", GOLD), segments=12, rot=(math.radians(90), "X"),
          bevel=False)
    _paw(b, y - 0.085, -0.15, look.get("paw", "gold_dark"), 1.35)
    return b


def build_pet_crate(mat, gift=False, kind=None):
    name, frame_sw, slat_sw = (GIFT_NAME, GIFT_FRAME, GIFT_SLAT) if gift else (NAME, FRAME, SLAT)
    look = LOOKS.get(kind, {})
    if kind:
        name, frame_sw, slat_sw = CRATE % kind, look["frame"], look["slat"]
    DARK = look.get("dark", globals()["DARK"])
    b = Builder()
    b.box_base((0, 0, 0.012), (W - 0.1, D - 0.1, 0.088), DARK, bevel=False)              # the floor
    b.box_base((0, 0, 0.1), (W - 2 * WALL - 0.24, D - 2 * WALL - 0.24, SEAT - 0.1), "spa_bubblegum")   # the cushion
    zone = H - RAIL_LO - RAIL_HI                                                        # what the slats share
    slat_h = (zone - GAP * (SLATS + 1)) / SLATS
    for sy in (1, -1):                                                                  # front and back
        y = sy * (D / 2 - WALL_IN - WALL / 2)
        b.box_base((0, y, 0.02), (W - 2 * WALL_IN - 0.02, WALL, H - 0.03), DARK, bevel=False)
        for i in range(SLATS):
            z = RAIL_LO + GAP + i * (slat_h + GAP)
            b.box_base((0, sy * (D / 2 - 0.04), z), (W - 2 * POST, 0.06, slat_h), slat_sw, bevel=False)
        b.box_base((0, sy * (D / 2 - 0.04), 0.006), (W - 2 * POST, 0.07, RAIL_LO - 0.006), frame_sw, bevel=False)
        b.box_base((0, sy * (D / 2 - 0.04), H - RAIL_HI), (W - 2 * POST, 0.07, RAIL_HI), frame_sw, bevel=False)
    for sx in (1, -1):                                                                  # the two sides
        x = sx * (W / 2 - WALL_IN - WALL / 2)
        b.box_base((x, 0, 0.03), (WALL, D - 2 * WALL_IN - 2 * WALL - 0.004, H - 0.05), DARK, bevel=False)
        for i in range(SLATS):
            z = RAIL_LO + GAP + i * (slat_h + GAP)
            b.box_base((sx * (W / 2 - 0.04), 0, z), (0.06, D - 2 * POST, slat_h), slat_sw, bevel=False)
        b.box_base((sx * (W / 2 - 0.04), 0, 0.006), (0.07, D - 2 * POST, RAIL_LO - 0.006), frame_sw, bevel=False)
        b.box_base((sx * (W / 2 - 0.04), 0, H - RAIL_HI), (0.07, D - 2 * POST, RAIL_HI), frame_sw, bevel=False)
        zc = RAIL_LO + GAP + slat_h + GAP + slat_h / 2
        if gift:                                        # the gift ribbon runs down each side, under the lid's band
            b.box_base((sx * (W / 2 + 0.005), 0, 0.01), (0.1, 0.34, H - 0.047), RIBBON, bevel=False)
        elif kind == "Garden":                          # a flower on each side
            fx = sx * (W / 2 + 0.01)
            for i in range(5):
                a = math.radians(72 * i + 18)
                b.sphere((fx + sx * 0.04, 0.2 * math.cos(a), zc + 0.2 * math.sin(a)), 0.125, "spa_bubblegum",
                         segments=6, rings=4, scale=(0.5, 1, 1))
            b.sphere((fx + sx * 0.07, 0, zc), 0.1, "pastel_butter", segments=6, rings=4, scale=(0.7, 1, 1))
        elif kind == "Snow":                            # a snowflake on each side
            up = Matrix.Rotation(math.radians(90), 3, "Z") @ Matrix.Rotation(math.radians(90), 3, "X")
            _snowflake(b, (sx * (W / 2 + 0.012), 0, zc), 0.24, "bow_sky", up=up, t=0.05)
        elif kind == "Star":                            # three little stars down each side
            up = Matrix.Rotation(math.radians(90), 3, "Z") @ Matrix.Rotation(math.radians(90), 3, "X")
            for dy, dz, r in ((-0.4, 0.3, 0.13), (0.1, -0.05, 0.17), (0.45, 0.32, 0.1)):
                b.star((sx * (W / 2 - 0.005), dy, zc + dz), r, r * 0.46, 0.05, "gold_light", rot=up)
        else:                                           # a cream grip over the middle slat
            b.box((sx * (W / 2 + 0.02), 0, zc), (0.08, 0.7, 0.14), "spa_cream")
        for sx2 in (1, -1):                                                             # the four corner posts
            z0 = 0.05 if look.get("trim") else 0.0     # a trimmed crate's posts stand in their gold feet
            b.box_base((sx * (W / 2 - POST / 2), sx2 * (D / 2 - POST / 2), z0), (POST, POST, H - 0.006 - z0), frame_sw)
    for sx in (1, -1):                                                                  # two gold hinges at the back
        b.cyl((sx * 0.62, D / 2 + 0.035, H - 0.02), 0.07, 0.34, GOLD, segments=8, rot=(math.radians(90), "Y"),
              bevel=False)
    if look.get("trim"):                                                                # gold feet under the posts
        for sx in (1, -1):
            for sy in (1, -1):
                b.box_base((sx * (W / 2 - POST / 2), sy * (D / 2 - POST / 2), 0.0), (POST + 0.09, POST + 0.09, 0.2),
                           "gold_light")
    main = _tris(b.finalize(name, mat))

    lid = _tris(_lid(gift, kind).finalize(name + "_Lid_Swing", mat, location=(0, D / 2, H)))

    s = Builder()                                                                       # the front plate
    zc = RAIL_LO + GAP + slat_h + GAP + slat_h / 2
    s.box((0, -D / 2 + 0.005, zc - 0.12), (1.2, 0.05, 0.46), "spa_cream", bevel=False)
    screen = s.finalize(name + "_Screen", mat, bevel=0)
    if kind == "Star":                                  # two lit stars on the front, either side of the plate
        g = Builder()
        for sx in (1, -1):
            g.star((sx * 0.8, -D / 2 + 0.02, zc - 0.12), 0.15, 0.065, 0.05, "gold_light", rot=(math.radians(90), "X"))
        return [main, lid, screen, _tris(g.finalize(name + "_Glow", mat))]
    return [main, lid, screen]


def pet_crate_rbx_extras(name=NAME):
    return {"attachments": [(name, "PetSeat", Matrix.Translation((0.0, 0.0, SEAT))),
                            (name, "Burst", Matrix.Translation((0.0, 0.0, H + 0.3))),
                            (name, "Odds", Matrix.Translation((0.0, -D / 2, H + 1.6)))],
            "attributes": {"LidOpenDegrees": {"Float64": LID_OPEN}, "CatScale": {"Float64": CAT_SCALE}}}


# -- the gift crate (#859) -----------------------------------------------------------------------------------------------
# Derek, 2026-11-26: "for the group reward maybe make it a crate to open so that people can pull something from it".
# `CleanACat_Prop_GiftCrate` is the pet crate wrapped as a present: the gift stand's pink frame with cream slats, a gold
# ribbon down both sides and in a cross over the lid, and a gold bow on the lid where the pet crate has its ears. The
# same size, pivot, lid hinge, Attachments and attributes as the pet crate, so the game opens it the same way.
rbx_export.MODEL_PROPS["_GiftCrate"] = {"ModelStreamingMode": "Atomic"}


def build_gift_crate(mat):
    return build_pet_crate(mat, gift=True)


ASSETS = {NAME: (build_pet_crate, 900), GIFT_NAME: (build_gift_crate, 1600)}
EXTRAS = {NAME: pet_crate_rbx_extras, GIFT_NAME: lambda: pet_crate_rbx_extras(GIFT_NAME)}
for _k in EXPORTED:
    ASSETS[CRATE % _k] = ((lambda mat, _k=_k: build_pet_crate(mat, kind=_k)), 2400)
    EXTRAS[CRATE % _k] = (lambda _k=_k: pet_crate_rbx_extras(CRATE % _k))
