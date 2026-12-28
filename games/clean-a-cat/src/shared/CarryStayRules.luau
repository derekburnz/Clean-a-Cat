--!strict
-- CarryStayRules: a player with a customer's cat in their arms stays in their own spa until the cat is in the tub or
-- back on the counter (switch carryStay, issue 4701; Derek 2026-12-25: "maybe not let players walk out of shop with
-- cats after spudds is done because I see certain players like this guy just walking around cluelessly with the cat
-- around the map"). The walk-in spa (SpaLayout.inside) has two ways out, the front doorway and the back door to the
-- Cat Hotel, and each gets a wall of this player's own while they carry. At a door they read LINE and the floor arrow
-- leads to their tub: after the tutorial no arrow shows on a carry (leadFirstOnly), so nothing told them where to go.
--
-- The walls stop only a player who is well inside the room. One who has a cat and stands in a doorway or outside
-- walks in freely and is held once inside. No cat in the arms, no walls: every end of a carry frees the player.
-- Suds, strays and visitors never carry this way (CarryRules.ATTRIBUTE), so they come and go as before. The map's
-- trips already refuse a player with a cat in their arms (TownMapRules.carried), and a reset puts them by their tub.
-- All places are in the plot's own frame. Pure, so tests/specs/CarryStayRules.spec.luau covers it.
local CarryStayRules = {}

CarryStayRules.FLAG = "carryStay"
CarryStayRules.LINE = "Put the cat in the tub first!"
CarryStayRules.ICON = "QuestWash" -- a cat in a bath (UI/HUD/Icons)
CarryStayRules.CHECK_SECONDS = 0.1 -- between looks, only while a cat is in the arms
CarryStayRules.AGAIN_SECONDS = 8 -- the line shows again at a door no sooner than this

-- The walk-in room: the walls' inner faces are at z -16 and 32 and x 25 either side (assets blender/plot.py).
CarryStayRules.HALF_WIDTH = 25
CarryStayRules.FRONT = -15.5 -- the front wall of the carry: half a stud before the glass doors' own wall
CarryStayRules.BACK = 31.5
CarryStayRules.THICK = 2
CarryStayRules.HEIGHT = 24
CarryStayRules.MARGIN = 1.2 -- studs clear of a wall before it turns solid, so it never pushes a body standing in it
CarryStayRules.OUT = 1 -- studs past a wall's face where the player counts as outside
CarryStayRules.FRONT_DOOR_X = -5 -- SpaLayout's SpotDoorWay
CarryStayRules.BACK_DOOR_X = 12 -- SpaLayout's SpotGardenDoor
CarryStayRules.DOOR_SIDE = 5.5 -- studs either side of a doorway's middle that count as at the door
CarryStayRules.DOOR_DEPTH = 2.5 -- and into the room from the wall's face
CarryStayRules.LEAVE = 2.5 -- studs further before the player has left the door again

export type Wall = { at: Vector3, size: Vector3 }

-- The two walls, across the whole front and the whole back.
function CarryStayRules.walls(): { Wall }
	local size =
		Vector3.new(CarryStayRules.HALF_WIDTH * 2, CarryStayRules.HEIGHT, CarryStayRules.THICK)
	local half = CarryStayRules.THICK / 2
	local y = CarryStayRules.HEIGHT / 2
	return {
		{ at = Vector3.new(0, y, CarryStayRules.FRONT - half), size = size },
		{ at = Vector3.new(0, y, CarryStayRules.BACK + half), size = size },
	}
end

-- Whether a player at `at` is out of the room, past a wall's face or a side wall.
function CarryStayRules.outside(at: Vector3): boolean
	return math.abs(at.X) > CarryStayRules.HALF_WIDTH
		or at.Z < CarryStayRules.FRONT - CarryStayRules.OUT
		or at.Z > CarryStayRules.BACK + CarryStayRules.OUT
end

-- Whether the walls are solid for a player at `at`: from well inside the room until they are outside it (`was`: they
-- are solid now).
function CarryStayRules.solid(at: Vector3, was: boolean): boolean
	if CarryStayRules.outside(at) then
		return false
	end
	return was
		or (
			at.Z >= CarryStayRules.FRONT + CarryStayRules.MARGIN
			and at.Z <= CarryStayRules.BACK - CarryStayRules.MARGIN
		)
end

-- Whether a player at `at` is at one of the doors, or already outside with the cat (`was`: they were a look ago).
function CarryStayRules.leaving(at: Vector3, was: boolean): boolean
	if CarryStayRules.outside(at) then
		return true
	end
	local more = if was then CarryStayRules.LEAVE else 0
	local side, depth = CarryStayRules.DOOR_SIDE + more, CarryStayRules.DOOR_DEPTH + more
	return (
		math.abs(at.X - CarryStayRules.FRONT_DOOR_X) <= side
		and at.Z <= CarryStayRules.FRONT + depth
	)
		or (
			math.abs(at.X - CarryStayRules.BACK_DOOR_X) <= side
			and at.Z >= CarryStayRules.BACK - depth
		)
end

-- Whether the line shows now; `saidAt` is when it last did.
function CarryStayRules.says(leaving: boolean, now: number, saidAt: number): boolean
	return leaving and now - saidAt >= CarryStayRules.AGAIN_SECONDS
end

return table.freeze(CarryStayRules)
