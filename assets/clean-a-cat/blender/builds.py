"""Builds from the Build and upgrades catalogue (Gameplay-Engineer's draft of 2026-11-30, Derek: fill the Build menu).
Each is one model named CleanACat_Build_<Name>, placed by the game at a plot spot (plot.py) and drawn once built.
Original designs in the spa's pastel family; no rules here (prices, times and bonuses are BuildRules').

  CleanACat_Build_FrontGarden   row 14. Outside the big spa's front wall, under the display window, at the plot's
                                SpotFrontGarden (the middle of the window's span on the wall's outside face, on the
                                ground, front -Z to the street): two raised wooden flower beds with soil and pastel
                                flowers, a cream bench between them under the window facing the street, a low white
                                picket fence along the front with a gap in the middle so the bench is reachable, and
                                a round bush at each end. The beds and the bench's seat collide; the flowers, bushes
                                and pickets do not (`_Flowers`, `_Decor`). 10.6 wide and 4 deep: it stops 3 studs
                                short of the plot's front edge and 3.4 studs clear of the entrance.
  CleanACat_Build_SpaSign1      row 15, the Spa Sign in three tiers over the entrance, at the plot's SpotDoorSign
  CleanACat_Build_SpaSign2      (on the front wall's outside face, its bottom 0.62 over the entrance's top, front -Z):
  CleanACat_Build_SpaSign3      a board 8.4 wide and 1.0 tall with "CLEAN A CAT" in block letters.
                                  1 wood: a light wood board in a caramel frame, cream painted letters, a brass
                                    screw in each corner.
                                  2 neon: an ink board in a mint tube frame, bubblegum neon letters (`_Glow`: Neon day
                                    and night), a sky neon underline.
                                  3 gold: a gold board in a deep gold frame with a row of warm bulbs all round
                                    (`_Bulbs`, lit at night), pearl letters and a gold medallion with a pearl paw at each end.
                                Same size and pivot in every tier, so a tier swaps in place. Nothing collides (it is
                                over everyone's head).
  CleanACat_Build_Counter1..4   row 22, the counter in four tiers (wood, painted, marble, gold marble; row 13's Marble
                                Counter is tier 3), at the plot's SpotCounterTier (the middle of the big plot's counter
                                window on the front wall's inner face, on the floor, front -Z to the street). A skin
                                over the plot's own counter: a new top a hair bigger than the mint one all round and
                                a new front on the room side, so the plot's counter stays as it is under it and the
                                waiting cats, mats and carriers keep their places (the top's face is 0.02 over the old
                                one). Top and front collide like the plot's; trims and veins are `_Decor`.
                                  1 wood: a light wood top with a caramel edge, a caramel front of upright boards.
                                  2 painted: a cream top with a mint edge, a sky front with three cream panels.
                                  3 marble: a pearl top (no veins there, issue 2800) and a gold edge, a pearl front with veins and
                                    a gold kick plate.
                                  4 gold marble: a pearl top and a gold edge, a gold front with three
                                    pearl panels and a pearl kick plate.
  The Decor tab (rows 23 to 27), each at its own spot on the big plot (front -Y, into the room):
  CleanACat_Build_PottedPlant   a tall leafy plant in a bubblegum pot with a cream rim, one model the game puts at
                                SpotPlant1 to 3 (on the left wall behind the counter's far end, beside the
                                entrance's left jamb and left of the back door, each 1.6 off its wall: #1715). The pot collides; the leaves are `_Decor`.
  CleanACat_Build_BubbleWallpaper  pale sky wallpaper with pastel bubbles over the cream side and back walls, from the
                                mint band's cap rail to the ceiling, round the two back doors, at SpotWallpaper (the
                                room's middle, so the model is in the plot's own frame). The pink shop front keeps
                                its colour. 0.03 proud of the walls: what hangs on them stays in front of it.
  CleanACat_Build_BubbleWallpaper_Inside  the same paper for the walk-in plot (issue 2538): its room is 16 deeper
                                behind the same SpotWallpaper, so the side runs are 48 long and the back run lies on
                                its back wall 32 behind the pivot. The game picks it on walk-in plots.
  CleanACat_Build_FishTank      a lit tank on a mint wall shelf (water, sand, weed, three fish, rising bubbles), on the
                                back wall right of the VIP door at SpotFishTank (the shelf's top on the wall's face).
  CleanACat_Build_Chandelier    a gold ring of six candles with crystal drops, hung from the ceiling at SpotChandelier
                                (its pivot on the ceiling); nothing collides but the ceiling plate.
  CleanACat_Build_Rug           a soft oval rug, mint with a cream border and bubble dots, one model the game puts
                                under each tub at the tub's own spot. It covers the first tub's pink bath mat whole
                                and stands 0.11 over the floor.
  The Rinser slot (row 20, four tiers; row 11's Rain Shower Head is tier 3), one model the game puts at each tub's own
  CFrame (the claw-foot tub's pivot and turn, as the Rug, so it follows spawnView's turn). Everything stands on the
  tub's back rim at its right end, the mirror of the tap, clear of the cat and the towel. Only the flange or tray on
  the rim is the main part; the rest is `_Decor` (no collisions over the tub). Attachment `Rinse` on the main part is
  where the water leaves, its +Y along the water, for Motion-FX's stream. Same pivot in every tier, so a tier swaps
  in place.
  CleanACat_Build_Rinser1       1 hand jug: a brass caddy hooked over the rim with a big sky jug in it, spout to the
                                cat (`Rinse` at the spout, aimed in and down).
  CleanACat_Build_Rinser2       2 hose: a brass post on the rim with a mint hose coiled on its hook, its tail down
                                the tub's back to the floor, the nozzle in a clip aimed at the cat (`Rinse` at it).
  CleanACat_Build_Rinser3       3 rain shower: a brass riser with a pink and a sky valve, an arm over the tub and a
                                round head with a pearl face, 6.5 over the floor (1.7 over a 1.5 scale cat's ears,
                                2.9 under the pendant lamp). `Rinse` under the head's face, +Y straight down.
  CleanACat_Build_Rinser4       4 spa jets: the rain shower in gold, a bigger head with a mint ring and a lit pearl
                                rim (`_Glow`), hung lower (its face 5.75 over the floor, so the wash view shows it
                                under the step title), and three gold jets on the rim (`Jet1` to `Jet3`, aimed at the
                                cat).
  CleanACat_Build_TowelRack     row 12, the Warm Towel Rack: a brass ladder rail (two posts on feet braced to the wall,
                                six rails, ball finials) with three fluffy striped towels over it (sky, bubblegum and
                                a folded mint one) and a brass heat dial with a warm light (`_Glow`). On the big plot's
                                right wall under the paw poster, between the chance board and the builder's stand, at
                                SpotTowelRack (its back on the wall's face, front into the room). 3.4 wide, 4.35 tall.
                                The frame collides; the towels and dial are `_Decor`. Attachment `Steam` over the top
                                rail, +Y up, for a warm wisp.
  CleanACat_Build_CafeCorner    row 17, the Cat Café Corner, on the pavement past the counter's far end at SpotCafe
                                (the table's middle on the ground): a round light wood deck, a cream bistro table with
                                a mint edge (its top 2.3 up), two mint chairs with bubblegum cushions facing each other
                                across it, a sky teapot, a cup and a cake stand on the far half, and a bubblegum
                                parasol with a scalloped cream and pink valance (5.5 to 6.4 up). One more customer
                                waits here: SpotCafeSeat is on the ground under the right chair, facing the table (the
                                line's frame: the spot's front is the way they face), and their cat sits at
                                SpotCafeCat on the table, facing them. Root attributes SeatHeight (1.45) and
                                TableHeight. The deck, table and pedestal collide; chairs, parasol and tea are
                                `_Decor`.
  CleanACat_Build_SunDeck       row 18, the Rooftop Sun Deck, on the big plot's flat roof over the entrance at
                                SpotSunDeck (the roof's top, front -Y to the street): an 18 by 10 light wood deck with
                                board lines and a caramel edge, three loungers under a mint and a bubblegum parasol,
                                two cat beds and a water bowl, a cat tree with a bed on top, pastel bunting on three
                                posts along the front and two potted bushes. The parasols, bunting and cat tree show
                                over the parapet from the street. Looks only (no one walks up there): pets nap at
                                Attachments PetBed1 to 3 (the two beds and the tree's top), facing the street.
  CleanACat_Build_GroomingRoom  row 16, the Grooming Room: a styling nook on the left wall past station 4, on the
                                same 5 by 5 pad and quarter turn as stations 4 and 5, at SpotGrooming (front into the
                                room, the wall's face 2.8 behind the pivot): a bubblegum salon chair on a gold
                                pedestal (`CatSeat` 1.8 up, root SeatHeight and CatScale 1.5 as the stations), a cream
                                vanity with bottles and a comb, an oval gold mirror ringed with warm bulbs (`_Glow`),
                                two mint boards of six bows and a lilac rug. The chair and vanity collide.
"""

import math

from mathutils import Matrix, Vector

import common
import plot
from common import RB, Builder
import stations as st
from stations import _tris

GARDEN = "CleanACat_Build_FrontGarden"
SIGN = "CleanACat_Build_SpaSign%d"
GW, GD = 10.6, 4.0                # the garden's width (the display window's span) and depth from the wall
BED_W, BED_D, BED_H = 3.7, 1.5, 0.7
FLOWERS = ("bow_pink", "pastel_butter", "spa_sky", "velvet_lilac", "coat_cotton")
SW, SH, ST = 8.4, 1.0, 0.3        # the sign board's width, height and depth off the wall: between the entrance's
                                  # trim (DOOR_H + 0.4) and the awning, whose underside is 10.8 over the floor here.
                                  # 8.4 (issue 2534, was 10.6): with its frame 0.12 inside the entrance casing's
                                  # outer edges, so it clears the tier 2 awnings either side
_STAND = Matrix.Rotation(math.pi / 2, 3, "X")


