--!strict
-- HelperReturnRules: a helper carries the clean cat to the customer waiting for it (switch helperHandOver, issue 3344).
-- Derek on live, 2026-12-16: "helpers retrun cats to counter instead of customers waiting".
--
-- With helperWait a helper's customer waits in the lobby's waiting area (Spa/OwnerPickup), but the server only knew
-- where the cat was picked up, so the helper carried the clean cat back to the counter and the cat then appeared in
-- the carrier with nobody bringing it. The waiting customer is a copy on the owner's device only, so the device
-- reports which waiting place they took (ReportHelperOwnerSeat: a place number, 0 when they gave up). The server works
-- the position out itself from the plot (ownerAt, seatsIn) and walks the helper there round the counter's open end
-- (route). Walk-in spa only; with nobody waiting the helper goes to the counter as before.
--
-- The walk to the lobby is longer than the one to the counter. So a helper's pay per hour does not drop, the extra
-- seconds come off that helper's next wash (shorten), never more than OWED_SHARE of it.
-- Pure apart from seatsIn, which reads a plot's placed builds; specs in tests/specs/HelperReturnRules.spec.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HelperFetchRules = require(Shared:WaitForChild("HelperFetchRules"))
local TrailRules = require(Shared:WaitForChild("TrailRules"))
local WaitAreaRules = require(Shared:WaitForChild("WaitAreaRules"))

local HelperReturnRules = {}

HelperReturnRules.FLAG = "helperHandOver"
HelperReturnRules.REMOTE = "ReportHelperOwnerSeat"
HelperReturnRules.MAX_SPOT = 12 -- the most waiting places a report may name (WaitAreaRules.most with a long seat row)
-- studs kept between a helper's middle and the counter's end and faces on the way round: the counter's own
-- BAR_CLEAR (2.8) is for a floor line, and a helper is 2 studs wide, so 1 stud stays clear of their side
HelperReturnRules.CLEAR = TrailRules.BAR_CLEAR
HelperReturnRules.OWED_SHARE = 0.5 -- at most this share of a wash is taken off for walks owed

