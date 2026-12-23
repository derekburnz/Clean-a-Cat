"""The spa plot (issue #15). The graybox came first (plain blocks, every gameplay spot in place); this is the real
build on the same layout, so every spot, wall and opening is where the graybox had it.

  CleanACat_Area_SpaPlot   one player's spa on the street: a 44 by 48 stud plot with a front apron on the pavement,
                           the spa room (36 wide, 26 deep, walls 12 tall) and a back yard where the VIP Room is
                           built later (#21). The room has an open front: an 8 stud entrance with no door, and a big
                           display window with a window seat and four cushions. The back wall has ONE opening: the
                           back door (6 wide, open), the Cat Hotel's way in. The 8 stud VIP Room doorway that stood
                           beside it is wall since issue 3962 (see BACK_DOORS). No room or tub is made for avatars:
                           only cats bathe.

Pivot at the plot's centre on the ground (z 0), the front (the street) at -Y in Blender, -Z in Roblox. The floor top
is at FLOOR studs. Gameplay spots are Attachments in the floor slab, each facing the way a player or a customer
faces there (the Attachment's LookVector), all at floor height:

  SpotTub              the tub's pivot (put CleanACat_Station_Tub here); the tub's front faces the entrance side
  SpotSpawn            where the player spawns, in front of the tub, facing it
  SpotQueue1..3        the customer queue: 1 just inside the entrance, 2 in the doorway, 3 on the apron
  SpotStray            the stray box, in the back left corner beside the back door, facing the room
  SpotWindow1..4       the four cushions on the window seat (CleanACat_Prop_Cushion's pivot, on the seat top)
  SpotSign             the spa's name sign, flat on the outside of the front wall right of the entrance, facing
                       the street
  SpotBuilder          where the builder kitten works
  SpotStation2, 3      the two locked station pads (the Brush Table, then the Blow Dryer)
  SpotStation4, 5      two more station pads on the tub's side of the room, against the left wall (#267): the Bubble
                       Bath beside the tub and a little behind it, and the Pawdicure in front of the bath
  SpotVipDoor          the middle of where the VIP Room's door was, in the back wall: plain wall now (BACK_DOORS).
                       Kept as a marker for the side Garden (SpotGardenSide) and the old VIP Room models
  SpotGardenDoor       the middle of the back door, facing into the room: the Garden's three looks (garden.py)
  SpotWorkerJo, Sam, Lou   the three workers' wash stands (worker_stations.py, #527): along the back wall left of
                           the hotel's door, a stud off the wall, facing the entrance side (issue 2330's places,
                           SpaLayout.STAND_SPOTS, since issue 2325)
  SpotBoard            the chance board (CleanACat_Prop_ChanceBoard stands here), beside the entrance, facing in
  SpotMascot           the mascot's bed (CleanACat_Prop_SudsBed, #297), just inside the entrance between the door
                       and the chance board, turned to look across the room at the tub
  SpotOpening          where the player stands for the opening scene (#279): on the pavement in front of the
                       entrance, facing the street. The near pavement, not the far one: the houses stand 2 studs
                       behind the far pavement, so a follow camera there would sit inside a house
  SpotBox              where the box that falls off the truck comes to rest: 3.6 studs out from SpotOpening and 5
                       to the player's right (Roblox +X), its far side just short of the curb. To the side because
                       straight ahead the player's own avatar hides the box from the follow camera on a phone, and 5
                       because at 3 an arm half hid the kitten. It was on the player's left until the owner asked
                       for the pothole "closer to being right infront of you": the box rolls past in front of the
                       player and stops here (#343, Motion-FX's numbers)
  SpotBump             the pothole (CleanACat_Prop_Pothole; the speed bump until #343) in the near lane, on the road
                       top; the truck drives toward Roblox +X, the player's right. It lies 2.5 studs before the
                       player on the truck's way and 7.5 before SpotBox: the box keeps the truck's speed, lands on
                       its edge and rolls one whole turn, about 8 studs

Every gap a player or the camera goes through is 6 studs or wider, but for one: the way round the tub's left to the
back of the room is about 5.5 studs at its narrowest, between the tub and the Bubble Bath once that is built. It is
the only way to the back that is not between two stations, so nothing else may stand in it.

The real build: a bubblegum shop front with a mint and white awning, cream side and back walls with a bubblegum band
outside and a mint band with a white cap rail inside, a checked tile floor with a bubblegum border, a mint roof with
a cream parapet, a round rug under the tub, three warm pendant lamps, a towel shelf, a clock, a paw poster, plants, a
flower box under the window, two lamp posts on the pavement apron and a grassy back yard with a low white fence. The
room pass (#214) added the floor check you can see, the cap rail and the wall decor: a mirror, a tool board, three
framed cats and a towel rail. Decor (`_Decor`, `_Glow`, `_Flowers`) does not
collide; the floors, walls, roof and window seat do, and so do the back plates of what hangs on the walls
(`_WallArt`, #670), so the camera stops in front of a picture instead of inside it.
"""

import math

from mathutils import Matrix, Vector

from common import Builder
from stations import _tris

PLOT_W, PLOT_D = 44.0, 48.0
PLOT_X = (-PLOT_W / 2, PLOT_W / 2)   # the plot's edges; the pivot is the middle of the small plot
PLOT_Y = (-PLOT_D / 2, PLOT_D / 2)   # front edge (the pavement side) and back edge
NAME = "CleanACat_Area_SpaPlot"
FLOOR = 0.5                       # top of the floor slab (thick enough to collide: rbx_export.MIN_COLLIDE)
ROOM_X = (-18.0, 18.0)            # inner faces of the side walls
ROOM_Y = (-16.0, 10.0)            # front wall line and back wall line
WALL_H, WALL_T = 12.0, 1.0
ENTRANCE = (1.0, 9.0)             # x span of the open entrance
WINDOW = (-16.0, -1.0)            # x span of the display window
WINDOW_SEAT = 2.5                 # the seat's top above the floor
WINDOW_TOP = 10.0                 # the top of the window's opening above the floor
SEAT_DEPTH = 3.5
COUNTER = False                   # the bigger plot (#746): WINDOW is an open counter window, no glass (see BIG)
DISPLAY = None                    # the bigger plot: x span of a second, glazed display window right of the entrance
LOBBY = 0.0                       # the walk-in plot (#1890): how deep the lobby is between the front wall and the counter
COUNTER_X = None                  # the walk-in plot: the counter's own x span (elsewhere it fills WINDOW)
DISPLAY_SEAT, DISPLAY_TOP = 2.5, 6.6
TOWELS_Y = -7.0                   # where the towel rail hangs along the right wall
FRAME_SHIFT = 0.0                 # how far back the left wall's three frames move with the stray box
# Tier 3's mirror and tool board on the back wall, each clear of the tall piece of the helper's stand in front of it
# (issue 2325; the stands' places are issue 2330's): the mirror over Sam's basin, the tool board beside Jo's shelf
MIRROR_X = -4.5
BOARD_X = 14.5                    # the small plot has no clear wall for it: Jo's shelf covers a corner
BACK_DOOR = (-15.0, -9.0)         # x span of the open back door: the Cat Hotel's way in
# Where the VIP Room's door was. The VIP Room left the game (issue 1063, Derek 2026-11-27) and the doorway is WALL in
# every plot model since issue 3962 (Derek, 2026-12-22: "I see the 2 open door spots in the back of the spa this
# should only be one now since the cat hotel only has one entrance ... find all instances of that and update it").
# Until then the models kept the hole and the game laid a separate wall piece in it at run time, so every picture,
# video and empty spa drawn without that piece showed two holes. Nothing may cut the back wall here again: this span
# only says where the paw picture hangs (`_wall_art`) and which bay the back posts frame (`back_posts`).
VIP_DOOR = (3.0, 11.0)
# Every opening in the back wall, left to right. The wall, the wainscot, the outside band and the wallpaper build
# (builds._paper_runs) read this list, and the hotel's lining leaves the same one doorway (hotel._wing_shell), so
# the back wall has one door in every model built from here.
BACK_DOORS = (BACK_DOOR,)
DOOR_H = 9.0                      # opening height for the back door and the entrance

SPOTS = {
    # name: (x, y, z above the floor, turn in degrees about the vertical; 0 faces the street, 180 faces the back)
    "SpotTub": (-5.0, -2.0, 0.0, 0.0),
    "SpotSpawn": (-5.0, -8.5, 0.0, 180.0),
    "SpotQueue1": (5.0, -13.0, 0.0, 180.0),
    "SpotQueue2": (5.0, -17.5, 0.0, 180.0),
    "SpotQueue3": (5.0, -21.5, 0.0, 180.0),
    # Beside the back door, against the left wall and turned to face the room like the two stations on that wall.
    # It stood at (-12, 7), 3 studs in front of the door, until the Garden went in behind it (#579): there it sat in
    # the walking line to the Garden's gate.
    "SpotStray": (-16.4, 7.6, 0.0, 90.0),
    "SpotWindow1": (-14.0, -14.2, WINDOW_SEAT + 0.03, 0.0),
    "SpotWindow2": (-11.0, -14.2, WINDOW_SEAT + 0.03, 0.0),
    "SpotWindow3": (-8.0, -14.2, WINDOW_SEAT + 0.03, 0.0),
    "SpotWindow4": (-5.0, -14.2, WINDOW_SEAT + 0.03, 0.0),
    "SpotSign": (13.5, ROOM_Y[0] - WALL_T, 6.0, 0.0),
    "SpotBuilder": (16.0, 3.5, 0.0, 270.0),          # on the right wall facing the room; Jo's stand took (13, 6) (#878)
    "SpotStation2": (7.0, -1.0, 0.0, 0.0),
    "SpotStation3": (13.5, -1.0, 0.0, 0.0),
    "SpotStation4": (-15.2, 1.0, 0.0, 90.0),     # a quarter turn: these two stand against the side wall and face
    "SpotStation5": (-15.2, -6.6, 0.0, 90.0),    # the room, so the cat on them faces the player (#298)
    "SpotVipDoor": (7.0, ROOM_Y[1] + WALL_T / 2, 0.0, 0.0),
    # the Garden once the Cat Hotel has the back door (#1050): the side looks' pivot (garden.SIDE_NAMES), on the wall
    # where the VIP door was; the way in is the hotel's side doorway
    "SpotGardenSide": (7.0, ROOM_Y[1] + WALL_T / 2, 0.0, 0.0),
    "SpotMascot": (10.25, -14.3, 0.0, 230.0),
    "SpotOpening": (5.0, -27.0, 0.0, 0.0),
    # the heart sign (#2186, issue 2187's SpaHeartService): on the pavement right of the entrance, its front to the
    # street; on the town ring it stands beside the spa's gate name sign (town.GATE_AT)
    "SpotHeartSign": (19.5, -27.0, 0.0, 0.0),
    "SpotBox": (0.0, -30.6, 0.0, 0.0),
    "SpotBump": (7.5, -37.6, -0.28, 90.0),
    "SpotBoard": (13.5, ROOM_Y[0] + 1.4, 0.0, 180.0),
    # the daily treats board (#1772): on the front wall's inner face right of the door, its middle 7.4 up, so its
    # bottom (5.4) clears the tools board standing in front of it; facing into the room
    "TreatsBoardSpot": (13.5, ROOM_Y[0], 7.4, 180.0),
    # the feedback stand (#1766): against the right wall a few steps in from the door, past the gift stand and short
    # of station 3, facing across the room; its pad is 2.4 in front, its little board toward the back
    "SpotFeedback": (16.2, -5.6, 0.0, 270.0),
    # The workers' wash stands (#527). Grown to 5.4 wide (#878), two fill the 12 studs of back wall between the doors
    # (BACK_DOOR's end to VIP_DOOR's start) and Jo, the first hire, stands alone right of the VIP door, so each hire
    # pad reads as its own spot (Design-Agent: pad centres at least 5 studs apart).
    # Since issue 2325 the three markers are where the stands stand in the launch layout (issue 2330: spaTidy on
    # and the VIP door walled in): SpaLayout.STAND_SPOTS, evenly along the back wall left of the hotel's door, Lou
    # in front of the walled-in VIP door, each a stud off the wall. Until then they marked the older places, which
    # SpaLayout's tables (PLOT_SPOTS, BIG_SPOTS, INSIDE_SPOTS) still hold for a spa whose VIP door is open.
    "SpotWorkerJo": (10.8, 5.9, 0.0, 0.0),
    "SpotWorkerSam": (-3.6, 5.9, 0.0, 0.0),
    "SpotWorkerLou": (3.6, 5.9, 0.0, 0.0),
    # The gift stand (#502): against the right wall near the front, between the towel rail and the corner plant, facing
    # across the room. Clear of the door, the queue, station 3 and the walk from the door to the stations.
    "SpotGift": (16.4, -11.8, 0.0, 270.0),
    # The Garden (#579): the middle of the back door's opening, as SpotVipDoor is the VIP door's. The three garden
    # looks (garden.py) pivot here and fill the yard behind.
    "SpotGardenDoor": ((BACK_DOOR[0] + BACK_DOOR[1]) / 2, ROOM_Y[1] + WALL_T / 2, 0.0, 0.0),
}
# Floor pads that show each spot in the graybox: (spot, size x, size y, swatch)
PADS = [("SpotTub", 5.4, 4.6, "spa_sky"), ("SpotSpawn", 2.4, 2.4, "shirt_green"),
        ("SpotQueue1", 2.4, 2.4, "spa_bubblegum"), ("SpotQueue2", 2.4, 2.4, "spa_bubblegum"),
        ("SpotQueue3", 2.4, 2.4, "spa_bubblegum"), ("SpotStray", 3.0, 3.0, "cardboard"),
        ("SpotBuilder", 3.0, 3.0, "pastel_butter"), ("SpotStation2", 5.0, 5.0, "metal"),
        ("SpotStation3", 5.0, 5.0, "metal"), ("SpotStation4", 5.0, 5.0, "metal"),
        ("SpotStation5", 5.0, 5.0, "metal"), ("SpotVipDoor", 8.0, 2.0, "spa_mint")]


