"""The stations of Bubble Square (#2049, #2050, #2052; Design's town-map.md and christmas-bells.md).

Each stands at its `Spot_<Station>` on CleanACat_Area_TownRing with its front (-Y here, the LookVector in Roblox)
toward the fountain. Pivot: the middle of the footprint on the ground. Props are walk-through unless named `_Wall`.

  CleanACat_Prop_Leaderboards  three boards side by side, the outer two turned 15 degrees in, each a caramel frame
                               on two posts with a cream `Screen` part (child Models `_Board1_Screen` to
                               `_Board3_Screen`) and a big picture on top: a sponge (washers), the Index book
                               (collectors), a spa front with a gold star (best spa). Attachments Board1 to Board3 in
                               front of each screen's middle.
  CleanACat_Prop_TravelStall   a caramel cart on four wheels under a lilac and white striped roof, a grey seller cat
                               with a lilac neckerchief behind the counter, three coloured cushions on the counter
                               where the game puts the three items (Attachments Slot1 to Slot3, left to right for a
                               player facing it), a cream `Screen` board under the roof's front for the restock clock
                               and two warm lanterns. Attachments Prompt and Stand.
  CleanACat_Prop_EventBooth    a cream booth with a sky back wall, a silver cat keeper (issue 2323: our own standing
                               cat in a bubblegum smock on a step behind the counter, waving; stand_cats.py; its
                               pieces `_Keeper_Head`, `_Keeper_Tail` ... jointed like any cat) and a big framed `Screen` on
                               top (the event's picture, or the next event's out of season). Two looks, each in child
                               Models whose names say which: `_Plain_Roof` and `_Plain_Decor` (a mint and cream
                               canopy, pastel bunting) and `_Christmas_Roof`, `_Christmas_Decor`, `_Christmas_Glow`
                               and `_Christmas_Bell` (a red and white canopy, a garland with bows, candy cane posts,
                               the keeper's Santa hat, twinkling bulbs and a big gold bell). Each of those Models has
                               the attribute Look ("Plain" or "Christmas"); the game shows one look's Models and hides
                               the other's. `_Christmas_Glow` has Twinkle = true (Motion-FX), `_Christmas_Bell` has
                               Swing = true. Attachments Prompt, Stand and Bell (the bell's hanging point).
"""

import math

from mathutils import Matrix, Vector

import common
import rbx_export
import stand_cats
from common import Builder
from stations import _tris

BOARDS = "CleanACat_Prop_Leaderboards"
STALL = "CleanACat_Prop_TravelStall"
BOOTH = "CleanACat_Prop_EventBooth"
MAILBOX = "CleanACat_Prop_FeedbackMailbox"
for _sfx in ("_Leaderboards", "_TravelStall", "_EventBooth", "_FeedbackMailbox"):
    rbx_export.MODEL_PROPS[_sfx] = {"ModelStreamingMode": "Atomic"}


def _place(ob, x, y, turn_deg):
    """Turn a finished object about Z and move it, baking the move into its mesh and its parts."""
    ob.matrix_world = Matrix.Translation((x, y, 0.0)) @ Matrix.Rotation(math.radians(turn_deg), 4, "Z")
    common.bake_transform(ob)
    return ob


def _xf(x, y, turn_deg, lx, ly, lz):
    t = math.radians(turn_deg)
    return (x + lx * math.cos(t) - ly * math.sin(t), y + lx * math.sin(t) + ly * math.cos(t), lz)


# -- the leaderboards (#2049) -----------------------------------------------------------------------------------------
B_W, B_H, B_Z0 = 7.8, 9.4, 2.6     # a board's frame: width, height, bottom
B_Y = 0.3                          # the frame's middle, front face at B_Y - 0.25
SCREEN = (7.0, 8.6)
BOARD_AT = ((-8.6, 1.2, 15.0), (0.0, 0.0, 0.0), (8.6, 1.2, -15.0))   # (x, y, turn): the outer two turned in
TOP_Z = B_Z0 + B_H                 # 12.0: the pictures stand on the frames' tops
FRONT = B_Y - 0.25


def _board_frame(b):
    b.box_base((0, B_Y, -0.05), (B_W + 0.6, 1.6, 0.35), "spa_cream", bevel=False)                 # its foot
    for sx in (1, -1):
        b.box_base((sx * 3.5, B_Y, 0.1), (0.6, 0.6, TOP_Z - 0.2), "caramel_wood", bevel=False)     # two posts
    b.box_base((0, B_Y, B_Z0), (B_W, 0.5, B_H), "caramel_wood", bevel=False)                    # the frame


