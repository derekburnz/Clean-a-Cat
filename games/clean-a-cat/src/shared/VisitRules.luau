--!strict
-- VisitRules: visiting and the friend bonus (issue 520).
--   - Visiting (switch visiting): other players may walk into a spa; that is on for every new save (save.visiting),
--     and the spa's owner can turn it off. While it is off, a visitor found inside the spa is moved out to the
--     pavement in front of it, and stays out. A visitor can look and walk about, never wash, pick, take or block
--     anything: every spa action on the server acts only on the player's own spa.
--   - The friend bonus (switch friendBonus; tuning pay.friend): each of the player's Roblox friends in the same
--     server adds 10% to every cat they wash by hand, at most 30%, on the wash's total, shown on the HUD and as its own
--     recap line.
--     (switch closedAll, issue 4410) A closed spa is closed in the whole walk-in room and the Cat Hotel behind it, not
--     only in the first small spa's box.
--   - Walking in (switch visitSpas, issue 4692; Derek, 2026-12-25: "go into other peoples spa's and look around by
--     default not invisible barrier"): the invisible wall PlotController put round every other plot is gone, so a
--     spa with an owner is open to walk into. A spa nobody has stays shut: a solid piece stands in its doorways,
--     where its shut doors are, and whoever is still inside when the owner leaves is put out on the pavement.
--   - Put out (switch putOutView, issue 4914): whoever is put out faces the shut spa, and their camera turns behind them.
-- Pure, so tests/specs/VisitRules.spec.luau covers it; VisitService, PlotController and SpaService use it.

local VisitRules = {}

VisitRules.FLAG = "visiting"
VisitRules.FRIEND_FLAG = "friendBonus"
VisitRules.ALLOWED_ATTRIBUTE = "VisitorsAllowed" -- Player attribute: the owner's setting (nil while visiting is off)
VisitRules.FRIENDS_ATTRIBUTE = "FriendsHere" -- Player attribute: friends in the server (nil while friendBonus is off)

VisitRules.FRIEND_SHARE = 0.1 -- pay.friend: per friend in the server
VisitRules.FRIEND_MAX = 0.3 -- at most

-- The spa's inside, in the plot's own space (its pivot at the plot centre on the ground, street side -Z): from wall
-- to wall and from the front wall (the window seat and the sign, z -17) to the back. The pavement with the line's
-- outer mats and the street are outside.
VisitRules.INSIDE_MIN = Vector3.new(-16.5, -3, -17)
VisitRules.INSIDE_MAX = Vector3.new(16.5, 25, 13.5)
-- Where a visitor is put when the spa is closed to them: on the pavement in front, clear of the line's mats.
VisitRules.OUTSIDE = Vector3.new(4, 3.5, -24)

-- (switch closedAll, issue 4410) The walk-in room (SpaLayout.inside), wall to wall, and how far back a closed spa
-- reaches once its Cat Hotel is open: the hotel's rooms and playroom stand right behind the room.
VisitRules.CLOSED_FLAG = "closedAll"
VisitRules.ROOM_MIN = Vector3.new(-25, -3, -17)
VisitRules.ROOM_MAX = Vector3.new(25, 25, 33)
VisitRules.HOTEL_BACK = 58

-- (switch visitSpas, issue 4692)
VisitRules.WALK_IN_FLAG = "visitSpas"
VisitRules.OLD_WALK_IN_FLAG = "spaVisitors" -- every wall gone, the empty spas' too; visitSpas took its place
-- The walk-in room's two doorways, in the plot's own space: solid on each device while nobody has the spa. The front
-- one stands where the shut glass doors are drawn (plot.py: x -9 to -1 in the front wall, 9 studs high), the back one
-- in the hotel's doorway (SpotGardenDoor).
VisitRules.DOORWAYS = table.freeze({
	table.freeze({
		name = "Front",
		position = Vector3.new(-5, 5, -16.5),
		size = Vector3.new(8.2, 9.4, 1),
	}),
	table.freeze({
		name = "Back",
		position = Vector3.new(12, 5, 32.5),
		size = Vector3.new(6.2, 9.4, 1),
	}),
}) :: { { name: string, position: Vector3, size: Vector3 } }
-- How long after its owner left a spa is also cleared as far back as its Cat Hotel. Later only the room itself is, so
-- nobody walking past behind an empty spa is moved.
VisitRules.HOTEL_CLEAR_SECONDS = 5

-- (switch putOutView, issue 4914) Player attributes the server sets on a visitor it puts out: where they stand and
-- face, then the moment. The moment is new each time, so the same spot twice still tells the visitor's device.
VisitRules.PUT_OUT_FLAG = "putOutView"
VisitRules.PUT_OUT_TO = "PutOutTo"
VisitRules.PUT_OUT_AT = "PutOutAt"

-- What keeps this player out of a plot on their own device: "none"; "doors", only its doorways are solid; or "ring",
-- the invisible wall all round it. `mine` their own plot, `taken` somebody has it, `room` the walk-in plots stand.
function VisitRules.barrier(
	isOn: (string) -> boolean,
	mine: boolean,
	taken: boolean,
	room: boolean
): "none" | "doors" | "ring"
	if mine then
		return "none"
	end
	if isOn(VisitRules.WALK_IN_FLAG) then
		if taken then
			return "none"
		end
		return if room then "doors" else "ring"
	end
	return if isOn(VisitRules.OLD_WALK_IN_FLAG) then "none" else "ring"
end

-- Whether someone at `point` (in the plot's own space) has to be put out of a spa nobody has, `since` seconds after
-- its owner left (nil: it had none on this server yet).
function VisitRules.leftInside(point: Vector3, room: boolean, since: number?): boolean
	local hotel = since ~= nil and since < VisitRules.HOTEL_CLEAR_SECONDS
	return VisitRules.inside(point, room, hotel)
end

-- (putOutView) Where a visitor put out of the plot at `pivot` stands: on the pavement, facing the shut spa, so the camera
-- behind them is on the street side.
function VisitRules.outside(pivot: CFrame): CFrame
	return pivot * CFrame.new(VisitRules.OUTSIDE) * CFrame.Angles(0, math.pi, 0)
end

-- The share friends add: 10% each, at most 30%; 0 with none.
function VisitRules.friendShare(friends: number): number
	if friends ~= friends or friends <= 0 then
		return 0
	end
	return math.min(math.floor(friends) * VisitRules.FRIEND_SHARE, VisitRules.FRIEND_MAX)
end

-- The coins friends add on a hand wash's total of `coins`.
function VisitRules.friendExtra(coins: number, friends: number): number
	return math.max(0, math.floor(coins * VisitRules.friendShare(friends) + 0.5))
end

-- Whether `point` (in the plot's own space) is inside the spa: the first small spa's box, or the walk-in room when
-- `room`, with the Cat Hotel behind it when `hotel`.
function VisitRules.inside(point: Vector3, room: boolean?, hotel: boolean?): boolean
	local low = if room then VisitRules.ROOM_MIN else VisitRules.INSIDE_MIN
	local high = if room then VisitRules.ROOM_MAX else VisitRules.INSIDE_MAX
	local back = if room and hotel then VisitRules.HOTEL_BACK else high.Z
	return point.X >= low.X
		and point.X <= high.X
		and point.Y >= low.Y
		and point.Y <= high.Y
		and point.Z >= low.Z
		and point.Z <= back
end

-- The setting from a client: true or false, or nil for anything else.
function VisitRules.cleanSetting(raw: unknown): boolean?
	if raw == true or raw == false then
		return raw
	end
	return nil
end

return table.freeze(VisitRules)
