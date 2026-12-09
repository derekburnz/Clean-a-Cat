--!strict
-- HotelPlayRules: the guests' wander in the Cat Hotel's playroom (issues 2545 and 2546, switch hotelPlay; the room is
-- HotelRules.PLAY_AREA_ASSET). Derek, 2026-12-09: "a play area where the cats just wander from position to position,
-- making sure that it's not already taken from another cat, playing on like cat trees or sitting in a cat bed" and
-- "They can just check out at the front, and that's where you get your rewards".
--
-- The room has play spots (Attachments PLAY_PREFIX .. 1 to N, their kinds in the model's attribute KINDS_ATTRIBUTE)
-- and a check-out rug (OUT_PREFIX .. 1 to 8). HotelService keeps, per player, which guest holds which play spot: one
-- guest a spot, never two. A guest stays on its spot for a while (dwell), then takes a free spot that is not its own
-- and walks there (moveTime). A guest whose stay is over leaves its spot and waits on the check-out rug, in room
-- order, for the player to check it out at the front desk. Only where the cats stand: the stays, pay and rewards
-- are HotelRules' and do not change.
-- Pure, so tests/specs/HotelPlayRules.spec.luau covers it.

local HotelPlayRules = {}

HotelPlayRules.PLAY_ATTRIBUTE = "Play" -- on the room model: true for the playroom
HotelPlayRules.KINDS_ATTRIBUTE = "PlayKinds" -- on the room model: each play spot's kind, comma separated
HotelPlayRules.PLAY_PREFIX = "SpotHotelPlay"
HotelPlayRules.OUT_PREFIX = "SpotHotelOut"
HotelPlayRules.OUT_SPOTS = 8

-- Attributes on a guest model while it walks, for the client to draw the walk (HotelController): the move's number
-- (it changes each move), where it starts and ends, and how long it takes in seconds.
HotelPlayRules.MOVE_ATTRIBUTE = "PlayMove"
HotelPlayRules.FROM_ATTRIBUTE = "PlayFrom"
HotelPlayRules.TO_ATTRIBUTE = "PlayTo"
HotelPlayRules.TIME_ATTRIBUTE = "PlayTime"
HotelPlayRules.KIND_ATTRIBUTE = "PlayKind" -- the kind of the spot it is on or going to
HotelPlayRules.TAG = "CleanACat_HotelPlayGuest" -- on every playroom guest model, for the clients to find

HotelPlayRules.WALK_SPEED = 7 -- studs a second
HotelPlayRules.MIN_MOVE = 0.8 -- seconds
HotelPlayRules.MAX_MOVE = 4
-- How long a guest stays on a spot of each kind, in seconds: from the first number to the second.
HotelPlayRules.DWELL = table.freeze({
	bed = table.freeze({ 16, 28 }),
	tree = table.freeze({ 8, 16 }),
	tunnel = table.freeze({ 5, 10 }),
	bowl = table.freeze({ 6, 10 }),
	shelf = table.freeze({ 8, 16 }),
	perch = table.freeze({ 10, 18 }),
	condo = table.freeze({ 8, 14 }),
	toy = table.freeze({ 6, 12 }),
}) :: { [string]: { number } }
HotelPlayRules.DEFAULT_DWELL = table.freeze({ 6, 12 }) :: { number }

-- Who holds which play spot: spot number to the guest's key (its room, as a string, as in the save's stays).
export type Claims = { [number]: string }

-- The kinds read from the room's attribute: "bed,tree,..." to { "bed", "tree", ... }. Anything not a string is no
-- kinds; an empty name is "spot".
function HotelPlayRules.kinds(raw: unknown): { string }
	local out = {}
	if type(raw) ~= "string" then
		return out
	end
	for name in string.gmatch(raw .. ",", "([^,]*),") do
		table.insert(out, if name == "" then "spot" else name)
	end
	return out
end

-- The spot `key` holds in `claims`, or nil.
function HotelPlayRules.spotOf(claims: Claims, key: string): number?
	for spot, holder in claims do
		if holder == key then
			return spot
		end
	end
	return nil
end

-- Lets go of every spot `key` holds.
function HotelPlayRules.release(claims: Claims, key: string)
	for spot, holder in claims do
		if holder == key then
			claims[spot] = nil
		end
	end
end

-- The free spots out of `count`, leaving out `except` (the guest's own spot), in order.
function HotelPlayRules.free(claims: Claims, count: number, except: number?): { number }
	local out = {}
	for spot = 1, count do
		if claims[spot] == nil and spot ~= except then
			table.insert(out, spot)
		end
	end
	return out
end

-- Picks a free spot for `key` from `count` spots with `pick` in [0, 1), never its own and never one another guest
-- holds, and gives it the spot (letting go of its old one). nil, with nothing changed, when no other spot is free.
function HotelPlayRules.claim(claims: Claims, count: number, key: string, pick: number): number?
	local own = HotelPlayRules.spotOf(claims, key)
	local free = HotelPlayRules.free(claims, count, own)
	if #free == 0 then
		return nil
	end
	local at = math.clamp(math.floor(pick * #free) + 1, 1, #free)
	local spot = free[at]
	HotelPlayRules.release(claims, key)
	claims[spot] = key
	return spot
end

-- Lets go of the spots of guests not in `keep` (a stay that ended or was checked out) and of spots past `count`
-- (a smaller room). Returns how many it let go.
function HotelPlayRules.prune(claims: Claims, count: number, keep: { [string]: boolean }): number
	local gone = 0
	for spot, holder in claims do
		if spot > count or spot < 1 or not keep[holder] then
			claims[spot] = nil
			gone += 1
		end
	end
	return gone
end

-- How long a guest stays on a spot of `kind`, from `pick` in [0, 1).
function HotelPlayRules.dwell(kind: string?, pick: number): number
	local span = (kind and HotelPlayRules.DWELL[kind]) or HotelPlayRules.DEFAULT_DWELL
	return span[1] + (span[2] - span[1]) * math.clamp(pick, 0, 1)
end

-- How long the walk over `distance` studs takes, in seconds.
function HotelPlayRules.moveTime(distance: number): number
	return math.clamp(
		distance / HotelPlayRules.WALK_SPEED,
		HotelPlayRules.MIN_MOVE,
		HotelPlayRules.MAX_MOVE
	)
end

-- The check-out place for each ready guest: `ready` is the ready guests' rooms; the lowest room takes place 1, the
-- next place 2 and so on, up to `places`. A guest past the last place shares the last one.
function HotelPlayRules.outPlaces(ready: { number }, places: number): { [number]: number }
	local sorted = table.clone(ready)
	table.sort(sorted)
	local out = {}
	for i, room in sorted do
		out[room] = math.min(i, math.max(places, 1))
	end
	return out
end

-- How high the cat hops at the middle of a walk that climbs or drops `rise` studs: a little bob on the floor, more
-- for a climb.
function HotelPlayRules.hop(rise: number): number
	return 0.35 + 0.45 * math.abs(rise)
end

return HotelPlayRules