def back_runs(a=None, c=None):
    """The back wall's solid lengths from x `a` to `c` (the side walls' inner faces by default), left to right:
    what stands between and beside the openings of BACK_DOORS."""
    a = ROOM_X[0] if a is None else a
    c = ROOM_X[1] if c is None else c
    out = []
    for d0, d1 in BACK_DOORS:
        out.append((a, d0))
        a = d1
    out.append((a, c))
    return out


def _front_counter():
    """Is the counter in the front wall's window? Not on the walk-in plot, where it stands across the room."""
    return COUNTER and not LOBBY


def _counter_x():
    return COUNTER_X or WINDOW


def _walls(b):
    x0, x1 = ROOM_X
    y0, y1 = ROOM_Y
    t, h = WALL_T, WALL_H
    z = FLOOR - 0.05                                   # sunk a little into the slab: no shared face
    hz = h + 0.05
    # side walls run the full depth, overlapping the front and back walls at the corners
    for x in (x0 - t / 2, x1 + t / 2):                 # a hair lower and taller than the front and back pieces
        b.box_base((x, (y0 + y1) / 2, z - 0.03), (t, y1 - y0 + 2 * t - 0.02, hz + 0.05), "spa_cream", bevel=False)

    def span(y, a, c, z0, z1, sw="spa_cream"):
        """A wall piece from x a to c and z0 to z1 above the floor. Pieces that stop above the floor or below the top
        (sill, headers) reach 0.02 into their neighbours and stop 0.01 under the top, and the end pieces reach into the
        side walls, so no two faces share a plane."""
        part = z0 > 0 or z1 < h
        a2 = a - (0.5 if a == x0 else 0.02 if part else 0.0)
        c2 = c + (0.5 if c == x1 else 0.02 if part else 0.0)
        zb = FLOOR + z0 - (0.05 if z0 == 0 else 0)
        zt = FLOOR + z1 - (0.01 if part and z1 == h else 0)
        b.box_base(((a2 + c2) / 2, y, zb), (c2 - a2, t, zt - zb), sw, bevel=False)

    yf, yb = y0 - t / 2, y1 + t / 2
    # front: corner piece, window (sill under, header over), pillar, entrance (header), the right wall
    pink = "spa_bubblegum"                             # the shop front
    span(yf, x0, WINDOW[0], 0, h, pink)
    span(yf, WINDOW[0], WINDOW[1], 0, WINDOW_SEAT - (0.2 if _front_counter() else 0.0), pink)   # under the counter's top
    span(yf, WINDOW[0], WINDOW[1], WINDOW_TOP, h, pink)
    span(yf, WINDOW[1], ENTRANCE[0], 0, h, pink)
    span(yf, ENTRANCE[0], ENTRANCE[1], DOOR_H, h, pink)
    if DISPLAY:                                        # the bigger plot's display window, right of the entrance
        span(yf, ENTRANCE[1], DISPLAY[0], 0, h, pink)
        span(yf, DISPLAY[0], DISPLAY[1], 0, DISPLAY_SEAT, pink)
        span(yf, DISPLAY[0], DISPLAY[1], DISPLAY_TOP, h, pink)
        span(yf, DISPLAY[1], x1, 0, h, pink)
    else:
        span(yf, ENTRANCE[1], x1, 0, h, pink)
    # back: wall, the back door (a header over it), wall. One opening (BACK_DOORS): the old VIP doorway is wall
    for a, c in back_runs():
        span(yb, a, c, 0, h)
    for d0, d1 in BACK_DOORS:
        span(yb, d0, d1, DOOR_H, h)


def _floor(b):
    b.box_base(((PLOT_X[0] + PLOT_X[1]) / 2, (PLOT_Y[0] + PLOT_Y[1]) / 2, 0),
               (PLOT_X[1] - PLOT_X[0], PLOT_Y[1] - PLOT_Y[0], FLOOR), "paving_light", bevel=False)
    x0, x1 = ROOM_X
    y0, y1 = ROOM_Y
    b.box_base(((x0 + x1) / 2, (y0 + y1) / 2, FLOOR - 0.03), (x1 - x0 - 0.03, y1 - y0 - 0.03, 0.05), "spa_tile",
               bevel=False)                            # the shop floor, a lighter tile


def _window_seat(b):
    a, c = DISPLAY if DISPLAY else WINDOW
    seat = DISPLAY_SEAT if DISPLAY else WINDOW_SEAT
    y0 = ROOM_Y[0]
    b.box_base(((a + c) / 2, y0 + SEAT_DEPTH / 2 - 0.02, FLOOR - 0.02), (c - a - 0.04, SEAT_DEPTH, seat + 0.05),
               "spa_cream", bevel=False)


# -- the counter window of the bigger plot (#746) ------------------------------------------------------------------
COUNTER_Y = (-17.7, -13.6)        # the counter top: 0.7 out over the pavement, 2.4 into the room
COUNTER_T = 0.36                  # the top's thickness: thick enough to collide (rbx_export.MIN_COLLIDE)
PLACES = 6                        # waiting places along the counter (the line's longest, SpaRules MAX_QUEUE)
PLACE_PITCH = 3.2
PLACE_X1 = -3.4                   # place 1, nearest the entrance; the others go away from it
PICKUP_GAP = 3.8                  # the walk-in counter's pickup place: this far past place 1, at the door end
# The owner, 2026-11-26, after the counter: customers "walk up with the cats in their cat crate place them [on] the
# table and have the cats walk out and sit then the crate dissapear slowly". The carrier (spa_props, 2.0 long) is set
# down on the counter's outer part, its back just inside the counter's outer edge and its gate toward the room; the
# cat walks out of the gate onto its mat, which lies clear of the gate (a sitting cat at 0.8 is 0.48 behind its pivot).
CRATE_Y = -16.62                  # where a set down carrier's pivot goes: its back at -17.62, its gate at -15.62
CAT_Y = -14.9                     # where a waiting cat sits: 0.24 clear of that gate (it was -15.6, in the wall's line)
STAND_Y = -19.4                   # where its customer stands on the pavement, straight behind both
MAT = (1.9, 1.7, 0.09)            # a place's mat; its top is 0.08 over the counter


def place_x(i):
    """Blender x of counter place `i` (1 is nearest the entrance)."""
    return PLACE_X1 - PLACE_PITCH * (i - 1)


def _place_span(i):
    """x span of the walk-in counter's piece for place `i`; place 0 is the pickup place at the door end."""
    x = pickup_x() if i == 0 else place_x(i)
    return x - PLACE_PITCH / 2, x + PLACE_PITCH / 2


def _counter_piece(i):
    """The walk-in counter is built a place at a time (#2000: "make the counter smaller until those spaces are
    unlocked"): `_CounterPlace<i>` is place i's length of the body, the top and both front panels, closed at both
    ends, so the game takes whole places off the far end and what is left is a whole, shorter counter. `_Counter`
    is the pickup place's length, which always stands."""
    def build(b):
        _counter(b, _place_span(i))
        a, c = _place_span(i)
        yw, yl = COUNTER_Y[1] + LOBBY - 0.3, COUNTER_Y[0] + LOBBY + 0.4
        # the panels: bubblegum on the wash side; on the lobby side bubblegum, butter at the pickup place. Each is
        # a hair shorter than its piece, so two neighbours' panels never share an end face.
        b.box(((a + c) / 2, yw + 0.035, FLOOR + 1.2), (c - a - 0.5, 0.09, 1.5), "spa_bubblegum", bevel=False)
        b.box(((a + c) / 2, yl - 0.035, FLOOR + 1.2), (c - a - 0.5, 0.09, 1.5 - (0.2 if i == 0 else 0.0)),
              "pastel_butter" if i == 0 else "spa_bubblegum", bevel=False)
        # issue 2325: each panel sits in a white frame 0.02 behind its face, over a deeper mint kick strip, the
        # way Catch a Cat Cafe's counter is panelled. Nothing here stands further out than the panels did, so
        # the Counter line's fronts (builds.py, FRONT_Y) still cover the wash side.
        for sy, yf in ((1, yw), (-1, yl)):
            b.box(((a + c) / 2, yf + sy * 0.024, FLOOR + 1.2), (c - a - 0.22, 0.072, 1.86), "offwhite", bevel=False)
        b.box_base(((a + c) / 2, yl - 0.02, FLOOR - 0.012), (c - a - 0.08, 0.064, 0.25), "mint", bevel=False)   # lobby side
    return build


def _counter_piece_barrier(i):
    def build(b):
        _counter_barrier(b, _place_span(i))
    return build


def _counter(b, span=None):
    """The counter in the open window: a cream body inside the room under a mint top that goes through the wall
    and out over the pavement, so a customer outside sets a cat down on it and the player inside takes it. All of
    it is solid."""
    a, c = span or _counter_x()
    y0 = ROOM_Y[0] - 0.02 if not LOBBY else COUNTER_Y[0] + LOBBY + 0.4      # walk-in: a body set in under the top
    y1 = COUNTER_Y[1] + LOBBY - 0.3
    top = FLOOR + WINDOW_SEAT
    k = 0.0 if span else 1.0                           # a piece is flush with its neighbours: no seam in the top
    b.box_base(((a + c) / 2, (y0 + y1) / 2, FLOOR - 0.02), (c - a - 0.04 * k - 0.02 * (1 - k), y1 - y0, WINDOW_SEAT - 0.28), "spa_cream",
               bevel=False)
    b.box_base(((a + c) / 2, (COUNTER_Y[0] + COUNTER_Y[1]) / 2 + LOBBY, top - COUNTER_T),
               (c - a - 0.03 * k, COUNTER_Y[1] - COUNTER_Y[0], COUNTER_T), "spa_mint", bevel=False)


def pickup_x():
    """Blender x of the walk-in counter's pickup place: past place 1, at the door end."""
    return PLACE_X1 + PICKUP_GAP


SIGN_Z = 8.2                      # the middle of the drop off and pickup boards above the floor


def sign_spots():
    """(x, y) of the drop off board (over place 2, the middle of the three places that always stand) and the
    pickup board, over the counter."""
    y = (COUNTER_Y[0] + COUNTER_Y[1]) / 2 + LOBBY
    return (place_x(2), y), (pickup_x(), y)


def _counter_decor(b):
    """The counter's bubblegum front panel inside the room and a desk bell at its far end. Walk-through. On the
    walk-in plot the panels are in the counter's pieces and the bell stands at the door end, which always stands."""
    a, c = _counter_x()
    # the walk-in plot's two picture boards hung over the counter (#1890) are gone (issue 2534, Derek 2026-12-09:
    # "hanging signs in the spa just add bloat and are not helpful"); SpotDropOffSign and SpotPickupSign stay
    if not LOBBY:
        b.box(((a + c) / 2, COUNTER_Y[1] + LOBBY - 0.3 + 0.0, FLOOR + 1.2), (c - a - 1.6, 0.09, 1.5), "spa_bubblegum",
              bevel=False)
    bx, by, bz = (c - 0.75) if LOBBY else (a + 0.75), -14.5 + LOBBY, FLOOR + WINDOW_SEAT
    desk_bell(b, bx, by, bz)


def desk_bell(b, bx, by, bz):
    """A metal service bell standing on a counter top at height `bz` (issue 3035, Derek 2026-12-13: "add one of this
    metal smacking bells"): a dark wood block, a silver dome and a plunger with a round silver button. Decoration
    only. The block's foot is 0.025 into the top, under a mat's foot (0.01), so no face shares a plane; the dome's
    lower half is inside the block; the stem goes up into the button."""
    b.cyl_base((bx, by, bz - 0.025), 0.5, 0.185, "dark_wood", segments=12, bevel=False)
    b.cyl_base((bx, by, bz + 0.16), 0.46, 0.03, "metal", segments=12, bevel=False)
    b.sphere((bx, by, bz + 0.17), 0.42, "fur_silver", segments=12, rings=6, scale=(1, 1, 0.82))
    b.cyl_base((bx, by, bz + 0.48), 0.05, 0.15, "metal", segments=8, bevel=False)
    b.cyl_base((bx, by, bz + 0.62), 0.13, 0.055, "fur_silver", segments=10, bevel=False)


def _counter_mat(i):
    def build(b):
        b.box_base((place_x(i), CAT_Y + LOBBY, FLOOR + WINDOW_SEAT - 0.01), MAT, "spa_cream", bevel=False)
    return build


def _counter_barrier(b, span=None):
    """An invisible solid block over the whole counter top, up to the ceiling (an invisible blocker stands 12 studs
    off the floor or reaches a ceiling, #741), so nobody hops onto the counter or out through the window. CanQuery
    is off (rbx_export.NO_QUERY_BARRIERS): the camera, taps and prompts pass, and the waiting cats sit inside it."""
    a, c = span or _counter_x()
    z0 = FLOOR + WINDOW_SEAT + 0.02
    b.box_base(((a + c) / 2, (COUNTER_Y[0] + COUNTER_Y[1]) / 2 + LOBBY + 0.005, z0),
               (c - a - 0.06, COUNTER_Y[1] - COUNTER_Y[0] - 0.02, FLOOR + WALL_H + 0.4 - z0), "metal", bevel=False)