# ---------------------------------------------------------------------------------------------- front garden --
def _bed(b, f, d, x):
    """A raised flower bed centred on x against the wall (Blender: the wall at y=0, the street at -Y)."""
    y = -BED_D / 2 - 0.25
    b.box_base((x, y, -0.02), (BED_W, BED_D, BED_H), "wood_light")                      # the planter box
    b.box_base((x, y, BED_H - 0.12), (BED_W + 0.16, BED_D + 0.16, 0.14), "caramel_wood", bevel=False)   # its rim
    d.box_base((x, y, BED_H - 0.1), (BED_W - 0.2, BED_D - 0.2, 0.09), "fur_brown", bevel=False)        # the soil
    k = 0
    for i in range(4):
        for j in range(2):
            fx = x - BED_W / 2 + 0.5 + i * (BED_W - 1.0) / 3 + (0.14 if j else -0.1)
            fy = y - 0.35 + j * 0.7
            h = 0.55 + 0.15 * ((i + j) % 3)
            f.cyl_base((fx, fy, BED_H - 0.02), 0.04, h, "leaf_green", segments=5, bevel=False)    # the stem
            f.box((fx + 0.1, fy, BED_H + h * 0.45), (0.16, 0.05, 0.08), "leaf_dark", bevel=False,
                  rot=Matrix.Rotation(0.5, 3, "Y"))                                               # a leaf
            col = FLOWERS[k % len(FLOWERS)]
            for a in range(4):                                                                    # four petals
                t = a * 2 * math.pi / 4 + 0.4 * j
                f.sphere((fx + 0.13 * math.cos(t), fy + 0.13 * math.sin(t), BED_H + h), 0.1, col, segments=6,
                         rings=4, scale=(1, 1, 0.55))
            f.sphere((fx, fy, BED_H + h + 0.02), 0.08, "pastel_butter" if col != "pastel_butter" else "fur_golden",
                     segments=6, rings=4, scale=(1, 1, 0.6))                                      # its middle
            k += 1


def _bench(b, x, y):
    """A cream bench with mint legs, its seat facing the street (-Y)."""
    b.box_base((x, y, 0.95), (2.8, 1.0, 0.4), "spa_cream")                               # the seat
    b.box_base((x, y + 0.42, 1.35), (2.8, 0.22, 1.0), "spa_cream")                       # the back
    for sx in (1, -1):
        for sy in (1, -1):
            b.box_base((x + sx * 1.2, y + sy * 0.32, -0.02), (0.22, 0.22, 0.99), "spa_mint", bevel=False)
        b.box_base((x + sx * 1.45, y, 1.35), (0.16, 0.9, 0.12), "spa_mint", bevel=False)   # the arms
        b.box_base((x + sx * 1.45, y - 0.3, 0.95), (0.14, 0.14, 0.42), "spa_mint", bevel=False)


def _fence(d, y, x0, x1):
    """A run of low white pickets on two rails between x0 and x1."""
    n = max(2, int((x1 - x0) / 0.5))
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        d.box_base((x, y, -0.02), (0.16, 0.1, 1.05), "coat_cotton", bevel=False)
        d.box((x, y, 1.08), (0.115, 0.08, 0.115), "coat_cotton", bevel=False, rot=Matrix.Rotation(math.pi / 4, 3, "Y"))
    for z in (0.3, 0.75):
        d.box((((x0 + x1) / 2), y + 0.085, z), (x1 - x0 + 0.1, 0.08, 0.12), "coat_cotton", bevel=False)


def build_front_garden(mat):
    b, f, d = Builder(), Builder(), Builder()
    for sx in (1, -1):
        _bed(b, f, d, sx * (GW / 2 - BED_W / 2 - 0.1))
        d.sphere((sx * (GW / 2 - 0.45), -GD + 0.75, 0.55), 0.6, "leaf_green", segments=8, rings=6)   # the bushes
        d.sphere((sx * (GW / 2 - 0.7), -GD + 0.95, 0.75), 0.42, "leaf_dark", segments=8, rings=5)
    _bench(b, 0.0, -0.9)
    gap = 1.6                                                    # the way in to the bench
    _fence(d, -GD + 0.1, -GW / 2 + 0.05, -gap / 2)
    _fence(d, -GD + 0.1, gap / 2, GW / 2 - 0.05)
    return [_tris(b.finalize(GARDEN, mat)), _tris(f.finalize(GARDEN + "_Flowers", mat)),
            _tris(d.finalize(GARDEN + "_Decor", mat))]


# -------------------------------------------------------------------------------------------------- the sign --
WORD = "CLEAN A CAT"
PX = 0.16                          # one letter pixel: letters 0.8 tall


def _letters(r, swatch, z_face, depth):
    w = common.text_width(WORD, PX)
    r.text(WORD, (w / 2, SH / 2 - 2.5 * PX, z_face), PX, depth, swatch, right=(-1, 0, 0), up=(0, 1, 0))


def build_sign(tier, mat):
    """Tier 0 worn (#1864: the Sign line starts with a worn one before wood), 1 wood, 2 neon, 3 gold. Roblox axes: the wall's face at z=0, the board in front of it (-Z), its
    bottom at y=0, centred on x."""
    name = SIGN % tier
    b, g, bulbs = RB(), RB(), RB()
    z0 = -ST                                               # the board's front face
    board, frame, letters = {0: ("fur_dusty", "fur_bramble", "spa_tile"),
                             1: ("wood_light", "caramel_wood", "spa_cream"),
                             2: ("fur_ink", "spa_mint", "spa_bubblegum"),
                             3: ("gold_mid", "gold_dark", "pearl")}[tier]
    b.span((-SW / 2, 0.0, z0), (SW / 2, SH, -0.01), board)
    fr = 0.16
    for y0, y1 in ((-fr, 0.0), (SH, SH + fr)):             # top and bottom of the frame
        (g if tier == 2 else b).span((-SW / 2 - fr, y0, z0 - 0.06), (SW / 2 + fr, y1, -0.01), frame)
    for x0, x1 in ((-SW / 2 - fr, -SW / 2), (SW / 2, SW / 2 + fr)):
        if tier == 0 and x0 > 0:                           # the worn sign has lost one end of its frame
            continue
        (g if tier == 2 else b).span((x0, 0.0, z0 - 0.06), (x1, SH, -0.01), frame)
    _letters(g if tier == 2 else b, letters, z0, 0.08)
    if tier == 0:                                          # two mismatched planks nailed over the frame's cracks
        for x, y, w in ((-SW / 2 + 1.5, SH + fr / 2, 1.5), (SW / 2 - 2.2, -fr / 2, 1.9)):
            b.box((x, y, z0 - 0.085), (w, 0.26, 0.06), "fur_hazel")
            for sx in (1, -1):
                b.box((x + sx * (w / 2 - 0.14), y, z0 - 0.125), (0.08, 0.08, 0.04), "fur_charcoal")
    elif tier == 1:                                        # a brass screw in each corner of the board
        for sx in (1, -1):
            for y in (0.17, SH - 0.17):
                b.box((sx * (SW / 2 - 0.2), y, z0 - 0.025), (0.12, 0.12, 0.05), "brass")
    elif tier == 2:                                        # a sky neon line under the letters
        g.span((-3.3, 0.025, z0 - 0.05), (3.3, 0.075, z0), "spa_sky")
    else:                                                  # a ring of bulbs and a paw medallion at each end
        n = 16
        for i in range(n):
            x = -SW / 2 + 0.2 + i * (SW - 0.4) / (n - 1)
            for y in (-fr / 2, SH + fr / 2):
                bulbs.box((x, y, z0 - 0.12), (0.16, 0.16, 0.12), "lamp_warm")
        for y in (0.25, 0.75):
            for sx in (1, -1):
                bulbs.box((sx * (SW / 2 + fr / 2), y, z0 - 0.12), (0.16, 0.16, 0.12), "lamp_warm")
        st = Builder()                                     # gold medallions with a pearl paw, Blender axes
        cz, y, r = SH / 2, -ST - 0.04, 0.32                # on the board's face either side of the letters
        for mx in (SW / 2 - 0.5, -SW / 2 + 0.5):           # 0.26 clear of the letters on the 8.4 board (issue 2534)
            st.cyl((mx, y, cz), r, 0.1, "gold_light", segments=14, bevel=False, rot=_STAND)
            st.cyl((mx, y - 0.06, cz - 0.06), 0.13, 0.04, "pearl", segments=10, bevel=False, rot=_STAND)      # pad
            for dx, dz in ((-0.15, 0.1), (-0.05, 0.18), (0.05, 0.18), (0.15, 0.1)):                         # toes
                st.cyl((mx + dx, y - 0.06, cz + dz), 0.05, 0.04, "pearl", segments=8, bevel=False, rot=_STAND)
    out = [_tris(b.b.finalize(name, mat))]
    if tier == 2:
        out.append(_tris(g.b.finalize(name + "_Glow", mat)))
    if tier == 3:
        out.append(_tris(bulbs.b.finalize(name + "_Bulbs", mat)))
        out.append(_tris(st.finalize(name + "_Paw_Decor", mat)))
    return out


# ----------------------------------------------------------------------------------------------- the counter --
COUNTER = "CleanACat_Build_Counter%d"
CW = 20.8                          # plot.BIG_WINDOW's width
TOP_Y = (-1.74, 2.44)              # the top from 1.74 out over the pavement to 2.44 into the room (plot: -1.7, 2.4)
TOP_Z = (2.40, 2.82)               # its thickness (plot: 2.44 to 2.8, the counter's top at BIG_SEAT)
FRONT_Y = 2.2                      # the new front's room face (the plot's front and its pink panel end by 2.145)
LOOK = {1: dict(top="wood_light", edge="caramel_wood", front="caramel_wood", panel=None, line="wood_light",
                kick="caramel_wood", vein=None),
        2: dict(top="spa_cream", edge="spa_mint", front="spa_sky", panel="spa_cream", line=None, kick="spa_mint",
                vein=None),
        3: dict(top="pearl", edge="gold_mid", front="pearl", panel=None, line=None, kick="gold_mid", vein="fur_mist"),
        4: dict(top="pearl", edge="gold_mid", front="gold_mid", panel="pearl", line=None, kick="pearl",
                vein="gold_light")}


