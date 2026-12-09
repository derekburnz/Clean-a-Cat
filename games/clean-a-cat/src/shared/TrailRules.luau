--!strict
-- TrailRules: where the tutorial's floor trail puts its arrows (Spa/FloorTrail, switch tutorialTrail), from
-- Design-Agent's tutorial.html step 1: arrows on the floor from the player's feet to a spot, flowing toward it, and
-- stopping short of the ring that marks the spot. Pure maths on positions, so it can be tested without a place.
local TrailRules = {}

TrailRules.SPACING = 2.4 -- studs between arrows
TrailRules.START_GAP = 1.5 -- studs clear of the player's feet
TrailRules.END_GAP = 3 -- studs short of the spot: the ring marks it
TrailRules.FADE = 2 -- studs over which an arrow fades in at the start and out at the end
TrailRules.MAX_MARKS = 24 -- a long walk shows the nearest part of the way
TrailRules.LINE_HIDE = 3 -- studs: the guide line (switch trailLine) goes once the player is this close to the spot

-- An arrow's spot on the floor, the way it points (flat, unit length) and its fade: 0 is solid, 1 is gone.
export type Mark = { position: Vector3, direction: Vector3, fade: number }

-- The arrows from `from` to `to` on a floor at height `floorY`, each facing the way to go. `phase` (0 to 1) slides
-- them one spacing along, so stepping it each frame makes them flow toward the spot.
function TrailRules.marks(from: Vector3, to: Vector3, floorY: number, phase: number): { Mark }
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local length = flat.Magnitude
	local marks: { Mark } = {}
	local finish = length - TrailRules.END_GAP
	if finish <= TrailRules.START_GAP then
		return marks
	end
	local direction = flat.Unit
	local start = Vector3.new(from.X, floorY, from.Z)
	local slide = (phase % 1) * TrailRules.SPACING
	for index = 0, TrailRules.MAX_MARKS - 1 do
		local along = TrailRules.START_GAP + slide + index * TrailRules.SPACING
		if along > finish then
			break
		end
		local fadeIn = math.clamp((along - TrailRules.START_GAP) / TrailRules.FADE, 0, 1)
		local fadeOut = math.clamp((finish - along) / TrailRules.FADE, 0, 1)
		table.insert(marks, {
			position = start + direction * along,
			direction = direction,
			fade = 1 - math.min(fadeIn, fadeOut),
		})
	end
	return marks
end

-- True while the guide line (switch trailLine) shows: the player is further than LINE_HIDE from the spot, flat.
function TrailRules.lineShown(from: Vector3, to: Vector3): boolean
	return Vector3.new(to.X - from.X, 0, to.Z - from.Z).Magnitude > TrailRules.LINE_HIDE
end

-- (switch trailRound, issue 2505; Sync-Agent's 2459 look check: the line ran straight from the opening box outside to
-- the tub inside, through the front wall and the counter) In the walk-in spa (CleanACat_Area_SpaPlotInside) the guide
-- goes the way a player walks: through the doorway, and round the counter's open end, which is its left end (its
-- right end meets the side wall). Plot-local studs, from the room's model: the front wall is z -17 to -16 with the
-- doorway at x -9 to -1, the counter runs x -5.7 to 23.7 and z -1.7 to 2.4, the room's inside walls are at x -24 and
-- 24 and the back wall at z 32.
TrailRules.ROUND_FLAG = "trailRound"
TrailRules.DOOR = Vector3.new(-5, 0, -17) -- SpaLayout's SpotDoorWay
TrailRules.FRONT_WALL_Z = -16.5
TrailRules.BACK_WALL_Z = 32
TrailRules.SIDE_WALL_X = 24
TrailRules.BAR_END_X = -5.7 -- the counter's open end
TrailRules.BAR_FRONT_Z = -1.7
TrailRules.BAR_BACK_Z = 2.4
TrailRules.BAR_CLEAR = 2.8 -- studs kept between the line's middle and the counter's end and faces
TrailRules.BAR_PASS = 2.2 -- studs: a straight leg passing the counter's end further out than this needs no corner
TrailRules.STEP = 1.5 -- studs: ground higher than this over the path's own floor is a prop's top, not floor

export type Room = "street" | "lobby" | "back" | "counter"

-- Which part of the walk-in room the plot-local point `p` is in: in front of the front wall or outside the side and
-- back walls is the street, between the front wall and the counter is the lobby, past the counter is the back, and
-- over the counter itself is the counter.
function TrailRules.room(p: Vector3): Room
	if
		p.Z < TrailRules.FRONT_WALL_Z
		or p.Z > TrailRules.BACK_WALL_Z
		or math.abs(p.X) > TrailRules.SIDE_WALL_X
	then
		return "street"
	end
	-- (goalSlim, issue 2623) a cat on the counter is reached from either side of it
	if
		p.Z >= TrailRules.BAR_FRONT_Z
		and p.Z <= TrailRules.BAR_BACK_Z
		and p.X >= TrailRules.BAR_END_X
	then
		return "counter"
	end
	return if p.Z < (TrailRules.BAR_FRONT_Z + TrailRules.BAR_BACK_Z) / 2 then "lobby" else "back"