def _trim(b, wood=False):
    """A mint frame round the display window and the entrance, on the outside of the front wall. `wood` draws
    tier 2's wood frame instead (#1989): each rail 0.08 bigger all round and 0.08 further out, so it covers the
    mint one whole and shares no face with it."""
    y = ROOM_Y[0] - WALL_T - 0.1
    a, c = WINDOW
    wt = WINDOW_TOP
    rails = [(a - 0.4, c + 0.4, WINDOW_SEAT - 0.4, WINDOW_SEAT), (a - 0.4, c + 0.4, wt, wt + 0.4),
             (a - 0.4, a, WINDOW_SEAT - 0.39, wt + 0.39), (c, c + 0.4, WINDOW_SEAT - 0.39, wt + 0.39),
             (ENTRANCE[0] - 0.4, ENTRANCE[1] + 0.4, DOOR_H, DOOR_H + 0.4),
             (ENTRANCE[0] - 0.4, ENTRANCE[0], 0.0, DOOR_H - 0.01), (ENTRANCE[1], ENTRANCE[1] + 0.4, 0.0, DOOR_H - 0.01)]
    if _front_counter():                               # the counter's top is the sill: no rail under the opening,
        rails[0] = (a - 0.4, c + 0.4, WINDOW_SEAT - 0.8, WINDOW_SEAT - 0.4)   # one under the top's outer edge
        rails[2] = (a - 0.4, a, WINDOW_SEAT - 0.79, wt + 0.39)
        rails[3] = (c, c + 0.4, WINDOW_SEAT - 0.79, wt + 0.39)
    if DISPLAY:
        d0, d1 = DISPLAY
        rails += [(d0 - 0.4, d1 + 0.4, DISPLAY_SEAT - 0.4, DISPLAY_SEAT), (d0 - 0.4, d1 + 0.4, DISPLAY_TOP, DISPLAY_TOP + 0.4),
                  (d0 - 0.4, d0, DISPLAY_SEAT - 0.39, DISPLAY_TOP + 0.39), (d1, d1 + 0.4, DISPLAY_SEAT - 0.39, DISPLAY_TOP + 0.39)]
    for x0, x1, z0, z1 in rails:
        side = (z1 - z0) > 1.0                         # the uprights sit a hair proud of the rails: no shared face
        if side:
            x0, x1 = x0 + 0.01, x1 - 0.01
        if wood:                                       # its back is 0.03 inside the wall (#670)
            b.box_base(((x0 + x1) / 2, y - 0.03 - (0.01 if side else 0.0), FLOOR + z0 - 0.08),
                       (x1 - x0 + 0.16, 0.32, z1 - z0 + 0.16), "caramel_wood", bevel=False)
            continue
        b.box_base(((x0 + x1) / 2, y - (0.01 if side else 0.0), FLOOR + z0), (x1 - x0, 0.22, z1 - z0), "spa_mint",
                   bevel=False)


def _glass(b):
    a, c = DISPLAY if DISPLAY else WINDOW              # the counter window has none
    seat, top = (DISPLAY_SEAT, DISPLAY_TOP) if DISPLAY else (WINDOW_SEAT, WINDOW_TOP)
    b.box_base(((a + c) / 2, ROOM_Y[0] - WALL_T / 2, FLOOR + seat - 0.02), (c - a - 0.02, 0.3, top - seat + 0.04),
               "glass", bevel=False)
    if LOBBY and DISPLAY:                              # the walk-in plot: the old counter window is glazed too
        a, c = WINDOW
        b.box_base(((a + c) / 2, ROOM_Y[0] - WALL_T / 2 + 0.01, FLOOR + WINDOW_SEAT - 0.02),
                   (c - a - 0.02, 0.3, WINDOW_TOP - WINDOW_SEAT + 0.04), "glass", bevel=False)


def roof_numbers():
    """(middle x, middle y, width, depth, wall top z) of the building's walls, outer faces, in the current layout."""
    x0, x1 = ROOM_X
    y0, y1 = ROOM_Y
    w, d = x1 - x0 + 2 * WALL_T, y1 - y0 + 2 * WALL_T
    return (x0 + x1) / 2, (y0 + y1) / 2, w, d, FLOOR + WALL_H


# The roof (Derek, 2026-12-10, #2823/#2826: "make the roof start at the rim", the white and mint rim bands and the
# gold and white trim under it "feel like a roof extension thats pointless"): a pitched roof whose eaves sit on the
# front and back walls' tops, the ridge along the street. Cream gable ends stand on the side walls; two mint roof
# boards lie on the slopes, 0.5 out past the front and back walls and 0.4 past each side wall. No flat rim, parapet or cornice.
ROOF_PITCH = 0.3                  # rise over run
ROOF_T = 0.3                      # the boards' thickness
EAVE = (0.5, 0.5, 0.4)            # how far the boards reach past the front wall, the back wall (to where the hotel
#                                   wing's flat roof starts, hotel.py ry0) and each side wall


def roof_slopes():
    """The two roof boards: (s, rotation, middle, length along the slope, width, eave point (y, z), normal) for the
    front (s = -1) and back (s = +1) slopes. A board's underside lies 0.03 under the gable's slope (`roof_line`)."""
    cx, cy, w, d, top = roof_numbers()
    out = []
    for s, over in ((-1, EAVE[0]), (1, EAVE[1])):
        half = d / 2 - 0.02 + over                     # from the ridge to the eave, flat
        a = math.atan(ROOF_PITCH)
        foot = top - 0.01                              # where the gable meets the wall's outer face
        eave = (cy + s * half, foot - over * ROOF_PITCH)
        past = 0.15 if s < 0 else 0.12                 # each board runs this far over the ridge (not one end plane)
        run = half + past
        length = run / math.cos(a)
        mid_y = cy + s * (half - run / 2)
        mid_z = eave[1] + (run / 2) * ROOF_PITCH
        rot = Matrix.Rotation(-s * a, 3, "X")
        n = rot @ Vector((0.0, 0.0, 1.0))
        c = Vector((cx, mid_y, mid_z)) + n * (ROOF_T / 2 - 0.03)
        out.append((s, rot, c, length, w + 2 * EAVE[2], eave, n))
    return out


def ridge_z():
    cx, cy, w, d, top = roof_numbers()
    return top - 0.01 + (d / 2 - 0.02) * ROOF_PITCH


def _roof(b):
    cx, cy, w, d, top = roof_numbers()
    # the ceiling's top: a slab on the walls inside their outer faces, low enough to stay under the slopes
    b.box_base((cx, cy, top - 0.03), (w - 1.8, d - 1.8, 0.23), "spa_mint", bevel=False)
    # the gable: two cream wedges back to back, each from its wall to the ridge and no further, standing on the side
    # walls' tops (0.02 over `top`) as wide as their outer faces, so each gable end is one flat face with the wall
    # under it. Issue 3727 (Derek, 2026-12-21, of the gable end: "you can seeing it being off the lines"): they stood
    # 0.02 in from the walls' faces and 0.03 down into them, the back one 0.04 narrower and lower and both 0.15 past
    # the ridge, which drew a ledge along the wall's top and a seam up the ridge. Meeting edge to edge they share no
    # face: the wall's top is under the wedge's bottom, and the two wedges' upright backs meet inside, out of sight.
    half = d / 2 - 0.01                                # the side walls' ends (they are 0.02 shorter than d)
    foot = top + 0.02                                  # the side walls' top (`_walls`: hz + 0.05 from z - 0.03)
    h = half * ROOF_PITCH
    for s in (-1, 1):
        b.wedge((cx, cy + s * half / 2, foot + h / 2), (w, half, h), "spa_cream",
                bevel=False, rot=None if s < 0 else (math.pi, "Z"))
    for k, (s, rot, c, length, width, _eave, _n) in enumerate(roof_slopes()):
        b.box(tuple(c), (width + 0.06 * k, length, ROOF_T), "spa_mint", bevel=False, rot=rot)
    b.box((cx, cy, ridge_z() + 0.22), (w + 2 * EAVE[2] + 0.2, 0.9, 0.36), "spa_mint", bevel=False)   # the ridge cap


AWNING_OUT, AWNING_TILT = 2.4, 28.0      # how far an awning reaches out from the wall, and its slope in degrees
AWNING_OVER = 1.5                 # its top on the wall, over the window's opening
AWNING_DROP = 0.6                 # its hanging front flap
AWNING_T = (0.2, 0.26)            # the stripes' thickness, mint and white taking turns
SIGN_GAP = 5.85                   # no awning within this of the entrance's middle: the Spa Sign hangs there


def awnings():
    """One striped awning over each glazed window (Derek, 2026-12-10, #2797: the long flat runs "look a little
    off"): (from x, to x, top z over the floor) in the current layout. 0.4 past the window each side, never in front
    of the Spa Sign over the entrance (#1988) and its top no higher than 10.8 (under the eave)."""
    cx = (ENTRANCE[0] + ENTRANCE[1]) / 2
    out = []
    wins = [(WINDOW[0], WINDOW[1], WINDOW_TOP)] + ([(DISPLAY[0], DISPLAY[1], DISPLAY_TOP)] if DISPLAY else [])
    for a, c, top in wins:
        a, c = a - 0.4, c + 0.4
        if c > cx - SIGN_GAP and a < cx:
            c = cx - SIGN_GAP
        if a < cx + SIGN_GAP and c > cx:
            a = cx + SIGN_GAP
        out.append((a, c, min(top + AWNING_OVER, 10.8)))
    return out


def awning_frame(top):
    """(the wall's outer face y, the slope's rotation, its middle (y, z), its length, its outer edge (y, z)) for an
    awning whose top meets the wall at `top` over the floor."""
    yw = ROOM_Y[0] - WALL_T
    t = math.radians(AWNING_TILT)
    run = AWNING_OUT / math.cos(t)
    drop = AWNING_OUT * math.tan(t)
    z = FLOOR + top
    return (yw, Matrix.Rotation(t, 3, "X"), (yw - AWNING_OUT / 2, z - drop / 2), run, (yw - AWNING_OUT, z - drop))


def _canopy(b):
    """A striped fabric awning over each window: the sloped cloth in stripes about 1.6 wide (one white cloth under the
    mint stripes, which stand 0.03 proud of it on both sides; issue 3913), a straight flap of the
    same stripes hanging from its front edge, a mint cheek closing each end (a wedge whose slope is the cloth's middle
    line) and a white rail where it meets the wall."""
    k = 0
    for a, c, top in awnings():
        yw, rot, (ym, zm), run, (yo, zo) = awning_frame(top)
        n = max(2, round((c - a) / 1.6))
        w = (c - a) / n
        b.box(((a + c) / 2, ym, zm), (c - a, run, AWNING_T[0]), "offwhite", bevel=False, rot=rot)
        b.box(((a + c) / 2, yo - 0.03, zo - AWNING_DROP / 2 + 0.06), (c - a - 0.04, 0.12, AWNING_DROP), "offwhite",
              bevel=False)
        for i in range(n):
            if k % 2:
                x = a + w * (i + 0.5)
                b.box((x, ym, zm), (w + 0.06, run + 0.05, AWNING_T[1]), "spa_mint", bevel=False, rot=rot)
                b.box((x, yo - 0.04, zo - AWNING_DROP / 2 + 0.06), (w + 0.02, 0.22, AWNING_DROP + 0.04), "spa_mint",
                      bevel=False)
            k += 1
        for x in (a + 0.1, c - 0.1):                   # the cheeks, 0.03 inside the cloth's ends
            deep = AWNING_OUT + 0.05                   # its back 0.05 into the wall
            h = deep * math.tan(math.radians(AWNING_TILT))
            b.wedge((x, yw + 0.05 - deep / 2, zo + h / 2), (0.14, deep, h), "spa_mint", bevel=False)
        b.box((((a + c) / 2), yw - 0.12, FLOOR + top + 0.06), (c - a + 0.24, 0.3, 0.3), "offwhite", bevel=False)


def _yard(b):
    """The back yard, from just behind the back wall to the plot's back edge, inside the side alleys: grass until
    issue 3727 (Derek, 2026-12-21: "just remove all lawns its not needed in this game"), paved now. On the
    walk-in plot (issue 3608) only behind the building, where the Cat Hotel stands once it is built: the side alleys
    stay paved all the way back, as the walks beside the spa are. Issue 3608 also laid lawn banks along the plot's
    sides and back; they went in issue 3727 (Derek, 2026-12-21: "remove this side lawn area from both sides of spa"):
    a green strip beside the paving that read as a stray lawn."""
    y0 = ROOM_Y[1] + WALL_T + 0.02
    y1 = PLOT_Y[1] - 0.1
    if LOBBY:
        xa, xb = ROOM_X[0] - WALL_T + 0.02, ROOM_X[1] + WALL_T - 0.02
    else:
        xa, xb = PLOT_X[0] + 0.1, PLOT_X[1] - 0.1
    b.box_base(((xa + xb) / 2, (y0 + y1) / 2, FLOOR - 0.03), (xb - xa, y1 - y0, 0.07), "paving_light", bevel=False)


GROOVE = 6.0                      # the wainscot's planks: a groove about every this many studs
BASE_H = 0.42                     # the baseboard's height
CROWN_H = 0.55                    # the crown moulding's height, under the ceiling


def _front_runs():
    """The front wall's solid lengths at floor height, inside: (from, to) between the entrance, the windows' seats
    and the counter. Under a glazed window with no seat the wall takes the wainscot too (the walk-in lobby)."""
    cuts = [ENTRANCE]
    if _front_counter() or not DISPLAY:                # a counter in the window, or the small plot's window seat
        cuts.append(WINDOW)
    if DISPLAY:
        cuts.append(DISPLAY)                           # the display window's seat
    runs, a = [], ROOM_X[0]
    for c0, c1 in sorted(cuts):
        runs.append((a, c0))
        a = c1
    runs.append((a, ROOM_X[1]))
    return [(a, c) for a, c in runs if c - a > 0.5]


