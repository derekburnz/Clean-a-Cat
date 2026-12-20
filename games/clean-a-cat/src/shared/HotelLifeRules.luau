--!strict
-- HotelLifeRules: Cat Hotel playroom guests look alive (issue 3688, switch hotelLife, off by default). Derek,
-- 2026-12-20: "the cat looks like the cat just teleports instead of walking/proper animation and just bounces up and
-- down on spot, also its supposed to show multiple cats like one going through tunnel one sitting on cat tree one
-- eating from food bowl smth like not exactly like that but that sort of vibe".
--
-- What was wrong (read from the code; spec docs/design/clean-a-cat/features/hotel-life.md):
--   * the walk on legs (Effects/HotelStroll, switch hotelStroll) gave way to HotelController's plain walk whenever its
--     own switch was off or more than 8 guests moved at once: the sitting model slid there in about a second with a
--     hop in the middle, which reads as a teleport and a bounce;
--   * between moves a guest was the still sitting model, and the idle poses (catIdles) lift and drop it on its spot;
--   * any redraw of the hotel (a pet got or fused, a stay over, the plot drawn again) made new guest models on their
--     spots at once, so a guest mid walk popped to the end;
--   * 8 of the room's 25 play spots are cat trees, so most guests sat on trees and nobody looked busy.
-- With the switch on:
--   * the server picks a guest's next spot from an activity no other guest is doing (claim below), so three guests
--     are on three different things;
--   * every guest is the standing copy all the time (HotelStroll): it walks between spots on its legs, then does its
--     spot's activity until it moves on (pose below);
--   * a guest drawn again somewhere else walks there from where it was seen last.
-- Pure: numbers and tables only, so tests/specs/HotelLifeRules.spec.luau covers it. Poses are HotelStrollRules'
-- (cat units, radians).

local HotelStrollRules = require(script.Parent:WaitForChild("HotelStrollRules"))

local HotelLifeRules = {}

HotelLifeRules.FLAG = "hotelLife"

-- What a guest does on a spot of each kind. The kinds are hotel.py's (CleanACat_Area_HotelPlay's PlayKinds).
HotelLifeRules.ACTIVITY = table.freeze({
	tree = "perch",
	shelf = "perch",
	perch = "perch",
	condo = "perch",
	bed = "doze",
	bowl = "eat",
	tunnel = "tunnel",
	toy = "play",
}) :: { [string]: string }
HotelLifeRules.DEFAULT = "perch"

-- Activities that sit: the stroll sits down on arriving and gets up from a sit on leaving.
HotelLifeRules.SITS = table.freeze({ perch = true, doze = true }) :: { [string]: boolean }

-- How long a guest stays on a spot of each kind with the switch on, in seconds (HotelPlayRules.DWELL otherwise):
-- long enough to see the activity, a whole tunnel run included.
HotelLifeRules.DWELL = table.freeze({
	bed = table.freeze({ 16, 26 }),
	tree = table.freeze({ 10, 18 }),
	shelf = table.freeze({ 10, 16 }),
	perch = table.freeze({ 10, 16 }),
	condo = table.freeze({ 10, 16 }),
	tunnel = table.freeze({ 12, 16 }),
	bowl = table.freeze({ 10, 16 }),
	toy = table.freeze({ 9, 14 }),
}) :: { [string]: { number } }

HotelLifeRules.BLEND = 0.45 -- seconds a pose takes to ease into the next (arriving, leaving)
HotelLifeRules.WALK_SPEED = 2.6 -- cat units a second in the tunnel
HotelLifeRules.TURN = 0.7 -- seconds to turn round in the tunnel
HotelLifeRules.PAUSE = 1.2 -- seconds it looks out of a tunnel end
-- The tunnel run along the spot's facing, in studs: from the inside spot it walks to the far end (FORWARD_IN), back
-- through to the near end (BACK_IN) and home; from the entrance spot it walks right through and out the far end
-- (FORWARD_OUT) and back. hotel.py's tunnel is 7 studs long, the inside spot at its middle, the entrance 1 stud out.
HotelLifeRules.FORWARD_IN = 3.2
HotelLifeRules.BACK_IN = 4.3
HotelLifeRules.FORWARD_OUT = 8.2
HotelLifeRules.AHEAD = 6 -- studs: another tunnel spot this close ahead means this spot is the entrance
HotelLifeRules.REDRAW_WINDOW = 1.5 -- seconds: a guest drawn again this soon after its old model went walks over
HotelLifeRules.REDRAW_FAR = 40 -- studs: further than this it just shows there

local rad = math.rad

function HotelLifeRules.activity(kind: string?): string
	return (kind and HotelLifeRules.ACTIVITY[kind]) or HotelLifeRules.DEFAULT
