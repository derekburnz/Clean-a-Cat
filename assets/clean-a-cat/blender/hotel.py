"""The Cat Hotel (issue #1050, Derek's pick for what is behind the back door, 2026-11-27) and the guest's suitcase.

Design-Agent's spec (#1042): before logging off the player puts a guest cat to bed; it pays while they are away.
The room stands on the yard site behind the back door (the Garden's old site; the Garden moves to the side yard),
at the plot's SpotGardenDoor: pivot at the middle of the back door's opening on the floor, front -Y in Blender (-Z
in Roblox) into the spa room, the yard behind (+Y). It goes with CleanACat_Area_BackDoorOpen (backdoor.py), which
brings the butter frame and the open door leaf; this model has neither.

  CleanACat_Area_Hotel     the finished room, 17.6 studs wide and 11.9 deep, built like the VIP Room (solid walls
                           0.4 thick, a floor to stand on, a pitched roof, the lining on the spa wall's back as its
                           own solid `_WallArt`, so the camera behaves as it does there). Sky blue lower walls,
                           cream above, a butter rail, a sky tile roof. Inside:
                             - a butter front desk on the right of the way in, with a bell, a guest book and a key
                               board on the wall behind it; a welcome mat in front where a guest waits
                             - four rooms in a row along the back wall, each an open alcove between low partitions
                               with a round cat bed and a pillow in the room's own colour (pink, sky, mint, butter)
                               and an arch over its front with a plate of one to four pips
                             - a round rug, two potted plants, two wall lamps and a pendant lamp (`_Bulbs`)
      ..._Room3Lock_Decor, ..._Room4Lock_Decor   rooms 3 and 4 before they are built: caution tape crossed between
                           two orange striped posts across the alcove and an "opening soon" plate with a little hammer
                           (no pink: Derek, 2026-11-30). Each is its
                           own object, so the game removes one when its room is built. Not solid.
      ..._Room3Build_Decor, ..._Room4Build_Decor   shown with the lock while that room's timed build runs (Derek,
                           2026-11-27: the hotel unlock and rooms 3 and 4 are timed builds like the others): a
                           short stepladder, a paint pot and two planks in the alcove. Hidden otherwise. Not solid.
      ..._Decor            rug, plants, beds' pillows, the desk's things. Not solid.
  Attachments in the room's first part: `SpotHotelEnter` (just inside the door), `SpotHotelDesk` (on the mat, where
  a guest waits, turned to face the way in), `SpotHotelBell` (the bell's top, for a tap target or a bubble),
  `SpotHotelRoom1` to `4` (the top of each bed, turned to face the room) and `SpotHotelSign1` to `4` (over each
  arch, for the room's bubble). Attributes `FloorUp`, `Rooms` 4, `GuestScale` (a walking cat at this scale fits a
  bed).

  CleanACat_Prop_Suitcase  the guest's little suitcase: a rounded bubblegum case with cream straps, butter corners,
                           a handle and a paw sticker. Pivot on the floor under its middle; `Grip` at the handle.
                           About 1.0 wide, 0.4 deep and 0.9 tall with the handle: it stands beside a waiting cat.

  CleanACat_Area_BackDoorBuilding  the back door while the hotel's own timed build runs, between
                           CleanACat_Area_BackDoorLocked and CleanACat_Area_BackDoorOpen: the same closed door and
                           frame with the caution tape still crossed over it (Derek, 2026-11-30), a stepladder, planks, pots, the cone and a butter plate with a hammer on the door. Same pivot, `_Barrier`
                           and `PromptAnchor` as the locked look; attributes `Expansion`, `Locked`, `Building`.

No rules here: prices, stays and which rooms are open are the game's.
"""

import math

from mathutils import Matrix, Vector

import backdoor
from common import Builder
from stations import _tris

NAME, CASE = "CleanACat_Area_Hotel", "CleanACat_Prop_Suitcase"
DOOR_W, DOOR_H = 6.0, 9.0         # the back door's opening (plot.BACK_DOOR, plot.DOOR_H)
WALL_T = 1.0                      # the spa's back wall runs from y -0.5 to 0.5 here
RX = 8.8                          # the side walls' outer faces (the Garden's site was 9.0: clear of the VIP site)
RY0, RY1 = WALL_T / 2, 12.4       # from the spa wall's back face to the back wall's outer face
RWT = 0.4                         # wall thickness: thick enough to collide
WALL_SINK = 0.03
EAVES, RISE = 12.6, 2.2
FRONT_Z0 = 12.0                   # where the front wall over the door starts (the bigger hotel: the door head)
BAND = 4.6                        # the sky lower wall
FLOOR_UP = 0.08                   # the floor over the spa's: above the yard's grass (0.04)
SINK = 0.02
LOW, HIGH, RAIL, ROOF, FLOOR = "spa_sky", "spa_cream", "pastel_butter", "tile_sky", "wood_light"
ROOMS = ("spa_bubblegum", "pastel_sky", "spa_mint", "pastel_butter")     # each room's own colour
ROOM_X = (-6.24, -2.08, 2.08, 6.24)                                      # the alcoves' middles
ROOM_W = 4.16
ROOM_Y0 = 8.3                     # the alcoves' front; they run back to the back wall's inner face
BED_Y = 10.25
BED_TOP = FLOOR_UP + 0.62
PART_H = 3.4                      # the partitions between rooms
ARCH_Z = 5.2                      # the arch beam over each alcove's front
DESK = (5.6, 3.3)                 # the desk's middle; it faces the way in (-X)
MAT_AT = (3.4, 3.3)               # where a guest waits
GUEST_SCALE = 1.0
SIDE_DOOR = (5.1, 7.9, 7.0)        # the doorway in the right wall to the Garden's side gate: y from, y to, its top
                                  # (garden.GATE_Y is its middle; between the desk's key board and room 4)