def _sponge(b):
    b.box_base((0, B_Y, TOP_Z), (4.2, 1.8, 2.6), "pastel_butter", bevel=False)
    fy = B_Y - 0.9
    for x, z, r in ((-1.3, TOP_Z + 0.8, 0.3), (-0.2, TOP_Z + 1.6, 0.22), (0.9, TOP_Z + 0.7, 0.34),
                    (1.5, TOP_Z + 1.8, 0.2), (-1.5, TOP_Z + 1.9, 0.18)):
        b.cyl((x, fy - 0.02, z), r, 0.08 + 0.004 * int(10 * r), "fur_sand", segments=10, bevel=False,
              rot=(math.pi / 2, "X"))
    for i, x in enumerate((-1.5, -0.5, 0.5, 1.5)):
        b.sphere((x, B_Y - 0.1 * (i % 2), TOP_Z + 2.5 + 0.05 * i), 0.75 - 0.03 * i, "foam", segments=10, rings=6)
    b.sphere((2.0, B_Y - 0.15, TOP_Z + 3.35), 0.5, "bubble", segments=10, rings=6)


def _book(b):
    b.box_base((0.1, B_Y, TOP_Z), (3.4, 1.2, 4.2), "aurora_violet", bevel=False)                  # the cover
    b.box_base((-1.65, B_Y, TOP_Z - 0.02), (0.42, 1.26, 4.26), "coat_lilac_light", bevel=False)  # the spine
    b.box_base((1.72, B_Y + 0.02, TOP_Z + 0.15), (0.3, 1.0, 3.9), "spa_cream", bevel=False)       # the pages
    fy = B_Y - 0.6
    for sx in (1, -1):                                                                            # the cat's ears
        b.box((0.1 + sx * 0.62, fy - 0.025, TOP_Z + 2.85), (0.62, 0.06, 0.62), "offwhite", bevel=False,
              rot=Matrix.Rotation(math.radians(45), 3, "Y"))
        b.box((0.1 + sx * 0.62, fy - 0.07, TOP_Z + 2.8), (0.3, 0.04, 0.3), "spa_bubblegum", bevel=False,
              rot=Matrix.Rotation(math.radians(45), 3, "Y"))
    b.cyl((0.1, fy - 0.05, TOP_Z + 2.05), 1.0, 0.1, "offwhite", segments=14, bevel=False, rot=(math.pi / 2, "X"))
    for sx in (1, -1):
        b.box((0.1 + sx * 0.38, fy - 0.12, TOP_Z + 2.15), (0.22, 0.06, 0.34), "fur_ink", bevel=False)   # eyes
    b.box((0.1, fy - 0.12, TOP_Z + 1.75), (0.22, 0.06, 0.14), "spa_bubblegum", bevel=False)            # nose
    b.box_base((0.9, fy + 0.05, TOP_Z - 0.75), (0.45, 0.06, 0.8), "spa_bubblegum", bevel=False)        # the ribbon
    b.star((1.45, fy - 0.02, TOP_Z + 3.9), 0.6, 0.22, 0.12, "sparkle", points=4, rot=(math.pi / 2, "X"))


def _spa_front(b):
    b.box_base((0, B_Y, TOP_Z), (4.4, 1.4, 2.8), "spa_bubblegum", bevel=False)                     # the wall
    b.box_base((0, B_Y - 0.05, TOP_Z + 2.78), (4.8, 1.6, 0.3), "spa_cream", bevel=False)           # the roof edge
    fy = B_Y - 0.7
    b.box((0, fy - 0.03, TOP_Z + 0.95), (1.1, 0.06, 1.9), "spa_mint", bevel=False)                 # the door
    for sx in (1, -1):
        b.box((sx * 1.45, fy - 0.03, TOP_Z + 1.4), (1.0, 0.06, 0.9), "pastel_sky", bevel=False)    # windows
        b.box((sx * 1.45, fy - 0.05, TOP_Z + 1.4), (1.2, 0.03, 1.1), "offwhite", bevel=False)      # their frames
    for i in range(5):                                                                             # the awning
        b.box((-1.6 + 0.8 * i, fy - 0.35, TOP_Z + 2.25 + 0.003 * (i % 2)), (0.8 + 0.004 * (i % 2), 0.8, 0.12),
              "spa_mint" if i % 2 == 0 else "offwhite", bevel=False, rot=(math.radians(-25), "X"))
    b.star((0, B_Y - 0.1, TOP_Z + 3.82), 0.95, 0.42, 0.3, "gold_mid", rot=(math.pi / 2, "X"))


