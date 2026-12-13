--!strict
-- HotelStroll: a Cat Hotel playroom guest gets up, stretches, walks or hops to its next play spot and sits back down,
-- instead of sliding there in its sitting pose (issue 2796, switch hotelStroll, off by default). Derek, 2026-12-10:
-- "they look so clunky and floating around while sitting etc make sure they actually change to like stretching
-- getting up then walking or hoping around and make it look good". The steps, the timing and every pose are
-- shared/HotelStrollRules' (pure, with specs); the stretch and the walk are Derek's Catch a Cat Cafe cats'.
--
-- HotelController asks HotelStroll.play on each playroom move. When it takes the move, the sitting guest is hidden
-- on this device (each part's own Transparency, saved and restored) and a standing copy of the cat (Assets
-- CleanACat_Cat_<kind>; a pet guest's own model, which already stands) plays the stroll in a Workspace folder. The
-- hidden guest is carried along under the copy, so its bubble and check-out prompt follow it, and shows again on the
-- new spot once the copy has sat down. Looks only: the server already put the guest on its new spot.
--
-- The copy's joints are its Head, Tail and LegF1/F2/B1/B2 models (Model-Agent's rig, as CatWalkOut and PetGait use
-- them). Each joint's parts are kept in the joint's rest frame when the copy is made and all parts are written each
-- frame with one BulkMoveTo, as CatMotion's jointWrite does, so no stored joint pivot is trusted.
--
--   comfort  Reduced Motion, a cat past FAR studs from the camera, more than MAX strolls at once, or no standing
--            model: play returns false and HotelController keeps its plain walk
--
-- (switch hotelPath, issue 2990) With a way round the room's pieces (HotelPathRules, the corners from the server)
-- the walk and the hop follow it: the stroll's distance is the way's length and the cat faces along it, turning at
-- each corner. Without one it walks the straight line as before.
--
--   HotelStroll.play(cat, from, to, seconds, fromKind?, way?) -> boolean   takes the move, or false to leave it
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HotelPathRules = require(Shared:WaitForChild("HotelPathRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local HotelStrollRules = require(Shared:WaitForChild("HotelStrollRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local CatMotion = require(script.Parent:WaitForChild("CatMotion"))
local Effects = require(script.Parent)

local HotelStroll = {}

HotelStroll.FLAG = HotelStrollRules.FLAG
HotelStroll.FAR = 90 -- studs from the camera: past it the cat keeps the plain walk
HotelStroll.MAX = 8 -- strolls at once
HotelStroll.TURN_FLAT = 0.3 -- studs: a move shorter than this along the floor keeps its facing on the way
local FOLDER_NAME = "CleanACat_Fx_HotelStroll"
local LEG_KEYS = { "LegF1", "LegF2", "LegB1", "LegB2" }

type Group = { parts: { BasePart }, offsets: { CFrame } }
type Rig = {
	body: Group,
	head: Group?,
	tail: Group?,
	legs: { [string]: Group },
	neck: Vector3,
	tailRoot: Vector3,
	hips: { [string]: Vector3 },
	frontZ: number,
	backZ: number,
	hipY: number,
	all: { BasePart },
	frames: { CFrame },
}
type Stroll = {
	cat: Model,
	copy: Model,
	rig: Rig,
	plan: HotelStrollRules.Plan,
	scale: number,
	align: CFrame, -- the copy's pivot from the sitting guest's pivot
	from: CFrame,
	to: CFrame,
	travel: CFrame, -- the facing on the way (a rotation)
	way: { HotelPathRules.Point }?, -- (hotelPath) the walk round the pieces, world X and Z, from `from` to `to`
	wayLength: number,
	start: number,
	gone: RBXScriptConnection,
}

local strolls: { [Model]: Stroll } = {}
local count = 0
local saved: { [Instance]: number } = {}
local stepper: RBXScriptConnection? = nil

local function folder(): Folder
	local found = Workspace:FindFirstChild(FOLDER_NAME)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER_NAME
	made.Parent = Workspace
	return made
end

local function hide(root: Instance)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			if saved[d] == nil then
				saved[d] = (d :: any).Transparency
			end
			(d :: any).Transparency = 1
		end
	end
end

local function show(root: Instance)
	for _, d in root:GetDescendants() do
		local was = saved[d]
		if was ~= nil then
			(d :: any).Transparency = was
			saved[d] = nil
		end
	end
end

local function forget()
	for d in saved do
		if not d:IsDescendantOf(game) then
			saved[d] = nil
		end
	end
end

-- Which joint a part moves with: the nearest model above it named for one (Head, Tail, LegF1...), or nil (the body).
local function jointOf(part: Instance, copy: Model): string?
	local at = part.Parent
	while at and at ~= (copy :: Instance) do
		if at:IsA("Model") then
			for _, key in { "Head", "Tail", "LegF1", "LegF2", "LegB1", "LegB2" } do
				if at.Name == key or string.sub(at.Name, -(#key + 1)) == "_" .. key then
					return key
				end
			end
		end
		at = at.Parent
	end
	return nil
end

-- The box round `parts` in the copy's own space: its least and most corners.
local function box(base: CFrame, parts: { BasePart }): (Vector3, Vector3)
	local low = Vector3.new(math.huge, math.huge, math.huge)
	local high = -low
	for _, part in parts do
		local at = base:PointToObjectSpace(part.Position)
		local half = part.Size / 2
		low = low:Min(at - half)
		high = high:Max(at + half)
	end
	return low, high
end

local function group(base: CFrame, joint: Vector3, parts: { BasePart }): Group
	local frame = base * CFrame.new(joint)
	local offsets = {}
	for i, part in parts do
		offsets[i] = frame:ToObjectSpace(part.CFrame)
	end
	return { parts = parts, offsets = offsets }
end

-- The copy's rig, measured where it stands now (at rest, at its scale). Nil without four legs.
local function rigOf(copy: Model): Rig?
	local base = copy:GetPivot()
	local sorted: { [string]: { BasePart } } = {}
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			local key = jointOf(d, copy) or "Body"
			local list = sorted[key] or {}
			sorted[key] = list
			table.insert(list, d :: BasePart)
		end
	end
	local hips: { [string]: Vector3 } = {}
	local legs: { [string]: Group } = {}
	local frontZ, backZ, hipY = 0, 0, 0
	for _, key in LEG_KEYS do
		local parts = sorted[key]
		if parts == nil then
			return nil
		end
		local low, high = box(base, parts)
		local hip = Vector3.new((low.X + high.X) / 2, high.Y, (low.Z + high.Z) / 2)
		hips[key] = hip
		legs[key] = group(base, hip, parts)
		hipY += hip.Y / 4
		if string.sub(key, 4, 4) == "F" then
			frontZ += hip.Z / 2
		else
			backZ += hip.Z / 2
		end
	end
	local neck = Vector3.new(0, hipY, frontZ)
	local headParts = sorted.Head
	if headParts then
		local low, high = box(base, headParts)
		neck = Vector3.new((low.X + high.X) / 2, low.Y + 0.35 * (high.Y - low.Y), high.Z)
	end
	local tailRoot = Vector3.new(0, hipY, backZ)
	local tailParts = sorted.Tail
	if tailParts then
		local low, high = box(base, tailParts)
		tailRoot = Vector3.new((low.X + high.X) / 2, low.Y + 0.25 * (high.Y - low.Y), low.Z)
	end
	return {
		body = group(base, Vector3.zero, sorted.Body or {}),
		head = if headParts then group(base, neck, headParts) else nil,
		tail = if tailParts then group(base, tailRoot, tailParts) else nil,
		legs = legs,
		neck = neck,
		tailRoot = tailRoot,
		hips = hips,
		frontZ = frontZ,
		backZ = backZ,
		hipY = hipY,
		all = {},
		frames = {},
	}
end

local function about(point: Vector3, turn: CFrame): CFrame
	return CFrame.new(point) * turn * CFrame.new(-point)
end

-- Writes `pose` on the copy whose pivot is at `pivot`, at `scale` (cat units to studs).
local function write(rig: Rig, pivot: CFrame, pose: HotelStrollRules.Pose, scale: number)
	local all, frames = rig.all, rig.frames
	table.clear(all)
	table.clear(frames)
	local function add(g: Group, frame: CFrame)
		for i, part in g.parts do
			table.insert(all, part)
			table.insert(frames, frame * g.offsets[i])
		end
	end
	local tip = Vector3.new(0, rig.hipY, rig.frontZ + (rig.backZ - rig.frontZ) * pose.pivot)
	local body = pivot
		* CFrame.new(0, pose.lift * scale, 0)
		* about(tip, CFrame.Angles(pose.pitch, 0, pose.roll))
	add(rig.body, body)
	local head = rig.head
	if head then
		add(
			head,
			body * CFrame.new(rig.neck) * CFrame.Angles(pose.headPitch, pose.headYaw, pose.headRoll)
		)
	end
	local tail = rig.tail
	if tail then
		add(tail, body * CFrame.new(rig.tailRoot) * CFrame.Angles(-pose.tailPitch, pose.tailYaw, 0))
	end
	local swings = {
		LegF1 = pose.legF1,
		LegF2 = pose.legF2,
		LegB1 = pose.legB1,
		LegB2 = pose.legB2,
	}
	for key, g in rig.legs do
		add(g, body * CFrame.new(rig.hips[key]) * CFrame.Angles(swings[key] or 0, 0, 0))
	end
	Workspace:BulkMoveTo(all, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- A clean copy to play with: anchored, nothing to touch or tap, no scripts, no tags, not a "Cat" (CatMotion would
-- idle it and fight the stroll).
local function clean(copy: Model)
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		elseif
			d:IsA("ProximityPrompt")
			or d:IsA("Script")
			or d:IsA("LocalScript")
			or d:IsA("BillboardGui")
			or d:IsA("ParticleEmitter")
		then
			d:Destroy()
		end
	end
	for _, tag in copy:GetTags() do
		copy:RemoveTag(tag)
	end
	copy:SetAttribute("Cat", nil)
	copy.Name = "CleanACat_Fx_HotelStrollCat"
end

-- The standing copy of `cat` and whether the guest sits on its spots, or nil.
local function copyOf(cat: Model): (Model?, boolean)
	if cat:GetAttribute(HotelRules.PET_GUEST_ATTRIBUTE) ~= nil then
		local cloned: any = nil
		CatMotion.atRest(cat, function()
			cloned = (cat :: Instance):Clone()
		end)
		return cloned, false
	end
	local kind = cat:GetAttribute(HotelRules.GUEST_ATTRIBUTE)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if type(kind) == "string" and assets
		then assets:FindFirstChild("CleanACat_Cat_" .. kind)
		else nil
	if asset == nil or not asset:IsA("Model") then
		return nil, true
	end
	local copy = (asset :: Model):Clone() :: Model
	copy:ScaleTo(cat:GetScale())
	return copy, true
end

local function finish(stroll: Stroll)
	if strolls[stroll.cat] ~= stroll then
		return
	end
	strolls[stroll.cat] = nil
	count -= 1
	stroll.gone:Disconnect()
	stroll.copy:Destroy()
	if stroll.cat.Parent then
		stroll.cat:PivotTo(stroll.to)
		show(stroll.cat)
	end
	forget()
end

-- The facing on the way `s` studs along it: the way's own there when it has one, else the straight line's.
local function travelAt(stroll: Stroll, s: number): CFrame
	local way = stroll.way
	if way then
		local face = HotelPathRules.facing(way, s)
		if face then
			return CFrame.lookAt(Vector3.zero, Vector3.new(face.x, 0, face.z))
		end
	end
	return stroll.travel
end

local function heading(stroll: Stroll, h: number, s: number): CFrame
	local travel = travelAt(stroll, s)
	if h <= 1 then
		return stroll.from.Rotation:Lerp(travel, math.clamp(h, 0, 1))
	end
	return travel:Lerp(stroll.to.Rotation, math.clamp(h - 1, 0, 1))
end

local function step()
	local clock = os.clock()
	for _, stroll in strolls do
		local t = clock - stroll.start
		if t >= stroll.plan.total or stroll.cat.Parent == nil then
			finish(stroll)
			continue
		end
		local frame = HotelStrollRules.at(stroll.plan, t)
		local a, b = stroll.from.Position, stroll.to.Position
		local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local at = a
			+ flat * frame.along
			+ Vector3.new(0, (b.Y - a.Y) * frame.up + frame.arc * stroll.scale, 0)
		local s = stroll.wayLength * frame.along
		local way = stroll.way
		if way then
			-- (hotelPath) along the way round the pieces
			local p = HotelPathRules.pointAt(way, s)
			at = Vector3.new(p.x, at.Y, p.z)
		end
		local guest = CFrame.new(at) * heading(stroll, frame.heading, s)
		stroll.cat:PivotTo(guest)
		write(stroll.rig, guest * stroll.align, frame.pose, stroll.scale)
	end
	if count <= 0 and stepper then
		stepper:Disconnect()
		stepper = nil
	end
end

local function near(at: Vector3): boolean
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return false
	end
	return (camera.CFrame.Position - at).Magnitude <= HotelStroll.FAR
end

function HotelStroll.play(
	cat: Model,
	from: CFrame,
	to: CFrame,
	seconds: number,
	fromKind: string?,
	way: { HotelPathRules.Point }?
): boolean
	local guest: Model = cat -- kept unrefined for the stroll's record
	local old = strolls[cat]
	if old then
		finish(old)
	end
	if
		not LiveFlags.isOn(HotelStroll.FLAG)
		or Effects.reducedMotion()
		or count >= HotelStroll.MAX
		or cat.Parent == nil
		or not near(to.Position)
	then
		return false
	end
	local copy, sits = copyOf(cat)
	if copy == nil then
		return false
	end
	clean(copy)
	-- the copy's feet where the sitting guest's are, measured with both on the guest's pivot
	local pivot = cat:GetPivot()
	copy:PivotTo(pivot)
	local sitBox, sitSize = cat:GetBoundingBox()
	local standBox, standSize = copy:GetBoundingBox()
	local drop = (standBox.Position.Y - standSize.Y / 2) - (sitBox.Position.Y - sitSize.Y / 2)
	copy:PivotTo(pivot - Vector3.new(0, drop, 0))
	local align = pivot:ToObjectSpace(copy:GetPivot())
	local rig = rigOf(copy)
	if rig == nil then
		copy:Destroy()
		return false
	end
	local scale = math.max(cat:GetScale(), 0.05)
	local flatMove =
		Vector3.new(to.Position.X - from.Position.X, 0, to.Position.Z - from.Position.Z)
	local travel = if flatMove.Magnitude > HotelStroll.TURN_FLAT
		then CFrame.lookAt(Vector3.zero, flatMove.Unit)
		else from.Rotation
	local wayLength = if way then HotelPathRules.length(way) else flatMove.Magnitude
	local plan = HotelStrollRules.plan(
		wayLength / scale,
		(to.Position.Y - from.Position.Y) / scale,
		sits,
		HotelStrollRules.stretches(fromKind, math.random()),
		seconds + HotelStrollRules.MIN_DWELL
	)
	local stroll: Stroll
	stroll = {
		cat = guest,
		copy = copy,
		rig = rig,
		plan = plan,
		scale = scale,
		align = align,
		from = from,
		to = to,
		travel = travel,
		way = way,
		wayLength = wayLength,
		start = os.clock(),
		gone = cat.Destroying:Once(function()
			finish(stroll)
		end),
	}
	strolls[guest] = stroll
	count += 1
	write(rig, from * align, HotelStrollRules.at(plan, 0).pose, scale)
	copy.Parent = folder()
	cat:PivotTo(from)
	hide(cat)
	if stepper == nil then
		stepper = RunService.RenderStepped:Connect(step)
	end
	return true
end

-- Every stroll ends at once (the switch went off): the guests show on their spots.
function HotelStroll.stopAll()
	for _, stroll in strolls do
		finish(stroll)
	end
end

return HotelStroll
