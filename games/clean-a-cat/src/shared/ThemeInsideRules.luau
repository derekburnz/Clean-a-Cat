--!strict
-- ThemeInsideRules (switch insideLooks, issue 2816; from the video reshoot, 2026-12-10: the Christmas looks showed
-- almost nothing from the counter, and a wall look changed only the front wall's decor inside). What a worn spa look
-- adds inside the room, so it reads from the counter as clearly as outsideLooks makes it read from the street:
--   * a wall look (Mint, Peach, Lilac, Disco, Royal) colours every inside wall: thin skins on the shell walls' inner
--     faces (INSIDE), under the wainscot, crown band and wall art, which all stand proud of them;
--   * the Bubble wallpaper (issue 2833, Derek 2026-12-10: "make the wall paper cosmetics actually work"; its build's
--     own paper covered only part of the side and back walls) papers every inside wall in its blue, front wall too,
--     with its bubbles spread evenly over all four (`bubbles`); the build's own paper is hidden while it shows;
--   * Wreath: the look's own wreath, bigger, on the back and side walls where nothing hangs (`wreathSpots`);
--   * String lights: strings of the look's bulbs round the back and side walls under the crown band (`lights`);
--   * Snowy roof: icicles under the crown band (`icicles`) and snowflakes hanging from the ceiling (`snowflakes`).
-- Pure, Vector3 only: every box and piece is in the plot's pivot frame, the front of the plot is -Z. A piece is a
-- block with its middle, size and two axes (CFrame.fromMatrix(at, right, up)). Server (server/Util/SpaInside.luau,
-- called by PassWearService), so what a plot shows is the server's.
local RoofLookRules = require(script.Parent:WaitForChild("RoofLookRules"))
local ThemeOutsideRules = require(script.Parent:WaitForChild("ThemeOutsideRules"))

local ThemeInsideRules = {}

ThemeInsideRules.FLAG = "insideLooks"
ThemeInsideRules.MODEL = "PassThemeInside" -- the pieces' model, inside the theme model so they come and go with it
ThemeInsideRules.SKIN = 0.04 -- a skin's thickness: as thin as the Bubble wallpaper's inside paper
ThemeInsideRules.NEAR = ThemeOutsideRules.NEAR -- a wall whose outer face is this close to the shell is a shell wall

export type Box = ThemeOutsideRules.Box
export type Piece = {
	name: string,
	at: Vector3,
	size: Vector3,
	right: Vector3,
	up: Vector3,
	color: Color3,
	neon: boolean,
	round: boolean?, -- a disk: a Cylinder whose axis is `right`
}
-- One shell wall piece seen from the room: its side, the unit normal into the room, and its inner skin box.
export type Inner = { side: string, normal: Vector3, skin: Box }
export type Spot = { at: Vector3, normal: Vector3 }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- The inside wall colour of each wall look: the look's own `front` colour (ThemeOutsideRules.PALETTES), the soft
-- `sides` tint for the two dark looks so the room stays light enough to see the cats.
local P = ThemeOutsideRules.PALETTES
ThemeInsideRules.INSIDE = table.freeze({
	Mint = P.Mint.front,
	Peach = P.Peach.front,
	Lilac = P.Lilac.front,
	Disco = P.Disco.sides,
	Royal = P.Royal.sides,
	Moonbeam = P.Moonbeam.front, -- CatPass season 2 (issue 4769)
	Rainbow = P.Rainbow.front,
	StarryNight = P.StarryNight.front,
	BubbleWallpaper = P.BubbleWallpaper.front, -- (issue 2833) the paper's own blue
	-- (patternLooks, issue 2997) the pattern looks' pale papers, under their patterns (WallPatternRules)
	CandyStripes = rgb(255, 238, 243),
	PicnicPlaid = rgb(236, 248, 241),
	Diamonds = rgb(240, 233, 252),
	PawPrints = rgb(255, 243, 226),
	-- (moreWalls, issue 5199) bolder papers, so the room clearly changes
	Hearts = rgb(255, 224, 232),
	Clouds = rgb(134, 200, 246),
	Daisies = rgb(255, 206, 110),
	Checkers = rgb(255, 249, 242),
	Fish = rgb(98, 206, 200),
	RainbowStripes = rgb(255, 249, 242),
}) :: { [string]: Color3 }

-- (issue 2824, Derek 2026-12-10: "the bottoms and some other places seem to not change with the rest of wall
-- color") Plot models flat on the inner walls that take a wall look too: a panel (the wainscot, a pilaster, a corner
-- post) the inside colour, a strip (skirting, chair rail, crown band, the posts between wainscot panels:
-- ThemeOutsideRules.isStrip) the look's trim colour (its outside accent).
ThemeInsideRules.PAINTED = table.freeze({ "_Bands", "_Shell_Decor", "_Facade_Decor" }) :: { string }
ThemeInsideRules.FLAT = 0.75 -- a piece standing this far or less out from an inner wall is on it
ThemeInsideRules.TRIM = table.freeze({
	-- the plot's own cream where the look's accent is a cream, so a rail meeting a door casing stays one colour
	Mint = rgb(255, 249, 242),
	Peach = rgb(255, 249, 242),
	Lilac = P.Lilac.accent,
	Disco = P.Disco.accent,
	-- (issue 4862) cream, not its gold accent: plain gold in this room reads olive by day and brown at night
	Royal = rgb(255, 249, 242),
	Moonbeam = rgb(255, 249, 242),
	Rainbow = rgb(255, 249, 242),
	StarryNight = rgb(255, 249, 242),
	BubbleWallpaper = rgb(255, 249, 242),
	-- (patternLooks) the plot's cream, so the rails stay one colour with the door casings
	CandyStripes = rgb(255, 249, 242),
	PicnicPlaid = rgb(255, 249, 242),
	Diamonds = rgb(255, 249, 242),
	PawPrints = rgb(255, 249, 242),
	Hearts = rgb(255, 249, 242),
	Clouds = rgb(255, 249, 242),
	Daisies = rgb(255, 249, 242),
	Checkers = rgb(255, 249, 242),
	Fish = rgb(255, 249, 242),
	RainbowStripes = rgb(255, 249, 242),
}) :: { [string]: Color3 }

-- What each Christmas look adds inside (and the Bubble wallpaper and the pattern looks).
ThemeInsideRules.DECOR = table.freeze({
	Wreath = "wreath",
	StringLights = "lights",
	SnowyRoof = "snow",
	BubbleWallpaper = "bubbles", -- (issue 2833)
	-- (patternLooks, issue 2997) WallPatternRules.pieces
	CandyStripes = "pattern",
	PicnicPlaid = "pattern",
	Diamonds = "pattern",
	PawPrints = "pattern",
	Hearts = "pattern",
	Clouds = "pattern",
	Daisies = "pattern",
	Checkers = "pattern",
	Fish = "pattern",
	RainbowStripes = "pattern",
}) :: { [string]: string }

ThemeInsideRules.RUN_SIDES = table.freeze({ "back", "left", "right" }) -- the walls seen from the counter
ThemeInsideRules.CORNER = 1.2 -- a run starts and ends this far from a corner (not LIGHT_OFF: two runs' ends apart)

-- String lights, as the look's outside string (CleanACat_Theme_StringLights): grey wire, five bulb colours.
ThemeInsideRules.WIRE = rgb(74, 79, 88)
ThemeInsideRules.BULBS = table.freeze({
	rgb(217, 72, 59),
	rgb(251, 228, 154),
	rgb(46, 158, 107),
	rgb(94, 190, 255),
	rgb(255, 107, 129),
}) :: { Color3 }
ThemeInsideRules.LIGHT_DROP = 0.85 -- the string's high points this far under the wall top (under the crown band)
ThemeInsideRules.LIGHT_SAG = 0.8 -- how far each loop hangs
ThemeInsideRules.LIGHT_OFF = 0.6 -- the wire's distance from the wall (in front of bunting and pilasters)
ThemeInsideRules.LIGHT_SPAN = 8 -- about this long a loop
ThemeInsideRules.LIGHT_STEPS = 6 -- wire pieces per loop; a bulb hangs at every joint
ThemeInsideRules.WIRE_THICK = 0.08
ThemeInsideRules.CLIP_SLIDES = table.freeze({ 0, 0.2, -0.2, 0.4, -0.4 }) :: { number } -- tried in turn
ThemeInsideRules.BULB = Vector3.new(0.42, 0.52, 0.42) -- bigger than outside: seen from across the room

-- Snowy roof: the outside snow's white and an ice blue.
ThemeInsideRules.SNOW = rgb(238, 244, 246)
ThemeInsideRules.ICE = rgb(150, 205, 240) -- deep enough to read on cream walls
ThemeInsideRules.FROST = rgb(190, 226, 250)
ThemeInsideRules.ICICLE_DROP = 0.72 -- an icicle's top this far under the wall top (into the crown band's foot)
ThemeInsideRules.ICICLE_STEP = 2.4
ThemeInsideRules.ICICLES = table.freeze({ 1.0, 1.6, 1.3, 1.9, 1.15 }) :: { number } -- lengths, in turn
ThemeInsideRules.FLAKE_DROP = 3.2 -- a snowflake's middle this far under the wall top, every other one 0.6 lower
ThemeInsideRules.FLAKE_ARM = 3
-- Where snowflakes may hang, as parts of the room across and back (the front is the counter's): tried in this order,
-- kept where nothing (a lamp) is in the way and at least FLAKE_GAP from one already kept, up to FLAKE_MAX.
ThemeInsideRules.FLAKE_ACROSS = table.freeze({ 0.5, 0.2, 0.8, 0.35, 0.65 }) :: { number }
ThemeInsideRules.FLAKE_BACK = table.freeze({ 0.9, 0.8, 0.7, 0.6, 0.5, 0.45 }) :: { number }
ThemeInsideRules.FLAKE_GAP = 9
ThemeInsideRules.FLAKE_MAX = 7

-- (issue 2833) Bubble wallpaper: the build's bubbles (CleanACat_Build_BubbleWallpaper), a little bigger to read
-- across the room, on an even staggered grid over every inside wall: BUBBLE_STEP apart along a wall, rows
-- BUBBLE_ROW apart from BUBBLE_FOOT over the walls' foot to BUBBLE_TOP under their top, every other row half a step
-- along. A bubble is kept only where it sits whole on a wall (not over a door or window) and clear of the wainscot,
-- shelves and wall art, and clear of the bubbles kept before it. Sizes, colours and a small nudge go round their lists in turn, so no two walls look cut
-- from one stamp and every plot shows the same pattern.
ThemeInsideRules.BUBBLE_STEP = 2.6
ThemeInsideRules.BUBBLE_ROW = 2.1
ThemeInsideRules.BUBBLE_FOOT = 1.6
ThemeInsideRules.BUBBLE_TOP = 1.4
ThemeInsideRules.BUBBLE_EDGE = 1.2 -- no bubble closer than this to a corner
ThemeInsideRules.BUBBLE_SIZES = table.freeze({ 1.8, 1.3, 0.9, 1.55, 1.1 }) :: { number }
ThemeInsideRules.BUBBLE_COLOURS = table.freeze({
	rgb(255, 179, 199),
	rgb(168, 216, 240),
	rgb(255, 249, 242),
	rgb(201, 184, 232),
	rgb(168, 230, 207),
	rgb(148, 196, 232),
}) :: { Color3 }
ThemeInsideRules.BUBBLE_NUDGE =
	table.freeze({ 0, 0.45, -0.35, 0.25, -0.5, 0.15, 0.4 }) :: { number }
ThemeInsideRules.BUBBLE_GAP = 0.15 -- at least this much paper between two bubbles
ThemeInsideRules.BUBBLE_THICK = 0.03 -- a bubble's depth, sunk 0.005 into the paper so it never floats
ThemeInsideRules.SHINE = rgb(255, 255, 255)
ThemeInsideRules.SHINE_FROM = 1.2 -- bubbles this big or bigger get a white shine, a quarter their size, up and left

-- Wreath: the look's own wreath, scaled up, its middle WREATH_UP over the walls' foot.
ThemeInsideRules.WREATH_SCALE = 2
ThemeInsideRules.WREATH_UP = 7.2
ThemeInsideRules.WREATH_HALF = Vector3.new(2, 2.3, 0) -- room it needs each way along the wall and up (scaled size)
ThemeInsideRules.WREATH_DEPTH = 1.4 -- and out from the wall
ThemeInsideRules.WREATH_STEP = 0.5
ThemeInsideRules.WREATH_GAP = 16 -- two wreaths on one wall at least this far apart
ThemeInsideRules.WREATH_PER_WALL = 2

-- (ceilingLooks, issue 3032; Derek 2026-12-13: "make the cosmetic wallpaper colors also change the white roof color
-- from inside not just walls ... with the themed roof accessory colors changing also") A worn wall look paints the
-- room's ceiling (the plot's `_Ceiling_Decor` slab) a soft shade of its walls and the ceiling beams with their wall
-- brackets (CEILING_PARTS pieces whose tops reach the ceiling: `isBeam`) in its trim colour. Hand picked per look so
-- the room stays light enough to see the cats; Disco keeps its night look with a navy ceiling and pink beams. No beam
-- or trim is a plain gold (issue 4862): it reads olive by day and brown at night. Royal's beams are its berry, the
-- colour of its rail, and Diamonds' a lilac.
ThemeInsideRules.CEILING_FLAG = "ceilingLooks"
ThemeInsideRules.CEILING_SLAB = "_Ceiling_Decor" -- plot models that are the ceiling itself
ThemeInsideRules.CEILING_PARTS = "_Decor" -- plot models whose pieces under the ceiling are beams and brackets
ThemeInsideRules.BEAM_NEAR = 0.5 -- a piece whose top is this close under the room's top reaches the ceiling
ThemeInsideRules.BEAM_MIN = 0.3 -- and at least this thick both ways across (not a lamp's hanging rod)
export type Ceiling = { ceiling: Color3, beam: Color3 }
ThemeInsideRules.CEILINGS = table.freeze({
	Mint = table.freeze({ ceiling = rgb(222, 245, 236), beam = rgb(118, 196, 168) }),
	Peach = table.freeze({ ceiling = rgb(252, 230, 210), beam = rgb(222, 150, 112) }),
	Lilac = table.freeze({ ceiling = rgb(232, 224, 246), beam = rgb(148, 121, 190) }),
	Disco = table.freeze({ ceiling = rgb(31, 42, 68), beam = rgb(255, 107, 129) }),
	Royal = table.freeze({ ceiling = rgb(238, 212, 220), beam = rgb(142, 42, 74) }),
	BubbleWallpaper = table.freeze({ ceiling = rgb(222, 240, 250), beam = rgb(255, 179, 199) }),
	CandyStripes = table.freeze({ ceiling = rgb(255, 228, 236), beam = rgb(255, 150, 180) }),
	PicnicPlaid = table.freeze({ ceiling = rgb(224, 243, 233), beam = rgb(96, 186, 150) }),
	Diamonds = table.freeze({ ceiling = rgb(236, 230, 250), beam = rgb(148, 121, 190) }),
	PawPrints = table.freeze({ ceiling = rgb(252, 236, 216), beam = rgb(232, 118, 152) }),
	Hearts = table.freeze({ ceiling = rgb(255, 236, 241), beam = rgb(232, 72, 108) }),
	Clouds = table.freeze({ ceiling = rgb(222, 240, 253), beam = rgb(255, 249, 242) }),
	Daisies = table.freeze({ ceiling = rgb(255, 244, 214), beam = rgb(120, 190, 120) }),
	Checkers = table.freeze({ ceiling = rgb(236, 228, 250), beam = rgb(150, 112, 214) }),
	Fish = table.freeze({ ceiling = rgb(214, 244, 242), beam = rgb(255, 138, 92) }),
	RainbowStripes = table.freeze({ ceiling = rgb(222, 241, 252), beam = rgb(94, 176, 240) }),
	Moonbeam = table.freeze({ ceiling = rgb(255, 245, 210), beam = rgb(143, 211, 254) }),
	Rainbow = table.freeze({ ceiling = rgb(222, 241, 252), beam = rgb(255, 150, 180) }),
	StarryNight = table.freeze({ ceiling = rgb(220, 215, 245), beam = rgb(142, 124, 240) }),
}) :: { [string]: Ceiling }

-- (ceilingLooks) The ceiling colours of the worn look `item`, or nil (no wall look, or nothing worn).
function ThemeInsideRules.ceiling(item: string?): Ceiling?
	if type(item) ~= "string" then
		return nil
	end
	local found: Ceiling? = ThemeInsideRules.CEILINGS[item]
	return found
end

-- (ceilingLooks) Is the piece `box` (plot frame) a ceiling beam or bracket of `room`: its top reaches the ceiling,
-- it is no thin rod, and it is inside the room's walls?
function ThemeInsideRules.isBeam(box: Box, room: Box): boolean
	local size = box.max - box.min
	return box.max.Y >= room.max.Y - ThemeInsideRules.BEAM_NEAR
		and math.min(size.X, size.Z) >= ThemeInsideRules.BEAM_MIN
		and box.min.X >= room.min.X - 0.6
		and box.max.X <= room.max.X + 0.6
		and box.min.Z >= room.min.Z - 0.6
		and box.max.Z <= room.max.Z + 0.6
end

-- (overheadLooks, issue 3073; Derek 2026-12-13: "make sure it's not just a wallpaper changing and also has some
-- sort of like overhead decoration changing with those shots. Make them if they're not in the game and they need to
-- be.") The looks that hung nothing from the ceiling each hang their own overhead model (Model's overheads.py):
-- garlands, bunting or ribbons swagged along the wash floor's ceiling beams with baubles, stars, lanterns, fans,
-- diamonds or paws hanging from them. Built in the walk-in plot's frame and placed at the plot's pivot. The CatPass
-- and pack looks already hang bunting, lanterns and a centrepiece, String lights and Snowy roof their lights and
-- snowflakes, the advent star its star, so they have none here.
ThemeInsideRules.OVERHEAD_FLAG = "overheadLooks"
ThemeInsideRules.OVERHEADS = table.freeze({
	Wreath = "CleanACat_Theme_WreathOverhead",
	LitTree = "CleanACat_Theme_LitTreeOverhead",
	GingerbreadCounter = "CleanACat_Theme_GingerbreadCounterOverhead",
	BubbleWallpaper = "CleanACat_Theme_BubbleWallpaperOverhead",
	CandyStripes = "CleanACat_Theme_CandyStripesOverhead",
	PicnicPlaid = "CleanACat_Theme_PicnicPlaidOverhead",
	Diamonds = "CleanACat_Theme_DiamondsOverhead",
	PawPrints = "CleanACat_Theme_PawPrintsOverhead",
	-- (moreWalls, issue 5199)
	Hearts = "CleanACat_Theme_HeartsOverhead",
	Clouds = "CleanACat_Theme_CloudsOverhead",
	Daisies = "CleanACat_Theme_DaisiesOverhead",
	Checkers = "CleanACat_Theme_CheckersOverhead",
	Fish = "CleanACat_Theme_FishOverhead",
	RainbowStripes = "CleanACat_Theme_RainbowStripesOverhead",
}) :: { [string]: string }

-- (overheadLooks) The Assets model the worn look `item` hangs overhead, or nil. `split` is the switch roofSplit
-- (issue 3924): only the look's roof look (RoofLookRules) hangs it then, not the look itself.
function ThemeInsideRules.overhead(item: string?, split: boolean?): string?
	if type(item) ~= "string" then
		return nil
	end
	local base: string = item
	if split then
		local roof = RoofLookRules.get(item)
		if roof == nil then
			return nil
		end
		base = roof.base
	end
	local found: string? = ThemeInsideRules.OVERHEADS[base]
	return found
end

-- The inside colour of the worn look `item`, or nil.
function ThemeInsideRules.wallColor(item: string?): Color3?
	if type(item) ~= "string" then
		return nil
	end
	local found: Color3? = ThemeInsideRules.INSIDE[item]
	return found
end

-- What the worn look `item` hangs inside ("wreath", "lights", "snow"), or nil.
function ThemeInsideRules.decor(item: string?): string?
	if type(item) ~= "string" then
		return nil
	end
	local found: string? = ThemeInsideRules.DECOR[item]
	return found
end

-- The wall part `box` seen from the room inside `shell`, or nil when it is not a shell wall. Same test as the
-- outside skins (ThemeOutsideRules.skin): thin along one ground axis, its outer face near the shell's.
function ThemeInsideRules.inner(box: Box, shell: Box): Inner?
	local size = box.max - box.min
	local skin = ThemeInsideRules.SKIN
	local near = ThemeInsideRules.NEAR
	local low = box.min
	local high = box.max
	if size.X <= size.Z then
		if size.X > 2 then
			return nil
		end
		local toHigh = shell.max.X - high.X
		local toLow = low.X - shell.min.X
		if toHigh <= toLow and toHigh <= near then
			return {
				side = "right",
				normal = Vector3.new(-1, 0, 0),
				skin = {
					min = Vector3.new(low.X - skin, low.Y, low.Z),
					max = Vector3.new(low.X, high.Y, high.Z),
				},
			}
		elseif toLow < toHigh and toLow <= near then
			return {
				side = "left",
				normal = Vector3.new(1, 0, 0),
				skin = {
					min = Vector3.new(high.X, low.Y, low.Z),
					max = Vector3.new(high.X + skin, high.Y, high.Z),
				},
			}
		end
		return nil
	end
	if size.Z > 2 then
		return nil
	end
	local toHigh = shell.max.Z - high.Z
	local toLow = low.Z - shell.min.Z
	if toLow <= toHigh and toLow <= near then
		return {
			side = "front",
			normal = Vector3.new(0, 0, 1),
			skin = {
				min = Vector3.new(low.X, low.Y, high.Z),
				max = Vector3.new(high.X, high.Y, high.Z + skin),
			},
		}
	elseif toHigh < toLow and toHigh <= near then
		return {
			side = "back",
			normal = Vector3.new(0, 0, -1),
			skin = {
				min = Vector3.new(low.X, low.Y, low.Z - skin),
				max = Vector3.new(high.X, high.Y, low.Z),
			},
		}
	end
	return nil
end

-- The inside wall skins of `inners`, each cut to `room` along its wall, so a side wall's skin stops at the back and
-- front walls' room faces instead of running on into them.
function ThemeInsideRules.skins(inners: { Inner }, room: Box): { Box }
	local out: { Box } = {}
	for _, inner in inners do
		local s = inner.skin
		local low = s.min
		local high = s.max
		if inner.side == "left" or inner.side == "right" then
			low = Vector3.new(low.X, low.Y, math.max(low.Z, room.min.Z))
			high = Vector3.new(high.X, high.Y, math.min(high.Z, room.max.Z))
		else
			low = Vector3.new(math.max(low.X, room.min.X), low.Y, low.Z)
			high = Vector3.new(math.min(high.X, room.max.X), high.Y, high.Z)
		end
		if high.X > low.X and high.Z > low.Z then
			table.insert(out, { min = low, max = high })
		end
	end
	return out
end

-- The room inside the shell walls `inners`: from each side's inner face, the walls' foot to their top. Nil unless
-- all four sides have a wall.
function ThemeInsideRules.room(inners: { Inner }): Box?
	local face: { [string]: number } = {}
	local low = math.huge
	local high = -math.huge
	for _, inner in inners do
		local s = inner.skin
		-- the inner face is the skin's side against the wall
		local at = if inner.side == "right"
			then s.max.X
			elseif inner.side == "left" then s.min.X
			elseif inner.side == "front" then s.min.Z
			else s.max.Z
		local was = face[inner.side]
		if was == nil then
			face[inner.side] = at
		elseif inner.side == "right" or inner.side == "back" then
			face[inner.side] = math.min(was, at)
		else
			face[inner.side] = math.max(was, at)
		end
		low = math.min(low, s.min.Y)
		high = math.max(high, s.max.Y)
	end
	local left, right, front, back = face.left, face.right, face.front, face.back
	if
		left == nil
		or right == nil
		or front == nil
		or back == nil
		or left >= right
		or front >= back
	then
		return nil
	end
	return { min = Vector3.new(left, low, front), max = Vector3.new(right, high, back) }
end

-- (issue 2824) The colour the inside piece `box` takes under the wall look `item`, or nil: nil for a look with no
-- inside colour or a piece that is not flat on an inner wall of `room` (one reaching from the wall face, or a little
-- into the wall, no more than FLAT out into the room).
function ThemeInsideRules.paint(box: Box, room: Box, item: string?): Color3?
	local wall = ThemeInsideRules.wallColor(item)
	if wall == nil then
		return nil
	end
	local trim: Color3? = ThemeInsideRules.TRIM[item :: string]
	return ThemeInsideRules.paintWith(box, room, wall, trim)
end

-- (issue 2833) `paint` with the colours given: `wall` for a panel flat on an inner wall of `room`, `trim` for a strip
-- (nil leaves a strip as it is), nil for a piece that is not flat on an inner wall. The solid walls (SolidWallRules)
-- paint with their own two colours.
function ThemeInsideRules.paintWith(box: Box, room: Box, wall: Color3, trim: Color3?): Color3?
	local flat = ThemeInsideRules.FLAT
	local function on(inside: number, face: number, outward: number): boolean
		-- `inside` is the piece's room-side extent, `face` the inner face, `outward` its wall-side extent
		return math.abs(outward - face) <= 0.15 and math.abs(face - inside) <= flat
	end
	local onSide = on(box.min.X, room.max.X, box.max.X) or on(box.max.X, room.min.X, box.min.X)
	local onWall = onSide
		or on(box.min.Z, room.max.Z, box.max.Z)
		or on(box.max.Z, room.min.Z, box.min.Z)
	local within = box.min.X >= room.min.X - 0.5
		and box.max.X <= room.max.X + 0.5
		and box.min.Z >= room.min.Z - 0.5
		and box.max.Z <= room.max.Z + 0.5
	if not onWall or not within then
		return nil
	end
	local along = if onSide then box.max.Z - box.min.Z else box.max.X - box.min.X
	if ThemeOutsideRules.isStrip(box.max.Y - box.min.Y, along) then
		return trim
	end
	return wall
end

local function overlaps(a: Box, b: Box): boolean
	return a.min.X < b.max.X
		and b.min.X < a.max.X
		and a.min.Y < b.max.Y
		and b.min.Y < a.max.Y
		and a.min.Z < b.max.Z
		and b.min.Z < a.max.Z
end

local function blocked(box: Box, blockers: { Box }): boolean
	for _, other in blockers do
		if overlaps(box, other) then
			return true
		end
	end
	return false
end

-- The box with corners `a` and `b`, in any order.
local function span(a: Vector3, b: Vector3): Box
	return {
		min = Vector3.new(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)),
		max = Vector3.new(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)),
	}
end

-- A run along the inner face of `side` of `room`: its start and end on the face at height 0 (callers add the
-- height), the unit along it, the unit normal into the room.
type Run = { from: Vector3, to: Vector3, along: Vector3, normal: Vector3 }

local function run(room: Box, side: string): Run
	local c = ThemeInsideRules.CORNER
	local y = 0
	if side == "back" then
		return {
			from = Vector3.new(room.min.X + c, y, room.max.Z),
			to = Vector3.new(room.max.X - c, y, room.max.Z),
			along = Vector3.new(1, 0, 0),
			normal = Vector3.new(0, 0, -1),
		}
	elseif side == "left" then
		return {
			from = Vector3.new(room.min.X, y, room.min.Z + c),
			to = Vector3.new(room.min.X, y, room.max.Z - c),
			along = Vector3.new(0, 0, 1),
			normal = Vector3.new(1, 0, 0),
		}
	end
	return {
		from = Vector3.new(room.max.X, y, room.min.Z + c),
		to = Vector3.new(room.max.X, y, room.max.Z - c),
		along = Vector3.new(0, 0, 1),
		normal = Vector3.new(-1, 0, 0),
	}
end

local function piece(
	name: string,
	at: Vector3,
	size: Vector3,
	right: Vector3,
	up: Vector3,
	color: Color3
): Piece
	return { name = name, at = at, size = size, right = right, up = up, color = color, neon = false }
end

-- The string lights round `room`, leaving out each loop whose room in front of the wall `blockers` take (a shelf).
function ThemeInsideRules.lights(room: Box, blockers: { Box }): { Piece }
	local pieces: { Piece } = {}
	local top = room.max.Y
	local peak = top - ThemeInsideRules.LIGHT_DROP
	local sag = ThemeInsideRules.LIGHT_SAG
	local off = ThemeInsideRules.LIGHT_OFF
	local steps = ThemeInsideRules.LIGHT_STEPS
	local wire = ThemeInsideRules.WIRE_THICK
	local bulb = ThemeInsideRules.BULB
	local colour = 0
	for _, side in ThemeInsideRules.RUN_SIDES do
		local r = run(room, side)
		local length = (r.to - r.from).Magnitude
		local loops = math.max(1, math.floor(length / ThemeInsideRules.LIGHT_SPAN + 0.5))
		local loopLength = length / loops
		local clipped: { [number]: boolean } = {}
		for loop = 0, loops - 1 do
			local start = r.from + r.along * (loop * loopLength)
			local finish = start + r.along * loopLength
			-- the room the loop takes, from just behind the wire (past pilasters, brackets and bunting) to the bulbs
			local room1 = start + r.normal * (off - 0.1) + Vector3.new(0, peak + 0.1, 0)
			local room2 = finish
				+ r.normal * (off + 0.35)
				+ Vector3.new(0, peak - sag - bulb.Y - 0.1, 0)
			if not blocked(span(room1, room2), blockers) then
				local joints: { Vector3 } = {}
				for step = 0, steps do
					local u = step / steps
					local y = peak - sag * 4 * u * (1 - u)
					table.insert(
						joints,
						start + r.along * (u * loopLength) + r.normal * off + Vector3.new(0, y, 0)
					)
				end
				for step = 1, steps do
					local a = joints[step]
					local b = joints[step + 1]
					local d = b - a
					-- long along Y: up runs the wire, right is the wall's normal (square to the wire)
					table.insert(
						pieces,
						piece(
							"CleanACat_Theme_Inside_Wire",
							(a + b) / 2,
							Vector3.new(wire, d.Magnitude + wire, wire),
							r.normal,
							d.Unit,
							ThemeInsideRules.WIRE
						)
					)
				end
				for step = 1, steps + 1 do
					if step <= steps or loop == loops - 1 then
						colour = colour % #ThemeInsideRules.BULBS + 1
						local bead = piece(
							"CleanACat_Theme_Inside_Bulb",
							joints[step] - Vector3.new(0, bulb.Y / 2 - wire / 4, 0),
							bulb,
							r.along,
							Vector3.new(0, 1, 0),
							ThemeInsideRules.BULBS[colour]
						)
						bead.neon = true
						table.insert(pieces, bead)
					end
				end
				-- a clip from the wall to the wire at each end of the loop, once; slid a little along the wire off a
				-- bracket or pilaster it would meet face to face
				for _, endIndex in { loop, loop + 1 } do
					if not clipped[endIndex] then
						clipped[endIndex] = true
						local base = r.from
							+ r.along * (endIndex * loopLength)
							+ Vector3.new(0, peak, 0)
						local middle = base + r.normal * ((off - 0.05) / 2)
						local clip = Vector3.new(0.12, 0.12, off + 0.05)
						local reach = (
							r.along * 0.08
							+ Vector3.new(0, 0.08, 0)
							+ r.normal * (off / 2 + 0.05)
						)
						reach = Vector3.new(math.abs(reach.X), math.abs(reach.Y), math.abs(reach.Z))
						for _, slide in ThemeInsideRules.CLIP_SLIDES do
							local at = middle + r.along * slide
							if not blocked({ min = at - reach, max = at + reach }, blockers) then
								middle = at
								break
							end
						end
						table.insert(
							pieces,
							piece(
								"CleanACat_Theme_Inside_Clip",
								middle,
								clip,
								r.along,
								Vector3.new(0, 1, 0),
								ThemeInsideRules.WIRE
							)
						)
					end
				end
			end
		end
	end
	return pieces
end

-- Icicles along the top of `room`'s back and side walls, against the wall, where `blockers` leave room.
function ThemeInsideRules.icicles(room: Box, blockers: { Box }): { Piece }
	local pieces: { Piece } = {}
	local top = room.max.Y - ThemeInsideRules.ICICLE_DROP
	local lengths = ThemeInsideRules.ICICLES
	local index = 0
	for _, side in ThemeInsideRules.RUN_SIDES do
		local r = run(room, side)
		local length = (r.to - r.from).Magnitude
		local count = math.max(1, math.floor(length / ThemeInsideRules.ICICLE_STEP))
		local step = length / count
		for i = 0, count do
			index += 1
			local long = lengths[(index - 1) % #lengths + 1]
			local foot = r.from + r.along * (i * step)
			local wide = 0.5
			-- the room the icicle takes, from just under the crown band's foot (which it tucks into)
			local room1 = foot
				+ r.normal * 0.02
				+ Vector3.new(0, top - 0.05, 0)
				- r.along * (wide / 2)
			local room2 = foot
				+ r.normal * (wide + 0.05)
				+ Vector3.new(0, top - long, 0)
				+ r.along * (wide / 2)
			if not blocked(span(room1, room2), blockers) then
				-- two tiers, the wide one tucked 0.02 into the wall so it hangs from it
				local upper = long * 0.55
				local lower = long - upper + 0.04
				local narrow = 0.24
				local base = foot + r.normal * (wide / 2 - 0.02)
				table.insert(
					pieces,
					piece(
						"CleanACat_Theme_Inside_Icicle",
						base + Vector3.new(0, top - upper / 2, 0),
						Vector3.new(wide, upper, wide),
						r.along,
						Vector3.new(0, 1, 0),
						if index % 2 == 0 then ThemeInsideRules.ICE else ThemeInsideRules.SNOW
					)
				)
				table.insert(
					pieces,
					piece(
						"CleanACat_Theme_Inside_Icicle",
						base + Vector3.new(0, top - upper - lower / 2 + 0.04, 0),
						Vector3.new(narrow, lower, narrow),
						r.along,
						Vector3.new(0, 1, 0),
						ThemeInsideRules.ICE
					)
				)
			end
		end
	end
	return pieces
end

-- Snowflakes hanging on threads from the ceiling of `room`, back from the counter, where `blockers` leave room
-- (lamps, a chandelier; the spots in FLAKE_BACK and FLAKE_ACROSS order). Each is a six-armed star facing the counter
-- with two more arms across, so it reads from the side too.
function ThemeInsideRules.snowflakes(room: Box, blockers: { Box }): { Piece }
	local pieces: { Piece } = {}
	local size = room.max - room.min
	local arm = ThemeInsideRules.FLAKE_ARM
	local kept: { Vector3 } = {}
	local function star(middle: Vector3, colour: Color3)
		local function add(name: string, at: Vector3, s: Vector3, right: Vector3, up: Vector3)
			table.insert(pieces, piece(name, at, s, right, up, colour))
		end
		add(
			"CleanACat_Theme_Inside_Flake",
			middle,
			Vector3.new(0.5, 0.5, 0.5),
			Vector3.xAxis,
			Vector3.yAxis
		)
		-- three arms facing the counter (-Z), each its own thickness so no two share a face
		for k, degrees in { 90, 30, -30 } do
			local a = math.rad(degrees)
			local dir = Vector3.new(math.cos(a), math.sin(a), 0)
			local across = Vector3.new(-math.sin(a), math.cos(a), 0)
			add(
				"CleanACat_Theme_Inside_Flake",
				middle,
				Vector3.new(0.22, arm, 0.12 + 0.01 * k),
				across,
				dir
			)
			-- a diamond at each end
			for _, sign in { 1, -1 } do
				local d = math.rad(degrees + 45)
				add(
					"CleanACat_Theme_Inside_Flake",
					middle + dir * (sign * (arm / 2 - 0.05)),
					Vector3.new(0.44, 0.44, 0.1 + 0.01 * k),
					Vector3.new(math.cos(d), math.sin(d), 0),
					Vector3.new(-math.sin(d), math.cos(d), 0)
				)
			end
		end
		-- two arms in the plane facing the sides; right is X, so each arm's width lies across it in that plane
		for k, degrees in { 30, -30 } do
			local a = math.rad(degrees)
			local dir = Vector3.new(0, math.sin(a), math.cos(a))
			add(
				"CleanACat_Theme_Inside_Flake",
				middle,
				Vector3.new(0.12 + 0.01 * k, arm * 0.9, 0.2),
				Vector3.xAxis,
				dir
			)
		end
		-- the thread, from the top of the hub into the ceiling (through a beam if one is there: it hangs from it)
		local from = middle.Y + 0.25
		local to = room.max.Y + 0.02
		add(
			"CleanACat_Theme_Inside_Thread",
			Vector3.new(middle.X, (from + to) / 2, middle.Z),
			Vector3.new(0.05, to - from, 0.05),
			Vector3.xAxis,
			Vector3.yAxis
		)
	end
	for _, back in ThemeInsideRules.FLAKE_BACK do
		for _, across in ThemeInsideRules.FLAKE_ACROSS do
			if #kept < ThemeInsideRules.FLAKE_MAX then
				local y = room.max.Y
					- ThemeInsideRules.FLAKE_DROP
					- (if #kept % 2 == 1 then 0.6 else 0)
				local middle =
					Vector3.new(room.min.X + size.X * across, y, room.min.Z + size.Z * back)
				local reach = Vector3.new(arm / 2 + 0.3, arm / 2 + 0.3, arm / 2 + 0.3)
				local far = true
				for _, other in kept do
					if (other - middle).Magnitude < ThemeInsideRules.FLAKE_GAP then
						far = false
						break
					end
				end
				if
					far and not blocked({ min = middle - reach, max = middle + reach }, blockers)
				then
					table.insert(kept, middle)
					star(
						middle,
						if #kept % 2 == 0 then ThemeInsideRules.ICE else ThemeInsideRules.FROST
					)
				end
			end
		end
	end
	return pieces
end

type Candidate = { at: Vector3, away: number }

-- Where the wreaths hang: on the back and side walls `inners` of `room`, centred WREATH_UP over the foot, where a
-- wall stands behind the whole wreath (not a door) and `blockers` leave room; the spot nearest each wall's middle
-- first, then up to WREATH_PER_WALL at least WREATH_GAP apart. `at` is the wreath's back middle, on the wall.
function ThemeInsideRules.wreathSpots(inners: { Inner }, room: Box, blockers: { Box }): { Spot }
	local spots: { Spot } = {}
	local half = ThemeInsideRules.WREATH_HALF
	local y = room.min.Y + ThemeInsideRules.WREATH_UP
	for _, side in ThemeInsideRules.RUN_SIDES do
		local r = run(room, side)
		local length = (r.to - r.from).Magnitude
		local middle = (r.from + r.to) / 2
		local candidates: { Candidate } = {}
		local t = half.X
		while t <= length - half.X do
			local at = r.from + r.along * t + Vector3.new(0, y, 0)
			local low = at - r.along * half.X - Vector3.new(0, half.Y, 0)
			local high = at + r.along * half.X + Vector3.new(0, half.Y, 0)
			local need = span(low, high + r.normal * ThemeInsideRules.WREATH_DEPTH)
			-- a wall of this side behind the whole wreath
			local backed = false
			local slack = Vector3.new(math.abs(r.normal.X), 0, math.abs(r.normal.Z)) * 0.6
			for _, inner in inners do
				if inner.side == side then
					local s = inner.skin
					local wall = span(low, high)
					if
						s.min.X - slack.X <= wall.min.X
						and s.max.X + slack.X >= wall.max.X
						and s.min.Y <= wall.min.Y
						and s.max.Y >= wall.max.Y
						and s.min.Z - slack.Z <= wall.min.Z
						and s.max.Z + slack.Z >= wall.max.Z
					then
						backed = true
						break
					end
				end
			end
			if backed and not blocked(need, blockers) then
				table.insert(candidates, {
					at = at,
					away = (Vector3.new(at.X, 0, at.Z) - Vector3.new(middle.X, 0, middle.Z)).Magnitude,
				})
			end
			t += ThemeInsideRules.WREATH_STEP
		end
		table.sort(candidates, function(a: Candidate, b: Candidate): boolean
			return a.away < b.away
		end)
		local chosen: { Vector3 } = {}
		for _, candidate in candidates do
			if #chosen >= ThemeInsideRules.WREATH_PER_WALL then
				break
			end
			local far = true
			for _, other in chosen do
				if (other - candidate.at).Magnitude < ThemeInsideRules.WREATH_GAP then
					far = false
					break
				end
			end
			if far then
				table.insert(chosen, candidate.at)
				table.insert(spots, { at = candidate.at, normal = r.normal })
			end
		end
	end
	return spots
end

-- (issue 2833) The Bubble wallpaper's bubbles on every inner wall of `room` (see BUBBLE_STEP). `inners` are the
-- shell walls seen from the room: a bubble sits only where one of them is behind all of it, so a door or window
-- stays clear. Each bubble is a disk (`round`) on the paper skin's face; a big one has a white shine on it.
function ThemeInsideRules.bubbles(inners: { Inner }, room: Box, blockers: { Box }): { Piece }
	local pieces: { Piece } = {}
	local skin = ThemeInsideRules.SKIN
	local thick = ThemeInsideRules.BUBBLE_THICK
	local sizes = ThemeInsideRules.BUBBLE_SIZES
	local colours = ThemeInsideRules.BUBBLE_COLOURS
	local nudge = ThemeInsideRules.BUBBLE_NUDGE
	local step = ThemeInsideRules.BUBBLE_STEP
	local edge = ThemeInsideRules.BUBBLE_EDGE
	local count = 0
	for _, side in { "front", "back", "left", "right" } do
		local acrossX = side == "front" or side == "back"
		local normal = if side == "front"
			then Vector3.new(0, 0, 1)
			elseif side == "back" then Vector3.new(0, 0, -1)
			elseif side == "left" then Vector3.new(1, 0, 0)
			else Vector3.new(-1, 0, 0)
		local face = if side == "front"
			then room.min.Z
			elseif side == "back" then room.max.Z
			elseif side == "left" then room.min.X
			else room.max.X
		local low = if acrossX then room.min.X else room.min.Z
		local high = if acrossX then room.max.X else room.max.Z
		local walls: { Box } = {}
		for _, inner in inners do
			if inner.side == side then
				table.insert(walls, inner.skin)
			end
		end
		local placed: { Vector3 } = {} -- this wall's bubbles so far: along, up and radius
		local row = 0
		local y = room.min.Y + ThemeInsideRules.BUBBLE_FOOT
		while y <= room.max.Y - ThemeInsideRules.BUBBLE_TOP do
			local u = low + edge + (if row % 2 == 1 then step / 2 else 0)
			while u <= high - edge do
				count += 1
				local size = sizes[count % #sizes + 1]
				local r = size / 2
				local du = nudge[count % #nudge + 1]
				local dy = nudge[(count * 3) % #nudge + 1]
				local along = math.clamp(u + du, low + edge, high - edge)
				local up = y + dy
				local flat = if acrossX
					then Vector3.new(along, up, face)
					else Vector3.new(face, up, along)
				local at = flat + normal * (skin - 0.005 + thick / 2)
				local reach = if acrossX then Vector3.new(r, r, 0) else Vector3.new(0, r, r)
				-- whole on the wall: its middle and sixteen points round its rim each on one of the side's wall pieces
				-- (a wall is cut into pieces round its doors and windows, and a bubble may sit across two)
				local onWall = true
				for k = 0, 16 do
					local angle = k * math.pi / 8
					local reachK = if k == 16 then 0 else r
					local d = reachK * math.cos(angle)
					local point = flat
						+ Vector3.new(0, reachK * math.sin(angle), 0)
						+ (if acrossX then Vector3.new(d, 0, 0) else Vector3.new(0, 0, d))
					local held = false
					for _, wall in walls do
						local w = if acrossX then point.X else point.Z
						local wLow = if acrossX then wall.min.X else wall.min.Z
						local wHigh = if acrossX then wall.max.X else wall.max.Z
						if
							w >= wLow
							and w <= wHigh
							and point.Y >= wall.min.Y
							and point.Y <= wall.max.Y
						then
							held = true
							break
						end
					end
					if not held then
						onWall = false
						break
					end
				end
				local room1 = flat - reach - Vector3.new(0.05, 0.05, 0.05)
				local room2 = flat
					+ reach
					+ normal * (skin + thick + 0.1)
					+ Vector3.new(0.05, 0.05, 0.05)
				-- never on another bubble: two disks on one face would flicker where they meet
				local apart = true
				for _, other in placed do
					local gap = Vector3.new(other.X - along, other.Y - up, 0).Magnitude
					if gap < other.Z + r + ThemeInsideRules.BUBBLE_GAP then
						apart = false
						break
					end
				end
				if onWall and apart and not blocked(span(room1, room2), blockers) then
					table.insert(placed, Vector3.new(along, up, r))
					local disk = piece(
						"CleanACat_Theme_Inside_Bubble",
						at,
						Vector3.new(thick, size, size),
						normal,
						Vector3.new(0, 1, 0),
						colours[count % #colours + 1]
					)
					disk.round = true
					table.insert(pieces, disk)
					if size >= ThemeInsideRules.SHINE_FROM then
						-- up and to the viewer's left: the viewer looks along -normal, so left is normal x up
						local left = Vector3.new(-normal.Z, 0, normal.X)
						local shine = piece(
							"CleanACat_Theme_Inside_Shine",
							at
								+ normal * (thick - 0.005)
								+ Vector3.new(0, r * 0.4, 0)
								+ left * (r * 0.4),
							Vector3.new(thick, size / 4, size / 4),
							normal,
							Vector3.new(0, 1, 0),
							ThemeInsideRules.SHINE
						)
						shine.round = true
						table.insert(pieces, shine)
					end
				end
				u += step
			end
			row += 1
			y += ThemeInsideRules.BUBBLE_ROW
		end
	end
	return pieces
end

return ThemeInsideRules