def build_counter(tier, mat):
    L = LOOK[tier]
    b, d = Builder(), Builder()
    y0, y1 = TOP_Y
    z0, z1 = TOP_Z
    b.box_base((0, (y0 + y1) / 2, z0), (CW - 0.04, y1 - y0, z1 - z0), L["top"], bevel=False)            # the top
    b.box_base((0, (2.0 + FRONT_Y) / 2, -0.03), (CW - 0.08, FRONT_Y - 2.0, z0 + 0.03), L["front"], bevel=False)
    # an edge strip round the top's street and room edges
    for y in (y0 - 0.02, y1 + 0.02):                                       # sunk 0.01 into the top, so it holds
        d.box_base((0, y, z1 - 0.26), (CW - 0.02, 0.06, 0.2), L["edge"], bevel=False)
    d.box_base((0, FRONT_Y + 0.02, -0.02), (CW - 0.1, 0.06, 0.32), L["kick"], bevel=False)                 # kick plate
    if L["line"]:                                                                                          # boards
        n = 26
        for i in range(1, n):
            x = -CW / 2 + i * CW / n
            d.box_base((x, FRONT_Y + 0.02, 0.32), (0.05, 0.04, z0 - 0.36), L["line"], bevel=False)
    if L["panel"]:                                                                                         # panels
        pw = (CW - 1.6) / 3
        for i in range(3):
            x = -CW / 2 + 0.4 + pw / 2 + i * (pw + 0.4)
            d.box_base((x, FRONT_Y + 0.025, 0.55), (pw, 0.05, z0 - 0.95), L["panel"], bevel=False)
    if L["vein"] and tier == 3:                                                                            # marble
        # veins on the front only: on the top they read as loose sticks clipping through it (issue 2800, Derek on
        # the store page video, 2026-12-10: "random paper/wood lines ... like models clipping through top of counter")
        for i, (x, ln, turn) in enumerate(((-8.6, 2.6, 28), (-4.9, 3.2, -22), (-1.2, 2.2, 35), (2.6, 3.0, -30),
                                            (6.1, 2.4, 24), (8.9, 1.8, -36))):
            d.box((x + 0.4, FRONT_Y + 0.004, 1.3 + 0.3 * (i % 3)), (ln * 0.8, 0.008, 0.06), L["vein"],
                  bevel=False, rot=Matrix.Rotation(math.radians(turn * 0.6), 3, "Y"))
    return [_tris(b.finalize(COUNTER % tier, mat)), _tris(d.finalize(COUNTER % tier + "_Decor", mat))]


# ------------------------------------------------------------------------------------------------- the decor --
PLANT, PAPER, TANK, CHANDELIER, RUG = ("CleanACat_Build_PottedPlant", "CleanACat_Build_BubbleWallpaper",
                                       "CleanACat_Build_FishTank", "CleanACat_Build_Chandelier", "CleanACat_Build_Rug")
PAPER_INSIDE = PAPER + "_Inside"                         # the walk-in plot's (issue 2538)
BUBBLES = ("pastel_lilac", "spa_mint", "spa_bubblegum", "offwhite", "pastel_sky")


def build_potted_plant(mat):
    """A bubblegum pot with a cream rim, dark soil and a tall plant of broad leaves on thin stems."""
    b, d = Builder(), Builder()
    b.cyl_base((0, 0, -0.02), 0.42, 1.0, "spa_bubblegum", segments=10, radius2=0.52)        # the pot, wider up
    b.cyl_base((0, 0, 0.9), 0.58, 0.18, "offwhite", segments=10, bevel=False)                # its rim
    d.cyl_base((0, 0, 0.96), 0.47, 0.16, "fur_brown", segments=10, bevel=False)              # the soil, under it
    for i, (ang, tilt, h, ln) in enumerate(((0, 18, 1.5, 0.9), (72, 28, 1.15, 0.8), (144, 22, 1.8, 0.95),
                                            (216, 30, 1.05, 0.75), (288, 20, 1.4, 0.85), (36, 8, 2.1, 0.8))):
        a = math.radians(ang)
        out = math.sin(math.radians(tilt)) * h
        tx, ty = math.cos(a) * out, math.sin(a) * out
        tz = 1.1 + math.cos(math.radians(tilt)) * h
        lean = Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(math.radians(tilt), 3, "Y")
        d.box((tx / 2, ty / 2, (1.1 + tz) / 2), (0.05, 0.05, h + 0.02), "leaf_dark", bevel=False, rot=lean)   # stem
        th = math.radians(25 + tilt * 0.5)               # each leaf droops out from its stem's tip
        leaf = Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(th, 3, "Y")
        out_ = ln * 0.4                                  # its near end 0.1 of its length back over the tip
        lx, ly, lz = tx + math.cos(a) * math.cos(th) * out_, ty + math.sin(a) * math.cos(th) * out_, \
            tz - math.sin(th) * out_
        d.box((lx, ly, lz), (ln, 0.42 + 0.04 * (i % 2), 0.05), "leaf_green" if i % 2 else "leaf_dark",
              bevel=False, rot=leaf)
    return [_tris(b.finalize(PLANT, mat)), _tris(d.finalize(PLANT + "_Decor", mat))]


def _paper_runs(room_y=None):
    """The wallpaper's flat runs in the plot's frame: (axis, wall coordinate, room side sign, from, to, z0, z1).
    `room_y` is the room's front and back wall lines: the big plot's by default, the walk-in plot's for PAPER_INSIDE."""
    x0, x1 = plot.BIG_ROOM_X
    y0, y1 = room_y or plot.BIG_ROOM_Y
    lo, hi = 2.72, plot.WALL_H - 0.05                  # over the cap rail (2.70) to just under the ceiling (11.97)
    door_top = plot.DOOR_H + 0.02
    runs = [("x", x0, 1, y0 - 0.01, y1 - 0.03, lo, hi), ("x", x1, -1, y0 - 0.01, y1 - 0.03, lo, hi)]
    a = x0
    for d0, d1 in (plot.BACK_DOOR, plot.VIP_DOOR):
        runs.append(("y", y1, -1, a, d0 - 0.02, lo, hi))
        runs.append(("y", y1, -1, d0 - 0.02, d1 + 0.02, door_top, hi))     # over the door
        a = d1 + 0.02
    runs.append(("y", y1, -1, a, x1, lo, hi))
    return runs


def build_wallpaper(mat, name=None, room_y=None):
    """Pale sky panels 0.03 proud of the cream walls, with pastel bubbles (a disc and a white glint) scattered on a
    jittered grid. Built in the plot's frame: the pivot is the room's middle on the floor (SpotWallpaper)."""
    name = name or PAPER
    b, d = Builder(), Builder()
    t = 0.04                                            # 0.01 into the wall, 0.03 out of it
    k = 0
    for axis, w, side, a, c, z0, z1 in _paper_runs(room_y):
        mid = w + side * (t / 2 - 0.01)
        if axis == "x":
            b.box_base((mid, (a + c) / 2, z0), (t, c - a, z1 - z0), "tile_sky", bevel=False)
        else:
            b.box_base(((a + c) / 2, mid, z0), (c - a, t, z1 - z0), "tile_sky", bevel=False)
        face = w + side * 0.03
        cols = max(1, int((c - a) / 2.6))
        rows = max(1, int((z1 - z0) / 2.4))
        for i in range(cols):
            for j in range(rows):
                k += 1
                if (i * 7 + j * 3) % 5 == 4:            # a few gaps, so it reads as scattered
                    continue
                u = a + (c - a) * (i + 0.5) / cols + 0.45 * math.sin(k * 2.3)
                z = z0 + (z1 - z0) * (j + 0.5) / rows + 0.4 * math.cos(k * 1.7)
                r = 0.32 + 0.16 * ((k * 5) % 3)
                if u - r < a + 0.05 or u + r > c - 0.05 or z - r < z0 + 0.05 or z + r > z1 - 0.05:
                    continue
                col = BUBBLES[k % len(BUBBLES)]
                gl = "milk" if col != "offwhite" else "pastel_sky"
                if axis == "x":
                    rot = (math.radians(90), "Y")
                    d.cyl((face + side * 0.01, u, z), r, 0.02, col, segments=8, bevel=False, rot=rot)
                    d.cyl((face + side * 0.025, u - 0.35 * r, z + 0.35 * r), 0.25 * r, 0.02, gl, segments=6,
                          bevel=False, rot=rot)
                else:
                    rot = (math.radians(90), "X")
                    d.cyl((u, face + side * 0.01, z), r, 0.02, col, segments=8, bevel=False, rot=rot)
                    d.cyl((u - 0.35 * r, face + side * 0.025, z + 0.35 * r), 0.25 * r, 0.02, gl, segments=6,
                          bevel=False, rot=rot)
    return [_tris(b.finalize(name, mat)), _tris(d.finalize(name + "_Decor", mat))]


def build_wallpaper_inside(mat):
    """The walk-in plot's wallpaper (issue 2538). SpotWallpaper stays at the room's middle there (plot.INSIDE_STAYS:
    the themes hang from it), but the room is plot.INSIDE_LOBBY deeper, so the big plot's paper put its back wall run
    across the middle of the wash floor. This one runs the side walls' whole length and lies on the real back wall."""
    return build_wallpaper(mat, PAPER_INSIDE, plot.INSIDE["ROOM_Y"])


def _fish(d, x, z, col, flip):
    """A round little fish facing +x (or -x when flip), with a tail fin and an eye toward the room."""
    s = -1 if flip else 1
    d.sphere((x, -0.7, z), 0.22, col, segments=8, rings=5, scale=(1.3, 0.55, 0.9))
    d.box((x - s * 0.34, -0.7, z), (0.22, 0.06, 0.3), col, bevel=False, rot=Matrix.Rotation(math.radians(45), 3, "Y"))
    d.box((x + s * 0.13, -0.83, z + 0.05), (0.06, 0.04, 0.06), "fur_black", bevel=False)


