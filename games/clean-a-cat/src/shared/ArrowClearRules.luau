--!strict
-- ArrowClearRules: where a yellow arrow may stand (switch arrowClear, issue 3884; the Studio bug run of 2026-12-22,
-- findings 8 and 25: the edge arrow lay on the Starter Pack's "99 Robux", so it seemed to point kids at a paid pack;
-- the finger lay on the word Take; two arrows showed at once; the Upgrade arrow lay on Index). With the switch on:
--   * an arrow stands beside the thing it points at, clear of every other button and word, and never on a paid one:
--     with no clear spot it leans over its own target's picture, or on a small target takes the least bad unpaid
--     spot, and with none of those it does not show
--   * one arrow shows at a time (ORDER): the guide's (UI/GuideArrow), then the screen edge's
--     (OpenArrowController), then the big one over a new player's first cat (FirstTakeController), then the task
--     finger (UI/HUD/ShowHow), then the one over the cat (Effects/PickupPointer)
-- Pure, so tests/specs/ArrowClearRules.spec.luau covers it; UI/ArrowRoom reads the screen for it.
local ArrowClearRules = {}

ArrowClearRules.FLAG = "arrowClear"
ArrowClearRules.GAP = 6 -- design px kept between an arrow and what it keeps clear of
ArrowClearRules.SHARES = table.freeze({ 1, 0.75 }) -- of an arrow's size, tried in turn where room is short
ArrowClearRules.ORDER =
	table.freeze({ guide = 1, edge = 2, take = 3, finger = 4, pickup = 5 }) :: { [string]: number }
ArrowClearRules.LEAN_SHARES = table.freeze({ 0.75, 0.5 }) -- the same, for an arrow over its own target's picture

-- A box on the screen that holds a button or words; `paid`: a tap on it spends Robux.
export type Zone = { min: Vector2, max: Vector2, paid: boolean }
export type Side = string -- where the arrow stands from its target: "right", "left", "below", "above" or a corner (AWAY)

-- The Pointer picture points left at Rotation 0: its turn on each side, so it points at the target.
ArrowClearRules.TURN = table.freeze({
	right = 0,
	belowRight = 45,
	below = 90,
	belowLeft = 135,
	left = 180,
	aboveLeft = 225,
	above = 270,
	aboveRight = 315,
}) :: { [string]: number }
-- From the target toward the arrow, one long.
local SLANT = math.sqrt(0.5)
ArrowClearRules.AWAY = table.freeze({
	right = Vector2.new(1, 0),
	left = Vector2.new(-1, 0),
	below = Vector2.new(0, 1),
	above = Vector2.new(0, -1),
	belowRight = Vector2.new(SLANT, SLANT),
	belowLeft = Vector2.new(-SLANT, SLANT),
	aboveLeft = Vector2.new(-SLANT, -SLANT),
	aboveRight = Vector2.new(SLANT, -SLANT),
}) :: { [string]: Vector2 }
-- The corners (switch questLead, issue 5112), by the side each belongs to: tried where all four sides are taken.
ArrowClearRules.CORNERS = table.freeze({
	right = table.freeze({ "belowRight", "aboveRight" }),
	left = table.freeze({ "belowLeft", "aboveLeft" }),
}) :: { [string]: { Side } }

-- The point of a box `half` px to each side, from its middle, that an arrow on `side` points at: the middle of that
-- side, or that corner.
function ArrowClearRules.edge(side: Side, half: Vector2): Vector2
	local away = ArrowClearRules.AWAY[side]
	return Vector2.new(math.sign(away.X), math.sign(away.Y)) * half
end

-- Whether `kind` may show while the kinds in `showing` do: only with none before it in ORDER.
function ArrowClearRules.free(kind: string, showing: { [string]: boolean }): boolean
	local mine = ArrowClearRules.ORDER[kind]
	for other, on in showing do
		if on and ArrowClearRules.ORDER[other] < mine then
			return false
		end
	end
	return true
end

