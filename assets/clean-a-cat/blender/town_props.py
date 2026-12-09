"""The stations of Bubble Square (#2049, #2050, #2052; Design's town-map.md and christmas-bells.md).

Each stands at its `Spot_<Station>` on CleanACat_Area_TownRing with its front (-Y here, the LookVector in Roblox)
toward the fountain. Pivot: the middle of the footprint on the ground. Props are walk-through unless named `_Wall`.

  CleanACat_Prop_Leaderboards  the row of boards on a plinth: see leaderboards.py (issues 2345 and 2321)
  CleanACat_Prop_TravelStall   the covered wagon with its hooded keeper cat: see travel_stall.py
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
import travel_stall
from common import Builder
from stations import _tris

STALL = travel_stall.NAME
BOOTH = "CleanACat_Prop_EventBooth"
MAILBOX = "CleanACat_Prop_FeedbackMailbox"
for _sfx in ("_TravelStall", "_EventBooth", "_FeedbackMailbox"):
    rbx_export.MODEL_PROPS[_sfx] = {"ModelStreamingMode": "Atomic"}


def _place(ob, x, y, turn_deg):
    """Turn a finished object about Z and move it, baking the move into its mesh and its parts."""
    ob.matrix_world = Matrix.Translation((x, y, 0.0)) @ Matrix.Rotation(math.radians(turn_deg), 4, "Z")
    common.bake_transform(ob)
    return ob


def _xf(x, y, turn_deg, lx, ly, lz):
    t = math.radians(turn_deg)
    return (x + lx * math.cos(t) - ly * math.sin(t), y + lx * math.sin(t) + ly * math.cos(t), lz)


# -- the travelling stall: travel_stall.py (issues 2344 and 2319) -------------------------------------------------------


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


ASSETS = {STALL: (travel_stall.build, 9000), BOOTH: (build_event_booth, 3500),
          MAILBOX: (build_feedback_mailbox, 400)}
EXTRAS = {STALL: travel_stall.rbx_extras, BOOTH: event_booth_rbx_extras,
          MAILBOX: feedback_mailbox_rbx_extras}