def build_fish_tank(mat):
    """The shelf's top at z=0 on the wall (y=0), the tank on it, its lamp hood on top. Water is the clear `bubble`."""
    b, d, g = Builder(), Builder(), Builder()
    W, D, H = 3.6, 1.2, 1.9
    yc = -0.7
    b.box_base((0, -0.69, -0.22), (4.1, 1.4, 0.22), "spa_mint", bevel=False)                     # the shelf
    for sx in (1, -1):                                                                            # its brackets
        b.box_base((sx * 1.5, -0.3, -0.9), (0.16, 0.62, 0.7), "offwhite", bevel=False)
    b.box_base((0, yc, -0.01), (W, D, 0.16), "spa_cream", bevel=False)                           # the tank's base
    b.box_base((0, yc, H), (W, D, 0.14), "spa_cream", bevel=False)                               # its lid
    for sx in (1, -1):
        for sy in (1, -1):
            b.box_base((sx * (W / 2 - 0.06), yc + sy * (D / 2 - 0.06), 0.14), (0.12, 0.12, H - 0.13), "spa_cream",
                       bevel=False)
    d.box_base((0, yc, 0.15), (W - 0.24, D - 0.24, H - 0.16), "bubble", bevel=False)              # the water
    d.box_base((0, yc, 0.14), (W - 0.26, D - 0.26, 0.3), "treat_tan", bevel=False)                # the sand
    for x, h in ((-1.25, 1.1), (-1.05, 0.8), (1.2, 1.3), (0.95, 0.7)):                             # weed
        d.box_base((x, yc + 0.1, 0.43), (0.08, 0.06, h), "leaf_green", bevel=False,
                   rot=Matrix.Rotation(math.radians(8 if x > 0 else -8), 3, "Y"))
    d.sphere((0.2, yc + 0.15, 0.45), 0.2, "pearl", segments=8, rings=4, scale=(1.4, 1, 0.6))          # a pebble
    _fish(d, -0.45, 1.05, "fur_orange", False)
    _fish(d, 0.55, 1.4, "spa_bubblegum", True)
    _fish(d, 0.2, 0.8, "pastel_butter", True)
    for i, z in enumerate((0.75, 1.05, 1.35, 1.62)):                                              # bubbles
        d.sphere((-0.85 + 0.05 * (i % 2), yc - 0.05, z), 0.05 + 0.015 * i, "offwhite", segments=6, rings=4)
    b.box_base((0, yc, H + 0.13), (W - 0.6, D - 0.3, 0.22), "spa_mint", bevel=False)              # the lamp hood
    g.box_base((0, yc - 0.4, H + 0.15), (W - 0.9, 0.06, 0.08), "lamp_warm", bevel=False)          # its light strip
    return [_tris(b.finalize(TANK, mat)), _tris(d.finalize(TANK + "_Decor", mat)), _tris(g.finalize(TANK + "_Glow", mat))]


def build_chandelier(mat):
    """Hung from its pivot on the ceiling (z=0) down to about z=-3.3: a plate, a chain, a gold ring of six candles
    with warm flames (`_Glow`) and twelve crystal drops, a finial under it."""
    b, d, g = Builder(), Builder(), Builder()
    b.cyl_base((0, 0, -0.14), 0.5, 0.16, "gold_mid", segments=10, bevel=False)                   # the ceiling plate
    d.box_base((0, 0, -1.3), (0.07, 0.07, 1.18), "gold_dark", bevel=False)                       # the chain
    d.cyl_base((0, 0, -2.65), 0.14, 1.37, "gold_light", segments=8, bevel=False)                 # the stem
    d.sphere((0, 0, -2.7), 0.24, "gold_light", segments=8, rings=5)                               # the finial
    R, zr = 1.2, -2.35
    n = 12
    for i in range(n):                                                                            # the ring
        a = 2 * math.pi * (i + 0.5) / n
        d.box((R * math.cos(a), R * math.sin(a), zr), (0.12, 2 * math.pi * R / n + 0.04, 0.12),
              "gold_mid", bevel=False, rot=Matrix.Rotation(a, 3, "Z"))
    for i in range(6):                                                                            # arms and candles
        a = 2 * math.pi * i / 6
        cx, cy = R * math.cos(a), R * math.sin(a)
        d.box((cx / 2, cy / 2, zr - 0.02), (R, 0.08, 0.08), "gold_mid", bevel=False, rot=Matrix.Rotation(a, 3, "Z"))
        d.cyl_base((cx, cy, zr + 0.05), 0.12, 0.08, "gold_light", segments=8, bevel=False)          # the cup
        d.cyl_base((cx, cy, zr + 0.12), 0.07, 0.38, "offwhite", segments=6, bevel=False)            # the candle
        g.sphere((cx, cy, zr + 0.57), 0.08, "lamp_warm", segments=6, rings=4, scale=(1, 1, 1.5))    # the flame
    for i in range(n):                                                                            # crystal drops
        a = 2 * math.pi * (i + 0.5) / n
        dx, dy = R * math.cos(a), R * math.sin(a)
        d.box((dx, dy, zr - 0.17), (0.03, 0.03, 0.26), "gold_light", bevel=False)
        d.sphere((dx, dy, zr - 0.38), 0.09, "pearl", segments=4, rings=3, scale=(1, 1, 1.8))
    return [_tris(b.finalize(CHANDELIER, mat)), _tris(d.finalize(CHANDELIER + "_Decor", mat)),
            _tris(g.finalize(CHANDELIER + "_Glow", mat))]


def build_rug(mat):
    """An oval rug on the floor's tiles, the shape of the first tub's pink bath mat (plot.py) and a little bigger, so
    it covers that mat whole (its top is 0.065 over the floor): a cream border, a mint middle and pastel dots. Its
    middle is 0.6 in front of the tub's spot, as the mat's is."""
    b, d = Builder(), Builder()
    oval = (1.3, 1, 1)
    b.cyl_base((0, -0.6, 0.0), 3.7, 0.095, "spa_cream", segments=20, bevel=False, scale=oval)
    b.cyl_base((0, -0.6, 0.005), 3.25, 0.11, "spa_mint", segments=20, bevel=False, scale=oval)
    for i in range(10):
        a = 2 * math.pi * i / 10
        r = 2.2 if i % 2 else 1.4
        d.cyl_base((1.3 * r * math.cos(a), -0.6 + r * math.sin(a), 0.1), 0.24, 0.03, BUBBLES[i % 3], segments=8,
                   bevel=False)
    return [_tris(b.finalize(RUG, mat)), _tris(d.finalize(RUG + "_Decor", mat))]


# ------------------------------------------------------------------------------------------------------ rinser --
# Row 20, the Rinser slot in four tiers (row 11's Rain Shower Head is tier 3). Each is one model the game puts at each
# tub's own CFrame (the tub's pivot and turn, as the Rug), so it sits on the grown claw-foot tub (stations.py) and
# follows it when spawnView turns the tub. Everything stands on the tub's back rim at its right end, the mirror of
# the tap on the left, so the cat in the middle and the towel at the front stay clear. Attachment `Rinse` (on the
# main part) is where the water comes out, its +Y (Roblox) along the water: Motion-FX's stream starts there.
RINSER = "CleanACat_Build_Rinser%d"
RINSER_NAMES = ("Hand Jug", "Hose", "Rain Shower", "Spa Jets")
_TK = st.TUB_K


def _rim_mount():
    """The back rim's middle at the right end, mirrored from the tap (grown): (x, y, rim top, the rim's tangent turn)."""
    r = st.END_R - 0.03 - st.RIM_W / 2
    x = -st.TAP_X
    y = math.sqrt(r * r - (x - st.HALF) ** 2)
    turn = math.atan2(y, x - st.HALF) + math.pi / 2          # a box's local +X along the rim
    return _TK * x, _TK * y, _TK * st.RIM_Z, turn


HEAD = (0.1, 0.3, 6.5)            # the shower head's face centre: 1.7 over a 1.5 scale cat's ears (4.8) in the tub,
#                                   2.9 under the pendant lamp's shade (9.4)
JETS_HEAD_Z = 5.75                # the spa jets' bigger head hangs lower: at 6.5 it sat behind the wash view's step title
#                                   and meter (Sync on dev); its face is 0.95 over the ears


def _spout_at(m, z, deg, swatch, b, r=0.11):
    """A short pipe from point m at height z towards the tub's middle, tipped `deg` down; returns its mouth."""
    x, y = m
    a = math.atan2(-y, -x)
    t = math.radians(deg)
    ln = 0.42
    c = (x + math.cos(a) * math.cos(t) * ln / 2, y + math.sin(a) * math.cos(t) * ln / 2, z - math.sin(t) * ln / 2)
    rot = Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(math.pi / 2 + t, 3, "Y")
    b.cyl(c, r, ln, swatch, segments=8, bevel=False, rot=rot)
    return (x + math.cos(a) * math.cos(t) * ln, y + math.sin(a) * math.cos(t) * ln, z - math.sin(t) * ln), a, t