-- Whether words on a button name a Robux price ("99 Robux", or Roblox's own Robux sign).
function ArrowClearRules.isPrice(text: string): boolean
	return string.find(string.lower(text), "robux", 1, true) ~= nil
		or string.find(text, "\u{E002}", 1, true) ~= nil
end

-- The least and the most of two points on each axis.
function ArrowClearRules.low(a: Vector2, b: Vector2): Vector2
	return Vector2.new(math.min(a.X, b.X), math.min(a.Y, b.Y))
end
function ArrowClearRules.high(a: Vector2, b: Vector2): Vector2
	return Vector2.new(math.max(a.X, b.X), math.max(a.Y, b.Y))
end

-- The area (px) two boxes share.
function ArrowClearRules.shared(min: Vector2, max: Vector2, zone: Zone): number
	local wide = math.min(max.X, zone.max.X) - math.max(min.X, zone.min.X)
	local tall = math.min(max.Y, zone.max.Y) - math.max(min.Y, zone.min.Y)
	return if wide > 0 and tall > 0 then wide * tall else 0
end

-- Whether a box `half` px to each side of `p` keeps `gap` px off every zone, its middle between `least` and `most`.
function ArrowClearRules.isClear(
	p: Vector2,
	half: Vector2,
	zones: { Zone },
	least: Vector2,
	most: Vector2,
	gap: number
): boolean
	if p.X < least.X or p.X > most.X or p.Y < least.Y or p.Y > most.Y then
		return false
	end
	local room = half + Vector2.new(gap, gap)
	for _, zone in zones do
		-- a hair of slack: a spot worked out from a zone's own edge does not count as on it
		if
			p.X + room.X > zone.min.X + 0.01
			and p.X - room.X < zone.max.X - 0.01
			and p.Y + room.Y > zone.min.Y + 0.01
			and p.Y - room.Y < zone.max.Y - 0.01
		then
			return false
		end
	end
	return true
end

-- The middle of a box `half` px to each side, wanted at `at`, moved the least way that keeps it `gap` px off every
-- zone with its middle between `least` and `most`. nil when no such spot is found.
function ArrowClearRules.clearOf(
	at: Vector2,
	half: Vector2,
	zones: { Zone },
	least: Vector2,
	most: Vector2,
	gap: number
): Vector2?
	local room = half + Vector2.new(gap, gap)
	local function clear(p: Vector2): boolean
		return ArrowClearRules.isClear(p, half, zones, least, most, gap)
	end
	if clear(at) then
		return at
	end
	local best: Vector2? = nil
	local function try(p: Vector2)
		local was = best
		if (was == nil or (p - at).Magnitude < (was - at).Magnitude) and clear(p) then
			best = p
		end
	end
	for _, zone in zones do
		try(Vector2.new(at.X, zone.min.Y - room.Y))
		try(Vector2.new(at.X, zone.max.Y + room.Y))
		try(Vector2.new(zone.min.X - room.X, at.Y))
		try(Vector2.new(zone.max.X + room.X, at.Y))
	end
	return best
end

-- Where an arrow wanted at `at` stands: clear of every zone, else clear of the paid ones, else nil (it hides).
function ArrowClearRules.nudge(
	at: Vector2,
	half: Vector2,
	zones: { Zone },
	least: Vector2,
	most: Vector2,
	gap: number
): Vector2?
	local from = Vector2.new(
		math.clamp(at.X, least.X, math.max(least.X, most.X)),
		math.clamp(at.Y, least.Y, math.max(least.Y, most.Y))
	)
	local spot = ArrowClearRules.clearOf(from, half, zones, least, most, gap)
	if spot then
		return spot
	end
	local paid: { Zone } = {}
	for _, zone in zones do
		if zone.paid then
			table.insert(paid, zone)
		end
	end
	return ArrowClearRules.clearOf(from, half, paid, least, most, gap)
end

-- The side of the target (`min` to `max`) an arrow `box` px big stands on, its share of that size, how far (px) it leans
-- in over the target, and how far over the target's middle it then stands. It takes `reach` px between the target and its own near edge (its gap and nudge). `first`
-- is tried first, then below, the other side and above; the first with no zone under it wins. A target walled in on
-- every side but bigger than the arrow gets it over its own picture, from the right or the left, off its own `words`. A small one gets the
-- side that covers least. Never on a paid zone or off a screen of `screen` px: nil then. Last comes how much (px) it
-- covers there: 0 for a clear place. With `corners` an arrow walled in on every side first tries the target's corners,
-- in its full size and turned toward it, before it leans over the picture or takes the side that covers least.
function ArrowClearRules.side(
	min: Vector2,
	max: Vector2,
	screen: Vector2,
	box: number,
	reach: number,
	zones: { Zone },
	first: Side,
	words: { Zone }?,
	corners: boolean?
): (Side?, number, number, number, number)
	local kept = first
	for side, own in ArrowClearRules.CORNERS do
		if table.find(own, first) then
			first = side -- the arrow stands on a corner now: a free side still comes first
		end
	end
	local order: { Side } = { first, "below", if first == "left" then "right" else "left", "above" }
	if first == "below" then
		order = { "below", "right", "left", "above" }
	end
	local middle = (min + max) / 2
	-- what an arrow of `share` on `side`, leaning in `lean` px, covers of the zones; nil on a paid one or off the screen
	local function covers(
		side: Side,
		share: number,
		lean: number,
		lift: number,
		over: { Zone }
	): number?
		local size = box * share
		local away = ArrowClearRules.AWAY[side]
		local across = Vector2.new(math.abs(away.Y), math.abs(away.X)) * size / 2
		local edge = middle - Vector2.new(0, lift) + away * (max - min) / 2
		local near = edge - away * lean
		local far = near + away * (reach + size)
		local from = ArrowClearRules.low(near, far) - across
		local to = ArrowClearRules.high(near, far) + across
		if from.X < 0 or from.Y < 0 or to.X > screen.X or to.Y > screen.Y then
			return nil
		end
		local covered = 0
		for _, zone in over do
			local area = ArrowClearRules.shared(from, to, zone)
			if area > 0 and zone.paid then
				return nil
			end
			covered += area
		end
		return covered
	end
	-- the same for an arrow on the corner `side`: turned, its tip stays outside the corner
	local function clearCorner(side: Side, share: number): boolean
		local size = box * share
		local corner = middle + ArrowClearRules.edge(side, (max - min) / 2)
		local far = corner
			+ ArrowClearRules.AWAY[side] * (reach + size / 2)
			+ ArrowClearRules.edge(side, Vector2.one * size / 2)
		local from, to = ArrowClearRules.low(corner, far), ArrowClearRules.high(corner, far)
		if from.X < 0 or from.Y < 0 or to.X > screen.X or to.Y > screen.Y then
			return false
		end
		for _, zone in zones do
			if ArrowClearRules.shared(from, to, zone) > 0 then
				return false
			end
		end
		return true
	end
	local best: Side? = nil
	local bestShare, least = 1, math.huge
	for _, share in ArrowClearRules.SHARES do
		for _, side in order do
			local covered = covers(side, share, 0, 0, zones)
			if covered and covered < least then
				best, bestShare, least = side, share, covered
				if covered == 0 then
					return best, bestShare, 0, 0, 0
				end
			end
		end
	end
	if corners then
		local near = if first == "left" then "left" else "right"
		local far = if near == "left" then "right" else "left"
		local tries = {
			ArrowClearRules.CORNERS[near][1],
			ArrowClearRules.CORNERS[far][1],
			ArrowClearRules.CORNERS[near][2],
			ArrowClearRules.CORNERS[far][2],
		}
		if table.find(tries, kept) then
			table.insert(tries, 1, kept)
		end
		for _, share in ArrowClearRules.SHARES do
			for _, side in tries do
				if clearCorner(side, share) then
					return side, share, 0, 0, 0
				end
			end
		end
	end
	-- its picture: the part over a caption at its foot
	local foot = max.Y
	local own: { Zone } = words or {}
	for _, word in own do
		if word.min.Y > middle.Y then
			foot = math.min(foot, word.min.Y)
		end
	end
	local lift = middle.Y - (min.Y + foot) / 2
	for _, share in ArrowClearRules.LEAN_SHARES do
		local size = box * share
		if max.X - min.X < size + reach or foot - min.Y < size then
			continue
		end
		for _, side in { "right", "left" } do
			if
				covers(side, share, reach + size, lift, zones) == 0
				and covers(side, share, reach + size, lift, own) == 0
			then
				return side, share, reach + size, lift, 0
			end
		end
	end
	return best, bestShare, 0, 0, least
end

return table.freeze(ArrowClearRules)