def _wainscot(b):
    """The inside of the walls from the floor to the cap rail, built the way Catch a Cat Cafe builds its plank
    wainscot (its plot.py `_wainscot`) in the spa's colours: a mint plank face 2.5 high, a deeper mint baseboard,
    a groove between planks about every GROOVE studs and the white cap rail, on the side and back walls and, new
    with issue 2325, on the inside of the front wall. Under the ceiling a white crown moulding. Every
    piece's back is inside a wall (#670, see `_wall_art`), and nothing stands further off a wall than the cap
    rail's 0.27 (the clearances in tests/specs/SpaLayout.spec.luau count on that)."""
    x0, x1 = ROOM_X
    y0, y1 = ROOM_Y
    runs = []                                          # (wall, from, to, k): k keeps overlapping pieces off one plane
    for k, wall in enumerate(("left", "right")):
        runs.append((wall, y0, y1, k))
    for a, c in back_runs():
        runs.append(("back", a, c, 2))
    for a, c in _front_runs():
        runs.append(("front", a, c, 3))

    def slab(wall, a, c, z0, z1, out, sink, sw):
        """A piece on the inside of `wall` from a to c along it, z0 to z1 above the floor slab's top, its face `out`
        studs off the wall and its back `sink` inside it."""
        t = out + sink
        mid = (out - sink) / 2
        if wall in ("left", "right"):
            sx = 1 if wall == "left" else -1
            xw = x0 if wall == "left" else x1
            b.box_base((xw + sx * mid, (a + c) / 2, FLOOR + z0), (t, c - a, z1 - z0), sw, bevel=False)
        else:
            sy = -1 if wall == "back" else 1
            yw = y1 if wall == "back" else y0
            b.box_base(((a + c) / 2, yw + sy * mid, FLOOR + z0), (c - a, t, z1 - z0), sw, bevel=False)

    for wall, a, c, k in runs:
        e = 0.004 * k
        if wall in ("left", "right"):                  # the side walls' pieces run into the front and back walls
            ends = [(a - 0.03, c + 0.03), (a - 0.026, c + 0.026), (a - 0.035, c + 0.035)]
        else:                                          # the others stop a hair short of the side walls' pieces, and
            def cut(v, corner, door):                  # the rail and the baseboard a hair short of a door's edge
                if v == x0:
                    return v + corner
                if v == x1:
                    return v - corner
                return v + (door if v == a else -door)
            ends = [(cut(a, 0.2, 0.0), cut(c, 0.2, 0.0)), (cut(a, 0.26, 0.012), cut(c, 0.26, 0.012)),
                    (cut(a, 0.28, 0.01), cut(c, 0.28, 0.01))]
        (fa, fc), (ba, bc), (ra, rc) = ends
        slab(wall, fa, fc, -0.013 + e, 2.5 - 0.013 + e, 0.18, 0.02, "spa_mint")                    # the plank face
        slab(wall, ba, bc, -0.017 + e, BASE_H + e, 0.25, 0.026 + e, "mint")                        # the baseboard
        slab(wall, ra, rc, 2.44 + e, 2.70 + e, 0.27, 0.03, "offwhite")                             # the cap rail (#214)
        n = max(1, round((c - a) / GROOVE))
        for i in range(1, n):                                                                      # the grooves
            t = a + (c - a) * i / n
            slab(wall, t - 0.045, t + 0.045, BASE_H - 0.03 + e, 2.46 + e, 0.205, 0.012, "mint")
    # the crown moulding under the ceiling, on all four walls: the side walls' runs full depth, the others between
    # them, a hair higher so no two undersides share a plane (one step since issue 3913)
    top = WALL_H - 0.012
    for wall in ("left", "right"):
        slab(wall, y0 - 0.02, y1 + 0.02, WALL_H - CROWN_H, top, 0.26, 0.03, "offwhite")
    for wall in ("back", "front"):
        slab(wall, x0 + 0.1, x1 - 0.1, WALL_H - CROWN_H + 0.025, top - 0.005, 0.24, 0.03, "offwhite")


def _bands(b):
    """A bubblegum band round the outside of the cream side and back walls; inside, the wainscot and the crown
    moulding (`_wainscot`)."""
    x0, x1 = ROOM_X
    y0, y1 = ROOM_Y
    t = WALL_T
    z = FLOOR - 0.02
    band = 3.0
    for sx, x in ((-1, x0 - t), (1, x1 + t)):                                  # outside, the sides
        b.box_base((x + sx * 0.08, (y0 + y1) / 2 + 0.01, z), (0.2, y1 - y0 + 2 * t + 0.14, band), "spa_bubblegum",
                   bevel=False)
    yb = y1 + t + 0.08                                                          # outside, the back, beside the door
    for a, c in back_runs(x0 - t - 0.06, x1 + t + 0.06):
        b.box_base(((a + c) / 2, yb, z + 0.004), (c - a, 0.2, band), "spa_bubblegum", bevel=False)
    _wainscot(b)


TILE = "tile_sky"                 # the check's second colour (#214): paler than the tub's sky blue


def wash_line():
    """Where the walk-in plot's wash floor starts: just behind the counter's wash side (None on the other plots)."""
    return COUNTER_Y[1] + LOBBY + 0.2 if LOBBY else None


def _tiles(b):
    """Checked floor (#214): 4 by 4.33 stud tiles in a colour that shows from the play camera, and a bubblegum border
    round the room with a white line inside it. The tiles stand 0.02 over the shop floor and the border 0.02 over
    the tiles. The walk-in plot's lobby (issue 2325) has a warm board floor from the front wall to behind the
    counter, the way Catch a Cat Cafe floors its shop in wood tones, and a white threshold where the wet floor's
    tiles start, so the room reads as a reception and a wash floor."""
    x0, x1 = ROOM_X
    y0, y1 = ROOM_Y
    t = 0.6                                            # the border's width
    ya = y0
    if LOBBY:
        ya = wash_line() + 0.4
        yl = y0 + t + 0.005                            # the boards lie inside the border, never under it
        n = round((wash_line() - yl) / 2.05)           # boards about 2 studs deep across the lobby
        d = (wash_line() - yl) / n
        wb = x1 - x0 - 2 * t - 0.01
        b.box_base(((x0 + x1) / 2, (yl + wash_line()) / 2, FLOOR - 0.01), (wb, wash_line() - yl, 0.05), "paving_sand",
                   bevel=False)
        for j in range(0, n, 2):                       # every other board a deeper wood, 0.02 over the pale ones
            b.box_base(((x0 + x1) / 2, yl + d * (j + 0.5), FLOOR - 0.006), (wb - 0.01, d - 0.02, 0.066), "wood_light",
                       bevel=False)
        b.box_base(((x0 + x1) / 2, wash_line() + 0.2, FLOOR - 0.004), (wb - 0.02, 0.4, 0.104), "offwhite",
                   bevel=False)                        # the threshold, 0.02 over the white line it crosses
    nx, ny = round((x1 - x0) / 4.0), round((y1 - ya) / 4.4)      # 9 by 6 on the small plot
    w, d = (x1 - x0) / nx, (y1 - ya) / ny
    for i in range(nx):
        for j in range(ny):
            if (i + j) % 2:
                continue
            b.box_base((x0 + w * (i + 0.5), ya + d * (j + 0.5), FLOOR - 0.01), (w - 0.02, d - 0.02, 0.05), TILE,
                       bevel=False)
    # the border starts above the tiles' undersides: no shared face
    for x in (x0 + t / 2, x1 - t / 2):
        b.box_base((x, (y0 + y1) / 2, FLOOR + 0.005), (t, y1 - y0 - 0.04, 0.055), "spa_bubblegum", bevel=False)
    for y in (y0 + t / 2, y1 - t / 2):
        b.box_base(((x0 + x1) / 2, y, FLOOR + 0.005), (x1 - x0 - 2 * t - 0.02, t, 0.055), "spa_bubblegum", bevel=False)
    # a white line inside the border (issue 2325), 0.02 over the tiles and the boards it lies on
    s, g = 0.16, t + 0.14
    for x in (x0 + g, x1 - g):
        b.box_base((x, (y0 + y1) / 2, FLOOR + 0.012), (s, y1 - y0 - 2 * g + s, 0.068), "offwhite", bevel=False)
    for y in (y0 + g, y1 - g):
        b.box_base(((x0 + x1) / 2, y, FLOOR + 0.016), (x1 - x0 - 2 * g - s - 0.02, s, 0.064), "offwhite", bevel=False)


SINK = 0.03                       # how far the back of anything on an inside wall reaches into the wall (#670)


def _wall_box(b, wall, along, z, size, front, swatch, k=0, **kw):
    """A box on an inside wall ("back", "left" or "right"): `size` is (width along the wall, height), its face
    stands `front` studs off the wall and its back is SINK inside the wall, a hair deeper for each `k`, so no two
    backs that overlap share a plane. Nothing on a wall has a back face in the room (#670)."""
    s = SINK + 0.004 * k
    w, h = size
    if wall == "back":
        return b.box((along, ROOM_Y[1] + (s - front) / 2, z), (w, front + s, h), swatch, **kw)
    sx = -1 if wall == "left" else 1
    x = (ROOM_X[0] if wall == "left" else ROOM_X[1]) + sx * (s - front) / 2
    return b.box((x, along + LOBBY, z), (front + s, w, h), swatch, **kw)     # the wash floor's walls: behind a lobby


def _wall_disc(b, x, z, radius, front, swatch, k=0, segments=20):
    """A disc flat on the back wall, its back sunk like `_wall_box`."""
    s = SINK + 0.004 * k
    b.cyl((x, ROOM_Y[1] + (s - front) / 2, z), radius, front + s, swatch, segments=segments, bevel=False,
          rot=Matrix.Rotation(math.pi / 2, 3, "X"))


def _wall_round(b, wall, along, z, radius, front, swatch, k=0, segments=12):
    """A flat round piece on an inside wall, as `_wall_box`: its face `front` off the wall, its back sunk. One
    Cylinder in Roblox, about 90 triangles, where the flat lens it replaces (a squashed ball) drew about 430
    (issue 2325, after issue 2324's count)."""
    s = SINK + 0.004 * k
    if wall == "back":
        b.cyl((along, ROOM_Y[1] + (s - front) / 2, z), radius, front + s, swatch, segments=segments, bevel=False,
              rot=Matrix.Rotation(math.pi / 2, 3, "X"))
        return
    sx = -1 if wall == "left" else 1
    x = (ROOM_X[0] if wall == "left" else ROOM_X[1]) + sx * (s - front) / 2
    b.cyl((x, along + LOBBY, z), radius, front + s, swatch, segments=segments, bevel=False,
          rot=Matrix.Rotation(math.pi / 2, 3, "Y"))


PLATE = 0.2                       # how far the solid face of every wall piece stands off the wall
RELIEF = 0.045                    # the most a walk-through detail stands over that face
SHELF_MIN = 8.2                   # the lowest a walk-through shelf hangs over the floor: over a resting camera


def _wall_art(b, show=None):
    """The solid back plate of everything that hangs flat on a wall inside: the mirror's frame, the tool board, the
    three picture frames, the poster, the clock, the strays sign and the towels on their rail. Its own object,
    `_WallArt` (#670).

    Roblox's camera stops only at parts a player collides with, and it stops with its near plane on the part's
    face: the eye itself rests about 0.1 studs behind that face, inside the wall or the plate, and draws every
    face turned to it from 0.1 studs on. While the wall pieces were walk-through decor, a camera pushed back to
    the wall looked at the back of the mirror's pale glass and the whole screen went light blue. With solid plates
    it stopped on the plate, and then drew the backs of the tools and glints that stood in front of the plate: a
    grey haze. Rules for anything new on a wall:
    (1) the piece's big flat faces are solid and the front one stands PLATE (0.2 studs) off the wall: the frame
        and, a hair in front of it, the glass, card or board face. So the camera stops on the piece's own face, a
        character pressed to it still reaches the wall and Roblox never reads it as a ladder rung;
    (2) the small things on that face stay in `_wall_decor`, walk-through, and stand at most RELIEF over it, so
        their edges are too low to fill the view of a camera resting beside them;
    (3) every part of the piece, plate and details alike, has its back SINK inside the wall (`_wall_box`), and a
        round detail has its middle behind the plate's face, so nothing has a back for the camera to look at.
    A shelf is too deep for a plate and stays walk-through (solid, players would stand on it): its board and what
    stands on it reach into the wall the same way (3), and it hangs SHELF_MIN or more over the floor. A camera
    behind a player who backs into a wall rests between head height and about 7 studs up, and a shelf's ends and
    underside would fill its view from there."""
    F = FLOOR
    rim = PLATE - 0.02                                             # a frame, just behind the face it frames
    if not show:                                       # the clock and the paw picture: what a new spa has (#1993)
        _wall_disc(b, 14.5, F + 9.5, 1.2, PLATE, "spa_mint", segments=16)
        # the butter framed paw picture, in the middle of the bay where the VIP Room's doorway was. It hung on the
        # wall piece the game laid in that doorway (issue 1063) and is the plot's own now the doorway is wall
        px = (VIP_DOOR[0] + VIP_DOOR[1]) / 2
        _wall_box(b, "back", px, F + PICTURE_Z, (3.4, 2.8), rim, "pastel_butter", bevel=False)
        _wall_box(b, "back", px, F + PICTURE_Z, (2.9, 2.3), PLATE, "spa_sky", k=1, bevel=False)
        return
    _wall_disc(b, MIRROR_X, F + 6.3, 1.75, rim, "gold_mid")                                      # the mirror's frame
    _wall_disc(b, MIRROR_X, F + 6.3, 1.48, PLATE, "pastel_sky", k=1)   # and its pale glass (never see-through: #176)
    _wall_box(b, "back", BOARD_X, F + 5.9, (5.0, 3.0), rim, "wood_light", bevel=False)           # the tool board
    _wall_box(b, "back", BOARD_X, F + 5.9, (4.6, 2.6), PLATE, "spa_cream", k=1, bevel=False)     # and its cream face
    for k, (y, sw) in enumerate(zip(FRAMES_Y, FRAME_CARDS)):                                     # three frames
        y += FRAME_SHIFT
        z = F + 6.9 + (0.25 if k == 1 else 0.0)
        _wall_box(b, "left", y, z, (2.2, 2.6), rim, "wood_light", bevel=False)
        _wall_box(b, "left", y, z, (1.8, 2.2), PLATE, sw, k=1, bevel=False)                      # and their cards
    _wall_box(b, "right", 2.0, F + 7.0, (4.0, 3.0), rim, "spa_sky", bevel=False)                 # the paw poster
    _wall_box(b, "right", 2.0, F + 7.0, (3.4, 2.4), PLATE, "offwhite", k=1, bevel=False)         # and its white card
    bx = (BACK_DOOR[0] + BACK_DOOR[1]) / 2
    _wall_box(b, "back", bx, F + DOOR_H + 1.3, (3.6, 1.4), PLATE, "cardboard", bevel=False)      # the strays sign
    # a rail of three towels on the right wall, between the chance board and the stations: the towels are their
    # own plates and hang over the rail
    _wall_box(b, "right", TOWELS_Y, F + 6.6, (5.2, 0.24), PLATE - 0.04, "wood_light", bevel=False)
    for y, sw in ((TOWELS_Y - 1.7, "spa_bubblegum"), (TOWELS_Y, "spa_sky"), (TOWELS_Y + 1.7, "spa_mint")):
        _wall_box(b, "right", y, F + 5.45, (1.55, 2.3), PLATE, sw, k=1)   # 0.15 apart: no room for a camera between


PICTURE_Z = 6.2                   # the paw picture's middle over the floor, on the back wall
FRAMES_Y = (2.4, 5.2, 8.0)        # the three framed cats on the left wall
FRAME_CARDS = ("spa_sky", "spa_bubblegum", "pastel_butter")


