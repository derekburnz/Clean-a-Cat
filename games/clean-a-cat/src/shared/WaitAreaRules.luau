--!strict
-- WaitAreaRules: where the owners of cats being washed wait (switch waitLeft, issue 1867). Derek on dev, 2026-12-06:
-- "now when taking someones cat they move to the tip jar which is better but think of a better way for them to wait
-- maybe move to the left side of front, (where you could make an upgrade for chairs outside and have this be the
-- waiting area for pickup of cats while they are getting washed) because currently the people waiting for their cats
-- to be done stand inside customers waiting for their cat to be picked up, also move tip jar to the other side".
--
-- With the switch on, on the big spa's plot:
--   * an owner whose cat was taken walks to the waiting area left of the entrance (SpotWait1 to SPOTS, in front of
--     the Front Garden), clear of the line: a step back from the counter, along the front, then on to the spot;
--   * when the cat's wash is done the owner walks to the entrance (SpotPickup) and the cat walks out to them there,
--     through the door as it always did;
--   * (gone with the tip jar, issue 2311) the tip jar stood on the counter's far end from the entrance.
-- The small plot and the placeholder room have no waiting area: there the owner steps aside as before.
-- (switch waitSeats) The chairs are builds (BuildRules WaitSeats1 to 3, Model-Agent's CleanACat_Build_WaitSeats
-- models with Seat1.. attachments on their seats). Once one stands the owners wait at its seats, nearest the entrance
-- first: each stands just in front of their seat, facing the street as the seat does, until Motion-FX's sitting pose
-- reads SEAT_ATTRIBUTE. Never fewer wait than without seats: with two chairs a third owner stands beside them.
-- Pure, so tests/specs/WaitAreaRules.spec.luau covers it; Spa/OwnerPickup and SpaLayout use it.
local WaitAreaRules = {}

WaitAreaRules.FLAG = "waitLeft"
WaitAreaRules.SPOT_PREFIX = "SpotWait"
-- (switch spaInside, issue 1890) In the walk-in room the owners wait inside, so the standing places are the lobby's
-- (SpotLobbyWait1 to SPOTS, by the door, facing the wash floor) and the seats stand along the front wall. Everything
-- else about the wait is the same: the walk there, the seats and the pickup end.
WaitAreaRules.INSIDE_PREFIX = "SpotLobbyWait"
WaitAreaRules.SPOTS = 3 -- waiting spots, and so the most owners who wait at once
WaitAreaRules.PICKUP_SPOT = "SpotPickup" -- outside the entrance, facing in: where an owner meets their clean cat
WaitAreaRules.BACK = 2.6 -- studs an owner steps back from the counter before walking along the front
WaitAreaRules.SPEED = 6.5 -- studs a second (WalkRules.DEFAULT_SPEED)
WaitAreaRules.LEAST_SECONDS = 0.4 -- a walk never snaps, however short

WaitAreaRules.SEATS_FLAG = "waitSeats"
WaitAreaRules.SEATS_MODEL = "WaitSeats" -- the placed build's name starts with this (CatalogueRules: "<id>_<spot>")
WaitAreaRules.SEAT_PREFIX = "Seat" -- its seat attachments: Seat1 nearest the entrance
WaitAreaRules.SEAT_FRONT = 1.5 -- studs in front of a seat where its owner stands
WaitAreaRules.SEAT_ATTRIBUTE = "OwnerSeat" -- on a waiting owner's figure: their seat's place (Vector3), for a pose