_RZ = lambda deg: Matrix.Rotation(math.radians(deg), 3, "Z")      # noqa: E731
_STAND = Matrix.Rotation(math.pi / 2, 3, "X")


def _window(b, at, turn, w=2.0, h=2.4):
    """An arched window on a wall face (vip._window in butter): no hole, one goes on each face."""
    R = _RZ(turn)

    def p(dx, dy, dz):
        v = R @ Vector((dx, dy, dz))
        return (at[0] + v.x, at[1] + v.y, at[2] + v.z)

    def slab(front, back):
        return -(front - back) / 2, front + back

    y, d = slab(0.08, 0.05)
    b.box(p(0, y, 0), (w + 0.4, d, h + 0.2), RAIL, bevel=False, rot=R)
    y, d = slab(0.092, 0.07)
    b.cyl(p(0, y, h / 2), w / 2 + 0.2, d, RAIL, segments=10, bevel=False, rot=R @ _STAND)
    y, d = slab(0.12, 0.09)
    b.box(p(0, y, 0), (w, d, h), "spa_sky" if False else "offwhite", bevel=False, rot=R)
    y, d = slab(0.132, 0.11)
    b.cyl(p(0, y, h / 2), w / 2, d, "offwhite", bevel=False, segments=10, rot=R @ _STAND)


def _shell(b, art):
    """Floor, walls in two bands, gables and the roof into `b`; the lining on the spa wall's back into `art`."""
    x0, x1, y0, y1, t = -RX, RX, RY0, RY1, RWT
    ym = (y0 + y1) / 2
    b.box_base((0, ym, FLOOR_UP - 0.4), (x1 - x0 - 0.02, y1 - y0 - 0.02, 0.4), FLOOR, bevel=False)          # the floor
    b.box_base((0, 0, -SINK), (DOOR_W - 0.1, WALL_T + 0.3, 0.05 + SINK), RAIL, bevel=False)                # a threshold
    da, db, dtop = SIDE_DOOR
    for sx in (1, -1):
        x = sx * (RX - t / 2)
        # the right wall is in pieces round the doorway to the Garden: each side of it, and over it
        runs = ((y0, da), (db, y1)) if sx > 0 else ((y0, y1),)
        for ya, yb in runs:
            b.box_base((x, (ya + yb) / 2, -SINK), (t, yb - ya, BAND + SINK), LOW, bevel=False)
            b.box_base((x, (ya + yb) / 2, BAND), (t - 0.01, yb - ya - 0.01, (dtop if sx > 0 else EAVES) - BAND), HIGH,
                       bevel=False)
            ra, rb = max(ya, y0 + t + 0.01), min(yb, y1 - t - 0.01)
            b.box((sx * (RX - t - 0.05 + WALL_SINK / 2), (ra + rb) / 2, BAND + 0.1), (0.1 + WALL_SINK, rb - ra, 0.24),
                  RAIL, bevel=False)
        if sx > 0:
            b.box_base((x, ym, dtop), (t - 0.01, y1 - y0 - 0.01, EAVES - dtop), HIGH, bevel=False)
            for y in (da - 0.09, db + 0.09):             # a butter post each side of the doorway, on both faces
                b.box_base((x, y, FLOOR_UP - 0.027), (t + 0.3, 0.22, dtop - FLOOR_UP + 0.04), RAIL, bevel=False)
            b.box_base((x, (da + db) / 2, -SINK - 0.004), (t + 0.3, db - da, FLOOR_UP + SINK), RAIL, bevel=False)   # threshold
    xin = RX - t
    b.box_base((0, y1 - t / 2, -SINK + 0.004), (2 * xin, t, BAND + SINK - 0.004), LOW, bevel=False)
    b.box_base((0, y1 - t / 2, BAND + 0.002), (2 * xin, t - 0.01, EAVES - BAND - 0.002), HIGH, bevel=False)
    b.box((0, y1 - t - 0.05 + WALL_SINK / 2, BAND + 0.1), (2 * xin - 0.24, 0.1 + WALL_SINK, 0.24), RAIL, bevel=False)
    ws = WALL_SINK

    def lining(x, z, w, h, front, swatch, k=0, to=art):
        back = ws + 0.004 * k
        to.box_base((x, y0 + (front - back) / 2, z), (w, front + back, h), swatch, bevel=False)

    for sx in (1, -1):
        xa, xb = DOOR_W / 2 + 0.52, xin              # clear of the door's butter frame (backdoor.py)
        lining(sx * (xa + xb) / 2, FLOOR_UP, xb - xa, BAND - FLOOR_UP, 0.12, LOW)
        lining(sx * (xa + xb) / 2, BAND + 0.002, xb - xa, EAVES - BAND - 0.002, 0.115, HIGH, k=1)
        lining(sx * (xa + xb) / 2, BAND - 0.02, xb - xa - 0.3, 0.24, 0.22, RAIL, k=2, to=b)
    lining(0, DOOR_H + 0.62, DOOR_W + 1.04, EAVES - DOOR_H - 0.62, 0.11, HIGH, k=3)
    b.box_base((0, y0 + t / 2 + 0.13, FRONT_Z0), (2 * xin, t, EAVES - FRONT_Z0), HIGH, bevel=False)
    tri = [(-RX, -RISE / 3), (RX, -RISE / 3), (0.0, 2 * RISE / 3)]
    for y in (y0 + t / 2 + 0.13, y1 - t / 2):
        b.prism((0, y, EAVES + RISE / 3), tri, t - 0.02, HIGH, rot=_STAND)
    half, over = RX, 0.7
    ang = math.atan2(RISE, half)
    ln = math.hypot(RISE, half) + over
    for sx in (1, -1):
        rot = Matrix.Rotation(sx * ang, 3, "Y")
        mid = (half - over * math.cos(ang) / 2 + 0.3) / 2 + 0.2
        b.box((sx * mid, ym + 0.15, EAVES + RISE / 2 + 0.18 - 0.2 * math.sin(ang) + 0.01 * (sx > 0)),
              (ln, y1 - y0 + 1.0 - 0.03 * (sx > 0), 0.3), ROOF, bevel=False, rot=rot)
    b.box((0, ym + 0.15, EAVES + RISE + 0.3), (0.7, y1 - y0 + 1.2, 0.3), RAIL, bevel=False)
    for sx in (1, -1):                               # a window in each side wall, a pane on both faces
        _window(b, (sx * RX, 5.0, 8.4), 90 * sx)
        _window(b, (sx * (RX - t), 5.0, 8.4), -90 * sx)