def _jar(b, wall, along, z, w, h, swatch, k):
    """A square jar with a cream lid, pushed to the wall at the back of a shelf: its back is in the wall too."""
    _wall_box(b, wall, along, z + h / 2, (w, h), w + 0.02, swatch, k=k)
    _wall_box(b, wall, along, z + h + 0.06, (w + 0.08, 0.12), w + 0.06, "spa_cream", k=k + 1, bevel=False)


def _wall_decor(b, show=None):
    """#214: things to look at on the walls, none of them near the floor or behind the cat in the tub as the play
    camera sees it. Back wall: a round mirror under a shelf (right of the tub), a tool board under the clock and
    the strays sign over the back door. Left wall: three framed cats over the stray box. Right wall: a paw poster
    (and the towels, which are solid). Each piece's solid faces are in `_wall_art`; this is the low relief on
    them, every part of it with its back inside the wall (the rules are in `_wall_art`)."""
    F = FLOOR
    x0, x1 = ROOM_X
    y1 = ROOM_Y[1]
    low, mid, top = PLATE + 0.015, PLATE + 0.03, PLATE + RELIEF
    if not show:                                       # the clock's hands, on its mint face
        cx, cz = 14.5, F + 9.5
        _wall_box(b, "back", cx, cz + 0.25, (0.12, 0.6), low, "fur_charcoal", k=1, bevel=False)
        _wall_box(b, "back", cx + 0.2, cz + 0.01, (0.5, 0.1), mid, "fur_charcoal", k=2, bevel=False)    # not in line with the other hand's end
        # the paw on the paw picture's sky card: flat discs, as the paw poster's
        px, pz = (VIP_DOOR[0] + VIP_DOOR[1]) / 2, F + PICTURE_Z - 0.25
        _wall_round(b, "back", px, pz, 0.52, top, "offwhite", k=2)
        for j, (dx, dz) in enumerate(((-0.62, 0.52), (-0.22, 0.86), (0.22, 0.86), (0.62, 0.52))):
            _wall_round(b, "back", px + dx, pz + dz, 0.2, mid, "offwhite", k=3 + j, segments=8)
        return
    # the mirror's two glints
    mx, mz = MIRROR_X, F + 6.3
    tilt = Matrix.Rotation(math.radians(35), 3, "Y")
    _wall_box(b, "back", mx - 0.45, mz + 0.3, (0.2, 1.3), low, "foam", k=2, bevel=False, rot=tilt)
    _wall_box(b, "back", mx - 0.05, mz - 0.15, (0.12, 0.8), low + 0.004, "foam", k=3, bevel=False, rot=tilt)
    # a shelf over the mirror with two jars and a folded towel. A shelf is deep and walk-through, so it hangs
    # above SHELF_MIN, over the heights a camera rests at when a player backs into the wall
    sz = F + SHELF_MIN + 0.09
    _wall_box(b, "back", mx, sz, (3.2, 0.18), 0.82, "wood_light", k=4, bevel=False)
    _jar(b, "back", mx - 1.0, sz + 0.09, 0.46, 0.62, "spa_bubblegum", 5)
    _jar(b, "back", mx - 0.4, sz + 0.09, 0.38, 0.44, "spa_mint", 7)
    _wall_box(b, "back", mx + 0.8, sz + 0.3, (1.0, 0.42), 0.76, "offwhite", k=9)                   # a folded towel
    # the three tools hung on the tool board
    tx, tz = BOARD_X, F + 5.9
    _wall_box(b, "back", tx - 1.5, tz + 0.2, (1.0, 0.56), top, "spa_bubblegum", k=2, bevel=False)   # a brush
    _wall_box(b, "back", tx - 1.5, tz - 0.36, (0.9, 0.5), mid, "offwhite", k=3, bevel=False)
    _wall_box(b, "back", tx, tz + 0.3, (0.4, 1.5), top, "spa_sky", k=4, bevel=False)                # a comb
    _wall_box(b, "back", tx + 0.42, tz + 0.0, (0.5, 0.9), mid, "offwhite", k=5, bevel=False)
    _wall_box(b, "back", tx + 1.5, tz, (1.1, 0.8), mid, "pastel_butter", k=6, bevel=False)          # a sponge
    _wall_box(b, "back", tx + 1.5, tz + 0.5, (1.14, 0.24), top, "spa_mint", k=7, bevel=False)
    # the three framed cats on the left wall, over the stray box: a cat's face on each frame's card, a flat disc
    # with two ears
    turn = Matrix.Rotation(math.radians(45), 3, "X")
    for k, (y, coat) in enumerate(zip(FRAMES_Y, ("fur_orange", "fur_charcoal", "fur_grey"))):
        y += FRAME_SHIFT
        z = F + 6.9 + (0.25 if k == 1 else 0.0)
        _wall_round(b, "left", y, z - 0.25, 0.58, top, coat, k=4)
        for j, sy in enumerate((-1, 1)):
            _wall_box(b, "left", y + sy * 0.36, z + 0.22, (0.36, 0.36), mid, coat, k=2 + j, bevel=False, rot=turn)
    # the paw poster's paw, its pads flat discs the same way
    _wall_round(b, "right", 2.0, F + 6.7, 0.52, top, "spa_bubblegum", k=2)
    for j, (dy, dz) in enumerate(((-0.65, 0.65), (-0.22, 0.95), (0.22, 0.95), (0.65, 0.65))):
        _wall_round(b, "right", 2.0 + dy, F + 6.7 + dz, 0.2, mid, "spa_bubblegum", k=3 + j, segments=8)
    # the strays sign's paw, the same way
    bx = (BACK_DOOR[0] + BACK_DOOR[1]) / 2
    _wall_round(b, "back", bx, F + DOOR_H + 1.2, 0.36, top, "spa_cream", k=2)
    for j, (dx, dz) in enumerate(((-0.45, 0.42), (0.0, 0.58), (0.45, 0.42))):
        _wall_round(b, "back", bx + dx, F + DOOR_H + 1.2 + dz, 0.14, mid, "spa_cream", k=3 + j, segments=8)


# The room's shell, finished at every tier (issue 2507: the 2325 pass gave the walls a wainscot and the ceiling beams,
# but a new spa still read as a bare box). What a player buys or earns stays out of it: the wallpaper, the rug, the
# plants, the chandelier and the wall art are builds or tier pieces (#1993, the start stays plain), so this is only
# what a builder would have finished before opening: a cream ceiling, white posts under the beams with a corner board
# in each corner, and outside a mint plinth and a white post at each front corner.
POST_W = 0.5                      # a post's width along the wall
POST_OUT = 0.1                    # how far a post's face stands off the wall: under the crown's lower step (0.13)
POST_SINK = 0.05                  # how far its back goes into the wall, deeper than every other wall piece's back
CEILING_UNDER = (0.10, 0.01)      # the ceiling board's underside and top, this far under the walls' top (11.90 and
#                                   11.99 in a 12 tall room; the roof slab's underside is 0.03 under the top)


def _side_post(b, wall, y, w, z0, z1, k=0):
    sx = 1 if wall == "left" else -1
    xw = ROOM_X[0] if wall == "left" else ROOM_X[1]
    t = POST_OUT + POST_SINK + 0.003 * k
    b.box_base((xw + sx * (t / 2 - POST_SINK - 0.003 * k), y, FLOOR + z0), (t, w, z1 - z0), "offwhite", bevel=False)


def _back_post(b, x, w, z0, z1):
    t = POST_OUT + POST_SINK
    b.box_base((x, ROOM_Y[1] - (t / 2 - POST_SINK), FLOOR + z0), (w, t, z1 - z0), "offwhite", bevel=False)


def back_posts():
    """The back wall's posts (their x): 1.5 clear of each back door's edge, past the door's own frame, the same
    either side of the paw picture's bay (VIP_DOOR: the posts kept their places when the old doorway there was
    walled in, issue 3962, so the wall's rhythm and the room the helpers' stands have did not change), and one in
    the middle of a run longer than 14."""
    x0, x1 = ROOM_X
    out = []
    cuts = sorted(tuple(BACK_DOORS) + (VIP_DOOR,))
    runs, a = [], x0
    for d0, d1 in cuts:
        runs.append((a, d0))
        a = d1
    runs.append((a, x1))
    for a, c in runs:
        if a != x0:
            out.append(a + 1.5)
        if c != x1:
            out.append(c - 1.5)
        lo = a + (1.5 if a != x0 else 0.0)
        hi = c - (1.5 if c != x1 else 0.0)
        if hi - lo > 14.0:
            out.append((lo + hi) / 2)
    return sorted(out)


def _ceiling(b):
    """A cream ceiling board under the mint roof (`_Ceiling_Decor`, its own object so a roofless picture can leave it
    out): 0.045 into every wall, its top 0.02 into the roof. The beams, the lamp cords and a chandelier's plate (0.07
    of it shows) go through it."""
    x0, x1 = ROOM_X
    y0, y1 = ROOM_Y
    za, zb = WALL_H - CEILING_UNDER[0], WALL_H - CEILING_UNDER[1]
    b.box_base(((x0 + x1) / 2, (y0 + y1) / 2, FLOOR + za), (x1 - x0 + 0.09, y1 - y0 + 0.09, zb - za), "spa_cream",
               bevel=False)


def _shell(b):
    """The finished room shell inside (`_Shell_Decor`): the posts under the beams and the corner boards."""
    F = FLOOR
    y0, y1 = ROOM_Y
    bottom = 2.6                                       # every post starts inside the cap rail (2.44 to 2.70)
    bracket = WALL_H - BEAM[1] - 0.3                   # the beam brackets' underside: the posts carry them
    for wall in ("left", "right"):
        for y in beam_rows():
            _side_post(b, wall, y, POST_W, bottom, bracket + 0.16)
        # a corner board at each end, up into the crown's lower step (11.29 to 11.47)
        _side_post(b, wall, y0 + 0.24, 0.5, bottom + 0.02, WALL_H - CROWN_H - 0.08, k=1)
        _side_post(b, wall, y1 - 0.24, 0.5, bottom + 0.02, WALL_H - CROWN_H - 0.08, k=1)
    for x in back_posts():
        _back_post(b, x, POST_W, bottom + 0.01, WALL_H - CROWN_H - 0.06)


PLINTH = (-0.045, 1.1, 0.14)      # the front's plinth: bottom and top above the floor, and how far out it stands


def _facade(b):
    """The shop front's finish outside (`_Facade_Decor`): a mint plinth along the foot of the front wall, broken at
    the entrance inside its mint frame; a white post at each
    front corner, inside where tier 3's pearl pilasters stand (`_show_front3`), so those cover it whole; a white sill
    under each glazed window."""
    F = FLOOR
    x0, x1 = ROOM_X
    yw = ROOM_Y[0] - WALL_T                            # the front wall's outer face
    t = WALL_T
    z0, z1, out = PLINTH
    for a, c in ((x0 - t - 0.1, ENTRANCE[0] - 0.27), (ENTRANCE[1] + 0.27, x1 + t + 0.1)):
        b.box_base(((a + c) / 2, yw - (out - 0.04) / 2, F + z0), (c - a, out + 0.04, z1 - z0), "spa_mint", bevel=False)
    for x in (x0 - 0.35, x1 + 0.35):
        b.box_base((x, yw - (0.22 - 0.05) / 2, F - 0.04), (0.8, 0.27, WALL_H + 0.05), "offwhite", bevel=False)
    # a white sill under each glazed window, under its mint frame's bottom rail and further out than it
    for a, c, sill, _top, _seat in _glazed():
        b.box_base(((a + c) / 2, yw - (0.36 - 0.05) / 2, F + sill - 0.62), (c - a + 1.3, 0.41, 0.25), "offwhite",
                   bevel=False)


# What a new spa has only for show is in objects of its own (#1993, Derek 2026-12-07: "the spa/hotel should be
# relatively plain and blank when you first start and you should upgrade it overtime"), named for the spa tier that
# brings them (#1989, Design-Agent): `_Show_Tier2_Floor_Decor` the tub rug and the plants, `_Show_Tier2_Outside_Decor`
# the flower box, the pots and the lamp posts (with `_Show_Tier2_Outside_Flowers` and `_Show_Tier2_Outside_Glow`),
# `_Show_Tier3_Walls_WallArt` the wall pieces' solid plates and `_Show_Tier3_Walls_Decor` their relief and the towel shelf.
# No pennants along the side walls any more (issue 3700, Derek 2026-12-20: "this does not fit a lot of cosmetic themes
# so remove them"): tier 2's string of pastel diamonds (issue 2325) clashed with the wall looks drawn over the walls.
# The game leaves out the ones whose tier is not built. What stays in `_Decor`, `_WallArt` and `_Glow` does a job:
# the pendant lamps, the yard fence and the clock.
def _decor(b):
    """The three pendant lamps' cords and shades, the clock's hands and the yard fence. None of it collides."""
    F = FLOOR
    x0, x1 = ROOM_X
    y0, y1 = ROOM_Y
    _wall_decor(b)
    # the ceiling's tie beams on a bracket at each wall, as Catch a Cat Cafe's shop has them (issue 2325): one over
    # each row of pendant lamps, so every lamp hangs from a beam, and one over the walk-in counter's boards
    for k, y in enumerate(beam_rows()):
        b.box_base(((x0 + x1) / 2, y, F + WALL_H - BEAM[1]), (x1 - x0 + 0.1, BEAM[0], BEAM[1] + 0.01 + 0.002 * (k % 2)),
                   "wood_light", bevel=False)
        for sx, xw in ((1, x0), (-1, x1)):             # the brackets: over the highest shelf's jars (11.14)
            b.box_base((xw + sx * 0.23, y, F + WALL_H - BEAM[1] - 0.3), (0.54, BEAM[0] - 0.14, 0.32), "caramel_wood",
                       bevel=False)                    # 0.04 into the wall: behind the crown's back
    # pendant lamp cords and shades (the bulbs glow, in _glow)
    for x, y in lamp_spots():
        b.box((x, y, F + WALL_H - 1.0), (0.1, 0.1, 2.0), "fur_charcoal", bevel=False)     # a block: #1490
        for r, z0, h in ((0.76, 2.6, 0.32), (0.48, 2.3, 0.3)):     # the shade in two steps (a cone costs three; 3913)
            b.cyl_base((x, y, F + WALL_H - z0), r, h, "spa_mint", segments=12, bevel=False)
    _windows_inside(b)
    # a low white fence round the yard: posts and two rails, inside the plot edge so neighbours never overlap. Not on
    # the walk-in plot (issue 3608): there the Cat Hotel fills the yard to the side alleys and the fence stood in the
    # alleys beside its walls ("the sectioned outlines ... bottom of cat hotel and old area of garden")
    if LOBBY:
        return
    fy0, fy1 = y1 + WALL_T + 0.6, PLOT_Y[1] - 0.5
    fx = PLOT_X[1] - 0.5
    for x in (-fx, fx):
        for k in range(4):
            y = fy0 + (fy1 - fy0) * k / 3
            b.box_base((x, y, F - 0.01), (0.3, 0.3, 2.4), "offwhite", bevel=False)
        for z in (0.9, 1.9):
            b.box((x, (fy0 + fy1) / 2, F + z), (0.12, fy1 - fy0, 0.22), "offwhite", bevel=False)
    # the walk-in plot has no back run (issue 2895): the Cat Hotel's playroom stands over the yard's back edge, so it
    # crossed the room; the town's hedge closes the yard behind the hotel
    if LOBBY:
        return
    posts = round(2 * fx / 5.4)                        # 8 gaps on the small plot
    for k in range(1, posts):
        x = -fx + 2 * fx * k / posts
        b.box_base((x, fy1, F - 0.01), (0.3, 0.3, 2.4), "offwhite", bevel=False)
    for z in (0.92, 1.92):
        b.box((0, fy1, F + z), (2 * fx - 0.02, 0.12, 0.22), "offwhite", bevel=False)


