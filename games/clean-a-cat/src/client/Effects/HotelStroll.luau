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
-- (switch hotelLife, issue 3688) With it on the copy never hands back to the sitting guest: once there it stays on
-- the spot doing the spot's activity (HotelLifeRules.pose: sits up and looks round on a tree or shelf, dozes in a bed,
-- eats at a bowl, runs through the tunnel and back, pounces at a toy) until the next move, which starts from where the
-- copy is and eases out of its pose. It also takes the moves with hotelStroll off, and up to MAX_LIFE guests at once,
-- so no guest slides. A guest seen for the first time starts on its spot doing its activity (stay), and one drawn
-- again elsewhere walks over from where its old model was last seen (seen).
--
-- (switch hotelHops, issue 4731) With it on every move is a trip of HotelHopRules': down off a high spot with a jump,
-- along the floor round the pieces, up onto the next with a jump. This device works the way out itself from the room
-- model (tripFor), so a guest drawn again part way through gets one too; the server's corners are not used. A room
-- without its PlayBlocks keeps the walk above.
--
--   HotelStroll.play(cat, from, to, seconds, fromKind?, way?, toKind?) -> boolean   takes the move, or false
--   HotelStroll.stay(cat, kind?) -> boolean    (hotelLife) the guest does its spot's activity where it is
--   HotelStroll.seen(room) -> CFrame?          (hotelLife) where room's guest was shown last, if it went just now
--   HotelStroll.tripFor(cat, from, to, sits, settles, stretch, seconds) -> Path?   (hotelHops) the way there
--   HotelStroll.near(at) -> boolean            close enough to the camera to be worth it
--   HotelStroll.stopAll()                      every stroll and stay ends, the guests show on their spots
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HotelHopRules = require(Shared:WaitForChild("HotelHopRules"))
local HotelLifeRules = require(Shared:WaitForChild("HotelLifeRules"))
local HotelPathRules = require(Shared:WaitForChild("HotelPathRules"))
local HotelPlayRules = require(Shared:WaitForChild("HotelPlayRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local HotelStrollRules = require(Shared:WaitForChild("HotelStrollRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local CatMotion = require(script.Parent:WaitForChild("CatMotion"))
local Effects = require(script.Parent)
local SleepZ = require(script.Parent:WaitForChild("SleepZ"))
local ZCloud = require(script.Parent:WaitForChild("ZCloud"))

local HotelStroll = {}

HotelStroll.FLAG = HotelStrollRules.FLAG
HotelStroll.FAR = 90 -- studs from the camera: past it the cat keeps the plain walk
HotelStroll.MAX = 8 -- strolls at once
HotelStroll.MAX_LIFE = 16 -- (hotelLife) strolls and stays at once
HotelStroll.LIFE_FLAG = HotelLifeRules.FLAG
HotelStroll.TURN_FLAT = 0.3 -- studs: a move shorter than this along the floor keeps its facing on the way
local FOLDER_NAME = "CleanACat_Fx_HotelStroll"
local LEG_KEYS = { "LegF1", "LegF2", "LegB1", "LegB2" }

-- (hotelHops) A guest's trip in its room's frame, and that frame.
export type Path = { trip: HotelHopRules.Trip, base: CFrame }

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
	path: Path?, -- (hotelHops) the whole move, instead of plan and way
	start: number,
	gone: RBXScriptConnection,
	toKind: string?, -- (hotelLife) the kind of spot it goes to
	fromPose: HotelStrollRules.Pose?, -- (hotelLife) the pose it eases out of
	pose: HotelStrollRules.Pose?, -- the pose written last
	frame: CFrame?, -- the guest's frame written last
}

-- (hotelLife) A guest on its spot doing the spot's activity: the copy stays, the sitting guest stays hidden.
type Stay = {
	cat: Model,
	copy: Model,
	rig: Rig,
	scale: number,
	align: CFrame,
	spot: CFrame, -- the guest's frame on its spot
	activity: string,
	seed: number,
	start: number,
	fromPose: HotelStrollRules.Pose?,
	pose: HotelStrollRules.Pose,
	frame: CFrame, -- the guest's frame written last
	tunnel: { HotelLifeRules.Step }?,
	tunnelTotal: number,
	gone: RBXScriptConnection,
	z: BillboardGui?, -- (zRest) the Z's over a guest dozing in a bed
	zLabels: { TextLabel }?,
	zSeen: number?, -- their fade, 0 to 1
}

local strolls: { [Model]: Stroll } = {}
local stays: { [Model]: Stay } = {}
local count = 0
local stayCount = 0
local lastSeen: { [number]: { frame: CFrame, at: number } } = {} -- (hotelLife) by room
local saved: { [Instance]: number } = {}
local stepper: RBXScriptConnection? = nil
local lastStep = os.clock()
local Z_NAME = "CleanACat_Fx_DozeZ"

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

local function lifeOn(): boolean
	return LiveFlags.isOn(HotelLifeRules.FLAG)
end

local function rememberSeen(cat: Model, frame: CFrame)
	local room = cat:GetAttribute(HotelRules.ROOM_ATTRIBUTE)
	if type(room) == "number" then
		lastSeen[room] = { frame = frame, at = os.clock() }
	end
end

local startStay: (
	cat: Model,
	copy: Model,
	rig: Rig,
	scale: number,
	align: CFrame,
	spot: CFrame,
	kind: string?,
	fromPose: HotelStrollRules.Pose?
) -> ()

-- (hotelLife) Ends `stay`: with `keep` the copy is handed back (a move starts from it), else it goes and the guest
-- shows on its spot.
local function endStay(stay: Stay, keep: boolean?)
	if stays[stay.cat] ~= stay then
		return
	end
	stays[stay.cat] = nil
	stayCount -= 1
	stay.gone:Disconnect()
	local z = stay.z
	if z then -- a kept copy walks off: no Z's ride along
		stay.z, stay.zLabels, stay.zSeen = nil, nil, nil
		z:Destroy()
	end
	if keep then
		return
	end
	stay.copy:Destroy()
	if stay.cat.Parent then
		stay.cat:PivotTo(stay.spot)
		show(stay.cat)
	end
	forget()
end

local function finish(stroll: Stroll)
	if strolls[stroll.cat] ~= stroll then
		return
	end
	strolls[stroll.cat] = nil
	count -= 1
	stroll.gone:Disconnect()
	if stroll.cat.Parent and lifeOn() then
		-- (hotelLife) the copy stays on the spot doing its activity; the guest stays hidden
		stroll.cat:PivotTo(stroll.to)
		startStay(
			stroll.cat,
			stroll.copy,
			stroll.rig,
			stroll.scale,
			stroll.align,
			stroll.to,
			stroll.toKind,
			stroll.pose
		)
		return
	end
	stroll.copy:Destroy()
	if stroll.cat.Parent then
		stroll.cat:PivotTo(stroll.to)
		show(stroll.cat)
	end
	forget()
end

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

-- The stroll's guest and copy at `guest` in `pose`, `t` seconds in.
local function draw(stroll: Stroll, t: number, guest: CFrame, pose: HotelStrollRules.Pose)
	local fromPose = stroll.fromPose
	if fromPose and t < HotelLifeRules.BLEND then
		-- (hotelLife) eases out of the activity it was doing
		pose =
			HotelLifeRules.blend(fromPose, pose, HotelStrollRules.smooth(t / HotelLifeRules.BLEND))
	end
	stroll.pose = pose
	stroll.frame = guest
	stroll.cat:PivotTo(guest)
	write(stroll.rig, guest * stroll.align, pose, stroll.scale)
end

-- (hotelHops) Each room layout ready for trips, by its PlayBlocks and PlayBounds text: the footprints and the floor's
-- height, the lowest play spot's.
local hopRooms: { [string]: { room: HotelPathRules.Room, floor: number } } = {}

local function hopRoom(hotel: Instance, base: CFrame): (HotelPathRules.Room?, number)
	local blocks = hotel:GetAttribute(HotelPathRules.BLOCKS_ATTRIBUTE)
	local bounds = hotel:GetAttribute(HotelPathRules.BOUNDS_ATTRIBUTE)
	if type(blocks) ~= "string" or blocks == "" then
		return nil, 0
	end
	local key = blocks .. "|" .. tostring(bounds)
	local known = hopRooms[key]
	if known then
		return known.room, known.floor
	end
	local floor = math.huge
	for _, d in hotel:GetDescendants() do
		if
			d:IsA("Attachment")
			and string.sub(d.Name, 1, #HotelPlayRules.PLAY_PREFIX) == HotelPlayRules.PLAY_PREFIX
		then
			floor = math.min(floor, base:PointToObjectSpace((d :: Attachment).WorldPosition).Y)
		end
	end
	if floor == math.huge then
		return nil, 0 -- the room is not all here yet
	end
	local room = HotelPathRules.room(
		HotelPathRules.parse(blocks),
		HotelPathRules.parseBounds(bounds),
		nil,
		true
	)
	hopRooms[key] = { room = room, floor = floor }
	return room, floor
end

local function spotAt(base: CFrame, at: CFrame): HotelHopRules.Spot
	local here = base:ToObjectSpace(at)
	local p, look = here.Position, here.LookVector
	return { x = p.X, y = p.Y, z = p.Z, yaw = HotelHopRules.yaw(look.X, look.Z) }
end

-- (hotelHops) The whole move of `cat` from `from` to `to`, or nil: the switch is off or the room has no footprints.
function HotelStroll.tripFor(
	cat: Model,
	from: CFrame,
	to: CFrame,
	sits: boolean,
	settles: boolean,
	stretch: boolean,
	seconds: number
): Path?
	local hotel = cat.Parent
	if not LiveFlags.isOn(HotelHopRules.FLAG) or hotel == nil or not hotel:IsA("Model") then
		return nil
	end
	local base = (hotel :: Model):GetPivot()
	local room, floor = hopRoom(hotel, base)
	if room == nil then
		return nil
	end
	local trip = HotelHopRules.plan(room, spotAt(base, from), spotAt(base, to), floor, {
		scale = cat:GetScale(),
		sits = sits,
		settles = settles,
		stretch = stretch,
		budget = seconds + HotelStrollRules.MIN_DWELL,
	})
	return { trip = trip, base = base }
end

-- (hotelHops) Where the guest is `t` seconds into its move, and its pose.
function HotelStroll.pathAt(path: Path, t: number): (CFrame?, HotelStrollRules.Pose?)
	local f = HotelHopRules.at(path.trip, t)
	if f == nil then
		return nil, nil
	end
	return path.base * CFrame.new(f.x, f.y, f.z) * CFrame.Angles(0, f.yaw, 0), f.pose
end

local function stepStrolls(clock: number)
	for _, stroll in strolls do
		local t = clock - stroll.start
		local path = stroll.path
		local total = if path then path.trip.total else stroll.plan.total
		if t >= total or stroll.cat.Parent == nil then
			finish(stroll)
			continue
		end
		if path then
			local guest, pose = HotelStroll.pathAt(path, t)
			if guest and pose then
				draw(stroll, t, guest, pose)
			end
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
		draw(stroll, t, guest, frame.pose)
	end
end

-- (zRest, issue 3698) The Z's over a guest dozing in a bed (SleepZ.dozing): they fade in once it has settled, out
-- when the switch goes off, and go at once when it gets up (endStay).
local function stayZzz(stay: Stay, t: number, dt: number, on: boolean)
	local want = on and stay.tunnel == nil and SleepZ.dozing(stay.activity, t)
	local seen = SleepZ.seen(stay.zSeen or 0, want, dt)
	stay.zSeen = seen
	local gui = stay.z
	if seen <= 0 then
		if gui then
			stay.z, stay.zLabels = nil, nil
			gui:Destroy()
		end
		return
	end
	local labels = stay.zLabels
	if gui == nil or gui.Parent == nil or labels == nil then
		local head = stay.copy:FindFirstChild("Head", true)
		local headGroup = stay.rig.head
		local fallback: BasePart? = if headGroup then headGroup.parts[1] else stay.rig.body.parts[1]
		if fallback == nil then
			return
		end
		local over = ZCloud.anchor(head, fallback :: BasePart)
		local reach = if head and head:IsA("Model")
			then (head :: Model):GetExtentsSize()
			else over.Size
		local madeGui, madeLabels = ZCloud.build(over, reach.Magnitude / 2, Z_NAME)
		stay.z, stay.zLabels = madeGui, madeLabels
		gui, labels = madeGui, madeLabels
	end
	ZCloud.draw(gui :: BillboardGui, labels :: { TextLabel }, seen, t - SleepZ.DOZE_AFTER)
end

-- (hotelLife) The guests on their spots, each doing its activity.
local function stepStays(clock: number)
	local dt = math.min(clock - lastStep, 0.1)
	lastStep = clock
	local zOn = stayCount > 0 and LiveFlags.isOn(SleepZ.REST_FLAG)
	for _, stay in stays do
		if stay.cat.Parent == nil then
			endStay(stay)
			continue
		end
		local t = clock - stay.start
		local pose: HotelStrollRules.Pose
		local guest = stay.spot
		local steps = stay.tunnel
		if steps then
			local offset, yaw, amount, walked = HotelLifeRules.tunnelAt(steps, stay.tunnelTotal, t)
			pose = HotelStrollRules.stand()
			HotelStrollRules.gait(pose, walked / stay.scale / HotelStrollRules.GAIT.stride, amount)
			guest = stay.spot * CFrame.new(0, 0, -offset) * CFrame.Angles(0, yaw, 0)
		else
			pose = HotelLifeRules.pose(stay.activity, t, stay.seed)
		end
		local fromPose = stay.fromPose
		if fromPose and t < HotelLifeRules.BLEND then
			pose = HotelLifeRules.blend(
				fromPose,
				pose,
				HotelStrollRules.smooth(t / HotelLifeRules.BLEND)
			)
		end
		stay.pose = pose
		if guest ~= stay.frame then
			stay.frame = guest
			stay.cat:PivotTo(guest) -- the bubble and the check-out prompt ride on the hidden guest
		end
		write(stay.rig, guest * stay.align, pose, stay.scale)
		stayZzz(stay, t, dt, zOn)
	end
end

local function step()
	local clock = os.clock()
	stepStrolls(clock)
	stepStays(clock)
	if count <= 0 and stayCount <= 0 and stepper then
		stepper:Disconnect()
		stepper = nil
	end
end

local function run()
	if stepper == nil then
		stepper = RunService.RenderStepped:Connect(step)
	end
end

function HotelStroll.near(at: Vector3): boolean
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return false
	end
	return (camera.CFrame.Position - at).Magnitude <= HotelStroll.FAR
end

-- (hotelLife) Is the tunnel spot at `spot` the one outside an end (another tunnel spot close ahead of it)?
local function tunnelEntrance(cat: Model, spot: CFrame): boolean
	local hotel = cat.Parent
	if hotel == nil then
		return false
	end
	for _, d in hotel:GetDescendants() do
		if
			d:IsA("Attachment")
			and string.sub(d.Name, 1, #HotelPlayRules.PLAY_PREFIX) == HotelPlayRules.PLAY_PREFIX
		then
			local other = (d :: Attachment).WorldPosition
			local gap = other - spot.Position
			local ahead = gap:Dot(spot.LookVector)
			local side = (gap - spot.LookVector * ahead).Magnitude
			if ahead > 1 and ahead < HotelLifeRules.AHEAD and side < 0.5 then
				return true
			end
		end
	end
	return false
end

startStay = function(
	cat: Model,
	copy: Model,
	rig: Rig,
	scale: number,
	align: CFrame,
	spot: CFrame,
	kind: string?,
	fromPose: HotelStrollRules.Pose?
)
	local old = stays[cat]
	if old then
		endStay(old)
	end
	local activity = HotelLifeRules.activity(kind)
	local tunnel: { HotelLifeRules.Step }? = nil
	local total = 0
	if activity == "tunnel" then
		local steps, length = HotelLifeRules.tunnelPlan(
			HotelLifeRules.tunnelStops(tunnelEntrance(cat, spot)),
			HotelLifeRules.WALK_SPEED * scale
		)
		tunnel, total = steps, length
	end
	local stay: Stay
	stay = {
		cat = cat,
		copy = copy,
		rig = rig,
		scale = scale,
		align = align,
		spot = spot,
		activity = activity,
		seed = math.random(),
		start = os.clock(),
		fromPose = fromPose,
		pose = fromPose or HotelStrollRules.stand(),
		frame = spot,
		tunnel = tunnel,
		tunnelTotal = total,
		z = nil :: BillboardGui?,
		zLabels = nil :: { TextLabel }?,
		zSeen = nil :: number?,
		gone = cat.Destroying:Once(function()
			rememberSeen(cat, stay.frame)
			endStay(stay)
		end),
	}
	stays[cat] = stay
	stayCount += 1
	run()
end

-- The standing copy of `cat` set where the guest is, measured for its rig; nil when it cannot be made.
local function made(cat: Model): (Model?, Rig?, CFrame, boolean)
	local copy, sits = copyOf(cat)
	if copy == nil then
		return nil, nil, CFrame.identity, sits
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
		return nil, nil, align, sits
	end
	return copy, rig, align, sits
end

function HotelStroll.play(
	cat: Model,
	from: CFrame,
	to: CFrame,
	seconds: number,
	fromKind: string?,
	way: { HotelPathRules.Point }?,
	toKind: string?
): boolean
	local guest: Model = cat -- kept unrefined for the stroll's record
	local life = lifeOn()
	local old = strolls[cat]
	local fromPose: HotelStrollRules.Pose? = nil
	if old then
		if life then
			-- (hotelLife) a move while one is under way: from where the copy is now
			fromPose = old.pose
			from = old.frame or from
		end
		finish(old)
	end
	-- (hotelLife) a guest doing its activity: the walk starts from the copy as it is
	local kept = stays[cat]
	local copy: Model? = nil
	local rig: Rig? = nil
	local align = CFrame.identity
	local sits = true
	if kept then
		if life then
			-- a stay just made by finishing the old move above keeps that move's frame and pose
			fromPose = if old then fromPose else kept.pose
			from = if old then from else kept.frame
			copy, rig, align = kept.copy, kept.rig, kept.align
			sits = cat:GetAttribute(HotelRules.PET_GUEST_ATTRIBUTE) == nil
			endStay(kept, true)
		else
			endStay(kept)
		end
	end
	if
		not (LiveFlags.isOn(HotelStroll.FLAG) or life)
		or Effects.reducedMotion()
		or count + (if life then stayCount else 0) >= (if life
			then HotelStroll.MAX_LIFE
			else HotelStroll.MAX)
		or cat.Parent == nil
		or not HotelStroll.near(to.Position)
	then
		if copy then
			copy:Destroy()
			show(cat)
			forget()
		end
		return false
	end
	if copy == nil or rig == nil then
		cat:PivotTo(from)
		local newCopy, newRig, newAlign, newSits = made(cat)
		if newCopy == nil or newRig == nil then
			return false
		end
		copy, rig, align, sits = newCopy, newRig, newAlign, newSits
	end
	local theCopy = copy :: Model
	local theRig = rig :: Rig
	if way and life then
		-- (hotelLife) the way starts where the copy is
		way[1] = { x = from.Position.X, z = from.Position.Z }
	end
	local scale = math.max(cat:GetScale(), 0.05)
	local flatMove =
		Vector3.new(to.Position.X - from.Position.X, 0, to.Position.Z - from.Position.Z)
	local travel = if flatMove.Magnitude > HotelStroll.TURN_FLAT
		then CFrame.lookAt(Vector3.zero, flatMove.Unit)
		else from.Rotation
	local wayLength = if way then HotelPathRules.length(way) else flatMove.Magnitude
	local rises: boolean? = nil
	local settles: boolean? = nil
	if life then
		-- (hotelLife) it gets up only from a sitting activity and sits down only for one
		rises = sits and (if fromPose then HotelLifeRules.sits(fromKind) else true)
		settles = sits and HotelLifeRules.sits(toKind)
	end
	local stretch = HotelStrollRules.stretches(fromKind, math.random())
	local path = HotelStroll.tripFor(
		guest,
		from,
		to,
		if rises == nil then sits else rises,
		if settles == nil then sits else settles,
		stretch,
		seconds
	)
	local plan = HotelStrollRules.plan(
		wayLength / scale,
		(to.Position.Y - from.Position.Y) / scale,
		sits,
		stretch,
		seconds + HotelStrollRules.MIN_DWELL,
		rises,
		settles
	)
	local stroll: Stroll
	stroll = {
		cat = guest,
		copy = theCopy,
		rig = theRig,
		plan = plan,
		scale = scale,
		align = align,
		from = from,
		to = to,
		travel = travel,
		way = way,
		wayLength = wayLength,
		path = path,
		start = os.clock(),
		gone = cat.Destroying:Once(function()
			if life then
				rememberSeen(cat, stroll.frame or from)
			end
			finish(stroll)
		end),
		toKind = toKind,
		fromPose = fromPose,
		pose = fromPose,
		frame = nil :: CFrame?,
	}
	strolls[guest] = stroll
	count += 1
	local firstPose: HotelStrollRules.Pose? = nil
	if path then
		local _, pose = HotelStroll.pathAt(path, 0)
		firstPose = pose
	end
	write(theRig, from * align, fromPose or firstPose or HotelStrollRules.at(plan, 0).pose, scale)
	theCopy.Parent = folder()
	cat:PivotTo(from)
	hide(cat)
	run()
	return true
end

-- (hotelLife) The guest starts doing its spot's activity where it stands (first seen, or drawn again in place).
function HotelStroll.stay(cat: Model, kind: string?): boolean
	if
		not lifeOn()
		or Effects.reducedMotion()
		or strolls[cat] ~= nil
		or stays[cat] ~= nil
		or count + stayCount >= HotelStroll.MAX_LIFE
		or cat.Parent == nil
		or not HotelStroll.near(cat:GetPivot().Position)
	then
		return false
	end
	local copy, rig, align = made(cat)
	if copy == nil or rig == nil then
		return false
	end
	local spot = cat:GetPivot()
	local scale = math.max(cat:GetScale(), 0.05)
	-- no ease in: it is already doing it
	local first = HotelLifeRules.pose(HotelLifeRules.activity(kind), 0, 0)
	write(rig, spot * align, first, scale)
	copy.Parent = folder()
	hide(cat)
	startStay(cat, copy, rig, scale, align, spot, kind, nil)
	return true
end

-- (hotelLife) Where `room`'s guest was shown last, when its model went within REDRAW_WINDOW seconds.
function HotelStroll.seen(room: number): CFrame?
	local seen = lastSeen[room]
	if seen == nil then
		return nil
	end
	lastSeen[room] = nil
	if os.clock() - seen.at > HotelLifeRules.REDRAW_WINDOW then
		return nil
	end
	return seen.frame
end

-- Every stroll and stay ends at once (a switch went off): the guests show on their spots.
function HotelStroll.stopAll()
	for _, stroll in strolls do
		strolls[stroll.cat] = nil
		count -= 1
		stroll.gone:Disconnect()
		stroll.copy:Destroy()
		if stroll.cat.Parent then
			stroll.cat:PivotTo(stroll.to)
			show(stroll.cat)
		end
	end
	for _, stay in stays do
		endStay(stay)
	end
	forget()
end

-- (hotelLife off) only the stays end; strolls finish as before.
function HotelStroll.stopStays()
	for _, stay in stays do
		endStay(stay)
	end
end

return HotelStroll
