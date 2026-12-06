--!strict
-- CatIdle: pure rules for the waiting cats' idle poses (issue 1139, switch catIdles). Derek, 2026-11-27: idle cats get
-- "a mix of poses (sit, loaf, sleep, stretch, wash a paw) in place of one". The server marks a waiting cat with the
-- attribute Idle (IdleRules: carrier, table, stand or room); Effects/CatMotion reads the mark and plays one of
-- Model-Agent's poses (assets/clean-a-cat/rbx/CleanACat_IdlePoses.json, written by blender/poses.py), changing pose
-- every HOLD seconds with a BLEND_SECONDS ease between two poses.
-- No Roblox types here (angles are radians as numbers, lifts are studs), so every rule has specs.
local CatIdle = {}

CatIdle.PIECES = table.freeze({ "Head", "Tail", "LegF1", "LegF2", "LegB1", "LegB2" })
CatIdle.LEGS = table.freeze({ "LegF1", "LegF2", "LegB1", "LegB2" })
CatIdle.HOLD = table.freeze({ 9, 16 }) -- seconds one pose is held before the next one
CatIdle.FIRST = table.freeze({ 0.5, 4 }) -- seconds before a newly marked cat takes its first pose, so a row differs
CatIdle.BLEND_SECONDS = 0.8
-- With Reduce Motion each cat holds one pose and never stretches.
CatIdle.REDUCED = table.freeze({ walk = "loaf", sit = "sit" }) :: { [string]: string }
CatIdle.NO_REDUCED = table.freeze({ stretch = true }) :: { [string]: boolean }
-- Switch idleFlow (Derek 2026-11-29: "cat looks stuck in stretching for a while it should be a quick stretch then
-- sleeping"): a quick pose is held only a moment, and some poses always lead into the next one.
CatIdle.QUICK = table.freeze({ stretch = table.freeze({ 1.5, 2.2 }) }) :: { [string]: { number } }
CatIdle.THEN = table.freeze({ stretch = "sleep" }) :: { [string]: string }
-- Places where only the poses marked carrier fit (a carrier, a wash stand).
CatIdle.TIGHT = table.freeze({ carrier = true, stand = true }) :: { [string]: boolean }
-- Switch sleepSmooth (Derek 2026-11-30: "make the animation transitions better", issue 1384): a change that starts in
-- the middle of a blend starts from where the cat is right now (a snapshot of its mix), lying down into sleep or
-- getting up from it takes SLEEP_BLEND, every other change SMOOTH_BLEND, and the ease is smootherstep.
CatIdle.SMOOTH_BLEND = 1.1
CatIdle.SLEEP_BLEND = 1.6

-- Switch idleLife (issue 1528, Derek 2026-12-02: "stretching and loafing animation looks off look into cat cafe
-- repo/library to fix a bit"). Both were one fixed pose, blended to and held. As in Cat Cafe (the asset library's
-- Logic.stretch and Presets.motion.loaf):
--   the stretch is a move of STRETCH.seconds. The cat gets up, bows into Model-Agent's stretch pose with its eyes
--   shut, comes back up, rocks STRETCH.rock degrees forward and stretches each back leg STRETCH.rear degrees out
--   behind in turn, then stands. It is never held.
--   the loaf has its eyes LOAF.sleepy shut, its head LOAF.droop degrees low, and every LOAF.lookEvery seconds it
--   looks slowly to one side (LOAF.look degrees, LOAF.lookSeconds), the other side the next time.
CatIdle.LIFE_FLAG = "idleLife"
CatIdle.STRETCH = table.freeze({ seconds = 3.2, rise = 0.5, rock = 6, rear = 40 })
-- Switch stretchSoft (issue 1802, Derek 2026-12-05 on the stretch tipping about 26 degrees: "Look into cat cafe library
-- / game repo and see how they do it well"). Cat Cafe's stretch (Logic.stretch) is a shallow play bow: the body tips
-- about 22 degrees at most, the back legs turn back by exactly the tip so they stay upright under the raised rear,
-- the head comes most of the way back up so the cat looks ahead, and the body drops a little to keep the back feet
-- down instead of rising. With the switch on, the stretch pose is played that way: SOFT.depth of the pose's tip
-- (26 becomes about 15 degrees), the back legs exactly against the tip, SOFT.headLevel of the tip given back to the
-- head, the front legs reaching SOFT.reach of their pose, and no lift.
CatIdle.SOFT_FLAG = "stretchSoft"
CatIdle.SOFT = table.freeze({ depth = 0.58, headLevel = 0.6, reach = 0.8, yawn = 8 })
local softOn = false -- the stretchSoft switch, set by CatMotion once a second

function CatIdle.setSoft(on: boolean)
	softOn = on
end
CatIdle.LOAF = table.freeze({
	sleepy = 0.4,
	droop = 4,
	look = 16,
	lookEvery = 11,
	lookSeconds = 3.5,
	lookEase = 0.9,
})

export type Body = "walk" | "sit"
export type Angles = { number } -- x, y, z in radians, CFrame.Angles order
export type Pose = {
	name: string,
	body: Body,
	carrier: boolean,
	eyesShut: boolean,
	pieces: { [string]: Angles },
	tilt: Angles?, -- the whole cat about the middle of the back hips
}
export type Table = {
	poses: { [string]: Pose },
	order: { string }, -- every pose name, sorted, so a pick repeats on every device
	lift: { [string]: { [string]: number } },
}
-- A blended moment: what CatMotion writes this frame.
export type Mix = {
	pieces: { [string]: Angles },
	tilt: Angles,
	lift: number, -- studs at the model's built size
	shut: number, -- 0 open to 1 shut
}
export type State = {
	from: string?, -- the pose being left (nil: the model as built)
	to: string?, -- the pose being taken
	at: number, -- when the blend to `to` started
	nextAt: number, -- when the next pose is picked
	n: number, -- picks so far, for the repeatable hash
	place: string?,
	-- (sleepSmooth) this blend's seconds, its ease and where it starts when it began mid-blend
	blend: number?,
	smooth: boolean?,
	fromMix: Mix?,
	tuck: boolean?, -- (legTuck) set by CatMotion: loaf and sleep leave the legs unturned
	life: boolean?, -- (idleLife) this pose moves while it is held
}

local ZERO: Angles = table.freeze({ 0, 0, 0 })

local function angles(raw: unknown): Angles?
	if type(raw) ~= "table" then
		return nil
	end
	local list = raw :: { unknown }
	local out: Angles = {}
	for i = 1, 3 do
		local v = list[i]
		if type(v) ~= "number" or v ~= v or math.abs(v) > 360 then
			return nil
		end
		out[i] = math.rad(v)
	end
	return table.freeze(out)
end

-- The JSON table made safe: degrees to radians, unknown pieces and broken entries dropped. Nil when nothing usable.
function CatIdle.parse(raw: unknown): Table?
	if type(raw) ~= "table" then
		return nil
	end
	local source = raw :: { [string]: unknown }
	local rawPoses = source.poses
	if type(rawPoses) ~= "table" then
		return nil
	end
	local poses: { [string]: Pose } = {}
	local order: { string } = {}
	for name, entry in rawPoses :: { [unknown]: unknown } do
		if type(name) ~= "string" or type(entry) ~= "table" then
			continue
		end
		local e = entry :: { [string]: unknown }
		local body = e.body
		if body ~= "walk" and body ~= "sit" then
			continue
		end
		local pieces: { [string]: Angles } = {}
		if type(e.pieces) == "table" then
			for _, piece in CatIdle.PIECES do
				local a = angles((e.pieces :: { [string]: unknown })[piece])
				if a then
					pieces[piece] = a
				end
			end
		end
		local tilt: Angles? = nil
		if type(e.tilt) == "table" then
			tilt = angles((e.tilt :: { [string]: unknown }).deg)
		end
		local pose: Pose = {
			name = name,
			body = body :: Body,
			carrier = e.carrier == true,
			eyesShut = e.eyesShut == true,
			pieces = table.freeze(pieces),
			tilt = tilt,
		}
		poses[name] = pose
		table.insert(order, name)
	end
	if #order == 0 then
		return nil
	end
	table.sort(order)
	local lift: { [string]: { [string]: number } } = {}
	if type(source.lift) == "table" then
		for kind, row in source.lift :: { [unknown]: unknown } do
			if type(kind) == "string" and type(row) == "table" then
				local clean: { [string]: number } = {}
				for pose, value in row :: { [unknown]: unknown } do
					if
						type(pose) == "string"
						and type(value) == "number"
						and math.abs(value) < 10
					then
						clean[pose] = value
					end
				end
				lift[kind] = clean
			end
		end
	end
	return { poses = poses, order = order, lift = lift }
end

-- Which body a cat model is, from the joints it has: the walking body has back legs, the sitting body front legs
-- only. Nil for anything else (a loaf model, a placeholder), which keeps the pose it was built in.
function CatIdle.bodyOf(hasBackLegs: boolean, hasFrontLegs: boolean, isLoaf: boolean): Body?
	if isLoaf or not hasFrontLegs then
		return nil
	end
	return if hasBackLegs then "walk" else "sit"
end

-- The poses a `body` cat may take at `place`, in the table's order.
function CatIdle.choices(t: Table, body: Body, place: string, reduced: boolean): { string }
	local out: { string } = {}
	for _, name in t.order do
		local pose = t.poses[name]
		if pose.body ~= body then
			continue
		end
		if CatIdle.TIGHT[place] and not pose.carrier then
			continue
		end
		if reduced and CatIdle.NO_REDUCED[name] then
			continue
		end
		table.insert(out, name)
	end
	return out
end

-- The next pose from `choices`: repeatable from the cat's seed and the pick count, never the one it is in now (when
-- there is another). With Reduce Motion, always the same calm one.
function CatIdle.pick(
	choices: { string },
	current: string?,
	seed: number,
	n: number,
	reduced: boolean,
	body: Body
): string?
	if #choices == 0 then
		return nil
	end
	if reduced then
		local calm = CatIdle.REDUCED[body]
		return if table.find(choices, calm) then calm else choices[1]
	end
	local x = math.sin(seed * 12.9898 + n * 78.233) * 43758.5453
	local index = 1 + math.floor((x - math.floor(x)) * #choices)
	if choices[index] == current and #choices > 1 then
		index = index % #choices + 1
	end
	return choices[index]
end

-- How long a pose is held, from the cat's seed and the pick count.
function CatIdle.hold(seed: number, n: number, range: { number }): number
	local x = math.sin(seed * 7.13 + n * 31.7) * 24634.6345
	return range[1] + (range[2] - range[1]) * (x - math.floor(x))
end

-- The blend weight `elapsed` seconds into a change: 0 to 1, eased in and out (smootherstep when `smooth`).
function CatIdle.ease(elapsed: number, seconds: number?, smooth: boolean?): number
	local t = math.clamp(elapsed / (seconds or CatIdle.BLEND_SECONDS), 0, 1)
	if smooth then
		return t * t * t * (t * (t * 6 - 15) + 10)
	end
	return t * t * (3 - 2 * t)
end

-- (sleepSmooth) How long a change from pose `from` to pose `to` (nil: as built) blends: longer into or out of a pose
-- with the eyes shut.
function CatIdle.blendFor(t: Table, from: string?, to: string?): number
	local a = if from then t.poses[from] else nil
	local b = if to then t.poses[to] else nil
	if (a and a.eyesShut) or (b and b.eyesShut) then
		return CatIdle.SLEEP_BLEND
	end
	return CatIdle.SMOOTH_BLEND
end

-- Seconds the blend `state` is in lasts.
function CatIdle.blendOf(state: State): number
	return state.blend or CatIdle.BLEND_SECONDS
end

-- Studs the whole `kind` cat moves up (negative: down) in `pose`, at built size; 0 when the table has none.
function CatIdle.liftOf(t: Table, kind: string?, pose: string?): number
	if kind == nil or pose == nil then
		return 0
	end
	local row = t.lift[kind]
	local value = if row then row[pose] else nil
	return if type(value) == "number" then value else 0
end

-- 0 before `a`, eased up to 1 at `b`, 1 until `c`, eased down to 0 at `d`.
local function envelope(x: number, a: number, b: number, c: number, d: number): number
	local u = if x < b then (x - a) / (b - a) elseif x > c then (d - x) / (d - c) else 1
	local s = math.clamp(u, 0, 1)
	return s * s * (3 - 2 * s)
end

-- (idleLife) The stretch `alpha` (0 to 1) through: how deep the bow is, and how far the left and the right back leg
-- are stretched out behind, each 0 to 1. Cat Cafe's own timings.
function CatIdle.stretchAt(alpha: number): (number, number, number)
	if alpha <= 0 or alpha >= 1 then
		return 0, 0, 0
	end
	return envelope(alpha, 0.08, 0.3, 0.48, 0.62),
		envelope(alpha, 0.5, 0.6, 0.68, 0.78),
		envelope(alpha, 0.66, 0.76, 0.84, 0.94)
end

-- (idleLife) The stretch as a move: what the cat is doing `alpha` through it, from the stretch `pose` (the bow) and
-- its `lift`.
function CatIdle.stretchMix(pose: Pose, lift: number, alpha: number, soft: boolean?): Mix
	local bow, rearL, rearR = CatIdle.stretchAt(alpha)
	local rock = math.rad(CatIdle.STRETCH.rock) * math.max(rearL, rearR)
	local rear = math.rad(CatIdle.STRETCH.rear)
	if soft then
		-- (stretchSoft) Cat Cafe's shallow bow: the back legs stand straight under the tip, the head looks ahead
		local f = CatIdle.SOFT
		local tilt = pose.tilt or ZERO
		local tip = tilt[1] * f.depth * bow
		local pieces: { [string]: Angles } = {}
		for _, piece in CatIdle.PIECES do
			local a = pose.pieces[piece] or ZERO
			pieces[piece] = { a[1] * bow, a[2] * bow, a[3] * bow }
		end
		local legF1 = pose.pieces.LegF1 or ZERO
		local legF2 = pose.pieces.LegF2 or ZERO
		pieces.LegF1 = { legF1[1] * f.reach * bow - rock, 0, 0 }
		pieces.LegF2 = { legF2[1] * f.reach * bow - rock, 0, 0 }
		pieces.LegB1 = { -tip - rock - rear * rearL, 0, 0 }
		pieces.LegB2 = { -tip - rock - rear * rearR, 0, 0 }
		pieces.Head = { -tip * f.headLevel + math.rad(f.yawn) * bow - rock * 0.6, 0, 0 }
		return {
			pieces = pieces,
			tilt = { tip + rock, tilt[2] * bow, tilt[3] * bow },
			lift = 0,
			shut = bow,
		}
	end
	local pieces: { [string]: Angles } = {}
	for _, piece in CatIdle.PIECES do
		local a = pose.pieces[piece] or ZERO
		pieces[piece] = { a[1] * bow, a[2] * bow, a[3] * bow }
	end
	pieces.LegF1[1] -= rock
	pieces.LegF2[1] -= rock
	pieces.LegB1[1] -= rock + rear * rearL
	pieces.LegB2[1] -= rock + rear * rearR
	pieces.Head[1] -= rock * 0.6 -- the head stays nearly level as the body rocks
	local tilt = pose.tilt or ZERO
	return {
		pieces = pieces,
		tilt = { tilt[1] * bow + rock, tilt[2] * bow, tilt[3] * bow },
		lift = lift * bow,
		shut = bow,
	}
end

-- (idleLife) How far a loafing cat looks aside `elapsed` seconds into its loaf: -1 (one side) to 1 (the other), 0
-- looking ahead.
function CatIdle.loafLook(elapsed: number): number
	local l = CatIdle.LOAF
	if elapsed < 0 then
		return 0
	end
	local cycle = math.floor(elapsed / l.lookEvery)
	local into = elapsed - cycle * l.lookEvery - (l.lookEvery - l.lookSeconds)
	local side = if cycle % 2 == 0 then 1 else -1
	return side * envelope(into, 0, l.lookEase, l.lookSeconds - l.lookEase, l.lookSeconds)
end

-- (idleLife) Whether the pose `state` holds is moving at `now` (a stretch under way, a loafing cat looking aside).
function CatIdle.alive(state: State, now: number): boolean
	if not state.life then
		return false
	end
	if state.to == "stretch" then
		return now - state.at < CatIdle.STRETCH.seconds
	end
	return state.to == "loaf" and CatIdle.loafLook(now - state.at) ~= 0
end

function CatIdle.newState(now: number, seed: number): State
	return {
		from = nil,
		to = nil,
		at = -math.huge,
		nextAt = now + CatIdle.hold(seed, 0, CatIdle.FIRST),
		n = 0,
	}
end

-- Starts a blend to `nextPose` at `now`. (smooth) It starts from the cat's mix right now when a blend was running.
local function change(
	state: State,
	t: Table,
	nextPose: string?,
	now: number,
	smooth: boolean?,
	kind: string?,
	life: boolean?
)
	-- (idleLife) a pose that moves is left from where the cat is right now, never from its fixed pose
	local snap = if (smooth and now - state.at < CatIdle.blendOf(state)) or state.life
		then CatIdle.mix(state, t, kind, now)
		else nil
	if smooth then
		state.blend = CatIdle.blendFor(t, state.to, nextPose)
		state.smooth = true
	else
		state.blend, state.smooth = nil, nil
	end
	state.fromMix = snap
	if life and nextPose == "stretch" then
		state.blend = CatIdle.STRETCH.rise -- the cat gets up as the stretch starts
	end
	state.life = life
	state.from, state.to, state.at = state.to, nextPose, now
end

-- Moves `state` on at `now`: a cat with no `place` (busy, or the switch off) blends back to its built pose; a marked
-- cat picks a new pose when its hold runs out or when it is put somewhere new where its pose does not fit.
-- Returns true while something changes (a blend runs).
function CatIdle.step(
	state: State,
	t: Table,
	body: Body,
	place: string?,
	now: number,
	seed: number,
	reduced: boolean,
	quick: boolean?,
	smooth: boolean?,
	kind: string?,
	life: boolean?
): boolean
	if place == nil then
		if state.to ~= nil then
			change(state, t, nil, now, smooth, kind, life)
		end
		state.place = nil
		state.nextAt = math.max(state.nextAt, now + CatIdle.hold(seed, state.n, CatIdle.FIRST))
		return now - state.at < CatIdle.blendOf(state)
	end
	local choices = CatIdle.choices(t, body, place, reduced)
	local fits = state.to ~= nil and table.find(choices, state.to) ~= nil
	local due = now >= state.nextAt
	-- a pose that does not fit where the cat is now changes at once; with Reduce Motion a fitting pose is kept
	if (state.to ~= nil and not fits) or (due and not (reduced and fits)) then
		state.n += 1
		local nextPose = CatIdle.pick(choices, state.to, seed, state.n, reduced, body)
		local after = if quick and state.to then CatIdle.THEN[state.to] else nil
		if after and fits and table.find(choices, after) then
			nextPose = after -- the stretch always settles into sleep
		end
		if nextPose ~= state.to then
			change(state, t, nextPose, now, smooth, kind, life)
		end
		local range = if quick
				and nextPose
				and CatIdle.QUICK[nextPose]
			then CatIdle.QUICK[nextPose]
			else CatIdle.HOLD
		state.nextAt = now
			+ CatIdle.blendOf(state) * (if range == CatIdle.HOLD then 0 else 1)
			+ CatIdle.hold(seed, state.n, range)
		if state.life and nextPose == "stretch" then
			state.nextAt = now + CatIdle.STRETCH.seconds -- (idleLife) one stretch, then the next pose
		end
	end
	state.place = place
	return now - state.at < CatIdle.blendOf(state) or CatIdle.alive(state, now)
end

-- Tucked legs (switch legTuck, issue 1595, Derek 2026-12-03: "cat models still bugging out on table"). The loaf and
-- the sleep fold each leg 90 degrees flat, forward or back. On these block cats that reads as broken: legs lying
-- loose beside the body, the cat face down or splayed (Sync's Studio check on the issue). With the switch on those
-- two poses leave the legs unturned, and CatMotion draws the legs up into the lowered body instead, so a loafing cat
-- is a tidy block on its paws.
CatIdle.TUCK_FLAG = "legTuck"
CatIdle.TUCKED = table.freeze({ loaf = true, sleep = true }) :: { [string]: boolean }

-- A pose's piece turns, without the leg folds when `tuck` and the pose is a tucked one.
function CatIdle.piecesOf(pose: Pose, tuck: boolean?): { [string]: Angles }
	if not (tuck and CatIdle.TUCKED[pose.name]) then
		return pose.pieces
	end
	local kept: { [string]: Angles } = {}
	for piece, a in pose.pieces do
		if table.find(CatIdle.LEGS, piece) == nil then
			kept[piece] = a
		end
	end
	return kept
end

-- (legTuck) How far (studs at the built size) the legs are drawn up into the body for a mix: as far as the body is
-- lowered, so the paws stay on the ground.
function CatIdle.tuckOf(mix: Mix): number
	return math.max(0, -mix.lift)
end

local function lerp3(a: Angles, b: Angles, w: number): Angles
	return { a[1] + (b[1] - a[1]) * w, a[2] + (b[2] - a[2]) * w, a[3] + (b[3] - a[3]) * w }
end

-- What to write at `now`: every piece's turn, the tilt, the lift (built size) and the eyes, blended between the
-- pose being left (or, sleepSmooth, where the cat was when this blend began) and the one being taken.
function CatIdle.mix(state: State, t: Table, kind: string?, now: number): Mix
	local tuck = state.tuck
	local w = CatIdle.ease(now - state.at, state.blend, state.smooth)
	local snap = state.fromMix
	local from = if state.from then t.poses[state.from] else nil
	local to = if state.to then t.poses[state.to] else nil
	local toPieces: { [string]: Angles }? = if to then CatIdle.piecesOf(to, tuck) else nil
	local fromPieces: { [string]: Angles }? = if from then CatIdle.piecesOf(from, tuck) else nil
	local tiltTo = if to and to.tilt then to.tilt else ZERO
	local liftTo = CatIdle.liftOf(t, kind, state.to)
	local shutTo = if to and to.eyesShut then 1 else 0
	if state.life and to then
		if state.to == "stretch" then
			local move = CatIdle.stretchMix(
				to,
				liftTo,
				(now - state.at) / CatIdle.STRETCH.seconds,
				softOn
			)
			toPieces, tiltTo, liftTo, shutTo = move.pieces, move.tilt, move.lift, move.shut
		elseif state.to == "loaf" then
			local l = CatIdle.LOAF
			local head = to.pieces.Head or ZERO
			local alive = table.clone(CatIdle.piecesOf(to, tuck))
			alive.Head = {
				head[1] - math.rad(l.droop),
				head[2] + math.rad(l.look) * CatIdle.loafLook(now - state.at),
				head[3],
			}
			toPieces = alive
			shutTo = math.max(shutTo, l.sleepy)
		end
	end
	local pieces: { [string]: Angles } = {}
	for _, piece in CatIdle.PIECES do
		local a = if snap then snap.pieces[piece] elseif fromPieces then fromPieces[piece] else nil
		local b = if toPieces then toPieces[piece] else nil
		if a or b then
			pieces[piece] = lerp3(a or ZERO, b or ZERO, w)
		end
	end
	local tiltFrom = if snap then snap.tilt elseif from and from.tilt then from.tilt else ZERO
	local liftFrom = if snap then snap.lift else CatIdle.liftOf(t, kind, state.from)
	local shutFrom = if snap then snap.shut elseif from and from.eyesShut then 1 else 0
	return {
		pieces = pieces,
		tilt = lerp3(tiltFrom, tiltTo, w),
		lift = liftFrom + (liftTo - liftFrom) * w,
		shut = shutFrom + (shutTo - shutFrom) * w,
	}
end

-- Whether a mix changes nothing (the cat is as built).
function CatIdle.still(mix: Mix): boolean
	if
		mix.lift ~= 0
		or mix.shut ~= 0
		or mix.tilt[1] ~= 0
		or mix.tilt[2] ~= 0
		or mix.tilt[3] ~= 0
	then
		return false
	end
	for _, a in mix.pieces do
		if a[1] ~= 0 or a[2] ~= 0 or a[3] ~= 0 then
			return false
		end
	end
	return true
end

return table.freeze(CatIdle)
