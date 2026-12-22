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
                             - a round rug, two potted plants (none in the playroom, issue 2895), two wall lamps and a pendant lamp (`_Bulbs`)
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

  CleanACat_Area_HotelWing  the hotel as the whole back of the building on the big and walk-in plots (#1987):
                           see the notes over WING_NAME below.

  CleanACat_Area_HotelPlay  the wing twice as deep with no rooms: a lobby with the desk and a check-out rug, and an
                           open playroom where the guests wander (#2544): see the notes over PLAY_NAME below.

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
FRONT_Z0 = 12.0                   # where the front wall over the door starts
BAND = 4.6                        # the sky lower wall
FLOOR_UP = 0.08                   # the floor over the spa's: above the yard's grass (0.04)
SINK = 0.02
BASE = 0.5                        # (issue 3608) how far the floor and walls reach under the spa's floor: to the ground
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


# -------------------------------------------------------------------------------- the hotel wing (#1987) --
# Derek's words (dev playtest, 2026-12-07): "the cat hotel area in the back still feels way cramped I would suggest
# ignoring the back garden ... and expanding the cat hotel area by at least 3x maybe just make it the entire back
# half of store, and make it blend in with the spa build nicer".
#
# CleanACat_Area_HotelWing is the whole back of the building on the big and walk-in plots (both are 50 wide over
# their walls, with a yard 13.5 deep behind the back wall). Same pivot as the first hotel, the middle of the back
# door on the spa's floor, so the wing is not centred on it: its side walls carry on the spa's own side walls (12
# left of the door's middle, 36 right), and its back wall stands on the line of the plot's back fence and is thick
# enough to hold the fence's posts and rails inside it. 48 by 12.1 inside, three times the first hotel's 16.8 by
# 11.5. It is the spa's building carried on: cream walls of the spa's height with the bubblegum band outside, the
# mint band and white cap rail inside, the spa's checked floor, the spa's flat mint roof and cream parapet.
#
# It replaces CleanACat_Area_HotelBig (#1860), which was 4.5 studs deeper than the yard: it ran through the back
# fence, where its rooms' tape flickered against the rails (#1992), and past the plot's edge.
#
# It starts plain (#1993): the desk, the beds, the room signs and the lamps, nothing for show. Eight alcoves along
# the back wall, 6.0 wide. Rooms 1 to 4 are the middle four, facing the desk; rooms 5 to 8 are the outer four,
# empty and taped off until the game has them. The wing covers the side Garden's site and the yard behind the old
# VIP door: the lining leaves that doorway open, so with CleanACat_Area_VipDoorFill in place it is wall and without
# it a second way in (SpotHotelEnter2).
WING_NAME = "CleanACat_Area_HotelWing"
WING_X = (-13.0, 37.0)            # the side walls' outer faces: the spa's own (plot.BIG_ROOM_X and its walls)
WING_SIDE_T = 1.0                 # as thick as the spa's walls
WING_YI, WING_Y1 = 12.6, 13.4     # the back wall's inner and outer face: the plot's back fence stands at 13.0
WING_H = 11.97                    # the walls' top: the underside of the spa's roof (plot.WALL_H - 0.03)
WING_DOOR2 = (15.0, 23.0)         # the old VIP door's opening (plot.VIP_DOOR about the back door's middle)
WING_ROOM_Y0 = 8.4                # the alcoves' front
WING_BED_Y = 10.6
WING_PITCH = 6.0
WING_ROOM_X = {1: 3.0, 2: 9.0, 3: 15.0, 4: 21.0, 5: -3.0, 6: 27.0, 7: -9.0, 8: 33.0}
WING_DESK = (9.0, 2.0)            # the desk's middle: on the spa wall between the two doorways, facing the rooms
WING_MAT = (9.0, 4.7)             # where a guest waits, facing the desk
WING_ARCH, WING_PART = 5.6, 3.8
WING_LAMPS = (-6.0, 6.0, 18.0, 30.0)
# (issue 3573, switch expeditionDesk) the Expedition check-in's place in the lobby: its back to the spa wall's lining
# (the wainscot's cap stands 0.93 out), left of the main doorway, out of the way in; the game turns it to face the
# hall. Its counter and floor half ring reach about 7 studs into the lobby.
EXPEDITION_AT = (-7.6, RY0 + 0.5)
WALLC, PINK, MINT, CAP, TILES, TILE2 = "spa_cream", "spa_bubblegum", "spa_mint", "offwhite", "spa_tile", "tile_sky"


def _ring_sign(b, x, y, z, col, turn=0.0):
    """Over an arch, facing the hall: a disc in the room's colour with a cream face set into it. The coloured rim
    is the stay's timer, which the game or Motion-FX fills; here it is the frame and the face it fills over."""
    r = 1.0
    R = _RZ(turn) @ _STAND
    out = _RZ(turn) @ Vector((0.0, -0.06, 0.0))
    b.cyl((x, y, z), r, 0.22, col, segments=16, bevel=False, rot=R)
    b.cyl((x + out.x, y + out.y, z), r - 0.22, 0.2, "offwhite", segments=16, bevel=False, rot=R)


def _ring_stem(b, x, ya, col):
    """The neck that holds a ring sign on its door plate (issue 2461: the sign hung in the air over the plate and in
    front of it). It starts inside the plate's top (WING_ARCH + 0.5), runs back into the plate and ends inside the
    disc's rim (its foot is WING_ARCH + 0.5 too, 0.08 in front), below the cream face, so none of its faces lies in
    another part's plane."""
    lo, hi = WING_ARCH + 0.42, WING_ARCH + 0.70
    b.box((x, ya - 0.245, (lo + hi) / 2), (0.3, 0.19, hi - lo), col, bevel=False)


BACK_HOLES = ()                    # (x, width, z from, z to) openings through the back wall: real windows (3575)


def _back_wall(b, xa, xb, yi, y1):
    """The back wall between the side walls, with an opening for each of BACK_HOLES: a slab under them, one over
    them and pieces between (issue 3575). The pieces between stand 0.002 in from both faces, so no face of theirs
    lies in a slab's plane."""
    z_lo, z_hi = -BASE - 0.046, WING_H              # (issue 3608) down to the ground past the plot's slab
    cx, cy, w, t = (xa + xb) / 2, (yi + y1) / 2, xb - xa + 0.02, y1 - yi
    if not BACK_HOLES:
        b.box_base((cx, cy, z_lo), (w, t, z_hi - z_lo), WALLC, bevel=False)
        return
    h0, h1 = min(h[2] for h in BACK_HOLES), max(h[3] for h in BACK_HOLES)
    b.box_base((cx, cy, z_lo), (w, t, h0 - z_lo), WALLC, bevel=False)
    b.box_base((cx, cy, h1), (w, t, z_hi - h1), WALLC, bevel=False)
    edges = [xa - 0.01]
    for x, hw, _, _ in sorted(BACK_HOLES):
        edges += [x - hw / 2, x + hw / 2]
    edges.append(xb + 0.01)
    for a, c in zip(edges[::2], edges[1::2]):
        b.box_base(((a + c) / 2, cy, h0 - 0.02), (c - a, t - 0.004, h1 - h0 + 0.04), WALLC, bevel=False)


def _wing_shell(b, art, walls=None, bands=None, roof=None):
    """Floor, walls, bands and roof into `b`; the lining on the spa wall's back into `art`. (issue 3619) The outer
    walls, the bands outside and the roof slab go into `walls`, `bands` and `roof` when given: the models
    `<name>_Wall`, `_Bands` and `_Roof`, which the worn wall look paints as it paints the spa's (SpaOutside)."""
    walls, bands, roof = walls or b, bands or b, roof or b
    x0, x1 = WING_X
    xa, xb = x0 + WING_SIDE_T, x1 - WING_SIDE_T        # the side walls' inner faces
    y0, yi, y1 = RY0, WING_YI, WING_Y1
    cx, cy = (x0 + x1) / 2, (y0 + yi) / 2
    # the floor: the spa's tile, its sky check and its bubblegum border
    # (issue 3608) down to the ground: the playroom stands 12.6 past the plot's slab, and there the floor and the walls
    # stood 0.5 over the town's grass with a gap under them. Under the plot it is all inside the plot's slab.
    b.box_base((cx, (y0 + y1) / 2, -BASE), (x1 - x0 - 0.02, y1 - y0 - 0.02, FLOOR_UP + BASE), TILES, bevel=False)
    nx, ny = round((xb - xa) / 4.0), round((yi - y0) / 4.4)
    w, d = (xb - xa) / nx, (yi - y0) / ny
    for i in range(nx):
        for j in range(ny):
            if (i + j) % 2 == 0:
                b.box_base((xa + w * (i + 0.5), y0 + d * (j + 0.5) + 0.02, FLOOR_UP - 0.025), (w - 0.02, d - 0.06, 0.045), TILE2,
                           bevel=False)
    t = 0.6
    for x in (xa + t / 2, xb - t / 2):
        b.box_base((x, cy, FLOOR_UP - 0.015), (t, yi - y0 - 0.04, 0.055), PINK, bevel=False)
    for y in (y0 + t / 2, yi - t / 2):
        b.box_base(((xa + xb) / 2, y, FLOOR_UP - 0.015), (xb - xa - 2 * t - 0.02, t, 0.055), PINK, bevel=False)
    # a threshold, its top 0.09 over the spa's floor tiles at the door (at 0.05 it flickered with them, issue 2461)
    b.box_base((0, 0, -SINK), (DOOR_W - 0.1, WALL_T + 0.3, 0.15 + SINK), RAIL, bevel=False)
    # the walls: the sides carry on the spa's, the back one between them
    for sx, x in ((-1, x0 + WING_SIDE_T / 2), (1, x1 - WING_SIDE_T / 2)):
        walls.box_base((x, (y0 + y1) / 2, -BASE - 0.05), (WING_SIDE_T, y1 - y0, WING_H + BASE + 0.05), WALLC,
                       bevel=False)
        # the band outside, from 0.01 behind the spa's own band's end (it ends 0.07 past the spa's back wall), so the
        # two read as one band (issue 3608: a 0.08 gap showed as a dark seam), and down to the ground
        bands.box_base((x + sx * (WING_SIDE_T / 2 + 0.08), (y0 + y1) / 2 + 0.085, -BASE - 0.06), (0.2, y1 - y0 + 0.01,
                       3.0 - 0.02 + BASE + 0.06), PINK, bevel=False)
        xi = x - sx * WING_SIDE_T / 2                                                    # this wall's inner face
        # starts inside the spa-wall lining (its back face is at y0 - WALL_SINK), so its end face is buried, not level with it
        b.box_base((xi - sx * 0.08, (y0 + 0.03 + yi + 0.02) / 2, -0.013), (0.2, yi - y0 - 0.01, 2.5), MINT, bevel=False)
        b.box_base((xi - sx * 0.12, cy, 2.44), (0.3, yi - y0 + 0.09, 0.26), CAP, bevel=False)
    _back_wall(walls, xa, xb, yi, y1)
    bands.box_base((cx, y1 + 0.08, -BASE - 0.066), (x1 - x0 + 0.3, 0.2, 3.0 - 0.016 + BASE + 0.066), PINK,
               bevel=False)                                                              # the band outside, the back
    b.box_base(((xa + xb) / 2, yi - 0.08, -0.008), (xb - xa - 0.4, 0.2, 2.5), MINT, bevel=False)
    b.box_base(((xa + xb) / 2, yi - 0.12, 2.445), (xb - xa - 0.56, 0.3, 0.26), CAP, bevel=False)
    # the lining on the spa wall's back, in runs between the two doorways (clear of the door frames) and over them.
    # It is thick enough to cover the bubblegum band that runs round the outside of the spa's back wall.
    ws = WALL_SINK
    d2a, d2b = WING_DOOR2
    runs = ((xa, -DOOR_W / 2 - 0.52), (DOOR_W / 2 + 0.52, d2a - 0.52), (d2b + 0.52, xb))
    for k, (a, c) in enumerate(runs):
        art.box_base(((a + c) / 2, y0 + (0.24 - ws) / 2, FLOOR_UP), (c - a, 0.24 + ws, WING_H - FLOOR_UP), WALLC,
                     bevel=False)
        a2, c2 = a + (0.2 if k == 0 else 0.0), c - (0.2 if k == 2 else 0.0)              # clear of the side bands
        b.box_base(((a2 + c2) / 2, y0 + (0.4 - ws) / 2 - 0.002, -0.01), (c2 - a2 - 0.02, 0.4 + ws + 0.004, 2.5), MINT,
                   bevel=False)
        a3, c3 = a + (0.28 if k == 0 else 0.0), c - (0.28 if k == 2 else 0.0)
        b.box_base(((a3 + c3) / 2, y0 + (0.46 - ws) / 2 - 0.004, 2.447), (c3 - a3 - 0.04, 0.46 + ws + 0.008, 0.26), CAP,
                   bevel=False)
    for k, (a, c) in enumerate(((-DOOR_W / 2 - 0.52, DOOR_W / 2 + 0.52), (d2a - 0.52, d2b + 0.52))):
        art.box_base(((a + c) / 2, y0 + (0.23 - ws) / 2 - 0.002 * k, DOOR_H + 0.62), (c - a + 0.02, 0.23 + ws,
                     WING_H - DOOR_H - 0.62 - 0.004), WALLC, bevel=False)
    # the roof: a mint slab from the spa's back wall, 0.5 out past the wing's walls like the spa's own roof boards.
    # (issue 3608) The walk-in spa stands 4 studs taller (plot.INSIDE_WALL_H), so the wing is a lower annex against
    # its back wall: the slab starts 0.02 off that wall (its eave no longer covers the first half stud), and the
    # cream parapet that stood on the slab's back and sides is gone: from the side it read as a wall stacked on the
    # roof, out of line with the spa's eave ("the sectioned outlines of the spa on the outside")
    ry0, ry1 = RY0 + 0.02, y1 + 0.5
    roof.box_base((cx, (ry0 + ry1) / 2, WING_H), (x1 - x0 + 1.0, ry1 - ry0, 0.8), MINT, bevel=False)


def _wing_bed(b, d, x, col, k):
    """A round bed in the room's colour with a cream cushion, a rolled rim behind and a pillow; a bedside mat."""
    y = WING_BED_Y
    b.cyl_base((x, y, FLOOR_UP - 0.01), 1.4, 0.45, col, segments=14)
    b.cyl_base((x, y, FLOOR_UP + 0.4), 1.18, BED_TOP - FLOOR_UP - 0.4, "offwhite", segments=14, bevel=False)
    for a in range(-60, 61, 30):
        r = math.radians(90 + a)
        d.sphere((x + 1.18 * math.cos(r), y + 1.18 * math.sin(r), FLOOR_UP + 0.62), 0.36, col, segments=6, rings=4)
    d.box((x + 0.55, y + 0.55, BED_TOP + 0.12), (0.8, 0.5, 0.26), WALLC, rot=_RZ(-25))
    d.box_base((x, y - 2.0, FLOOR_UP + 0.01), (2.2, 0.9, 0.05 + 0.004 * k), col, bevel=False)


def _wing_rooms(b, d):
    """Eight alcoves along the back wall between low partitions, a post and an arch beam across each front. Rooms
    1 to 4 have the room's colour on the beam and the back panel, a plate of pips, a ring sign and a bed. Rooms 5
    to 8 are bare: a cream beam and nothing inside."""
    xa, xb = WING_X[0] + WING_SIDE_T, WING_X[1] - WING_SIDE_T
    ya, yb = WING_ROOM_Y0, WING_YI
    n = round((xb - xa) / WING_PITCH)
    for k in range(n + 1):                             # the end partitions sit on the side walls' bands
        x = min(max(xa + k * WING_PITCH, xa + 0.32), xb - 0.32)
        b.box_base((x, (ya + yb) / 2 + 0.01 * k, FLOOR_UP - 0.02), (0.28, yb - ya - 0.02 * k, WING_PART + 0.002 * k),
                   WALLC, bevel=False)
        b.box_base((x, ya + 0.01, FLOOR_UP - 0.023 - 0.003 * k), (0.42, 0.42, WING_ARCH + 0.3), RAIL, bevel=False)
    for room, x in sorted(WING_ROOM_X.items()):
        open_ = room <= len(ROOMS)
        col = ROOMS[room - 1] if open_ else WALLC
        b.box((x, ya + 0.01, WING_ARCH + 0.004 * room), (WING_PITCH - 0.40, 0.3, 0.5), col, bevel=False)
        if not open_:
            continue
        b.box((x, ya - 0.17, WING_ARCH + 0.05), (1.5, 0.08, 0.9), "offwhite", bevel=False)              # the door plate
        for j in range(room):                                                                          # its pips
            d.cyl((x + (j - (room - 1) / 2) * 0.3, ya - 0.23, WING_ARCH + 0.05), 0.1, 0.05, "nose_bubblegum",
                  segments=8, bevel=False, rot=_STAND)
        b.box_base((x, yb - 0.04 - 0.002 * room, 2.72), (WING_PITCH - 1.2, 0.1, WING_PART - 2.72), col,
                   bevel=False)                                                                        # back panel
        _ring_sign(b, x, ya - 0.4, WING_ARCH + 1.5, col)
        _ring_stem(b, x, ya, col)
        _wing_bed(b, d, x, col, room)


def _wing_desk(b, d):
    """The front desk on the spa wall between the two doorways, facing the rooms: a butter counter, a bell, a guest
    book, the key board on the wall behind it and the mat where a guest waits."""
    x, y = WING_DESK
    b.box_base((x, y, FLOOR_UP - 0.02), (4.2, 1.5, 2.5), RAIL)
    b.box_base((x, y + 0.05, FLOOR_UP + 2.46), (4.6, 1.9, 0.24), WALLC)                          # the counter top
    b.box((x, y + 0.78, FLOOR_UP + 1.3), (3.4, 0.08, 1.5), LOW, bevel=False)                    # a sky front panel
    d.cyl((x, y + 0.84, FLOOR_UP + 1.35), 0.5, 0.06, "nose_bubblegum", segments=10, bevel=False, rot=_STAND)
    for dx, dz in ((-0.34, 0.5), (0.0, 0.62), (0.34, 0.5)):                                     # a pink paw on it
        d.cyl((x + dx, y + 0.85, FLOOR_UP + 1.35 + dz), 0.17, 0.07, "nose_bubblegum", segments=8, bevel=False,
              rot=_STAND)
    top = FLOOR_UP + 2.7
    bx, by = x - 1.1, y + 0.3                                                                   # the bell
    d.cyl_base((bx, by, top), 0.42, 0.08, "metal", segments=10, bevel=False)
    d.sphere((bx, by, top + 0.08), 0.36, RAIL, segments=10, rings=6, scale=(1, 1, 0.8))
    d.cyl_base((bx, by, top + 0.34), 0.08, 0.12, "nose_bubblegum", segments=6, bevel=False)
    d.box_base((x + 0.5, y + 0.25, top), (1.1, 0.8, 0.07), "spa_mint", bevel=False, rot=_RZ(8))  # the guest book
    d.box_base((x + 0.5, y + 0.25, top + 0.06), (0.98, 0.7, 0.04), "offwhite", bevel=False, rot=_RZ(8))
    d.cyl_base((x + 1.6, y - 0.2, top), 0.2, 0.34, "spa_bubblegum", segments=8)                 # a pen pot
    wy = RY0 + 0.24                                                                             # the lining's face
    b.box((x, wy + 0.06 - WALL_SINK / 2, 6.4), (3.2, 0.12 + WALL_SINK, 1.6), RAIL, bevel=False)  # the key board
    for i, col in enumerate(ROOMS):
        kx = x - 1.05 + 0.7 * i
        d.box((kx, wy + 0.16, 6.75), (0.12, 0.08, 0.12), "metal", bevel=False)
        d.box((kx, wy + 0.165, 6.3), (0.34, 0.09, 0.5), col, bevel=False)
    mx, my = WING_MAT
    d.box_base((mx, my, FLOOR_UP + 0.01), (2.6, 2.0, 0.05), "spa_bubblegum", bevel=False)
    d.box_base((mx, my, FLOOR_UP + 0.012), (2.2, 1.6, 0.065), WALLC, bevel=False)


def _wing_lamps(mat):
    """Pendant lamps along the hall; the warm parts are `_Bulbs`, lit at night."""
    b, g = Builder(), Builder()
    for k, px in enumerate(WING_LAMPS):
        py = 4.6
        b.cyl_base((px, py, 9.5), 0.06, WING_H + 0.02 - 9.5, "metal", segments=6, bevel=False)
        b.cyl_base((px, py, 8.8), 1.1, 0.7, RAIL, segments=10, radius2=0.4, bevel=False)
        g.sphere((px, py, 8.75), 0.5, "lamp_warm", segments=8, rings=5)
    return [_tris(b.finalize(WING_NAME + "_Lamp_Decor", mat)), _tris(g.finalize(WING_NAME + "_Bulbs", mat))]


def _wing_lock(room, mat):
    """A room before it is built: caution tape crossed between two striped posts across the alcove's front and a
    plate with a little hammer. Each is its own object, so the game removes one when its room is built."""
    x = WING_ROOM_X[room]
    y = WING_ROOM_Y0 - 0.75
    half = WING_PITCH / 2 - 0.6
    b = Builder()
    for sx in (1, -1):
        px = x + sx * half
        b.cyl_base((px, y, FLOOR_UP - 0.012), 0.3, 0.137, backdoor.STRIPE, segments=8, bevel=False)   # into the floor
        b.cyl_base((px, y, FLOOR_UP + 0.1), 0.1, 2.5, backdoor.SIGNAL, segments=6, bevel=False)
        b.cyl_base((px, y, FLOOR_UP + 1.3), 0.115, 0.5, "offwhite", segments=6, bevel=False)
        b.box((px, y, FLOOR_UP + 2.63), (0.32, 0.32, 0.12), backdoor.TAPE, bevel=False)
    lo, hi = FLOOR_UP + 0.75, FLOOR_UP + 2.45
    backdoor._tape(b, x - half + 0.07, hi, x + half - 0.07, lo, ty=y - 0.16, k=0.45)
    backdoor._tape(b, x - half + 0.07, lo, x + half - 0.07, hi, ty=y - 0.25, k=0.45)    # in front of the first
    for tx, tz in ((x - half + 0.07, lo), (x + half - 0.07, hi)):     # its ends wrapped back round the posts: its
        b.box((tx, y - 0.19, tz), (0.12, 0.28, 0.16), backdoor.TAPE, bevel=False)    # knots stop 0.08 short (2461)
    pz = FLOOR_UP + 0.62
    b.box((x, y - 0.025, pz), (1.3, 0.1, 0.62), RAIL, bevel=False)
    b.box((x, y - 0.08, pz), (1.12, 0.06, 0.46), "offwhite", bevel=False)
    b.box((x - 0.05, y - 0.13, pz - 0.02), (0.08, 0.05, 0.34), "wood_light", bevel=False, rot=Matrix.Rotation(0.6, 3, "Y"))
    b.box((x + 0.07, y - 0.135, pz + 0.1), (0.3, 0.07, 0.15), backdoor.SIGNAL, bevel=False, rot=Matrix.Rotation(0.6, 3, "Y"))
    # the plate hangs from the tapes' crossing on two cords (issue 2461: it hung in the air in front of the posts)
    top = Vector((x, y - 0.16, (lo + hi) / 2 + 0.06))
    for sx in (1, -1):
        _cord(b, Vector((x + sx * 0.45, y - 0.03, pz + 0.26)), top, "metal")
    return _tris(b.finalize(f"{WING_NAME}_Room{room}Lock_Decor", mat))


def _cord(b, a, c, swatch, t=0.04):
    """A thin straight cord from point a to point c, as a block turned along the line between them."""
    v = c - a
    rot = v.to_track_quat("Z", "Y").to_matrix()
    b.box(tuple((a + c) / 2), (t, t, v.length), swatch, bevel=False, rot=rot)


def _wing_site(room, mat):
    """Room 3 or 4 while its build runs: a stepladder, a paint pot and two planks in the alcove, beside the bed."""
    x = WING_ROOM_X[room]
    b = Builder()
    # everything stands in the floor (issue 2461: the ladder, pot and planks hung 0.01 to 0.1 over it); the floor's
    # checks and borders stand 0.02 and 0.04 over FLOOR_UP, so a foot at FLOOR_UP - 0.01 shares no plane with them
    _ladder(b, x - 2.1, WING_ROOM_Y0 + 0.9, FLOOR_UP + 0.005, turn=20)
    backdoor._pot(b, x + 2.2, WING_ROOM_Y0 + 0.6, FLOOR_UP - 0.012, ROOMS[room - 1], room)
    for k, dx in enumerate((1.9, 2.3)):                    # the second plank lies over the first
        b.box((x + dx, WING_ROOM_Y0 + 2.4 + 0.3 * k, FLOOR_UP + 0.05 + 0.105 * k), (0.5, 3.0, 0.12),
              "wood_light" if k else "caramel_wood", rot=_RZ(8 - 14 * k))
    return _tris(b.finalize(f"{WING_NAME}_Room{room}Build_Decor", mat))


def _shell_parts(name, mat, walls, bands, roof):
    """(issue 3619) The annex's outer walls, outside bands and roof as their own models, for the worn wall look."""
    return [_tris(walls.finalize(name + "_Wall", mat)), _tris(bands.finalize(name + "_Bands", mat)),
            _tris(roof.finalize(name + "_Roof", mat))]


def build_hotel_wing(mat):
    b, a, d = Builder(), Builder(), Builder()
    w, n, r = Builder(), Builder(), Builder()
    _wing_shell(b, a, w, n, r)
    _wing_rooms(b, d)
    _wing_desk(b, d)
    out = [_tris(b.finalize(WING_NAME, mat)), _tris(a.finalize(WING_NAME + "_WallArt", mat)),
           _tris(d.finalize(WING_NAME + "_Decor", mat))] + _wing_lamps(mat)
    out += _shell_parts(WING_NAME, mat, w, n, r)
    out += [_wing_lock(n, mat) for n in range(3, 9)]
    out += [_wing_site(3, mat), _wing_site(4, mat)]
    return out


def hotel_wing_rbx_extras():
    def at(x, y, z=FLOOR_UP, turn=0.0):
        return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
    d2 = (WING_DOOR2[0] + WING_DOOR2[1]) / 2
    atts = [(WING_NAME, "SpotHotelEnter", at(0.0, RY0 + 1.6)),
            (WING_NAME, "SpotHotelEnter2", at(d2, RY0 + 1.6)),
            (WING_NAME, "SpotHotelDesk", at(WING_MAT[0], WING_MAT[1], FLOOR_UP + 0.1)),
            (WING_NAME, "SpotExpeditionDesk", at(EXPEDITION_AT[0], EXPEDITION_AT[1], FLOOR_UP, 180.0)),
            (WING_NAME, "SpotHotelBell", at(WING_DESK[0] - 1.1, WING_DESK[1] + 0.3, FLOOR_UP + 3.2))]
    for room, x in sorted(WING_ROOM_X.items()):
        z = BED_TOP if room <= len(ROOMS) else FLOOR_UP
        atts.append((WING_NAME, f"SpotHotelRoom{room}", at(x, WING_BED_Y, z)))
        atts.append((WING_NAME, f"SpotHotelSign{room}", at(x, WING_ROOM_Y0 - 0.4, WING_ARCH + 1.5)))
    return {"attachments": atts,
            "attributes": {"FloorUp": {"Float64": FLOOR_UP}, "Rooms": len(ROOMS),
                           "RoomsLater": len(WING_ROOM_X) - len(ROOMS), "Wing": {"Bool": True},
                           "GuestScale": {"Float64": GUEST_SCALE}}}



# -- the playroom (issue 2544, switch hotelPlay) ---------------------------------------------------------------------
# Derek, 2026-12-09: "make the cat hotels nicer. You can expand the back again to be like 2 times longer. It just feels
# very cramped with all the stalls ... They can just check out at the front, and that's where you get your rewards.
# And then you can have like a play area where the cats just wander from position to position" and "Don't want the
# cat hotel to be like stalls ... lots of toys and places to run around or tunnels to run through or cat trees to
# climb or cat beds to sit in ... or food bowls to eat from".
# `CleanACat_Area_HotelPlay` is the wing with no rooms, twice as deep (the back wall at y 25.6, 12 studs past the
# plot's back fence: the walk-in street's hedge and trees stand behind it, street.DEEP_YARD), laid out like the
# cage-free playrooms of real cat hotels and cat cafes: a lobby at the front with the desk and a check-out rug, and
# behind it one open playroom with three cat trees, four round beds, a tunnel, a feeding station with three bowls,
# steps of wall shelves up the left wall, two window perches, a cat condo, scratching posts, toys and play rugs.
# Same pivot and spot names as the wing for the way in, the desk and the bell. New Attachments:
#   SpotHotelPlay1..N   where a guest cat may sit or lie while it plays, turned the way it faces there. The model's
#                       attribute PlayKinds lists each spot's kind in order (bed, tree, tunnel, bowl, shelf, perch,
#                       condo, toy), comma separated
#   SpotHotelOut1..8    the check-out rug's cushions in front of the desk: where a cat whose stay is over waits
# No SpotHotelRoom or SpotHotelSign: the game puts the guests' own bubble spots on the cats (HotelService).
# The model's attribute PlayBlocks (issue 2990, switch hotelPath) lists the floor footprint of every piece a walking
# cat must go round, in Roblox's frame about the pivot (X, Z): "r,x,z,ux,uz,hx,hz" a box (middle, its X axis, half
# sizes) or "c,x,z,r" a round piece, joined by ";". PlayBounds is "x0,z0,x1,z1", the walls' inner faces. The game's
# HotelPathRules walks the guests round them. Pieces up a wall over a cat's head (shelves, perches, lamps) and flat
# ones (rugs, mats, the check-out cushions) are not blocks; the tunnel is its two sides, so a cat runs through it.
# Derek, 2026-12-12: "cats walking through cat tunnel diagonally make sure they path around properly not through
# stuff" and "make cat bed locations in cat hotel better placed also": the four beds stand in nooks by the walls
# (under the shelf steps, by the back wall either side of the window perches, by the right wall), out of the lanes.
PLAY_NAME = "CleanACat_Area_HotelPlay"
PLAY_YI, PLAY_Y1 = 24.8, 25.6     # the back wall's inner and outer face: twice the wing's depth from the spa wall
PLAY_LOBBY = 7.2                  # the lobby's back edge: the playroom's rugs and toys stay behind it
PLAY_OUT_Y = 6.5                  # the check-out rug's middle
PLAY_OUT_X = (7.0, 11.0, 5.0, 13.0, 3.0, 15.0, 1.0, 17.0)       # its cushions, the first four nearest the desk
PERCH_X = (-2.5, 9.0)             # the window perches on the back wall
PANE_W, PANE_Z0, PANE_Z1 = 2.6, FLOOR_UP + 3.3, FLOOR_UP + 6.4   # their openings through it (issue 3575)
PLAY_LAMPS = ((-6.0, 4.6), (6.0, 4.6), (18.0, 4.6), (30.0, 4.6), (-4.0, 15.5), (12.0, 15.5), (28.0, 15.5))
SISAL, PLAYC = "cardboard", ("spa_bubblegum", "pastel_sky", "spa_mint", "pastel_butter", "pastel_lilac")
PLAY_SPOTS = []                   # (kind, x, y, z, turn), filled as the pieces are built
PLAY_BLOCKS = []                  # ("r", x, y, hx, hy, turn) or ("c", x, y, r): floor footprints, Blender frame


def _spot(kind, x, y, z, turn=0.0):
    PLAY_SPOTS.append((kind, x, y, z, turn))


def _block_box(x, y, hx, hy, turn=0.0):
    PLAY_BLOCKS.append(("r", x, y, hx, hy, turn))


def _block_round(x, y, r):
    PLAY_BLOCKS.append(("c", x, y, r))


def play_blocks_attribute():
    """PLAY_BLOCKS in Roblox's frame (Blender (x, y, z) is Roblox (-x, z, y)): see the notes over PLAY_NAME."""
    out = []
    for blk in PLAY_BLOCKS:
        if blk[0] == "c":
            _, x, y, r = blk
            out.append(f"c,{-x:.2f},{y:.2f},{r:.2f}")
        else:
            _, x, y, hx, hy, turn = blk
            a = math.radians(turn)
            out.append(f"r,{-x:.2f},{y:.2f},{-math.cos(a):.4f},{math.sin(a):.4f},{hx:.2f},{hy:.2f}")
    return ";".join(out)


def _play_shell(b, art, walls=None, bands=None, roof=None):
    """The wing's floor, walls, bands and roof, carried back to PLAY_YI."""
    global WING_YI, WING_Y1, BACK_HOLES
    old = WING_YI, WING_Y1, BACK_HOLES
    WING_YI, WING_Y1 = PLAY_YI, PLAY_Y1
    BACK_HOLES = tuple((x, PANE_W, PANE_Z0, PANE_Z1) for x in PERCH_X)
    try:
        _wing_shell(b, art, walls, bands, roof)
    finally:
        WING_YI, WING_Y1, BACK_HOLES = old


def _cat_tree(b, d, x, y, levels, col, turn=0.0):
    """A cat tree: a carpeted base and platforms going up in a zigzag, each held by a thick sisal post that stands
    on the piece under it, under both platforms' overlap (issue 3031: the old posts stood off the platforms' middles,
    so the platforms looked hung in the air, and a pompom dangled under each); a cup bed on top. A sitting guest
    (1.85 tall) fits under the next platform: levels 2.3 apart, the platforms 1.4 apart across."""
    R = _RZ(turn)

    def p(dx, dy):
        v = R @ Vector((dx, dy, 0.0))
        return x + v.x, y + v.y

    b.box_base((x, y, FLOOR_UP - 0.01), (2.8, 2.8, 0.4), col, rot=R)
    _block_box(x, y, 1.4, 1.4, turn)                              # the base
    b.box_base((x, y, FLOOR_UP + 0.38), (2.5, 2.5, 0.06), "offwhite", bevel=False, rot=R)
    z = FLOOR_UP + 0.44
    offs = ((0.7, 0.7), (-0.7, -0.65), (0.65, -0.7))
    prev = (0.0, 0.0)
    for k, h in enumerate(levels):
        ox, oy = offs[k % 3]
        mx, my = (ox if k == 0 else (prev[0] + ox) / 2), (oy if k == 0 else (prev[1] + oy) / 2)
        px, py = p(mx, my)                                         # the post: under both platforms
        top = FLOOR_UP + h
        b.cyl_base((px, py, z - 0.03), 0.4, top - z + 0.06, SISAL, segments=12, bevel=False)
        nb = max(1, round((top - z) / 1.0))                        # sisal wraps: a darker band now and then
        for j in range(nb):
            d.cyl((px, py, z + (top - z) * (j + 0.5) / nb), 0.43, 0.12, "caramel_wood", segments=12, bevel=False)
        qx, qy = p(ox, oy)
        last = k == len(levels) - 1
        size = 2.5
        b.box_base((qx, qy, top), (size, size, 0.26), col, rot=R)
        b.box_base((qx, qy, top + 0.26), (size - 0.2, size - 0.2, 0.05 + 0.003 * k), "offwhite", bevel=False, rot=R)
        st = top + 0.31 + 0.003 * k
        if last:                                                   # a cup bed on the top platform
            d.ring((qx, qy, st + 0.18), 0.9, 0.24, 0.36, col, segments=12, bevel=False)
            d.cyl_base((qx, qy, st - 0.005), 0.7, 0.1, "offwhite", segments=12, bevel=False)
            _spot("tree", qx, qy, st + 0.1, turn)
        else:
            # the guest sits on the side away from the next post
            nx, ny = offs[(k + 1) % 3]
            ax, ay = ox - (ox + nx) / 2, oy - (oy + ny) / 2
            n = math.hypot(ax, ay) or 1.0
            sx, sy = p(ox + 0.5 * ax / n, oy + 0.5 * ay / n)
            _spot("tree", sx, sy, st, turn)
        prev = (ox, oy)
        z = top + 0.26


def _bed(b, d, x, y, col, k, turn=0.0):
    """A plush round bed (Catch a Cat Cafe's cat bed, issue 3031): a base, a cream cushion and a rim of twelve
    padded pieces, high at the back (by the wall) and dipping at the front where a cat steps in, with piping on top.
    No balls: the old rim of six balls cost 2,500 triangles a bed and read as lumps."""
    R_, RIM, n = 1.45, 0.4, 12
    b.cyl_base((x, y, FLOOR_UP - 0.022), R_, 0.142, col, segments=16, bevel=False)    # its foot under the rugs' feet
    b.cyl_base((x, y, FLOOR_UP + 0.1), R_ - RIM + 0.03, BED_TOP - FLOOR_UP - 0.1, "offwhite", segments=14,
               bevel=False)
    front = math.radians(270.0 + turn)                             # the way the guest faces: out into the room
    chord = 2 * R_ * math.sin(math.pi / n) * 1.04
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        f = max(0.0, math.cos(a - front))
        h = 0.95 - 0.42 * f * f
        rr = R_ - RIM / 2
        cx, cy = x + rr * math.cos(a), y + rr * math.sin(a)
        b.box_base((cx, cy, FLOOR_UP + 0.1), (RIM, chord, h), col, rot=_RZ(math.degrees(a)))
        d.box_base((cx, cy, FLOOR_UP + 0.08 + h - 0.006 * (i % 2)), (RIM - 0.14, chord - 0.02, 0.07 + 0.008 * (i % 2)), "offwhite",
                   bevel=False, rot=_RZ(math.degrees(a)))
    _block_round(x, y, R_ + 0.05)
    _spot("bed", x, y, BED_TOP, turn)


def _tunnel(b, d, x, y, length=7.0, r=1.5, wall=0.9, col="pastel_lilac"):
    """A crinkle tunnel along X standing on the floor (issue 3031: the old one was a half round sunk to its middle,
    1.15 high, and a guest's head came out of the top): straight sides from the floor to `wall`, a half round over
    them, so the inside is 2.4 high and 3 wide; stripes round it and a soft mat inside. Open at both ends."""
    t, n = 0.16, 9
    z0 = FLOOR_UP + wall
    for sy in (-1, 1):                                             # the sides
        b.box_base((x, y + sy * r, FLOOR_UP - 0.01), (length, t, wall + 0.02), col, bevel=False)
    for k in range(n):                                             # the round top: slats with their height along it
        a = math.pi * (k + 0.5) / n
        cz, cy = math.sin(a) * r, math.cos(a) * r
        b.box((x, y + cy, z0 + cz), (length, t, 2 * r * math.sin(math.pi / n / 2) * 1.08), col, bevel=False,
              rot=Matrix.Rotation(a, 3, "X"))
    ro = r + t / 2 + 0.03                                          # stripes stand 0.03 proud of the skin
    for j in range(6):
        rx = x - length / 2 + 0.25 + j * (length - 0.5) / 5
        cs = "spa_bubblegum" if j % 2 else "offwhite"
        for sy in (-1, 1):
            d.box_base((rx, y + sy * ro, FLOOR_UP - 0.005), (0.24, 0.06, wall + 0.03), cs, bevel=False)
        for k in range(n):
            a = math.pi * (k + 0.5) / n
            cz, cy = math.sin(a) * ro, math.cos(a) * ro
            d.box((rx, y + cy, z0 + cz), (0.24, 0.06, 2 * ro * math.sin(math.pi / n / 2) * 1.08), cs, bevel=False,
                  rot=Matrix.Rotation(a, 3, "X"))
    d.box_base((x, y, FLOOR_UP - 0.012), (length - 0.3, 2 * r - 0.3, 0.07), "offwhite", bevel=False)  # the mat
    for sy in (-1, 1):                                             # its sides from the floor to a cat's back
        _block_box(x, y + sy * (r - 0.05), length / 2, 0.25)
    _spot("tunnel", x, y, FLOOR_UP + 0.06, 90.0)                  # inside, looking out of one end
    _spot("tunnel", x - length / 2 - 1.0, y, FLOOR_UP + 0.02, 90.0)


def _bowl(b, d, x, y, band, food, k):
    """A cat bowl (Catch a Cat Cafe's, issue 3031): a cream body flaring up, a coloured band and rim, two ears on the
    back rim, a paw on the front and the food heaped over the rim."""
    z = FLOOR_UP + 0.07
    b.cyl_base((x, y, z), 0.5, 0.42, "cream", segments=16, radius2=0.66)
    d.cyl_base((x, y, z + 0.11), 0.585, 0.14, band, segments=16, radius2=0.625, bevel=False)
    d.cyl_base((x, y, z + 0.38), 0.71, 0.08 + 0.002 * k, band, segments=16, bevel=False)
    rim = z + 0.46 + 0.002 * k
    d.sphere((x, y, rim - 0.04), 0.6, food, segments=14, rings=7, scale=(1.0, 1.0, 0.42))
    for sx in (-1, 1):                                             # ears on the back rim, sunk into it
        d.fan((x + sx * 0.32, y + 0.45, rim - 0.04), (0.0, 0.0), [(-0.2, 0.0), (0.0, 0.36), (0.2, 0.0)], 0.1, band,
              rot=_STAND)
    py = y - 0.6                                                   # the paw on the band, facing the cats
    d.cyl((x, py, z + 0.18), 0.1, 0.06, "offwhite", segments=10, bevel=False, rot=_STAND)
    for dx, dz in ((-0.12, 0.1), (0.0, 0.15), (0.12, 0.1)):
        d.cyl((x + dx, py - 0.02, z + 0.18 + dz), 0.04, 0.05, "offwhite", segments=6, bevel=False, rot=_STAND)


def _feeding(b, d, x0, y):
    """A feeding station against the back wall: a mint mat, three cat bowls and a water fountain."""
    d.box_base((x0 + 4.0, y, FLOOR_UP - 0.01), (9.0, 2.2, 0.07), "spa_mint", bevel=False)
    d.box_base((x0 + 4.0, y, FLOOR_UP - 0.012), (8.6, 1.8, 0.086), "offwhite", bevel=False)
    for k, (dx, food) in enumerate(((1.0, "kibble"), (3.5, "fish_belly"), (6.0, "treat_tan"))):
        bx = x0 + dx
        _bowl(b, d, bx, y + 0.1, ("bowl_red", "pastel_sky", "spa_bubblegum")[k], food, k)
        _spot("bowl", bx, y - 1.25, FLOOR_UP + 0.02, 180.0)
    _block_box(x0 + 4.4, y + 0.2, 4.25, 0.8)                       # the bowls and the fountain in a row
    fx = x0 + 8.0                                                  # the water fountain
    b.cyl_base((fx, y + 0.2, FLOOR_UP + 0.07), 0.55, 0.5, "offwhite", segments=12)
    d.cyl_base((fx, y + 0.2, FLOOR_UP + 0.56), 0.42, 0.05, "water", segments=10, bevel=False)
    d.cyl_base((fx, y + 0.2, FLOOR_UP + 0.6), 0.1, 0.35, "pastel_sky", segments=6, bevel=False)


def _shelves(b, d, x_wall, ys, zs, col):
    """Steps of wall shelves on the left wall: each a plank on two brackets with a cushion pad."""
    for k, (yy, zz) in enumerate(zip(ys, zs)):
        z = FLOOR_UP + zz
        xc = x_wall - 0.035 + 0.75                                 # into the wall past the wainscot: held by it
        b.box_base((xc, yy, z), (1.5, 2.6, 0.24), "wood_light")
        for sy in (-0.9, 0.9):
            b.box_base((x_wall - 0.035 + 0.35, yy + sy, z - 0.55), (0.7, 0.2, 0.57), "caramel_wood", bevel=False)
        d.box_base((xc + 0.05, yy, z + 0.24), (1.24, 2.3, 0.07 + 0.002 * k), col if k % 2 else "pastel_lilac",
                   bevel=False)
        if k >= len(ys) - 2:
            _spot("shelf", xc + 0.05, yy, z + 0.31 + 0.002 * k, 270.0)


def _perch(b, d, g, x, y_wall):
    """A window perch on the back wall: a real window over a padded sill shelf (issue 3575, Derek 2026-12-19: "make
    the windows in the back of cat hotel actually functionable"). The opening goes through the wall (BACK_HOLES); a
    butter frame round it on both faces, a see-through pane (`g`, the _Glass object: solid, 0.85 see-through, rbx_export.CLEAR_PANES, issue 3689) in the
    wall's middle and glazing bars through the pane. Before, it was an arched sky panel painted on the wall."""
    yo = y_wall + (PLAY_Y1 - PLAY_YI)                             # the wall's outer face
    hw, z0, z1 = PANE_W / 2, PANE_Z0, PANE_Z1
    for face, y in ((-1, y_wall), (1, yo)):                       # the frame on the room face, then on the yard face
        fy = y + face * 0.04                                      # 0.02 into the wall, 0.1 proud of it
        # each piece laps 0.03 over the opening's edge, so none of its faces lies in the cut wall's planes
        d.box((x, fy, z0 - 0.155), (PANE_W + 0.78, 0.12, 0.37), RAIL, bevel=False)                  # the sill
        d.box((x, fy, z1 + 0.155), (PANE_W + 0.78, 0.12, 0.37), RAIL, bevel=False)                  # the head
        for sx in (-1, 1):                                                                         # the sides
            d.box((x + sx * (hw + 0.165), fy + face * 0.01, (z0 + z1) / 2), (0.39, 0.12, z1 - z0 - 0.062), RAIL,
                  bevel=False)
    ym = (y_wall + yo) / 2
    g.box((x, ym, (z0 + z1) / 2), (PANE_W + 0.04, 0.08, z1 - z0 + 0.04), "glass", bevel=False)      # 0.02 in the wall
    d.box((x, ym, (z0 + z1) / 2), (0.14, 0.16, z1 - z0 + 0.03), RAIL, bevel=False)                  # the glazing bars
    d.box((x, ym, z0 + (z1 - z0) * 0.55), (PANE_W + 0.03, 0.2, 0.14), RAIL, bevel=False)
    z = 2.695                                                     # on the cap rail (its top 2.705), not in it (3031)
    b.box_base((x, y_wall - 0.81, z), (2.8, 1.58, 0.22), RAIL)                    # its back 0.02 off the wall
    for sx in (-1.0, 1.0):
        b.box_base((x + sx, y_wall - 0.4, z - 0.6), (0.2, 0.7, 0.62), "caramel_wood", bevel=False)
    d.box_base((x, y_wall - 0.82, z + 0.22), (2.5, 1.36, 0.08), "spa_bubblegum", bevel=False)
    _spot("perch", x, y_wall - 0.85, z + 0.3, 0.0)


def _condo(b, d, x, y, turn=0.0):
    """A cat condo: a boxy house with a round door, a cushion on its roof and a sisal corner."""
    R = _RZ(turn)
    b.box_base((x, y, FLOOR_UP - 0.01), (2.6, 2.6, 2.4), "pastel_butter", rot=R)
    _block_box(x, y, 1.3, 1.3, turn)
    door = R @ Vector((0.0, -1.32, 0.0))
    d.cyl((x + door.x, y + door.y, FLOOR_UP + 1.0), 0.72, 0.06, "fur_charcoal", segments=14, bevel=False,
          rot=R @ _STAND)
    d.ring((x + door.x * 1.01, y + door.y * 1.01, FLOOR_UP + 1.0), 0.86, 0.16, 0.08, "spa_bubblegum", segments=14,
           bevel=False, rot=(R @ _STAND))
    d.box_base((x, y, FLOOR_UP + 2.39), (2.3, 2.3, 0.12), "pastel_lilac", bevel=False, rot=R)
    _spot("condo", x, y, FLOOR_UP + 2.51, turn)


def _scratcher(b, d, x, y, col):
    """A scratching post: a sisal post on a square base with a pompom on top."""
    b.box_base((x, y, FLOOR_UP - 0.01), (1.4, 1.4, 0.24), col)
    _block_box(x, y, 0.7, 0.7)
    b.cyl_base((x, y, FLOOR_UP + 0.22), 0.3, 2.6, SISAL, segments=10, bevel=False)
    b.cyl_base((x, y, FLOOR_UP + 2.8), 0.5, 0.16, col, segments=10, bevel=False)
    d.sphere((x, y, FLOOR_UP + 3.16), 0.24, "offwhite", segments=8, rings=5)


def _yarn(d, x, y, r, col):
    """A ball of yarn with a loose end."""
    d.sphere((x, y, FLOOR_UP + r), r, col, segments=10, rings=7)
    _block_round(x, y, r + 0.05)
    d.ring((x, y, FLOOR_UP + r), r + 0.02, 0.05, 0.08, "offwhite", segments=10, bevel=False,
           rot=Matrix.Rotation(0.6, 3, "X"))
    d.box_base((x + r + 0.5, y + 0.2, FLOOR_UP + 0.005), (1.0, 0.06, 0.13), col, bevel=False, rot=_RZ(20))


def _mouse(d, x, y, col, turn=0.0):
    """A toy mouse: a body, two ears and a tail."""
    R = _RZ(turn)
    d.sphere((x, y, FLOOR_UP + 0.2), 0.22, col, segments=8, rings=5, scale=(1.5, 1, 1), rot=R)
    _block_round(x, y, 0.4)
    for sy in (-0.12, 0.12):
        e = R @ Vector((0.22, sy, 0.0))
        d.cyl((x + e.x, y + e.y, FLOOR_UP + 0.38), 0.09, 0.03, "nose_bubblegum", segments=6, bevel=False,
              rot=R @ Matrix.Rotation(math.pi / 2, 3, "Y"))
    t = R @ Vector((-0.6, 0.0, 0.0))
    d.box((x + t.x, y + t.y, FLOOR_UP + 0.035), (0.6, 0.04, 0.04), "nose_bubblegum", bevel=False, rot=R)


def _track(b, d, x, y):
    """A ball track: a round ring on the floor with two balls in it, a cat's batting toy."""
    b.ring((x, y, FLOOR_UP + 0.12), 1.0, 0.36, 0.26, "spa_bubblegum", segments=14, bevel=False)
    _block_round(x, y, 1.2)
    d.cyl_base((x, y, FLOOR_UP - 0.005), 0.66, 0.24, "offwhite", segments=12, bevel=False)
    for a in (40.0, 220.0):
        r = math.radians(a)
        d.sphere((x + 0.82 * math.cos(r), y + 0.82 * math.sin(r), FLOOR_UP + 0.3), 0.17,
                 "pastel_butter" if a < 100 else "pastel_sky", segments=8, rings=5)


def _wand(b, d, x, y):
    """A feather wand toy in a weighted stand, bent over with a feather tuft."""
    b.cyl_base((x, y, FLOOR_UP - 0.024), 0.45, 0.214, "pastel_lilac", segments=10, bevel=False)   # under the rug
    _block_round(x, y, 0.5)
    d.box_base((x, y, FLOOR_UP + 0.18), (0.08, 0.08, 2.7), "wood_light", bevel=False)
    d.box((x + 0.55, y, FLOOR_UP + 2.6), (1.2, 0.05, 0.05), "metal", bevel=False, rot=Matrix.Rotation(0.5, 3, "Y"))
    for k, col in enumerate(("spa_bubblegum", "pastel_sky", "pastel_butter")):
        d.box((x + 1.1 + 0.03 * k, y + 0.08 * (k - 1), FLOOR_UP + 2.2 - 0.08 * k), (0.12, 0.06, 0.6), col, bevel=False,
              rot=Matrix.Rotation(0.3 * (k - 1), 3, "X"))


def _rug(d, x, y, r, cols, k):
    """A round play rug in rings."""
    for j, col in enumerate(cols):
        d.cyl_base((x, y, FLOOR_UP - 0.01 - 0.002 * j), r * (1 - 0.3 * j), 0.05 + 0.014 * j + 0.001 * k, col,
                   segments=18, bevel=False)


def _checkout(b, d):
    """The check-out rug in front of the desk: a long butter runner with a paw cushion per waiting place."""
    xs = sorted(PLAY_OUT_X)
    x0, x1 = xs[0] - 1.0, xs[-1] + 1.0
    d.box_base(((x0 + x1) / 2, PLAY_OUT_Y, FLOOR_UP - 0.01), (x1 - x0, 1.6, 0.07), RAIL, bevel=False)
    d.box_base(((x0 + x1) / 2, PLAY_OUT_Y, FLOOR_UP - 0.012), (x1 - x0 - 0.3, 1.3, 0.086), "offwhite", bevel=False)
    for k, x in enumerate(PLAY_OUT_X):
        d.cyl_base((x, PLAY_OUT_Y, FLOOR_UP + 0.07), 0.62, 0.1 + 0.002 * k, PLAYC[k % 4], segments=12, bevel=False)


def _play_room(b, d, g=None):
    g = g if g is not None else Builder()
    PLAY_SPOTS.clear()
    PLAY_BLOCKS.clear()
    # (issue 3721) no old front desk, mat or check-out rug in the playroom hotel: the Expedition check-in is the
    # lobby's one desk (Derek 2026-12-21: "also remove the old desk area"). Their spots stay for the game's code.
    _block_box(EXPEDITION_AT[0], EXPEDITION_AT[1] + 1.9, 3.3, 1.9)  # the Expedition check-in (issue 3573)
    xa, xb = WING_X[0] + WING_SIDE_T, WING_X[1] - WING_SIDE_T     # -12 to 36
    # play rugs first: the beds and toys stand on top of them
    _rug(d, 11.0, 15.0, 4.6, ("pastel_lilac", "offwhite", "spa_bubblegum"), 1)
    # (issue 3721) no rug, bed or scratching post on the left side any more: they stood right in front of the
    # Expedition check-in (Derek 2026-12-21: "remove the decorations like bed and stand from right in front of
    # expeditions")
    _rug(d, 31.4, 11.9, 2.0, ("pastel_sky", "offwhite"), 3)
    # cat trees: two tall ones in the back corners and a small one in the middle
    _cat_tree(b, d, xa + 3.6, PLAY_YI - 3.6, (2.2, 4.5, 6.8), "spa_bubblegum", 0.0)
    _cat_tree(b, d, xb - 3.6, PLAY_YI - 3.6, (2.3, 4.6, 6.9), "pastel_sky", 0.0)
    _cat_tree(b, d, 19.5, 12.2, (2.2, 4.5), "spa_mint", 0.0)
    # beds in quiet nooks by the walls, out of the lanes (issue 2990), each turned with its rim to the wall:
    # by the back wall between the corner tree and the first window, between the second window and
    # the feeding station, and by the right wall between the scratching post and the condo
    _bed(b, d, 34.0, 11.7, "pastel_sky", 2, -90.0)
    _bed(b, d, -5.0, 23.0, "spa_bubblegum", 3, 0.0)
    _bed(b, d, 13.0, 23.0, "pastel_butter", 4, 0.0)
    # the tunnel across the middle rug's left side, the feeding station on the back wall
    _tunnel(b, d, 2.4, 15.5)
    _feeding(b, d, 16.0, PLAY_YI - 1.3)
    # shelves up the left wall, window perches on the back wall, a condo on the right
    _shelves(b, d, xa, (9.5, 12.5, 15.5, 18.5), (1.6, 3.2, 4.8, 6.4), "spa_bubblegum")
    for px in PERCH_X:
        _perch(b, d, g, px, PLAY_YI)
    _condo(b, d, xb - 2.2, 15.0, 270.0)
    _scratcher(b, d, 33.5, 9.2, "spa_mint")
    # toys
    _yarn(d, 12.4, 13.0, 0.4, "spa_bubblegum")
    _spot("toy", 11.8, 14.6, FLOOR_UP + 0.07, 180.0)
    _yarn(d, 23.5, 19.0, 0.32, "pastel_sky")
    _mouse(d, 9.5, 16.8, "fur_grey", 30.0)
    _spot("toy", 8.6, 15.6, FLOOR_UP + 0.07, 220.0)
    _track(b, d, 24.0, 15.2)
    _spot("toy", 24.0, 13.6, FLOOR_UP + 0.02, 180.0)
    _wand(b, d, 14.5, 17.8)
    _mouse(d, -1.0, 20.0, "fur_cream", -60.0)
    # no potted plants (issue 2895, Derek 2026-12-11: "the plant is in the wall just remove the plant in the cat hotel
    # area"): the lobby's two stood in the front and side wainscot


def _play_lamps(mat):
    """Pendant lamps over the lobby and the playroom; the warm parts are `_Bulbs`, lit at night."""
    b, g = Builder(), Builder()
    for px, py in PLAY_LAMPS:
        b.cyl_base((px, py, 9.5), 0.06, WING_H + 0.02 - 9.5, "metal", segments=6, bevel=False)
        b.cyl_base((px, py, 8.8), 1.1, 0.7, RAIL, segments=10, radius2=0.4, bevel=False)
        g.sphere((px, py, 8.75), 0.5, "lamp_warm", segments=8, rings=5)
    return [_tris(b.finalize(PLAY_NAME + "_Lamp_Decor", mat)), _tris(g.finalize(PLAY_NAME + "_Bulbs", mat))]


def _paw_art(art, d):
    """Paw prints and a fish on the side walls over the wainscot, as a cat cafe's walls have."""
    for k, y in enumerate((5.0, 21.0)):
        for sx, x in ((1, WING_X[0] + WING_SIDE_T), (-1, WING_X[1] - WING_SIDE_T)):
            if sx == 1 and y > 8:
                continue                                           # the shelves are on the left wall there
            d.cyl((x + sx * 0.02, y, 5.2), 0.45, 0.06, PLAYC[k], segments=10, bevel=False,     # 0.01 into the wall
                  rot=Matrix.Rotation(math.pi / 2, 3, "Y"))
            for dy, dz in ((-0.5, 0.72), (0.0, 0.9), (0.5, 0.72)):
                d.cyl((x + sx * 0.02, y + dy, 5.2 + dz), 0.17, 0.06, PLAYC[k], segments=8, bevel=False,
                      rot=Matrix.Rotation(math.pi / 2, 3, "Y"))


def build_hotel_play(mat):
    b, a, d, g = Builder(), Builder(), Builder(), Builder()
    w, n, r = Builder(), Builder(), Builder()
    _play_shell(b, a, w, n, r)
    _play_room(b, d, g)
    _paw_art(a, d)
    return [_tris(b.finalize(PLAY_NAME, mat)), _tris(a.finalize(PLAY_NAME + "_WallArt", mat)),
            _tris(d.finalize(PLAY_NAME + "_Decor", mat)), _tris(g.finalize(PLAY_NAME + "_Glass", mat))] + _play_lamps(mat) + \
        _shell_parts(PLAY_NAME, mat, w, n, r)


def hotel_play_rbx_extras():
    def at(x, y, z=FLOOR_UP, turn=0.0):
        return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
    if not PLAY_SPOTS:                                             # the spots are noted while the room is built
        _play_room(Builder(), Builder())
    d2 = (WING_DOOR2[0] + WING_DOOR2[1]) / 2
    atts = [(PLAY_NAME, "SpotHotelEnter", at(0.0, RY0 + 1.6)),
            (PLAY_NAME, "SpotHotelEnter2", at(d2, RY0 + 1.6)),
            (PLAY_NAME, "SpotHotelDesk", at(WING_MAT[0], WING_MAT[1], FLOOR_UP + 0.1)),
            (PLAY_NAME, "SpotExpeditionDesk", at(EXPEDITION_AT[0], EXPEDITION_AT[1], FLOOR_UP, 180.0)),
            (PLAY_NAME, "SpotHotelBell", at(WING_DESK[0] - 1.1, WING_DESK[1] + 0.3, FLOOR_UP + 3.2))]
    for k, x in enumerate(PLAY_OUT_X):
        atts.append((PLAY_NAME, f"SpotHotelOut{k + 1}", at(x, PLAY_OUT_Y, FLOOR_UP + 0.17)))
    for k, (_, x, y, z, turn) in enumerate(PLAY_SPOTS):
        atts.append((PLAY_NAME, f"SpotHotelPlay{k + 1}", at(x, y, z, turn)))
    return {"attachments": atts,
            "attributes": {"FloorUp": {"Float64": FLOOR_UP}, "Rooms": 0, "Play": {"Bool": True},
                           "PlayKinds": ",".join(s[0] for s in PLAY_SPOTS),
                           "PlayBlocks": play_blocks_attribute(),
                           "PlayBounds": f"{-(WING_X[1] - WING_SIDE_T):.2f},{RY0 + 0.24:.2f},"
                                         f"{-(WING_X[0] + WING_SIDE_T):.2f},{PLAY_YI:.2f}",
                           "GuestScale": {"Float64": GUEST_SCALE}}}


DOOR_BUILD = "CleanACat_Area_BackDoorBuilding"


def build_door_building(mat):
    b, d = Builder(), Builder()
    backdoor._frame(b)
    backdoor._door(b, (-DOOR_W / 2 + 0.04, 0.0), 0)
    backdoor._planks(d)
    backdoor._pot(d, 0.1, -2.3, -SINK, backdoor.POTS[0], 0, plain=True)
    backdoor._pot(d, 0.95, -2.55, -SINK + 0.002, backdoor.POTS[2], 2, plain=True)
    backdoor._cone(d, 2.2, -2.5)
    _ladder(d, -1.7, -1.55, -SINK, h=4.8, turn=0)
    # the caution tape stays up until the hotel opens (Derek, 2026-11-30), crossed as on the locked look
    backdoor._tape(d, -2.95, 7.6, 2.95, 1.8, plain=True)
    backdoor._tape(d, -2.95, 1.8, 2.95, 7.6, backdoor.TAPE_Y - 0.09, plain=True)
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


ASSETS = {NAME: (build_hotel, 7500), WING_NAME: (build_hotel_wing, 14000), PLAY_NAME: (build_hotel_play, 20000), CASE: (build_suitcase, 300),
          DOOR_BUILD: (build_door_building, 3200)}
EXTRAS = {NAME: hotel_rbx_extras, WING_NAME: hotel_wing_rbx_extras, PLAY_NAME: hotel_play_rbx_extras, CASE: suitcase_rbx_extras,
          DOOR_BUILD: door_building_rbx_extras}