end

function HotelLifeRules.sits(kind: string?): boolean
	return HotelLifeRules.SITS[HotelLifeRules.activity(kind)] == true
end

-- How long a guest stays on a spot of `kind`, from `pick` in [0, 1).
function HotelLifeRules.dwell(kind: string?, pick: number): number
	local span = (kind and HotelLifeRules.DWELL[kind]) or HotelLifeRules.DWELL.tree
	return span[1] + (span[2] - span[1]) * math.clamp(pick, 0, 1)
end

-- The spot `key` holds, or nil.
local function spotOf(claims: { [number]: string }, key: string): number?
	for spot, holder in claims do
		if holder == key then
			return spot
		end
	end
	return nil
end

-- Picks `key`'s next spot out of `kinds` (one kind per spot), with `pick` in [0, 1): a free spot, never its own,
-- whose activity no other guest is doing and that is not the one it does now; failing that one no other guest is
-- doing; failing that any free spot but the tunnel while another guest runs it. Gives it the spot (letting go of its
-- old one) and returns it; nil, nothing changed, when none is free.
function HotelLifeRules.claim(
	claims: { [number]: string },
	kinds: { string },
	key: string,
	pick: number
): number?
	local own = spotOf(claims, key)
	local ownActivity = if own then HotelLifeRules.activity(kinds[own]) else nil
	local busy: { [string]: boolean } = {}
	for spot, holder in claims do
		if holder ~= key then
			busy[HotelLifeRules.activity(kinds[spot])] = true
		end
	end
	local fresh, other, any = {}, {}, {}
	for spot = 1, #kinds do
		if claims[spot] == nil and spot ~= own then
			local activity = HotelLifeRules.activity(kinds[spot])
			if not busy[activity] then
				table.insert(other, spot)
				if activity ~= ownActivity then
					table.insert(fresh, spot)
				end
			end
			if not (activity == "tunnel" and busy.tunnel) then
				table.insert(any, spot)
			end
		end
	end
	local list = if #fresh > 0 then fresh elseif #other > 0 then other else any
	if #list == 0 then
		return nil
	end
	local spot = list[math.clamp(math.floor(pick * #list) + 1, 1, #list)]
	for at, holder in claims do
		if holder == key then
			claims[at] = nil
		end
	end
	claims[spot] = key
	return spot
end

-- The tunnel run for a spot (`entrance` true for the spot outside an end): its legs as offsets along the spot's
-- facing, in studs, from 0 back to 0.
function HotelLifeRules.tunnelStops(entrance: boolean): { number }
	if entrance then
		return { 0, HotelLifeRules.FORWARD_OUT, 0 }
	end
	return { 0, HotelLifeRules.FORWARD_IN, -HotelLifeRules.BACK_IN, 0 }
end

export type Step = {
	from: number,
	to: number,
	start: number,
	walk: number,
	turn: number,
	pause: number,
}

-- The tunnel run's steps at `speed` studs a second: each leg walks, pauses at its end and turns round.
function HotelLifeRules.tunnelPlan(stops: { number }, speed: number): ({ Step }, number)
	local steps: { Step } = {}
	local t = HotelLifeRules.PAUSE
	for i = 1, #stops - 1 do
		local walk = math.abs(stops[i + 1] - stops[i]) / math.max(speed, 0.1)
		local last = i == #stops - 1
		local step = {
			from = stops[i],
			to = stops[i + 1],
			start = t,
			walk = walk,
			pause = if last then 0 else HotelLifeRules.PAUSE,
			turn = HotelLifeRules.TURN,
		}
		table.insert(steps, step)
		t += walk + step.pause + step.turn
	end
	return steps, t
end

-- Where the tunnel run is at `t` seconds (looping): the offset along the spot's facing in studs, the turn about Y
-- in radians (0 facing the spot's way, pi facing back) and how much of a walk's swing the legs have, with how far
-- they have walked.
function HotelLifeRules.tunnelAt(
	steps: { Step },
	total: number,
	t: number
): (number, number, number, number)
	if #steps == 0 or total <= 0 then
		return 0, 0, 0, 0
	end
	local u = t % total
	local walked = 0
	local facing = 0
	for i, step in steps do
		if u < step.start then
			break
		end
		local dir = if step.to < step.from then math.pi else 0
		local length = math.abs(step.to - step.from)
		local into = u - step.start
		if into < step.walk then
			local k = into / math.max(step.walk, 1e-3)
			local ease = math.max(math.min(0.25, step.walk / 2), 1e-3)
			local amount = HotelStrollRules.smooth(into / ease)
				* HotelStrollRules.smooth((step.walk - into) / ease)
			return step.from + (step.to - step.from) * k, dir, amount, walked + length * k
		end
		walked += length
		into -= step.walk
		if into < step.pause then
			return step.to, dir, 0, walked
		end
		into -= step.pause
		-- then it turns to face its next leg, or the spot's own way once home
		local nextStep = steps[i + 1]
		local after = if nextStep and nextStep.to < nextStep.from then math.pi else 0
		if into < step.turn then
			local k = HotelStrollRules.smooth(into / step.turn)
			return step.to, dir + (after - dir) * k, 0.5 * math.sin(math.pi * k), walked
		end
		facing = after
	end
	return steps[#steps].to, facing, 0, walked
end

-- The pose of `activity` at `t` seconds, `seed` in [0, 1) setting this guest apart. Looping; no move of the body
-- across the floor here (the tunnel's walk is tunnelAt's).
function HotelLifeRules.pose(activity: string, t: number, seed: number): HotelStrollRules.Pose
	local R = HotelStrollRules
	local o = R.stand()
	local s = t + seed * 17
	if activity == "perch" then
		-- sits up on the tree or shelf, looks round now and then, tail swishing, a paw lick once in a while
		R.sit(o, 1)
		o.headYaw += rad(32) * math.sin(s * 0.45) * math.clamp(math.sin(s * 0.21) * 1.6, -1, 1)
		o.tailYaw += rad(16) * math.sin(s * 1.3)
		local lick = R.envelope((s % 9) / 9, 0.62, 0.68, 0.86, 0.92)
		o.legF1 += rad(55) * lick
		o.headPitch -= rad(26) * lick
		o.headPitch -= rad(6) * lick * math.sin(s * 12)
	elseif activity == "doze" then
		-- curled low in the bed: sat deep, head down, slow breaths, a slow tail
		R.sit(o, 1)
		o.pitch -= rad(14)
		o.legF1 -= rad(14)
		o.legF2 -= rad(14)
		o.lift -= 0.06
		o.headPitch -= rad(30)
		o.headRoll += rad(10)
		o.lift += 0.012 * math.sin(s * 1.6)
		o.tailYaw += rad(10) * math.sin(s * 0.5)
	elseif activity == "eat" then
		-- stands at the bowl, head down chewing, looks up now and then
		local up = R.envelope((s % 7) / 7, 0.7, 0.76, 0.9, 0.96)
		local down = 1 - up
		o.pitch -= rad(6) * down
		o.legF1 += rad(6) * down
		o.legF2 += rad(6) * down
		o.headPitch -= rad(42) * down
		o.headPitch += rad(7) * math.sin(s * 9) * down
		o.headYaw += rad(20) * math.sin(s * 0.8) * up
		o.tailPitch += rad(14)
		o.tailYaw += rad(12) * math.sin(s * 1.1)
	elseif activity == "play" then
		-- crouched at the toy, rear wiggling, then a little pounce and a paw bat
		local cycle = (s % 4.5) / 4.5
		local crouch = R.envelope(cycle, 0.0, 0.12, 0.55, 0.6)
		local pounce = R.envelope(cycle, 0.58, 0.64, 0.68, 0.76)
		local bat = R.envelope(cycle, 0.74, 0.79, 0.84, 0.9)
		o.lift -= 0.1 * crouch
		o.pitch -= rad(8) * crouch
		o.legB1 += rad(28) * crouch
		o.legB2 += rad(28) * crouch
		o.legF1 += rad(8) * crouch
		o.legF2 += rad(8) * crouch
		o.roll += rad(5) * math.sin(s * 18) * R.envelope(cycle, 0.3, 0.36, 0.52, 0.56)
		o.headPitch += rad(10) * crouch
		o.tailPitch += rad(22) * crouch
		o.tailYaw += rad(18) * math.sin(s * 6) * crouch
		o.lift += 0.18 * pounce
		o.pitch += rad(10) * pounce
		o.legF1 += rad(40) * pounce
		o.legF2 += rad(40) * pounce
		o.legB1 -= rad(30) * pounce
		o.legB2 -= rad(30) * pounce
		o.legF1 += rad(70) * bat
		o.headPitch -= rad(14) * bat
	end
	return o
end

-- `a` eased to `b` by `w` (0 to 1).
function HotelLifeRules.blend(
	a: HotelStrollRules.Pose,
	b: HotelStrollRules.Pose,
	w: number
): HotelStrollRules.Pose
	local k = math.clamp(w, 0, 1)
	local out = HotelStrollRules.stand()
	for name, value in a :: any do
		local other = (b :: any)[name]
		if type(value) == "number" and type(other) == "number" then
			(out :: any)[name] = value + (other - value) * k
		end
	end
	return out
end

return HotelLifeRules