def build_leaderboards(mat):
    objs = []
    for i, ((x, y, turn), topper) in enumerate(zip(BOARD_AT, (_sponge, _book, _spa_front)), start=1):
        b = Builder()
        _board_frame(b)
        topper(b)
        objs.append(_place(_tris(b.finalize(BOARDS + (f"_Board{i}" if i > 1 else ""), mat, bevel=0)), x, y, turn))
        s = Builder()
        s.box((0, FRONT - 0.03, B_Z0 + B_H / 2), (SCREEN[0], 0.06, SCREEN[1]), "offwhite", bevel=False)
        objs.append(_place(s.finalize(BOARDS + f"_Board{i}_Screen", mat, bevel=0), x, y, turn))
    return objs


def leaderboards_rbx_extras():
    atts = []
    for i, (x, y, turn) in enumerate(BOARD_AT, start=1):
        px, py, pz = _xf(x, y, turn, 0.0, FRONT - 0.3, B_Z0 + B_H / 2)
        atts.append((BOARDS, f"Board{i}", Matrix.Translation((px, py, pz)) @ Matrix.Rotation(math.radians(turn), 4, "Z")))
    return {"attachments": atts, "attributes": {"Boards": {"Float64": 3}}}


# -- the travelling stall (#2050) ------------------------------------------------------------------------------------
C_W, C_D, C_Z0, C_TOP = 7.0, 3.0, 1.2, 3.6     # the cart's body and its counter top's top
SLOT_X = (-2.3, 0.0, 2.3)
SLOT_COLOURS = ("spa_bubblegum", "spa_mint", "spa_sky")
ROOF_Z = 7.4


def _wheel(b, x, y):
    r = 1.3
    b.cyl((x, y, r), r, 0.26, "dark_wood", segments=14, bevel=False, rot=(math.pi / 2, "X"))         # the tyre
    b.cyl((x, y, r), r - 0.25, 0.32, "wood_light", segments=14, bevel=False, rot=(math.pi / 2, "X"))
    for k in range(2):                                                                             # the spokes
        b.box((x, y - 0.18 * (1 if y < 0 else -1), r), (2 * r - 0.6, 0.06 + 0.004 * k, 0.18), "caramel_wood",
              bevel=False, rot=Matrix.Rotation(math.radians(90 * k + 45), 3, "Y"))
    b.cyl((x, y - 0.2 * (1 if y < 0 else -1), r), 0.3, 0.12, "gold_mid", segments=10, bevel=False,
          rot=(math.pi / 2, "X"))


def _cart(b):
    b.box_base((0, 0, C_Z0), (C_W, C_D, C_TOP - 0.2 - C_Z0), "caramel_wood", bevel=False)            # the body
    b.box_base((0, -0.05, C_TOP - 0.21), (C_W + 0.6, C_D + 0.5, 0.22), "offwhite", bevel=False)      # the counter
    for x, sw in zip(SLOT_X, SLOT_COLOURS):                                                          # a panel each
        b.box((x, -C_D / 2 - 0.03, (C_Z0 + C_TOP - 0.2) / 2), (2.0, 0.06, 1.5), sw, bevel=False)
        b.cyl_base((x, -0.4, C_TOP), 0.85, 0.22, sw, segments=14, bevel=False)                       # its cushion
    for sx in (1, -1):
        for sy in (1, -1):
            _wheel(b, sx * 2.6, sy * (C_D / 2 + 0.25))
    for sx in (1, -1):                                                                               # the handles
        b.box((C_W / 2 + 1.0, sx * 0.9, C_Z0 + 0.6), (2.4, 0.22, 0.22), "dark_wood", bevel=False,
              rot=Matrix.Rotation(math.radians(-14), 3, "Y"))
    for sx in (1, -1):                                                                               # roof posts
        for sy in (1, -1):
            b.box_base((sx * (C_W / 2 - 0.15), sy * (C_D / 2 - 0.15) - 0.2, C_TOP - 0.02), (0.22, 0.22,
                       ROOF_Z - C_TOP + 0.3), "caramel_wood", bevel=False)
    n = 7
    w = (C_W + 1.2) / n
    for i in range(n):                                                                               # the roof
        b.box((-(C_W + 1.2) / 2 + w * (i + 0.5), -0.3, ROOF_Z + 0.35 + 0.004 * (i % 2)),
              (w + 0.004 * (i % 2), C_D + 1.6, 0.22 + 0.03 * (i % 2)), "pastel_lilac" if i % 2 == 0 else "offwhite",
              bevel=False, rot=(math.radians(10), "X"))
    for i in range(n):                                                                               # its valance
        b.box((-(C_W + 1.2) / 2 + w * (i + 0.5), -C_D / 2 - 1.05, ROOF_Z - 0.05 - 0.004 * (i % 2)),
              (w - 0.1, 0.1, 0.55), "offwhite" if i % 2 == 0 else "pastel_lilac", bevel=False)
    # the board for the restock clock, hanging from the roof's front on two cords
    for sx in (1, -1):
        b.box((sx * 0.9, -C_D / 2 - 0.95, ROOF_Z - 0.6), (0.06, 0.06, 0.8), "fur_ink", bevel=False)
    b.box((0, -C_D / 2 - 0.95, ROOF_Z - 1.35), (2.6, 0.14, 1.0), "caramel_wood", bevel=False)