end

-- The two corners round the counter's open end: the lobby's, then the back's.
local function aisle(): (Vector3, Vector3)
	local x = TrailRules.BAR_END_X - TrailRules.BAR_CLEAR
	return Vector3.new(x, 0, TrailRules.BAR_FRONT_Z - TrailRules.BAR_CLEAR),
		Vector3.new(x, 0, TrailRules.BAR_BACK_Z + TrailRules.BAR_CLEAR)
end

-- True when the straight way from `a` to `b` (one in the lobby, one in the back) crosses the counter's line where
-- the counter stands, rather than past its open end.
local function crossesBar(a: Vector3, b: Vector3): boolean
	local mid = (TrailRules.BAR_FRONT_Z + TrailRules.BAR_BACK_Z) / 2
	local dz = b.Z - a.Z
	if math.abs(dz) < 1e-6 then
		return true
	end
	local x = a.X + (b.X - a.X) * (mid - a.Z) / dz
	return x > TrailRules.BAR_END_X - TrailRules.BAR_PASS
end

-- The corners of the guide from `from` to `to` (plot-local points of the walk-in room), feet first and the spot
-- last: the doorway when one end is in the street and the other inside, and the two aisle corners when one is in the
-- lobby side and the other behind the counter and the straight way would cross it. A walk that stays in one part of
-- the room, or in the street, is the two ends alone. Every corner is at `from`'s height.
function TrailRules.route(from: Vector3, to: Vector3): { Vector3 }
	local y = from.Y
	local function flat(p: Vector3): Vector3
		return Vector3.new(p.X, y, p.Z)
	end
	local points = { from }
	local a: string, b: string = TrailRules.room(from), TrailRules.room(to)
	-- the counter's top is reached from the side the other end is on (from the street, through the doorway)
	if a == "counter" then
		a = if b == "back" then "back" else "lobby"
	end
	if b == "counter" then
		b = if a == "back" then "back" else "lobby"
	end
	if a == b then
		table.insert(points, to)
		return points
	end
	local front, back = aisle()
	local door = flat(TrailRules.DOOR)
	-- the way in, ends switched for the way out, so both read the same
	local inward = a == "street" or (a == "lobby" and b == "back")
	local outer: string = if inward then a else b
	local inner: string = if inward then b else a
	local outerPoint = if inward then from else to
	local innerPoint = if inward then to else from
	local legs: { Vector3 } = {}
	local lobbyPoint = outerPoint
	if outer == "street" then
		table.insert(legs, door)
		lobbyPoint = door
	end
	if inner == "back" and crossesBar(lobbyPoint, innerPoint) then
		-- (Derek on dev, 2026-12-09) a player already beside the counter's end goes straight to the back corner,
		-- never back to the front one first
		if crossesBar(lobbyPoint, back) then
			table.insert(legs, flat(front))
		end
		table.insert(legs, flat(back))
	end
	if inward then
		for _, p in legs do
			table.insert(points, p)
		end
	else
		for i = #legs, 1, -1 do
			table.insert(points, legs[i])
		end
	end
	table.insert(points, to)
	return points
end

-- (trailRound) The path's samples kept on the floor. `heights` is the ground found under each sample, `toEnd` how far
-- each sample is from the path's end (along the path) and `floor` the floor the path starts on. A sample over a prop
-- (a counter top, a tub rim: more than STEP over the last floor sample) is lowered to that floor. Within END_REACH of
-- the end, the first prop sample cuts the path there, so the line stops at the edge of the prop it leads to (the tub)
-- rather than climbing over its rim, and it never comes closer than END_STOP to the end. Returns the height of each
-- kept sample, fewer than given when the end was cut; the first (the feet) is always kept.
TrailRules.END_REACH = 6 -- studs: about half the tub's length plus a step
TrailRules.END_STOP = 3.5 -- studs: (Derek, 2026-12-09: "just pointing outside it") the line always ends at least
-- this far short of the spot, outside a tub's rim (the tub is 6 by 4.6), even when no ray found the rim

function TrailRules.floorHeights(heights: { number }, toEnd: { number }, floor: number): { number }
	local out: { number } = {}
	local last = floor
	for i, h in heights do
		if i > 1 and toEnd[i] < TrailRules.END_STOP then
			break
		end
		if h > last + TrailRules.STEP then
			if i > 1 and toEnd[i] <= TrailRules.END_REACH then
				break
			end
			table.insert(out, last)
		else
			table.insert(out, h)
			last = h
		end
	end
	return out
end

return table.freeze(TrailRules)
