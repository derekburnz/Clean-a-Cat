--!strict
-- WalkRules: how a customer at the door walks to their mat (switch townsfolk, #446). The server places each of
-- Model-Agent's townsfolk where it comes from (its old mat, or the pavement for a new customer) and marks it with
-- its mat (TO_ATTRIBUTE) and when it sets off (AT_ATTRIBUTE, server time); one already on its mat has neither. Each
-- client then walks it there (CustomerWalkController), so nothing jumps on any screen:
-- a new customer in from the pavement, the rest up one mat after a serve. A figure whose WalkAt changes walks again
-- from where it stands (FigureService redraws a line in place under the switch lineReuse). This moves only the whole customer; the
-- legs, arms and the look round on arrival are Motion-FX's (Effects/CustomerMotion, switch customerWalk), read from
-- that movement. Pure, so tests/specs/WalkRules.spec.luau covers the numbers.
local WalkRules = {}

WalkRules.TAG = "CleanACatCustomer" -- CollectionService tag on every townsfolk customer the server draws
WalkRules.TO_ATTRIBUTE = "WalkTo" -- CFrame: the mat the walk ends on; the figure's pivot as drawn is where it starts
WalkRules.AT_ATTRIBUTE = "WalkAt" -- number: Workspace:GetServerTimeNow() when the walk starts; a new customer walking
-- in from the pavement (FILE_ATTRIBUTE) is hidden before it, one stepping up stands where they are until then
WalkRules.FILE_ATTRIBUTE = "WalkFile" -- true on a new customer walking in from the pavement in single file
WalkRules.STREET_PLACE = 5 -- a new customer starts at the line's fifth place, past the last mat on the pavement
WalkRules.FILE_GAP = 0.7 -- seconds between new customers walking in together, so they come in single file
WalkRules.DEFAULT_SPEED = 6.5 -- studs a second when the model has no WalkSpeed
WalkRules.TURN_SECONDS = 0.3 -- a customer walking in turns to face the door over the last of the walk

-- Seconds the walk of `distance` studs takes at `speed`.
function WalkRules.duration(distance: number, speed: number?): number
	local pace = if speed and speed > 0 then speed else WalkRules.DEFAULT_SPEED
	return math.max(distance, 0) / pace
end

-- How far along the walk is, 0 to 1, `elapsed` seconds after it starts. Nil before it starts.
function WalkRules.progress(elapsed: number, duration: number): number?
	if elapsed < 0 then
		return nil
	end
	if duration <= 0 then
		return 1
	end
	return math.min(elapsed / duration, 1)
end

-- Whether a walk from `from` to `to` goes the way the mat there faces (`look`, its LookVector), so the customer turns
-- to walk it. A step back (after a pick) is walked facing the door.
function WalkRules.facesTravel(from: Vector3, to: Vector3, look: Vector3): boolean
	local travel = to - from
	local flat = Vector3.new(travel.X, 0, travel.Z)
	return flat.Magnitude > 0.05 and flat:Dot(look) > 0
end

-- Switch walkTurn (issue 1507, Derek 2026-12-02: customers "phasing sideways when moving in line and walking away ...
-- everyone is moving diagonally"). As Cat Cafe's Mover does, a customer faces the way they walk: any walk of SIDESTEP
-- studs or more is walked facing its travel, whatever way the mat faces (stepping up one counter place is a walk
-- across the mat's facing, and was a sideways slide). They turn to the travel as they set off and to the mat's facing
-- as they arrive, each over TURN_SECONDS, and the walk eases in and out over those turns, so nobody slides while
-- turning. The walk still ends at the same server time.
WalkRules.TURN_FLAG = "walkTurn"
WalkRules.SIDESTEP = 1.2 -- studs: a shorter move is a shuffle, taken facing the mat's way

function WalkRules.turnsToWalk(from: Vector3, to: Vector3): boolean
	return Vector3.new(to.X - from.X, 0, to.Z - from.Z).Magnitude >= WalkRules.SIDESTEP
end

local function smooth(u: number): number
	local t = math.clamp(u, 0, 1)
	return t * t * (3 - 2 * t)
end

-- How far round each turn is `elapsed` seconds into a walk of `duration`: (to the travel, to the mat's facing), each
-- 0 to 1. A walk shorter than two turns splits its time between them.
function WalkRules.turns(elapsed: number, duration: number): (number, number)
	local turn = math.min(WalkRules.TURN_SECONDS, duration / 2)
	if turn <= 0 then
		return 1, 1
	end
	return smooth(elapsed / turn), smooth(1 - (duration - elapsed) / turn)
end

-- The walk's place (0 to 1 of the way) at `progress` (0 to 1 of its time): speeding up over the first turn, steady,
-- slowing over the last, and there at the same moment as the plain walk.
function WalkRules.eased(progress: number, duration: number): number
	local p = math.clamp(progress, 0, 1)
	if duration <= 0 then
		return p
	end
	local f = math.min(WalkRules.TURN_SECONDS / duration, 0.5)
	if f <= 0 then
		return p
	end
	local pace = 1 / (1 - f)
	if p < f then
		return p * p / (2 * f) * pace
	elseif p > 1 - f then
		return 1 - (1 - p) * (1 - p) / (2 * f) * pace
	end
	return (p - f / 2) * pace
end

-- Switch walkAround (issue 1723, Derek 2026-12-04: "customer when coming into line should walk around other customers
-- to their spot not through the other customer models", and "make it the same with leaving"). A walk is a straight
-- line from where the customer stands to their spot, so a new customer coming in from the pavement, or one stepping
-- past others, went through whoever stood on that line. With the switch on, a walk whose line passes within CLEAR
-- studs of a standing customer bows out to one side, level with the first customer it passes until the last, and
-- back in: one smooth path, no stops. It bows behind the line (`away`, the way the customers' backs point), never
-- between a customer and the counter. The walk ends at the same server time, so it is walked a little faster.
WalkRules.AROUND_FLAG = "walkAround"
WalkRules.CLEAR = 2.2 -- studs between a walker's middle and a standing customer's middle (a body is about 2 wide)
WalkRules.BOW_MAX = 4.5 -- studs: the most a walk bows out
WalkRules.BOW_RAMP = 3 -- studs of walk over which the bow swings out, and back in
WalkRules.BOW_LEAD = 1.1 -- studs before the first customer passed (and after the last) the bow is already full out
WalkRules.END_ROOM = 0.5 -- studs: a customer this near the walk's start or end is not one it passes

-- A walk's bow: `side` (a flat unit vector across the walk) times `amount` studs, swinging out between the shares
-- `out` and `first` of the walk, full until `last`, and back in by `back`.
export type Bow = {
	side: Vector3,
	amount: number,
	out: number,
	first: number,
	last: number,
	back: number,
}

-- The bow of a walk from `from` to `to` past the customers standing at `others`, or nil when its line is clear (or
-- it is only a shuffle). `away` is the way to bow when the walk allows it (behind the line); a walk straight along
-- `away` bows to the side that needs less.
function WalkRules.bow(from: Vector3, to: Vector3, others: { Vector3 }, away: Vector3?): Bow?
	local travel = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local length = travel.Magnitude
	if length < WalkRules.SIDESTEP then
		return nil
	end
	local along = travel / length
	local right = Vector3.new(-along.Z, 0, along.X)
	local first: number = math.huge
	local last: number = -math.huge
	local needRight, needLeft = 0, 0 -- studs to bow to pass every customer on that side
	for _, other in others do
		local rel = Vector3.new(other.X - from.X, 0, other.Z - from.Z)
		local at = rel:Dot(along)
		local off = rel:Dot(right)
		if
			at > WalkRules.END_ROOM
			and at < length - WalkRules.END_ROOM
			and math.abs(off) < WalkRules.CLEAR
		then
			if at < first then
				first = at
			end
			if at > last then
				last = at
			end
			needRight = math.max(needRight, WalkRules.CLEAR + off)
			needLeft = math.max(needLeft, WalkRules.CLEAR - off)
		end
	end
	if last < first then
		return nil
	end
	local lean = if away then away:Dot(right) else 0
	local toRight: boolean
	if math.abs(lean) > 0.2 then
		toRight = lean > 0
	else
		toRight = needRight <= needLeft
	end
	-- full out BOW_LEAD before the first customer passed and after the last, with BOW_RAMP to swing out and back in;
	-- near the walk's ends the swing is shorter, but never a jump (a stud, or what there is)
	local lead, ramp = WalkRules.BOW_LEAD, WalkRules.BOW_RAMP
	local out = math.max(0, first - lead - ramp)
	local back = math.min(length, last + lead + ramp)
	return {
		side = if toRight then right else -right,
		amount = math.min(if toRight then needRight else needLeft, WalkRules.BOW_MAX),
		out = out / length,
		first = math.max(first - lead, out + math.min(1, first)) / length,
		last = math.min(last + lead, back - math.min(1, length - last)) / length,
		back = back / length,
	}
end

-- How far out the bow is, in studs, at `share` (0 to 1) of the walk.
function WalkRules.bowAt(bow: Bow, share: number): number
	if share <= bow.out or share >= bow.back then
		return 0
	end
	if share < bow.first then
		return bow.amount * smooth((share - bow.out) / (bow.first - bow.out))
	end
	if share <= bow.last or bow.back <= bow.last then
		return bow.amount
	end
	return bow.amount * smooth((bow.back - share) / (bow.back - bow.last))
end

-- Where the walk from `from` to `to` is at `share` of the way: on the line, or out on its bow.
function WalkRules.along(from: Vector3, to: Vector3, bow: Bow?, share: number): Vector3
	local spot = from:Lerp(to, share)
	if bow == nil then
		return spot
	end
	return spot + bow.side * WalkRules.bowAt(bow, share)
end

-- (walkAround) The way out for a leaving customer standing at `at`: `side` (the quarter turn they take today) while
-- nobody stands within CLEAR of the first OUT_REACH studs that way, else `back` (straight away from the counter,
-- where no line stands). Both are flat unit vectors.
-- (switch spaInside, issue 1890) The walk-in spa has one door, so a walk from the street to a counter place inside
-- (or back out) goes through it: the server puts the doorway on the figure as VIA_ATTRIBUTE and the walk is then two
-- straight legs, from the start to the doorway and on to the end, over the time the whole path takes. A walk with a
-- doorway on it is never bowed round the line: the doorway is only as wide as the door.
WalkRules.VIA_ATTRIBUTE = "WalkVia" -- Vector3: a point the walk goes through, or no attribute for a straight walk

-- The doorway for a walk from `from` to `to`, or nil when both ends are on the same side of the wall the door is in.
-- `door` is the doorway's floor and `through` the way the door faces (its wall's normal, flattened here).
function WalkRules.doorVia(from: Vector3, to: Vector3, door: Vector3, through: Vector3): Vector3?
	local flat = Vector3.new(through.X, 0, through.Z)
	if flat.Magnitude < 1e-4 then
		return nil
	end
	local normal = flat.Unit
	local before = (from - door):Dot(normal)
	local after = (to - door):Dot(normal)
	if before * after >= 0 then
		return nil -- the same side of the wall, or one end in the doorway itself
	end
	return door
end

-- How far a walk from `from` through `via` to `to` is, on the flat.
function WalkRules.viaDistance(from: Vector3, via: Vector3, to: Vector3): number
	local function flat(a: Vector3, b: Vector3): number
		return Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
	end
	return flat(from, via) + flat(via, to)
end

-- The leg of that walk being walked at `share` of the whole path (0 to 1): its two ends, and how far along it is.
-- The whole path is walked at one pace, so the share of the time matches the share of the distance.
function WalkRules.viaLeg(
	from: Vector3,
	via: Vector3,
	to: Vector3,
	share: number
): (Vector3, Vector3, number)
	local first = Vector3.new(via.X - from.X, 0, via.Z - from.Z).Magnitude
	local second = Vector3.new(to.X - via.X, 0, to.Z - via.Z).Magnitude
	local total = first + second
	if total <= 0 then
		return from, to, 1
	end
	local walked = math.clamp(share, 0, 1) * total
	if walked <= first then
		return from, via, if first > 0 then walked / first else 1
	end
	return via, to, if second > 0 then (walked - first) / second else 1
end

WalkRules.OUT_REACH = 8 -- studs of the way out that are looked at: the leave fades by then

function WalkRules.wayOut(at: Vector3, side: Vector3, back: Vector3, others: { Vector3 }): Vector3
	for _, other in others do
		local rel = Vector3.new(other.X - at.X, 0, other.Z - at.Z)
		local ahead = rel:Dot(side)
		if ahead > 0 and ahead < WalkRules.OUT_REACH then
			local off = (rel - side * ahead).Magnitude
			if off < WalkRules.CLEAR then
				return back
			end
		end
	end
	return side
end

-- (townRing, issue 2127) On the town ring a new customer comes out of the garden path between two spas (the town's
-- PathIn<k> and PathJoin<k>) and walks along the ring to their spa's pavement before the walk to their place. The
-- server puts the path's end as JOIN_ATTRIBUTE and the pavement as KERB_ATTRIBUTE on the figure; the walk is then
-- straight legs through every point it has, from where the figure stands: the path's end, the pavement, the doorway
-- (VIA_ATTRIBUTE) and the place, at one pace over the whole path. Server and client read the same points.
WalkRules.JOIN_ATTRIBUTE = "WalkJoin" -- Vector3: where the garden path meets the ring, or no attribute
WalkRules.KERB_ATTRIBUTE = "WalkKerb" -- Vector3: the spa's pavement, walked after the path, or no attribute

-- Switch firstSooner (issue 4576, Derek 2026-12-25: "after tutorial wash of spuds make the first customer come to
-- counter much faster players might get confused as to what they are waiting for in the first like 5 seconds"). The
-- first customer sets off as Suds goes in the tub, but the walk down the garden path and round the ring takes longer
-- than a quick wash of him, so the player came back to an empty counter. Until a spa has served its first customer
-- its new customers start on its own pavement (STREET_PLACE) instead: the path is left out, the walk through the
-- door stays. The first one is then in long before the least time Suds's wash can take (SpaRules.MIN_VISIT_SECONDS),
-- and they set off while the wash screen hides the town, so nobody at the tub sees them start.
WalkRules.NEAR_FLAG = "firstSooner"

-- Whether a spa with `stars` earned (nil: no save yet) has its new customers start on its pavement.
function WalkRules.startsNear(stars: number?): boolean
	return stars ~= nil and stars <= 0
end

-- An attribute's value as a point of the walk: the Vector3, or nil for anything else.
function WalkRules.point(value: unknown): Vector3?
	return if typeof(value) == "Vector3" then value :: Vector3 else nil
end

-- (switch doorWalk, issue 3739; Derek 2026-12-21: "customers still coming in through wall and not through doors
-- correctly sometimes") A walk through the doorway also gets the way into the room as INTO_ATTRIBUTE: it then steps
-- DOOR_STEP studs square to the wall before the doorway and after it, so a customer coming along the pavement at a
-- slant never cuts the door's side through the wall.
WalkRules.DOOR_FLAG = "doorWalk"
WalkRules.INTO_ATTRIBUTE = "WalkViaInto" -- Vector3: the way into the room through VIA_ATTRIBUTE's doorway, or none
WalkRules.DOOR_STEP = 2.5

-- The points of a walk from `from` to `to` through `join`, `kerb` and `via`, in that order, leaving out what is nil.
-- (doorWalk) With `into` (the way into the room at the doorway `via`) the doorway is three points: DOOR_STEP before
-- it on the side the walk comes from, the doorway, and DOOR_STEP after it.
function WalkRules.route(
	from: Vector3,
	join: Vector3?,
	kerb: Vector3?,
	via: Vector3?,
	to: Vector3,
	into: Vector3?
): { Vector3 }
	local points = { from }
	if join then
		table.insert(points, join)
	end
	if kerb then
		table.insert(points, kerb)
	end
	if via then
		local flatInto = if into then Vector3.new(into.X, 0, into.Z) else nil
		if flatInto and flatInto.Magnitude > 1e-4 then
			local last = points[#points]
			local inward = flatInto.Unit
			-- the side the walk comes from: outside (behind the doorway) walks in, inside walks out
			local coming = if (last - via):Dot(inward) > 0 then inward else -inward
			table.insert(points, via + coming * WalkRules.DOOR_STEP)
			table.insert(points, via)
			table.insert(points, via - coming * WalkRules.DOOR_STEP)
		else
			table.insert(points, via)
		end
	end
	table.insert(points, to)
	return points
end

local function flatLength(a: Vector3, b: Vector3): number
	return Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
end

-- How far a walk through `points` is, on the flat.
function WalkRules.routeDistance(points: { Vector3 }): number
	local total = 0
	for index = 2, #points do
		total += flatLength(points[index - 1], points[index])
	end
	return total
end

-- Where a walk through `points` is at `share` of its whole path (0 to 1), walked at one pace.
function WalkRules.routeAt(points: { Vector3 }, share: number): Vector3
	local count = #points
	local total = WalkRules.routeDistance(points)
	if count < 2 or total <= 0 then
		return points[count]
	end
	local left = math.clamp(share, 0, 1) * total
	for index = 2, count do
		local a, b = points[index - 1], points[index]
		local length = flatLength(a, b)
		if left <= length and length > 0 then
			return a:Lerp(b, left / length)
		end
		left -= length
	end
	return points[count]
end

return WalkRules