def _seller(b):
    """A grey cat behind the counter, standing on the ground, paws on the counter, a lilac neckerchief."""
    ky, kz = C_D / 2 + 0.6, C_TOP
    b.box_base((0.0, ky, 0.0), (1.2, 0.9, kz + 0.6), "fur_grey", bevel=False)                        # body
    b.box_base((0.0, ky - 0.15, kz + 0.55), (1.45, 1.15, 1.1), "fur_grey", bevel=False)              # head
    for sx in (1, -1):
        b.pyramid((sx * 0.46, ky - 0.1, kz + 1.63), 0.46, 0.44, "fur_grey")                         # ears
        b.box((sx * 0.32, ky - 0.75, kz + 1.15), (0.17, 0.05, 0.26), "fur_ink", bevel=False)        # eyes
        b.box_base((sx * 0.32, C_D / 2 - 0.1, C_TOP + 0.01), (0.34, 0.6, 0.2), "fur_grey", bevel=False)   # paws
    b.box((0.0, ky - 0.75, kz + 0.9), (0.16, 0.06, 0.1), "nose_bubblegum", bevel=False)              # nose
    b.box((0.0, ky - 0.47, kz + 0.48), (1.0, 0.1, 0.5), "pastel_lilac", bevel=False,
          rot=Matrix.Rotation(math.radians(45), 3, "Y"))                                             # neckerchief
    for sx in (1, -1):                                                                               # stripes
        b.box((sx * 0.4, ky - 0.73, kz + 1.48), (0.1, 0.04, 0.26), "fur_charcoal", bevel=False)


def _stall_glow(b):
    for sx in (1, -1):
        b.box((sx * (C_W / 2 + 0.25), -C_D / 2 - 0.6, ROOF_Z - 0.75), (0.5, 0.5, 0.65), "lamp_warm", bevel=False)


def _stall_lantern_frames(b):
    for sx in (1, -1):
        x = sx * (C_W / 2 + 0.25)
        b.box((x, -C_D / 2 - 0.6, ROOF_Z - 0.3), (0.06, 0.06, 0.4), "fur_ink", bevel=False)
        b.box((x, -C_D / 2 - 0.6, ROOF_Z - 0.4), (0.62, 0.62, 0.12), "fur_charcoal", bevel=False)
        b.box((x, -C_D / 2 - 0.6, ROOF_Z - 1.1), (0.58, 0.58, 0.1), "fur_charcoal", bevel=False)


def build_travel_stall(mat):
    b = Builder()
    _cart(b)
    _seller(b)
    _stall_lantern_frames(b)
    main = _tris(b.finalize(STALL, mat, bevel=0))
    s = Builder()
    s.box((0, -C_D / 2 - 1.035, ROOF_Z - 1.35), (2.3, 0.04, 0.8), "offwhite", bevel=False)
    g = Builder()
    _stall_glow(g)
    return [main, s.finalize(STALL + "_Screen", mat, bevel=0), g.finalize(STALL + "_Glow", mat, bevel=0)]


