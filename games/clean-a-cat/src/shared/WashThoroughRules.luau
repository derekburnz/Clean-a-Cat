--!strict
-- WashThoroughRules (switch washThorough, issue 5160; Derek 2026-12-29: "make these minigames each take like 50%
-- longer ... the default tools should not be able to just finish an entire wash that quickly ... they have to do the
-- minigame on every side of cat instead of just kind of holding left click and jiggling to finish", and the same day
-- "make sure ... it actually is finishable and we don't run into bugs like cat still needing some progress but not
-- turned to the side that needs it").
--
-- Before, Foam up counted any rubbing anywhere, and the rinse's spray reached foam on the far side of the cat, so a
-- hand that jiggled on one spot finished both. With the switch on:
--   * Foam up and the rinse go round the cat a side at a time: front, side, back, other side (SIDES). Each side has
--     up to SPOTS spots, spread over what the player sees of it. Work counts for the spots within the tool's reach,
--     and the side is done when all its spots are.
--   * There is one truth: `State.side`. The way he must face is worked out from it (yawNeeded) and looked at every
--     frame, so whatever turned him, he comes back to the side that needs work. The spots of a side are places a ray
--     from the camera hit on him while he stood that way, so each can be reached from where the player sits.
--   * It can always be ended: past `grace` seconds of work on one side the reach and the work grow with every moment
--     more, without end, so a slow or clumsy hand is helped soon. A hand that never leaves one spot gets there too,
--     but its work counts for less (STAY). Work that reaches no spot (`miss`) past `show` puts a dot on the nearest spot left.
--   * A spot's rubbing (FOAM_STUDS) comes down with each level of the Sponge, so an upgrade is felt. The Shower's own
--     levels do that in the rinse (ToolRules.times). Most of a step's time is getting round the whole cat: the gate
--     scene's sweeping hand takes about 1.7 times as long as before with the starter tools, 1.2 with the best.
--   * The scrub: a patch takes SCRUB_TIMES the rubbing, and the bar is full at SCRUB_FULL of the mud, not 90%.
--     Rubbing clean fur no longer drops all the mud that is left; it takes one patch at a time.
-- A new save's first SHORT_CATS cats, Suds the kitten among them, are washed as before: many new players leave in those
-- minutes (Derek 2026-12-29: "worry more about fully fixing funnel drop offs"). The server says which with CatReady.
-- Pure: ScrubController and Spa/SideSpots read the world; tests/specs/WashThoroughRules.spec.luau covers this and the gate scene ThoroughWash washes real cats.
local FaceFrontRules = require(script.Parent:WaitForChild("FaceFrontRules"))
local PopupHoldRules = require(script.Parent:WaitForChild("PopupHoldRules"))

local WashThoroughRules = {}

WashThoroughRules.FLAG = "washThorough"
-- The cats of a new save that keep the short wash, Suds counted: 3 is Suds and two customers. 0: longer from the first.
WashThoroughRules.SHORT_CATS = 3
WashThoroughRules.STARS_MOST = 5 -- the most stars one customer gives
WashThoroughRules.SIDES = 4
WashThoroughRules.SPOTS = 4 -- spots a side at most
WashThoroughRules.PUFFS = WashThoroughRules.SIDES * WashThoroughRules.SPOTS -- one foam puff a spot
WashThoroughRules.TURN = math.pi / 2 -- radians from one side to the next
-- by the Sponge's level (1 to 3)
WashThoroughRules.SCRUB_TIMES = table.freeze({ 1.5, 1.1, 0.9 }) :: { number }
WashThoroughRules.FOAM_STUDS = table.freeze({ 2.6, 1.5, 0.55 }) :: { number } -- of rubbing a spot takes
-- (switch foamFirst, issue 5331) the same in a save's first visit: a little more new players left in Foam up once the
-- line above went from these numbers to its own
WashThoroughRules.FIRST_FLAG = "foamFirst"
WashThoroughRules.FOAM_STUDS_FIRST = table.freeze({ 1.6, 1.05, 0.55 }) :: { number }
WashThoroughRules.SCRUB_FULL = 0.95 -- share of the mud at which the scrub's bar is full
WashThoroughRules.RINSE_SOAK = 0.14 -- seconds of water a spot's foam takes with the starter Shower
-- Studs round the finger that the foam and the water reach. Their own numbers, not the sponge's radius: at the best
-- sponge's one spot reached a whole side, so a jiggle there finished it.
WashThoroughRules.FOAM_REACH = table.freeze({ 0.8, 0.83, 0.86 }) :: { number }
WashThoroughRules.RINSE_REACH = 0.75 -- with the starter Shower; a better one reaches further, up to RINSE_FAR
WashThoroughRules.RINSE_FAR = 1.3

export type Limit = { show: number, grace: number }
WashThoroughRules.FOAM_MISS = table.freeze({ show = 3, grace = 1 }) :: Limit -- show: studs of rubbing
WashThoroughRules.RINSE_MISS = table.freeze({ show = 0.6, grace = 0.8 }) :: Limit -- show: seconds of water

WashThoroughRules.STEP_MOST = 0.5 -- seconds one step of work counts for at most (a pause is not work)
-- A hand that stays within `near` studs for more than `after` seconds is holding one spot, also while he turns under it:
-- its work and its time count `share`.
WashThoroughRules.STAY = table.freeze({ near = 0.6, after = 0.8, share = 0.2 })
-- (switch foamPoint, issue 5390) The show-how finger plays on the bare spot alone: its motion fits a box this many
-- studs wide round it, in place of the whole cat's, so all of it stays where work counts for that spot.
WashThoroughRules.POINT_FLAG = "foamPoint"
WashThoroughRules.POINT_BOX = 1.1
-- (switch spotsFoam, issue 5391) No spot on his face, ears or what he wears, where no foam is drawn (SideSpots), and none
-- on a part of him that belongs to another side (sideOf); the foam goes on and off with its own side's spots (FoamCoat).
WashThoroughRules.FOAM_FLAG = "spotsFoam"
-- Spots that lie together are all worked at once, so a side whose spots are less than `span` studs apart takes that much
-- more work a spot, `most` times at most.
-- (switch sprayClears, issue 5404) and spots keep this far apart, so there are fewer on a small side: nearer than a clump
-- is wide, the foam one keeps lay over the other, which looked foamy once done. The work of the side stays the same.
WashThoroughRules.CLEARS_FLAG = "sprayClears"
WashThoroughRules.APART = 0.55
WashThoroughRules.LOAD = table.freeze({ span = 1.6, most = 2.5 })
WashThoroughRules.SHOW_AFTER = 2 -- seconds with a finger down and nothing done before the dot shows

-- One spot: where it is on the cat, from his pivot in his own axes, and how much of its work is done, 0 to 1.
export type Spot = { at: Vector3, out: Vector3, done: number, load: number? } -- load: times the work (spotsFoam)
export type State = {
	side: number, -- the side being worked on, 1 to SIDES
	sides: { [number]: { Spot } }, -- each side's spots; nil until he has stood that way
	miss: number, -- work since the last that reached a spot
	effort: number, -- seconds of work on the side in hand, whether it reached a spot or not
	at: number, -- os.clock() of the last work that counted
	from: Vector3?, -- where the hand came to stay, on the cat, and the seconds it has been there
	stay: number,
	aim: number?, -- (foamPoint) the spot the finger points at, kept until work counts again
}

-- On for this cat? Only when the server says it is past the first ones (`long`), and with the bars (washMeter) that the
-- steps run on.
function WashThoroughRules.on(isOn: (flag: string) -> boolean, long: boolean): boolean
	return long and isOn(WashThoroughRules.FLAG) and isOn("washMeter")
end

-- The server's call: is a cat now past the short ones? The customers this save has washed by hand are the most any of its
-- counters shows: the profile card's and the badges' (each has a switch), or the stars, which every save has.
function WashThoroughRules.long(stars: number, washes: { unknown }): boolean
	local most = math.floor(stars / WashThoroughRules.STARS_MOST)
	for _, count in washes do
		if type(count) == "number" and count > most then
			most = count
		end
	end
	return 1 + most >= WashThoroughRules.SHORT_CATS -- 1: Suds
end

function WashThoroughRules.timesOf(list: { number }, level: number): number
	return list[math.clamp(level, 1, #list)]
end

-- Studs of rubbing a spot takes in Foam up. `visits`: the player's Visits attribute, 1 in the save's first visit.
function WashThoroughRules.foamStuds(
	isOn: (flag: string) -> boolean,
	visits: unknown,
	level: number
): number
	local first = isOn(WashThoroughRules.FIRST_FLAG) and PopupHoldRules.firstSession(visits)
	return WashThoroughRules.timesOf(
		if first then WashThoroughRules.FOAM_STUDS_FIRST else WashThoroughRules.FOAM_STUDS,
		level
	)
end

-- Studs the water reaches with a Shower that rinses `times` as fast as the starter one.
function WashThoroughRules.rinseReach(times: number): number
	return math.clamp(
		WashThoroughRules.RINSE_REACH * times,
		WashThoroughRules.RINSE_REACH,
		WashThoroughRules.RINSE_FAR
	)
end

function WashThoroughRules.newState(now: number): State
	return { side = 1, sides = {}, miss = 0, effort = 0, at = now, from = nil, stay = 0, aim = nil }
end

-- The rinse of what Foam up put on: the same sides and spots, none done, from the front again.
function WashThoroughRules.again(state: State, now: number): State
	local out = WashThoroughRules.newState(now)
	for side, spots in state.sides do
		local fresh: { Spot } = {}
		for _, spot in spots do
			table.insert(fresh, { at = spot.at, out = spot.out, done = 0, load = spot.load })
		end
		out.sides[side] = fresh
	end
	return out
end

-- `front` turned as CFrame.Angles(0, yaw, 0) turns, to where he faces for side `side`.
function WashThoroughRules.turned(front: Vector3, side: number): Vector3
	local yaw = (side - 1) * WashThoroughRules.TURN
	local c, s = math.cos(yaw), math.sin(yaw)
	return Vector3.new(front.X * c + front.Z * s, front.Y, front.Z * c - front.X * s)
end

-- The turn (as CFrame.Angles(0, yaw, 0)) that takes him from facing `look` to where side `side` faces the camera,
-- when `front` is the way he faces for side 1. 0 when he stands right.
function WashThoroughRules.yawNeeded(look: Vector3, front: Vector3, side: number): number
	return FaceFrontRules.yawTo(look, WashThoroughRules.turned(front, side))
end

-- Up to `count` of `points` (indexes), spread as far apart as they go: the highest first, then each time the one
-- furthest from all picked, while that is more than `apart` studs (nil: any).
function WashThoroughRules.spread(points: { Vector3 }, count: number, apart: number?): { number }
	local picked: { number } = {}
	local gaps: { number } = table.create(#points, math.huge)
	local at: number? = nil
	for index, point in points do
		if at == nil or point.Y > points[at].Y then
			at = index
		end
	end
	while at ~= nil and #picked < count do
		table.insert(picked, at)
		local from = points[at]
		local best: number? = nil
		for index, point in points do
			gaps[index] = math.min(gaps[index], (point - from).Magnitude)
			if gaps[index] > (apart or 1e-3) and (best == nil or gaps[index] > gaps[best]) then
				best = index
			end
		end
		at = best
	end
	return picked
end

-- (spotsFoam) The side a place on him belongs to: the way it looks out, or, on his top, the way it lies from his middle.
-- Both in his own space, where he faces -Z.
function WashThoroughRules.sideOf(at: Vector3, out: Vector3): number
	local way = if out.X * out.X + out.Z * out.Z > 0.5 * out:Dot(out) then out else at
	if math.abs(way.X) > math.abs(way.Z) then
		return if way.X > 0 then 2 else 4
	end
	return if way.Z > 0 then 3 else 1
end

-- (spotsFoam) How many times the work each of a side's spots takes, from how far apart they lie.
function WashThoroughRules.loadOf(points: { Vector3 }): number
	local span = 0
	for i, a in points do
		for j = i + 1, #points do
			span = math.max(span, (a - points[j]).Magnitude)
		end
	end
	local load = WashThoroughRules.LOAD
	return math.clamp(load.span / math.max(span, 1e-3), 1, load.most)
end

local function current(state: State): { Spot }
	return state.sides[state.side] or {}
end

-- The nearest spot of the side in hand still to do, and how far it is from `point` (his own axes).
function WashThoroughRules.nearest(state: State, point: Vector3): (number?, number)
	local best: number? = nil
	local gap = math.huge
	for index, spot in current(state) do
		local d = (spot.at - point).Magnitude
		if spot.done < 1 and d < gap then
			best, gap = index, d
		end
	end
	return best, gap
end

-- (foamPoint) The spot the finger points at: the nearest to `point` still to do, and the same one until work counts
-- again, so it does not hop between two while a hand rubs beside them.
function WashThoroughRules.aim(state: State, point: Vector3): number?
	local index = state.aim
	local spot: Spot? = if index then current(state)[index] else nil
	if spot == nil or spot.done >= 1 then
		index = WashThoroughRules.nearest(state, point)
		state.aim = index
	end
	return index
end

-- `amount` of work (studs or seconds), done in `seconds`, at `point`, where a spot takes `need`: every spot within
-- `reach` gets it (more, and further, once the side has had more than `limit.grace`). Returns the spots it counted for; none when it reached no spot still to do.
function WashThoroughRules.work(
	state: State,
	point: Vector3,
	amount: number,
	need: number,
	reach: number,
	limit: Limit,
	seconds: number
): { number }
	local worked: { number } = {}
	if amount ~= amount or amount <= 0 or not (need > 0) then
		return worked
	end
	local index, gap = WashThoroughRules.nearest(state, point)
	if index == nil then
		return worked
	end
	local spots = current(state)
	local step = if seconds == seconds
		then math.clamp(seconds, 0, WashThoroughRules.STEP_MOST)
		else 0
	local stay = WashThoroughRules.STAY
	if state.from == nil then
		state.from = point -- a new side: a hand that held still while he turned is holding still yet
	elseif (point - state.from :: Vector3).Magnitude > stay.near then
		state.from, state.stay = point, 0
	else
		state.stay += step
	end
	local held = state.stay > stay.after
	state.effort += step * (if held then stay.share else 1)
	local help = math.max(state.effort / limit.grace, 1)
	local far = reach * help
	if gap > far then
		state.miss += amount
		return worked
	end
	state.aim = nil
	state.miss = if held then state.miss + amount else 0 -- held: the dot shows where to go
	for at, spot in spots do
		if spot.done < 1 and (spot.at - point).Magnitude <= far then
			table.insert(worked, at)
		end
	end
	for _, at in worked do
		local spot = spots[at]
		spot.done = math.min(
			spot.done + amount * help * (if held then stay.share else 1) / (need * (spot.load or 1)),
			1
		)
		if spot.done >= 1 - 1e-6 then
			spot.done = 1
		end
	end
	return worked
end

-- Is the side in hand done? Never before its spots are known.
function WashThoroughRules.sideDone(state: State): boolean
	local spots = state.sides[state.side]
	if spots == nil then
		return false
	end
	for _, spot in spots do
		if spot.done < 1 then
			return false
		end
	end
	return true
end

-- On to the next side. False when that was the last one: the step is over.
function WashThoroughRules.next(state: State): boolean
	state.miss, state.effort, state.from, state.aim = 0, 0, nil, nil
	if state.side >= WashThoroughRules.SIDES then
		return false
	end
	state.side += 1
	return true
end

-- The step's bar, 0 to 1: every side is the same share of it, however many spots it has.
function WashThoroughRules.fill(state: State): number
	local sum = 0
	local spots = current(state)
	for _, spot in spots do
		sum += spot.done
	end
	local part = if #spots > 0 then sum / #spots else 0
	return math.clamp((state.side - 1 + part) / WashThoroughRules.SIDES, 0, 1)
end

return table.freeze(WashThoroughRules)
