--!strict
-- WallPatternRules: the patterns of the pattern looks on the inside walls (switch patternLooks, issue 2997; spec
-- docs/design/clean-a-cat/features/pattern-looks.md). Built the way the Bubble wallpaper's bubbles are
-- (ThemeInsideRules.bubbles): thin pieces on the paper skins of every inside wall, each kept only where it sits whole
-- on a wall (never over a door or window) and clear of the wainscot, shelves and wall art. No two pieces of one layer
-- overlap, and a piece of a second layer (the plaid's upright bands) stands LAYER further out, so no two faces ever
-- share a plane (no z-fighting). Every piece's back is sunk SINK into the paper, so none floats.
--   CandyStripes  upright pink stripes on pale pink paper
--   PicnicPlaid   soft sage bands across, deeper upright bands in front of them, on pale mint paper
--   Diamonds      lilac and butter diamonds in staggered rows on pale lilac paper
--   PawPrints     pink paw prints (a pad and four toes), every other one turned a little, on warm cream paper
-- (paperBehind, issue 3745; Derek 2026-12-21: "make sure wall paper lines stay even with decor there just put it
-- behind the decor instead of cutting it off") With `behind` set, only a blocker that does not stand out past the
-- pattern's face cuts it (one that would z-fight with it or hide under it); deeper decor, the wainscot, pilasters,
-- crown and brackets simply stand in front, so every stripe runs the wall's full height at an even step.
-- Pure, Vector3 only, in the plot's pivot frame (front is -Z) like ThemeInsideRules; server Util/SpaInside builds the
-- parts. tests/specs/WallPatternRules.spec.luau covers it.
local ThemeInsideRules = require(script.Parent:WaitForChild("ThemeInsideRules"))

local WallPatternRules = {}

type Box = ThemeInsideRules.Box
type Inner = ThemeInsideRules.Inner
type Piece = ThemeInsideRules.Piece

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

WallPatternRules.THICK = 0.03 -- a piece's depth
WallPatternRules.SINK = 0.005 -- how far its back sits in the paper skin
WallPatternRules.LAYER = 0.02 -- a second layer's face this much further out than the first's
WallPatternRules.EDGE = 0.4 -- nothing closer than this to a corner
WallPatternRules.CELL = 0.5 -- a stripe or band is tested in cells this long, and kept runs of cells are one piece
WallPatternRules.MIN_RUN = 1 -- the shortest stripe or band kept
WallPatternRules.INSET = 0.02 -- test points this far inside a piece's edge, so one ending on a wall's edge counts
-- (paperBehind) a blocker whose room-side face is at least this far past a piece's face stands in front of it
WallPatternRules.BEHIND = 0.01

WallPatternRules.NAME = "CleanACat_Theme_Inside_Pattern"
WallPatternRules.BEHIND_FLAG = "paperBehind" -- (issue 3745) the pattern passes behind wall decor

-- The pattern's colours of each look; its paper is its inside wall colour (ThemeInsideRules.INSIDE).
WallPatternRules.STRIPE = table.freeze({ width = 0.8, step = 2, color = rgb(255, 179, 199) })
WallPatternRules.PLAID = table.freeze({
	width = 0.7,
	step = 2.4,
	across = rgb(190, 232, 214), -- the bands across, first layer
	upright = rgb(140, 214, 184), -- the upright bands, in front
	band = 2.5, -- the shortest band across kept: one that crosses no upright band reads as a stray bit
})
WallPatternRules.DIAMOND = table.freeze({
	side = 1.1, -- a square's side; turned 45 degrees it is 1.56 tall and wide
	step = 2.6,
	row = 2.2,
	colors = table.freeze({ rgb(201, 184, 232), rgb(255, 214, 140) }) :: { Color3 },
})
-- A paw: the pad's diameter, and each toe's middle (across, up from the pad's middle) and diameter, before SCALE.
WallPatternRules.PAW = table.freeze({
	pad = 1,
	toes = table.freeze({
		Vector2.new(-0.52, 0.5),
		Vector2.new(-0.19, 0.8),
		Vector2.new(0.19, 0.8),
		Vector2.new(0.52, 0.5),
	}) :: { Vector2 },
	toe = 0.36,
	scale = 1.25,
	step = 5,
	row = 3.6,
	turn = math.rad(18), -- every other paw turned this much, as prints walking up the wall
	color = rgb(232, 118, 152),
})

-- One inner side of the room seen as a flat wall: `along` runs from `low` to `high` across the side, `y` up.
type Side = {
	side: string,
	acrossX: boolean, -- the side's wall runs along X (front, back)
	normal: Vector3, -- into the room
	face: number, -- the inner face's X or Z
	low: number,
	high: number,
	walls: { Box }, -- the side's paper skins
	behind: boolean, -- (paperBehind) the pattern passes behind decor that stands out past it
}

local function sidesOf(inners: { Inner }, room: Box, behind: boolean): { Side }
	local out: { Side } = {}
	for _, side in { "front", "back", "left", "right" } do
		local acrossX = side == "front" or side == "back"
		local walls: { Box } = {}
		for _, inner in inners do
			if inner.side == side then
				table.insert(walls, inner.skin)
			end
		end
		table.insert(out, {
			side = side,
			acrossX = acrossX,
			normal = if side == "front"
				then Vector3.new(0, 0, 1)
				elseif side == "back" then Vector3.new(0, 0, -1)
				elseif side == "left" then Vector3.new(1, 0, 0)
				else Vector3.new(-1, 0, 0),
			face = if side == "front"
				then room.min.Z
				elseif side == "back" then room.max.Z
				elseif side == "left" then room.min.X
				else room.max.X,
			low = if acrossX then room.min.X else room.min.Z,
			high = if acrossX then room.max.X else room.max.Z,
			walls = walls,
			behind = behind,
		})
	end
	return out
end

-- The point `along`, `y` on the side's face.
local function flat(s: Side, along: number, y: number): Vector3
	return if s.acrossX then Vector3.new(along, y, s.face) else Vector3.new(s.face, y, along)
end

-- Whether the point `along`, `y` is on one of the side's walls (a wall is cut round its doors and windows).
local function held(s: Side, along: number, y: number): boolean
	for _, wall in s.walls do
		local wLow = if s.acrossX then wall.min.X else wall.min.Z
		local wHigh = if s.acrossX then wall.max.X else wall.max.Z
		if along >= wLow and along <= wHigh and y >= wall.min.Y and y <= wall.max.Y then
			return true
		end
	end
	return false
end

local function overlaps(a: Box, b: Box): boolean
	return a.min.X < b.max.X
		and b.min.X < a.max.X
		and a.min.Y < b.max.Y
		and b.min.Y < a.max.Y
		and a.min.Z < b.max.Z
		and b.min.Z < a.max.Z
end

-- (paperBehind) How far `other`'s room-side face stands out from the side's inner face.
local function standsOut(s: Side, other: Box): number
	return if s.side == "front"
		then other.max.Z - s.face
		elseif s.side == "back" then s.face - other.min.Z
		elseif s.side == "left" then other.max.X - s.face
		else s.face - other.min.X
end

-- Whether the flat area `a0`..`a1` along, `y0`..`y1` up, out to `depth` from the face, is clear of `blockers`.
local function clear(
	s: Side,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	depth: number,
	blockers: { Box }
): boolean
	local p = flat(s, a0, y0) - Vector3.new(0.05, 0.05, 0.05)
	local q = flat(s, a1, y1) + s.normal * (depth + 0.1) + Vector3.new(0.05, 0.05, 0.05)
	local area: Box = {
		min = Vector3.new(math.min(p.X, q.X), math.min(p.Y, q.Y), math.min(p.Z, q.Z)),
		max = Vector3.new(math.max(p.X, q.X), math.max(p.Y, q.Y), math.max(p.Z, q.Z)),
	}
	-- (paperBehind) a piece of this depth has its face this far out from the wall's inner face
	local face = ThemeInsideRules.SKIN - WallPatternRules.SINK + depth + WallPatternRules.BEHIND
	for _, other in blockers do
		if overlaps(area, other) and not (s.behind and standsOut(s, other) >= face) then
			return false
		end
	end
	return true
end

-- Whether the rectangle `a0`..`a1`, `y0`..`y1` is whole on the side's walls: its corners, edge middles and middle.
local function whole(s: Side, a0: number, a1: number, y0: number, y1: number): boolean
	local e = WallPatternRules.INSET
	local am, ym = (a0 + a1) / 2, (y0 + y1) / 2
	for _, a in { a0 + e, am, a1 - e } do
		for _, y in { y0 + e, ym, y1 - e } do
			if not held(s, a, y) then
				return false
			end
		end
	end
	return true
end

-- A block lying on the side's paper: middle `along`, `y` up, `wide` along and `tall` up, its back SINK into the
-- paper and its face `layer` further out. `turn` (radians) turns it in the wall's plane.
local function onPaper(
	s: Side,
	along: number,
	y: number,
	wide: number,
	tall: number,
	layer: number,
	color: Color3,
	turn: number?
): Piece
	local skin = ThemeInsideRules.SKIN
	local thick = WallPatternRules.THICK + layer
	local at = flat(s, along, y) + s.normal * (skin - WallPatternRules.SINK + thick / 2)
	local alongUnit = if s.acrossX then Vector3.new(1, 0, 0) else Vector3.new(0, 0, 1)
	local angle = turn or 0
	local up = Vector3.new(0, 1, 0) * math.cos(angle) + alongUnit * math.sin(angle)
	-- the block's X is its depth (along the normal), Y its height (up), Z its width
	return {
		name = WallPatternRules.NAME,
		at = at,
		size = Vector3.new(thick, tall, wide),
		right = s.normal,
		up = up,
		color = color,
		neon = false,
	}
end

-- Runs of whole, clear cells along a line: for each fixed `at` (an along or a height), cells from `from` to `to`
-- that are whole on the wall and clear, merged into one piece per run. `upright` runs go up (a stripe), the rest
-- along (a band).
local function runs(
	s: Side,
	upright: boolean,
	at: number,
	width: number,
	from: number,
	to: number,
	layer: number,
	color: Color3,
	blockers: { Box },
	out: { Piece },
	least: number?
)
	local cell = WallPatternRules.CELL
	local shortest = least or WallPatternRules.MIN_RUN
	local half = width / 2
	local depth = WallPatternRules.THICK + layer
	local start: number? = nil
	local finish = from
	local t = from
	local function close()
		-- a run shorter than `shortest` would be a stub at a door's edge: left out
		if start ~= nil and finish - start >= shortest - 1e-6 then
			local mid = (start + finish) / 2
			local length = finish - start
			if upright then
				table.insert(out, onPaper(s, at, mid, width, length, layer, color))
			else
				table.insert(out, onPaper(s, mid, at, length, width, layer, color))
			end
		end
		start = nil
	end
	while t + cell <= to + 1e-6 do
		local ok = if upright
			then whole(s, at - half, at + half, t, t + cell) and clear(
				s,
				at - half,
				at + half,
				t,
				t + cell,
				depth,
				blockers
			)
			else whole(s, t, t + cell, at - half, at + half) and clear(
				s,
				t,
				t + cell,
				at - half,
				at + half,
				depth,
				blockers
			)
		if ok then
			if start == nil then
				start = t
			end
			finish = t + cell
		else
			close()
		end
		t += cell
	end
	close()
end

local function stripes(sides: { Side }, room: Box, blockers: { Box }): { Piece }
	local out: { Piece } = {}
	local spec = WallPatternRules.STRIPE
	for _, s in sides do
		local u = s.low + WallPatternRules.EDGE + spec.width / 2
		while u + spec.width / 2 <= s.high - WallPatternRules.EDGE do
			runs(s, true, u, spec.width, room.min.Y, room.max.Y, 0, spec.color, blockers, out)
			u += spec.step
		end
	end
	return out
end

local function plaid(sides: { Side }, room: Box, blockers: { Box }): { Piece }
	local out: { Piece } = {}
	local spec = WallPatternRules.PLAID
	for _, s in sides do
		local from = s.low + WallPatternRules.EDGE
		local to = s.high - WallPatternRules.EDGE
		local y = room.min.Y + spec.step / 2
		while y + spec.width / 2 <= room.max.Y do
			runs(s, false, y, spec.width, from, to, 0, spec.across, blockers, out, spec.band)
			y += spec.step
		end
		local u = from + spec.width / 2
		while u + spec.width / 2 <= to do
			runs(
				s,
				true,
				u,
				spec.width,
				room.min.Y,
				room.max.Y,
				WallPatternRules.LAYER,
				spec.upright,
				blockers,
				out
			)
			u += spec.step
		end
	end
	return out
end

local function diamonds(sides: { Side }, room: Box, blockers: { Box }): { Piece }
	local out: { Piece } = {}
	local spec = WallPatternRules.DIAMOND
	local reach = spec.side * math.sqrt(2) / 2 -- middle to a tip
	local count = 0
	for _, s in sides do
		local row = 0
		local y = room.min.Y + reach + 0.3
		while y + reach <= room.max.Y do
			local u = s.low
				+ WallPatternRules.EDGE
				+ reach
				+ (if row % 2 == 1 then spec.step / 2 else 0)
			while u + reach <= s.high - WallPatternRules.EDGE do
				local onWall = held(s, u, y)
					and held(s, u - reach + WallPatternRules.INSET, y)
					and held(s, u + reach - WallPatternRules.INSET, y)
					and held(s, u, y - reach + WallPatternRules.INSET)
					and held(s, u, y + reach - WallPatternRules.INSET)
				if
					onWall
					and clear(
						s,
						u - reach,
						u + reach,
						y - reach,
						y + reach,
						WallPatternRules.THICK,
						blockers
					)
				then
					count += 1
					table.insert(
						out,
						onPaper(
							s,
							u,
							y,
							spec.side,
							spec.side,
							0,
							spec.colors[(row + count) % #spec.colors + 1],
							math.rad(45)
						)
					)
				end
				u += spec.step
			end
			row += 1
			y += spec.row
		end
	end
	return out
end

local function paws(sides: { Side }, room: Box, blockers: { Box }): { Piece }
	local out: { Piece } = {}
	local spec = WallPatternRules.PAW
	local k = spec.scale
	local reach = (spec.pad / 2 + 0.05) * k -- below and to the side of the pad's middle
	local top = (spec.toes[2].Y + spec.toe / 2) * k -- above it
	local side = (math.abs(spec.toes[1].X) + spec.toe / 2) * k
	local count = 0
	for _, s in sides do
		local row = 0
		local y = room.min.Y + reach + 0.3
		while y + top <= room.max.Y do
			local u = s.low
				+ WallPatternRules.EDGE
				+ side
				+ (if row % 2 == 1 then spec.step / 2 else 0)
			while u + side <= s.high - WallPatternRules.EDGE do
				local a0, a1 = u - side, u + side
				local y0, y1 = y - reach, y + top
				if
					whole(s, a0, a1, y0, y1)
					and clear(s, a0, a1, y0, y1, WallPatternRules.THICK, blockers)
				then
					count += 1
					local turn = if count % 2 == 0 then spec.turn else -spec.turn
					local c, n = math.cos(turn), math.sin(turn)
					local pad = onPaper(s, u, y, spec.pad * k, spec.pad * k, 0, spec.color)
					pad.round = true
					table.insert(out, pad)
					for _, toe in spec.toes do
						-- turned in the wall's plane round the pad's middle
						local da = (toe.X * c + toe.Y * n) * k
						local dy = (-toe.X * n + toe.Y * c) * k
						local piece =
							onPaper(s, u + da, y + dy, spec.toe * k, spec.toe * k, 0, spec.color)
						piece.round = true
						table.insert(out, piece)
					end
				end
				u += spec.step
			end
			row += 1
			y += spec.row
		end
	end
	return out
end

-- The pattern's pieces for the worn look `item` on every inner wall of `room`, or an empty list for a look with no
-- pattern. `inners` are the shell walls seen from the room; `blockers` the boxes of everything on the walls.
-- `behind` (paperBehind) lets the pattern pass behind any blocker that stands out past its face.
function WallPatternRules.pieces(
	item: string?,
	inners: { Inner },
	room: Box,
	blockers: { Box },
	behind: boolean?
): { Piece }
	local sides = sidesOf(inners, room, behind == true)
	if item == "CandyStripes" then
		return stripes(sides, room, blockers)
	elseif item == "PicnicPlaid" then
		return plaid(sides, room, blockers)
	elseif item == "Diamonds" then
		return diamonds(sides, room, blockers)
	elseif item == "PawPrints" then
		return paws(sides, room, blockers)
	end
	return {}
end

-- Whether the look `item` has a wall pattern here (ThemeInsideRules.DECOR "pattern").
function WallPatternRules.has(item: unknown): boolean
	return type(item) == "string" and ThemeInsideRules.decor(item :: string) == "pattern"
end

return WallPatternRules
