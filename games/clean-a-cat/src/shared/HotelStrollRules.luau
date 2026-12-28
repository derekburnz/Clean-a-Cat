--!strict
-- HotelStrollRules: how a Cat Hotel playroom guest gets from one play spot to the next (issue 2796, switch
-- hotelStroll). Derek, 2026-12-10: "they look so clunky and floating around while sitting etc make sure they
-- actually change to like stretching getting up then walking or hoping around".
--
-- Without the switch HotelController slides the sitting cat along the floor with a bob. With it, Effects/HotelStroll
-- plays a standing copy of the cat through these steps, then hands back to the sitting cat on the new spot:
--   rise     the copy starts in a sit (rear down, nose up, back legs folded) and gets up onto all fours
--   stretch  the play bow from Derek's Catch a Cat Cafe cats (Effects/Logic.stretch, Presets.motion.stretch): front
--            legs reach out ahead, chest low, rear and tail up with a yawn, then it rocks forward and stretches each
--            back leg out behind in turn. Always when it leaves a bed or a perch, else on about half the moves
--   turn     a few small steps on the spot to face the way it goes
--   walk     Catch a Cat Cafe's slow cat walk (Logic.gait below gait.trotFrom): one leg at a time a quarter cycle
--            apart, a small side sway, a nod each step, tail held up and swaying
--   hop      a climb onto a cat tree or shelf, or a drop off one: it walks up to it, crouches, leaps in an arc with
--            the front legs reaching and the back legs pushing off, and lands with a small give in the legs
--   face     a few small steps to face the way the spot faces
--   settle   it sits back down (the rise backwards) and the real sitting cat shows again
-- A pet guest (hotelPets) stands on its spot already, so it skips rise and settle.
--
-- Pure: numbers only, so tests/specs/HotelStrollRules.spec.luau covers it. Distances and heights are in cat units
-- (studs at cat scale 1); Effects/HotelStroll divides by the cat's scale going in and multiplies coming out. Angles in
-- radians. Leg angles turn about each hip's X: positive swings the foot forward. Body pitch positive is nose up.

local HotelStrollRules = {}

HotelStrollRules.FLAG = "hotelStroll"

HotelStrollRules.RISE = 0.45 -- seconds to get up from the sit (Presets.cafeWalk.sit.rise)
HotelStrollRules.SETTLE = 0.55 -- seconds to sit back down
HotelStrollRules.STRETCH = 2 -- seconds of the play bow (Presets.motion.stretch.seconds 3.2, shortened for a stroll)
HotelStrollRules.TURN = 0.4 -- seconds of the little steps on the spot, each way
HotelStrollRules.TURN_STEPS = 0.75 -- leg cycles in a turn on the spot
HotelStrollRules.TURN_SWING = 0.6 -- of the walk's swing, in a turn on the spot
HotelStrollRules.WALK_SPEED = 3 -- cat units a second (Catch a Cat Cafe strays wander at 3)
HotelStrollRules.FAST_WALK = 2 -- a stroll short of time walks at most this many times faster
HotelStrollRules.EASE = 0.3 -- seconds the legs take to start and stop swinging
HotelStrollRules.HOP_MIN = 0.6 -- a rise or drop of at least this many cat units is a hop
HotelStrollRules.LEAP_REACH = 1.6 -- the most ground a leap covers, cat units
HotelStrollRules.CROUCH = 0.2 -- seconds
HotelStrollRules.AIR = 0.32 -- seconds in the air, plus AIR_PER_UNIT for each unit of rise or drop
HotelStrollRules.AIR_PER_UNIT = 0.06
HotelStrollRules.LAND = 0.22
HotelStrollRules.ARC = 0.35 -- cat units the arc lifts over the straight line, plus ARC_PER_UNIT for each unit of rise
HotelStrollRules.ARC_PER_UNIT = 0.25
HotelStrollRules.MIN_DWELL = 4.5 -- under HotelPlayRules' shortest dwell (5 s), so a stroll ends before the next move
HotelStrollRules.STRETCH_FROM =
	table.freeze({ bed = true, perch = true, condo = true }) :: { [string]: boolean }
