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

-- (switch trailShort, issue 4627; Derek 2026-12-25: "Sometimes the arrow chooses the weirdest pathing") The way above
-- took everything past the back wall for the street, so the back door (z 32.5) and the Cat Hotel behind it were
-- reached through the front door: from the wash floor out to the entrance and back again. shortWay knows the hotel as
-- a room of its own behind the back door, and takes the counter's real open end (`barEnd`), which with the wall
-- counter moves out a place at a time.
TrailRules.SHORT_FLAG = "trailShort"
TrailRules.FRONT_DOOR = Vector3.new(-5, 0, -16.5) -- the middle of the front doorway, inside the wall's thickness
TrailRules.BACK_DOOR = Vector3.new(12, 0, 32.5) -- SpaLayout's SpotGardenDoor, the way into the hotel
TrailRules.HOTEL_BACK_Z = 58.5 -- the longest hotel's far wall (CleanACat_Area_HotelPlay)
TrailRules.WALL_BAR_X = 24 -- (counterWall) the wall counter starts here, its check-in place first
TrailRules.WALL_BAR_PLACE = 4.2 -- studs a place, the check-in place too (SpaLayout.WALL_SPOTS)
TrailRules.GAP_PASS = 0.5 -- studs: BAR_PASS for a way that starts or ends in the gap beside the counter's open end
TrailRules.CORNER_SKIP = 1 -- studs: a doorway this close to either end of the way is that end, not a corner

-- The wall counter's open end with `places` places standing after the check-in place.
function TrailRules.wallBarEnd(places: number): number
	return TrailRules.WALL_BAR_X - TrailRules.WALL_BAR_PLACE * (places + 1)
end

-- The rooms in the order a player walks through them: 1 the street, 2 the lobby, 3 the wash floor, 4 the hotel.
-- `other` is the way's other end: the counter's top is reached from the side that end is on.
local function roomOrder(p: Vector3, other: Vector3, barEnd: number): number
	local mid = (TrailRules.BAR_FRONT_Z + TrailRules.BAR_BACK_Z) / 2
	if math.abs(p.X) > TrailRules.SIDE_WALL_X or p.Z < TrailRules.FRONT_WALL_Z then
		return 1
	elseif p.Z > TrailRules.BACK_WALL_Z then
		return if p.Z <= TrailRules.HOTEL_BACK_Z then 4 else 1
	elseif p.Z >= TrailRules.BAR_FRONT_Z and p.Z <= TrailRules.BAR_BACK_Z and p.X >= barEnd then
		return if other.Z < mid then 2 else 3
	end
	return if p.Z < mid then 2 else 3
end

-- True when the straight way from `a` to `b` comes closer than BAR_PASS to the counter's open end, or crosses the
-- counter, anywhere between its two faces.
local function meetsBar(a: Vector3, b: Vector3, barEnd: number): boolean
	local dz = b.Z - a.Z
	if math.abs(dz) < 1e-6 then
		return true
	end
	local function xAt(z: number): number
		return a.X + (b.X - a.X) * math.clamp((z - a.Z) / dz, 0, 1)
	end
	-- someone already standing in the gap beside the open end walks on from there: no bend to win back the clearance
	local function inGap(p: Vector3): boolean
		return p.Z > TrailRules.BAR_FRONT_Z and p.Z < TrailRules.BAR_BACK_Z
	end
	local keep = if inGap(a) or inGap(b) then TrailRules.GAP_PASS else TrailRules.BAR_PASS
	return math.max(xAt(TrailRules.BAR_FRONT_Z), xAt(TrailRules.BAR_BACK_Z)) > barEnd - keep
end

-- The corners from `front` (the lobby's side) to `back` (the wash floor's side) round the counter's open end: none
-- when the straight way is clear, one when one is enough (the shorter of the two), else both.
local function roundBar(front: Vector3, back: Vector3, barEnd: number): { Vector3 }
	if not meetsBar(front, back, barEnd) then
		return {}
	end
	local x = barEnd - TrailRules.BAR_CLEAR
	local lobby = Vector3.new(x, 0, TrailRules.BAR_FRONT_Z - TrailRules.BAR_CLEAR)
	local wash = Vector3.new(x, 0, TrailRules.BAR_BACK_Z + TrailRules.BAR_CLEAR)
	local function length(corner: Vector3): number
		return Vector3.new(corner.X - front.X, 0, corner.Z - front.Z).Magnitude
			+ Vector3.new(back.X - corner.X, 0, back.Z - corner.Z).Magnitude
	end
	local byLobby = not meetsBar(lobby, back, barEnd)
	local byWash = not meetsBar(front, wash, barEnd)
	if byLobby and byWash then
		return { if length(lobby) < length(wash) then lobby else wash }
	elseif byLobby then
		return { lobby }
	elseif byWash then
		return { wash }
	end
	return { lobby, wash }
end

-- route with trailShort: the corners from `from` to `to` (plot-local points of the walk-in room), feet first and the
-- spot last, through the front door, round the counter and through the back door, each only when it lies between the
-- two ends. `barEnd` is the counter's open end now. Every corner is at `from`'s height.
function TrailRules.shortWay(from: Vector3, to: Vector3, barEnd: number): { Vector3 }
	local a, b = roomOrder(from, to, barEnd), roomOrder(to, from, barEnd)
	-- worked out from the street's side inward, and turned round for a way out
	local inward = a <= b
	local outer, inner = if inward then from else to, if inward then to else from
	local first, last = math.min(a, b), math.max(a, b)
	local corners: { Vector3 } = {}
	local front, back = outer, inner
	if first == 1 and last > 1 then
		front = TrailRules.FRONT_DOOR
		table.insert(corners, front)
	end
	if last == 4 and first < 4 then
		back = TrailRules.BACK_DOOR
	end
	if first <= 2 and last >= 3 then
		for _, corner in roundBar(front, back, barEnd) do
			table.insert(corners, corner)
		end
	end
	if last == 4 and first < 4 then
		table.insert(corners, back)
	end
	local points = { from }
	for i = 1, #corners do
		local c = corners[if inward then i else #corners + 1 - i]
		local p = Vector3.new(c.X, from.Y, c.Z)
		local toStart = Vector3.new(p.X - from.X, 0, p.Z - from.Z).Magnitude
		local toEnd = Vector3.new(p.X - to.X, 0, p.Z - to.Z).Magnitude
		if math.min(toStart, toEnd) > TrailRules.CORNER_SKIP then
			table.insert(points, p)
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