-- (switch seatApart, issue 4636) Derek, 2026-12-25: "Certain customers in the waiting area are sitting inside each
-- other", "specifically on the bench upgrade area". A place was free by its number, so an owner still on it (their
-- clean cat coming back), the seats changing under seated owners (an upgrade, a helper hired) or no place left at all
-- put two on one spot. Now a place is free only when nobody is within CLEAR of it, wherever they stand; owners move to
-- the new seats when the seats change; and with every place held a newcomer stands in a second row (withRow) and
-- takes the first seat that comes free.
WaitAreaRules.APART_FLAG = "seatApart"
WaitAreaRules.CLEAR = 2.4 -- studs between two owners: the widest is 2.3, the seats are 2.7 apart
WaitAreaRules.ROW = 4.4 -- studs from the first row out to the second: past the carriers and the cats that come to them
WaitAreaRules.STEP = 2.9 -- studs sideways an owner moves straight along the row: one seat, never through a neighbour
WaitAreaRules.GET_UP = 1.6 -- seconds a place stays held after its owner sets off: up from the seat and a body clear

-- The most owners who wait at once with `seats` seats built: every seat, and never fewer than SPOTS.
function WaitAreaRules.most(seats: number): number
	local whole = if seats == seats then math.floor(seats) else 0
	return math.max(WaitAreaRules.SPOTS, whole)
end

-- The number in a seat attachment's name ("Seat3" is 3), or nil for any other name.
function WaitAreaRules.seatIndex(name: string): number?
	local digits = string.match(name, `^{WaitAreaRules.SEAT_PREFIX}(%d+)$`)
	return if digits then tonumber(digits) else nil
end

-- Where the owners wait with seats built: one place for each of WaitAreaRules.most, on the floor at height `floor`.
-- `seats` are the seats' places in order and `front` the way they face. An owner stands SEAT_FRONT in front of
-- their seat; past the last seat the row goes on at the seats' own step.
function WaitAreaRules.seatSpots(seats: { Vector3 }, front: Vector3, floor: number): { Vector3 }
	local out: { Vector3 } = {}
	local count = #seats
	if count == 0 then
		return out
	end
	local look = Vector3.new(front.X, 0, front.Z)
	look = if look.Magnitude > 1e-4 then look.Unit else Vector3.new(0, 0, -1)
	local function stand(seat: Vector3): Vector3
		return Vector3.new(seat.X, floor, seat.Z) + look * WaitAreaRules.SEAT_FRONT
	end
	for _, seat in seats do
		table.insert(out, stand(seat))
	end
	local last = out[count]
	local step = if count > 1 then last - out[count - 1] else Vector3.zero
	if step.Magnitude < 1e-4 then
		-- one seat only: the row goes on to the seat's right as it faces, 2.7 studs a place
		step = Vector3.new(-look.Z, 0, look.X) * 2.7
	end
	for extra = 1, WaitAreaRules.most(count) - count do
		table.insert(out, last + step * extra)
	end
	return out
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- (seatApart) `places` with the second row after them, one in front of each, ROW studs the way they face (`look`).
function WaitAreaRules.withRow(places: { Vector3 }, look: Vector3): { Vector3 }
	local out = table.clone(places)
	local ahead = flat(look)
	ahead = if ahead.Magnitude > 1e-4 then ahead.Unit else Vector3.new(0, 0, -1)
	for _, place in places do
		table.insert(out, place + ahead * WaitAreaRules.ROW)
	end
	return out
end