def _rooms(b, d):
    """Four alcoves along the back wall: partitions, an arch with the room's pips, a round bed and a pillow."""
    yin = RY1 - RWT
    for k in range(5):                               # five partitions make four rooms; the end ones sit on the walls
        x = -RX + RWT + 0.14 + k * (2 * (RX - RWT) - 0.28) / 4
        b.box_base((x, (ROOM_Y0 + yin) / 2 + 0.01 * k, FLOOR_UP - 0.02), (0.28, yin - ROOM_Y0 - 0.02 * k, PART_H + 0.002 * k),
                   HIGH, bevel=False)
        b.box_base((x, ROOM_Y0 + 0.01, FLOOR_UP - 0.03 - 0.003 * k), (0.42, 0.42, ARCH_Z + 0.3), RAIL, bevel=False)   # a post
    for i, (x, col) in enumerate(zip(ROOM_X, ROOMS)):
        b.box((x, ROOM_Y0 + 0.01, ARCH_Z + 0.004 * i), (ROOM_W - 0.44, 0.3, 0.5), col, bevel=False)                 # the arch beam
        b.box((x, ROOM_Y0 - 0.17, ARCH_Z + 0.05), (1.5, 0.08, 0.9), "offwhite", bevel=False)                       # the door plate
        n = i + 1
        for j in range(n):                                                                                        # its pips
            d.cyl((x + (j - (n - 1) / 2) * 0.3, ROOM_Y0 - 0.23, ARCH_Z + 0.05), 0.1, 0.05, "nose_bubblegum", segments=8,
                  bevel=False, rot=_STAND)
        b.box_base((x, yin - 0.06 - 0.002 * i, FLOOR_UP), (ROOM_W - 0.6, 0.1, PART_H - 0.3), col, bevel=False)      # back panel
        # the bed: a round base in the room's colour, a cream cushion, a rolled rim behind and a pillow
        b.cyl_base((x, BED_Y, FLOOR_UP - 0.01), 1.4, 0.45, col, segments=14)
        b.cyl_base((x, BED_Y, FLOOR_UP + 0.4), 1.18, BED_TOP - FLOOR_UP - 0.4, "offwhite", segments=14, bevel=False)
        for a in range(-60, 61, 30):                                                                              # the rim
            r = math.radians(90 + a)
            d.sphere((x + 1.18 * math.cos(r), BED_Y + 1.18 * math.sin(r), FLOOR_UP + 0.62), 0.36, col, segments=6, rings=4)
        d.box((x + 0.55, BED_Y + 0.55, BED_TOP + 0.12), (0.8, 0.5, 0.26), HIGH, rot=_RZ(-25))                      # pillow
        d.box_base((x, ROOM_Y0 + 1.0, FLOOR_UP - 0.004 * (i + 1)), (2.2, 1.1, 0.04 + 0.004 * (i + 1)), col, bevel=False)   # bedside mat


def _desk(b, d):
    """The front desk on the right of the way in, facing it: a butter counter, a bell, a guest book, keys behind."""
    x, y = DESK
    b.box_base((x, y, FLOOR_UP - 0.02), (1.5, 4.2, 2.5), RAIL)
    b.box_base((x - 0.05, y, FLOOR_UP + 2.46), (1.9, 4.6, 0.24), HIGH)                         # the counter top
    b.box((x - 0.78, y, FLOOR_UP + 1.3), (0.08, 3.4, 1.5), LOW, bevel=False)                   # a sky front panel
    d.cyl((x - 0.84, y, FLOOR_UP + 1.35), 0.5, 0.06, "nose_bubblegum", segments=10, bevel=False,
          rot=Matrix.Rotation(math.pi / 2, 3, "Y"))                                            # a pink paw pad on it
    for dy, dz in ((-0.34, 0.5), (0.0, 0.62), (0.34, 0.5)):
        d.cyl((x - 0.85, y + dy, FLOOR_UP + 1.35 + dz), 0.17, 0.07, "nose_bubblegum", segments=8, bevel=False,
              rot=Matrix.Rotation(math.pi / 2, 3, "Y"))
    top = FLOOR_UP + 2.7
    # the bell: a base, a dome and a button
    bx, by = x - 0.3, y - 1.1
    d.cyl_base((bx, by, top), 0.42, 0.08, "metal", segments=10, bevel=False)
    d.sphere((bx, by, top + 0.08), 0.36, RAIL, segments=10, rings=6, scale=(1, 1, 0.8))
    d.cyl_base((bx, by, top + 0.34), 0.08, 0.12, "nose_bubblegum", segments=6, bevel=False)
    # the guest book, open, and a pen pot
    d.box_base((x - 0.25, y + 0.5, top), (0.8, 1.1, 0.07), "spa_mint", bevel=False, rot=_RZ(8))
    d.box_base((x - 0.25, y + 0.5, top + 0.06), (0.7, 0.98, 0.04), "offwhite", bevel=False, rot=_RZ(8))
    d.cyl_base((x + 0.2, y + 1.6, top), 0.2, 0.34, "spa_bubblegum", segments=8)
    # the key board on the side wall behind the desk: a cream board with four coloured key tags
    wx = RX - RWT
    b.box((wx - 0.06 + WALL_SINK / 2, y, 6.4), (0.12 + WALL_SINK, 3.2, 1.6), HIGH, bevel=False)
    for i, col in enumerate(ROOMS):
        ky = y - 1.05 + 0.7 * i
        d.box((wx - 0.16, ky, 6.75), (0.08, 0.12, 0.12), "metal", bevel=False)
        d.box((wx - 0.165, ky, 6.3), (0.09, 0.34, 0.5), col, bevel=False)
    # the welcome mat where a guest waits
    mx, my = MAT_AT
    d.box_base((mx, my, FLOOR_UP - 0.01), (2.0, 2.6, 0.05), "spa_bubblegum", bevel=False)
    d.box_base((mx, my, FLOOR_UP - 0.012), (1.6, 2.2, 0.065), HIGH, bevel=False)