def travel_stall_rbx_extras():
    atts = [(STALL, f"Slot{i}", Matrix.Translation((x, -0.4, C_TOP + 0.22))) for i, x in enumerate(SLOT_X, start=1)]
    atts += [(STALL, "Prompt", Matrix.Translation((0.0, -C_D / 2 - 0.6, C_TOP))),
             (STALL, "Stand", Matrix.Translation((0.0, -C_D / 2 - 3.5, 0.0)))]
    return {"attachments": atts, "attributes": {"Slots": {"Float64": 3}}}


# -- the event booth (#2052) -----------------------------------------------------------------------------------------
E_W, E_D, E_TOP = 8.0, 2.4, 3.4       # the counter
E_BACK = E_D / 2 + 1.9                # the back wall's middle
E_ROOF = 7.6
SIGN_Z = (9.2, 12.6)
BELL_X = -1.8                         # the bell hangs left of the middle, the keeper stands right
# the keeper (issue 2323): our own standing cat on a step behind the counter (stand_cats.py), a silver cat in a
# bubblegum smock, waving with the paw away from the bell
KEEPER = dict(rarity="Common", pattern="solid", fur="fur_silver", second="fur_silver", eyes="eye_sky",
              muzzle="fur_white", socks="fur_white", eye_k=1.08, smock=("spa_bubblegum", "spa_cream"), scale=1.8)
KEEPER_X = 1.6


def _keeper(mat):
    """The keeper's objects and the top of its head (for the Santa hat)."""
    return stand_cats.keeper(mat, BOOTH + "_Keeper", KEEPER, KEEPER_X, -0.05 + (E_D + 0.4) / 2, E_TOP, wave=1)


def _booth(b):
    b.box_base((0, 0, 0), (E_W, E_D, E_TOP - 0.2), "spa_cream", bevel=False)                          # counter body
    b.box_base((0, -0.05, E_TOP - 0.21), (E_W + 0.4, E_D + 0.4, 0.22), "offwhite", bevel=False)         # its top
    b.box((0, -E_D / 2 - 0.03, 1.5), (E_W - 1.2, 0.06, 1.8), "spa_sky", bevel=False)                    # a sky panel
    b.box_base((0, E_BACK, -0.02), (E_W + 0.8, 0.4, E_ROOF + 0.4), "spa_sky", bevel=False)               # back wall
    for sx in (1, -1):                                                                                 # front posts
        b.box_base((sx * (E_W / 2 + 0.1), -E_D / 2 + 0.1, E_TOP - 0.02), (0.3, 0.3, E_ROOF - E_TOP + 0.3), "caramel_wood",
                   bevel=False)
    # the sign on top of the back wall: a caramel frame round the Screen
    b.box_base((0, E_BACK + 0.05, E_ROOF + 0.35), (1.0, 0.3, SIGN_Z[0] - E_ROOF - 0.3), "caramel_wood", bevel=False)
    b.box_base((0, E_BACK, SIGN_Z[0]), (6.6, 0.5, SIGN_Z[1] - SIGN_Z[0]), "caramel_wood", bevel=False)


def _canopy(b, colours, lift=0.0, grow=0.0, n=8):
    w = (E_W + 1.4 + grow) / n
    for i in range(n):
        b.box((-(E_W + 1.4 + grow) / 2 + w * (i + 0.5), 0.2, E_ROOF + 0.35 + lift + 0.004 * (i % 2)),
              (w + 0.004 * (i % 2), E_D + 3.6 + grow, 0.22 + 0.03 * (i % 2)), colours[i % 2], bevel=False,
              rot=(math.radians(8), "X"))
    for i in range(n):                                                    # the scallops along the front edge
        b.box((-(E_W + 1.4 + grow) / 2 + w * (i + 0.5), -E_D / 2 - 1.55 - grow / 2, E_ROOF + lift - 0.05),
              (w - 0.12, 0.1, 0.5), colours[(i + 1) % 2], bevel=False)


def _plain_decor(b):
    """Pastel bunting from post to post under the canopy: flags on a cord."""
    y = -E_D / 2 - 0.05
    b.box((0, y, E_ROOF - 0.55), (E_W + 0.1, 0.05, 0.05), "fur_ink", bevel=False)
    n = 9
    for i in range(n):
        x = -E_W / 2 + 0.45 + (E_W - 0.9) * i / (n - 1)
        b.prism((x, y - 0.01 * (i % 2), E_ROOF - 0.95), [(-0.32, 0.38), (0.0, -0.4), (0.32, 0.38)], 0.06,
                ("spa_bubblegum", "pastel_butter", "spa_mint", "spa_sky")[i % 4], rot=(math.pi / 2, "X"))