def _jug(b, d):
    """Tier 1: a brass caddy hooked over the back rim and a big sky jug standing in it, its spout to the cat, tall
    enough to show over the lather from the front."""
    x, y, z, turn = _rim_mount()
    rot = Matrix.Rotation(turn, 3, "Z")
    b.box_base((x, y, z - 0.02), (1.2, 0.62, 0.08), "brass", bevel=False, rot=rot)          # the caddy's tray
    out = Matrix.Rotation(turn + math.pi / 2, 3, "Z") @ Vector((1, 0, 0))                # away from the tub
    for sgn in (-1, 1):                                                                   # its lips, front and back
        q = Vector((x, y, z + 0.1)) + out * (sgn * 0.29)
        d.box(q, (1.16, 0.05, 0.16), "brass", bevel=False, rot=rot)
    hk = Vector((x, y, z - 0.17)) + out * 0.29                                            # the hook down the back
    d.box(hk, (0.3, 0.05, 0.36), "gold_dark", bevel=False, rot=rot)
    jx, jy = x - 0.1 * math.cos(turn), y - 0.1 * math.sin(turn)
    H, R0, R1 = 0.95, 0.3, 0.25
    d.cyl_base((jx, jy, z + 0.06), R0, H, "spa_sky", segments=12, bevel=False, radius2=R1)          # the jug
    d.cyl_base((jx, jy, z + 0.04 + H), R1 + 0.03, 0.1, "offwhite", segments=12, bevel=False)         # its lip
    d.cyl_base((jx, jy, z + 0.33), R0 - (R0 - R1) * 0.27 / H + 0.012, 0.14, "offwhite", segments=12,
               bevel=False, radius2=R0 - (R0 - R1) * 0.41 / H + 0.012)                             # a stripe
    a = math.atan2(-jy, -jx)                                                              # the spout, to the cat
    ra = Matrix.Rotation(a, 3, "Z")
    sp = (jx + math.cos(a) * 0.3, jy + math.sin(a) * 0.3, z + H - 0.02)
    d.box(sp, (0.26, 0.16, 0.12), "spa_sky", bevel=False, rot=ra @ Matrix.Rotation(math.radians(-25), 3, "Y"))
    hx, hy = jx - math.cos(a) * 0.36, jy - math.sin(a) * 0.36                             # the handle, away
    d.box((hx, hy, z + 0.55), (0.08, 0.09, 0.56), "spa_sky", bevel=False, rot=ra)
    for zz in (0.3, 0.8):
        d.box((jx - math.cos(a) * 0.3, jy - math.sin(a) * 0.3, z + zz), (0.14, 0.076, 0.07), "spa_sky",
              bevel=False, rot=ra)
    mouth = (sp[0] + math.cos(a) * 0.13, sp[1] + math.sin(a) * 0.13, sp[2] + 0.05)
    return mouth, (math.cos(a), math.sin(a), -0.6)


def _hose(b, d):
    """Tier 2: a brass post on the back rim with a mint hose coiled on its hook, high enough to show over the lather
    from the front, its tail running down the back of the tub to the floor, and the nozzle (a bubblegum grip, a
    brass barrel) in a clip on the post, aimed in and down at the cat."""
    x, y, z, turn = _rim_mount()
    rot = Matrix.Rotation(turn, 3, "Z")
    out = Matrix.Rotation(turn + math.pi / 2, 3, "Z") @ Vector((1, 0, 0))
    along = Vector((math.cos(turn), math.sin(turn), 0))
    b.cyl_base((x, y, z - 0.02), 0.2, 0.1, "brass", segments=10, bevel=False)              # the flange
    top = z + 1.75
    d.cyl_base((x, y, z + 0.06), 0.08, top - z - 0.06, "brass", segments=8, bevel=False)    # the post
    d.sphere((x, y, top), 0.12, "gold_dark", segments=8, rings=5)                           # its knob
    hook = Vector((x, y, top - 0.28)) + out * 0.13
    d.box(hook, (0.1, 0.3, 0.09), "brass", bevel=False, rot=rot)                           # the hook, outwards
    R = 0.45
    c = Vector((x, y, top - 0.28 - 0.06 - R)) + out * 0.2                                 # the coil hangs on it
    n = 14
    for k in range(2):                                                                    # two loops, side by side
        cc = c + out * (0.15 * k)
        for i in range(n):
            ang = 2 * math.pi * (i + 0.5 * k) / n
            p = cc + along * (R * math.cos(ang)) + Vector((0, 0, R * math.sin(ang)))
            seg = 2 * math.pi * R / n + 0.02 * (1 + i % 2)
            d.box(p, (0.13, 0.13 - 0.012 * (i % 2), seg), "spa_mint", bevel=False,
                  rot=rot @ Matrix.Rotation(-ang, 3, "Y"))
    tail = c + out * 0.3 + Vector((0, 0, -R))                                             # down the back
    d.box(tail + out * -0.02 + Vector((0, 0, 0.0)), (0.12, 0.26, 0.12), "spa_mint", bevel=False, rot=rot)
    d.cyl((tail.x + out.x * 0.1, tail.y + out.y * 0.1, tail.z / 2), 0.065, tail.z + 0.06, "spa_mint", segments=6,
          bevel=False)
    # the clip on the post and the nozzle in it
    cz = z + 0.42
    d.box(Vector((x, y, cz)) - out * 0.1, (0.2, 0.22, 0.14), "gold_dark", bevel=False, rot=rot)
    a = math.atan2(-y, -x)
    gx, gy = x + math.cos(a) * 0.22, y + math.sin(a) * 0.22
    d.cyl((gx, gy, cz + 0.02), 0.11, 0.34, "spa_bubblegum", segments=8, bevel=False)      # the grip, upright
    mouth, a, t = _spout_at((gx, gy), cz + 0.14, 35, "brass", d, r=0.08)
    d.cyl(mouth, 0.1, 0.06, "gold_dark", segments=8, bevel=False,
          rot=Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(math.pi / 2 + math.radians(35), 3, "Y"))
    return mouth, (math.cos(a) * math.cos(t), math.sin(a) * math.cos(t), -math.sin(t))


def _shower(b, d, g, gold):
    """Tiers 3 and 4: a riser from a flange on the rim up past the cat, an arm over the tub to a big round head with
    a pearl face and nozzle dots. `gold` makes it the spa jets: gold, a bigger head with a mint ring and a lit pearl
    rim (`_Glow`), and three jets on the rim aimed at the cat."""
    x, y, z, turn = _rim_mount()
    metal, dark = ("gold_mid", "gold_dark") if gold else ("brass", "gold_dark")
    hx, hy, hz = HEAD[0], HEAD[1], (JETS_HEAD_Z if gold else HEAD[2])
    riser_top = hz + 0.38
    b.cyl_base((x, y, z - 0.02), 0.24, 0.1, metal, segments=10, bevel=False)                  # the flange
    d.cyl_base((x, y, z + 0.06), 0.1, riser_top - z - 0.06, metal, segments=8, bevel=False)    # the riser
    d.sphere((x, y, riser_top), 0.15, metal, segments=8, rings=5)                              # the elbow
    ln = math.hypot(hx - x, hy - y)
    a = math.atan2(hy - y, hx - x)
    d.cyl(((x + hx) / 2, (y + hy) / 2, riser_top), 0.09, ln, metal, segments=8, bevel=False,
          rot=Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(math.pi / 2, 3, "Y"))                # the arm
    d.cyl_base((hx, hy, hz + 0.2), 0.09, riser_top - hz - 0.2, metal, segments=8, bevel=False)  # the drop
    R = 0.9 if gold else 0.72
    d.cyl_base((hx, hy, hz + 0.05), R, 0.17, metal, segments=16, bevel=False, radius2=R * 0.55)   # the head
    d.cyl_base((hx, hy, hz), R - 0.06, 0.06, "pearl", segments=16, bevel=False)                    # its face
    holes = [(0.0, 0.0)] + [(R * 0.4, 2 * math.pi * i / 6) for i in range(6)] + \
        [(R * 0.72, 2 * math.pi * (i + 0.5) / 10) for i in range(10)]
    for rr, aa in holes:
        d.cyl_base((hx + rr * math.cos(aa), hy + rr * math.sin(aa), hz - 0.02), 0.05, 0.03, "water", segments=6,
                   bevel=False)
    # the valve halfway up the riser, a pink and a sky knob like the tap's
    vz = z + 1.05
    d.sphere((x, y, vz), 0.17, metal, segments=8, rings=5)
    for sgn, sw in ((1, "spa_bubblegum"), (-1, "spa_sky")):
        d.cyl((x + sgn * 0.26 * math.cos(turn), y + sgn * 0.26 * math.sin(turn), vz), 0.07, 0.26, dark, segments=6,
              bevel=False, rot=Matrix.Rotation(turn, 3, "Z") @ Matrix.Rotation(math.pi / 2, 3, "Y"))
        d.sphere((x + sgn * 0.42 * math.cos(turn), y + sgn * 0.42 * math.sin(turn), vz), 0.11, sw,
                 segments=8, rings=4)
    jets = []
    if gold:
        d.cyl_base((hx, hy, hz + 0.21), R * 0.6, 0.05, "spa_mint", segments=16, bevel=False)    # a mint ring on top
        g.cyl_base((hx, hy, hz + 0.075), R + 0.05, 0.07, "pearl", segments=16, bevel=False)    # the lit rim
        rr = st.END_R - 0.03 - st.RIM_W / 2
        for deg in (-40.0, 0.0, 40.0):                  # round the right end and the straight back, off the tap
            if deg == 0.0:
                px, py = 0.0, rr
            else:
                px, py, _ = st._on_end(1, deg, rr)
            px, py = _TK * px, _TK * py
            b.cyl_base((px, py, z - 0.02), 0.17, 0.08, metal, segments=8, bevel=False)
            m, ja, jt = _spout_at((px, py), z + 0.12, 25, metal, d, r=0.09)
            g.sphere(m, 0.07, "pearl", segments=6, rings=4)
            jets.append((m, (math.cos(ja) * math.cos(jt), math.sin(ja) * math.cos(jt), -math.sin(jt))))
    return (hx, hy, hz - 0.03), (0.0, 0.0, -1.0), jets


def build_rinser(tier, mat):
    name = RINSER % tier
    b, d, g = Builder(), Builder(), Builder()
    if tier == 1:
        _jug(b, d)
    elif tier == 2:
        _hose(b, d)
    else:
        _shower(b, d, g, tier == 4)
    objs = [_tris(b.finalize(name, mat)), _tris(d.finalize(name + "_Decor", mat))]
    if tier == 4:
        objs.append(_tris(g.finalize(name + "_Glow", mat)))
    return objs