HotelStrollRules.STRETCH_SHARE = 0.5 -- of the moves from other spots that stretch first

local rad = math.rad

-- Presets.motion.gait, walk end (Derek's Catch a Cat Cafe), in degrees and cat units.
HotelStrollRules.GAIT = table.freeze({
	stride = 1.3, -- cat units per leg cycle
	swing = 28,
	bob = 0.04,
	roll = 3,
	nod = 4,
	tail = 18,
	tailSway = 10,
})

-- The sit the copy starts in and ends in, close to the sitting model: it tips nose up about the front hips so its
-- rear drops to the floor, the back legs fold forward under it, the front legs stay upright, the head stays near
-- level and the tail lowers.
HotelStrollRules.SIT = table.freeze({ pitch = 24, tuck = 58, head = 14, tail = 20, drop = 0.02 })

-- The stretch: Presets.motion.stretch with the reach made for these shorter legs.
HotelStrollRules.BOW = table.freeze({
	bow = 22,
	reach = 78,
	yawn = 10,
	headLevel = 0.6,
	tail = 40,
	rock = 6,
	rear = 45,
})

-- The hop, in degrees and cat units.
HotelStrollRules.LEAP = table.freeze({
	crouchDrop = 0.12,
	crouchPitch = 6,
	crouchBend = 30,
	takeoffPitch = 18, -- nose up leaving the ground on a climb; nose down for a drop
	frontReach = 55,
	backPush = 50,
	landGive = 0.1,
})

export type Pose = {
	pitch: number, -- body, nose up
	pivot: number, -- where the body tips: 0 about the front hips, 1 about the back hips
	lift: number, -- body up, cat units
	roll: number,
	headPitch: number,
	headYaw: number,
	headRoll: number,
	tailPitch: number, -- up
	tailYaw: number,
	legF1: number,
	legF2: number,
	legB1: number,
	legB2: number,
}

-- One frame of a stroll: how far along the ground (0 to 1 of the flat distance) and up (0 to 1 of the rise) the
-- cat is, how high the hop arc lifts it (cat units), which way it faces (0 the start spot's way, 1 the way it goes,
-- 2 the end spot's way, fractions between) and its pose.
export type Frame = { along: number, up: number, arc: number, heading: number, pose: Pose }

export type Plan = {
	sits: boolean,
	rises: boolean, -- (hotelLife) it starts sitting and gets up first
	settles: boolean, -- (hotelLife) it sits back down at the end
	flat: number, -- cat units along the ground
	rise: number, -- cat units up (negative down)
	hop: boolean,
	speed: number, -- cat units a second on the walk
	walkBefore: number, -- cat units walked before the hop (all of it with no hop)
	walkAfter: number,
	leap: number, -- cat units the leap covers along the ground
	rise0: number, -- the times each step starts, seconds from the start
	stretch0: number,
	turn0: number,
	walk0: number,
	crouch0: number,
	air0: number,
	land0: number,
	after0: number,
	face0: number,
	settle0: number,
	total: number,
	air: number,
}

function HotelStrollRules.stand(): Pose
	return {
		pitch = 0,
		pivot = 0.5,
		lift = 0,
		roll = 0,
		headPitch = 0,
		headYaw = 0,
		headRoll = 0,
		tailPitch = 0,
		tailYaw = 0,
		legF1 = 0,
		legF2 = 0,
		legB1 = 0,
		legB2 = 0,
	}
end

local function smooth(u: number): number
	local k = math.clamp(u, 0, 1)
	return k * k * (3 - 2 * k)
end
HotelStrollRules.smooth = smooth

-- An action's weight at `alpha`: 0 until `start`, easing up to 1 by `full`, holding to `hold`, easing back to 0 by
-- `stop` (Catch a Cat Cafe's Logic.envelope).
function HotelStrollRules.envelope(
	alpha: number,
	start: number,
	full: number,
	hold: number,
	stop: number
): number
	if alpha <= start or alpha >= stop then
		return 0
	elseif alpha < full then
		return smooth((alpha - start) / (full - start))
	elseif alpha <= hold then
		return 1
	end
	return smooth((stop - alpha) / (stop - hold))
end

-- The sit, `k` 0 standing to 1 sitting, added to `o`.
function HotelStrollRules.sit(o: Pose, k: number)
	if k <= 0 then
		return
	end
	local s = HotelStrollRules.SIT
	local pitch = rad(s.pitch) * k
	o.pitch += pitch
	o.pivot += (0 - o.pivot) * k -- about the front hips
	o.lift -= s.drop * k
	o.legF1 -= pitch
	o.legF2 -= pitch
	o.legB1 += rad(s.tuck) * k
	o.legB2 += rad(s.tuck) * k
	o.headPitch -= rad(s.head) * k
	o.tailPitch -= rad(s.tail) * k
end

-- The play bow and back leg stretch, `alpha` 0 to 1 of STRETCH, added to `o` (Catch a Cat Cafe's Logic.stretch).
function HotelStrollRules.stretch(o: Pose, alpha: number)
	if alpha <= 0 or alpha >= 1 then
		return
	end
	local s = HotelStrollRules.BOW
	local env = HotelStrollRules.envelope
	local bow = env(alpha, 0.06, 0.28, 0.48, 0.62)
	local rearL = env(alpha, 0.5, 0.6, 0.68, 0.78)
	local rearR = env(alpha, 0.66, 0.76, 0.84, 0.94)
	local rock = math.max(rearL, rearR)
	local pitch = -rad(s.bow) * bow + rad(s.rock) * rock
	o.pitch += pitch
	-- the bow tips about the back hips (the chest goes down, the rear stays up); the rock about the front ones
	local weight = bow + rock
	o.pivot = if weight > 1e-3 then bow / weight else o.pivot
	o.legF1 += rad(s.reach) * bow - rad(s.rock) * rock
	o.legF2 += rad(s.reach) * bow - rad(s.rock) * rock
	o.legB1 += -pitch - rad(s.rear) * rearL
	o.legB2 += -pitch - rad(s.rear) * rearR
	o.headPitch += -pitch * s.headLevel + rad(s.yawn) * bow
	o.tailPitch += rad(s.tail) * math.max(bow, rock * 0.5)
end

-- The walk, `stride` leg cycles in, `amount` (0 to 1) of its swing, added to `o` (Catch a Cat Cafe's Logic.gait at
-- a walk: back left, front left, back right, front right, a quarter cycle apart).
function HotelStrollRules.gait(o: Pose, stride: number, amount: number)
	if amount <= 0 then
		return
	end
	local g = HotelStrollRules.GAIT
	local phase = stride * 2 * math.pi
	local quarter = math.pi / 2
	local swing = rad(g.swing) * amount
	o.legF1 += swing * math.sin(phase - quarter)
	o.legF2 += swing * math.sin(phase - 3 * quarter)
	o.legB1 += swing * math.sin(phase)
	o.legB2 += swing * math.sin(phase - math.pi)
	o.lift += g.bob * (0.5 - 0.5 * math.cos(2 * phase)) * amount
	o.roll += rad(g.roll) * math.sin(phase) * amount
	o.headPitch += rad(g.nod) * math.sin(2 * phase) * amount
	o.headRoll -= rad(g.roll) * math.sin(phase) * amount * 0.6
	o.tailPitch += rad(g.tail) * amount
	o.tailYaw += rad(g.tailSway) * math.sin(phase + 1) * amount
end

-- Whether a move from a spot of `fromKind` stretches first, `pick` in [0, 1).
function HotelStrollRules.stretches(fromKind: string?, pick: number): boolean
	if fromKind and HotelStrollRules.STRETCH_FROM[fromKind] then
		return true
	end
	return pick < HotelStrollRules.STRETCH_SHARE
end

-- The plan for a stroll over `flat` cat units of ground and `rise` up, for a cat that `sits` on its spots, with or
-- without the stretch, to end within `budget` seconds where it can: past the budget it first drops the stretch, then
-- walks faster, up to FAST_WALK times. (switch hotelLife, issue 3688) `rises` and `settles` say apart whether it
-- starts sitting and whether it sits down at the end (a cat leaving the food bowl is standing already, and one going
-- to the tunnel walks on); both default to `sits`.
function HotelStrollRules.plan(
	flat: number,
	rise: number,
	sits: boolean,
	stretch: boolean,
	budget: number,
	rises: boolean?,
	settles: boolean?
): Plan
	local R = HotelStrollRules
	local up: boolean = if rises == nil then sits else rises
	local down: boolean = if settles == nil then sits else settles
	flat = math.max(flat, 0)
	local hop = math.abs(rise) >= R.HOP_MIN
	local leap = if hop then math.min(flat, R.LEAP_REACH) else 0
	local walking = flat - leap
	local before = if hop and rise < 0 then 0 else walking
	local after = walking - before
	local air = if hop then R.AIR + R.AIR_PER_UNIT * math.abs(rise) else 0
	local hopTime = if hop then R.CROUCH + air + R.LAND else 0
	local ends = (if up then R.RISE else 0) + (if down then R.SETTLE else 0)
	local fixed = ends + 2 * R.TURN + hopTime
	local speed = R.WALK_SPEED
	local stretchTime = if stretch then R.STRETCH else 0
	if fixed + stretchTime + walking / speed > budget then
		stretchTime = 0
	end
	if walking > 0 and fixed + walking / speed > budget then
		local room = budget - fixed
		speed = if room > 0
			then math.min(walking / room, R.WALK_SPEED * R.FAST_WALK)
			else R.WALK_SPEED * R.FAST_WALK
	end
	local t = 0
	local rise0 = t
	t += if up then R.RISE else 0
	local stretch0 = t
	t += stretchTime
	local turn0 = t
	t += R.TURN
	local walk0 = t
	t += before / speed
	local crouch0 = t
	t += if hop then R.CROUCH else 0
	local air0 = t
	t += air
	local land0 = t
	t += if hop then R.LAND else 0
	local after0 = t
	t += after / speed
	local face0 = t
	t += R.TURN
	local settle0 = t
	t += if down then R.SETTLE else 0
	return {
		sits = sits,
		rises = up,
		settles = down,
		flat = flat,
		rise = rise,
		hop = hop,
		speed = speed,
		walkBefore = before,
		walkAfter = after,
		leap = leap,
		rise0 = rise0,
		stretch0 = stretch0,
		turn0 = turn0,
		walk0 = walk0,
		crouch0 = crouch0,
		air0 = air0,
		land0 = land0,
		after0 = after0,
		face0 = face0,
		settle0 = settle0,
		total = t,
		air = air,
	}
end

-- The three parts of a hop, each added to `o` (at below and HotelHopRules use them). The crouch before the leap, `k`
-- 0 standing to 1 low.
function HotelStrollRules.crouch(o: Pose, k: number)
	local L = HotelStrollRules.LEAP
	o.lift -= L.crouchDrop * k
	o.pitch -= rad(L.crouchPitch) * k
	o.legB1 += rad(L.crouchBend) * k
	o.legB2 += rad(L.crouchBend) * k
	o.legF1 += rad(L.crouchPitch) * k
	o.legF2 += rad(L.crouchPitch) * k
	o.tailPitch += rad(20) * k
end

-- In the air, `u` 0 leaving to 1 landing: nose up on a `climb`, nose down on a drop.
function HotelStrollRules.leapPose(o: Pose, u: number, climb: boolean)
	local L = HotelStrollRules.LEAP
	local tip = rad(L.takeoffPitch) * (if climb then 1 else -1)
	o.pitch += tip * (1 - u) - tip * 0.4 * u
	o.lift -= L.crouchDrop * (1 - smooth(u / 0.3))
	o.legF1 += rad(L.frontReach) * (1 - 0.4 * u) - o.pitch
	o.legF2 += rad(L.frontReach) * (1 - 0.4 * u) - o.pitch
	o.legB1 += -rad(L.backPush) * (1 - u) + rad(10) * u - o.pitch
	o.legB2 += -rad(L.backPush) * (1 - u) + rad(10) * u - o.pitch
	o.tailPitch += rad(20) * (1 - u)
end

-- The give in the legs on landing, `k` 0 touching down to 1 standing.
function HotelStrollRules.land(o: Pose, k: number)
	local L = HotelStrollRules.LEAP
	local give = math.sin(math.pi * math.clamp(k, 0, 1))
	o.lift -= L.landGive * give
	o.legF1 += rad(20) * (1 - smooth(k))
	o.legF2 += rad(20) * (1 - smooth(k))
	o.legB1 += rad(L.crouchBend) * 0.6 * give
	o.legB2 += rad(L.crouchBend) * 0.6 * give
end

-- How much of the walk's swing a walk of `seconds` has at `t` seconds in: easing in and out over EASE.
function HotelStrollRules.walkAmount(t: number, seconds: number): number
	if seconds <= 0 then
		return 0
	end
	local ease = math.min(HotelStrollRules.EASE, seconds / 2)
	return smooth(t / ease) * smooth((seconds - t) / ease)
end

-- The stroll at `t` seconds in.
function HotelStrollRules.at(plan: Plan, t: number): Frame
	local R = HotelStrollRules
	local o = R.stand()
	local flat = math.max(plan.flat, 1e-6)
	local along, up, arc, heading = 0, 0, 0, 0
	if t < plan.stretch0 then
		-- getting up from the sit
		R.sit(o, 1 - smooth((t - plan.rise0) / R.RISE))
	elseif t < plan.turn0 then
		R.stretch(o, (t - plan.stretch0) / (plan.turn0 - plan.stretch0))
	elseif t < plan.walk0 then
		local u = (t - plan.turn0) / R.TURN
		heading = smooth(u)
		R.gait(o, u * R.TURN_STEPS, R.TURN_SWING * math.sin(math.pi * u))
	elseif t < plan.crouch0 then
		local walked = (t - plan.walk0) * plan.speed
		along = walked / flat
		heading = 1
		R.gait(o, walked / R.GAIT.stride, R.walkAmount(t - plan.walk0, plan.crouch0 - plan.walk0))
	elseif t < plan.after0 then
		-- the hop: crouch, leap, land
		heading = 1
		local start = plan.walkBefore / flat
		if t < plan.air0 then
			along = start
			R.crouch(o, smooth((t - plan.crouch0) / R.CROUCH))
		elseif t < plan.land0 then
			local u = math.clamp((t - plan.air0) / math.max(plan.air, 1e-3), 0, 1)
			along = start + (plan.leap / flat) * u
			up = smooth(u)
			arc = (R.ARC + R.ARC_PER_UNIT * math.abs(plan.rise)) * 4 * u * (1 - u)
			R.leapPose(o, u, plan.rise > 0)
		else
			along = start + plan.leap / flat
			up = 1
			R.land(o, (t - plan.land0) / R.LAND)
		end
	elseif t < plan.face0 then
		local walked = (t - plan.after0) * plan.speed
		along = (plan.walkBefore + plan.leap + walked) / flat
		up = if plan.hop then 1 else 0
		heading = 1
		R.gait(o, walked / R.GAIT.stride, R.walkAmount(t - plan.after0, plan.face0 - plan.after0))
	elseif t < plan.settle0 then
		local u = (t - plan.face0) / R.TURN
		along, up = 1, 1
		heading = 1 + smooth(u)
		R.gait(o, u * R.TURN_STEPS, R.TURN_SWING * math.sin(math.pi * u))
	else
		along, up, heading = 1, 1, 2
		if plan.settles then
			R.sit(o, smooth((t - plan.settle0) / R.SETTLE))
		end
	end
	if not plan.hop then
		up = if plan.flat > 1e-6
			then math.clamp(along, 0, 1)
			else smooth(t / math.max(plan.total, 1e-3))
	end
	return {
		along = math.clamp(along, 0, 1),
		up = math.clamp(up, 0, 1),
		arc = arc,
		heading = heading,
		pose = o,
	}
end

return HotelStrollRules