def _show_floor(b):
    """Tier 2's floor pieces: the round rug under the tub and the plants."""
    F = FLOOR
    x0, x1 = ROOM_X
    y0, y1 = ROOM_Y
    tx, ty, _, _ = SPOTS["SpotTub"]
    b.cyl_base((tx, ty - 0.6, F + 0.03), 3.4, 0.035, "spa_bubblegum", segments=16, bevel=False, scale=(1.3, 1, 1))
    # Plants in two corners: the back right one, and a smaller one in the front right corner beside the chance board.
    # The front one stood by the left wall in front of the window seat until the Studio playtest (#298): there it
    # filled the follow camera on the walk back from the Bubble Bath.
    plants = [(x1 - 1.4, y1 - 1.4, 1.0), (x1 - 1.25, ROOM_Y[0] + 1.25, 0.85)]
    if DISPLAY:                                        # the display window's seat fills the front right corner
        plants.pop()
    for x, y, k in plants:
        b.cyl_base((x, y, F - 0.006), 0.7 * k, 1.4 * k, "terracotta", segments=10, bevel=False, radius2=0.85 * k)
        b.sphere((x, y, F + 2.2 * k), 1.1 * k, "leaf_green", segments=8, rings=6)
        b.sphere((x + 0.3 * k, y - 0.2 * k, F + 3.0 * k), 0.7 * k, "leaf_dark", segments=8, rings=5)


def _show_walls_decor(b):
    """Tier 3's wall pieces, the walk-through part: the towel shelf and the relief on the plates of `_wall_art`."""
    F = FLOOR
    # a towel shelf on the left wall, between the window seat and the stray box
    # (#670: the boards, the towels and the jars all reach into the wall and hang above SHELF_MIN, see `_wall_art`)
    for z in (SHELF_MIN + 0.1, SHELF_MIN + 2.1):
        _wall_box(b, "left", -4.0, F + z, (6.0, 0.2), 1.3, "wood_light", bevel=False)
        for k, (yy, sw) in enumerate(((-6.0, "spa_sky"), (-4.9, "spa_bubblegum"), (-3.8, "spa_mint"))):
            if z > SHELF_MIN + 1 and k == 2:
                continue
            hh = 0.5 + 0.12 * (k % 2)
            _wall_box(b, "left", yy, F + z + 0.1 + hh / 2, (0.9, hh), 1.15, sw, k=1)
        if z > SHELF_MIN + 1:
            for k, yy in enumerate((-2.6, -1.9)):
                _jar(b, "left", yy, F + z + 0.1, 0.44, 0.62 - 0.1 * k, "spa_sky" if k else "spa_bubblegum", 2)
    _wall_decor(b, show=True)


def _show_outside(b):
    """Tier 2's outside pieces: the flower box under the window, the pots at the entrance and two lamp posts."""
    F = FLOOR
    x0, x1 = ROOM_X
    y0, y1 = ROOM_Y
    # outside: the flower box under the window, pots by the entrance, lamp posts on the apron
    yo = y0 - WALL_T
    a, c = DISPLAY if DISPLAY else WINDOW              # the flower box: under the glazed window, never where
    if not COUNTER or DISPLAY:                         # customers stand at the counter
        b.box_base(((a + c) / 2, yo - 0.7, F - 0.01), (c - a - 1.0, 1.2, 1.3), "wood_light", bevel=False)
    # the pots: one each side of the entrance; with a counter the left one stands past the counter's far end
    for x in ((WINDOW[0] - 1.7) if COUNTER else (ENTRANCE[0] - 1.4), ENTRANCE[1] + 1.4):
        b.cyl_base((x, yo - 1.2, F - 0.01), 0.75, 1.5, "terracotta", segments=10, bevel=False, radius2=0.9)
        b.sphere((x, yo - 1.2, F + 2.3), 1.15, "leaf_green", segments=8, rings=6)
    for x in (PLOT_X[0] + 1.6, PLOT_X[1] - 1.6):
        b.box_base((x, PLOT_Y[0] + 1.6, F - 0.01), (0.4, 0.4, 7.0), "fur_charcoal", bevel=False)   # a block: #1490
        b.box((x, PLOT_Y[0] + 1.6, F + 7.1), (0.9, 0.9, 0.25), "fur_charcoal", bevel=False)


def _show_outside_glow(b):
    """The lamp posts' warm bulbs (Neon), blocks as the pendant bulbs are (#1490)."""
    for x in (PLOT_X[0] + 1.6, PLOT_X[1] - 1.6):
        b.box((x, PLOT_Y[0] + 1.6, FLOOR + 7.6), (0.6, 0.6, 0.75), "lamp_warm", bevel=False)


# Tier 3's marble front (#1989): a pearl pilaster at each front corner, from the apron up under the roof's edge,
# with a foot. The pearl fascia that stood on the roof's front edge, with its gold cap and row of
# bulbs, is gone (Derek, 2026-12-10, #2823: "the wide top of roofs look odd and the lights and white extension on it
# maybe we don't need that part"), and so are the pilasters' gold heads (#2826).
PILASTER_OVER = 0.0                 # the pilasters' height from their foot is the walls' height and this: their top
#                                     into the front roof board


def _show_front3(b):
    F = FLOOR
    x0, x1 = ROOM_X[0] - WALL_T - 0.5, ROOM_X[1] + WALL_T + 0.5     # the roof's side edges
    yw = ROOM_Y[0] - WALL_T
    for x in (x0 + 1.25, x1 - 1.25):
        b.box_base((x, yw - 0.12, F - 0.02), (1.3, 0.3, WALL_H + PILASTER_OVER), "pearl", bevel=False)
        b.box_base((x, yw - 0.18, F - 0.03), (1.6, 0.4, 0.9), "pearl", bevel=False)


LAMPS = ((-5.0, -2.0), (10.0, -1.0), (-10.0, 4.0))   # pendant lamps over the tub, the stations and the stray side
BEAM = (0.62, 0.5)                # a ceiling beam's width and height
BEAM_GAP = 11.0                   # the most ceiling left between two beams, or a beam and a wall


def beam_rows():
    """Where the ceiling's beams run across the room (their y): one for each row of pendant lamps (lamps within
    1.5 studs of depth share a row), one over the walk-in counter's two boards, which hang from it, and one more
    wherever that leaves more than BEAM_GAP of bare ceiling."""
    rows = []
    for _x, y in sorted(LAMPS, key=lambda p: p[1]):
        if not rows or y - rows[-1] > 1.5:
            rows.append(y)
    if LOBBY:
        rows.append(sign_spots()[0][1])
    rows.sort()
    out, last = [], ROOM_Y[0]
    for y in rows + [ROOM_Y[1]]:
        n = math.ceil((y - last) / BEAM_GAP)
        out += [last + (y - last) * i / n for i in range(1, n)]
        if y != ROOM_Y[1]:
            out.append(y)
        last = y
    return out


def lamp_spots():
    """The pendant lamps, each on its row's beam."""
    rows = beam_rows()
    return tuple((x, min(rows, key=lambda r: abs(r - y))) for x, y in LAMPS)


# The glazed windows' inside (issue 2325): a white casing, and curtains on a pole as Catch a Cat Cafe hangs them
# (its plot.py `_curtains`): a wood pole on two brackets off the wall, a mint curtain at each side from the pole to
# the sill, a bubblegum tie-back round each. A shut spa's curtains (`_closed`) fill the gap between these.
CURTAIN_W = 1.3                   # an open curtain's width
POLE_UP = 0.4                     # the pole's middle over the window's top
CURTAIN_Y = (0.11, 0.25)          # an open curtain's back and front, off the wall's inside face


def _glazed():
    """The windows with glass: (from, to, sill, top, has a seat)."""
    out = []
    if DISPLAY:
        out.append((DISPLAY[0], DISPLAY[1], DISPLAY_SEAT, DISPLAY_TOP, True))
    if not _front_counter():
        out.append((WINDOW[0], WINDOW[1], WINDOW_SEAT, WINDOW_TOP, not DISPLAY))
    return out


def _windows_inside(b):
    F = FLOOR
    y0 = ROOM_Y[0]
    for k, (a, c, sill, top, seat) in enumerate(_glazed()):
        def board(xa, xc, z0, z1, out, sw="offwhite", sink=SINK + 0.008):      # deeper in than the wainscot's backs
            b.box_base(((xa + xc) / 2, y0 + (out - sink) / 2, F + z0), (xc - xa, out + sink, z1 - z0), sw, bevel=False)
        # the casing: two sides and a head, set 0.02 back from the opening's own faces
        board(a - 0.38, a - 0.02, sill - 0.02, top + 0.04, 0.1)
        board(c + 0.02, c + 0.38, sill - 0.02, top + 0.04, 0.1)
        board(a - 0.46, c + 0.46, top + 0.02, top + 0.28, 0.14, sink=SINK + 0.012)
        if not seat:                                                           # and a sill board where no seat is
            board(a - 0.5, c + 0.5, sill - 0.1, sill + 0.02, 0.3, sink=SINK + 0.012)       # just over the cap rail
        pz = F + top + POLE_UP
        b.box(((a + c) / 2, y0 + 0.2, pz), (c - a + 1.5, 0.16, 0.16), "wood_light", bevel=False)      # the pole
        for x in (a - 0.6, c + 0.6):
            b.box((x, y0 + 0.1, pz), (0.12, 0.26, 0.26), "caramel_wood", bevel=False)                  # its brackets
        for x in (a - 0.02, c - CURTAIN_W + 0.02):
            ca, cc = CURTAIN_Y
            zb = F + sill + 0.06                                               # clear of the seat or the sill
            b.box_base((x + CURTAIN_W / 2, y0 + (ca + cc) / 2, zb), (CURTAIN_W, cc - ca, pz - 0.06 - zb), "spa_mint",
                       bevel=False)
            b.box((x + CURTAIN_W / 2, y0 + (ca + cc) / 2 + 0.01, zb + (top - sill) * 0.42), (CURTAIN_W + 0.08, cc - ca + 0.08, 0.3),
                  "spa_bubblegum", bevel=False)                                # the tie-back


def _glow(b):
    """The warm bulbs under the pendant shades (Neon). Each is a block: a bulb this small under its shade drew a
    ball's 430 triangles for nothing (#1490)."""
    F = FLOOR
    for x, y in lamp_spots():
        b.box((x, y, F + WALL_H - 2.65), (0.54, 0.54, 0.54), "lamp_warm", bevel=False)


def _flowers(b):
    """Flowers in the window box."""
    if COUNTER and not DISPLAY:
        return
    a, c = DISPLAY if DISPLAY else WINDOW
    yo = ROOM_Y[0] - WALL_T - 0.7
    # the leaves: one low green row from the first bloom to past the last (issue 3913: seven blocks before)
    b.box(((a + c) / 2 + 0.3, yo + 0.2, FLOOR + 1.3), (c - a - 1.1, 0.5, 0.36), "leaf_green", bevel=False)
    for k in range(7):
        x = a + 1.0 + (c - a - 2.0) * k / 6
        sw = ("spa_bubblegum", "pastel_butter", "spa_sky")[k % 3]
        # a bloom is a block stood on its corner, not a ball (#1490: a ball is about 36
        # blocks' worth of triangles, and six plots carried 84 of them in the street's worst view)
        b.box((x, yo, FLOOR + 1.45 + 0.06 * (k % 2)), (0.8, 0.8, 0.8), sw, bevel=False, rot=(math.radians(45), "Y"))


def _pads(b):
    for spot, sx, sy, sw in PADS:
        x, y, z, _ = SPOTS[spot]
        b.box_base((x, y, FLOOR - 0.01), (sx, sy, 0.07), sw, bevel=False)