-- (seatApart) The place to take among the first `upto` of `places` (all without it): `first` when it is free, else
-- the lowest free one, nil when none is. Free: none of `held`, where the other owners are or go, is within CLEAR.
function WaitAreaRules.freePlace(
	places: { Vector3 },
	held: { Vector3 },
	first: number?,
	upto: number?
): number?
	local function free(index: number): boolean
		for _, at in held do
			if flat(at - places[index]).Magnitude < WaitAreaRules.CLEAR then
				return false
			end
		end
		return true
	end
	local last = math.min(upto or #places, #places)
	if first and first >= 1 and first <= last and free(first) then
		return first
	end
	for index = 1, last do
		if free(index) then
			return index
		end
	end
	return nil
end

-- (seatApart) The walk of an owner already in the waiting area from `from` to the place `to`, the row facing `look`:
-- one seat along they step straight over; further they go out to the second row first, never through a neighbour.
function WaitAreaRules.hop(from: Vector3, to: Vector3, look: Vector3): { Vector3 }
	local ahead = flat(look)
	ahead = if ahead.Magnitude > 1e-4 then ahead.Unit else Vector3.new(0, 0, -1)
	local offset = flat(from - to)
	local depth = offset:Dot(ahead)
	local side = offset - ahead * depth
	local lane = if side.Magnitude > WaitAreaRules.STEP
		then math.max(depth, WaitAreaRules.ROW)
		else depth
	local points: { Vector3 } = {}
	local last = offset
	for _, point in { side + ahead * lane, ahead * lane, Vector3.zero } do
		if (point - last).Magnitude > 0.05 then
			table.insert(points, to + point)
			last = point
		end
	end
	return points
end

-- The name of waiting spot `index` (1 first); past the last it is the last.
function WaitAreaRules.spotName(index: number, inside: boolean?): string
	local whole = if index == index then math.floor(index) else 1
	local prefix = if inside then WaitAreaRules.INSIDE_PREFIX else WaitAreaRules.SPOT_PREFIX
	return `{prefix}{math.clamp(whole, 1, WaitAreaRules.SPOTS)}`
end

-- The lowest waiting spot nobody holds, from the spots `taken` (index = true); nil when all are held. `most` is how
-- many there are (SPOTS without seats).
function WaitAreaRules.freeSpot(taken: { [number]: boolean }, most: number?): number?
	for index = 1, most or WaitAreaRules.SPOTS do
		if taken[index] ~= true then
			return index
		end
	end
	return nil
end

-- The walk from where an owner stands (`from`, facing `facing`: the counter) to `to`, clear of the line: back BACK
-- studs, along the front to level with `to`, then in. The points to walk through, the last one `to`. All at `to`'s
-- height.
function WaitAreaRules.path(from: Vector3, facing: Vector3, to: Vector3): { Vector3 }
	local look = Vector3.new(facing.X, 0, facing.Z)
	look = if look.Magnitude > 1e-4 then look.Unit else Vector3.new(0, 0, 1)
	local start = Vector3.new(from.X, to.Y, from.Z)
	local lane = start - look * WaitAreaRules.BACK
	-- level with `to` on the lane: `to` moved along the look direction onto the lane's line
	local level = to + look * (lane - to):Dot(look)
	local points = { lane }
	if (level - lane).Magnitude > 0.05 then
		table.insert(points, level)
	end
	if (to - level).Magnitude > 0.05 then
		table.insert(points, to)
	end
	return points
end

-- The length of the walk from `start` through `points`, in studs.
function WaitAreaRules.length(start: Vector3, points: { Vector3 }): number
	local total, last = 0, start
	for _, point in points do
		total += (point - last).Magnitude
		last = point
	end
	return total
end

function WaitAreaRules.seconds(start: Vector3, points: { Vector3 }): number
	return math.max(
		WaitAreaRules.length(start, points) / WaitAreaRules.SPEED,
		WaitAreaRules.LEAST_SECONDS
	)
end

-- Where the walker is `t` seconds into the walk and the way they face (a unit vector, flat): along the leg they are
-- on. Before the start it is `start`; after the end the last point, facing along the last leg. nil facing when the
-- walk has no length.
function WaitAreaRules.at(start: Vector3, points: { Vector3 }, t: number): (Vector3, Vector3?)
	local total = WaitAreaRules.length(start, points)
	local seconds = WaitAreaRules.seconds(start, points)
	local walked = total * math.clamp(if t == t then t / seconds else 1, 0, 1)
	local last = start
	local facing: Vector3? = nil
	for _, point in points do
		local leg = point - last
		local length = leg.Magnitude
		if length > 1e-4 then
			facing = Vector3.new(leg.X, 0, leg.Z).Unit
			if walked <= length then
				return last + leg * (walked / length), facing
			end
			walked -= length
		end
		last = point
	end
	return last, facing
end

return table.freeze(WaitAreaRules)
