--!strict
-- Carry: the player picks a cat up and holds it in folded arms, then sets it down somewhere (Derek 2026-11-24: "we
-- should pick him up out of crate"). Ported from Derek's Roblox-Asset-Library (effects/luau-effects Carry.luau,
-- Avatar.carryArms, Avatar.cradle and Presets.carryPose); the numbers are the library's, which Derek tuned in play.
--
-- Client only and cosmetic, like every Effect: the arms are joint Transforms written after the Animator each frame
-- (PreSimulation), which never replicate, so only this player sees their own arms fold; the cat is a client-only
-- model the caller made (the opening's kitten). What is carried, and when, is Gameplay's (the carry state); this
-- module only draws it. The legs, hips and root stay the character's own, so they keep walking under the cat.
--
-- API
--   Carry.hold(character, cat, held?, reach?, quiet?) -> Handle    held: "sit" (default) or "loaf" (lying across
--       the arms); quiet: no purr (another player's carry, CarryShared)
--       folds the arms over FOLD_SECONDS and lifts `cat` from where it is onto them, with a purr that loops while
--       it is held. The cat follows the arms every frame until placeIn.
--   handle.placeIn(target, onDone?, endScale?)  the arms open and the cat hops off them, landing with its base on
--                                     `target` (a world point, or a CFrame such as the tub's seat, whose turn he
--                                     lands in); onDone once it lands. He eases to `endScale` over the hop (the size
--                                     of the body that takes over; default his own). He turns from how he lay in the
--                                     arms to the landing turn over the hop, never in one frame (Sync-Agent's sweep on
--                                     56601b4: a 0.65 stud snap as the hop began).
--   handle.destroy()                  lets go at once: the arms go back to the character's own, the purr stops
--   onDone fires exactly once, deferred, also when placeIn is called twice or the handle is destroyed first.
--   Reduced Motion (or Less screen shake): no arc on the lift or the hop, so nothing bounces; the arms still fold.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Audio = require(script.Parent.Parent:WaitForChild("Audio"))
local Effects = require(script.Parent)
local TruckDrop = require(script.Parent:WaitForChild("TruckDrop"))

local Carry = {}

-- Degrees about each joint, in the character's axes (it faces -Z, +X is its right): sh raises an arm forward, sp
-- swings it out to the side (negative: in), tw turns the upper arm in about its length, el bends the elbow. arms6 is
-- the R6 hold (no elbows).
--
-- POSE is Derek's hold, matched to his Catch a Cat Cafe carry (his screenshots, 2026-11-24 3:10 PM ET: "it should look
-- closer to the attached"): the arms are that game's own (Presets.carryPose), on R6 both raised forward 65 and
-- swung 35 in so they reach out level-ish at chest height and meet under the cat, on R15 folded across the chest,
-- head tipped down to the cat. The loaf lies across them pressed against the chest (`hug`), his floor a little
-- over the hand ends so his top comes up to the chin. Behind the switch `carryHold`: on in the dev experience, off
-- in live until Derek confirms it. A Studio playtest also uses it, since Studio does not read the dev switches.
Carry.POSE = table.freeze({
	arms = table.freeze({
		shL = 25,
		twL = 25,
		spL = -35,
		elL = 30,
		shR = 25,
		twR = 25,
		spR = -35,
		elR = 35,
		neck = -12,
		waist = -4,
	} :: { [string]: number }),
	arms6 = table.freeze(
		{ shL = 65, shR = 65, spL = -35, spR = -35, neck = -12 } :: { [string]: number }
	),
	-- Measured from the hands (the far end of each arm), not the arm's highest point, which is up by the shoulder
	-- and would put the cat over the face (Review-QA on #330).
	fromHands = true,
	gap = 0.2, -- the cat's base this far above the higher hand end (the arm's top surface there)
	forward = 0.3, -- a sit: this far back from the hands toward the chest (+Z is back), so he rests on the arms
	sitTurn = 0, -- facing straight out
	sitSide = 0,
	-- The held loaf (Model-Agent's CleanACat_Cat_Suds_Dirty_Loaf, his head built turned to look out) lies across the
	-- arms: his front to the character's left, the head end rolled up a little, his back pressed to the chest (hug:
	-- his bounding box just clear of it, Carry.reach, so his width, not his length, faces the chest).
	hug = true,
	loafForward = 0,
	loafTurn = 90,
	loafSide = -0.2, -- a touch left, so his head pokes out past the left arm (Model-Agent). Moving him further left
	-- (-0.45, #375) barely helped the tail on R6 and put the head 0.5 into the left forearm, so the tail is the model's
	-- Derek's ten-angle hold picture (#353): the loaf's head now tips 45 degrees nose down onto his paws and stands
	-- 1.23 high at its top corner, so he sits 0.2 lower on the arms with the head end rolled up 5 degrees, not 8, and
	-- that corner stays under the carrier's chin (Model-Agent's numbers from his stand-in).
	loafGap = 0,
	-- R6 has one-stud block arms in a V narrower than the 2.9 stud loaf at CarryScale 1.4, so on the hands' middle
	-- he sat half a stud inside both. Raised 0.4 (#381) his tipped head came level with the top of the carrier's head
	-- and covered the left half of the face from the front (Sync-Agent, 4ae0e33), so 0.2: a little more arm overlap,
	-- the face clear (Model-Agent's middle)
	loafGap6 = 0.2,
	-- R6 only: the loaf this far further out from the chest than the hug. R6's straight arms climb toward the
	-- shoulders, so pressed to the chest his underside sat 0.4 to 0.47 into them (Sync-Agent, 0cd502a); out where the
	-- arms are lower the overlap drops by about a fifth at the same height, so the face stays as clear as at 0.2 and
	-- his head pokes further past the hands. Raising the arms instead lifts him over the face.
	loafOut6 = 0.3,
	loafRoll = 5,
})

Carry.HOLD_FLAG = "carryHold"
Carry.LOAF_FLAG = "loafCarry" -- CarryRules.LOAF_FLAG

-- (switch loafCarry, issue 1138) An R6 character holding a customer's loaf. The loaves at CarryScale stand about 1.9
-- high, so on POSE's arms (raised 65) the cat's top came to 5.41 against a head centre of 4.96 and covered the face,
-- 1.68 studs out (Sync-Agent's run on 0d564b9; R15 passes). With the arms raised 35 the hand ends sit about 0.5
-- lower and closer in (R6's hand end is 1.5 studs from the shoulder joint: 1.5 cos 65 = 0.63 below it, 1.5 cos 35 =
-- 1.23), so the top comes to about 4.8, under the eyes, and with no extra push out he sits 0.3 nearer the chest.
Carry.LOW6 = table.freeze({
	arms6 = table.freeze(
		{ shL = 35, shR = 35, spL = -35, spR = -35, neck = -12 } :: { [string]: number }
	),
	loafOut6 = 0,
})
Carry.SCALE_ATTRIBUTE = "CarryScale"
Carry.SIZE_FLAG = "carrySize" -- CarryRules.SIZE_FLAG: no CarryScale grow in the arms
-- (switch tubSplash, issue 1296; Design: "a small water splash plays when it lands, so the size change reads as
-- settling into the water") the cat's landing on the tub seat splashes; with Reduced Motion he takes the seat's size
-- at once instead of growing over the hop, with the splash only.
Carry.SPLASH_FLAG = "tubSplash"
Carry.SPLASH = "shakeDroplets" -- the Effects burst preset

-- (switch loafClear, issue 1206 item 4) An R15 character holding a loaf. Pressed to the chest with his base at the hand
-- ends' middle he sat 0.27 to 0.44 inside the lower arms and torso and covered the lower face (Sync-Agent's stills on
-- 1a1fa766: Suds and Patches). Out from the chest by `out` and down by `gap` (from the hand ends) his front lies on
-- the forearms in front of the chin, so the face shows over him; Derek's folded arms and hug stay as they are.
Carry.CLEAR_FLAG = "loafClear"
Carry.CLEAR15 = table.freeze({ out = 0.4, gap = -0.15 })

-- The first hold (Presets.carryPose from Derek's library): arms crossed over the chest, head tipped down. Live keeps
-- it until `carryHold` is on.
Carry.CROSSED = table.freeze({
	arms = table.freeze({
		shL = 25,
		twL = 25,
		spL = -35,
		elL = 30,
		shR = 25,
		twR = 25,
		spR = -35,
		elR = 35,
		neck = -12,
		waist = -4,
	} :: { [string]: number }),
	arms6 = table.freeze(
		{ shL = 65, shR = 65, spL = -35, spR = -35, neck = -12 } :: { [string]: number }
	),
	gap = -0.15, -- the cat's base this far above the higher forearm's top
	forward = -0.6, -- and this far ahead of the forearms (a sit; -Z is ahead)
	sitTurn = 15, -- degrees the sitting cat turns to the character's left, so its face shows past the chest
	sitSide = -0.55, -- studs to the character's left
	loafForward = -1.15, -- the library's loaf: further out on the arms, straight across them
	loafTurn = 90,
	loafSide = 0,
	loafGap = -0.15, -- as a sit
	loafGap6 = -0.15,
	loafOut6 = 0,
	loafRoll = 0,
	fromHands = false,
	hug = false,
})

-- The reach before a lift out of a box or off the floor (Derek's dev test: "instead of you walking closer to box and
-- picking up cat"): the character bends (R15 at the waist; R6 has no waist joint, so its head and arms do it) and
-- reaches down and forward for `seconds`, holds there `grab` seconds, then lifts the cat into the hold.
Carry.REACH = table.freeze({
	seconds = 0.3,
	grab = 0.08,
	arms = table.freeze({
		shL = 55,
		shR = 55,
		spL = -12,
		spR = -12,
		elL = 15,
		elR = 15,
		neck = -25,
		waist = 30,
	} :: { [string]: number }),
	arms6 = table.freeze(
		{ shL = 50, shR = 50, spL = -12, spR = -12, neck = -30 } :: { [string]: number }
	),
})

-- His scale `along` (0 to 1) the hop off the arms: from the held size back to his own, landing at his own.
function Carry.hopScale(held: number, own: number, along: number): number
	return held + (own - held) * math.clamp(along, 0, 1)
end

-- (tubSplash, Design on #1296) his scale `elapsed` seconds into a hop onto the tub seat: from the held size to the
-- seat's over GROW_SECONDS, easing out (Quad); with Reduced Motion the seat's size at once.
Carry.GROW_SECONDS = 0.35
function Carry.growScale(held: number, own: number, elapsed: number, reduced: boolean): number
	if reduced then
		return own
	end
	local u = math.clamp(elapsed / Carry.GROW_SECONDS, 0, 1)
	return held + (own - held) * (1 - (1 - u) * (1 - u))
end

-- Seconds from Carry.hold until the cat is in the arms: the reach (when asked for), then the fold.
function Carry.settleSeconds(reach: boolean?): number
	local lead = if reach then Carry.REACH.seconds + Carry.REACH.grab else 0
	return lead + Carry.FOLD_SECONDS
end

Carry.FOLD_SECONDS = 0.3 -- the arms fold and the cat rises onto them (Derek's ask, about 0.3 s)
Carry.OPEN_SECONDS = 0.25 -- the arms open as the cat hops off
Carry.LIFT_ARC = 0.6 -- studs the cat rises above the straight line on the way up into the arms
Carry.HOP_SECONDS = TruckDrop.HOP.seconds
Carry.HOP_HEIGHT = 1.2 -- the hop off the arms into the tub, at its top

local FIELDS = { "shL", "shR", "spL", "spR", "twL", "twR", "elL", "elR", "neck", "waist" }

export type Pose = { [string]: number }
export type Handle = {
	placeIn: (target: Vector3 | CFrame, onDone: (() -> ())?, endScale: number?) -> (),
	destroy: () -> (),
}

-- A full upper-body pose from a spec: every field, 0 where the spec leaves it out.
function Carry.pose(spec: { [string]: number }): Pose
	local out: Pose = {}
	for _, name in FIELDS do
		out[name] = spec[name] or 0
	end
	return out
end

-- The fold's weight `dt` seconds on, easing toward 1 while held and back to 0 while not.
function Carry.weight(weight: number, holding: boolean, dt: number): number
	if holding then
		return math.min(1, weight + dt / Carry.FOLD_SECONDS)
	end
	return math.max(0, weight - dt / Carry.OPEN_SECONDS)
end

-- Smoothstep, so the lift starts and ends gently.
function Carry.ease(u: number): number
	local k = math.clamp(u, 0, 1)
	return k * k * (3 - 2 * k)
end

-- The lift into the arms at `elapsed`: how far along (0 to 1) and how high above the straight line.
function Carry.lift(elapsed: number, reduced: boolean): (number, number)
	local u = math.clamp(elapsed / Carry.FOLD_SECONDS, 0, 1)
	local arc = if reduced then 0 else Carry.LIFT_ARC * 4 * u * (1 - u)
	return Carry.ease(u), arc
end

-- The hop off the arms at `elapsed`: how far along (0 to 1) and how high above the straight line.
function Carry.hop(elapsed: number, reduced: boolean): (number, number)
	local u = math.clamp(elapsed / Carry.HOP_SECONDS, 0, 1)
	local arc = if reduced then 0 else Carry.HOP_HEIGHT * 4 * u * (1 - u)
	return Carry.ease(u), arc
end

-- Joints by the parts each joins (parent, child), as the library finds them: rigs name their joints differently.
local R15: { [string]: { string } } = {
	Waist = { "LowerTorso", "UpperTorso" },
	Neck = { "UpperTorso", "Head" },
	LeftShoulder = { "UpperTorso", "LeftUpperArm" },
	RightShoulder = { "UpperTorso", "RightUpperArm" },
	LeftElbow = { "LeftUpperArm", "LeftLowerArm" },
	RightElbow = { "RightUpperArm", "RightLowerArm" },
	LeftWrist = { "LeftLowerArm", "LeftHand" },
	RightWrist = { "RightLowerArm", "RightHand" },
}
local R6: { [string]: { string } } = {
	Neck = { "Torso", "Head" },
	LeftShoulder = { "Torso", "Left Arm" },
	RightShoulder = { "Torso", "Right Arm" },
}

type Joint = Motor6D | AnimationConstraint
export type Hold = typeof(Carry.POSE)

type Rig = {
	joints: { [string]: Joint },
	axes: { [string]: CFrame }, -- each joint's frame in its parent part, turned only
	parts: { [string]: BasePart }, -- the part each joint moves
	chest: BasePart,
	r15: boolean,
	hold: Hold, -- the pose set this carry uses (POSE or CROSSED)
	low6: boolean, -- (switch loafCarry) an R6 loaf hold with Carry.LOW6's lower arms
	clear15: boolean, -- (switch loafClear) an R15 loaf held forward and down, on the forearms (Carry.CLEAR15)
}

local function jointParts(joint: Instance): (BasePart?, BasePart?, CFrame)
	if joint:IsA("Motor6D") then
		local motor = joint :: Motor6D
		return motor.Part0, motor.Part1, motor.C0
	elseif joint:IsA("AnimationConstraint") then
		local constraint = joint :: AnimationConstraint
		local a0, a1 = constraint.Attachment0, constraint.Attachment1
		if a0 and a1 then
			local p0, p1 = a0.Parent, a1.Parent
			if p0 and p0:IsA("BasePart") and p1 and p1:IsA("BasePart") then
				return p0 :: BasePart, p1 :: BasePart, a0.CFrame
			end
		end
	end
	return nil, nil, CFrame.identity
end

local function bind(character: Model, hold: Hold): Rig?
	local r15 = character:FindFirstChild("UpperTorso") ~= nil
	local names: { [string]: { string } } = if r15 then R15 else R6
	local joints: { [string]: Joint } = {}
	local axes: { [string]: CFrame } = {}
	local parts: { [string]: BasePart } = {}
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			local p0, p1, c0 = jointParts(d)
			if p0 and p1 then
				for name, pair in names do
					-- an AnimationConstraint wins over a Motor6D left beside it, as in the library
					if
						p0.Name == pair[1]
						and p1.Name == pair[2]
						and (joints[name] == nil or d:IsA("AnimationConstraint"))
					then
						joints[name] = (d :: any) :: Joint
						axes[name] = c0.Rotation
						parts[name] = p1
					end
				end
			end
		end
	end
	local chest = character:FindFirstChild(if r15 then "UpperTorso" else "Torso")
	if
		chest == nil
		or not chest:IsA("BasePart")
		or joints.LeftShoulder == nil
		or joints.RightShoulder == nil
	then
		return nil
	end
	return {
		joints = joints,
		axes = axes,
		parts = parts,
		chest = chest :: BasePart,
		r15 = r15,
		hold = hold,
		low6 = false,
		clear15 = false,
	}
end

-- The folded arms' Transforms (Avatar.carryArms): waist, neck, shoulders and elbows, wrists straight.
local function armFrames(rig: Rig, spec: { [string]: number }): { [Joint]: CFrame }
	local out: { [Joint]: CFrame } = {}
	local function set(name: string, frame: CFrame)
		local joint = rig.joints[name]
		local axes = rig.axes[name]
		if joint and axes then
			out[joint] = axes:Inverse() * frame * axes
		end
	end
	local p = Carry.pose(spec)
	local rad = math.rad
	set("Waist", CFrame.Angles(rad(-p.waist), 0, 0))
	set("Neck", CFrame.Angles(rad(p.neck), 0, 0))
	set("LeftShoulder", CFrame.Angles(rad(p.shL), rad(-p.twL), rad(-p.spL)))
	set("RightShoulder", CFrame.Angles(rad(p.shR), rad(p.twR), rad(p.spR)))
	set("LeftElbow", CFrame.Angles(rad(p.elL), 0, 0))
	set("RightElbow", CFrame.Angles(rad(p.elR), 0, 0))
	set("LeftWrist", CFrame.identity)
	set("RightWrist", CFrame.identity)
	return out
end

-- Where the sitting cat's base goes this frame (Avatar.cradle): on top of the higher forearm, ahead of halfway
-- between the two, level with the chest, turned a little to show its face. nil without arms.
-- How far the cat's middle must sit ahead of the chest's middle so he never sinks into it: half the chest, half
-- the cat along the character's facing, and a small gap. A sit faces out, so his length (Z) runs along the facing;
-- the loaf lies across the arms, turned 90, so his width (X, about 1.38 muddy) does (Review-QA on #331).
function Carry.reach(chestDepth: number, catSize: Vector3, loaf: boolean): number
	local half = (if loaf then catSize.X else catSize.Z) / 2
	return chestDepth / 2 + half + 0.05
end

local function cradle(rig: Rig, reach: number, loaf: boolean): CFrame?
	local left: BasePart? = rig.parts.LeftElbow or rig.parts.LeftShoulder
	local right: BasePart? = rig.parts.RightElbow or rig.parts.RightShoulder
	if left == nil or right == nil then
		return nil
	end
	local torso = rig.chest.CFrame
	local function top(arm: BasePart): Vector3
		local frame = torso:ToObjectSpace(arm.CFrame)
		local _, _, _, _, _, _, r10, r11, r12 = frame:GetComponents()
		local s = arm.Size
		return frame.Position
			+ Vector3.yAxis
				* 0.5
				* (math.abs(r10) * s.X + math.abs(r11) * s.Y + math.abs(r12) * s.Z)
	end
	local c = rig.hold
	local function hand(arm: BasePart): Vector3
		local frame: CFrame = torso:Inverse() * arm.CFrame * CFrame.new(0, -arm.Size.Y / 2, 0)
		return frame.Position
	end
	local useHands = c.fromHands == true
	local a: Vector3 = if useHands then hand(left :: BasePart) else top(left :: BasePart)
	local b: Vector3 = if useHands then hand(right :: BasePart) else top(right :: BasePart)
	local ahead = (a.Z + b.Z) / 2 + (if loaf then c.loafForward else c.forward)
	-- never back inside the chest (the spot is the middle of his bounding box's base, not his pivot)
	local spot = Vector3.new(
		(a.X + b.X) / 2 + (if loaf then c.loafSide else c.sitSide),
		math.max(a.Y, b.Y)
			+ (
				if not loaf
					then c.gap
					elseif rig.clear15 then Carry.CLEAR15.gap
					elseif rig.r15 then c.loafGap
					else c.loafGap6
			),
		if not useHands
			then ahead
			elseif loaf and c.hug then -reach - (if rig.clear15
				then Carry.CLEAR15.out
				elseif rig.r15 then 0
				elseif rig.low6 then Carry.LOW6.loafOut6
				else c.loafOut6)
			else math.min(ahead, -reach)
	)
	return torso
		* CFrame.new(spot)
		* CFrame.Angles(0, math.rad(if loaf then c.loafTurn else c.sitTurn), 0)
		* CFrame.Angles(math.rad(if loaf then c.loafRoll else 0), 0, 0)
end

-- The cat's pivot relative to the middle of its base, so the base sits where cradle() or a target says.
local function baseOffset(cat: Model): CFrame
	local boxCF, size = cat:GetBoundingBox()
	local base = boxCF * CFrame.new(0, -size.Y / 2, 0)
	local pivot: CFrame = cat:GetPivot()
	local offset: CFrame = base:Inverse() * pivot
	return offset
end

local function ownPart(cat: Model): Instance?
	return cat.PrimaryPart or cat:FindFirstChildWhichIsA("BasePart", true)
end

-- Derek's hold when its switch is on (the dev experience sets it), and in a Studio playtest; else the first, crossed hold. A missing
-- switch module keeps the crossed one.
function Carry.chooseHold(switchOn: boolean, studio: boolean): Hold
	return if switchOn or studio then Carry.POSE else Carry.CROSSED
end

local function flagOn(flag: string): boolean
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local module = shared and shared:FindFirstChild("LiveFlags")
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(function(): boolean
			return (require(module) :: any).isOn(flag) == true
		end)
		return ok and result == true
	end
	return false
end

function Carry.holdPose(): Hold
	return Carry.chooseHold(flagOn(Carry.HOLD_FLAG), RunService:IsStudio())
end

export type Held = "sit" | "loaf"

function Carry.hold(
	character: Model,
	cat: Model,
	held: Held?,
	reach: boolean?,
	quiet: boolean?
): Handle
	local loaf = held == "loaf"
	local reaching = reach == true
	local reduced = Effects.reducedMotion()
	local rig = bind(character, Carry.holdPose())
	if rig and loaf and not rig.r15 and rig.hold == Carry.POSE and flagOn(Carry.LOAF_FLAG) then
		rig.low6 = true
	end
	if rig and loaf and rig.r15 and rig.hold == Carry.POSE and flagOn(Carry.CLEAR_FLAG) then
		rig.clear15 = true
	end
	-- A held model can ask to be drawn bigger in the arms than in the box (Model-Agent's CarryScale root attribute,
	-- 1.4 on the loaf, so he fills the arms as in Derek's reference); scaled about his pivot before anything is measured.
	-- He eases back to his own size over the hop off the arms (Carry.hopScale), so he never pops in the tub.
	local ownScale = cat:GetScale()
	local heldScale = ownScale
	local carryScale = cat:GetAttribute(Carry.SCALE_ATTRIBUTE)
	-- (switch carrySize, issue 1266) Derek: a cat should not change size when picked up, so the grow is skipped
	if
		type(carryScale) == "number"
		and carryScale > 0
		and carryScale <= 3
		and carryScale ~= 1
		and not flagOn(Carry.SIZE_FLAG)
	then
		heldScale = ownScale * carryScale
		cat:ScaleTo(heldScale)
	end
	local offset = baseOffset(cat)
	local _, catSize = cat:GetBoundingBox()
	local from = cat:GetPivot()
	local started = os.clock()
	-- the lift into the arms starts after the reach, if any
	local liftStart = started + Carry.settleSeconds(reaching) - Carry.FOLD_SECONDS
	local weight = 0
	local holding = true
	local written: { [Joint]: CFrame } = {}
	local destroyed = false
	local purr: Audio.LoopHandle = if quiet == true
		then { stop = function() end, setSpeed = function(_speed: number) end }
		else Audio.loop("carryPurr", ownPart(cat))
	local hop: {
		start: number,
		from: CFrame,
		to: Vector3,
		turn: CFrame,
		onDone: (() -> ())?,
		scale: number,
		splash: boolean,
	}? =
		nil
	local connection: RBXScriptConnection? = nil

	local function writeArms(dt: number)
		weight = Carry.weight(weight, holding, dt)
		if rig == nil then
			return
		end
		local set = rig.hold
		local frames = armFrames(
			rig,
			if rig.r15 then set.arms elseif rig.low6 then Carry.LOW6.arms6 else set.arms6
		)
		local reachFrames = if reaching
			then armFrames(rig, if rig.r15 then Carry.REACH.arms else Carry.REACH.arms6)
			else nil
		-- 0 while reaching down, easing to 1 (the hold) over the fold
		local k = Carry.ease((os.clock() - liftStart) / Carry.FOLD_SECONDS)
		for joint, target in frames do
			local j = joint :: any
			local before = if reachFrames then reachFrames[joint] else nil
			local frame = if before then before:Lerp(target, k) else target
			if weight <= 0 then
				-- let go: put back only what this wrote and the Animator has not since replaced
				local mine = written[joint]
				if mine and (j.Transform :: CFrame):FuzzyEq(mine, 1e-4) then
					j.Transform = CFrame.identity
				end
				written[joint] = nil
			else
				local out = (j.Transform :: CFrame):Lerp(frame, weight)
				j.Transform = out
				written[joint] = out
			end
		end
	end

	local function finishHop()
		local h = hop
		if h and h.onDone then
			local done = h.onDone
			h.onDone = nil
			task.defer(done)
		end
	end

	local function step(dt: number)
		if destroyed then
			return
		end
		if cat.Parent == nil and holding then
			-- the cat was removed without destroy: let go, and stop once the arms are open
			holding = false
			purr.stop()
		end
		writeArms(dt)
		if not holding and hop == nil and weight <= 0 and connection then
			connection:Disconnect()
			connection = nil
			return
		end
		local h = hop
		if h then
			local e = os.clock() - h.start
			local along, arc = Carry.hop(e, reduced)
			local pos = h.from.Position:Lerp(h.to, along) + Vector3.yAxis * arc
			-- from the turn he lay in, in the arms, to the landing turn, on the same ease as the move
			local turned = h.from.Rotation:Lerp(h.turn, along)
			local scale = if h.splash
				then Carry.growScale(heldScale, h.scale, e, reduced)
				else Carry.hopScale(heldScale, h.scale, along)
			if scale ~= cat:GetScale() then
				cat:ScaleTo(scale)
			end
			-- the pivot's offset from his base shrinks with him
			local scaled = offset.Rotation + offset.Position * (scale / heldScale)
			cat:PivotTo(CFrame.new(pos) * turned * scaled)
			if e >= Carry.HOP_SECONDS and h.onDone then
				Audio.play("bubblePop", { at = ownPart(cat) })
				if h.splash then
					Effects.burst(Carry.SPLASH, h.to)
				end
				finishHop()
			end
			if weight <= 0 and e >= Carry.HOP_SECONDS and connection then
				connection:Disconnect()
				connection = nil
			end
			return
		end
		local arms = if rig
			then cradle(rig, Carry.reach(rig.chest.Size.Z, catSize, loaf), loaf)
			else nil
		if arms then
			local along, arc = Carry.lift(os.clock() - liftStart, reduced)
			local base = (from * offset:Inverse()):Lerp(arms, along) + Vector3.yAxis * arc
			cat:PivotTo(base * offset)
		end
	end

	connection = RunService.PreSimulation:Connect(step)

	return {
		placeIn = function(target: Vector3 | CFrame, onDone: (() -> ())?, endScale: number?)
			if destroyed or hop then
				if onDone then
					task.defer(onDone)
				end
				return
			end
			holding = false
			purr.stop()
			local from = cat:GetPivot() * offset:Inverse()
			local to: Vector3 = if typeof(target) == "CFrame"
				then target.Position
				else target :: Vector3
			-- the landing turn: the seat's own (the body that takes over sits in it), else facing along the hop
			local turn: CFrame
			if typeof(target) == "CFrame" then
				turn = target.Rotation
			else
				local flat = (to - from.Position) * Vector3.new(1, 0, 1)
				local facing = if flat.Magnitude > 0.01 then flat.Unit else from.LookVector
				turn = CFrame.lookAlong(Vector3.zero, facing)
			end
			-- he lands at the size of what takes him over (the tub's sitting body is drawn at 1.5), so nothing pops
			local landScale = if type(endScale) == "number"
					and endScale > 0
					and endScale <= 3
				then endScale
				else ownScale
			if typeof(target) == "CFrame" then
				-- his pivot lands over the seat, where the body that takes over has its pivot: his base stays on the
				-- seat's height, but a loaf's pivot is off its box's centre (Sync's trace on a77e3e6: the swap moved
				-- 0.37 to 0.69 along the seat's depth)
				local pivotAt = turn:VectorToWorldSpace(offset.Position * (landScale / heldScale))
				to -= Vector3.new(pivotAt.X, 0, pivotAt.Z)
			end
			hop = {
				start = os.clock(),
				from = from,
				to = to,
				turn = turn,
				onDone = onDone,
				scale = landScale,
				-- a landing on a seat (the tub): the hop to a plain spot never splashes
				splash = typeof(target) == "CFrame" and flagOn(Carry.SPLASH_FLAG),
			}
		end,
		destroy = function()
			if destroyed then
				return
			end
			holding = false
			weight = 0
			writeArms(0)
			destroyed = true
			purr.stop()
			finishHop()
			if connection then
				connection:Disconnect()
				connection = nil
			end
		end,
	}
end

return Carry