def _aim(at, along):
    """An attachment at `at` whose +Z in Blender (+Y in Roblox) runs along `along`."""
    q = Vector(along).normalized().to_track_quat("Z", "Y")
    return Matrix.Translation(at) @ q.to_matrix().to_4x4()


def rinser_rbx_extras(tier):
    def extras():
        b = Builder()                                   # throwaway: the builders only give back the points
        if tier == 1:
            m, along = _jug(b, b)
            jets = []
        elif tier == 2:
            m, along = _hose(b, b)
            jets = []
        else:
            m, along, jets = _shower(b, b, b, tier == 4)
        b.bm.free()
        atts = [(RINSER % tier, "Rinse", _aim(m, along))]
        atts += [(RINSER % tier, "Jet%d" % (i + 1), _aim(p, al)) for i, (p, al) in enumerate(jets)]
        return {"attachments": atts, "attributes": {"Tier": {"Float64": float(tier)}}}
    return extras


# -------------------------------------------------------------------------------------------- warm towel rack --
# Row 12, a heated rail of fluffy towels for the dry step. It stands on the big plot's right wall under the paw
# poster, between the chance board and the builder's stand, at SpotTowelRack (on the floor at the wall's face, front
# -Y into the room). Pivot at its base centre on the wall's face.
TOWEL_RACK = "CleanACat_Build_TowelRack"
RACK_W, RACK_Y = 3.0, -0.36                 # between the posts; the posts' and rails' line off the wall
RAILS = (0.9, 1.5, 2.1, 2.7, 3.3, 3.9)


def _towel_over(d, x, w, rail, drop, swatch, stripe):
    """A fluffy towel folded over the rail at height `rail`: a roll over the rail, a front and a back drape, a cream
    stripe across the front near its hem."""
    r = 0.18
    d.cyl((x, RACK_Y, rail), r, w + 0.04, swatch, segments=8, bevel=False, rot=Matrix.Rotation(math.pi / 2, 3, "Y"))
    for y, ln in ((RACK_Y - 0.12, drop), (RACK_Y + 0.12, drop * 0.7)):
        d.box((x, y, rail - ln / 2), (w, 0.12, ln), swatch, bevel=False)
    for k in (0, 1):                                    # two cream stripes near the hem
        d.box((x, RACK_Y - 0.12, rail - drop + 0.2 + 0.24 * k), (w + 0.02, 0.14, 0.1), stripe, bevel=False)


def build_towel_rack(mat):
    """A brass ladder rail on two feet, braced to the wall: two posts, six rails, ball finials. Three fluffy towels
    hang over it (sky, bubblegum and a folded mint one), and a brass heat dial with a warm light sits on the right
    post (`_Glow`)."""
    b, d, g = Builder(), Builder(), Builder()
    top = RAILS[-1] + 0.25
    for sx in (-1, 1):
        x = sx * (RACK_W / 2 + 0.07)
        b.box_base((x, RACK_Y - 0.04, 0.0), (0.3, 0.62, 0.14), "gold_dark", bevel=False)              # the foot
        b.cyl_base((x, RACK_Y, 0.12), 0.09, top - 0.12, "brass", segments=8, bevel=False)              # the post
        b.sphere((x, RACK_Y, top + 0.05), 0.15, "gold_mid", segments=8, rings=5)                       # finial
        for z in (0.9, top - 0.3):                                                                     # wall braces
            b.box((x, RACK_Y / 2 + 0.01, z), (0.08, -RACK_Y + 0.02, 0.08), "brass", bevel=False)
    for z in RAILS:
        b.cyl((0, RACK_Y, z), 0.06, RACK_W + 0.1, "brass", segments=8, bevel=False,
              rot=Matrix.Rotation(math.pi / 2, 3, "Y"))
    _towel_over(d, -0.72, 0.95, RAILS[5], 1.5, "spa_sky", "offwhite")
    _towel_over(d, 0.66, 0.95, RAILS[4], 1.5, "spa_bubblegum", "offwhite")
    _towel_over(d, -0.45, 1.15, RAILS[2], 0.95, "spa_mint", "offwhite")
    # the heat dial, facing the room on the right post, with its warm light
    dx = RACK_W / 2 + 0.07
    face = Matrix.Rotation(math.pi / 2, 3, "X")
    d.cyl((dx, RACK_Y - 0.14, 1.2), 0.17, 0.12, "gold_mid", segments=10, bevel=False, rot=face)
    g.cyl((dx, RACK_Y - 0.21, 1.2), 0.07, 0.04, "lamp_warm", segments=8, bevel=False, rot=face)
    return [_tris(b.finalize(TOWEL_RACK, mat)), _tris(d.finalize(TOWEL_RACK + "_Decor", mat)),
            _tris(g.finalize(TOWEL_RACK + "_Glow", mat))]


def towel_rack_rbx_extras():
    steam = Matrix.Translation((0.0, RACK_Y - 0.1, RAILS[-1] + 0.2))      # +Z (Roblox +Y) up, for warm steam
    return {"attachments": [(TOWEL_RACK, "Steam", steam)]}


# ------------------------------------------------------------------------------------------------ cat cafe corner --
# Row 17, the Cat Café Corner: a round bistro table under a striped parasol on the pavement past the counter's far
# end, where one more customer waits seated with their cat on the table. At SpotCafe (the table's middle on the
# ground). The seated customer's place is SpotCafeSeat (on the ground under the right chair, facing the table, the
# same frame as the line's SpotCounter<i>: the spot's front is the way they face), and their cat sits at SpotCafeCat
# on the table top, facing them.
CAFE = "CleanACat_Build_CafeCorner"
CAFE_TOP = 2.3                    # the table top's surface, a little under the counter's (2.8)
CAFE_R = 1.4
CAFE_CHAIR = 1.85                 # the chairs' middles from the table's middle, along x
CAFE_SEAT = 1.45                  # the chair seat's top
CAFE_CAT = (0.35, 0.0)            # where the cat sits on the table, toward the customer


def _parasol(d, x, y, z0, z1, top, canopy, r=2.1):
    """A parasol: an off-white pole from z0, a cone canopy from z1 to `top`, a scalloped valance alternating the
    canopy's colour and cream, and a gold finial."""
    d.cyl_base((x, y, z0), 0.06, top - z0 - 0.05, "offwhite", segments=6, bevel=False)
    d.cyl_base((x, y, z1), r, top - z1, canopy, segments=12, bevel=False, radius2=0.12)
    d.sphere((x, y, top + 0.06), 0.12, "gold_mid", segments=8, rings=5)
    n = 12
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        d.box((x + (r - 0.08) * math.cos(a), y + (r - 0.08) * math.sin(a), z1 - 0.1),
              (0.18, 2 * math.pi * (r - 0.1) / n - 0.02, 0.22), "offwhite" if i % 2 else canopy, bevel=False,
              rot=Matrix.Rotation(a, 3, "Z"))


def _cafe_chair(d, x, face):
    """A bistro chair at (x, 0): four mint legs, a bubblegum cushion and a mint back away from the table. `face` is
    +1 when it faces +x."""
    d.cyl_base((x, 0, CAFE_SEAT - 0.14), 0.55, 0.1, "spa_mint", segments=12, bevel=False)              # the seat
    d.cyl_base((x, 0, CAFE_SEAT - 0.05), 0.5, 0.05, "spa_bubblegum", segments=12, bevel=False)         # cushion
    for dx, dy in ((0.33, 0.33), (0.33, -0.33), (-0.33, 0.33), (-0.33, -0.33)):
        d.box_base((x + dx, dy, 0.0), (0.07, 0.07, CAFE_SEAT - 0.13), "spa_mint", bevel=False)
    bx = x - face * 0.52                                                                             # the back
    for dy in (-0.32, 0.32):
        d.box_base((bx, dy, CAFE_SEAT - 0.1), (0.07, 0.07, 1.25), "spa_mint", bevel=False)
    d.box((bx, 0, CAFE_SEAT + 0.95), (0.09, 0.8, 0.36), "spa_mint", bevel=False)
    d.box((bx, 0, CAFE_SEAT + 0.5), (0.08, 0.68, 0.08), "spa_mint", bevel=False)


def build_cafe_corner(mat):
    """A cream bistro table with a mint edge on a pedestal, two chairs, a teapot, a cup and a cake stand, a striped
    bubblegum and cream parasol, all on a round light wood deck."""
    b, d = Builder(), Builder()
    b.cyl_base((0, 0, -0.02), 2.6, 0.08, "wood_light", segments=20, bevel=False)                       # the deck
    b.cyl_base((0, 0, 0.05), 0.6, 0.12, "offwhite", segments=12, bevel=False, radius2=0.45)             # pedestal
    b.cyl_base((0, 0, 0.15), 0.1, CAFE_TOP - 0.25, "offwhite", segments=8, bevel=False)                 # stem
    b.cyl_base((0, 0, CAFE_TOP - 0.13), CAFE_R + 0.04, 0.09, "spa_mint", segments=20, bevel=False)      # edge
    b.cyl_base((0, 0, CAFE_TOP - 0.1), CAFE_R, 0.1, "spa_cream", segments=20, bevel=False)              # top
    _cafe_chair(d, CAFE_CHAIR, -1)
    _cafe_chair(d, -CAFE_CHAIR, 1)
    # on the table, away from the cat: a sky teapot, a cup on a saucer and a gold cake stand
    tx, ty = -0.85, 0.35
    d.sphere((tx, ty, CAFE_TOP + 0.2), 0.24, "spa_sky", segments=10, rings=6, scale=(1, 1, 0.85))
    d.sphere((tx, ty, CAFE_TOP + 0.4), 0.06, "offwhite", segments=6, rings=4)                           # lid knob
    d.cyl((tx + 0.27, ty, CAFE_TOP + 0.26), 0.04, 0.24, "spa_sky", segments=6, bevel=False,
          rot=Matrix.Rotation(math.radians(50), 3, "Y"))                                                # spout
    d.box((tx - 0.24, ty, CAFE_TOP + 0.21), (0.08, 0.06, 0.2), "spa_sky", bevel=False)                  # handle
    cx, cy = -0.65, -0.72
    d.cyl_base((cx, cy, CAFE_TOP - 0.01), 0.17, 0.03, "offwhite", segments=10, bevel=False)             # saucer
    d.cyl_base((cx, cy, CAFE_TOP + 0.01), 0.1, 0.13, "offwhite", segments=8, bevel=False, radius2=0.12) # cup
    d.cyl_base((cx, cy, CAFE_TOP + 0.13), 0.1, 0.02, "choco", segments=8, bevel=False)                  # tea
    kx, ky = -1.0, -0.2
    d.cyl_base((kx, ky, CAFE_TOP - 0.01), 0.07, 0.25, "gold_mid", segments=6, bevel=False)              # stand
    d.cyl_base((kx, ky, CAFE_TOP + 0.23), 0.24, 0.03, "gold_mid", segments=10, bevel=False)             # plate
    d.cyl_base((kx, ky, CAFE_TOP + 0.24), 0.16, 0.16, "spa_bubblegum", segments=10, bevel=False)        # cake
    d.sphere((kx, ky, CAFE_TOP + 0.43), 0.05, "bowl_red", segments=6, rings=4)                          # cherry
    # the parasol: a pole through the table, a bubblegum canopy with a cream and pink scalloped valance, a finial
    _parasol(d, 0, 0, CAFE_TOP, 5.6, 6.4, "spa_bubblegum")
    return [_tris(b.finalize(CAFE, mat)), _tris(d.finalize(CAFE + "_Decor", mat))]


