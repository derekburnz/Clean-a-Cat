--!strict
-- CatMotion: client-only procedural motion for the cat rigs (Model-Agent's generator, issue #11). One RunService
-- loop for every cat. The curves live in CatPose; this module only finds the joints and pivots them.
--
-- The rig is anchored Parts: Body is the PrimaryPart, Head and Tail are Models pivoted at their joints, the eyes
-- and ears are Models inside Head. Body never moves here, so mud on the body stays put and the server can still
-- move the whole cat: every target is worked out from Body's current CFrame and the rest offsets taken when the
-- cat was first seen, never read back from a part this module moved. Nothing here replicates.
--
-- API
--   CatMotion.start(tier, isOn)     isOn() is read once a second; when it turns false every cat goes back to rest
--   CatMotion.shake(cat)            the shake-off (CatClean)
--   CatMotion.wiggle(cat)           the happy wiggle (CatFluffed)
--   CatMotion.hold(cat)             puts the cat back at rest and leaves it alone (while another effect resizes it,
--                                   as the pet reveal's pop does); no rig is built for it while held
--   CatMotion.release(cat)          lets go and rebuilds its rig from the cat as it is now (Review-QA on #561)
-- Cats are found by the `Cat` attribute the generator sets on each cat Model, once it is inside Workspace.
-- A waiting cat's mood follows the HeartFill number attribute (0 to 1) that Gameplay sets on the cat or on the
-- customer holding its carrier (issue #528); a cat with none in reach has no mood.
-- Idle poses (issue 1139, switch catIdles): a cat the server marks Idle (IdleRules) takes Model-Agent's poses from
-- Assets.CleanACat_IdlePoses now and then (CatIdle picks and blends them). The legs turn too, and a pose with a lift
-- or a tilt moves the whole cat on this device only: the server's frame for the cat is kept as `home`, and a move by
-- anyone else (the server, or a walk on this device that carries the cat's carrier) becomes the new home.
-- Joint writes (switch jointWrite, Derek 2026-11-29: "cats model eyeballs" out of place and a cat's pieces scattered):
-- Head, Tail, ears and legs are Models with no PrimaryPart, so their pivot is the stored WorldPivot. Moving the whole
-- cat (an idle pose's lift or tilt, a carrier's walk) does not move those stored pivots, so Head:PivotTo from then on
-- shifted the head's parts by the stale gap while the eyes, written from the Body frame, stayed true: eyes off the
-- face, legs and head apart. With the switch on, each joint's parts are kept in the joint's rest frame when the rig is
-- built and written straight from the Body frame with one BulkMoveTo; no joint pivot is read or used after that.
-- Idle flow (switch idleFlow, Derek 2026-11-29: "a quick stretch then sleeping with z's"): see CatIdle.step's quick;
-- a sleeping cat also sends up small Z's.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CatIdle = require(script.Parent:WaitForChild("CatIdle"))
local CatPose = require(script.Parent:WaitForChild("CatPose"))
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local IdleRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("IdleRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local SleepZ = require(script.Parent:WaitForChild("SleepZ"))

type EyePart = { part: BasePart, offset: CFrame, size: Vector3 }
-- (jointWrite) a joint's parts and each one's frame in the joint's rest frame
type JointParts = { parts: { BasePart }, offsets: { CFrame } }

type Rig = {
	model: Model,
	body: BasePart,
	head: PVInstance?,
	headRest: CFrame, -- head pivot in Body's space
	tail: PVInstance?,
	tailRest: CFrame,
	earL: PVInstance?,
	earLRest: CFrame, -- ear pivot in the head's rest space
	earR: PVInstance?,
	earRRest: CFrame,
	headParts: JointParts?, -- (jointWrite) without the ears' and eyes' parts, which are written on their own
	tailParts: JointParts?,
	earLParts: JointParts?,
	earRParts: JointParts?,
	zzz: BillboardGui?, -- (idleFlow) the sleeping Z's
	zLabels: { TextLabel }?, -- (sleepSmooth) the Z's, drawn each frame
	zWant: boolean?, -- (sleepSmooth) whether the Z's should show
	zSeen: number?, -- (sleepSmooth) their fade, 0 to 1
	zBorn: number?, -- (sleepSmooth) when they were made
	zPos: Vector3?, -- (sleepStill) where the Body was when last looked at, and when
	zPosAt: number?,
	zMovedAt: number?, -- (sleepStill) when it was last seen moving
	eyes: { { rest: CFrame, parts: { EyePart } } }, -- eye pivot in the head's space, parts in the eye's space
	eyesShut: boolean,
	pose: CatPose.Pose,
	state: CatPose.State,
	nextAt: number,
	moved: boolean,
	moodFrom: Instance?, -- the cat or the ancestor that carries HeartFill
	moodLookAt: number, -- when to look for one again, while there is none
	scale: number, -- the model's GetScale() the rest offsets and eye sizes are measured at
	blinkWritten: number, -- the blink the eyes were last written at (-1 forces a write)
	-- idle poses (issue 1139)
	legs: { [string]: { joint: PVInstance, rest: CFrame, parts: JointParts? } }, -- leg pivots in Body's space
	hips: Vector3, -- the middle of the back legs' pivots, in Body's space (the stretch tilts about it)
	idleBody: CatIdle.Body?, -- nil: this model never takes idle poses (a loaf model, a placeholder)
	idle: CatIdle.State?,
	kind: string?, -- the Cat attribute, for the lift table
	anchor: PVInstance?, -- the cat's parent Model (a carrier or a customer), to tell its moves from the server's
	home: CFrame?, -- while the whole cat is moved: the Body frame it was given
	written: CFrame?, -- the Body frame this module last left it at
	target: CFrame?, -- the Body frame asked for at that write
	anchorAt: CFrame?, -- the anchor's pivot at that write
	legsAt: CFrame?, -- the Body frame the legs were last written from
	legsTurned: boolean,
	restAt: CFrame?, -- (past the motion budget) the Body frame its held idle pose was last written at
}

local CatMotion = {}

-- (catIdles) Marked cats past the MAX_CATS motion places that still hold their idle poses, nearest first, and how
-- many times slower than a motion cat they are looked at while a pose is held.
CatMotion.IDLE_EXTRA = table.freeze({ low = 4, high = 16 }) :: { [string]: number }
CatMotion.IDLE_SLOW = 6

local rigs: { [Model]: Rig } = {}
local started = false
local tier: "low" | "high" = "high"
local enabled = false
local seedCount = 0
local idleOn = false -- the catIdles switch, read once a second
local idleTable: CatIdle.Table? = nil
local idleLookAt = 0
CatMotion.JOINT_FLAG = "jointWrite"
CatMotion.FLOW_FLAG = "idleFlow"
local jointOn = false -- the jointWrite switch, read once a second (a rig keeps the way it was built with)
local flowOn = false -- the idleFlow switch, read once a second
local smoothOn = false -- the sleepSmooth switch, read once a second
local stillOn = false -- the sleepStill switch, read once a second
-- Late parts (switch catLate, issue 1595, Derek 2026-12-03: "cat models still bugging out on table"): a cat's parts
-- do not all reach a device in the same moment. A part that arrives while an idle pose holds the whole cat lifted or
-- tilted comes in where the SERVER has it, so it stood apart from the cat by the pose's move, and when the pose ended
-- the move back carried it off the other way for good (loose dirt blocks beside the cat, a cat in pieces). With the
-- switch on such a part is first brought into the cat's moved frame, so it sits where it belongs from then on.
CatMotion.LATE_FLAG = "catLate"
local lateOn = false -- read once a second
local tuckOn = false -- the legTuck switch (CatIdle.TUCK_FLAG), read once a second
local lifeOn = false -- the idleLife switch (CatIdle.LIFE_FLAG), read once a second
local lastStep = os.clock()

-- Roblox's Reduced Motion or the Settings card's Less screen shake or Less sparkle (UI/Comfort).
local function reducedMotion(): boolean
	return Comfort.reducedMotion()
end

local function findJoint(parent: Instance, key: string): PVInstance?
	for _, child in parent:GetChildren() do
		if child:IsA("PVInstance") and CatPose.jointKey(child.Name) == key then
			return child :: PVInstance
		end
	end
	return nil
end

local function findBody(model: Model): BasePart?
	local primary = model.PrimaryPart
	if primary and CatPose.jointKey(primary.Name) == "Body" then
		return primary
	end
	local body = findJoint(model, "Body")
	return if body and body:IsA("BasePart") then body :: BasePart else nil
end

-- The middle of an eye's parts' box in the eye pivot's space.
local function eyeMiddle(eye: PVInstance, pivot: CFrame): Vector3
	local low = Vector3.one * math.huge
	local high = -low
	for _, part in eye:GetDescendants() do
		if part:IsA("BasePart") then
			local basePart = part :: BasePart
			local frame = pivot:ToObjectSpace(basePart.CFrame)
			local half = basePart.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local corner = frame * Vector3.new(half.X * sx, half.Y * sy, half.Z * sz)
						low = low:Min(corner)
						high = high:Max(corner)
					end
				end
			end
		end
	end
	if low.X > high.X then
		return Vector3.zero
	end
	return (low + high) / 2
end

-- An eye's frame for the blink to close about. (idleFlow, issue 1277) the middle of its parts, not its pivot: a
-- pivot off the eye's middle (Patches) slid the whole eye toward it at every blink, 0.07 studs off the face.
function CatMotion.eyeFrame(pivot: CFrame, middle: Vector3, centred: boolean): CFrame
	return if centred then pivot * CFrame.new(middle) else pivot
end

local function eyeParts(eye: PVInstance, centred: boolean): { EyePart }
	local list: { EyePart } = {}
	local pivot = CatMotion.eyeFrame(eye:GetPivot(), eyeMiddle(eye, eye:GetPivot()), centred)
	for _, part in eye:GetDescendants() do
		if part:IsA("BasePart") then
			local basePart = part :: BasePart
			table.insert(list, {
				part = basePart,
				offset = pivot:ToObjectSpace(basePart.CFrame),
				size = basePart.Size,
			})
		end
	end
	return list
end

-- (jointWrite) every part under `root` (and `root` itself when it is a part) outside the `skip` joints, each one's
-- frame kept in `pivot`'s space.
local function partsOf(root: PVInstance?, pivot: CFrame, skip: { Instance }): JointParts?
	if root == nil then
		return nil
	end
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local out: JointParts = { parts = parts, offsets = offsets }
	local function add(part: BasePart)
		for _, other in skip do
			if (part :: Instance) == other or part:IsDescendantOf(other) then
				return
			end
		end
		table.insert(parts, part)
		local offset: CFrame = pivot:ToObjectSpace(part.CFrame)
		table.insert(offsets, offset)
	end
	if root:IsA("BasePart") then
		add(root :: BasePart)
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			add(d :: BasePart)
		end
	end
	return if #out.parts > 0 then out else nil
end

-- (jointWrite) the joint's parts put at `cf` (its pivot's frame), in one move.
local function writeParts(list: JointParts, cf: CFrame)
	local frames: { CFrame } = {}
	for i, offset in list.offsets do
		frames[i] = cf * offset
	end
	Workspace:BulkMoveTo(list.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

CatMotion.Z_NAME = "CleanACat_Fx_Zzz"

-- Every Z cloud in the cat but `keep`, gone: a copy of a sleeping cat (the carried copy, a cat moved into a carrier)
-- is cloned with its Z's, and its own rig would add a second set (issue 1277).
local function sweepZzz(model: Model, keep: Instance?)
	for _, d in model:GetDescendants() do
		if d.Name == CatMotion.Z_NAME and d:IsA("BillboardGui") and d ~= keep then
			d:Destroy()
		end
	end
end

local MOOD_ATTRIBUTE = "HeartFill"

local function parentOf(instance: Instance): Instance?
	local parent = instance.Parent
	return if parent == nil or parent:IsA("Workspace") then nil else parent
end

local function hasFill(instance: Instance): boolean
	return type(instance:GetAttribute(MOOD_ATTRIBUTE)) == "number"
end

-- The cat or nearest ancestor (a few steps up) that carries HeartFill, or nil.
local function moodSource(model: Model): Instance?
	return CatPose.moodHolder(model :: Instance, parentOf, hasFill)
end

local function moodOf(rig: Rig, now: number): number?
	local from = rig.moodFrom
	-- a cat carried away from its customer (to the tub) drops the customer's mood at once
	if from and not CatPose.within(rig.model :: Instance, from, parentOf) then
		from = nil
		rig.moodFrom = nil
	end
	if from == nil then
		-- Gameplay may set the attribute after the cat arrives, so look again, once a second
		if now < rig.moodLookAt then
			return nil
		end
		rig.moodLookAt = now + 1
		from = moodSource(rig.model)
		rig.moodFrom = from
		if from == nil then
			return nil
		end
	end
	local fill = (from :: Instance):GetAttribute(MOOD_ATTRIBUTE)
	return if type(fill) == "number" then fill else nil
end

local held: { [Model]: boolean } = {}

local function attach(model: Model)
	if rigs[model] or held[model] or not model:IsDescendantOf(Workspace) then
		return
	end
	local body = findBody(model)
	if body == nil then
		return
	end
	if flowOn then
		sweepZzz(model, nil)
	end
	local bodyCF = body.CFrame
	local head = findJoint(model, "Head")
	local tail = findJoint(model, "Tail")
	local headCF = if head then head:GetPivot() else bodyCF
	local earL = if head then findJoint(head, "EarL") else nil
	local earR = if head then findJoint(head, "EarR") else nil
	local eyes = {}
	if head then
		for _, key in { "Eye1", "Eye2" } do
			local eye = findJoint(head, key)
			if eye then
				local frame =
					CatMotion.eyeFrame(eye:GetPivot(), eyeMiddle(eye, eye:GetPivot()), flowOn)
				table.insert(
					eyes,
					{ rest = headCF:ToObjectSpace(frame), parts = eyeParts(eye, flowOn) }
				)
			end
		end
	end
	local absolute = jointOn
	local legs: { [string]: { joint: PVInstance, rest: CFrame, parts: JointParts? } } = {}
	for _, key in CatIdle.LEGS do
		local leg = findJoint(model, key)
		if leg then
			local legCF = leg:GetPivot()
			legs[key] = {
				joint = leg,
				rest = bodyCF:ToObjectSpace(legCF),
				parts = if absolute then partsOf(leg, legCF, {}) else nil,
			}
		end
	end
	local headSkip: { Instance } = {}
	for _, part in { earL, earR } do
		if part then
			table.insert(headSkip, part)
		end
	end
	if head then
		for _, key in { "Eye1", "Eye2" } do
			local eye = findJoint(head, key)
			if eye then
				table.insert(headSkip, eye)
			end
		end
	end
	local backL, backR = legs.LegB1, legs.LegB2
	local hips: Vector3 = Vector3.zero
	if backL and backR then
		hips = (backL.rest.Position + backR.rest.Position) / 2
	end
	local isLoaf = model:GetAttribute("Loaf") ~= nil
		or string.find(model.Name, "_Loaf", 1, true) ~= nil
	local kind = model:GetAttribute("Cat")
	local parent = model.Parent
	seedCount += 1
	local now = os.clock()
	rigs[model] = {
		model = model,
		body = body,
		head = head,
		headRest = bodyCF:ToObjectSpace(headCF),
		tail = tail,
		tailRest = if tail then bodyCF:ToObjectSpace(tail:GetPivot()) else CFrame.identity,
		earL = earL,
		earLRest = if earL then headCF:ToObjectSpace(earL:GetPivot()) else CFrame.identity,
		earR = earR,
		earRRest = if earR then headCF:ToObjectSpace(earR:GetPivot()) else CFrame.identity,
		headParts = if absolute then partsOf(head, headCF, headSkip) else nil,
		tailParts = if absolute and tail then partsOf(tail, tail:GetPivot(), {}) else nil,
		earLParts = if absolute and earL then partsOf(earL, earL:GetPivot(), {}) else nil,
		earRParts = if absolute and earR then partsOf(earR, earR:GetPivot(), {}) else nil,
		zzz = nil,
		eyes = eyes,
		eyesShut = false,
		pose = CatPose.newPose(),
		state = CatPose.newState(CatPose.hash(seedCount, 7), now),
		nextAt = 0,
		moved = false,
		moodFrom = moodSource(model),
		moodLookAt = now + 1,
		scale = model:GetScale(),
		blinkWritten = 0,
		legs = legs,
		hips = hips,
		idleBody = CatIdle.bodyOf(
			legs.LegB1 ~= nil and legs.LegB2 ~= nil,
			legs.LegF1 ~= nil and legs.LegF2 ~= nil,
			isLoaf
		),
		idle = nil,
		kind = if type(kind) == "string" then kind else nil,
		anchor = if parent and parent:IsA("Model") then parent :: Model else nil,
		home = nil,
		written = nil,
		target = nil,
		anchorAt = nil,
		legsAt = nil,
		legsTurned = false,
	}
end

local function pivotTo(instance: PVInstance?, target: CFrame)
	if instance and instance.Parent then
		instance:PivotTo(target)
	end
end

-- A joint to `target`: its kept parts when the rig was built with jointWrite, else its pivot.
local function place(instance: PVInstance?, list: JointParts?, target: CFrame)
	if list then
		if instance and instance.Parent then
			writeParts(list, target)
		end
	else
		pivotTo(instance, target)
	end
end

-- A rest offset measured at one model scale, moved to another: the turn stays, the distance grows by `ratio`.
function CatMotion.scaled(rest: CFrame, ratio: number): CFrame
	return CFrame.new(rest.Position * ratio) * rest.Rotation
end

-- Something ScaleTo'd the cat after its rig was built (Carry.hold's CarryScale, issue 903: a carried Suds blinked
-- with eyes sized and placed for scale 1, hidden inside the bigger head). The rest offsets and eye sizes follow the
-- new scale, so a blink and the head turns stay true. Measured, not rebuilt, so a cat scaled mid blink keeps its
-- full eyes.
-- How much the rig's measurements grow from scale `from` to scale `to`, or nil when the scale has not changed.
function CatMotion.scaleRatio(from: number, to: number): number?
	if from <= 0 or math.abs(to - from) < 1e-4 then
		return nil
	end
	return to / from
end

CatMotion.SCALE_FLAG = "carryBlink" -- issue 903, off by default (Suds's carry is the first session)

local function followScale(rig: Rig)
	if not LiveFlags.isOn(CatMotion.SCALE_FLAG) then
		return
	end
	local now = rig.model:GetScale()
	local ratio = CatMotion.scaleRatio(rig.scale, now)
	if ratio == nil then
		return
	end
	rig.scale = now
	rig.headRest = CatMotion.scaled(rig.headRest, ratio)
	rig.tailRest = CatMotion.scaled(rig.tailRest, ratio)
	rig.earLRest = CatMotion.scaled(rig.earLRest, ratio)
	rig.earRRest = CatMotion.scaled(rig.earRRest, ratio)
	for _, leg in rig.legs do
		leg.rest = CatMotion.scaled(leg.rest, ratio)
		local list = leg.parts
		if list then
			for i, offset in list.offsets do
				list.offsets[i] = CatMotion.scaled(offset, ratio)
			end
		end
	end
	for _, list in { rig.headParts, rig.tailParts, rig.earLParts, rig.earRParts } do
		if list then
			for i, offset in list.offsets do
				list.offsets[i] = CatMotion.scaled(offset, ratio)
			end
		end
	end
	rig.hips *= ratio
	for _, eye in rig.eyes do
		eye.rest = CatMotion.scaled(eye.rest, ratio)
		for _, entry in eye.parts do
			entry.offset = CatMotion.scaled(entry.offset, ratio)
			entry.size *= ratio
		end
	end
end

-- The Body frame the cat was given: the one this module left it at, moved along with its anchor when a walk on this
-- device carried the anchor (and the cat, offset and all), or wherever the server or anyone else put it.
local function homeOf(rig: Rig, now: CFrame): CFrame
	local written, home = rig.written, rig.home
	if written == nil or home == nil then
		return now
	end
	if now == written then
		return home
	end
	local anchor, anchorAt = rig.anchor, rig.anchorAt
	if anchor and anchorAt and anchor.Parent then
		local delta = anchor:GetPivot() * anchorAt:Inverse()
		local carried = delta * written
		if
			(carried.Position - now.Position).Magnitude < 1e-3
			and carried.LookVector:Dot(now.LookVector) > 0.99999
		then
			return delta * home
		end
	end
	return now
end

-- (idle poses) Moves the whole cat for the pose's lift and tilt, or back to its home with none; returns Body's
-- frame to pose the joints from. A cat that was never moved is left alone.
local function placeBody(rig: Rig, mix: CatIdle.Mix?): CFrame
	local now = rig.body.CFrame
	local offset = CFrame.identity
	local lift = 0
	if mix then
		local t = mix.tilt
		if t[1] ~= 0 or t[2] ~= 0 or t[3] ~= 0 then
			offset = CFrame.new(rig.hips) * CFrame.Angles(t[1], t[2], t[3]) * CFrame.new(-rig.hips)
		end
		lift = mix.lift * rig.model:GetScale()
	end
	local moving = lift ~= 0 or offset ~= CFrame.identity
	if rig.written == nil and not moving then
		return now
	end
	local home = homeOf(rig, now)
	local target = if moving then CFrame.new(0, lift, 0) * home * offset else home
	if not (now == rig.written and target == rig.target) and target ~= now then
		rig.model:PivotTo(target * now:ToObjectSpace(rig.model:GetPivot()))
	end
	if moving then
		local anchor = rig.anchor
		rig.home = home
		rig.target = target
		rig.written = rig.body.CFrame
		rig.anchorAt = if anchor and anchor.Parent then anchor:GetPivot() else nil
	else
		rig.home, rig.target, rig.written, rig.anchorAt = nil, nil, nil, nil
	end
	return rig.body.CFrame
end

local function turnOf(mix: CatIdle.Mix?, piece: string): CFrame
	local a = if mix then mix.pieces[piece] else nil
	return if a then CFrame.Angles(a[1], a[2], a[3]) else CFrame.identity
end

-- (idle poses) The legs only move for a pose, so they are written while one blends, when the body moved, and once
-- more to put them back.
local function writeLegs(rig: Rig, bodyCF: CFrame, mix: CatIdle.Mix?, blending: boolean)
	local turned = false
	if mix then
		for _, key in CatIdle.LEGS do
			if mix.pieces[key] then
				turned = true
			end
		end
	end
	-- (legTuck) in a loaf or a sleep the legs are not folded flat but drawn up into the lowered body
	local up = if mix and tuckOn then CatIdle.tuckOf(mix) * rig.model:GetScale() else 0
	if up > 0 then
		turned = true
	end
	if not turned and not rig.legsTurned then
		return
	end
	if turned and not blending and bodyCF == rig.legsAt then
		return
	end
	local legsCF = if up > 0 then bodyCF * CFrame.new(0, up, 0) else bodyCF
	for key, leg in rig.legs do
		place(leg.joint, leg.parts, legsCF * leg.rest * turnOf(mix, key))
	end
	rig.legsAt = bodyCF
	rig.legsTurned = turned
end

local function apply(rig: Rig, pose: CatPose.Pose, mix: CatIdle.Mix?, blending: boolean)
	followScale(rig)
	local bodyCF = placeBody(rig, mix)
	local headCF = bodyCF
		* rig.headRest
		* turnOf(mix, "Head")
		* CFrame.Angles(pose.headPitch, pose.headYaw, pose.headRoll)
	place(rig.head, rig.headParts, headCF)
	place(rig.earL, rig.earLParts, headCF * rig.earLRest * CFrame.Angles(0, 0, pose.earL))
	place(rig.earR, rig.earRParts, headCF * rig.earRRest * CFrame.Angles(0, 0, pose.earR))
	place(
		rig.tail,
		rig.tailParts,
		bodyCF * rig.tailRest * turnOf(mix, "Tail") * CFrame.Angles(pose.tailPitch, pose.tailYaw, 0)
	)
	writeLegs(rig, bodyCF, mix, blending)
	-- Head:PivotTo carried the eyes along, so the eyes only need writing when the blink changes (a sleeping cat's
	-- shut eyes are written once). With jointWrite the head's own parts leave the eyes out, so they follow every write.
	if pose.blink ~= rig.blinkWritten or rig.headParts ~= nil then
		local squash = 1 - CatPose.BLINK_SQUASH * pose.blink
		for _, eye in rig.eyes do
			local eyeCF = headCF * eye.rest
			for _, entry in eye.parts do
				local o = entry.offset
				entry.part.Size = Vector3.new(entry.size.X, entry.size.Y * squash, entry.size.Z)
				entry.part.CFrame = eyeCF * CFrame.new(o.X, o.Y * squash, o.Z) * o.Rotation
			end
		end
		rig.blinkWritten = pose.blink
		rig.eyesShut = pose.blink > 0
	end
end

local restPose = CatPose.newPose()

-- (idleFlow) Small Z's that float up over a sleeping cat's head, looped by TweenService so no frame code runs.
CatMotion.Z_COUNT = 3
CatMotion.Z_SECONDS = 2.4
-- The part the Z's float over: the head's own biggest part, never a dirt piece (Mud01, Tangle06: Models inside the
-- head), an ear or an eye, so the Z's sit over the head on every cat look (issue 1277).
local function zAnchor(rig: Rig): BasePart
	local head = rig.head
	if head and head:IsA("BasePart") then
		return head :: BasePart
	end
	local best: BasePart? = nil
	local size = 0
	if head then
		for _, child in head:GetChildren() do
			if child:IsA("BasePart") then
				local part = child :: BasePart
				local volume = part.Size.X * part.Size.Y * part.Size.Z
				if volume > size then
					best, size = part, volume
				end
			end
		end
	end
	return best or rig.body
end

local function setZzz(rig: Rig, on: boolean)
	local shown = rig.zzz
	if not on then
		if shown then
			rig.zzz = nil
			shown:Destroy()
		end
		return
	end
	if shown and shown.Parent then
		return
	end
	sweepZzz(rig.model, nil)
	local over = zAnchor(rig)
	local TweenService = game:GetService("TweenService")
	local gui = Instance.new("BillboardGui")
	gui.Name = CatMotion.Z_NAME
	gui.Size = UDim2.fromOffset(60, 70)
	gui.StudsOffsetWorldSpace = Vector3.new(0.4, 1.1, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 60
	gui.Adornee = over
	for i = 1, CatMotion.Z_COUNT do
		local z = Instance.new("TextLabel")
		z.Name = "Z" .. i
		z.BackgroundTransparency = 1
		z.Text = "z"
		z.Font = Enum.Font.FredokaOne
		z.TextColor3 = Color3.fromHex("FFFFFF")
		z.TextStrokeColor3 = Color3.fromHex("5B6B9A")
		z.TextStrokeTransparency = 0.2
		z.TextScaled = true
		z.Size = UDim2.fromScale(0.3, 0.3)
		z.Position = UDim2.fromScale(0.1, 0.7)
		z.TextTransparency = 0
		z.Parent = gui
		local tween = TweenService:Create(
			z,
			TweenInfo.new(
				CatMotion.Z_SECONDS,
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.Out,
				-1,
				false,
				(i - 1) * CatMotion.Z_SECONDS / CatMotion.Z_COUNT
			),
			{
				Position = UDim2.fromScale(0.6, 0),
				Size = UDim2.fromScale(0.42, 0.42),
				TextTransparency = 1,
				TextStrokeTransparency = 1,
			}
		)
		tween:Play()
	end
	gui.Parent = over
	rig.zzz = gui
end

-- (sleepSmooth) Gone at once, as setZzz(rig, false).
local function dropZzz(rig: Rig)
	setZzz(rig, false)
	rig.zLabels, rig.zWant, rig.zSeen, rig.zBorn = nil, nil, nil, nil
end

-- (sleepSmooth) The Z cloud: in the head's size, up and to the right of its top in the camera's axes, drawn over the
-- cat (AlwaysOnTop) so the head or body never hides it. drawZzz moves the Z's each frame.
local function buildZzz(rig: Rig): (BillboardGui, { TextLabel })
	sweepZzz(rig.model, nil)
	local over = zAnchor(rig)
	local head = rig.head
	local reach = if head and head:IsA("Model") then (head :: Model):GetExtentsSize() else over.Size
	local w, h, side, up = SleepZ.place(reach.Magnitude / 2)
	local gui = Instance.new("BillboardGui")
	gui.Name = CatMotion.Z_NAME
	gui.Size = UDim2.fromScale(w, h) -- studs
	gui.StudsOffset = Vector3.new(side, up, 0)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	gui.MaxDistance = SleepZ.MAX_DISTANCE
	gui.Adornee = over
	local labels: { TextLabel } = {}
	for i = 1, SleepZ.COUNT do
		local z = Instance.new("TextLabel")
		z.Name = "Z" .. i
		z.BackgroundTransparency = 1
		z.AnchorPoint = Vector2.new(0.5, 0.5)
		z.Text = if i == SleepZ.COUNT then "Z" else "z"
		z.Font = Enum.Font.FredokaOne
		z.TextColor3 = Color3.fromHex("FFFFFF")
		z.TextStrokeColor3 = Color3.fromHex("5B6B9A")
		z.TextScaled = true
		z.TextTransparency = 1
		z.TextStrokeTransparency = 1
		z.Parent = gui
		labels[i] = z
	end
	gui.Parent = over
	return gui, labels
end

-- (sleepSmooth) Fades the cloud in or out by rig.zWant and moves each Z up its path; gone once faded out.
local function drawZzz(rig: Rig, now: number, dt: number)
	local seen = SleepZ.seen(rig.zSeen or 0, rig.zWant == true, dt)
	rig.zSeen = seen
	local gui = rig.zzz
	if seen <= 0 then
		if gui then
			rig.zzz, rig.zLabels = nil, nil
			gui:Destroy()
		end
		return
	end
	local labels = rig.zLabels
	if gui == nil or gui.Parent == nil or labels == nil then
		local made, list = buildZzz(rig)
		rig.zzz, rig.zLabels, rig.zBorn = made, list, now
		gui, labels = made, list
	end
	local box = (gui :: BillboardGui).Size
	local aspect = box.X.Scale / math.max(box.Y.Scale, 1e-3)
	local t = now - (rig.zBorn or now)
	for i, z in labels :: { TextLabel } do
		local x, y, size, fade, tilt = SleepZ.at(i, SleepZ.COUNT, t)
		local a = SleepZ.Z_SIZE * size
		z.Position = UDim2.fromScale(x, y)
		z.Size = UDim2.fromScale(a, a * aspect)
		z.Rotation = tilt
		local clear = 1 - (1 - fade) * seen
		z.TextTransparency = clear
		z.TextStrokeTransparency = 0.2 + 0.8 * clear
	end
end

-- (sleepStill, issue 3279) May this cat show Z's now: not while it is hidden (CounterCrate hides the real crate and its
-- cat by Transparency, which a BillboardGui ignores) and not while it is moved (a carried crate, a set down, a line
-- shift), nor for STILL_SECONDS after. Notes where the Body is, so each call measures the move since the last one; a
-- cat not looked at before waits for its next look.
local function zStill(rig: Rig, now: number): boolean
	local body = rig.body
	local at = body.Position
	local was, wasAt = rig.zPos, rig.zPosAt
	rig.zPos, rig.zPosAt = at, now
	if SleepZ.hidden(body.Transparency, body.LocalTransparencyModifier) then
		return false
	end
	if was == nil or wasAt == nil then
		return false
	end
	if SleepZ.moving((at - was).Magnitude, now - wasAt) then
		rig.zMovedAt = now
	end
	return SleepZ.calm(rig.zMovedAt, now)
end

-- Whether the Z's show over a cat whose idle mix is `mix`. (sleepSmooth) Only notes it, with hysteresis; drawZzz
-- fades them.
local function wantZzz(rig: Rig, allowed: boolean, mix: CatIdle.Mix?, now: number)
	if stillOn and allowed and mix ~= nil and not zStill(rig, now) then
		dropZzz(rig) -- gone at once: a fade would ride along with the crate
		return
	end
	if smoothOn then
		rig.zWant = allowed and mix ~= nil and SleepZ.want(rig.zWant == true, mix.shut)
		return
	end
	setZzz(rig, allowed and mix ~= nil and mix.shut >= 0.99)
end

-- `fade` (sleepSmooth, a cat leaving the motion places): its Z's fade out rather than vanish.
local function toRest(rig: Rig, fade: boolean?)
	if rig.moved and rig.body.Parent then
		rig.blinkWritten = -1 -- writes the eyes back to full size once
		apply(rig, restPose, nil, true)
	end
	rig.moved = false
	rig.idle = nil
	if fade and smoothOn then
		rig.zWant = false
	else
		dropZzz(rig)
	end
end

-- (idle poses) Moves a cat's idle state on and returns its mix (nil: as built) and whether a blend runs.
local function idleOf(rig: Rig, now: number, reduced: boolean): (CatIdle.Mix?, boolean)
	local idleBody: CatIdle.Body? = rig.idleBody
	local t = idleTable
	if idleBody == nil or t == nil then
		return nil, false
	end
	local body: CatIdle.Body = idleBody
	local state = rig.idle or CatIdle.newState(now, rig.state.seed)
	rig.idle = state
	state.tuck = tuckOn
	local place = if idleOn then rig.model:GetAttribute(IdleRules.ATTRIBUTE) else nil
	local blending = CatIdle.step(
		state,
		t,
		body,
		if IdleRules.valid(place) then place :: string else nil,
		now,
		rig.state.seed,
		reduced,
		flowOn,
		smoothOn,
		rig.kind,
		lifeOn
	)
	local m = CatIdle.mix(state, t, rig.kind, now)
	if CatIdle.still(m) then
		return nil, blending
	end
	return m, blending
end

-- Whether a cat past the motion budget still takes idle poses: it has an idle body and a mark (Sync's run on
-- 0d564b9: with 36 cats about, the helper stand cats never got one of the 10 motion places and never changed pose).
local function idleOnly(rig: Rig): boolean
	return idleOn
		and idleTable ~= nil
		and rig.idleBody ~= nil
		and (rig.idle ~= nil or IdleRules.valid(rig.model:GetAttribute(IdleRules.ATTRIBUTE)))
end

-- (sleepSmooth, issue 1429) A cat that lost its motion place while in an idle pose blends back to its built pose
-- first, as a cat whose Idle mark goes does. True while that blend runs; false once there is nothing left to ease
-- (the caller then rests it as before).
local function easeOut(rig: Rig, now: number): boolean
	local state, t = rig.idle, idleTable
	local idleBody: CatIdle.Body? = rig.idleBody
	if state == nil or t == nil or idleBody == nil then
		return false
	end
	local body: CatIdle.Body = idleBody
	local blending = CatIdle.step(
		state,
		t,
		body,
		nil,
		now,
		rig.state.seed,
		false,
		flowOn,
		true,
		rig.kind,
		lifeOn
	)
	if not blending then
		return false
	end
	rig.zWant = false
	apply(rig, restPose, CatIdle.mix(state, t, rig.kind, now), true)
	rig.moved = true
	rig.restAt = nil
	return true
end

type Near = { rig: Rig, distance: number }

local function step()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local from = camera.CFrame.Position
	local now = os.clock()
	local reduced = reducedMotion()
	-- With catIdles on, the nearest cats get the motion places (table order picked them before), and the next
	-- IDLE_EXTRA marked cats in range hold their idle poses without the breathing and blinks.
	local order: { Near } = {}
	for model, rig in rigs do
		if model.Parent == nil or rig.body.Parent == nil then
			rigs[model] = nil
			continue
		end
		table.insert(
			order,
			{ model = model, rig = rig, distance = (rig.body.Position - from).Magnitude }
		)
	end
	if idleOn then
		table.sort(order, function(a: Near, b: Near): boolean
			return a.distance < b.distance
		end)
	end
	local budget = CatPose.maxCats(tier)
	local extra = if idleOn then CatMotion.IDLE_EXTRA[tier] else 0
	for _, entry in order do
		local rig, distance = entry.rig, entry.distance
		local found = CatPose.step(distance, tier)
		if found ~= nil and budget <= 0 then
			if extra > 0 and idleOnly(rig) then
				extra -= 1
				if now >= rig.nextAt then
					local mix, blending = idleOf(rig, now, reduced)
					wantZzz(rig, flowOn and not reduced, mix, now)
					rig.nextAt = now + found * (if blending then 1 else CatMotion.IDLE_SLOW)
					-- (idleFlow) the slow look-in never runs past the end of a hold, so a stretch is not held over
					-- its cap while the cat waits for its next look (issue 1277: dirty Patches 3.3 to 3.5 s)
					local idle = rig.idle
					if flowOn and idle then
						rig.nextAt = math.min(rig.nextAt, math.max(idle.nextAt, now))
					end
					-- a held pose is written again only when the cat was moved (by its carrier or the server)
					if blending or rig.restAt ~= rig.body.CFrame or (mix == nil) == rig.moved then
						apply(rig, restPose, mix, blending)
						rig.moved = mix ~= nil or blending
						rig.restAt = rig.body.CFrame
					end
				end
				continue
			end
			found = nil
		end
		if found == nil then
			if not (smoothOn and easeOut(rig, now)) then
				toRest(rig, true)
			end
			continue
		end
		local interval: number = found
		budget -= 1
		rig.restAt = nil
		if CatPose.busy(rig.state, now) then
			interval = CatPose.baseStep(tier)
		end
		if now < rig.nextAt then
			continue
		end
		CatPose.sample(rig.pose, rig.state, now, reduced)
		local fill = moodOf(rig, now)
		if fill then
			CatPose.applyMood(rig.pose, rig.state, now, fill, reduced)
		end
		local mix, blending = idleOf(rig, now, reduced)
		wantZzz(rig, flowOn and not reduced, mix, now)
		if mix then
			rig.pose.blink = math.max(rig.pose.blink, mix.shut)
		end
		if blending then
			interval = CatPose.baseStep(tier)
		end
		rig.nextAt = now + interval
		apply(rig, rig.pose, mix, blending)
		rig.moved = true
	end
	-- (sleepSmooth) the Z's move every frame, whatever each cat's own interval
	local dt = math.min(now - lastStep, 0.1)
	lastStep = now
	-- (sleepStill) a cat that shows Z's is watched every frame, so they go the moment it is moved or hidden
	if stillOn then
		for _, rig in rigs do
			if (rig.zzz or rig.zWant) and not zStill(rig, now) then
				dropZzz(rig)
			end
		end
	end
	if smoothOn then
		for _, rig in rigs do
			if rig.zzz or rig.zWant then
				drawZzz(rig, now, dt)
			end
		end
	end
end

local function isCat(instance: Instance?): boolean
	return instance ~= nil and instance:IsA("Model") and instance:GetAttribute("Cat") ~= nil
end

-- With streaming on, a cat's joints can arrive after the cat Model. A Body, Head or Tail that turns up late
-- rebuilds that cat's rig, so the rest offsets are always taken from a whole, unmoved cat.
-- (jointWrite) The cat a late part belongs to, a few levels up (a leg's claw sits two below the cat).
local function catOf(instance: Instance): Model?
	local at = instance.Parent
	for _ = 1, 5 do
		if at == nil then
			return nil
		end
		if isCat(at) then
			return at :: Model
		end
		at = at.Parent
	end
	return nil
end

local function kept(rig: Rig, part: BasePart): boolean
	local lists = { rig.headParts, rig.tailParts, rig.earLParts, rig.earRParts }
	for _, leg in rig.legs do
		table.insert(lists, leg.parts)
	end
	for _, list in lists do
		if list and table.find(list.parts, part) then
			return true
		end
	end
	for _, eye in rig.eyes do
		for _, entry in eye.parts do
			if entry.part == part then
				return true
			end
		end
	end
	return false
end

local function consider(instance: Instance)
	if isCat(instance) then
		attach(instance :: Model)
		return
	end
	-- (jointWrite) a part that streams into a joint after the rig was built would be left behind by the part writes,
	-- so the cat goes back to rest and its rig is built again with it
	if lateOn and instance:IsA("BasePart") then
		local cat = catOf(instance)
		local rig = if cat then rigs[cat] else nil
		if rig and instance ~= (rig.body :: Instance) then
			local home: CFrame?, written: CFrame? = rig.home, rig.written
			if home and written then
				local part = instance :: BasePart
				part.CFrame = written * home:ToObjectSpace(part.CFrame)
			end
		end
	end
	if instance:IsA("BasePart") then
		local cat = catOf(instance)
		local rig = if cat then rigs[cat] else nil
		if cat and rig and rig.headParts ~= nil and instance ~= (rig.body :: Instance) then
			local underJoint = false
			for _, joint in { rig.head, rig.tail } do
				if joint and instance:IsDescendantOf(joint) then
					underJoint = true
				end
			end
			for _, leg in rig.legs do
				if instance:IsDescendantOf(leg.joint) then
					underJoint = true
				end
			end
			if underJoint and not kept(rig, instance :: BasePart) then
				toRest(rig)
				rigs[cat] = nil
				attach(cat)
				return
			end
		end
	end
	local parent = instance.Parent
	if not isCat(parent) then
		return
	end
	local model = parent :: Model
	local key = CatPose.jointKey(instance.Name)
	local rig = rigs[model]
	if
		rig
		and (
			key == "Body"
			or (key == "Head" and rig.head == nil)
			or (key == "Tail" and rig.tail == nil)
			or (key ~= nil and table.find(CatIdle.LEGS, key) ~= nil and rig.legs[key] == nil)
		)
	then
		toRest(rig)
		rigs[model] = nil
	end
	if key then
		attach(model)
	end
end

-- Model-Agent's pose table (a JSON ModuleScript in Assets), made safe; nil until it is there.
local function loadIdleTable(): CatIdle.Table?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local module = if assets then assets:FindFirstChild("CleanACat_IdlePoses") else nil
	if not (module and module:IsA("ModuleScript")) then
		return nil
	end
	local ok, raw = pcall(require, module)
	return if ok then CatIdle.parse(raw) else nil
end

CatMotion.START_WAIT = 3

function CatMotion.start(deviceTier: "low" | "high", isOn: () -> boolean)
	if started then
		return
	end
	started = true
	tier = deviceTier
	-- (issue 1526) the first player of a new server can start before the server has read the switches. Every rig was
	-- then built with them all off (the old Z's, the old blink) and built again a moment later, a visible hitch on
	-- start. So the first rigs wait for that read, at most START_WAIT seconds; the cats stand as built until then.
	local function begin()
		enabled = isOn()
		-- (issue 1277) the switches a rig is built by are read before the first rigs: the cats already here at start were
		-- built with them all off, so their eyes kept the off-middle blink (Patches' 0.07 stud drift) for the whole visit
		jointOn = LiveFlags.isOn(CatMotion.JOINT_FLAG)
		flowOn = LiveFlags.isOn(CatMotion.FLOW_FLAG)
		lateOn = LiveFlags.isOn(CatMotion.LATE_FLAG)
		for _, instance in Workspace:GetDescendants() do
			consider(instance)
		end
		Workspace.DescendantAdded:Connect(consider)
		local checkAt = 0
		RunService.PreSimulation:Connect(function()
			local now = os.clock()
			if now >= checkAt then
				checkAt = now + 1
				idleOn = LiveFlags.isOn(IdleRules.FLAG)
				local wasJoint, wasFlow = jointOn, flowOn
				jointOn = LiveFlags.isOn(CatMotion.JOINT_FLAG)
				flowOn = LiveFlags.isOn(CatMotion.FLOW_FLAG)
				-- (issue 1277) idleFlow changes how the eyes are kept too, so its flip rebuilds the rigs as jointWrite's does
				if jointOn ~= wasJoint or flowOn ~= wasFlow then
					-- every rig is built again the new way, each from its rest
					for model, rig in rigs do
						toRest(rig)
						rigs[model] = nil
					end
					for _, instance in Workspace:GetDescendants() do
						if isCat(instance) then
							attach(instance :: Model)
						end
					end
				end
				lifeOn = LiveFlags.isOn(CatIdle.LIFE_FLAG)
				CatIdle.setSoft(LiveFlags.isOn(CatIdle.SOFT_FLAG)) -- (stretchSoft, issue 1802)
				tuckOn = LiveFlags.isOn(CatIdle.TUCK_FLAG)
				lateOn = LiveFlags.isOn(CatMotion.LATE_FLAG)
				stillOn = LiveFlags.isOn(SleepZ.STILL_FLAG)
				local wasSmooth = smoothOn
				smoothOn = LiveFlags.isOn(SleepZ.FLAG)
				if smoothOn ~= wasSmooth then
					for _, rig in rigs do
						dropZzz(rig) -- each way draws its own Z's
					end
				end
				if idleOn and idleTable == nil and now >= idleLookAt then
					idleLookAt = now + 5
					idleTable = loadIdleTable()
				end
				local on = isOn()
				if enabled and not on then
					for _, rig in rigs do
						toRest(rig)
					end
				end
				enabled = on
			end
			if enabled then
				step()
			end
		end)
	end
	if LiveFlags.read() then
		begin()
	else
		task.spawn(function()
			LiveFlags.waitForRead(CatMotion.START_WAIT)
			begin()
		end)
	end
end

-- `share` (fussyCalm): a soft squirm plays this share of the shake-off (0 to 1); the full one without it.
function CatMotion.shake(cat: Model, share: number?)
	local rig = rigs[cat]
	if rig then
		rig.state.shakeAt = os.clock()
		rig.state.shakeShare = if share and share == share then math.clamp(share, 0, 1) else 1
	end
end

-- (issue 1840, Sync's run of PR 1830: a counter cat dipped 0.23 studs every 4th frame while the line stepped down)
-- A walk slid the counter cat to its new spot with PivotTo from where it sat, so between this module's steps it
-- showed at the rest height and on each step (every 4th frame) its idle pose's lift was put back from there: a
-- flicker. These two let a mover work in the cat's rest frame and keep the pose on:
--   CatMotion.rest(cat, pivot) -> CFrame    the cat's pivot with its whole-cat pose taken off (`pivot` as it is now)
--   CatMotion.carry(cat, restPivot)         puts the cat at `restPivot` with its pose kept, and moves the pose's
--                                           home with it, so the next step neither undoes nor repeats the move
-- (issue 1909, Sync's line step log on 9f9e0ae) This used to give nil whenever the Body had moved since this module
-- last wrote it, which on a line step is every frame the figure carried the cat or the slide wrote it, so rest and
-- carry dropped the pose: the cat drew 0.23 studs off for a frame (a flick at the hop top and on landing), and placeBody
-- then took that posed frame for a new home and laid the pose on twice (the drop before the hop). The pose is the
-- last one placeBody set, home to target, wherever the Body is now.
local function poseOf(rig: Rig): CFrame?
	local home, target = rig.home, rig.target
	if home == nil or target == nil then
		return nil
	end
	local pose: CFrame = home:ToObjectSpace(target)
	return pose
end

function CatMotion.rest(cat: Model, pivot: CFrame): CFrame
	local rig = rigs[cat]
	local pose = if rig then poseOf(rig) else nil
	if rig == nil or pose == nil then
		return pivot
	end
	local k = rig.body.CFrame:ToObjectSpace(cat:GetPivot())
	-- pivot = home * pose * k, so home * k = pivot * k^-1 * pose^-1 * k
	return pivot * k:Inverse() * pose:Inverse() * k
end

function CatMotion.carry(cat: Model, restPivot: CFrame)
	local rig = rigs[cat]
	local pose = if rig then poseOf(rig) else nil
	if rig == nil or pose == nil then
		cat:PivotTo(restPivot)
		return
	end
	local k = rig.body.CFrame:ToObjectSpace(cat:GetPivot())
	local home = restPivot * k:Inverse()
	local target = home * pose
	cat:PivotTo(target * k)
	rig.home = home
	rig.target = target
	rig.written = rig.body.CFrame
	local anchor = rig.anchor
	rig.anchorAt = if anchor and anchor.Parent then anchor:GetPivot() else nil
end

function CatMotion.hold(cat: Model)
	held[cat] = true
	local rig = rigs[cat]
	if rig then
		toRest(rig)
		rigs[cat] = nil
	end
	if flowOn then
		sweepZzz(cat, nil) -- a held copy cloned from a sleeping cat brings its Z's along
	end
end

-- Switch catRest (issue 1516, Derek 2026-12-02: "eyes hovering / models hovering sometimes in between animations";
-- cause found by Model-Agent). A rig takes its cat as it stands when the rig is built as the cat's rest. So a copy
-- made of a cat in a pose (lowered in a loaf, legs tucked, eyes squashed shut), or half way out of one, kept that as
-- its rest: eyes part shut or off their place and the cat sunk or lifted for as long as the copy lived, and posed
-- twice over when the copy took a pose of its own. atRest runs `fn` with every posed cat at or inside `root` put back
-- as built (joints, eyes, the lift), so whatever fn copies or measures is the cat at rest; each cat takes its pose
-- again on its next step. With the switch off it only runs fn.
CatMotion.REST_FLAG = "catRest"

function CatMotion.atRest(root: Instance, fn: () -> ())
	if not LiveFlags.isOn(CatMotion.REST_FLAG) then
		fn()
		return
	end
	local rested: { Rig } = {}
	for model, rig in rigs do
		if
			rig.moved
			and rig.body.Parent
			and ((model :: Instance) == root or model:IsDescendantOf(root))
		then
			rig.blinkWritten = -1 -- writes the eyes back to full size once
			apply(rig, restPose, nil, true)
			table.insert(rested, rig)
		end
	end
	fn() -- the caller keeps it from erroring
	for _, rig in rested do
		rig.moved = false
		rig.restAt = nil
		rig.nextAt = 0
	end
end

-- (catRest) Whether CatMotion.hold and release should wrap a move of the whole cat made by someone else (Effects/Hop):
-- a pivot read from a posed cat and written back was taken as the cat's new home, so the pose's lift stayed.
function CatMotion.restOn(): boolean
	return LiveFlags.isOn(CatMotion.REST_FLAG)
end

function CatMotion.release(cat: Model)
	if not held[cat] then
		return
	end
	held[cat] = nil
	if cat.Parent then
		attach(cat)
	end
end

function CatMotion.wiggle(cat: Model)
	local rig = rigs[cat]
	if rig then
		rig.state.wiggleAt = os.clock()
	end
end

return CatMotion