def _decor(d):
    """A round rug, two potted plants and two wall lamps' shades."""
    d.cyl_base((-2.6, 4.6, FLOOR_UP - 0.01), 2.9, 0.05, "spa_mint", segments=16, bevel=False)
    d.cyl_base((-2.6, 4.6, FLOOR_UP - 0.012), 2.4, 0.066, HIGH, segments=16, bevel=False)
    d.cyl_base((-2.6, 4.6, FLOOR_UP - 0.014), 1.2, 0.08, "spa_bubblegum", segments=12, bevel=False)
    for px, py in ((-7.5, 1.7), (7.55, 7.0 - 6.0)):
        d.cyl_base((px, py, FLOOR_UP - 0.01), 0.55, 0.9, "terracotta", segments=8, radius2=0.7)
        d.sphere((px, py, FLOOR_UP + 1.7), 0.85, "leaf_green", segments=8, rings=5)
        d.sphere((px + 0.3, py - 0.2, FLOOR_UP + 2.5), 0.6, "leaf_dark", segments=8, rings=5)
        d.sphere((px - 0.35, py + 0.15, FLOOR_UP + 2.3), 0.5, "leaf_green", segments=8, rings=5)


def _lamps(name, mat):
    """A pendant over the rug and a wall lamp each side of the rooms; the warm parts are `_Bulbs`, lit at night."""
    b, g = Builder(), Builder()
    px, py = -2.6, 4.6
    b.cyl_base((px, py, 9.6), 0.06, EAVES + RISE * (1 - abs(px) / RX) - 9.6, "metal", segments=6, bevel=False)
    b.cyl_base((px, py, 8.9), 1.1, 0.7, RAIL, segments=10, radius2=0.4, bevel=False)
    g.sphere((px, py, 8.85), 0.5, "lamp_warm", segments=8, rings=5)
    for sx in (1, -1):
        x = sx * (RX - RWT)
        b.box((x - sx * (0.1 - WALL_SINK / 2), 7.6, 8.0), (0.2 + WALL_SINK, 0.5, 0.5), RAIL, bevel=False)   # over the
        g.sphere((x - sx * 0.42, 7.6, 8.0), 0.36, "lamp_warm", segments=8, rings=5)                         # side doorway
    return [_tris(b.finalize(name + "_Lamp_Decor", mat)), _tris(g.finalize(name + "_Bulbs", mat))]


def _lock(i, mat, name=NAME):
    """Room i (3 or 4) before it is built: caution tape crossed between two striped posts across the alcove and an
    opening soon plate. The building site's colours, as on the back door (Derek, #1063 and 2026-11-30: no pink, and
    caution tape on the parts of the hotel that are not done)."""
    x = ROOM_X[i - 1]
    y = ROOM_Y0 - 0.75
    b = Builder()
    for sx in (1, -1):
        px = x + sx * 1.62
        b.cyl_base((px, y, FLOOR_UP - 0.01), 0.3, 0.12, backdoor.STRIPE, segments=8, bevel=False)
        b.cyl_base((px, y, FLOOR_UP + 0.1), 0.1, 2.5, backdoor.SIGNAL, segments=6, bevel=False)    # an orange post
        b.cyl_base((px, y, FLOOR_UP + 1.3), 0.115, 0.5, "offwhite", segments=6, bevel=False)      # with a cream band
        b.box((px, y, FLOOR_UP + 2.63), (0.32, 0.32, 0.12), backdoor.TAPE, bevel=False)        # and a yellow cap
    lo, hi = FLOOR_UP + 0.75, FLOOR_UP + 2.45
    backdoor._tape(b, x - 1.55, hi, x + 1.55, lo, ty=y - 0.16, k=0.45)
    backdoor._tape(b, x - 1.55, lo, x + 1.55, hi, ty=y - 0.25, k=0.45)      # in front of the first, so the crossing never flickers
    # the plate hangs below the crossing: cream on a butter back, a little hammer on it
    pz = FLOOR_UP + 0.55
    b.box((x, y - 0.025, pz), (1.3, 0.1, 0.62), RAIL, bevel=False)
    b.box((x, y - 0.08, pz), (1.12, 0.06, 0.46), "offwhite", bevel=False)
    b.box((x - 0.05, y - 0.13, pz - 0.02), (0.08, 0.05, 0.34), "wood_light", bevel=False, rot=Matrix.Rotation(0.6, 3, "Y"))
    b.box((x + 0.07, y - 0.135, pz + 0.1), (0.3, 0.07, 0.15), backdoor.SIGNAL, bevel=False, rot=Matrix.Rotation(0.6, 3, "Y"))
    return _tris(b.finalize(f"{name}_Room{i}Lock_Decor", mat))