def cafe_rbx_extras():
    return {"attributes": {"SeatHeight": {"Float64": CAFE_SEAT}, "TableHeight": {"Float64": CAFE_TOP}}}


# ------------------------------------------------------------------------------------------------ rooftop sun deck --
# Row 18, the Rooftop Sun Deck: a wooden deck on the big plot's roof (on posts over the front slope since #2829), toward the
# front so the parasol and loungers show over the parapet from the street. At SpotSunDeck (on the roof's top, front
# -Y to the street). Looks only: no one walks up there. Pets nap on its two cat beds while the player is away
# (Attachments PetBed1 and PetBed2 on the cushions, facing the street).
SUN_DECK = "CleanACat_Build_SunDeck"
DECK_W, DECK_D = 18.0, 10.0
DECK_H = 0.22
BEDS = ((2.8, -1.6, "spa_bubblegum"), (5.4, -0.9, "spa_sky"))
TOWER, TOWER_TOP = (7.4, 2.6), 3.6                # the cat tree and the height of its top shelf


def _lounger(d, x, y):
    """A white deck lounger, its back up at the +Y end: a frame on four legs, a mint seat cushion and a tilted back
    with a mint cushion."""
    z = DECK_H
    for dx in (-0.55, 0.55):
        for dy in (-1.3, 0.9):
            d.box_base((x + dx, y + dy, z - 0.01), (0.1, 0.1, 0.42), "offwhite", bevel=False)
    d.box_base((x, y - 0.25, z + 0.4), (1.3, 2.4, 0.12), "offwhite", bevel=False)                       # frame
    d.box_base((x, y - 0.25, z + 0.51), (1.16, 2.26, 0.14), "spa_mint", bevel=False)                    # cushion
    tilt = Matrix.Rotation(math.radians(-55), 3, "X")
    d.box((x, y + 1.25, z + 0.95), (1.3, 1.3, 0.12), "offwhite", bevel=False, rot=tilt)                 # back
    d.box((x, y + 1.18, z + 1.0), (1.16, 1.18, 0.14), "spa_mint", bevel=False,
          rot=tilt)
    d.box((x, y - 0.9, z + 0.67), (1.18, 0.5, 0.05), "spa_bubblegum", bevel=False)                     # a towel


def _cat_bed(d, x, y, sw, z=DECK_H):
    """A round cat bed: a cushion ring of ten soft blocks round a cream cushion, on a low base, standing on z."""
    d.cyl_base((x, y, z - 0.01), 0.95, 0.16, sw, segments=12, bevel=False)
    d.cyl_base((x, y, z + 0.14), 0.68, 0.14, "offwhite", segments=12, bevel=False)
    n = 10
    for i in range(n):
        a = 2 * math.pi * i / n
        k = i % 2                                       # neighbours differ a hair, so no two share a plane
        d.box((x + 0.8 * math.cos(a), y + 0.8 * math.sin(a), z + 0.3 + 0.008 * k), (0.3, 0.58, 0.3 + 0.03 * k), sw,
              bevel=False, rot=Matrix.Rotation(a, 3, "Z"))


def _cat_tower(d, x, y):
    """A cat tree, tall enough to show over the parapet from the street: a cream base, a rope post, a sky and a
    bubblegum shelf, a mint bed on top and a toy ball on a string."""
    z = DECK_H
    d.box_base((x, y, z - 0.01), (1.6, 1.6, 0.22), "spa_cream", bevel=False)
    d.cyl_base((x, y, z + 0.2), 0.2, TOWER_TOP - 0.1, "cardboard", segments=8, bevel=False)
    for h, r, sw in ((1.4, 0.75, "spa_sky"), (2.6, 0.85, "spa_bubblegum")):
        d.cyl_base((x + (0.25 if h < 2 else -0.25), y, z + h), r, 0.14, sw, segments=12, bevel=False)
    d.box((x - 0.85, y, z + 2.35), (0.03, 0.03, 0.42), "offwhite", bevel=False)                       # the string
    d.sphere((x - 0.85, y, z + 2.07), 0.14, "pastel_butter", segments=8, rings=5)                      # the ball
    _cat_bed(d, x, y, "spa_mint", z + TOWER_TOP)


def _bunting(d, x0, x1, y, top):
    """Pastel pennants on a sagging string between two posts' tops."""
    n = 8
    sag = 0.35
    pts = [(x0 + (x1 - x0) * k / n, top - sag * 4 * (k / n) * (1 - k / n)) for k in range(n + 1)]
    for k in range(n):
        (xa, za), (xb, zb) = pts[k], pts[k + 1]
        ln = math.hypot(xb - xa, zb - za)
        t = math.atan2(zb - za, xb - xa)
        d.box(((xa + xb) / 2, y, (za + zb) / 2), (ln + 0.02, 0.03, 0.03), "offwhite", bevel=False,
              rot=Matrix.Rotation(-t, 3, "Y"))
        cx, cz = (xa + xb) / 2, (za + zb) / 2
        d.cyl((cx, y, cz - 0.19), 0.2, 0.4, BUBBLES[k % 5] if k % 5 != 3 else "pastel_butter", segments=3,
              bevel=False, radius2=0.0, rot=Matrix.Rotation(math.pi, 3, "X"))


def build_sun_deck(mat):
    """The deck (light wood with darker board lines and a caramel edge), three loungers under a mint and a bubblegum
    parasol, two cat beds with a water bowl, a cat tree with a bed on top, pastel bunting along the front, and two
    potted bushes at the back corners."""
    b, d = Builder(), Builder()
    b.box_base((0, 0, -0.02), (DECK_W, DECK_D, DECK_H + 0.02), "wood_light", bevel=False)
    for k in range(1, 12):                                                                 # board lines
        y = -DECK_D / 2 + DECK_D * k / 12
        d.box_base((0, y, DECK_H - 0.005), (DECK_W - 0.3, 0.06, 0.017), "caramel_wood", bevel=False)
    for sy in (-1, 1):                                                                     # the edge
        d.box_base((0, sy * (DECK_D / 2 + 0.06), -0.02), (DECK_W + 0.24, 0.12, DECK_H + 0.1), "caramel_wood",
                   bevel=False)
    for sx in (-1, 1):
        d.box_base((sx * (DECK_W / 2 + 0.06), 0, -0.021), (0.12, DECK_D, DECK_H + 0.098), "caramel_wood",
                   bevel=False)
    for x in (-6.5, -3.4, -0.3):
        _lounger(d, x, 0.4)
    for x, sw in ((-4.95, "spa_mint"), (-1.85, "spa_bubblegum")):
        _parasol(d, x, 3.0, DECK_H - 0.01, 3.4, 4.2, sw, r=1.5)
    for x, y, sw in BEDS:
        _cat_bed(d, x, y, sw)
    d.cyl_base((4.4, -3.4, DECK_H - 0.01), 0.3, 0.14, "spa_sky", segments=10, bevel=False, radius2=0.36)   # bowl
    d.cyl_base((4.4, -3.4, DECK_H + 0.09), 0.27, 0.03, "water", segments=10, bevel=False)
    _cat_tower(d, *TOWER)
    for x in (-DECK_W / 2 + 0.9, DECK_W / 2 - 0.9):                                        # bushes at the back
        d.cyl_base((x, DECK_D / 2 - 0.9, DECK_H - 0.01), 0.5, 0.9, "terracotta", segments=10, bevel=False,
                   radius2=0.62)
        d.sphere((x, DECK_D / 2 - 0.9, DECK_H + 1.45), 0.8, "leaf_green", segments=8, rings=6)
    by, bt = -DECK_D / 2 + 0.35, DECK_H + 2.9                                              # the bunting's posts
    xs = (-DECK_W / 2 + 0.35, 0.0, DECK_W / 2 - 0.35)
    for x in xs:
        d.box_base((x, by, DECK_H - 0.01), (0.14, 0.14, bt - DECK_H + 0.12), "offwhite", bevel=False)
        d.sphere((x, by, bt + 0.14), 0.1, "gold_mid", segments=6, rings=4)
    _bunting(d, xs[0] + 0.08, xs[1] - 0.08, by, bt)
    _bunting(d, xs[1] + 0.08, xs[2] - 0.08, by, bt)
    up = Matrix.Translation((0.0, 0.0, DECK_LIFT))     # up over the pitched roof (#2829): the mesh and the Part log
    for q in (b, d):
        for v in q.bm.verts:
            v.co.z += DECK_LIFT
        q.prims = [(kind, up @ m, sw, extra) for kind, m, sw, extra in q.prims]
    objs = [_tris(b.finalize(SUN_DECK, mat)), _tris(d.finalize(SUN_DECK + "_Decor", mat))]
    legs = Builder()
    for x in (-DECK_W / 2 + 0.5, -3.0, 3.0, DECK_W / 2 - 0.5):
        for y in (-DECK_D / 2 + 0.5, 0.0, DECK_D / 2 - 0.5):
            z0 = _roof_top(y) - 0.08                   # rooted in the roof board
            legs.box_base((x, y, z0), (0.3, 0.3, DECK_LIFT + 0.01 - z0), "caramel_wood", bevel=False)
    objs.append(_tris(legs.finalize(SUN_DECK + "_Legs", mat)))
    return objs


