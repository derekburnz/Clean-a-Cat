--!strict
-- PetGait: a companion pet walks instead of gliding (issue 1279; Derek 2026-11-29: "companions kinda just float instead
-- of doing a fluid walking animation"). Behind the switch petWalk, off by default; Controllers/PetController moves the
-- pet and calls this each frame. Client only and cosmetic.
--
-- The gait is Derek's own from his Catch a Cat Cafe cats (his reference zip, Effects/Logic.gait and Presets.motion.gait,
-- 2026-11-29): slow, one leg at a time a quarter cycle apart with a small side sway and a nod each step; faster, a
-- trot (diagonal legs together); fastest, a gallop with the body rocking. The body bobs twice a cycle, the tail is
-- held up and sways. Standing, it breathes and swishes its tail.
--
-- The pet models (Model-Agent's CleanACat_Pet_<kind>) are rigged like the cats: Head, Tail and LegF1/F2/B1/B2 Models
-- pivoted at their joints. As in CatMotion's jointWrite, each joint's parts are kept in the joint's rest frame when the
-- rig is built and written from the pet's frame with one BulkMoveTo, so no stored joint pivot is ever trusted.
--
--   PetGait.pose(speed, stride, t, still) -> Pose   pure: the joint turns and bob for a pet moving at `speed`
--                                                     studs a second, `stride` leg cycles into its walk, at time t
--   PetGait.strideLength(speed) -> number           pure: studs travelled per leg cycle at that speed
--   PetGait.build(model) -> Rig?                    measures a freshly made pet (before it is moved or posed)
--   PetGait.apply(rig, frame, pose)                 writes the joints from the pet's pivot frame `frame`
local Workspace = game:GetService("Workspace")

local PetGait = {}

PetGait.FLAG = "petWalk"
PetGait.MOVE_FROM = 0.8 -- slower than this it stands
PetGait.TROT_FROM = 3.4
PetGait.TROT_FULL = 4
PetGait.RUN_FROM = 9
PetGait.RUN_FULL = 18
PetGait.WALK_STRIDE = 1.3 -- studs per leg cycle (at pet scale 1)
PetGait.RUN_STRIDE = 3.2
PetGait.WALK_SWING = 28 -- degrees each leg swings either way
PetGait.RUN_SWING = 50
PetGait.WALK_BOB = 0.04 -- studs
PetGait.RUN_BOB = 0.16
PetGait.WALK_ROLL = 3
PetGait.WALK_NOD = 4
PetGait.WALK_TAIL = 18
PetGait.TAIL_SWAY = 10
PetGait.RUN_ROCK = 9
PetGait.RUN_HEAD = 12
PetGait.BREATHE = 0.015 -- studs, standing
PetGait.BREATHE_HZ = 0.45
PetGait.SWISH = 12 -- degrees the tail swishes standing
PetGait.SWISH_HZ = 0.35

PetGait.JOINTS = table.freeze({ "Head", "Tail", "LegF1", "LegF2", "LegB1", "LegB2" })

export type Pose = {
	legs: { [string]: number }, -- swing about each leg's X, radians
	bob: number, -- studs up
	pitch: number, -- the body's nose up (radians)
	roll: number,
	headPitch: number,
	headRoll: number,
	tailPitch: number,
	tailYaw: number,
}

local function share(speed: number, from: number, full: number): number
	return math.clamp((speed - from) / (full - from), 0, 1)
end

function PetGait.strideLength(speed: number): number
	local run = share(speed, PetGait.RUN_FROM, PetGait.RUN_FULL)
	return PetGait.WALK_STRIDE + (PetGait.RUN_STRIDE - PetGait.WALK_STRIDE) * run
end

function PetGait.pose(speed: number, stride: number, t: number, still: boolean): Pose
	local legs = { LegF1 = 0, LegF2 = 0, LegB1 = 0, LegB2 = 0 }
	local out: Pose = {
		legs = legs,
		bob = 0,
		pitch = 0,
		roll = 0,
		headPitch = 0,
		headRoll = 0,
		tailPitch = 0,
		tailYaw = 0,
	}
	-- standing: a slow breath and a tail swish, faded out as it gets going
	local start = math.clamp((speed - PetGait.MOVE_FROM) / PetGait.MOVE_FROM, 0, 1)
	local idle = 1 - start
	if not still then
		out.bob += PetGait.BREATHE * (0.5 - 0.5 * math.cos(2 * math.pi * PetGait.BREATHE_HZ * t)) * idle
		out.tailYaw += math.rad(PetGait.SWISH) * math.sin(2 * math.pi * PetGait.SWISH_HZ * t) * idle
	end
	if start <= 0 then
		return out
	end
	local run = share(speed, PetGait.RUN_FROM, PetGait.RUN_FULL)
	local trot = share(speed, PetGait.TROT_FROM, PetGait.TROT_FULL)
	local walk = 1 - trot
	trot *= 1 - run
	local phase = stride * 2 * math.pi
	local s = math.sin(phase)
	local quarter = math.pi / 2
	local swing = math.rad(PetGait.WALK_SWING + (PetGait.RUN_SWING - PetGait.WALK_SWING) * run)
		* start
	legs.LegF1 = swing * (walk * math.sin(phase - quarter) + trot * s + run * s)
	legs.LegF2 = swing
		* (walk * math.sin(phase - 3 * quarter) - trot * s + run * math.sin(phase + 0.3))
	legs.LegB1 = swing * (walk * s - trot * s + run * math.sin(phase + math.pi))
	legs.LegB2 = swing
		* (walk * math.sin(phase - math.pi) + trot * s + run * math.sin(phase + math.pi + 0.3))
	if not still then
		local stepBob = PetGait.WALK_BOB * (0.5 - 0.5 * math.cos(2 * phase))
		local gallopBob = PetGait.RUN_BOB * (0.5 + 0.5 * math.cos(phase))
		out.bob += ((1 - run) * stepBob + run * gallopBob) * start
		out.pitch += math.rad(PetGait.RUN_ROCK) * s * run
		out.roll += math.rad(PetGait.WALK_ROLL) * s * walk * start
	end
	local steady = (1 - run) * start
	out.headPitch += -out.pitch * 0.6 - math.rad(PetGait.RUN_HEAD) * run + math.rad(
		PetGait.WALK_NOD
	) * math.sin(2 * phase) * steady
	out.headRoll -= out.roll * 0.6 -- the head stays level as the body sways
	out.tailPitch += math.rad(8) * run + math.rad(PetGait.WALK_TAIL) * steady
	out.tailYaw += math.rad(PetGait.TAIL_SWAY) * math.sin(phase + 1) * steady
	return out
end

type Joint = { rest: CFrame, parts: { BasePart }, offsets: { CFrame } }
-- `parts` and `frames` are every joint part in one list and its reused frames, so a write allocates nothing
export type Rig = {
	joints: { [string]: Joint },
	hips: Vector3,
	parts: { BasePart },
	frames: { CFrame },
}

local function jointOf(model: Model, key: string): Model?
	for _, child in model:GetChildren() do
		if child:IsA("Model") and string.sub(child.Name, -(#key + 1)) == "_" .. key then
			return child :: Model
		end
	end
	return nil
end

function PetGait.build(model: Model): Rig?
	local pivot = model:GetPivot()
	local joints: { [string]: Joint } = {}
	local count = 0
	for _, key in PetGait.JOINTS do
		local joint = jointOf(model, key)
		if joint == nil then
			continue
		end
		local at = joint:GetPivot()
		local parts: { BasePart } = {}
		local offsets: { CFrame } = {}
		for _, d in joint:GetDescendants() do
			if d:IsA("BasePart") then
				local part = d :: BasePart
				table.insert(parts, part)
				local offset: CFrame = at:ToObjectSpace(part.CFrame)
				table.insert(offsets, offset)
			end
		end
		if #parts > 0 then
			joints[key] = { rest = pivot:ToObjectSpace(at), parts = parts, offsets = offsets }
			count += 1
		end
	end
	if count == 0 then
		return nil
	end
	local b1, b2 = joints.LegB1, joints.LegB2
	local hips = if b1 and b2 then (b1.rest.Position + b2.rest.Position) / 2 else Vector3.zero
	local all: { BasePart } = {}
	local frames: { CFrame } = {}
	for _, key in PetGait.JOINTS do
		local joint = joints[key]
		if joint then
			for _, part in joint.parts do
				table.insert(all, part)
				table.insert(frames, part.CFrame)
			end
		end
	end
	return { joints = joints, hips = hips, parts = all, frames = frames }
end

-- The pet's own body turned by the pose (about the back hips), as a frame for the joints.
function PetGait.bodyFrame(rig: Rig, frame: CFrame, pose: Pose): CFrame
	if pose.pitch == 0 and pose.roll == 0 then
		return frame
	end
	return frame
		* CFrame.new(rig.hips)
		* CFrame.Angles(pose.pitch, 0, pose.roll)
		* CFrame.new(-rig.hips)
end

function PetGait.apply(rig: Rig, frame: CFrame, pose: Pose)
	local frames = rig.frames
	local n = 0
	for _, key in PetGait.JOINTS do
		local joint = rig.joints[key]
		if joint == nil then
			continue
		end
		local turn: CFrame
		if key == "Head" then
			turn = CFrame.Angles(pose.headPitch, 0, pose.headRoll)
		elseif key == "Tail" then
			turn = CFrame.Angles(pose.tailPitch, pose.tailYaw, 0)
		else
			turn = CFrame.Angles(pose.legs[key] or 0, 0, 0)
		end
		local at = frame * joint.rest * turn
		for _, offset in joint.offsets do
			n += 1
			frames[n] = at * offset
		end
	end
	if n > 0 then
		Workspace:BulkMoveTo(rig.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Every joint back at rest under the pet's pivot `frame` (after the switch goes off).
PetGait.REST = PetGait.pose(0, 0, 0, true) -- never written to
function PetGait.rest(rig: Rig, frame: CFrame)
	PetGait.apply(rig, frame, PetGait.REST)
end

return PetGait
