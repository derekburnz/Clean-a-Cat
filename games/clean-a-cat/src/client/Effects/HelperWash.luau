--!strict
-- HelperWash: a helper washing a cat at their stand works through the real steps with a tool in hand (Derek,
-- 2026-11-27: "give helpers washing cats better animations can actually show them scrubbing with a brush or rinsing
-- not just moving hands back and forth over and over", issue 1135, switch helperWash). Client only and cosmetic.
--
-- The step comes from the helper's cat (WorkerService's WorkerCat_<id> beside them in the stand), whose
-- WorkerProgress runs 0 to 1 over the wash:
--   soap   the shampoo bottle tipped over the cat, squeezed now and then, moving along the back; a blue drop each squeeze
--   scrub  the brush: bursts of short strokes on one patch of coat, then a beat to move to the next patch, the head
--          following; a foam puff and the brush swish on each stroke, the left hand steadying the cat
--   rinse  the shower head sweeps slowly from side to side with a water line from the nozzle into the fur and drips
--          there; the free hand ruffles the fur under it
--   dry    the towel: pats with the hands in turn, a puff of droplets on each pat
-- The pose eases from step to step (nothing snaps) and the tool swaps at the hand as a step begins. The tools are
-- Model-Agent's CleanACat_Tool_Shampoo, _Brush, _Shower and _Towel, a client-only copy held at the staff's Grip.
--
-- The tools touch the coat (issue 1137, Derek: "the helper should pretty much be actually touching the cat with the
-- brush make the helper lean over if needed"): each step names spots on the cat (HelperWash.target), a ray finds the
-- coat under them, and a small solve (HelperWash.solve) steps the helper in toward the tub (never into it) and sets
-- the arm's raise and sideways turn, with at most a slight bend at the waist, so the brush's bristles, the towel's
-- underside, or the hand over the back for the shampoo and shower, meet that spot (Derek, 2:28 PM ET: "stands close
-- enough that its arms can reach over and actually scrub it", not bending into the cat). CustomerMotion drives it:
-- HelperWash.pose gives the turns, the step and the lean, CustomerMotion moves and leans the figure (legs with it),
-- then HelperWash.place puts the tool at the hand and runs the effects.
-- Budget: effects and sounds only for helpers within NEAR studs, one small emitter and one beam each; Less sparkle
-- halves the puffs; Reduced Motion holds each step's pose with the tool still and keeps only the water line.
--
-- API (pure, for the specs)
--   HelperWash.phase(progress) -> "soap" | "scrub" | "rinse" | "dry"
--   HelperWash.target(phase, t, seed, still) -> Target   the step's pose at `t` seconds, with `beat` true on the frame
--                                                         window of a stroke, squeeze or pat (for the puffs)
-- API (runtime)
--   HelperWash.new() -> State; HelperWash.pose(state, staff, pose, now, seed, amount, still, dt);
--   HelperWash.place(state, staff, near, now); HelperWash.stop(state)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local HelperWash = {}

HelperWash.FLAG = "helperWash"
HelperWash.NEAR = 30 -- studs: tools always show, effects and sounds only this close
HelperWash.BLEND = 8 -- per second, how fast the pose eases to the next step
HelperWash.SOAP_UNTIL = 0.12
HelperWash.SCRUB_UNTIL = 0.6
HelperWash.RINSE_UNTIL = 0.85

HelperWash.REACH = math.rad(58) -- as StaffPose.REACH: where the arms start before the first solve
HelperWash.LOOK = math.rad(12)
HelperWash.FOLLOW = 20 -- per second, how fast the worked spot follows the step's (strokes stay crisp, jumps ease)

-- scrub: STROKES strokes at STROKE_HZ on one patch, then MOVE seconds lifting the brush to the next patch
HelperWash.STROKE_HZ = 2.4
HelperWash.STROKES = 5
HelperWash.MOVE = 0.7
HelperWash.STROKE_LENGTH = 0.22 -- each way along the cat, of its half length
HelperWash.PRESS = -0.04 -- studs: the bristles sink a little into the fur so the contact reads
HelperWash.LIFT = 0.3 -- studs the brush lifts between patches
-- The spots sit on the helper's side of the coat (u 0.6 to 1) and on the front half (+v, the end the towel at v 0.3
-- worked on 37d5770): from v -0.45 the strokes reached the rear, and the brush was nearest the Tail in 99% of Sync's
-- samples. Model-Agent's PR 1192 puts the helper at the cat's flank, 1.70 studs from CatSeat, the rim low on that side.
HelperWash.PATCHES = table.freeze({
	table.freeze({ 0.8, 0.3 }),
	table.freeze({ 0.95, 0.05 }),
	table.freeze({ 0.7, 0.5 }),
	table.freeze({ 1, 0.4 }),
	table.freeze({ 0.75, 0.15 }),
}) -- { u, v } spots on the coat (see Target)
-- The shampoo and shower work the flank from the side, as the brush does (Sync on 44ce7a6: the stand cats sit up with
-- the head right above the body, so a hand over the back was beside the cat or by the head, and the upright bottle's
-- corner was 0.47 into Sam's head). The hand stands out from the flank by the hover and the tool points in at it.
HelperWash.POUR_HOVER = 0.7 -- studs out from the flank while pouring
-- (843c8af: at 1 stud out the arm could not reach down to mid flank, the shower sat level with the bottom of the
-- head and its spray line met the head first in every sample)
HelperWash.SPRAY_HOVER = 0.7 -- out from the flank while rinsing
HelperWash.PAT_LIFT = 0.3 -- studs a towel pat lifts

-- The solve (issue 1137): step in toward the tub, raise and turn the arm, and bend at the waist only a little, so
-- the tool's contact point meets the spot. Derek on the first lean (2026-11-27 2:28 PM ET): "the helper bends over and
-- puts its model inside the cats face just make it so it stands close enough that its arms can reach over and actually
-- scrub it". So the helper steps up to the tub (never into it: ROOM finds how far it can go) and reaches with the arms;
-- the waist bends at most LEAN_MAX, the head stays well clear of the cat.
HelperWash.STEP_MAX = 0 -- studs the helper may step in from the server's spot. 0 since Sync's run on 75c5f28: the
-- body-box step still came out 0.24 to 0.28 on PR 1192's stands, and with it the head went 0.06 to 0.2 into the cat.
-- The arms reach from the rim.
-- The tub's rim leaves almost no room to step in (Sync, 0d564b9: room 0 at every stand), so the reach comes from the
-- waist: about 35 degrees puts the brush on the near half of the back with the head still above and short of the cat.
HelperWash.LEAN_MAX = math.rad(36)
HelperWash.LEAN_COST = 0.6 -- studs of miss one radian of lean is worth: the step goes first, then the bend
HelperWash.STEP_COST = 0.08 -- per stud stepped in: cheap, so the helper walks up rather than bends
HelperWash.ARM_MIN = 0
HelperWash.ARM_MAX = math.rad(140)
HelperWash.SIDE_MAX = math.rad(45)
-- (fixed fallback, Review-QA after Sync's run on 0011d3c) The solved step and lean never settled: with the room ray
-- blocked by stand pieces Jo and Lou could not step, and with the base skipped Sam stepped 1.89 into the tub and
-- through the cat. Now only the arms are solved. The step is measured off the cat's own body box: the helper's front
-- stops CAT_GAP short of the body's near side (the tub's rim is about 1.7 studs out from it on every stand: rim
-- outer edge 2.02 from the tub's middle, the body's side about 0.33), so it can never pass the rim. The lean is
-- fixed per step (LEANS), eased over LEAN_EASE seconds between steps.
HelperWash.CAT_GAP = 1.7
-- PR 1192's stands put the helper beside the flank with a low rim, so the arms reach and the lean stays small: at
-- 18 to 24 on the old stands the head went 1.1 past the rim and into the cat (Sync on 37d5770). With WorkerSpot 1.70
-- from CatSeat and the body's side about 0.33 from it, CAT_GAP keeps the step at 0: the helper stays at the rim.
-- Sync on fd3b241: at 4 the helper's head still touched the cat's (gap -0.01 to -0.08), so the aimed tools, which
-- work nearest the head, stand straight. With BACK the head gap was 0.11 at least on 46bb2ad, so the brush bends 2
-- (at 0 it was within 0.15 of the coat only 78 to 96% of the time, at 3 99 to 100%).
HelperWash.LEANS = table.freeze({ soap = 0, scrub = 2, rinse = 0, dry = 0 }) :: { [string]: number } -- degrees
HelperWash.LEAN_EASE = 4 -- per second, as FOLLOW
-- The coat rays run at most RAY_HZ times a second per helper; between them the last hits are reused and FOLLOW eases
-- the spots. Every-frame rays plus the bounding box went with 117 frames over 16.7 ms on 75c5f28 (45 on 1186).
HelperWash.RAY_HZ = 15
-- The shampoo and shower hand keeps HEAD_CLEAR studs from the cat's head box (its _Head model): on fd3b241 the bottle
-- angled across the head for 180 to 1345 frames with its tip over the back.
-- Only sideways (b4c31d5: a clamp on every face held the hand still on the head box's face, then snapped it 0.4 to
-- 1.3 studs when the nearest face changed). With the bottle pointing down the hand is all that must clear.
HelperWash.HEAD_CLEAR = 0.6
-- The worked spot moves at most SPOT_SPEED studs a second after FOLLOW, so a new ray or a head push never snaps the
-- hand (Review-QA on b4c31d5).
HelperWash.SPOT_SPEED = 3
-- Studs the helper stands back from where the fetch walk left it while washing. Sync on b4c31d5: the walk stops 0.06
-- to 0.19 studs short of WorkerSpot, toward the tub, and Lou's head touched the cat's (gap -0.05) with no lean.
HelperWash.BACK = 0.15

HelperWash.TOOLS = table.freeze({
	soap = "CleanACat_Tool_Shampoo",
	scrub = "CleanACat_Tool_Brush",
	rinse = "CleanACat_Tool_Shower",
	dry = "CleanACat_Tool_Towel",
} :: { [string]: string })

-- (switch helperSpray, on top of helperWash) Derek, 2026-11-30: "helper glitching back and forth when washing and still
-- doesnt exactly touch him, maybe give them like foam gun/water rinser to rinse so that they don't need to touch them".
-- With it on, the helper stands SPRAY_BACK studs back from their spot with Model-Agent's CleanACat_Tool_Sprayer in
-- both hands and never reaches for the cat: foam for the soap and scrub steps, water for the rinse, warm air for the
-- dry. No coat rays, no solve and no lean, so nothing moves the helper's body during the wash (the old step was
-- measured off the cat's body box every frame, and the cat breathes and poses: the back and forth). The aim sweeps
-- slowly along the cat. Reduced Motion holds the aim still.
HelperWash.SPRAY_FLAG = "helperSpray"
-- (switch blueWater, issue 2800; Derek on the store page video, 2026-12-10: "The helper cleaning scene doesn't
-- actually show the water flowing very well out the gun") the spray line is about twice as thick, and the rinse's
-- water is the tub's blue and nearly solid instead of a pale, see-through thread.
HelperWash.BLUE_FLAG = "blueWater"
HelperWash.BLUE_WIDTH = { 0.25, 0.45 } -- least studs at the nozzle and at the fur, with the switch on (off: 0.08, 0.15)
-- (issue 2814; the video reshoot, 2026-12-10: the line still read as a thread unless the camera was close) a width in
-- studs shrinks with distance, so with the switch the line is at least this many studs wide per stud between the
-- camera and the line's middle: about 0.6 and 1 degree across, a clear stream from the normal camera too.
HelperWash.BLUE_ANGLE = { 0.011, 0.019 }

-- (blueWater) The spray line's widths at the nozzle and at the fur, seen from `distance` studs away.
function HelperWash.blueWidths(distance: number): (number, number)
	local d = math.max(distance, 0)
	return math.max(HelperWash.BLUE_WIDTH[1], d * HelperWash.BLUE_ANGLE[1]),
		math.max(HelperWash.BLUE_WIDTH[2], d * HelperWash.BLUE_ANGLE[2])
end
HelperWash.BLUE_RINSE = Color3.fromRGB(90, 175, 245) -- near the tub water's blue
HelperWash.BLUE_SEE = 0.1 -- the rinse line's transparency with the switch on (off: 0.35)
HelperWash.SPRAY_TOOL = "CleanACat_Tool_Sprayer"
HelperWash.SPRAY_BACK = 0.35 -- the least the helper steps back from the server's spot while spraying (studs)
-- Sync on dev (#1307): with only SPRAY_BACK the sprayer's front sat about 0.5 studs inside the cat's chest or cheek on
-- 194 of 195 samples. So the step back is measured once per cat (sprayBack): far enough that the sprayer's front,
-- SPRAY_REACH out from the hand, stops SPRAY_CLEAR short of the cat's whole box (head and mud included).
HelperWash.SPRAY_REACH = 1.45 -- studs from the grip to the sprayer's front (Model-Agent's build: the nozzle's mouth)
-- 0.3 left 3 of 1,246 of Sync's samples touching Tux (#1307)
HelperWash.SPRAY_CLEAR = 0.45 -- studs between the sprayer's front and the cat
HelperWash.SPRAY_BACK_MAX = 2.5 -- never further back than this (studs)
HelperWash.SPRAY_ARM_R = math.rad(62) -- the right arm holds the grip, raised toward the cat
HelperWash.SPRAY_ARM_L = math.rad(70) -- the left hand steadies the body of the sprayer
HelperWash.SPRAY_SIDE_L = math.rad(18) -- the left arm turned in across the body to the sprayer
HelperWash.SPRAY_SWEEP_HZ = 0.3 -- sweeps a second, along the cat and back
HelperWash.SPRAY_SWEEP = 0.45 -- of the body's half length either way
HelperWash.SPRAY_LIFT = 0.15 -- of the body's height above its middle, where the spray lands
HelperWash.SPRAY_LOOK = math.rad(8) -- the head looks down at the cat

-- (helperSpray) How far back the helper stands for one cat: `hand` is the right Grip's world position with no step
-- and the spray's arm angle, `facing` the way the helper faces, `corners` the corners of the cat's whole bounding box
-- (boxCorners). The nearest corner along the facing (level) sets it, so the sprayer's front stops SPRAY_CLEAR short of
-- the cat. Measured once per cat, so the stance never moves during the wash.
function HelperWash.sprayBack(hand: Vector3, facing: Vector3, corners: { Vector3 }): number
	local level = Vector3.new(facing.X, 0, facing.Z)
	if level.Magnitude < 1e-3 or #corners == 0 then
		return HelperWash.SPRAY_BACK
	end
	local f = level.Unit
	local near = math.huge
	for _, corner in corners do
		near = math.min(near, (corner - hand):Dot(f))
	end
	return math.clamp(
		HelperWash.SPRAY_REACH + HelperWash.SPRAY_CLEAR - near,
		HelperWash.SPRAY_BACK,
		HelperWash.SPRAY_BACK_MAX
	)
end

-- The eight corners of a box (world)
local function boxCorners(box: CFrame, size: Vector3): { Vector3 }
	local out = {}
	for _, x in { -0.5, 0.5 } do
		for _, y in { -0.5, 0.5 } do
			for _, z in { -0.5, 0.5 } do
				table.insert(out, box * Vector3.new(x * size.X, y * size.Y, z * size.Z))
			end
		end
	end
	return out
end

-- -1 to 1: where along the cat the spray is at `t` (0 when still)
function HelperWash.sweep(t: number, seed: number, still: boolean): number
	if still then
		return 0
	end
	return math.sin(2 * math.pi * HelperWash.SPRAY_SWEEP_HZ * t + seed * 2 * math.pi)
end

-- How each tool sits in the hand, from the Grip's frame (the arm's length is the Grip's -Y). The tool's Handle part
-- goes to the Grip; this turns it so it points along the arm into the work. Tuned on Sync's Studio pictures (the
-- brush and towel read right). The shampoo and shower are aimed instead (see aimTool): their grip at the hand and
-- their business end pointed at the cat, since fixed angles had the bottle sideways and the shower back to front.
local hold: { [string]: CFrame }? = nil -- built on first use (the specs' runner has no CFrame)
local function holdFor(phase: string): CFrame
	if hold == nil then
		hold = {
			scrub = CFrame.Angles(-math.pi / 2, 0, 0), -- the brush's length along the arm, bristles at the coat
			dry = CFrame.new(0, -0.15, 0), -- the towel flat in the palm
		}
	end
	return (hold :: { [string]: CFrame })[phase] or CFrame.identity
end

export type Phase = string

function HelperWash.phase(progress: number): Phase
	if progress < HelperWash.SOAP_UNTIL then
		return "soap"
	elseif progress < HelperWash.SCRUB_UNTIL then
		return "scrub"
	elseif progress < HelperWash.RINSE_UNTIL then
		return "rinse"
	end
	return "dry"
end

-- Where the step works, as spots on the cat's coat (issue 1137, Derek 2026-11-27: "the helper should pretty much be
-- actually touching the cat with the brush make the helper lean over if needed"). `u` runs across the cat toward the
-- helper (0 the middle of the back, 1 the side facing them), `v` along it (-1 to 1 of half its length). `hover` is how
-- far above the coat the tool's contact point stays: 0 touches, below 0 presses into the fur, and the shampoo and
-- shower keep the hand up over the back. The left hand gets its own spot (lu, lv, lhover). Runtime finds the coat
-- under each spot with a ray and solves the lean and arm turns that put the tool there (HelperWash.solve).
export type Target = {
	u: number,
	v: number,
	hover: number,
	lu: number,
	lv: number,
	lhover: number,
	headPitch: number, -- positive looks down, on top of the lean
	headYaw: number,
	beat: boolean, -- a stroke, squeeze or pat lands now
}

local TAU = 2 * math.pi
local BEAT_WINDOW = 0.06 -- share of a cycle counted as the landing

-- True when `cycle` (a running count of cycles) is within the landing window of a whole cycle.
local function landing(cycle: number): boolean
	local f = cycle % 1
	return f < BEAT_WINDOW
end

local function scrub(t: number, seed: number, still: boolean): Target
	local strokeTime = HelperWash.STROKES / HelperWash.STROKE_HZ
	local burst = strokeTime + HelperWash.MOVE
	local shifted = t + seed * burst
	local n = math.floor(shifted / burst)
	local w = shifted - n * burst
	local patches = HelperWash.PATCHES
	local here = patches[n % #patches + 1]
	local nextPatch = patches[(n + 1) % #patches + 1]
	local u, v = here[1], here[2]
	local hover = HelperWash.PRESS
	local beat = false
	if not still then
		if w < strokeTime then
			-- strokes along the coat with the bristles in the fur
			local cycle = w * HelperWash.STROKE_HZ
			v += HelperWash.STROKE_LENGTH * math.sin(TAU * cycle)
			beat = landing(cycle + 0.25) or landing(cycle + 0.75)
		else
			-- the brush lifts off, moves to the next patch and comes down again
			local k = (w - strokeTime) / HelperWash.MOVE
			local e = k * k * (3 - 2 * k)
			u = here[1] + (nextPatch[1] - here[1]) * e
			v = here[2] + (nextPatch[2] - here[2]) * e
			hover = HelperWash.PRESS + HelperWash.LIFT * math.sin(math.pi * k)
		end
	end
	return {
		u = u,
		v = v,
		hover = hover,
		lu = 0.85,
		lv = if here[2] > 0 then -0.45 else 0.45, -- the free hand steadies the other end
		lhover = 0,
		headPitch = HelperWash.LOOK,
		headYaw = -v * math.rad(10),
		beat = beat,
	}
end

local function soap(t: number, seed: number, still: boolean): Target
	local hz = 1.2
	local cycle = (t + seed) * hz
	local squeeze = if still then 0 else math.max(0, math.sin(TAU * cycle)) ^ 3
	local along = if still then 0 else math.sin(TAU * 0.35 * (t + seed * 3))
	return {
		u = 1, -- mid flank, below the head
		v = -0.05 + 0.15 * along,
		hover = HelperWash.POUR_HOVER - 0.06 * squeeze,
		lu = 0.85,
		lv = -0.4,
		lhover = 0,
		headPitch = HelperWash.LOOK,
		headYaw = -math.rad(8) * along,
		beat = not still and landing(cycle - 0.25),
	}
end

local function rinse(t: number, seed: number, still: boolean): Target
	local sweep = if still then 0 else math.sin(TAU * 0.45 * t + seed * TAU)
	local across = if still then 0 else math.sin(TAU * 0.2 * t + seed)
	local ruffle = if still then 0 else math.sin(TAU * 3 * t + seed)
	return {
		u = 1 - 0.1 * (1 + across) / 2, -- mid flank, below the head and ears
		v = -0.1 + 0.3 * sweep,
		hover = HelperWash.SPRAY_HOVER,
		lu = 0.8,
		lv = 0.15 * sweep - 0.45 + 0.08 * ruffle, -- the free hand works the water into the fur behind the spray
		lhover = 0,
		headPitch = HelperWash.LOOK,
		headYaw = -math.rad(9) * sweep,
		beat = false,
	}
end

local function dry(t: number, seed: number, still: boolean): Target
	local hz = 1.8
	local cycle = (t + seed) * hz
	local s = if still then 0 else math.sin(TAU * cycle)
	return {
		u = 0.85,
		v = 0.05, -- (44ce7a6: at 0.3 a towel corner dipped into the head)
		hover = HelperWash.PAT_LIFT * math.max(0, s), -- down onto the coat, then up
		lu = 0.9,
		lv = -0.3,
		lhover = HelperWash.PAT_LIFT * math.max(0, -s), -- the hands take turns
		headPitch = HelperWash.LOOK,
		headYaw = 0,
		beat = not still and (landing(cycle - 0.5) or landing(cycle)),
	}
end

function HelperWash.target(phase: Phase, t: number, seed: number, still: boolean): Target
	if phase == "soap" then
		return soap(t, seed, still)
	elseif phase == "rinse" then
		return rinse(t, seed, still)
	elseif phase == "dry" then
		return dry(t, seed, still)
	end
	return scrub(t, seed, still)
end

-- Solves joint angles `q` (changed in place and returned) so that `fk(q)` meets `target`, by damped least squares
-- (a few Levenberg-Marquardt steps, warm started from last frame's `q`, so each frame takes one or two). `fk` returns
-- the residual's parts as a list matching `target` (the hand's x, y, z, plus any soft wishes such as "lean little").
-- Each angle stays within lo..hi. Pure, for the specs.
function HelperWash.solve(
	q: { number },
	lo: { number },
	hi: { number },
	fk: ({ number }) -> { number },
	target: { number },
	iterations: number
): { number }
	local n, h, damping = #q, 1e-3, 1e-2
	for _ = 1, iterations do
		local f = fk(q)
		local m = #target
		local r = table.create(m, 0)
		for i = 1, m do
			r[i] = f[i] - target[i]
		end
		local jac: { { number } } = {}
		for j = 1, n do
			local was = q[j]
			q[j] = was + h
			local g = fk(q)
			q[j] = was
			local col: { number } = table.create(m, 0)
			for i = 1, m do
				col[i] = (g[i] - f[i]) / h
			end
			jac[j] = col
		end
		-- (J'J + damping) dq = -J'r, by Gaussian elimination on the small n by n system
		local a: { { number } } = {}
		for i = 1, n do
			local row: { number } = table.create(n + 1, 0)
			for j = 1, n do
				local sum = 0
				for k = 1, m do
					sum += jac[i][k] * jac[j][k]
				end
				row[j] = sum + (if i == j then damping else 0)
			end
			local rhs = 0
			for k = 1, m do
				rhs -= jac[i][k] * r[k]
			end
			row[n + 1] = rhs
			a[i] = row
		end
		for col = 1, n do
			local pivot = col
			for i = col + 1, n do
				if math.abs(a[i][col]) > math.abs(a[pivot][col]) then
					pivot = i
				end
			end
			a[col], a[pivot] = a[pivot], a[col]
			local p = a[col][col]
			if math.abs(p) < 1e-12 then
				return q
			end
			for i = col + 1, n do
				local factor = a[i][col] / p
				for j = col, n + 1 do
					a[i][j] -= factor * a[col][j]
				end
			end
		end
		local dq = table.create(n, 0)
		for i = n, 1, -1 do
			local sum = a[i][n + 1]
			for j = i + 1, n do
				sum -= a[i][j] * dq[j]
			end
			dq[i] = sum / a[i][i]
		end
		for j = 1, n do
			q[j] = math.clamp(q[j] + dq[j], lo[j], hi[j])
		end
	end
	return q
end

-- Runtime ----------------------------------------------------------------------------------------------------------

export type State = {
	phase: Phase?,
	cur: Target?, -- the eased pose
	tool: Model?,
	toolPhase: Phase?,
	handle: CFrame?, -- the tool's pivot from its Handle
	aim: CFrame?, -- aimed tools: the frame of the business end (X) and its up side (Y), in the model's build space
	build: CFrame?, -- aimed tools: the model's pivot in its build space (the grip is the build origin)
	ray: RaycastParams?,
	emitter: ParticleEmitter?,
	beam: Beam?,
	a0: Attachment?,
	a1: Attachment?,
	cat: Model?,
	bodyCat: Model?, -- the cat bodyParts and bodyBox were measured on
	bodyParts: { Instance }, -- that cat's own body parts (its _Body parts), the only coat the spots land on
	bodyBox: CFrame?, -- their box, turned as the cat's pivot (world)
	bodySize: Vector3?,
	beatWas: boolean,
	strokes: number,
	spotR: Vector3?, -- the worked spots, eased (world)
	spotL: Vector3?,
	qR: { number }, -- the right side's solve: step in (studs), lean, arm raise, sideways turn (radians), warm started
	qL: { number }, -- the left arm's: raise, sideways turn (the step and lean are the right side's)
	room: number, -- studs the helper steps in (stepOf)
	lean: number, -- the eased fixed lean (radians)
	contact: Vector3, -- the tool's contact point in the Grip's frame (the bristles' face, the towel's underside)
	rayAt: number, -- when the coat rays last ran (RAY_HZ)
	rayPhase: Phase?, -- the step they ran for
	coat: Vector3?, -- the right hand's spot on the coat this frame (the shampoo and shower point at it)
	head: Model?, -- bodyCat's head (its _Head model), kept clear of the shampoo and shower
	headBox: CFrame?, -- its box when the rays last ran (world)
	headSize: Vector3?,
	shown: { number }, -- the step and lean last put on the staff model's WashStep and WashLean (for Studio checks)
	spray: boolean, -- (helperSpray) this wash uses the sprayer
	beamPhase: Phase?, -- the step the beam's colour was last set for
	puffPhase: Phase?, -- the step the puffs' colour was last set for
	sprayCat: Model?, -- (helperSpray) the cat sprayBackBy was measured for
	sprayBackBy: number, -- (helperSpray) studs back for that cat (sprayBack)
	missing: Phase?, -- the step whose tool was missing from Assets (tried again on the next step)
	rayR: Ray?, -- their last hits (the right hand's, the left's)
	rayL: Ray?,
}

-- One coat ray's result (coatAt), kept between rays: where it hit, the way out, the spot's move per u and per v,
-- and the u and v it was cast for.
type Ray = { hit: Vector3, out: Vector3, perU: Vector3, perV: Vector3, u: number, v: number }

-- CustomerMotion's forward reach for one staff rig: the Grip's world frame (right hand, or GripL when `left`) with the
-- waist leaned `lean` and that arm raised `arm` and turned `side`; nil when the rig has no such hand.
export type Reach = {
	-- the Grip's world frame (right hand, or GripL when `left`) with the helper stepped in `step` studs, the waist
	-- leaned `lean` and that arm raised `arm` and turned `side`; nil when the rig has no such hand
	hand: (step: number, lean: number, arm: number, side: number, left: boolean) -> CFrame?,
	home: () -> CFrame, -- the Body part's frame where the server put the helper (no step, no lean)
	depth: number, -- studs from the Body part's middle to its front
}

function HelperWash.new(): State
	return {
		rayAt = -math.huge,
		shown = { -1, -1 },
		beatWas = false,
		strokes = 0,
		qR = { 0, 0, HelperWash.REACH, 0 },
		qL = { HelperWash.REACH, 0 },
		room = 0,
		lean = 0,
		bodyParts = {},
		contact = Vector3.new(0, -0.25, 0),
		spray = false,
		sprayBackBy = HelperWash.SPRAY_BACK,
	}
end

function HelperWash.on(): boolean
	return LiveFlags.OFF_BY_DEFAULT[HelperWash.FLAG] == true and LiveFlags.isOn(HelperWash.FLAG)
end

function HelperWash.spraying(): boolean
	return LiveFlags.OFF_BY_DEFAULT[HelperWash.SPRAY_FLAG] == true
		and LiveFlags.isOn(HelperWash.SPRAY_FLAG)
end

-- The helper's cat in their stand, or nil.
local function catOf(staff: Model): Model?
	local parent = staff.Parent
	local prefix = "CleanACat_NPC_Staff_"
	if parent == nil or string.sub(staff.Name, 1, #prefix) ~= prefix then
		return nil
	end
	local found = parent:FindFirstChild(`WorkerCat_{string.sub(staff.Name, #prefix + 1)}`)
	return if found and found:IsA("Model") then found :: Model else nil
end

-- The cat's body: its own _Body parts (no head, tail or legs) and their box, turned as the cat's pivot. The whole
-- model's box took in the tail and the head, so on the sitting stand cats the spots fell on the tail and by the head
-- (Sync-Agent's rerun on c4a3ffd: the brush nearest the Tail 70% of the time, the towel by the head, the shampoo over
-- the Tail in 224 of 269 samples). Measured once a cat: the stand cat never moves while it is washed. Nil with no
-- body parts, so the caller keeps the model's box.
local function bodyOf(state: State, cat: Model): (CFrame?, Vector3?)
	if state.bodyCat ~= cat then
		local parts: { Instance } = {}
		for _, child in cat:GetChildren() do
			if child:IsA("BasePart") and string.sub(child.Name, -5) == "_Body" then
				table.insert(parts, child)
			end
		end
		state.bodyCat = cat
		state.bodyParts = parts
		state.head = nil
		for _, child in cat:GetChildren() do
			if child:IsA("Model") and string.sub(child.Name, -5) == "_Head" then
				state.head = child :: Model
			end
		end
		state.bodyBox, state.bodySize = nil, nil
		if #parts > 0 then
			local turn = cat:GetPivot().Rotation
			local lo = Vector3.one * math.huge
			local hi = -lo
			for _, item in parts do
				local part = item :: BasePart
				local half = part.Size / 2
				for _, corner in
					{
						Vector3.new(-1, -1, -1),
						Vector3.new(-1, -1, 1),
						Vector3.new(-1, 1, -1),
						Vector3.new(-1, 1, 1),
						Vector3.new(1, -1, -1),
						Vector3.new(1, -1, 1),
						Vector3.new(1, 1, -1),
						Vector3.new(1, 1, 1),
					}
				do
					local point =
						turn:PointToObjectSpace(part.CFrame:PointToWorldSpace(half * corner))
					lo = lo:Min(point)
					hi = hi:Max(point)
				end
			end
			state.bodyBox = turn * CFrame.new((lo + hi) / 2)
			state.bodySize = hi - lo
		end
	end
	return state.bodyBox, state.bodySize
end

-- The cat's coat under spot (u, v) on the helper's side (see Target), the way out of the coat there, and how far
-- the spot moves per unit of u and of v (so a reused hit can follow the stroke between rays, RAY_HZ).
--   top    (shampoo, shower: the hand stays over the back) a ray straight down onto the whole cat over the body's
--          box, so the bottle never presses into the head above the body (Sync-Agent's run on e4bc0f9: Sam's bottle
--          at -0.05 on the head)
--   flank  (brush, towel) a level ray from the helper's side in onto the body parts only. The stand cats sit up, so
--          a ray down onto their body met the body's top under the head, and the brush and towel worked by the head
--          and tail (0 of the samples nearest the Body on e4bc0f9). u picks the height: 1 at 0.55 of the body's height
--          (mid flank, over PR 1192's low rim on the helper's side), 0.6 at 0.61; v runs along it.
local function coatAt(
	state: State,
	cat: Model,
	box: CFrame,
	size: Vector3,
	toward: Vector3,
	u: number,
	v: number,
	flank: boolean
): (Vector3, Vector3, Vector3, Vector3)
	-- across is the box side that faces the helper (the sitting cat's body is wider than it is long, so its longer
	-- side is not its length)
	local out = toward - box.Position
	local alongX = math.abs(out:Dot(box.RightVector)) < math.abs(out:Dot(box.LookVector))
	local length = if alongX then box.RightVector else box.LookVector
	local width = if alongX then box.LookVector else box.RightVector
	local halfLength = (if alongX then size.X else size.Z) / 2
	local halfWidth = (if alongX then size.Z else size.X) / 2
	local side = if out:Dot(width) >= 0 then 1 else -1
	local params = state.ray
	if params == nil then
		local made = RaycastParams.new()
		made.FilterType = Enum.RaycastFilterType.Include
		state.ray = made
		params = made
	end
	local p = params :: RaycastParams
	local along = length * (math.clamp(v, -1, 1) * halfLength * 0.75)
	if flank then
		local outward = width * side
		local height = size.Y * (0.55 + 0.15 * (1 - math.clamp(u, 0, 1))) - size.Y / 2
		local at = box.Position + along + Vector3.yAxis * height
		p.FilterDescendantsInstances = if state.bodyCat == cat and #state.bodyParts > 0
			then state.bodyParts
			else { cat }
		local hit =
			Workspace:Raycast(at + outward * (halfWidth + 1.5), -outward * (halfWidth + 2), p)
		local perU = Vector3.yAxis * (-0.15 * size.Y)
		local perV = length * (halfLength * 0.75)
		if hit then
			return hit.Position, outward, perU, perV
		end
		return at + outward * halfWidth, outward, perU, perV
	end
	local at = box.Position + along + width * (side * math.clamp(u, 0, 1) * halfWidth * 0.85)
	local top = box.Position.Y + size.Y / 2
	-- onto the body only, so the hit never jumps up onto the head between rays (the rinse hand snapped 1.3 studs on
	-- fd3b241); the head is kept clear by clearOfHead instead
	p.FilterDescendantsInstances = if state.bodyCat == cat and #state.bodyParts > 0
		then state.bodyParts
		else { cat }
	local start = math.max(top, cat:GetPivot().Position.Y) + 3
	local hit = Workspace:Raycast(
		Vector3.new(at.X, start, at.Z),
		Vector3.new(0, -(start - top + size.Y + 1), 0),
		p
	)
	local perU = width * (side * halfWidth * 0.85)
	local perV = length * (halfLength * 0.75)
	return if hit then hit.Position else Vector3.new(at.X, top, at.Z), Vector3.yAxis, perU, perV
end

-- A point `p` in a box's own frame (the box `size` grown by `clear` on every side) moved out of it the shortest way
-- sideways (`up`: the world's up in that frame; never up or down); a point outside is left alone. Pure, for the specs.
function HelperWash.clearOf(p: Vector3, size: Vector3, clear: number, up: Vector3): Vector3
	local half = size / 2 + Vector3.one * clear
	if math.abs(p.X) >= half.X or math.abs(p.Y) >= half.Y or math.abs(p.Z) >= half.Z then
		return p
	end
	local best = Vector3.zero
	local bestDepth = math.huge
	for _, axis in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
		local at = p:Dot(axis)
		local extent = half:Dot(axis)
		for _, sign in { 1, -1 } do
			if math.abs(axis:Dot(up)) < 0.5 then -- sideways only: the box's axes that are about level
				local depth = extent - at * sign
				if depth < bestDepth then
					bestDepth = depth
					best = axis * (sign * depth)
				end
			end
		end
	end
	return p + best
end

-- `to`, at most SPOT_SPEED * dt from `from`.
local function capped(from: Vector3?, to: Vector3, dt: number): Vector3
	if from == nil then
		return to
	end
	local move = to - (from :: Vector3)
	local most = HelperWash.SPOT_SPEED * math.max(dt, 0)
	if move.Magnitude <= most then
		return to
	end
	return (from :: Vector3) + move.Unit * most
end

local function follow(from: Vector3?, to: Vector3, dt: number): Vector3
	if from == nil then
		return to
	end
	return to + ((from :: Vector3) - to) * math.exp(-HelperWash.FOLLOW * dt)
end

local LO_R, HI_R = table.freeze({ 0, 0, 0, 0 }), table.freeze({ 0, 0, 0, 0 }) -- built on first use (no math at load)
local LO_L, HI_L = table.freeze({ 0, 0 }), table.freeze({ 0, 0 })
local bounds = false
local function setBounds()
	if not bounds then
		bounds = true
		LO_R = table.freeze({ -HelperWash.BACK, 0, HelperWash.ARM_MIN, -HelperWash.SIDE_MAX })
		HI_R = table.freeze({
			HelperWash.STEP_MAX,
			HelperWash.LEAN_MAX,
			HelperWash.ARM_MAX,
			HelperWash.SIDE_MAX,
		})
		LO_L = table.freeze({ HelperWash.ARM_MIN, -HelperWash.SIDE_MAX })
		HI_L = table.freeze({ HelperWash.ARM_MAX, HelperWash.SIDE_MAX })
	end
end

-- How far the helper steps in (the fixed fallback): up to CAT_GAP short of the near side of the cat's body box,
-- along the way the helper faces, less the helper's half depth; never more than STEP_MAX, never back.
local function stepOf(reach: Reach, box: CFrame, size: Vector3): number
	local home = reach.home()
	local ahead = Vector3.new(home.LookVector.X, 0, home.LookVector.Z)
	if ahead.Magnitude < 1e-3 then
		return 0
	end
	ahead = ahead.Unit
	local extent = math.abs(ahead:Dot(box.RightVector)) * size.X / 2
		+ math.abs(ahead:Dot(box.UpVector)) * size.Y / 2
		+ math.abs(ahead:Dot(box.LookVector)) * size.Z / 2
	local near = (box.Position - home.Position):Dot(ahead) - extent
	return math.clamp(near - reach.depth - HelperWash.CAT_GAP, 0, HelperWash.STEP_MAX)
		- HelperWash.BACK
end

-- Lays the step over `pose` by `amount`: the spots on the coat this frame, then the lean and arm turns that put the
-- tool and the free hand on them. Returns the arms' sideways turns (left, right) and the waist's lean for
-- CustomerMotion, or nil (leaving `pose` alone) when there is no cat to wash, so the caller keeps StaffPose.scrub.
function HelperWash.pose(
	state: State,
	staff: Model,
	pose: { armL: number, armR: number, headPitch: number, headYaw: number },
	now: number,
	seed: number,
	amount: number,
	still: boolean,
	dt: number,
	reach: Reach
): (number?, number?, number?, number?)
	local cat = catOf(staff)
	local progress = if cat then cat:GetAttribute(WorkerRules.PROGRESS_ATTRIBUTE) else nil
	if cat == nil or type(progress) ~= "number" then
		state.cat = nil
		return nil, nil, nil, nil
	end
	local catModel = cat :: Model
	state.cat = catModel
	local phase = HelperWash.phase(progress :: number)
	state.phase = phase
	local want = HelperWash.target(phase, now, seed, still)
	state.cur = want
	local fresh = state.bodyCat ~= catModel
	local bodyBox, bodySize = bodyOf(state, catModel)
	local box: CFrame, size: Vector3
	if bodyBox and bodySize then
		box, size = bodyBox, bodySize
	else
		box, size = catModel:GetBoundingBox()
	end
	if HelperWash.spraying() then
		-- (helperSpray) a fixed stance a step back, the sprayer aimed at the cat: nothing to solve, nothing to jitter
		state.spray = true
		local sweep = HelperWash.sweep(now, seed, still)
		state.coat = box.Position
			+ box.LookVector * (sweep * HelperWash.SPRAY_SWEEP * size.Z / 2)
			+ box.UpVector * (HelperWash.SPRAY_LIFT * size.Y)
		local a = math.clamp(amount, 0, 1)
		if state.sprayCat ~= catModel then
			-- once per cat, from the whole cat (head and mud too): the sprayer stays clear of all of it (#1307)
			state.sprayCat = catModel
			local hand = reach.hand(0, 0, HelperWash.SPRAY_ARM_R, 0, false)
			local wholeBox, wholeSize = catModel:GetBoundingBox()
			state.sprayBackBy = if hand
				then HelperWash.sprayBack(
					hand.Position,
					reach.home().LookVector,
					boxCorners(wholeBox, wholeSize)
				)
				else HelperWash.SPRAY_BACK
		end
		local back = -state.sprayBackBy
		if state.shown[1] ~= back or state.shown[2] ~= 0 then
			state.shown[1], state.shown[2] = back, 0
			staff:SetAttribute("WashStep", back)
			staff:SetAttribute("WashLean", 0)
		end
		pose.armR += (HelperWash.SPRAY_ARM_R - pose.armR) * a
		pose.armL += (HelperWash.SPRAY_ARM_L - pose.armL) * a
		pose.headPitch += (HelperWash.SPRAY_LOOK - pose.headPitch) * a
		pose.headYaw += (-sweep * math.rad(8) - pose.headYaw) * a
		return HelperWash.SPRAY_SIDE_L * a, 0, 0, back * a
	end
	state.spray = false
	local aimed = phase == "soap" or phase == "rinse"
	local lastR: Ray? = state.rayR
	local lastL: Ray? = state.rayL
	if
		fresh
		or state.phase ~= state.rayPhase
		or now - state.rayAt >= 1 / HelperWash.RAY_HZ
		or now < state.rayAt
		or lastR == nil
		or lastL == nil
	then
		local from = staff:GetPivot().Position
		local h, o, pu, pv = coatAt(state, catModel, box, size, from, want.u, want.v, true)
		lastR = { hit = h, out = o, perU = pu, perV = pv, u = want.u, v = want.v }
		h, o, pu, pv = coatAt(state, catModel, box, size, from, want.lu, want.lv, true)
		lastL = { hit = h, out = o, perU = pu, perV = pv, u = want.lu, v = want.lv }
		state.rayAt = now
		state.rayPhase = state.phase
		local head = state.head
		if head and head.Parent then
			state.headBox, state.headSize = head:GetBoundingBox()
		else
			state.headBox, state.headSize = nil, nil
		end
		state.rayR, state.rayL = lastR, lastL
	end
	local rayR = lastR :: Ray
	local rayL = lastL :: Ray
	-- between rays the spot slides along the coat by the change in u and v (the strokes stay crisp)
	local hitR = rayR.hit + rayR.perU * (want.u - rayR.u) + rayR.perV * (want.v - rayR.v)
	local hitL = rayL.hit + rayL.perU * (want.lu - rayL.u) + rayL.perV * (want.lv - rayL.v)
	state.coat = hitR
	local spotR = hitR + rayR.out * want.hover
	local headBox, headSize = state.headBox, state.headSize
	if aimed and headBox and headSize then
		local inHead = (headBox :: CFrame):PointToObjectSpace(spotR)
		local up = (headBox :: CFrame):VectorToObjectSpace(Vector3.yAxis)
		spotR = (headBox :: CFrame):PointToWorldSpace(
			HelperWash.clearOf(inHead, headSize :: Vector3, HelperWash.HEAD_CLEAR, up)
		)
	end
	local spotL = hitL + rayL.out * want.lhover
	state.spotR = capped(state.spotR, follow(state.spotR, spotR, dt), dt)
	state.spotL = follow(state.spotL, spotL, dt)
	setBounds()
	-- the right hand: the aimed tools (shampoo, shower) put the hand itself on the spot, the others their contact point
	local contact = if aimed then Vector3.zero else state.contact
	local tr = state.spotR :: Vector3
	local hit = true
	local step = stepOf(reach, box, size)
	local leanTo = math.rad(HelperWash.LEANS[phase] or 0)
	state.lean = leanTo + (state.lean - leanTo) * math.exp(-HelperWash.LEAN_EASE * dt)
	local lo = table.clone(LO_R)
	local hi = table.clone(HI_R)
	lo[1], hi[1] = step, step
	lo[2], hi[2] = state.lean, state.lean
	state.room = step
	state.qR[1], state.qR[2] = step, state.lean
	HelperWash.solve(state.qR, lo, hi, function(q: { number }): { number }
		local grip = reach.hand(q[1], q[2], q[3], q[4], false)
		if grip == nil then
			hit = false
			return { tr.X, tr.Y, tr.Z, 0, 0 }
		end
		local p = grip * contact
		return { p.X, p.Y, p.Z, q[1] * HelperWash.STEP_COST, q[2] * HelperWash.LEAN_COST }
	end, { tr.X, tr.Y, tr.Z, 0, 0 }, 3)
	if not hit then
		state.cat = nil
		return nil, nil, nil, nil
	end
	local stepIn, lean = state.qR[1], state.qR[2]
	-- what the client puts on the helper, for Studio checks (Review-QA on fd3b241: the step read 0.22 with STEP_MAX 0)
	local shownStep = math.round(stepIn * 100) / 100
	local shownLean = math.round(math.deg(lean) * 10) / 10
	if state.shown[1] ~= shownStep or state.shown[2] ~= shownLean then
		state.shown[1], state.shown[2] = shownStep, shownLean
		staff:SetAttribute("WashStep", shownStep)
		staff:SetAttribute("WashLean", shownLean)
	end
	local tl = state.spotL :: Vector3
	HelperWash.solve(state.qL, LO_L, HI_L, function(q: { number }): { number }
		local grip = reach.hand(stepIn, lean, q[1], q[2], true)
		if grip == nil then
			return { tl.X, tl.Y, tl.Z }
		end
		local p = grip.Position
		return { p.X, p.Y, p.Z }
	end, { tl.X, tl.Y, tl.Z }, 3)
	local a = math.clamp(amount, 0, 1)
	pose.armR += (state.qR[3] - pose.armR) * a
	pose.armL += (state.qL[1] - pose.armL) * a
	pose.headPitch += (want.headPitch - pose.headPitch) * a
	pose.headYaw += (want.headYaw - pose.headYaw) * a
	return state.qL[2] * a, state.qR[4] * a, lean * a, stepIn * a
end

local function dropTool(state: State)
	local tool = state.tool
	state.tool = nil
	state.toolPhase = nil
	state.handle = nil
	state.aim = nil
	state.build = nil
	local emitter = state.emitter
	state.emitter = nil
	state.a0 = nil
	state.puffPhase = nil
	state.missing = nil
	if emitter then
		emitter:Destroy() -- (helperSpray) it may sit on the water's end, outside the tool
	end
	if tool then
		tool:Destroy()
	end
end

local function hideBeam(state: State)
	local beam = state.beam
	if beam and beam.Enabled then
		beam.Enabled = false
	end
end

local function makeTool(state: State, phase: Phase)
	dropTool(state)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local name = if state.spray then HelperWash.SPRAY_TOOL else HelperWash.TOOLS[phase]
	local asset = if assets then assets:FindFirstChild(name) else nil
	if asset == nil or not asset:IsA("Model") then
		state.toolPhase = phase -- try again on the next step, not every frame
		return
	end
	local tool = asset:Clone() :: Model
	tool.Name = "CleanACat_Fx_HelperTool"
	for _, item in tool:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		elseif item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy()
		end
	end
	local handle = tool:FindFirstChild("Handle")
	local pivot = tool:GetPivot()
	state.handle = if handle and handle:IsA("BasePart")
		then (handle :: BasePart).CFrame:ToObjectSpace(pivot)
		else CFrame.identity
	-- the brush and towel meet the coat with the far side of the tool from the palm (along the Grip's -Y, out of the
	-- hand): the solve puts that point on the spot (issue 1137)
	if not state.spray and (phase == "scrub" or phase == "dry") then
		local inGrip = holdFor(phase) * (state.handle :: CFrame) * pivot:Inverse()
		local box, size = tool:GetBoundingBox()
		local low = math.huge
		for _, x in { -0.5, 0.5 } do
			for _, y in { -0.5, 0.5 } do
				for _, z in { -0.5, 0.5 } do
					local corner = inGrip * (box * Vector3.new(x * size.X, y * size.Y, z * size.Z))
					low = math.min(low, corner.Y)
				end
			end
		end
		local middle = inGrip * box.Position
		state.contact = Vector3.new(middle.X, low, middle.Z)
	end
	-- the puffs come from the business end: the shower's Nozzle, else the tool's middle
	local nozzle = tool:FindFirstChild("Nozzle", true)
	-- aimed tools, read while the copy still sits where Model-Agent built it (its grip at the origin): the shower
	-- sprays out of its Nozzle (the head's +X), the shampoo bottle pours out of its cap (+Y)
	local spray: Vector3? = nil
	if state.spray then
		-- the sprayer's wand points along its Nozzle's +Y (Model-Agent's build: the model's front)
		spray = if nozzle and nozzle:IsA("Attachment")
			then (nozzle :: Attachment).WorldCFrame.UpVector
			else pivot.LookVector
	elseif phase == "rinse" and nozzle and nozzle:IsA("Attachment") then
		spray = ((nozzle :: Attachment).Parent :: any).CFrame.RightVector
	elseif phase == "soap" then
		spray = Vector3.yAxis
	end
	if spray then
		local a = (spray :: Vector3).Unit
		local up = if math.abs(a.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
		local b = (up - a * a:Dot(up)).Unit
		state.aim = CFrame.fromMatrix(Vector3.zero, a, b, a:Cross(b))
		state.build = pivot
	end
	local at: Attachment
	if nozzle and nozzle:IsA("Attachment") then
		at = nozzle :: Attachment
	else
		at = Instance.new("Attachment")
		at.Name = "CleanACat_Fx_HelperTip"
		at.Parent = if handle and handle:IsA("BasePart") then handle else tool.PrimaryPart
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "CleanACat_Fx_HelperPuff"
	emitter.Enabled = false
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.45, 0.7)
	emitter.Speed = NumberRange.new(0.6, 1.4)
	emitter.SpreadAngle = Vector2.new(70, 70)
	emitter.Acceleration = Vector3.new(0, -2, 0)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.4, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.LightEmission = 0.2
	emitter.Color = ColorSequence.new(
		if phase == "soap"
			then Color3.fromRGB(150, 200, 255)
			elseif phase == "scrub" then Color3.fromRGB(250, 252, 255)
			else Color3.fromRGB(190, 225, 255)
	)
	emitter.Parent = at
	state.emitter = emitter
	state.a0 = at
	state.tool = tool
	state.toolPhase = phase
	tool.Parent = Workspace
end

-- The water line from the nozzle into the fur while rinsing (as ShowerStream, one per helper).
local function showBeam(state: State, from: Attachment, to: Vector3, now: number)
	local beam = state.beam
	local a1 = state.a1
	if beam == nil or a1 == nil then
		local endAt = Instance.new("Attachment")
		endAt.Name = "CleanACat_Fx_HelperWaterEnd"
		endAt.Parent = Workspace.Terrain
		local b = Instance.new("Beam")
		b.Name = "CleanACat_Fx_HelperWater"
		b.Color = ColorSequence.new(Color3.fromRGB(190, 225, 255))
		b.Transparency = NumberSequence.new(0.35)
		b.LightEmission = 0.3
		b.FaceCamera = true
		b.Segments = 6
		b.Parent = Workspace.Terrain
		beam = b
		a1 = endAt
		state.beam = b
		state.a1 = endAt
	end
	local line = beam :: Beam
	local endAt = a1 :: Attachment
	line.Attachment0 = from
	endAt.WorldPosition = to
	line.Attachment1 = endAt
	local k = 1 + 0.15 * math.sin(now * math.pi * 2 * 9)
	if LiveFlags.isOn(HelperWash.BLUE_FLAG) then
		local camera = Workspace.CurrentCamera
		local middle = (from.WorldPosition + to) / 2
		local w0, w1 =
			HelperWash.blueWidths(if camera then (camera.CFrame.Position - middle).Magnitude else 0)
		line.Width0 = w0 * k
		line.Width1 = w1 * k
	else
		line.Width0 = 0.08 * k
		line.Width1 = 0.15 * k
	end
	if not line.Enabled then
		line.Enabled = true
	end
end

-- The client's Audio module (Sound-Agent's cues), found once; nil if it is not there.
local audioLoaded = false
local audio: any = nil
local function audioModule(): any
	if not audioLoaded then
		audioLoaded = true
		local effects = script.Parent
		local client = if effects then effects.Parent else nil
		local folder = if client then client:FindFirstChild("Audio") else nil
		if folder and folder:IsA("ModuleScript") then
			local ok, found = pcall(require, folder)
			audio = if ok then found else nil
		end
	end
	return audio
end

-- Where an aimed tool goes: its grip at the hand and its business end pointed at `centre` (the hand's spot on the
-- coat, so the pour and the spray follow the arm's sweep), its up side kept up. `aim` is from makeTool. `pour` tips
-- the end further down (the shampoo).
local function aimTool(hand: CFrame, centre: Vector3, aim: CFrame, pour: number): CFrame
	local at = hand.Position
	-- the hand stands out from the flank and the tool points in at its spot on the coat (44ce7a6: poured from over
	-- the back, the bottle met the head that sits right above a stand cat's body)
	local toward = centre - at
	local A = if toward.Magnitude > 1e-3 then toward.Unit else -hand.UpVector
	if pour > 0 then
		A = (A - Vector3.yAxis * pour).Unit
	end
	local B = Vector3.yAxis - A * A:Dot(Vector3.yAxis)
	if B.Magnitude < 0.1 then
		B = hand.LookVector - A * A:Dot(hand.LookVector)
	end
	B = B.Unit
	local world = CFrame.fromMatrix(Vector3.zero, A, B, A:Cross(B))
	return CFrame.new(at) * world * aim:Inverse()
end

-- Where the water meets the fur: the first point on the cat along the spray (Sync 2026-11-27: aiming at the
-- middle put the line's end half a stud inside the coat), else the middle.
local function waterEnd(state: State, cat: Model, from: Vector3, centre: Vector3): Vector3
	local params = state.ray
	if params == nil then
		local made = RaycastParams.new()
		made.FilterType = Enum.RaycastFilterType.Include
		state.ray = made
		params = made
	end
	local p = params :: RaycastParams
	-- the body only, so the water's end never lands on the head above the flank (843c8af)
	p.FilterDescendantsInstances = if state.bodyCat == cat and #state.bodyParts > 0
		then state.bodyParts
		else { cat }
	local toward = centre - from
	local hit = Workspace:Raycast(from, toward.Unit * (toward.Magnitude + 1), p)
	return if hit then hit.Position else centre
end

-- (helperSpray) The spray from the nozzle to the cat: a white foam line for the soap and scrub, the water line for the
-- rinse, and for the dry no line, only warm puffs of air from the nozzle. The puffs run only in the dry (#1307).
local SPRAY_COLOURS: { [string]: Color3 }? = nil
function HelperWash.sprayEffects(
	state: State,
	cat: Model,
	_tool: Model,
	phase: Phase,
	box: CFrame,
	near: boolean,
	now: number,
	lessSparkle: boolean
)
	if SPRAY_COLOURS == nil then
		SPRAY_COLOURS = {
			soap = Color3.fromRGB(250, 252, 255),
			scrub = Color3.fromRGB(250, 252, 255),
			rinse = Color3.fromRGB(190, 225, 255),
			dry = Color3.fromRGB(255, 244, 226),
		}
	end
	local colours = SPRAY_COLOURS :: { [string]: Color3 }
	local tip = state.a0
	local emitter = state.emitter
	if tip == nil then
		hideBeam(state)
		return
	end
	if phase ~= "dry" then
		showBeam(
			state,
			tip,
			waterEnd(state, cat, tip.WorldPosition, state.coat or box.Position),
			now
		)
		local beam = state.beam
		if beam and state.beamPhase ~= phase then
			state.beamPhase = phase
			local blue = phase == "rinse" and LiveFlags.isOn(HelperWash.BLUE_FLAG)
			beam.Color = ColorSequence.new(if blue then HelperWash.BLUE_RINSE else colours[phase])
			beam.Transparency = NumberSequence.new(
				if blue then HelperWash.BLUE_SEE elseif phase == "rinse" then 0.35 else 0.2
			)
		end
	else
		hideBeam(state)
	end
	if emitter == nil then
		return
	end
	if phase ~= "dry" then
		-- warm air only in the dry step (Sync, #1307): the foam and water show as the line alone
		if emitter.Enabled then
			emitter.Enabled = false
		end
		return
	end
	local at = tip
	if at and emitter.Parent ~= at then
		emitter.Parent = at
	end
	if state.puffPhase ~= phase then
		state.puffPhase = phase
		emitter.Color = ColorSequence.new(colours[phase])
	end
	if not near then
		if emitter.Enabled then
			emitter.Enabled = false
		end
		return
	end
	emitter.Rate = if lessSparkle then 2.5 else 5
	if not emitter.Enabled then
		emitter.Enabled = true
	end
end

-- Puts the tool at the staff's right hand and runs the step's effects. `near`: within NEAR studs of the camera.
function HelperWash.place(
	state: State,
	staff: Model,
	near: boolean,
	now: number,
	lessSparkle: boolean
)
	local phase = state.phase
	local cat = state.cat
	if phase == nil or cat == nil then
		HelperWash.stop(state)
		return
	end
	local key = if state.spray then "spray" else phase
	if state.toolPhase ~= key and state.missing ~= phase then
		if not state.spray and state.beamPhase ~= nil then
			-- helperSpray went off mid-wash: the beam keeps no foam colour into the plain rinse (Review-QA, #1270)
			local beam = state.beam
			if beam then
				beam.Color = ColorSequence.new(Color3.fromRGB(190, 225, 255))
				beam.Transparency = NumberSequence.new(0.35)
			end
			state.beamPhase = nil
		end
		makeTool(state, phase)
		if state.tool then
			state.toolPhase = key
			state.missing = nil
		else
			-- not in Assets: tried again on the next step, not every frame (Review-QA, #1270: "spray" never changed)
			state.toolPhase = nil
			state.missing = phase
		end
		state.beatWas = false
	end
	local tool = state.tool
	local grip = staff:FindFirstChild("Grip", true)
	if tool == nil or grip == nil or not grip:IsA("Attachment") then
		hideBeam(state)
		return
	end
	local hand = (grip :: Attachment).WorldCFrame
	local aim, build = state.aim, state.build
	local box = if state.bodyCat == cat and state.bodyBox
		then state.bodyBox :: CFrame
		else cat:GetPivot() -- the body
	if aim and build then
		-- aimed at the hand's spot on the flank, the pour tipped a little down
		local soap = phase == "soap"
		local centre = state.coat or box.Position
		-- both tipped down: level, the shower's spray line met the head (843c8af). 0.35 (18 to 20 degrees) passed on
		-- 46bb2ad; at 0.6 (31 degrees) the shower's head swung up into the cat's head in 93% of rinse frames (b4bf0d9)
		local pour = if state.spray then 0.1 elseif soap then 0.25 else 0.35
		tool:PivotTo(aimTool(hand, centre, aim, pour) * build)
	else
		tool:PivotTo(hand * holdFor(phase) * (state.handle or CFrame.identity))
	end
	if state.spray then
		HelperWash.sprayEffects(state, cat, tool, phase, box, near, now, lessSparkle)
		return
	end
	local tip = state.a0
	if phase == "rinse" and tip then
		showBeam(
			state,
			tip,
			waterEnd(state, cat, tip.WorldPosition, state.coat or box.Position),
			now
		)
	else
		hideBeam(state)
	end
	local emitter = state.emitter
	if emitter == nil or not near then
		return
	end
	if phase == "rinse" then
		-- drips where the water meets the fur, a steady light trickle
		emitter.Rate = if lessSparkle then 4 else 8
		if not emitter.Enabled then
			emitter.Enabled = true
		end
		return
	end
	if emitter.Enabled then
		emitter.Enabled = false
	end
	local beat = state.cur ~= nil and (state.cur :: Target).beat
	if beat and not state.beatWas then
		emitter:Emit(if lessSparkle then 1 else 3)
		if phase == "scrub" then
			state.strokes += 1
			local audio = audioModule()
			if audio then
				audio.play("brushSwish", { at = tool.PrimaryPart, variant = state.strokes % 3 + 1 })
			end
		end
	end
	state.beatWas = beat
end

-- Takes the tool, puffs and water away (the wash ended, the helper walked off or went out of range).
function HelperWash.stop(state: State)
	dropTool(state)
	local beam = state.beam
	local a1 = state.a1
	state.beam = nil
	state.a1 = nil
	state.beamPhase = nil
	if beam then
		beam:Destroy()
	end
	if a1 then
		a1:Destroy()
	end
	state.phase = nil
	state.cur = nil
	state.cat = nil
	state.beatWas = false
end

return HelperWash
