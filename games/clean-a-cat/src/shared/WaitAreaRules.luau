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
--   * the tip jar stands on the counter's far end from the entrance (JAR_SHIFT, SpaLayout).
-- The small plot and the placeholder room have no waiting area: there the owner steps aside as before.
-- The chairs are Model-Agent's and a later build; an owner stands until then.
-- Pure, so tests/specs/WaitAreaRules.spec.luau covers it; Spa/OwnerPickup and SpaLayout use it.
local WaitAreaRules = {}

WaitAreaRules.FLAG = "waitLeft"
WaitAreaRules.SPOT_PREFIX = "SpotWait"
WaitAreaRules.SPOTS = 3 -- waiting spots, and so the most owners who wait at once
WaitAreaRules.PICKUP_SPOT = "SpotPickup" -- outside the entrance, facing in: where an owner meets their clean cat
WaitAreaRules.BACK = 2.6 -- studs an owner steps back from the counter before walking along the front
WaitAreaRules.SPEED = 6.5 -- studs a second (WalkRules.DEFAULT_SPEED)
WaitAreaRules.LEAST_SECONDS = 0.4 -- a walk never snaps, however short
-- How far the tip jar moves along the counter, in the plot's frame: from the entrance end (1.5, 3.3, -15.0) to
-- (20.9, 3.3, -16.6) on the far end. Model-Agent's spot, measured on the built plot: the counter top runs x 0.79 to
-- 21.61, and there the jar (1.04 wide) clears place 6's crate by 0.26 and the desk bell by 0.9.
WaitAreaRules.JAR_SPOT = "SpotTipJar"
WaitAreaRules.JAR_SHIFT = Vector3.new(19.4, 0, -1.6)

-- The name of waiting spot `index` (1 first); past the last it is the last.
function WaitAreaRules.spotName(index: number): string
	local whole = if index == index then math.floor(index) else 1
	return `{WaitAreaRules.SPOT_PREFIX}{math.clamp(whole, 1, WaitAreaRules.SPOTS)}`
end

-- The lowest waiting spot nobody holds, from the spots `taken` (index = true); nil when all are held.
function WaitAreaRules.freeSpot(taken: { [number]: boolean }): number?
	for index = 1, WaitAreaRules.SPOTS do
		if taken[index] ~= true then
			return index
		end
	end
	return nil
end

-- How far the tip jar's spot moves for the switch reader `isOn` on a plot that is `big`.
function WaitAreaRules.jarShift(name: string, on: boolean, big: boolean): Vector3
	if on and big and name == WaitAreaRules.JAR_SPOT then
		return WaitAreaRules.JAR_SHIFT
	end
	return Vector3.zero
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