def _christmas_decor(b, hat_at):
    # a green garland along the counter's front with red bows
    y = -E_D / 2 - 0.42
    for i in range(7):
        x = -E_W / 2 + 0.6 + (E_W - 1.2) * i / 6
        b.sphere((x, y, E_TOP - 0.35 - 0.12 * (i % 2)), 0.42, "leaf_dark", segments=8, rings=5)
        if i % 2 == 0:
            for sx in (1, -1):
                b.box((x + sx * 0.22, y - 0.38, E_TOP - 0.3), (0.36, 0.1, 0.26), "shirt_red", bevel=False,
                      rot=Matrix.Rotation(math.radians(sx * 25), 3, "Y"))
    # candy cane stripes wound round the front posts
    for sx in (1, -1):
        x = sx * (E_W / 2 + 0.1)
        for k in range(6):
            z = E_TOP + 0.4 + 0.65 * k
            b.box((x, -E_D / 2 + 0.1, z), (0.36, 0.36, 0.16), "shirt_red", bevel=False,
                  rot=Matrix.Rotation(math.radians(20), 3, "X"))
    _santa_hat(b, hat_at)


def _santa_hat(b, at):
    """The keeper's Santa hat between its ears, its band on the head's top and the point tipped over to the cat's
    right, away from the waving paw (issue 2323: it hung in the air over the old keeper's head)."""
    R = Matrix.Rotation(math.radians(-20), 3, "Y")
    b.cyl(at + R @ Vector((0, 0, 0.08)), 0.34, 0.2, "offwhite", segments=12, bevel=False, rot=R)          # the band
    b.cyl(at + R @ Vector((0, 0, 0.58)), 0.29, 0.8, "shirt_red", segments=12, bevel=False, rot=R, radius2=0.07)
    b.sphere(at + R @ Vector((0, 0, 1.0)), 0.14, "offwhite", segments=8, rings=5)                         # bobble


def _christmas_glow(b):
    """Bulbs in red, green and gold along the canopy's front edge (Neon, Twinkle)."""
    n = 11
    for i in range(n):
        x = -E_W / 2 - 0.4 + (E_W + 0.8) * i / (n - 1)
        b.box((x, -E_D / 2 - 1.66, E_ROOF - 0.42), (0.24, 0.24, 0.3), ("shirt_red", "fur_emerald", "gold_light")[i % 3],
              bevel=False)


def _christmas_bell(b):
    """The big gold bell, hanging from the canopy on the side away from the keeper."""
    z = E_ROOF - 0.6
    b.box((BELL_X, -E_D / 2 - 0.6, z), (0.06, 0.06, 0.6), "gold_dark", bevel=False)                   # its cord
    b.sphere((BELL_X, -E_D / 2 - 0.6, z - 0.75), 0.55, "gold_mid", segments=10, rings=6)
    b.cyl((BELL_X, -E_D / 2 - 0.6, z - 1.1), 0.62, 0.22, "gold_mid", segments=12, bevel=False)          # its lip
    b.sphere((BELL_X, -E_D / 2 - 0.6, z - 1.3), 0.16, "gold_dark", segments=8, rings=5)                # the clapper
    for sx in (1, -1):                                                                              # a red bow
        b.box((BELL_X + sx * 0.22, -E_D / 2 - 0.66 - 0.01 * sx, z - 0.2), (0.45, 0.1, 0.3), "shirt_red", bevel=False,
              rot=Matrix.Rotation(math.radians(sx * 25), 3, "Y"))


def build_event_booth(mat):
    kept, hat_at = _keeper(mat)
    objs = []
    b = Builder()
    _booth(b)
    objs.append(_tris(b.finalize(BOOTH, mat, bevel=0)))
    s = Builder()
    s.box((0, E_BACK - 0.28, (SIGN_Z[0] + SIGN_Z[1]) / 2), (6.0, 0.06, SIGN_Z[1] - SIGN_Z[0] - 0.6), "offwhite", bevel=False)
    objs.append(s.finalize(BOOTH + "_Screen", mat, bevel=0))
    for suffix, fn in (("_Plain_Roof", lambda q: _canopy(q, ("spa_mint", "spa_cream"))), ("_Plain_Decor", _plain_decor),
                       ("_Christmas_Roof", lambda q: _canopy(q, ("shirt_red", "offwhite"), lift=0.06, grow=0.1, n=9)),
                       ("_Christmas_Decor", lambda q: _christmas_decor(q, hat_at)), ("_Christmas_Glow", _christmas_glow),
                       ("_Christmas_Bell", _christmas_bell)):
        q = Builder()
        fn(q)
        objs.append(_tris(q.finalize(BOOTH + suffix, mat, bevel=0)))
    return objs + kept