def _ladder(b, x, y, z, h=2.6, turn=0.0):
    """A short stepladder standing open: two butter frames meeting at the top, three wooden steps on the front."""
    R = _RZ(turn)

    def p(dx, dy, dz):
        v = R @ Vector((dx, dy, 0.0))
        return (x + v.x, y + v.y, z + dz)

    lean = 0.26
    for sy in (1, -1):
        tilt = R @ Matrix.Rotation(sy * lean, 3, "X")
        for sx in (1, -1):
            b.box(p(sx * 0.5, sy * (h / 2) * math.sin(lean), h / 2), (0.14, 0.14, h / math.cos(lean)), RAIL,
                  bevel=False, rot=tilt)
    for k in range(3):
        zz = h * (0.25 + 0.25 * k)
        b.box(p(0, -(h - zz) * math.tan(lean) - 0.02, zz), (1.0, 0.34, 0.1), "wood_light", bevel=False, rot=R)
    b.box(p(0, 0, h + 0.03), (1.24, 0.5, 0.12), "wood_light", bevel=False, rot=R)


def _build_site(i, mat, name=NAME):
    """Room i (3 or 4) while its build runs: a stepladder, a paint pot and two planks inside the alcove."""
    x = ROOM_X[i - 1]
    b = Builder()
    _ladder(b, x - 0.9, ROOM_Y0 + 1.1, FLOOR_UP - 0.006, turn=20)
    backdoor._pot(b, x + 1.2, ROOM_Y0 + 0.9, FLOOR_UP + 0.036, ROOMS[i - 1], i)
    for k, dx in enumerate((0.5, 1.0)):
        b.box((x + dx, ROOM_Y0 + 1.9 + 0.3 * k, FLOOR_UP + 0.12 + 0.13 * k), (0.5, 3.0, 0.12),
              "wood_light" if k else "caramel_wood", rot=_RZ(12 - 20 * k))
    return _tris(b.finalize(f"{name}_Room{i}Build_Decor", mat))


# ------------------------------------------------------------------------------ the bigger hotel (#1860) --
# Derek's words (2026-12-06): "cat hotel needs a complete rework much bigger its way too cramped and a much cooler
# design". Design-Agent's spec is docs/design/clean-a-cat/features/cat-hotel-2.md: about twice the floor, a lobby
# and the rooms in a row with a ring sign over each, 4 rooms at launch and space for 5 and 6.
#
# The site cannot grow sideways: the Garden stands 1.2 studs off the hotel's right wall and the small plot's edge
# is 1.2 off its left, so the width stays 17.6 and the building grows back into the yard instead, from 11.9 deep
# to 17.5. That reaches y 18.0 from the back door, which the big plot and the walk-in plot have room for (their
# yard runs to 19.5) but the small plot does not (13.5), so `hotelBig` belongs on those two plots. The lobby goes
# from 7.8 deep to 13.4 and holds a runner, two armchairs, a luggage cart and two palms; the walls are 2.8 taller.
# Rooms 5 and 6 are alcoves on the left wall of the new corridor, built with the lock on, as rooms 3 and 4 are.
BIG_NAME = "CleanACat_Area_HotelBig"
BIG_RY1 = 18.0
BIG_ROOM_Y0 = 13.9
BIG = {
    "NAME": BIG_NAME, "RY1": BIG_RY1, "ROOM_Y0": BIG_ROOM_Y0, "BED_Y": 15.85, "EAVES": 15.4,
    "ARCH_Z": 5.6, "PART_H": 3.8, "FRONT_Z0": DOOR_H + 0.62,
}
SIDE_ROOMS = ((5, 6.6, 10.1), (6, 10.1, 13.6))        # room, y from, y to: the two alcoves on the left wall,
#                                                       which share the partition between them
SIDE_DEPTH = 2.9                                      # how far an alcove's partitions stand out from the wall
SIDE_COLS = ("pastel_lilac", "spa_mint")


class big_layout:
    """`with big_layout():` builds the bigger hotel with the same builders: each one reads the module's names when
    it runs, so swapping them for the length of a build is the whole change."""

    LAYOUT = BIG

    def __enter__(self):
        self.old = {k: globals()[k] for k in self.LAYOUT}
        globals().update(self.LAYOUT)

    def __exit__(self, *exc):
        globals().update(self.old)


def _ring_sign(b, x, y, z, col, turn=0.0):
    """Over an arch, facing the corridor: a disc in the room's colour with a cream face set into it. The coloured
    rim is the stay's timer, which the game or Motion-FX fills; here it is the frame and the face it fills over.
    `turn` turns it about Z: 0 faces -Y (the back rooms), 90 faces +X (an alcove on the left wall)."""
    r = 1.0
    R = _RZ(turn) @ _STAND
    out = _RZ(turn) @ Vector((0.0, -0.06, 0.0))
    b.cyl((x, y, z), r, 0.22, col, segments=16, bevel=False, rot=R)                 # the coloured ring's disc
    b.cyl((x + out.x, y + out.y, z), r - 0.22, 0.2, "offwhite", segments=16, bevel=False, rot=R)

