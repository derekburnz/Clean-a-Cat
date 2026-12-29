"""Overhead decorations for the inside spa looks (issue 3073, switch overheadLooks).

Derek, 2026-12-13 (page video notes): "make sure it's not just a wallpaper changing and also has some sort of like
overhead decoration changing with those shots. Make them if they're not in the game and they need to be."

The CatPass looks (Mint, Peach, Lilac) and the pack looks (Disco, Royal) already hang bunting, lanterns and a
centrepiece from the ceiling, String lights strings bulbs round the walls, Snowy roof hangs snowflakes and the advent
star hangs over the room's middle. The eight looks below changed nothing overhead, so each gets one model of its own:

  CleanACat_Theme_WreathOverhead              pine garlands with red berries, a red bow at every hang point, red and
                                              gold baubles
  CleanACat_Theme_LitTreeOverhead             gold cords with lit gold stars and red, green and gold baubles
  CleanACat_Theme_GingerbreadCounterOverhead  red ribbons with red bows, gingerbread star cookies with white icing and
                                              peppermint rounds
  CleanACat_Theme_BubbleWallpaperOverhead     white cords with little bubbles and bubble bunches in the paper's blue,
                                              pink and white
  CleanACat_Theme_CandyStripesOverhead        pink and white bunting and pink and white striped paper lanterns
  CleanACat_Theme_PicnicPlaidOverhead         red, green and cream bunting and round paper fans
  CleanACat_Theme_DiamondsOverhead            gold cords with gold beads and big lilac, sky and gold diamonds
  CleanACat_Theme_PawPrintsOverhead           pink cords with paw print rounds and little sky fish

And the six wallpapers of issue 5199 (switch moreWalls):

  CleanACat_Theme_HeartsOverhead              pink and white bunting and big hearts
  CleanACat_Theme_CloudsOverhead              white cords with blue drops, white clouds and little suns
  CleanACat_Theme_DaisiesOverhead             leafy vines with big daisies
  CleanACat_Theme_CheckersOverhead            purple and white bunting and checkered blocks
  CleanACat_Theme_FishOverhead                teal cords with bubbles and round fish
  CleanACat_Theme_RainbowStripesOverhead      rainbow bunting and striped paper lanterns

Every one hangs from the walk-in room's ceiling beams over the wash floor (the beams across the room 8, 17 and 25
studs back from the plot's middle: what a player sees from the counter), built in the walk-in plot's frame so the
game puts it at the plot's pivot like the look itself (`xmas.py` looks do the same). Along each beam a cord swags
from hang point to hang point, its ends tucked into the beam's underside; small pieces ride the cord and a bigger
piece hangs on a short cord from each swag's low point. The plot's pendant lamps hang from the same beams: a swag
stops 0.7 short of a lamp's rod and nothing hangs within 1.9 of a lamp or the chandelier's spot, so neither is
crossed. Everything stays over OVER_FLOOR (well over a player's head and the tallest build; `build` fails otherwise) and inside the room
(ROOM_X: clear of the wall art and the shelves). No words and no figures: each look is told by its colours and shapes.

Root attributes Theme true, ThemeId <Look>, Overhead true and Plots "Inside"; a `_Glow` child Model (Lit tree's
stars and bulbs) has Twinkle = true. The game clones it into the look's inside pieces (SpaInside, overheadLooks).
"""

import json
import math
import os

from mathutils import Matrix, Vector

import gates
import palette
import plot
import rbx_export
from common import Builder
from stations import _tris

PREFIX = "CleanACat_Theme_"
SUFFIX = "Overhead"
# Gold up here is never Metal, which mirrors the grey blue room and reads olive brown (#4859): these two are lit in the
# game (palette.LIT_GOLD_ROOM). `gold_light` stays in the `_Glow` pieces only, where it is lit already.
GOLD, GOLD_SHADE = palette.GOLD_PLAIN, palette.GOLD_PLAIN_DEEP
BUDGET = 9000
HERE = os.path.dirname(os.path.abspath(__file__))
PLOT_RBX = os.path.join(HERE, "..", "rbx", plot.INSIDE_NAME + ".model.json")