def build_plot(mat):
    name = NAME
    # `_Show_TierOnly1_Trim`: tier 2's wood frame (`_Show_Tier2_Outside_Trim_Decor`) covers the mint one whole, so the
    # mint one stands at tier 1 alone (issue 3913)
    parts = [("", lambda b: (_floor(b), _yard(b))), ("_Wall", _walls), ("_WindowSeat", _window_seat),
             ("_Glass", _glass), ("_Roof", _roof), ("_Show_TierOnly1_Trim", _trim), ("_Bands", _bands),
             ("_Tiles", _tiles), ("_Decor", _decor), ("_Shell_Decor", _shell), ("_Ceiling_Decor", _ceiling),
             ("_Facade_Decor", _facade), ("_WallArt", _wall_art), ("_Glow", _glow),
             ("_Show_Tier2_Floor_Decor", _show_floor), ("_Show_Tier2_Outside_Decor", _show_outside),
             ("_Show_Tier2_Outside_Flowers", _flowers), ("_Show_Tier2_Outside_Glow", _show_outside_glow),
             ("_Show_Tier2_Outside_Canopy", _canopy), ("_Show_Tier2_Outside_Trim_Decor", lambda b: _trim(b, wood=True)),
             ("_Show_Tier3_Walls_WallArt", lambda b: _wall_art(b, show=True)), ("_Show_Tier3_Walls_Decor", _show_walls_decor),
             ("_Show_Tier3_Outside_Decor", _show_front3)]
    if COUNTER and LOBBY:                              # the walk-in counter, a place at a time (#2000)
        parts += [("_Counter", _counter_piece(0)), ("_Counter_Decor", _counter_decor),
                  ("_Counter_Barrier", _counter_piece_barrier(0))]
        for i in range(1, PLACES + 1):
            parts += [("_CounterPlace%d" % i, _counter_piece(i)),
                      ("_CounterPlace%d_Barrier" % i, _counter_piece_barrier(i))]
    elif COUNTER:
        parts += [("_Counter", _counter), ("_Counter_Decor", _counter_decor), ("_Counter_Barrier", _counter_barrier)]
    if COUNTER:
        parts += [("_CounterMat%d" % i, _counter_mat(i)) for i in range(1, PLACES + 1)]
    # no `_PickupMat` (issue 3072): no cat sits at the pickup place, so Derek read the butter pad as an empty seat
    objs = []
    for suffix, fn in parts:
        b = Builder()
        fn(b)
        ob = _tris(b.finalize(name + suffix, mat, bevel=0))
        ob.hide_render = suffix.endswith("_Barrier")
        objs.append(ob)
    return objs