def _side_rooms(b, d):
    """Rooms 5 and 6: alcoves on the left wall of the lengthened corridor, the same parts as the back rooms turned
    a quarter, with a bed against the wall and an arch across the front."""
    xw = -RX + RWT                                     # the left wall's inner face
    xf = xw + SIDE_DEPTH                               # the alcove's front
    edges = sorted({y for _n, ya, yb in SIDE_ROOMS for y in (ya, yb)})
    for k, y in enumerate(edges):                      # one partition and post at each edge, shared by both rooms
        b.box_base(((xw + xf) / 2 - 0.04 + 0.01 * k, y, FLOOR_UP - 0.02), (SIDE_DEPTH + 0.08 - 0.02 * k, 0.28,
                   PART_H), HIGH, bevel=False)
        b.box_base((xf - 0.01, y, FLOOR_UP - 0.03 - 0.003 * k), (0.42, 0.42, ARCH_Z + 0.3), RAIL, bevel=False)
    for i, ((n, ya, yb), col) in enumerate(zip(SIDE_ROOMS, SIDE_COLS)):
        b.box((xf - 0.01, (ya + yb) / 2, ARCH_Z + 0.004 * i), (0.3, yb - ya + 0.1, 0.5), col, bevel=False)
        b.box_base((xw + 0.09 + 0.002 * i, (ya + yb) / 2, FLOOR_UP), (0.1, yb - ya - 0.6, PART_H - 0.3), col,
                   bevel=False)
        bx, by = xw + 1.5, (ya + yb) / 2
        b.cyl_base((bx, by, FLOOR_UP - 0.01), 1.4, 0.45, col, segments=14)
        b.cyl_base((bx, by, FLOOR_UP + 0.4), 1.18, BED_TOP - FLOOR_UP - 0.4, "offwhite", segments=14, bevel=False)
        for a in range(-60, 61, 30):
            r = math.radians(180 + a)
            d.sphere((bx + 1.18 * math.cos(r), by + 1.18 * math.sin(r), FLOOR_UP + 0.62), 0.36, col, segments=6,
                     rings=4)
        d.box((bx + 0.55, by + 0.55, BED_TOP + 0.12), (0.8, 0.5, 0.26), HIGH, rot=_RZ(-25))
        _ring_sign(b, xf + 0.6, (ya + yb) / 2, ARCH_Z + 1.5, col, turn=-90)


def _lobby(b, d):
    """What the longer lobby gains: a runner from the door to the rooms, two armchairs, a luggage cart and two
    palms. Everything stands clear of the way in, the desk and the mat."""
    b.box_base((0.0, (RY0 + ROOM_Y0) / 2 + 0.6, FLOOR_UP - 0.014), (4.4, ROOM_Y0 - RY0 - 1.4, 0.05), "royal_berry",
               bevel=False)                                                            # the runner
    d.box_base((0.0, (RY0 + ROOM_Y0) / 2 + 0.6, FLOOR_UP - 0.016), (3.6, ROOM_Y0 - RY0 - 2.0, 0.07), RAIL,
               bevel=False)                                                            # its butter middle
    for y, col in ((2.6, "spa_bubblegum"), (5.0, "pastel_sky")):                   # two armchairs along the
        x = -5.4                                                                   # left wall, facing the runner
        b.box_base((x, y, FLOOR_UP - 0.01), (2.2, 2.2, 0.9), col)
        # the back and the arms are each a little narrower than the seat, so no two faces share a plane
        b.box_base((x - 0.83, y, FLOOR_UP + 0.5), (0.5, 2.04, 1.5), col)
        for sy in (1, -1):
            b.box_base((x + 0.06, y + sy * 0.83, FLOOR_UP + 0.46), (2.0, 0.5, 1.04), HIGH)
        d.cyl_base((x, y, FLOOR_UP + 0.88), 0.9, 0.18, "offwhite", segments=12)    # a cushion on each
    cx, cy = 6.3, 10.6                                                                 # the luggage cart
    b.box_base((cx, cy, FLOOR_UP + 0.26), (1.9, 1.3, 0.16), RAIL, bevel=False)
    for sx in (1, -1):
        for sy in (1, -1):
            b.cyl((cx + sx * 0.78, cy + sy * 0.5, FLOOR_UP + 0.17), 0.17, 0.12, "fur_charcoal", segments=8,
                  bevel=False, rot=_RZ(90) @ _STAND)
        b.cyl_base((cx + sx * 0.82, cy - 0.55, FLOOR_UP + 0.34), 0.07, 2.0, "gold_mid", segments=6, bevel=False)
    b.box((cx, cy - 0.55, FLOOR_UP + 2.3), (1.78, 0.1, 0.1), "gold_mid", bevel=False)
    d.box_base((cx - 0.3, cy + 0.1, FLOOR_UP + 0.42), (0.9, 0.5, 0.6), "spa_bubblegum")
    d.box_base((cx + 0.45, cy - 0.05, FLOOR_UP + 0.42), (0.7, 0.45, 0.45), "pastel_sky")
    for px, py in ((-7.4, 1.7), (7.4, 1.7)):                                           # a palm in each front
#                                                                                      corner, fronds inside the walls
        d.cyl_base((px, py, FLOOR_UP - 0.01), 0.6, 1.0, "terracotta", segments=8, radius2=0.75)
        d.cyl_base((px, py, FLOOR_UP + 0.9), 0.17, 2.0, "fur_hazel", segments=6, bevel=False)
        for k in range(6):                             # each frond its own length, width and height: opposite
            a = 2 * math.pi * k / 6                    # fronds would otherwise meet face to face over the trunk
            d.box((px + (0.44 + 0.02 * k) * math.cos(a), py + (0.44 + 0.02 * k) * math.sin(a),
                   FLOOR_UP + 2.86 + 0.05 * k), (0.92 + 0.05 * k, 0.34 + 0.02 * k, 0.12),
                  "leaf_green" if k % 2 else "leaf_dark", bevel=False,
                  rot=Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(-0.35 - 0.02 * k, 3, "Y"))