-- A report's place number: a whole number 0 to MAX_SPOT, or nil for anything else. 0 means nobody waits.
function HelperReturnRules.spotOf(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw % 1 ~= 0 then
		return nil
	end
	if raw < 0 or raw > HelperReturnRules.MAX_SPOT then
		return nil
	end
	return raw
end

-- The seats of the WaitSeats build in `placed` (a plot's CatalogueRules.FOLDER): each seat's place in order (Seat1
-- first) and the build's frame, or none when nothing is built. OwnerPickup and WorkerService read the same seats.
function HelperReturnRules.seatsIn(placed: Instance?): ({ Vector3 }, CFrame?)
	local none: { Vector3 } = {}
	if placed == nil then
		return none, nil
	end
	for _, build in placed:GetChildren() do
		if
			build:IsA("Model")
			and string.sub(build.Name, 1, #WaitAreaRules.SEATS_MODEL)
				== WaitAreaRules.SEATS_MODEL
		then
			local found: { { index: number, at: Vector3 } } = {}
			for _, child in build:GetDescendants() do
				local index = if child:IsA("Attachment")
					then WaitAreaRules.seatIndex(child.Name)
					else nil
				if index then
					table.insert(found, { index = index, at = (child :: Attachment).WorldPosition })
				end
			end
			if #found > 0 then
				table.sort(
					found,
					function(a: { index: number, at: Vector3 }, b: { index: number, at: Vector3 })
						return a.index < b.index
					end
				)
				local seats: { Vector3 } = {}
				for _, seat in found do
					table.insert(seats, seat.at)
				end
				return seats, (build :: Model):GetPivot()
			end
		end
	end
	return none, nil
end

-- Where the owner at waiting place `spot` stands, as OwnerPickup puts them: `spotAt` is the waiting spot's own place
-- (SpaLayout's SpotLobbyWait<spot>), `seats` and `facing` the built seats and the way they face (none: no seats).
-- `apart` (seatApart): with the second row after the first.
function HelperReturnRules.ownerAt(
	spot: number,
	spotAt: Vector3,
	seats: { Vector3 },
	facing: Vector3?,
	apart: boolean?
): Vector3
	if facing == nil or #seats == 0 then
		return spotAt
	end
	local places = WaitAreaRules.seatSpots(seats, facing, spotAt.Y)
	if apart then
		places = WaitAreaRules.withRow(places, facing)
	end
	return places[math.clamp(spot, 1, #places)]
end

-- (plot frame) The way from a helper's stand at `from`, behind the counter, to an owner at `owner` in the lobby: out
-- to the cross aisle and down the lane (`aisle`, as the fetch walks), along behind the counter to past its open end,
-- round it and out to the owner. Returns the corners and the stop, HelperFetchRules.SHORT_OF in front of the owner,
-- all at `from`'s height. Both corners round the end are always walked: a straight leg from one of them can clip the
-- counter's corner. A stand that is not behind the counter, or an owner who is not in the lobby: a straight line.
function HelperReturnRules.route(
	from: Vector3,
	owner: Vector3,
	aisle: HelperFetchRules.Aisle?
): ({ Vector3 }, Vector3)
	local y = from.Y
	if TrailRules.room(from) ~= "back" or TrailRules.room(owner) ~= "lobby" then
		return {}, HelperFetchRules.stopFor(from, owner)
	end
	local endX = TrailRules.BAR_END_X - HelperReturnRules.CLEAR
	local backZ = TrailRules.BAR_BACK_Z + HelperReturnRules.CLEAR
	local frontZ = TrailRules.BAR_FRONT_Z - HelperReturnRules.CLEAR
	local wanted: { Vector3 } = {}
	if aisle then
		table.insert(wanted, Vector3.new(from.X, y, aisle.front))
		table.insert(wanted, Vector3.new(aisle.lane, y, aisle.front))
		table.insert(wanted, Vector3.new(aisle.lane, y, backZ))
	end
	table.insert(wanted, Vector3.new(endX, y, backZ))
	local front = Vector3.new(endX, y, frontZ)
	table.insert(wanted, front)
	local stop = HelperFetchRules.stopFor(front, Vector3.new(owner.X, y, owner.Z))
	local corners: { Vector3 } = {}
	local last = from
	for _, point in wanted do
		if (point - last).Magnitude > 0.05 and (point - stop).Magnitude > 0.05 then
			table.insert(corners, point)
			last = point
		end
	end
	return corners, stop
end

-- route for world positions on the plot `frame` (HelperFetchRules.Frame), `aisle` in that plot's frame: worked out in
-- the plot's frame and turned back, so the corners and the stop are world positions.
function HelperReturnRules.routeOn(
	frame: HelperFetchRules.Frame,
	from: Vector3,
	owner: Vector3,
	aisle: HelperFetchRules.Aisle?
): ({ Vector3 }, Vector3)
	local via, stop = HelperReturnRules.route(
		HelperFetchRules.toPlot(frame, from),
		HelperFetchRules.toPlot(frame, owner),
		aisle
	)
	local corners: { Vector3 } = {}
	for _, corner in via do
		table.insert(corners, HelperFetchRules.toWorld(frame, corner))
	end
	return corners, HelperFetchRules.toWorld(frame, stop)
end

-- A wash of `seconds` with `owed` walk seconds still owed: the seconds it takes now and what stays owed. At most
-- OWED_SHARE of the wash comes off.
function HelperReturnRules.shorten(seconds: number, owed: number): (number, number)
	local due = if owed == owed then math.max(owed, 0) else 0
	local off = math.min(due, seconds * HelperReturnRules.OWED_SHARE)
	return seconds - off, due - off
end

return table.freeze(HelperReturnRules)