# Since the spa's roof is pitched (#2826) the deck stands on posts over its front slope (#2829): SpotSunDeck is
# still the old flat roof's top, 5 behind the front wall's inner face, so the slope's top under the deck is
# `_roof_top(y)` in the deck's frame and the deck is lifted clear of it at its back edge.
def _roof_top(y):
    p = plot.ROOF_PITCH
    from_wall = y + 5.0 + plot.WALL_T                  # from the front wall's outer face, where the slope starts
    spot = plot.WALL_H - 0.03 + 0.8                    # SpotSunDeck's height over the floor
    return plot.WALL_H - 0.01 + p * from_wall + (plot.ROOF_T - 0.03) * math.sqrt(1 + p * p) - spot


DECK_LIFT = _roof_top(DECK_D / 2 + 0.12) + 0.15


def sun_deck_rbx_extras():
    beds = [(x, y, DECK_H) for x, y, _ in BEDS] + [(TOWER[0], TOWER[1], DECK_H + TOWER_TOP)]
    return {"attachments": [(SUN_DECK, "PetBed%d" % (i + 1), Matrix.Translation((x, y, z + 0.28 + DECK_LIFT)))
                            for i, (x, y, z) in enumerate(beds)]}


# ---------------------------------------------------------------------------------------------- grooming room --
# Row 16, the Grooming Room: a styling nook against the big plot's left wall, a third station on that wall past
# SpotStation4 (the same 5 by 5 pad and quarter turn), at SpotGrooming. Front -Y into the room, the wall's face 2.8
# behind the pivot. A bubblegum salon chair where the cat sits for the Style step (`CatSeat`, root attributes
# SeatHeight and CatScale as the stations), a cream vanity against the wall with bottles and a comb, a big gold
# framed mirror with warm bulbs (`_Glow`), two mint boards of bows either side of it and a lilac rug.
GROOMING = "CleanACat_Build_GroomingRoom"
GROOM_WALL = 2.8                  # the wall's face behind the pivot
STYLE_SEAT = 1.8                  # the chair's CatSeat, as high as the brush tables' (stations.GROOM_Z)
CHAIR_Y = 0.2
BOWS = ("bow_pink", "spa_sky", "velvet_lilac", "pastel_butter", "spa_mint", "bowl_red")


def _bow(d, x, y, z, sw, k=1.0):
    """A ribbon bow on a board, its face to the room: two loops and a knot, `k` times the size."""
    for sx in (-1, 1):
        d.cyl((x + sx * 0.17 * k, y, z), 0.16 * k, 0.08 * k, sw, segments=3, bevel=False, radius2=0.04 * k,
              rot=Matrix.Rotation(-sx * math.pi / 2, 3, "Y") @ Matrix.Rotation(math.pi / 6, 3, "Z"))
    d.sphere((x, y - 0.02, z), 0.07 * k, sw, segments=6, rings=4)


def build_grooming_room(mat):
    b, d, g = Builder(), Builder(), Builder()
    w = GROOM_WALL
    d.cyl_base((0, CHAIR_Y, -0.01), 2.1, 0.04, "pastel_lilac", segments=16, bevel=False)                 # the rug
    # the salon chair: a gold pedestal, a bubblegum seat, a tall rounded back and arms
    b.cyl_base((0, CHAIR_Y, 0.02), 0.65, 0.12, "gold_mid", segments=12, bevel=False, radius2=0.5)
    b.cyl_base((0, CHAIR_Y, 0.13), 0.14, STYLE_SEAT - 0.55, "gold_mid", segments=8, bevel=False)
    b.box_base((0, CHAIR_Y, STYLE_SEAT - 0.45), (1.5, 1.4, 0.36), "spa_bubblegum")                     # the seat
    b.box_base((0, CHAIR_Y, STYLE_SEAT - 0.1), (1.24, 1.14, 0.1), "spa_cream", bevel=False)             # cushion
    b.box_base((0, CHAIR_Y + 0.62, STYLE_SEAT - 0.12), (1.5, 0.26, 1.5), "spa_bubblegum")              # the back
    b.cyl((0, CHAIR_Y + 0.62, STYLE_SEAT + 1.38), 0.75, 0.24, "spa_bubblegum", segments=12, bevel=False,
          rot=Matrix.Rotation(math.pi / 2, 3, "X"), scale=(1, 0.5, 1))                                   # its top
    for sx in (-1, 1):                                                                                  # arms
        b.box_base((sx * 0.68, CHAIR_Y - 0.05, STYLE_SEAT - 0.12), (0.2, 1.1, 0.38), "spa_bubblegum")
    # the vanity against the wall: a cream cabinet with gold knobs and a pink top, bottles and a comb on it
    vy, vh = w - 0.42, 1.5
    b.box_base((0, vy, 0.0), (3.2, 0.8, vh), "spa_cream")
    b.box_base((0, vy - 0.02, vh - 0.02), (3.34, 0.88, 0.1), "spa_bubblegum", bevel=False)
    for x in (-0.8, 0.8):
        d.box((x, vy - 0.41, 0.85), (1.3, 0.04, 0.9), "spa_cream", bevel=False)                         # doors
        d.sphere((x - 0.5 * (1 if x > 0 else -1), vy - 0.45, 0.85), 0.07, "gold_mid", segments=6, rings=4)
    for x, h, sw in ((-1.25, 0.42, "spa_sky"), (-1.0, 0.3, "spa_bubblegum"), (1.2, 0.36, "spa_mint")):
        d.cyl_base((x, vy, vh + 0.07), 0.1, h, sw, segments=8, bevel=False)
        d.cyl_base((x, vy, vh + 0.06 + h), 0.05, 0.08, "offwhite", segments=6, bevel=False)
    d.box_base((0.7, vy - 0.15, vh + 0.07), (0.5, 0.12, 0.04), "spa_sky", bevel=False)                  # a comb
    # the mirror on the wall over the vanity: a gold oval frame, glass, warm bulbs round it
    mz = 3.45
    face = Matrix.Rotation(math.pi / 2, 3, "X")
    b.cyl((0, w - 0.05, mz), 1.15, 0.1, "gold_mid", segments=16, bevel=False, rot=face, scale=(1, 1.3, 1))
    d.cyl((0, w - 0.11, mz), 1.0, 0.04, "glass", segments=16, bevel=False, rot=face, scale=(1, 1.3, 1))
    for i in range(12):
        a = 2 * math.pi * (i + 0.5) / 12
        g.sphere((1.12 * math.sin(a), w - 0.13, mz + 1.46 * math.cos(a)), 0.1, "lamp_warm", segments=6, rings=4)
    # the bow boards either side of the mirror
    for k, sx in enumerate((-1, 1)):
        bx = sx * 2.0
        d.box((bx, w - 0.06, mz), (1.0, 0.03, 2.6), "offwhite", bevel=False)
        b.box((bx, w - 0.04, mz), (0.9, 0.08, 2.5), "spa_mint", bevel=False)
        for j in range(3):
            _bow(d, bx, w - 0.12, mz + 0.8 - 0.8 * j, BOWS[k * 3 + j], 1.35)
    return [_tris(b.finalize(GROOMING, mat)), _tris(d.finalize(GROOMING + "_Decor", mat)),
            _tris(g.finalize(GROOMING + "_Glow", mat))]


def grooming_rbx_extras():
    return {"attachments": [(GROOMING, "CatSeat", Matrix.Translation((0.0, CHAIR_Y - 0.05, STYLE_SEAT)))],
            "attributes": {"SeatHeight": {"Float64": STYLE_SEAT}, "CatScale": {"Float64": st.STATION_CAT_SCALE}}}


ASSETS = {GARDEN: (build_front_garden, 5000)}
for _t in (1, 2, 3, 4):
    ASSETS[COUNTER % _t] = (lambda mat, t=_t: build_counter(t, mat), 1500)
for _t in (0, 1, 2, 3):
    ASSETS[SIGN % _t] = (lambda mat, t=_t: build_sign(t, mat), 3000)
ASSETS.update({PLANT: (build_potted_plant, 800), PAPER: (build_wallpaper, 6000),
               PAPER_INSIDE: (build_wallpaper_inside, 9000), TANK: (build_fish_tank, 2500),
               CHANDELIER: (build_chandelier, 2500), RUG: (build_rug, 800)})
EXTRAS = {}
for _t in (1, 2, 3, 4):
    ASSETS[RINSER % _t] = (lambda mat, t=_t: build_rinser(t, mat), 1500)
    EXTRAS[RINSER % _t] = rinser_rbx_extras(_t)
ASSETS[TOWEL_RACK] = (build_towel_rack, 1500)
ASSETS[CAFE] = (build_cafe_corner, 2500)
EXTRAS[CAFE] = cafe_rbx_extras
ASSETS[SUN_DECK] = (build_sun_deck, 4000)
EXTRAS[SUN_DECK] = sun_deck_rbx_extras
ASSETS[GROOMING] = (build_grooming_room, 3000)
EXTRAS[GROOMING] = grooming_rbx_extras
EXTRAS[TOWEL_RACK] = towel_rack_rbx_extras