def _big_lamps(name, mat):
    """The bigger room's lights: the pendant over the lobby, a second over the corridor and four wall lamps."""
    b, g = Builder(), Builder()
    for px, py, r in ((-2.6, 4.6, 1.3), (0.0, 10.6, 1.1)):
        b.cyl_base((px, py, 10.2), 0.06, EAVES + RISE * (1 - abs(px) / RX) - 10.2, "metal", segments=6, bevel=False)
        b.cyl_base((px, py, 9.5), r, 0.8, RAIL, segments=10, radius2=0.45, bevel=False)
        g.sphere((px, py, 9.45), 0.55, "lamp_warm", segments=8, rings=5)
    for sx in (1, -1):
        for y in (7.6, 12.6):
            x = sx * (RX - RWT)
            b.box((x - sx * (0.1 - WALL_SINK / 2), y, 8.6), (0.2 + WALL_SINK, 0.5, 0.5), RAIL, bevel=False)
            g.sphere((x - sx * 0.42, y, 8.6), 0.36, "lamp_warm", segments=8, rings=5)
    return [_tris(b.finalize(name + "_Lamp_Decor", mat)), _tris(g.finalize(name + "_Bulbs", mat))]


def build_hotel_big(mat):
    with big_layout():
        b, a, d = Builder(), Builder(), Builder()
        _shell(b, a)
        _rooms(b, d)
        for i, (x, col) in enumerate(zip(ROOM_X, ROOMS)):
            _ring_sign(b, x, ROOM_Y0 - 0.4, ARCH_Z + 1.5, col)
        _side_rooms(b, d)
        _desk(b, d)
        _lobby(b, d)
        main = _tris(b.finalize(BIG_NAME, mat))
        art = _tris(a.finalize(BIG_NAME + "_WallArt", mat))
        decor = _tris(d.finalize(BIG_NAME + "_Decor", mat))
        out = [main, art, decor] + _big_lamps(BIG_NAME, mat)
        out += [_lock(3, mat, BIG_NAME), _lock(4, mat, BIG_NAME),
                _build_site(3, mat, BIG_NAME), _build_site(4, mat, BIG_NAME)]
        for n, ya, yb in SIDE_ROOMS:
            out.append(_side_lock(n, ya, yb, mat))
        return out


def _side_lock(n, ya, yb, mat):
    """Rooms 5 and 6 before they are built: the same tape and plate as rooms 3 and 4, across a side alcove. It
    stands just in front of the arch, clear of the bed inside."""
    xl = -RX + RWT + SIDE_DEPTH + 0.35
    y = (ya + yb) / 2
    b = Builder()
    for sy in (1, -1):
        py = y + sy * 1.3                               # the two alcoves meet, so their posts stand well apart
        b.cyl_base((xl, py, FLOOR_UP - 0.01), 0.3, 0.12, backdoor.STRIPE, segments=8, bevel=False)
        b.cyl_base((xl, py, FLOOR_UP + 0.1), 0.1, 2.5, backdoor.SIGNAL, segments=6, bevel=False)
        b.cyl_base((xl, py, FLOOR_UP + 1.3), 0.115, 0.5, "offwhite", segments=6, bevel=False)
        b.box((xl, py, FLOOR_UP + 2.63), (0.32, 0.32, 0.12), backdoor.TAPE, bevel=False)
    lo, hi = FLOOR_UP + 0.75, FLOOR_UP + 2.45
    for k, (za, zb) in enumerate(((hi, lo), (lo, hi))):          # two strips crossed, in the YZ plane
        length = math.hypot(2.5, zb - za)
        rot = _RZ(90) @ Matrix.Rotation(-math.atan2(zb - za, 2.5), 3, "Y")
        b.box((xl + 0.14 + 0.09 * k, y, (za + zb) / 2), (length, 0.06, 0.32), backdoor.TAPE, bevel=False, rot=rot)
    pz = (lo + hi) / 2                                  # on the crossing, so the plate hangs off the tape
    b.box((xl + 0.14, y, pz), (0.14, 1.3, 0.62), RAIL, bevel=False)
    b.box((xl + 0.05, y, pz), (0.06, 1.12, 0.46), "offwhite", bevel=False)
    return _tris(b.finalize(f"{BIG_NAME}_Room{n}Lock_Decor", mat))


def hotel_big_rbx_extras():
    with big_layout():
        def at(x, y, z=FLOOR_UP, turn=0.0):
            return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
        atts = [(BIG_NAME, "SpotHotelEnter", at(0.0, RY0 + 1.6)),
                (BIG_NAME, "SpotHotelDesk", at(MAT_AT[0], MAT_AT[1], FLOOR_UP + 0.05, 90.0)),
                (BIG_NAME, "SpotHotelBell", at(DESK[0] - 0.3, DESK[1] - 1.1, FLOOR_UP + 3.2)),
                (BIG_NAME, "SpotHotelGardenDoor", at(RX - RWT / 2, (SIDE_DOOR[0] + SIDE_DOOR[1]) / 2, FLOOR_UP, 270.0))]
        for i, x in enumerate(ROOM_X):
            atts.append((BIG_NAME, f"SpotHotelRoom{i + 1}", at(x, BED_Y, BED_TOP)))
            atts.append((BIG_NAME, f"SpotHotelSign{i + 1}", at(x, ROOM_Y0 - 0.4, ARCH_Z + 1.5)))
        xw = -RX + RWT
        for n, ya, yb in SIDE_ROOMS:
            atts.append((BIG_NAME, f"SpotHotelRoom{n}", at(xw + 1.5, (ya + yb) / 2, BED_TOP, 270.0)))
            atts.append((BIG_NAME, f"SpotHotelSign{n}", at(xw + SIDE_DEPTH + 0.6, (ya + yb) / 2, ARCH_Z + 1.5, 270.0)))
        return {"attachments": atts,
                "attributes": {"FloorUp": {"Float64": FLOOR_UP}, "Rooms": len(ROOM_X),
                               "RoomsLater": len(SIDE_ROOMS), "Big": {"Bool": True},
                               "GuestScale": {"Float64": GUEST_SCALE}}}


DOOR_BUILD = "CleanACat_Area_BackDoorBuilding"