def event_booth_rbx_extras():
    looks = {sfx: {"Look": look} for sfx, look in (("_Plain_Roof", "Plain"), ("_Plain_Decor", "Plain"),
                                                    ("_Christmas_Roof", "Christmas"), ("_Christmas_Decor", "Christmas"),
                                                    ("_Christmas_Glow", "Christmas"), ("_Christmas_Bell", "Christmas"))}
    looks["_Christmas_Glow"]["Twinkle"] = True
    looks["_Christmas_Bell"]["Swing"] = True
    atts = [(BOOTH, "Prompt", Matrix.Translation((0.0, -E_D / 2 - 0.4, E_TOP + 0.3))),
            (BOOTH, "Stand", Matrix.Translation((0.0, -E_D / 2 - 3.5, 0.0))),
            (BOOTH, "Bell", Matrix.Translation((BELL_X, -E_D / 2 - 0.6, E_ROOF - 0.3)))]
    return {"attachments": atts, "model_attributes": looks,
            "attributes": {"Looks": "Plain,Christmas"}}


# -- the feedback mailbox (#2173, for the town's Send feedback station, issue 2185) -------------------------------------
M_TOP = 4.3                           # the box's top: a young player's eye height


def build_feedback_mailbox(mat):
    """A red letter box of blocks on a cream post, at the town's Spot_Feedback: a gold slot and a cream letter
    half way in on the front, a gold flag up on its right side, a cream foot. Low and boxy, front toward -Y."""
    b = Builder()
    b.box_base((0, 0, -0.05), (1.9, 1.9, 0.4), "spa_cream", bevel=False)                   # the foot
    b.box_base((0, 0, 0.3), (0.6, 0.6, 1.9), "spa_cream", bevel=False)                     # the post
    b.box_base((0, 0, 2.25), (2.4, 1.9, M_TOP - 2.25), "shirt_red", bevel=False)           # the box
    b.box_base((0, 0, M_TOP - 0.03), (2.7, 2.2, 0.3), "shirt_red", bevel=False)            # its lid, a lip all round
    b.box_base((0, 0, 2.1), (2.6, 2.1, 0.2), "gold_mid", bevel=False)                      # a gold band under it
    b.box((0, -0.97, 3.55), (1.6, 0.08, 0.3), "gold_mid", bevel=False)                     # the slot
    b.box((0.15, -1.06, 3.62), (1.2, 0.2, 0.74), "offwhite", bevel=False,
          rot=Matrix.Rotation(math.radians(-8), 3, "Y"))                                   # a letter half way in
    b.box((0.15, -1.17, 3.78), (0.3, 0.04, 0.26), "nose_bubblegum", bevel=False,
          rot=Matrix.Rotation(math.radians(-8), 3, "Y"))                                   # its pink seal
    b.box((-1.25, 0.3, 3.2), (0.14, 0.2, 2.0), "gold_mid", bevel=False)                    # the flag's arm
    b.box((-1.3, -0.1, 3.85), (0.12, 0.9, 0.6), "gold_light", bevel=False)                  # the flag, up
    return [_tris(b.finalize(MAILBOX, mat, bevel=0))]


def feedback_mailbox_rbx_extras():
    return {"attachments": [(MAILBOX, "Prompt", Matrix.Translation((0.0, -1.2, 3.4))),
                            (MAILBOX, "Stand", Matrix.Translation((0.0, -4.0, 0.0)))]}


ASSETS = {BOARDS: (build_leaderboards, 2500), STALL: (build_travel_stall, 2000), BOOTH: (build_event_booth, 3500),
          MAILBOX: (build_feedback_mailbox, 400)}
EXTRAS = {BOARDS: leaderboards_rbx_extras, STALL: travel_stall_rbx_extras, BOOTH: event_booth_rbx_extras,
          MAILBOX: feedback_mailbox_rbx_extras}