BEAMS = (8.0, 17.0, 25.0)        # the wash floor's ceiling beams, Blender y (= Roblox z) of their middles
BEAM_BOTTOM = plot.FLOOR + plot.INSIDE_WALL_H - plot.BEAM[1]   # their underside (16.0 since issue 3607's taller room)
TUCK = 0.03                      # a hang point's cord end and knot reach this far into the beam
ROOM_X = (-21.0, 21.0)           # the swags' outer ends: 3 studs off the side walls, past the wall art and shelves
LAMP_GAP = 0.7                   # a swag ends this far from a lamp's rod
DROP_GAP = 1.9                   # nothing hangs nearer a lamp or the chandelier than this, across the floor
SPAN = 9.0                       # about this long a swag
SAG = 0.95                       # how far a swag hangs in the middle
STEPS = 6                        # cord pieces a swag
OVER_FLOOR = BEAM_BOTTOM - 4.0   # the lowest any piece may reach, plot frame: 4 under the beams (11.5 over the floor
                                 # since issue 3607; 7.5 before), over the tallest build (7.1) and a jumping player's
                                 # head, and up out of the camera's way
CHANDELIER = (2.0, 19.5)         # SpotChandelier (Blender x, y): the Chandelier build hangs there
# What Roblox draws (library/areas/model/tools/shape_count.py): a look's overhead stays under ROBLOX_TRIS and
# ROBLOX_PARTS, about what one CatPass look's bunting and lanterns cost (CleanACat_Theme_Mint: 7,924 and 104).
ROBLOX_TRIS, ROBLOX_PARTS = 10000, 420


def _lamps():
    """The pendant lamps' rods (Blender x, y), read from the walk-in plot's Part model: 0.1 wide, up into the
    ceiling, under the beams. Roblox x is Blender -x."""
    with open(PLOT_RBX, encoding="utf-8") as f:
        root = json.load(f)
    out = []

    def walk(node):
        for c in node.get("children", []):
            if c.get("className") == "Part":
                p = c["properties"]
                pos = p["CFrame"]["CFrame"]["position"]
                s = p["Size"]
                if s[0] < 0.2 and s[2] < 0.2 and s[1] > 1.0 and pos[1] + s[1] / 2 > BEAM_BOTTOM + 0.2 \
                        and pos[1] - s[1] / 2 < BEAM_BOTTOM and abs(pos[0]) < 23.5:
                    out.append((-pos[0], pos[2]))
            walk(c)
    walk(root)
    return out


def _bar(b, p0, p1, t, sw, w=None):
    """A thin straight block from p0 to p1, `t` thick, `w` wide (default t); its long axis along p0 to p1, its width
    level (along the beam), so a cord in a beam's plane faces the counter."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    q = d.to_track_quat("X", "Z")
    b.box(tuple((p0 + p1) / 2), (d.length + t * 0.6, w or t, t), sw, bevel=False, rot=q.to_matrix())


def _swag_points(a, c, y, z, sag=SAG, n=STEPS):
    return [Vector((a + (c - a) * i / n, y, z - sag * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)]


def _runs(y, lamps):
    """The swags along the beam at `y`: (start x, end x) pairs, between the room's ends and the lamps on this beam."""
    stops = sorted(x for x, ly in lamps if abs(ly - y) < 0.6)
    edges, a = [], ROOM_X[0]
    for x in stops:
        edges.append((a, x - LAMP_GAP))
        a = x + LAMP_GAP
    edges.append((a, ROOM_X[1]))
    out = []
    for a, c in edges:
        n = max(1, round((c - a) / SPAN))
        if c - a < 2.0:
            continue
        for i in range(n):
            out.append((a + (c - a) * i / n, a + (c - a) * (i + 1) / n))
    return out


def _clear(x, y, lamps):
    for lx, ly in list(lamps) + [CHANDELIER]:
        if math.hypot(x - lx, y - ly) < DROP_GAP:
            return False
    return True


