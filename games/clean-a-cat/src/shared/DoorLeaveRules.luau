--!strict
-- DoorLeaveRules: a waiting owner leaves the walk-in spa through its door (switch doorLeave, issue 3739). Derek
-- 2026-12-21: "make sitting customers stand up and walk out door then fade out not walk out through wall".
--
-- Before, an owner who left the lobby (their clean cat picked up, the wait given up, or pushed out by a newer one)
-- turned a quarter where they stood and walked off sideways through the front wall (CustomerLeave). With the switch
-- on, in the walk-in room (SpaLayout.inside), Spa/OwnerPickup has them stand up first (STAND_SECONDS, the seat let
-- go), then walk this path at SPEED and fade over the leg past the doorway:
--   1. straight out from where they stand, away from the front wall, to the lane LANE studs inside it (an owner
--      already deeper in the room keeps their depth), clear of the plants and the mascot's bed by the wall;
--   2. along the lane to level with the doorway (SpaLayout.DOOR_SPOT, which faces into the room);
--   3. through the doorway and OUT studs onto the street, fading from the doorway on.
-- Pure, so tests/specs/DoorLeaveRules.spec.luau covers it.
--
-- API
--   DoorLeaveRules.FLAG
--   DoorLeaveRules.path(from, door, inward) -> { Vector3 }   the points to walk through, all at `from`'s height
--   DoorLeaveRules.seconds(from, points) -> number    how long the walk takes
--   DoorLeaveRules.at(from, points, t) -> (Vector3, Vector3?, number)   where the walker is `t` seconds in, the
--                                                     way they face (flat unit, nil with no length) and how
--                                                     see-through they are (0 seen to 1 gone)
local DoorLeaveRules = {}

DoorLeaveRules.FLAG = "doorLeave"
DoorLeaveRules.LANE = 5 -- studs inside the front wall: the walk along the lobby
DoorLeaveRules.OUT = 5 -- studs past the doorway onto the street, where they are gone
DoorLeaveRules.SPEED = 4.5 -- studs a second, a calm walk out (CustomerPose swings the legs fully from 2.5)
DoorLeaveRules.STAND_SECONDS = 0.6 -- standing up from the seat before they set off (OwnerSit.EASE eases it)
DoorLeaveRules.LEAST_SECONDS = 0.8 -- a walk never snaps, however short

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- The walk from `from` out through the doorway at `door` (`into`: the way into the room, the doorway spot's
-- LookVector). The last point is OUT studs outside; the one before it the doorway. All at `from`'s height.
function DoorLeaveRules.path(from: Vector3, door: Vector3, into: Vector3): { Vector3 }
	local inward = flat(into)
	inward = if inward.Magnitude > 1e-4 then inward.Unit else Vector3.new(0, 0, 1)
	local height = from.Y
	local doorway = Vector3.new(door.X, height, door.Z)
	local offset = flat(from - doorway)
	local depth = offset:Dot(inward)
	local along = offset - inward * depth -- sideways from the doorway, along the wall
	local lane = math.max(depth, DoorLeaveRules.LANE)
	local points: { Vector3 } = {}
	local function add(point: Vector3)
		local last = if #points > 0 then points[#points] else from
		if flat(point - last).Magnitude > 0.05 then
			table.insert(points, point)
		end
	end
	add(doorway + along + inward * lane)
	add(doorway + inward * lane)
	table.insert(points, doorway) -- always kept: the fade starts here
	table.insert(points, doorway - inward * DoorLeaveRules.OUT)
	return points
end

local function length(from: Vector3, points: { Vector3 }, upto: number?): number
	local total, last = 0, from
	for index, point in points do
		if upto and index > upto then
			break
		end
		total += flat(point - last).Magnitude
		last = point
	end
	return total
end

function DoorLeaveRules.seconds(from: Vector3, points: { Vector3 }): number
	return math.max(length(from, points) / DoorLeaveRules.SPEED, DoorLeaveRules.LEAST_SECONDS)
end

function DoorLeaveRules.at(
	from: Vector3,
	points: { Vector3 },
	t: number
): (Vector3, Vector3?, number)
	local total = length(from, points)
	local seconds = DoorLeaveRules.seconds(from, points)
	local walked = total * math.clamp(if t == t then t / seconds else 1, 0, 1)
	-- the fade runs over the last leg: from the doorway (the point before the last) to the end
	local fadeFrom = length(from, points, #points - 1)
	local fadeOver = total - fadeFrom
	local seen = if fadeOver > 1e-4 then math.clamp((walked - fadeFrom) / fadeOver, 0, 1) else 1
	local last = from
	local facing: Vector3? = nil
	for _, point in points do
		local leg = flat(point - last)
		local size = leg.Magnitude
		if size > 1e-4 then
			facing = leg.Unit
			if walked <= size then
				return last + (point - last) * (walked / size), facing, seen
			end
			walked -= size
		end
		last = point
	end
	return last, facing, seen
end

return table.freeze(DoorLeaveRules)