def build_door_building(mat):
    b, d = Builder(), Builder()
    backdoor._frame(b)
    backdoor._door(b, (-DOOR_W / 2 + 0.04, 0.0), 0)
    backdoor._planks(d)
    backdoor._pot(d, 0.1, -2.3, -SINK, backdoor.POTS[0], 0)
    backdoor._pot(d, 0.95, -2.55, -SINK + 0.002, backdoor.POTS[2], 2)
    backdoor._cone(d, 2.2, -2.5)
    _ladder(d, -1.7, -1.55, -SINK, h=4.8, turn=0)
    # the caution tape stays up until the hotel opens (Derek, 2026-11-30), crossed as on the locked look
    backdoor._tape(d, -2.95, 7.6, 2.95, 1.8)
    backdoor._tape(d, -2.95, 1.8, 2.95, 7.6, backdoor.TAPE_Y - 0.09)
    backdoor._yard_tape(d)                             # and on the yard side, over the hotel's site
    # a butter plate with a hammer on the door, where the warning sign hung
    y = -backdoor.LEAF_T / 2 - 0.1
    d.box((0.2, y, 6.4), (2.3, 0.1, 1.5), RAIL, bevel=False)
    d.box((0.2, y - 0.06, 6.4), (2.0, 0.06, 1.2), "offwhite", bevel=False)
    d.box((0.1, y - 0.11, 6.35), (0.16, 0.05, 0.8), "wood_light", bevel=False, rot=Matrix.Rotation(0.6, 3, "Y"))
    d.box((0.4, y - 0.125, 6.66), (0.7, 0.07, 0.32), backdoor.SIGNAL, bevel=False, rot=Matrix.Rotation(0.6, 3, "Y"))
    return [_tris(b.finalize(DOOR_BUILD, mat)), _tris(d.finalize(DOOR_BUILD + "_Decor", mat)),
            backdoor._barrier(DOOR_BUILD, mat)]


def door_building_rbx_extras():
    return {"attachments": [(DOOR_BUILD, "PromptAnchor", Matrix.Translation((0.0, -3.1, 3.0)))],
            "attributes": {"Expansion": "BackDoor", "Locked": {"Bool": True}, "Building": {"Bool": True}}}


def build_hotel(mat):
    b, a, d = Builder(), Builder(), Builder()
    _shell(b, a)
    _rooms(b, d)
    _desk(b, d)
    _decor(d)
    main = _tris(b.finalize(NAME, mat))
    art = _tris(a.finalize(NAME + "_WallArt", mat))
    decor = _tris(d.finalize(NAME + "_Decor", mat))
    return [main, art, decor] + _lamps(NAME, mat) + [_lock(3, mat), _lock(4, mat), _build_site(3, mat), _build_site(4, mat)]


def hotel_rbx_extras():
    def at(x, y, z=FLOOR_UP, turn=0.0):
        return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
    atts = [(NAME, "SpotHotelEnter", at(0.0, RY0 + 1.6)),
            (NAME, "SpotHotelDesk", at(MAT_AT[0], MAT_AT[1], FLOOR_UP + 0.05, 90.0)),
            (NAME, "SpotHotelBell", at(DESK[0] - 0.3, DESK[1] - 1.1, FLOOR_UP + 3.2)),
            (NAME, "SpotHotelGardenDoor", at(RX - RWT / 2, (SIDE_DOOR[0] + SIDE_DOOR[1]) / 2, FLOOR_UP, 270.0))]
    for i, x in enumerate(ROOM_X):
        atts.append((NAME, f"SpotHotelRoom{i + 1}", at(x, BED_Y, BED_TOP)))
        atts.append((NAME, f"SpotHotelSign{i + 1}", at(x, ROOM_Y0 - 0.3, ARCH_Z + 1.1)))
    return {"attachments": atts,
            "attributes": {"FloorUp": {"Float64": FLOOR_UP}, "Rooms": len(ROOM_X),
                           "GuestScale": {"Float64": GUEST_SCALE}}}


def build_suitcase(mat):
    b = Builder()
    w, dp, h = 1.0, 0.4, 0.7
    b.box_base((0, 0, 0.06), (w, dp, h), "spa_bubblegum")
    for sx in (1, -1):
        b.box_base((sx * 0.26, 0, 0.055), (0.12, dp + 0.04, h + 0.01), "spa_cream", bevel=False)          # straps
        b.cyl_base((sx * 0.34, 0, 0), 0.07, 0.07, "metal", segments=6, bevel=False)                      # feet
        for z in (0.09, h + 0.03 - 0.08):
            b.box((sx * (w / 2 - 0.06), 0, z + 0.04), (0.16, dp + 0.05, 0.16), "pastel_butter", bevel=False)   # corners
        b.box_base((sx * 0.15, 0, h + 0.05), (0.06, 0.08, 0.14), "pastel_butter", bevel=False)            # handle posts
    b.box((0, 0, h + 0.2), (0.4, 0.1, 0.07), "pastel_butter", bevel=False)                               # the handle
    b.cyl((0, -dp / 2 - 0.02, 0.4), 0.13, 0.03, "offwhite", segments=8, bevel=False, rot=_STAND)        # a paw sticker
    b.cyl((0, -dp / 2 - 0.035, 0.38), 0.06, 0.03, "nose_bubblegum", segments=6, bevel=False, rot=_STAND)
    return [_tris(b.finalize(CASE, mat))]


def suitcase_rbx_extras():
    return {"attachments": [(CASE, "Grip", Matrix.Translation((0.0, 0.0, 0.9)))]}


ASSETS = {NAME: (build_hotel, 7500), BIG_NAME: (build_hotel_big, 14000), CASE: (build_suitcase, 300),
          DOOR_BUILD: (build_door_building, 3200)}
EXTRAS = {NAME: hotel_rbx_extras, BIG_NAME: hotel_big_rbx_extras, CASE: suitcase_rbx_extras,
          DOOR_BUILD: door_building_rbx_extras}