class Look:
    """One look's overhead: its cord, the knot at each hang point, the small pieces on a swag and the piece that
    hangs from a swag's low point. `k` counts pieces so colours and sizes go round their lists."""
    cord = "offwhite"
    t = 0.09
    beads_per_swag = 0          # small pieces riding the cord, at the cord's joints
    lit = False

    def __init__(self):
        self.b, self.d, self.g = Builder(), Builder(), Builder()
        self.k = 0

    def cord_piece(self, i):
        return self.cord

    def knot(self, at):
        """At a hang point (on the beam's underside): a small block tucked into the beam."""
        self.b.box((at.x, at.y, BEAM_BOTTOM + TUCK - 0.12), (0.26, 0.26, 0.24), self.cord, bevel=False)

    def bead(self, at, i):
        pass

    def drop(self, top, i):
        """The piece hanging under the swag's low point `top` (the cord's underside). Returns nothing."""

    def swag(self, a, c, y):
        z = BEAM_BOTTOM + TUCK - self.t / 2
        pts = _swag_points(a, c, y, z)
        for i in range(STEPS):
            # every other piece a little slimmer across, so two pieces' faces never share a plane at a joint
            t = self.t - 0.012 * (i % 2)
            _bar(self.b, pts[i], pts[i + 1], t, self.cord_piece(i))
        if self.beads_per_swag:
            for j in range(1, STEPS):
                if j != STEPS // 2:
                    self.bead(pts[j], j)
        low = pts[STEPS // 2]
        if _clear(low.x, y, self.lamps):
            self.drop(Vector((low.x, y, low.z - self.t / 2)), self.k)
        self.k += 1

    def hang_cord(self, top, length, sw=None, t=0.045):
        """A thin cord from `top` down `length`, its top 0.04 into the swag. Returns its foot (centre, underside)."""
        sw = sw or self.cord
        self.d.box((top.x, top.y, top.z + 0.04 - length / 2), (t, t, length + 0.04), sw, bevel=False)
        return Vector((top.x, top.y, top.z + 0.04 - length))

    def build(self, name, mat, lamps):
        self.lamps = lamps
        for y in BEAMS:
            runs = _runs(y, lamps)
            done = set()
            for a, c in runs:
                for x in (a, c):
                    if round(x, 3) not in done:
                        done.add(round(x, 3))
                        self.knot(Vector((x, y, BEAM_BOTTOM)))
                self.swag(a, c, y)
        objs = [_tris(self.b.finalize(name, mat)), _tris(self.d.finalize(name + "_Decor", mat))]
        if self.lit:
            objs.append(_tris(self.g.finalize(name + "_Glow", mat)))
        low = min((o.matrix_world @ v.co).z for o in objs for v in o.data.vertices)
        if low < OVER_FLOOR:
            raise ValueError(f"{name} hangs down to {low:.2f}, under OVER_FLOOR {OVER_FLOOR}")
        return objs


STAND = Matrix.Rotation(math.pi / 2, 3, "X")    # a flat shape drawn in local XY, stood up facing the counter (-y)
FACE = (math.radians(90), "X")                     # a disc (cylinder) turned to face the counter: its axis along y


def _flag(bld, at, sw, size=0.66, drop=0.82, thick=0.06):
    """A bunting flag on a cord joint: a flat triangle facing the counter, its top edge in the cord (0.05 over the
    joint), its point hanging down. Two WedgeParts."""
    bld.fan((at.x, at.y, at.z + 0.05), (0.0, -drop), [(size / 2, 0.0), (-size / 2, 0.0)], thick, sw, rot=STAND)


def _ball(bld, at, r, sw, segments=10, rings=6, scale=(1, 1, 1)):
    bld.sphere((at.x, at.y, at.z), r, sw, segments=segments, rings=rings, scale=scale)


def _bauble(look, top, r, sw, cap=GOLD):
    """A round bauble under `top`: a gold cap tucked into its cord, the ball under it."""
    look.d.box((top.x, top.y, top.z - 0.1), (0.26, 0.26, 0.22), cap, bevel=False)
    _ball(look.d, Vector((top.x, top.y, top.z - 0.17 - r)), r, sw)


def _star_upright(bld, at, outer, inner, thick, sw, turn=0.0):
    """A five point star standing up, first point up, facing the counter (-y), turned `turn` about the upright."""
    stand = Matrix.Rotation(turn, 3, "Z") @ STAND
    bld.star((at.x, at.y, at.z), outer, inner, thick, sw, rot=stand)


def _disc(bld, at, r, thick, sw, segments=12):
    """A round facing the counter. A layer on a disc is a thicker, smaller disc through it, so it shows on both
    faces as one Part."""
    bld.cyl((at.x, at.y, at.z), r, thick, sw, segments=segments, bevel=False, rot=FACE)


# -- the eight looks ---------------------------------------------------------------------------------------------


class Wreath(Look):
    cord = "leaf_green"
    t = 0.3
    beads_per_swag = 1
    BAUBLES = (("shirt_red", 0.42), (GOLD, 0.36), ("shirt_red", 0.36), (GOLD_SHADE, 0.42))

    def cord_piece(self, i):
        return "leaf_green" if i % 2 == 0 else "leaf_dark"

    def knot(self, at):
        """A red bow: two loops, a knot and two tails, tucked into the beam."""
        z = BEAM_BOTTOM + TUCK
        d = self.b
        d.box((at.x, at.y, z - 0.2), (0.3, 0.36, 0.4), "shirt_red", bevel=False)
        for s in (1, -1):
            # loops tipped 34 degrees: a garland's first piece leaves a hang point at about 25, and the two met
            # face to face in one plane
            d.box((at.x + s * 0.36, at.y, z - 0.32), (0.5, 0.24 + 0.02 * (s > 0), 0.36), "shirt_red", bevel=False,
                  rot=(s * math.radians(34), "Y"))
            d.box((at.x + s * 0.2, at.y, z - 0.66), (0.14, 0.4 + 0.02 * (s > 0), 0.6), "bowl_red", bevel=False,
                  rot=(-s * math.radians(19), "Y"))

    def bead(self, at, i):
        """A red berry through the garland, showing on both sides."""
        if i % 2:
            self.d.box((at.x, at.y, at.z - 0.04), (0.18, self.t + 0.08, 0.18), "shirt_red", bevel=False)

    def drop(self, top, i):
        sw, r = self.BAUBLES[i % len(self.BAUBLES)]
        foot = self.hang_cord(top, 0.6 + 0.4 * (i % 2), GOLD)
        _bauble(self, foot, r, sw)


class LitTree(Look):
    cord = GOLD
    t = 0.08
    beads_per_swag = 1
    lit = True
    BAUBLES = ("shirt_red", "fur_emerald", GOLD_SHADE)

    def bead(self, at, i):
        """A little lit bulb under the cord, at every other joint."""
        if i % 2 == 0:
            return
        sw = ("gold_light", "shirt_red", "fur_emerald", "gold_light", "shirt_red")[(self.k + i) % 5]
        self.g.box((at.x, at.y, at.z - self.t / 2 - 0.12 + 0.03), (0.2, 0.2, 0.26), sw, bevel=False)

    def drop(self, top, i):
        if i % 2 == 0:
            # two gold stars crossed, as the advent star, so it reads from the side too (the second in the deeper
            # gold: a lit part has no shading, so one gold would lose the edge); a lit star through the first, a little
            # thicker, so it shows on both faces
            foot = self.hang_cord(top, 0.5 + 0.35 * (i % 4 == 2))
            r = 0.95
            c = Vector((foot.x, foot.y, foot.z - r + 0.08))
            _star_upright(self.d, c, r, 0.42, 0.24, GOLD)
            _star_upright(self.d, c, r - 0.03, 0.41, 0.22, GOLD_SHADE, turn=math.pi / 2)
            _star_upright(self.g, c, 0.56, 0.24, 0.3, "gold_light")
        else:
            foot = self.hang_cord(top, 0.6)
            _bauble(self, foot, 0.42, self.BAUBLES[(i // 2) % len(self.BAUBLES)])


class GingerbreadCounter(Look):
    cord = "shirt_red"
    t = 0.12
    beads_per_swag = 0

    def knot(self, at):
        z = BEAM_BOTTOM + TUCK
        self.b.box((at.x, at.y, z - 0.15), (0.3, 0.3, 0.3), "shirt_red", bevel=False)
        for s in (1, -1):
            self.b.box((at.x + s * 0.3, at.y, z - 0.25), (0.36, 0.2 + 0.02 * (s > 0), 0.28), "shirt_red",
                       bevel=False, rot=(s * math.radians(25), "Y"))

    def drop(self, top, i):
        if i % 2 == 0:
            # a gingerbread star cookie, a white icing star through it (both faces) and two candy buttons
            foot = self.hang_cord(top, 0.45 + 0.35 * (i % 4 == 2), "shirt_red")
            r = 1.0
            c = Vector((foot.x, foot.y, foot.z - r * 0.95 + 0.06))
            _star_upright(self.d, c, r, 0.5, 0.2, "fur_caramel")
            _star_upright(self.d, c, r * 0.76, 0.38, 0.24, "offwhite")
            for j, dz in enumerate((0.2, -0.04)):
                _disc(self.d, Vector((c.x, c.y, c.z + dz)), 0.12, 0.3 + 0.01 * j, ("shirt_red", "fur_emerald")[j],
                      segments=8)
        else:
            # a peppermint round: white, six red wedges round its middle through it, a white middle
            foot = self.hang_cord(top, 0.5, "spa_cream")
            r = 0.68
            c = Vector((foot.x, foot.y, foot.z - r + 0.04))
            _disc(self.d, c, r, 0.2, "offwhite", segments=12)
            for j in range(4):
                a0 = math.radians(90 * j + 10)
                a1 = a0 + math.radians(48)
                ro = r * 0.86
                self.d.fan((c.x, c.y, c.z), (0.0, 0.0), [(ro * math.cos(a0), ro * math.sin(a0)),
                                                        (ro * math.cos(a1), ro * math.sin(a1))],
                           0.24 + 0.004 * j, "shirt_red", rot=STAND)
            _disc(self.d, c, 0.16, 0.28, "offwhite", segments=8)


class BubbleWallpaper(Look):
    cord = "offwhite"
    t = 0.07
    beads_per_swag = 1
    COLOURS = ("spa_sky", "spa_bubblegum", "pastel_lilac", "spa_mint", "pastel_sky")

    def bead(self, at, i):
        if i == (2 if self.k % 2 else 4):           # one little bubble a swag, left and right in turn
            sw = self.COLOURS[(self.k + i) % len(self.COLOURS)]
            _disc(self.d, Vector((at.x, at.y, at.z - 0.24)), 0.24, 0.12, sw, segments=10)

    def drop(self, top, i):
        """A bubble on a cord, big and small in turn, a white shine on the big ones."""
        foot = self.hang_cord(top, 0.35 + 0.45 * (i % 2))
        z = foot.z + 0.03
        sizes = (0.5,) if i % 2 else (0.66,)
        for j, r in enumerate(sizes):
            sw = self.COLOURS[(i + j) % len(self.COLOURS)]
            z -= r
            _ball(self.d, Vector((foot.x, foot.y, z)), r, sw)
            z -= r - 0.06
        big = sizes[-1]
        zb = z + big - 0.06
        if i % 2:
            return                                  # the shine on the big ones only
        self.d.box((foot.x - big * 0.36, foot.y - big * 0.8, zb + big * 0.34), (big * 0.26, 0.08, big * 0.26),
                   "offwhite", bevel=False, rot=Matrix.Rotation(math.pi / 4, 3, "Y"))


class CandyStripes(Look):
    cord = "spa_bubblegum"
    t = 0.08
    beads_per_swag = 1

    def bead(self, at, i):
        _flag(self.d, at, "spa_bubblegum" if (self.k + i) % 2 else "offwhite", thick=0.06 + 0.004 * (i % 2))

    def drop(self, top, i):
        """A pink and white striped paper lantern: three round bands, a pink cap and foot."""
        foot = self.hang_cord(top, 0.4 + 0.35 * (i % 2), "offwhite")
        z = foot.z + 0.03
        self.d.box((foot.x, foot.y, z - 0.1), (0.42, 0.42, 0.2), "spa_bubblegum", bevel=False)
        z -= 0.2
        for j, (rr, h) in enumerate(((0.56, 0.36), (0.66, 0.4), (0.56, 0.36))):
            self.d.cyl((foot.x, foot.y, z - h / 2), rr, h + 0.02, "spa_bubblegum" if j != 1 else "offwhite",
                       segments=12, bevel=False)
            z -= h
        self.d.box((foot.x, foot.y, z - 0.08), (0.38, 0.38, 0.2), "spa_bubblegum", bevel=False)
        self.d.box((foot.x, foot.y, z - 0.38), (0.08, 0.08, 0.44), "spa_bubblegum", bevel=False)


class PicnicPlaid(Look):
    cord = "spa_cream"
    t = 0.08
    beads_per_swag = 1
    FLAGS = ("shirt_red", "offwhite", "leaf_green")

    def bead(self, at, i):
        _flag(self.d, at, self.FLAGS[(self.k * 5 + i) % 3], thick=0.06 + 0.004 * (i % 2))

    def drop(self, top, i):
        """A round paper fan: a cream disc with eight folds of the look's colour through it and a button."""
        foot = self.hang_cord(top, 0.4 + 0.35 * (i % 2), "spa_cream")
        r = 0.85
        face = ("shirt_red", "leaf_green", "pastel_butter")[i % 3]
        c = Vector((foot.x, foot.y, foot.z - r + 0.04))
        _disc(self.d, c, r, 0.14, "offwhite", segments=14)
        for j in range(4):
            a = math.radians(45 * j + 22.5)
            self.d.box((c.x, c.y, c.z), (2 * r * 0.9, 0.2 + 0.006 * j, 0.12), face, bevel=False,
                       rot=Matrix.Rotation(a, 3, "Y"))
        _disc(self.d, c, 0.2, 0.26, "pastel_butter" if face != "pastel_butter" else "shirt_red", segments=8)


class Diamonds(Look):
    cord = GOLD
    t = 0.07
    beads_per_swag = 1
    GEMS = (("pastel_lilac", "velvet_lilac"), ("pastel_sky", "eye_sky"), (GOLD_SHADE, GOLD))

    def bead(self, at, i):
        self.d.box((at.x, at.y, at.z - 0.1), (0.2, 0.2, 0.2), GOLD_SHADE, bevel=False,
                   rot=Matrix.Rotation(math.pi / 4, 3, "Y"))

    def _kite(self, c, w, up, down, sw, thick, turn=0.0):
        """A diamond outline facing the counter: a point `up` over `c`, one `down` under it, `w` wide. Two
        triangles, four WedgeParts."""
        rot = Matrix.Rotation(turn, 3, "Z") @ STAND
        # the upper triangle's base sits 0.02 into the lower one, cut to the outline there, so the two never share
        # a face in one plane
        lo = 0.02
        half = w / 2 * (1 - lo / down)
        self.d.fan((c.x, c.y, c.z), (0.0, up), [(-half, -lo), (half, -lo)], thick, sw, rot=rot)
        self.d.fan((c.x, c.y, c.z), (0.0, -down), [(w / 2, 0.0), (-w / 2, 0.0)], thick - 0.01, sw, rot=rot)

    def drop(self, top, i):
        """A big diamond, two outlines crossed so it reads from the side too, a lighter facet through the first; a
        gold bead on its cord."""
        light, dark = self.GEMS[i % len(self.GEMS)]
        foot = self.hang_cord(top, 0.55 + 0.4 * (i % 2))
        self.d.box((foot.x, foot.y, foot.z + 0.3), (0.22, 0.22, 0.22), GOLD_SHADE, bevel=False,
                   rot=Matrix.Rotation(math.pi / 4, 3, "Y"))
        w, up, down = 1.2, 0.75, 1.15
        c = Vector((foot.x, foot.y, foot.z - up + 0.04))
        self._kite(c, w, up, down, dark, 0.2)
        self._kite(c, w - 0.04, up - 0.02, down - 0.03, dark, 0.18, turn=math.pi / 2)
        self._kite(Vector((c.x, c.y, c.z + 0.08)), w * 0.5, up * 0.5, down * 0.5, light, 0.26)


class PawPrints(Look):
    cord = "spa_bubblegum"
    t = 0.08
    beads_per_swag = 1

    def bead(self, at, i):
        """A little pink and cream block under the cord, at every other joint."""
        if i % 2:
            self.d.box((at.x, at.y, at.z - 0.14), (0.24, 0.2, 0.24), "spa_bubblegum" if self.k % 2 else "offwhite",
                       bevel=False, rot=Matrix.Rotation(math.pi / 4, 3, "Y"))

    def drop(self, top, i):
        if i % 2 == 0:
            # a paw print round: a cream disc, a pink pad and four toes through it (both faces)
            foot = self.hang_cord(top, 0.4 + 0.35 * (i % 4 == 2))
            r = 0.85
            c = Vector((foot.x, foot.y, foot.z - r + 0.04))
            _disc(self.d, c, r, 0.16, "spa_cream", segments=14)
            self.d.cyl((c.x, c.y, c.z - 0.18), 0.3, 0.22, "spa_bubblegum", segments=10, bevel=False, rot=FACE,
                       scale=(1.15, 1.0, 1.0))
            for j in range(4):
                a = math.radians(-60 + 40 * j)
                _disc(self.d, Vector((c.x + 0.42 * math.sin(a), c.y, c.z + 0.12 + 0.42 * math.cos(a)
                                      - 0.12 * (j in (0, 3)))), 0.12, 0.24 + 0.006 * j, "spa_bubblegum",
                      segments=8)
        else:
            # a little fish hung by its middle, facing along the beam: a sky body, a tail of two triangles, an eye
            foot = self.hang_cord(top, 0.6)
            c = Vector((foot.x, foot.y, foot.z - 0.3))
            self.d.box((c.x, c.y, c.z), (1.0, 0.18, 0.62), "pastel_sky", bevel=False)
            self.d.box((c.x + 0.5, c.y, c.z), (0.44, 0.16, 0.44), "pastel_sky", bevel=False,
                       rot=Matrix.Rotation(math.pi / 4, 3, "Y"))
            self.d.fan((c.x - 0.5, c.y, c.z), (0.08, 0.0), [(-0.5, 0.36), (-0.5, -0.36)], 0.14, "eye_sky",
                       rot=STAND)
            self.d.box((c.x + 0.34, c.y, c.z + 0.08), (0.12, 0.22, 0.12), "fur_black", bevel=False)


# -- the six of issue 5199 (switch moreWalls) ----------------------------------------------------------------------


class Hearts(Look):
    cord = "spa_bubblegum"
    t = 0.08
    beads_per_swag = 1

    def bead(self, at, i):
        _flag(self.d, at, ("rarity_mythic", "offwhite", "bow_pink")[(self.k * 5 + i) % 3], thick=0.06 + 0.004 * (i % 2))

    def drop(self, top, i):
        """A heart: a block on its point and a round on each upper side, each a little thicker so no faces meet."""
        foot = self.hang_cord(top, 0.55 + 0.4 * (i % 2))
        s = 0.92
        sw = "rarity_mythic" if i % 2 == 0 else "bow_pink"
        c = Vector((foot.x, foot.y, foot.z - s * 0.62))            # the cord ends in the dip between the rounds
        self.d.box((c.x, c.y, c.z), (s, 0.24, s), sw, bevel=False, rot=Matrix.Rotation(math.pi / 4, 3, "Y"))
        for j, side in enumerate((1, -1)):
            k = s * 0.354
            _disc(self.d, Vector((c.x + side * k, c.y, c.z + k)), s / 2, 0.26 + 0.02 * j, sw, segments=14)


class Clouds(Look):
    cord = "offwhite"
    t = 0.07
    beads_per_swag = 1

    def bead(self, at, i):
        if i % 2:
            _disc(self.d, Vector((at.x, at.y, at.z - 0.2)), 0.2, 0.12, "water" if self.k % 2 else "spa_sky", segments=10)

    def drop(self, top, i):
        if i % 2 == 0:
            # a white cloud: a flat foot and three rounds
            foot = self.hang_cord(top, 0.4 + 0.35 * (i % 4 == 2))
            c = Vector((foot.x, foot.y, foot.z - 0.95))
            self.d.box((c.x, c.y, c.z - 0.02), (1.5, 0.3, 0.62), "foam", bevel=False)
            _disc(self.d, Vector((c.x - 0.75, c.y, c.z)), 0.34, 0.34, "foam", segments=12)
            _disc(self.d, Vector((c.x + 0.75, c.y, c.z + 0.05)), 0.4, 0.34, "foam", segments=12)
            _disc(self.d, Vector((c.x + 0.04, c.y, c.z + 0.34)), 0.6, 0.4, "foam", segments=14)
        else:
            # a little sun: a round with eight rays through it
            foot = self.hang_cord(top, 0.6)
            r = 0.5
            c = Vector((foot.x, foot.y, foot.z - r - 0.16))
            for j in range(4):
                self.d.box((c.x, c.y, c.z), (2 * r + 0.44, 0.1 + 0.008 * j, 0.16), "paw_neighbourhood", bevel=False,
                           rot=Matrix.Rotation(math.radians(45 * j), 3, "Y"))
            _disc(self.d, c, r, 0.24, GOLD, segments=14)


class Daisies(Look):
    cord = "leaf_green"
    t = 0.1
    beads_per_swag = 1

    def cord_piece(self, i):
        return "leaf_green" if i % 2 == 0 else "leaf_dark"

    def bead(self, at, i):
        """A leaf on the vine, left and right in turn."""
        way = 1 if i % 2 else -1
        self.d.box((at.x + way * 0.12, at.y, at.z - 0.12), (0.44, 0.07 + 0.006 * (i % 2), 0.2), "leaf_green", bevel=False,
                   rot=Matrix.Rotation(way * math.radians(38), 3, "Y"))

    def drop(self, top, i):
        """A daisy facing the counter: five white petals and an orange middle through them."""
        foot = self.hang_cord(top, 0.4 + 0.4 * (i % 2))
        out, r = 0.52, 0.31
        c = Vector((foot.x, foot.y, foot.z - out - r + 0.04))
        for j in range(5):
            a = math.radians(72 * j)
            _disc(self.d, Vector((c.x + out * math.sin(a), c.y, c.z + out * math.cos(a))), r, 0.14 + 0.012 * j, "milk",
                  segments=8)
        _disc(self.d, c, 0.3, 0.3, "paw_neighbourhood", segments=12)


class Checkers(Look):
    cord = "aurora_violet"
    t = 0.08
    beads_per_swag = 1

    def bead(self, at, i):
        _flag(self.d, at, "velvet_lilac" if (self.k + i) % 2 else "offwhite", thick=0.06 + 0.004 * (i % 2))

    def drop(self, top, i):
        """A checkered block: eight cubes, purple and white in turn on every side."""
        foot = self.hang_cord(top, 0.5 + 0.4 * (i % 2))
        s = 0.56
        c = Vector((foot.x, foot.y, foot.z - s + 0.03))
        for x in (0, 1):
            for y in (0, 1):
                for z in (0, 1):
                    self.d.box((c.x + (x - 0.5) * s, c.y + (y - 0.5) * s, c.z + (z - 0.5) * s), (s, s, s),
                               "velvet_lilac" if (x + y + z) % 2 else "offwhite", bevel=False)


class Fish(Look):
    cord = "sign_teal"
    t = 0.08
    beads_per_swag = 1
    COATS = (("paw_neighbourhood", "eye_copper"), (GOLD, "paw_neighbourhood"), ("neon_pink", "rarity_mythic"))

    def bead(self, at, i):
        if i % 2:                                   # a bubble at every other joint
            r = 0.2 if self.k % 2 else 0.15
            _disc(self.d, Vector((at.x, at.y, at.z - r + 0.02)), r, 0.12, "bubble", segments=10)

    def drop(self, top, i):
        """A fish hung by its back: a round body, a tail of two triangles, a white stripe and an eye through it."""
        body, fin = self.COATS[i % len(self.COATS)]
        foot = self.hang_cord(top, 0.45 + 0.4 * (i % 2))
        r = 0.56
        way = 1 if i % 2 else -1
        c = Vector((foot.x, foot.y, foot.z - r + 0.04))
        _disc(self.d, c, r, 0.26, body, segments=14)
        chain = [(-way * 0.62, 0.46), (-way * 0.62, -0.46)]
        self.d.fan((c.x - way * (r - 0.12), c.y, c.z), (0.0, 0.0), chain if way > 0 else chain[::-1], 0.18, fin, rot=STAND)
        self.d.box((c.x - way * 0.06, c.y, c.z), (0.18, 0.29, 0.94), "offwhite", bevel=False)
        self.d.box((c.x + way * 0.28, c.y, c.z + 0.12), (0.13, 0.32, 0.13), "pants_navy", bevel=False)


class RainbowStripes(Look):
    cord = "offwhite"
    t = 0.08
    beads_per_swag = 1
    BOW = ("neon_pink", "paw_neighbourhood", GOLD, "leaf_green", "water", "aurora_violet")

    def bead(self, at, i):
        _flag(self.d, at, self.BOW[(self.k * 4 + (i if i < STEPS // 2 else i - 1) - 1) % 6], thick=0.06 + 0.004 * (i % 2))

    def drop(self, top, i):
        """A paper lantern of five rainbow bands, white cap and foot."""
        foot = self.hang_cord(top, 0.4 + 0.35 * (i % 2))
        z = foot.z + 0.03
        self.d.box((foot.x, foot.y, z - 0.08), (0.42, 0.42, 0.16), "offwhite", bevel=False)
        z -= 0.16
        for j, rr in enumerate((0.46, 0.6, 0.66, 0.6, 0.46)):
            self.d.cyl((foot.x, foot.y, z - 0.13), rr, 0.28, self.BOW[(i + j) % 6], segments=12, bevel=False)
            z -= 0.26
        self.d.box((foot.x, foot.y, z - 0.06), (0.36, 0.36, 0.16), "offwhite", bevel=False)


LOOKS = {
    "Wreath": Wreath,
    "LitTree": LitTree,
    "GingerbreadCounter": GingerbreadCounter,
    "BubbleWallpaper": BubbleWallpaper,
    "CandyStripes": CandyStripes,
    "PicnicPlaid": PicnicPlaid,
    "Diamonds": Diamonds,
    "PawPrints": PawPrints,
    "Hearts": Hearts,
    "Clouds": Clouds,
    "Daisies": Daisies,
    "Checkers": Checkers,
    "Fish": Fish,
    "RainbowStripes": RainbowStripes,
}


def build(look, mat):
    with plot.inside_layout():
        return LOOKS[look]().build(PREFIX + look + SUFFIX, mat, _lamps())


def rbx_extras(look):
    def make():
        extra = {"attributes": {"Theme": True, "ThemeId": look, "Overhead": True, "Plots": "Inside"}}
        rbx_export.SWATCH_LOOKS[PREFIX + look + SUFFIX] = palette.LIT_GOLD_ROOM
        if LOOKS[look].lit:
            extra["model_attributes"] = {"_Glow": {"Twinkle": True}}
        return extra
    return make


ASSETS = {PREFIX + n + SUFFIX: (lambda mat, n=n: build(n, mat), BUDGET) for n in LOOKS}
EXTRAS = {PREFIX + n + SUFFIX: rbx_extras(n) for n in LOOKS}
for _n in LOOKS:
    gates.SUPPORTS[PREFIX + _n + SUFFIX] = plot.build_plot_inside     # every cord end is tucked into a beam