def plot_rbx_extras():
    atts = []
    for spot, (x, y, z, turn) in SPOTS.items():
        M = Matrix.Translation((x, y, FLOOR + z)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
        atts.append((NAME, spot, M))
    return {"attachments": atts, "attributes": {"FloorHeight": {"Float64": FLOOR}}}


# -- the bigger plot (#746) ----------------------------------------------------------------------------------------
# The owner, 2026-11-26: make the base spa building bigger, and give customers "an open window from desk where they
# put their cats on the table while waiting so grabbing them is easy". CleanACat_Area_SpaPlotBig is that plot, a
# second model beside the small one so the game's switch (bigSpa) picks which stands on the street:
#
#   the room   48 by 32 studs inside (36 by 26), walls 12 tall as before. The plot is 56 wide and 54 deep: the front
#              edge stays 24 in front of the pivot, the back edge is 30 behind it, and the pivot is still the middle
#              of the front edge's length. Plots stand 56 apart (street.py's StreetBig).
#   unchanged  the front wall's line, the entrance and everything in front of the building: the queue mats, the
#              opening scene's spots and the spawn keep their numbers. The first tub and stations 2 and 3 keep
#              their X and stand TUBS_BACK further back (#1527).
#   moved      what stands on the back wall is 6 further back, what stands on a side wall 6 further out.
#   the counter  the display window left of the entrance (Roblox: on the tub's side, right behind the spawn) is an
#              open window with a counter through the wall, PLACES places PLACE_PITCH apart, place 1 nearest the
#              entrance. SpotCounterCat<i> is on the counter top (the cat faces the player inside), SpotCounter<i>
#              on the pavement straight behind it (the customer faces in). SpotCounterCrate<i> is on the counter
#              top between them, where a customer sets their carrier down with its gate toward the room, so the
#              cat walks out of it onto its mat. Each place has a mat, its own part
#              `_CounterMat<i>`, so the game can tint it to match its customer. `_Counter_Barrier` keeps players
#              off the counter and from hopping out through the window.
#   the display window  the residents' cushions (SpotWindow1 to 4) move to a new, lower glazed window right of the
#              entrance, with the spa's sign on the wall over it. The chance board and the gift stand move along
#              the right wall to make room for its seat.
BIG_NAME = "CleanACat_Area_SpaPlotBig"
BIG_ROOM_X, BIG_ROOM_Y = (-24.0, 24.0), (-16.0, 16.0)
BIG_WINDOW = (-21.6, -0.8)
BIG_DISPLAY = (12.4, 23.0)
BIG_SEAT = 2.8                    # the counter top above the floor
TUBS_BACK = 3.0                   # how far back the first three tubs stand in the bigger plot (#1527)


def _big_spots():
    s = dict(SPOTS)
    grow_x, grow_y = BIG_ROOM_X[1] - ROOM_X[1], BIG_ROOM_Y[1] - ROOM_Y[1]

    def move(name, dx=0.0, dy=0.0):
        x, y, z, turn = s[name]
        s[name] = (x + dx, y + dy, z, turn)

    for name in ("SpotVipDoor", "SpotGardenSide", "SpotGardenDoor", "SpotBuilder"):
        move(name, dy=grow_y)
    move("SpotStray", -grow_x, grow_y)
    move("SpotStation4", -grow_x)
    move("SpotStation5", -grow_x)
    # the first three tubs stand TUBS_BACK further from the counter (#1527; Derek, 2026-12-03: "a little too close
    # to front counter"): 12.3 studs of floor between the counter and the first tub's front, where there were 9.3.
    # The fourth tub's station on the side wall stays, and is then in line with them. The small plot keeps its
    # numbers: its back wall is 6 nearer, so the tubs would crowd the workers' stands.
    for name in ("SpotTub", "SpotStation2", "SpotStation3"):
        move(name, dy=TUBS_BACK)
    # along the right wall, both facing across the room: the gift stand clear of the display seat, the chance board
    # behind it (it stood by the entrance, where the seat is now)
    # the helpers' stands (SpaLayout.STAND_SPOTS.big, issue 2330): 4.2 studs in front of the back wall, 9 apart
    for name, x in (("SpotWorkerJo", 16.0), ("SpotWorkerLou", 7.0), ("SpotWorkerSam", -2.0)):
        s[name] = (x, BIG_ROOM_Y[1] - 4.2, 0.0, 0.0)
    s["SpotBuilder"] = (BIG_ROOM_X[1] - 1.5, 5.0, 0.0, 270.0)            # on the right wall, clear of Jo's stand
    s["SpotGift"] = (BIG_ROOM_X[1] - 1.6, -9.5, 0.0, 270.0)
    s["SpotBoard"] = (BIG_ROOM_X[1] - 0.9, -3.5, 0.0, 270.0)
    d0, d1 = BIG_DISPLAY
    s["SpotSign"] = ((d0 + d1) / 2, ROOM_Y[0] - WALL_T, 8.2, 0.0)     # on the wall over the display window
    s["TreatsBoardSpot"] = ((d0 + d1) / 2, ROOM_Y[0], 9.2, 180.0)     # inside, over the display window (#1772)
    s["SpotFeedback"] = (15.0, -10.0, 0.0, 180.0)      # right of the door, in front of the display seat, facing in (#1766)
    # the Build menu's outside builds (builds.py, 2026-11-30): the Front Garden on the ground under the display window,
    # the Spa Sign over the entrance on the wall's outside face, and the counter tiers over the counter window's
    # counter (the middle of the window on the wall's inner face, on the floor)
    s["SpotFrontGarden"] = ((d0 + d1) / 2, ROOM_Y[0] - WALL_T, 0.0, 0.0)
    s["SpotDoorSign"] = ((ENTRANCE[0] + ENTRANCE[1]) / 2, ROOM_Y[0] - WALL_T, DOOR_H + 0.62, 0.0)   # over the trim
    s["SpotCounterTier"] = ((BIG_WINDOW[0] + BIG_WINDOW[1]) / 2, ROOM_Y[0], 0.0, 0.0)
    # the Build menu's Decor tab (builds.py, 2026-11-30): three pots (the front left corner, beside the entrance's
    # left jamb, left of the back door), the wallpaper in the plot's own frame, the fish tank on the back wall right
    # of the VIP door (its shelf's top 3.4 up), the chandelier on the ceiling between the tub and the workers
    # plant 1 stands on the left wall just behind the counter's far end. It stood in the corner between that wall and
    # the counter, a gap as wide as the plant itself, so its leaves cut into the wall and the counter (issue 1715).
    # A pot stands 1.6 off a wall: the leaves reach 1.24 and the cap rail 0.27.
    s["SpotPlant1"] = (BIG_ROOM_X[0] + 1.6, COUNTER_Y[1] + 1.8, 0.0, 0.0)
    # plant 2 stands just inside the entrance's left jamb, in front of the counter's end (COUNTER_Y[1]) so no leaf
    # reaches over it (it stood against the wall there, half inside the counter: issue 1374); its pot is clear of
    # the doorway
    s["SpotPlant2"] = (0.1, COUNTER_Y[1] + 1.3, 0.0, 0.0)
    s["SpotPlant3"] = (-18.5, BIG_ROOM_Y[1] - 1.6, 0.0, 0.0)
    s["SpotWallpaper"] = (0.0, 0.0, 0.0, 0.0)
    s["SpotFishTank"] = (20.0, BIG_ROOM_Y[1], 3.4, 0.0)
    s["SpotChandelier"] = (2.0, 3.5, WALL_H - 0.03, 0.0)
    # the Warm Towel Rack (row 12): on the right wall under the paw poster, between the chance board and the builder
    s["SpotTowelRack"] = (BIG_ROOM_X[1], 0.9, 0.0, 270.0)
    # the Cat Café Corner (row 17): on the pavement past the counter's far end. The table's middle; the seated
    # customer under the right chair facing the table (as SpotCounter<i>, front the way they face); their cat on the
    # table facing them
    cafe = (BIG_WINDOW[0] - 3.0, ROOM_Y[0] - WALL_T - 3.3)
    s["SpotCafe"] = (cafe[0], cafe[1], 0.0, 0.0)
    s["SpotCafeSeat"] = (cafe[0] + 1.85, cafe[1], 0.0, 270.0)
    s["SpotCafeCat"] = (cafe[0] + 0.35, cafe[1], 2.3, 90.0)
    # the Grooming Room (row 16): a styling nook on the left wall past station 4, the same pad and turn as stations 4
    # and 5, clear of the stray's box and under the framed cats
    s["SpotGrooming"] = (s["SpotStation4"][0], s["SpotStation4"][1] + 5.5, 0.0, 90.0)
    for i in range(4):                                # the cushions, 1 furthest from the entrance as before
        s["SpotWindow%d" % (i + 1)] = (d1 - 1.3 - 2.6 * i, -14.2, DISPLAY_SEAT + 0.03, 0.0)
    for i in range(1, PLACES + 1):
        s["SpotCounter%d" % i] = (place_x(i), STAND_Y, 0.0, 180.0)
        s["SpotCounterCat%d" % i] = (place_x(i), CAT_Y, BIG_SEAT + MAT[2] - 0.01, 180.0)
        s["SpotCounterCrate%d" % i] = (place_x(i), CRATE_Y, BIG_SEAT, 180.0)
    return s


BIG = {
    "NAME": BIG_NAME, "ROOM_X": BIG_ROOM_X, "ROOM_Y": BIG_ROOM_Y, "PLOT_X": (-28.0, 28.0), "PLOT_Y": (-24.0, 30.0),
    "WINDOW": BIG_WINDOW, "WINDOW_SEAT": BIG_SEAT, "WINDOW_TOP": 9.0, "COUNTER": True, "DISPLAY": BIG_DISPLAY,
    "TOWELS_Y": 8.0, "FRAME_SHIFT": 6.0, "MIRROR_X": -2.9, "BOARD_X": 13.9, "SPOTS": _big_spots(),
    # pendant lamps: the tub, the stations, the counter's far end and two over the deeper back of the room
    "LAMPS": ((-5.0, -2.0 + TUBS_BACK), (10.0, -1.0 + TUBS_BACK), (-15.0, -8.0), (-14.0, 9.0), (15.0, 9.0)),
}


class big_layout:
    """`with big_layout():` builds with the bigger plot's numbers: every builder above reads the module's names
    when it runs, so swapping them for the length of a build is the whole change. Other modules that imported the
    small plot's numbers keep them."""

    LAYOUT = BIG

    def __enter__(self):
        self.old = {k: globals()[k] for k in self.LAYOUT}
        globals().update(self.LAYOUT)

    def __exit__(self, *exc):
        globals().update(self.old)


def build_plot_big(mat):
    with big_layout():
        return build_plot(mat)


def plot_big_rbx_extras():
    with big_layout():
        return plot_rbx_extras()


# -- the walk-in plot (#1890) ---------------------------------------------------------------------------------------
# The owner's playtest on 2026-12-06: "expanding the entire spa area is a good idea and customers can actually walk
# into the shop (instead of doing it from outside) then have a counter inside for drop off and pickup of cats and
# chairs they can sit at". Design's spec is docs/design/clean-a-cat/features/spa-lines.md (switch `spaInside`).
# CleanACat_Area_SpaPlotInside is a third plot beside the other two, so the switch picks it and nothing in them moves:
#
#   the room     48 wide as the bigger plot, so the street's pitch holds, and INSIDE_LOBBY (16) deeper: 48 by 48
#                inside, 1.5 times the floor. The plot's back edge is 16 further back (46 behind the pivot); the street
#                for it is street.py's StreetDeep.
#   unchanged    the front wall's line, the entrance, the display window right of it and everything on the pavement.
#   the lobby    the new 16 studs, right behind the front wall. The counter window of the bigger plot is glazed here,
#                and the counter stands across the room at the lobby's back: the bigger plot's counter moved 16 back
#                and grown past place 1 to a pickup place at the door end (pickup_x). Customers stand on the lobby
#                side, the player on the wash side, so the walk from the counter to the first tub is as it was. Right
#                of the counter's end the floor is open: 21 studs for the player to pass.
#   the wash floor  every spot behind the counter keeps its X and stands 16 further back, the walls' decor with it.
#   new spots    SpotPickup (the owner's stand at the pickup place, facing the counter), SpotPickupCat (on its butter
#                mat `_PickupMat`, the cat facing the owner), SpotDropOffSign and SpotPickupSign (the middles of the
#                two picture boards over the counter, facing the lobby), SpotWaitSeats (CleanACat_Build_WaitSeats1
#                to 3: on the inside of the front wall under the lobby's window, seats facing the tubs),
#                SpotLobbyWait1 to 3 (standing places right of the door for owners with no seat, facing the counter).
#   the same     SpotQueue1 to 3 and SpotCounter<i>, SpotCounterCat<i>, SpotCounterCrate<i> mean what they did: the
#                queue at the door, the drop off places at the counter, place 1 nearest the door.
INSIDE_NAME = "CleanACat_Area_SpaPlotInside"
INSIDE_LOBBY = 16.0
# Derek, 2026-12-07 (#1982): "have customers / counter space further apart its a little hard to choose between cats
# off counter easily". The walk-in counter's places stand 4.2 apart where the window counter's stand 3.2 (a window
# cannot grow). Six places and the pickup place make a counter 29.4 long: place 6's end is 0.3 off the left wall and
# the pickup end leaves 18.3 of open floor to the right wall.
INSIDE_PITCH = 4.2
INSIDE_PLACE_X1 = -0.6
# Derek, 2026-12-19 (issue 3607): "the spa ceiling feels a little low and roof decorations flashing into my camera
# view becaues of that adjust and make sure it doesn't break any decorations/builds/designs". The walk-in room's
# walls stand 4 studs taller than the other plots' 12, so the ceiling, its beams and lamps, the roof and everything
# hung from them (themes.py, overheads.py, the Chandelier's spot) go up with it; nothing on the walls below moves.
# The other modules read it as INSIDE_WALL_H (never plot.WALL_H, which is the small plot's outside a layout).
INSIDE_WALL_H = 16.0
INSIDE_STAYS = ("SpotQueue1", "SpotQueue2", "SpotQueue3", "SpotOpening", "SpotHeartSign", "SpotBox", "SpotBump",
                "SpotSign",
                "SpotFrontGarden", "SpotDoorSign", "SpotWindow1", "SpotWindow2", "SpotWindow3", "SpotWindow4",
                "SpotGift", "SpotBoard", "SpotMascot", "SpotCafe", "SpotCafeSeat", "SpotCafeCat",
                "SpotWallpaper", "TreatsBoardSpot")


def _inside_spots():
    s = dict(BIG["SPOTS"])
    d = INSIDE_LOBBY
    for name, (x, y, z, turn) in list(s.items()):
        if name not in INSIDE_STAYS:
            s[name] = (x, y + d, z, turn)
    def px_(i):                                        # place_x with this plot's numbers
        return INSIDE_PLACE_X1 - INSIDE_PITCH * (i - 1)

    for i in range(1, PLACES + 1):                     # the places stand INSIDE_PITCH apart (#1982)
        for name in ("SpotCounter%d", "SpotCounterCat%d", "SpotCounterCrate%d"):
            _x, y, z, turn = s[name % i]
            s[name % i] = (px_(i), y, z, turn)
    px = INSIDE_PLACE_X1 + INSIDE_PITCH                 # pickup_x()
    s["SpotPickup"] = (px, STAND_Y + d, 0.0, 180.0)
    s["SpotPickupCat"] = (px, CAT_Y + d, BIG_SEAT + MAT[2] - 0.01, 0.0)
    cy = (COUNTER_Y[0] + COUNTER_Y[1]) / 2 + d
    s["SpotDropOffSign"] = (px_(2), cy, SIGN_Z, 0.0)
    s["SpotPickupSign"] = (px, cy, SIGN_Z, 0.0)
    s["SpotWaitSeats"] = (-12.0, ROOM_Y[0] + 1.7, 0.0, 180.0)
    for i in range(3):
        s["SpotLobbyWait%d" % (i + 1)] = (12.0 + 3.0 * i, -9.5, 0.0, 180.0)
    # the kept builds' places in this room (#1939). The rinser stands on the first tub's rim and nowhere else, so its
    # spot is the first tub's. The rug lies in front of the seats, its near edge 0.3 clear of the biggest seats. The
    # fish tank hangs on the lobby's left wall facing across it (its shelf's top 3.4 up, as on the back wall). Plant 1
    # stands left of the door, plant 2 in the front left corner past the seats' end (the mascot's bed has the door's
    # right side); plant 3 moved back with the wash floor.
    x, y, _z, turn = s["SpotChandelier"]               # (#3607) under the taller room's ceiling
    s["SpotChandelier"] = (x, y, INSIDE_WALL_H - 0.03, turn)
    s["SpotRinser"] = s["SpotTub"]
    s["SpotRug"] = (-12.0, -7.2, 0.0, 0.0)
    s["SpotFishTank"] = (BIG_ROOM_X[0], -8.0, 3.4, 90.0)
    s["SpotPlant1"] = (ENTRANCE[0] - 1.7, ROOM_Y[0] + 1.6, 0.0, 0.0)
    s["SpotPlant2"] = (BIG_ROOM_X[0] + 1.6, ROOM_Y[0] + 1.6, 0.0, 0.0)
    # the feedback stand (#1766): the lobby's right side has the waiting seats, so it stands left of the door, between
    # plant 1 and the waiting seats, facing into the lobby
    s["SpotFeedback"] = (-5.0, ROOM_Y[0] + 3.5, 0.0, 180.0)
    return s


INSIDE = dict(BIG, **{
    "NAME": INSIDE_NAME, "ROOM_Y": (BIG_ROOM_Y[0], BIG_ROOM_Y[1] + INSIDE_LOBBY),
    "PLOT_Y": (-24.0, 30.0 + INSIDE_LOBBY), "LOBBY": INSIDE_LOBBY, "PLACE_PITCH": INSIDE_PITCH, "PLACE_X1": INSIDE_PLACE_X1,
    "PICKUP_GAP": INSIDE_PITCH, "WALL_H": INSIDE_WALL_H,
    "COUNTER_X": (INSIDE_PLACE_X1 - INSIDE_PITCH * (PLACES - 0.5), INSIDE_PLACE_X1 + INSIDE_PITCH * 1.5),
    "SPOTS": _inside_spots(),
    # the bigger plot's lamps over the wash floor, and two over the lobby: the seats and the door
    "LAMPS": tuple((x, y + INSIDE_LOBBY) for x, y in BIG["LAMPS"]) + ((-12.0, -9.0), (10.0, -9.0)),
})


class inside_layout(big_layout):
    """`with inside_layout():` builds with the walk-in plot's numbers."""

    LAYOUT = INSIDE


def build_plot_inside(mat):
    with inside_layout():
        return build_plot(mat)


def plot_inside_rbx_extras():
    with inside_layout():
        return plot_rbx_extras()


# -- a spa nobody has (#1768) ---------------------------------------------------------------------------------------
# Derek's Catch a Cat Cafe dresses an empty shop so it reads as closed, not broken. `CleanACat_Prop_ClosedSpa` (and
# `...Big`, `...Inside` for the other two plots) is that dressing, a model of its own placed at the plot's pivot while
# nobody has the plot, beside the waiting sign (1773): curtains drawn in every glazed window, a striped roller shutter
# half down in the entrance, a roller shutter down over the counter window (the big plot), a mat at the door and a
# ginger cat asleep on it. All of it walk-through; nothing stands where the waiting sign, the pots or the flower box do.
CLOSED_NAMES = {"": "CleanACat_Prop_ClosedSpa", "big": "CleanACat_Prop_ClosedSpaBig",
                "inside": "CleanACat_Prop_ClosedSpaInside"}
# The entrance's pieces (the half shutter, the mat and the cat) are the child Model `Step` since issue 3317: with the
# switch emptyDoors the game leaves it out and stands shut glass doors with an Empty sign there (glass_doors.py), so
# every empty spa no longer shows the same cat on the same mat. The curtains and the counter's shutter stay.
CLOSED_STEP = "_Step"
SHUTTER_DOWN = 3.5                  # how far the entrance's shutter hangs below the door's top


def _curtains(b, a, c, seat, top):
    """A window's curtains drawn shut, from x a to c: sky blue folds that fill the gap between the plot's own two
    open curtains (`_windows_inside`), just in front of them and up into the same pole, so blue reads through
    the glass against the pink front. Since issue 2325 the plot has the pole; before it this hung its own rail."""
    y = ROOM_Y[0] + CURTAIN_Y[1] + 0.07             # its back 0.01 in front of the open curtains, under the pole
    a, c = a + CURTAIN_W - 0.25, c - CURTAIN_W + 0.25  # a quarter stud over each open curtain's edge
    n = max(4, round((c - a) / 1.1))
    w = (c - a) / n
    zt = top + POLE_UP - 0.06                           # into the pole's underside
    for i in range(n):
        o = i % 2                                       # every other fold a little wider, deeper and shorter
        b.box_base((a + w * (i + 0.5), y + 0.06 * o, FLOOR + seat + 0.08 + 0.01 * o), (w + 0.004 * o, 0.12,
                   zt - seat - 0.08 - 0.03 * o), "pastel_sky" if o else "spa_sky", bevel=False)
    for x in ((a + c) / 2 - 0.17, (a + c) / 2 + 0.17):                  # the meeting edges, a tie of each colour
        b.box((x, y - 0.04, FLOOR + seat + (top - seat) * 0.55), (0.3, 0.1, 0.3), "pastel_butter", bevel=False)


def _shutter(b, a, c, z0, z1, y, box=True):
    """A roller shutter from x a to c, its slats mint and white turn about, from z0 down to z1 (above the floor)."""
    n = max(2, round((z0 - z1) / 0.6))
    h = (z0 - z1) / n
    for i in range(n):
        b.box_base(((a + c) / 2, y + 0.01 * (i % 2), FLOOR + z1 + h * i), (c - a - 0.02 * (i % 2), 0.14, h + 0.004 * (i % 2)),
                   "spa_mint" if i % 2 else "offwhite", bevel=False)
    b.box_base(((a + c) / 2, y, FLOOR + z1 - 0.12), (c - a + 0.06, 0.2, 0.14), "caramel_wood", bevel=False)    # its bar


def _closed(b, step):
    """`b` takes the windows' pieces and `step` the entrance's: the half shutter, the mat and the cat (issue 3317)."""
    e0, e1 = ENTRANCE
    yw = ROOM_Y[0] - WALL_T / 2                         # inside the wall's thickness, between the door's jambs
    _shutter(step, e0 + 0.01, e1 - 0.01, DOOR_H + 0.3, DOOR_H - SHUTTER_DOWN, yw)
    if COUNTER and not LOBBY:                           # the big plot: the counter window shut over its top
        a, c = WINDOW
        _shutter(b, a + 0.01, c - 0.01, WINDOW_TOP + 0.3, BIG_SEAT + COUNTER_T + 0.02, yw)
    else:
        _curtains(b, WINDOW[0], WINDOW[1], WINDOW_SEAT, WINDOW_TOP)
    if DISPLAY:
        _curtains(b, DISPLAY[0], DISPLAY[1], DISPLAY_SEAT, DISPLAY_TOP)
    # the mat at the door on the apron, and the cat asleep on it, curled, head on its paws, facing the street
    cx, my = (e0 + e1) / 2, ROOM_Y[0] - WALL_T - 1.4
    step.box_base((cx, my, FLOOR - 0.02), (4.6, 2.2, 0.08), "spa_bubblegum", bevel=False)
    step.box_base((cx, my, FLOOR + 0.05), (4.0, 1.7, 0.02), "spa_cream", bevel=False)
    kx, ky, kz = cx - 1.0, my + 0.1, FLOOR + 0.07
    fur = "fur_marmalade"
    step.box_base((kx, ky, kz), (1.4, 0.95, 0.62), fur, bevel=False)                       # the body, a loaf
    step.box_base((kx - 0.55, ky - 0.3, kz + 0.01), (0.62, 0.6, 0.58), fur, bevel=False)          # the head, low
    for sx in (-0.18, 0.18):
        step.pyramid((kx - 0.55 + sx, ky - 0.3, kz + 0.58), 0.24, 0.24, fur)
        step.box((kx - 0.55 + sx, ky - 0.615, kz + 0.33), (0.16, 0.04, 0.04), "fur_ink", bevel=False)   # shut eyes
    step.box_base((kx - 0.2, ky - 0.6, kz + 0.005), (0.62, 0.3, 0.22), "spa_cream", bevel=False)  # front paws under the chin
    step.box_base((kx + 0.15, ky + 0.62, kz + 0.015), (1.5, 0.32, 0.24), fur, bevel=False)          # the tail round the back
    step.box_base((kx - 0.75, ky + 0.55, kz + 0.02), (0.42, 0.42, 0.26), "spa_cream", bevel=False)  # its white tip


def build_closed(mat, which=""):
    with {"": _NoLayout, "big": big_layout, "inside": inside_layout}[which]():
        b, step = Builder(), Builder()
        _closed(b, step)
        return [_tris(b.finalize(CLOSED_NAMES[which], mat, bevel=0)),
                _tris(step.finalize(CLOSED_NAMES[which] + CLOSED_STEP, mat, bevel=0))]


class _NoLayout:
    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False


def closed_rbx_extras(which=""):
    return {"attributes": {"ClosedDressing": {"Bool": True}}}


# The desk bell's silver dome and button are Metal on the plots that carry it (desk_bell, issue 3035); no other piece of
# these plots is fur_silver.
BELL_PLOTS = ("CleanACat_Area_SpaPlot", BIG_NAME, INSIDE_NAME)


def bell_metal(names):
    try:
        import rbx_export  # here, not at the top: rbx_export needs bpy, and plot's numbers are read without it
    except ImportError:
        return
    for name in names:
        rbx_export.SWATCH_MATERIALS.setdefault(name, {})["fur_silver"] = "Metal"


bell_metal(BELL_PLOTS)


ASSETS = {"CleanACat_Area_SpaPlot": (build_plot, 25000), BIG_NAME: (build_plot_big, 25000),
          INSIDE_NAME: (build_plot_inside, 27000),
          **{n: ((lambda mat, w=w: build_closed(mat, w)), 900) for w, n in CLOSED_NAMES.items()}}
EXTRAS = {"CleanACat_Area_SpaPlot": plot_rbx_extras, BIG_NAME: plot_big_rbx_extras,
          INSIDE_NAME: plot_inside_rbx_extras,
          **{n: (lambda w=w: closed_rbx_extras(w)) for w, n in CLOSED_NAMES.items()}}
