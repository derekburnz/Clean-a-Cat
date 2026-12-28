--!strict
-- GlassDoors: the spa front's glass doors slide open for whoever comes near and shut behind them (switch glassDoors,
-- issue 2776; Derek 2026-12-10: "glass doors that open and close smoothly with good animations at the front of
-- spa"). Model-Agent's CleanACat_Prop_GlassDoors (issue 2775, glass_doors.py) is built in the plot's own frame, so a
-- copy stands at the pivot of every plot a player has; a plot nobody has keeps its closed shutter (closedSpa). Its
-- two leaves are child Models with the attribute SlideX: how far each slides, along the model's X, to stand open
-- behind its side panel and in the wall.
--
-- Client only and cosmetic: every copy is this client's own, no part collides, takes a tap or stops the camera, so
-- the doors never shut anybody in or out. They only watch: players' characters, the customers the server draws
-- (WalkRules.TAG), a customer walking off (Spa/FlatFigures' folder) and pets (PetController's folder). With Reduced
-- Motion on the doors stand open and never move.
--
--   GlassDoors.near(offset, open) -> boolean       pure: is a walker at `offset` from the doorway's middle (in the
--                                                  plot's frame) in the doors' zone; a wider zone once they are open
--   GlassDoors.want(anyNear, sinceNear) -> boolean pure: open while someone is near and HOLD seconds after
--   GlassDoors.step(t, open, dt) -> number         pure: the slide's time (0 shut to 1 open) a frame on
--   GlassDoors.ease(t) -> number                   pure: how far open the leaves are at t, eased at both ends
--   GlassDoors.start(isOn)                          binds once
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GlassDoors = {}

GlassDoors.FLAG = "glassDoors"
GlassDoors.ASSET = "CleanACat_Prop_GlassDoors"
GlassDoors.SLIDE_ATTRIBUTE = "SlideX" -- on each leaf Model, studs along the model's X
GlassDoors.FOLDER = "CleanACat_Fx_GlassDoors" -- in Workspace, on this client only
-- the doorway's middle on the floor, in the plot's frame (plot.py ENTRANCE and ROOM_Y, the same on all three plots)
GlassDoors.DOORWAY = Vector3.new(-5, 0.5, -16.5)
GlassDoors.OPEN_SIDE = 4.5 -- studs to either side of the doorway's middle: a little past the jambs
GlassDoors.OPEN_DEPTH = 8 -- studs in front of or behind the doors: a running player is half a second away
GlassDoors.STAY_SIDE = 5.5 -- the wider zone that keeps open doors open, so a walker on the edge never flutters them
GlassDoors.STAY_DEPTH = 9.5
-- (switch carryStay, issue 4701) on the local player, set by their own game (CarryStayController) while a wall keeps them
-- in with a cat in their arms: the doors do not open for them, so what stops them can be seen
GlassDoors.SHUT_ATTRIBUTE = "GlassDoorsShut"
GlassDoors.HEIGHT = 12 -- studs above or below the floor that still count (not the roof deck's sun bathers)
GlassDoors.HOLD = 0.6 -- seconds the doors wait after the last walker left
GlassDoors.OPEN_SECONDS = 0.55
GlassDoors.CLOSE_SECONDS = 0.95 -- shutting is the calmer move
GlassDoors.SENSE_SECONDS = 0.1 -- between looks for walkers
GlassDoors.CHECK_SECONDS = 2 -- between looks at which plots have a player
GlassDoors.WALKER_TAGS = table.freeze({ "CleanACatCustomer" }) :: { string } -- WalkRules.TAG
GlassDoors.WALKER_FOLDERS = table.freeze({ "CleanACat_Fx_Leaving", "CleanACat_Pets" }) :: { string }

function GlassDoors.near(offset: Vector3, open: boolean): boolean
	local side = if open then GlassDoors.STAY_SIDE else GlassDoors.OPEN_SIDE
	local depth = if open then GlassDoors.STAY_DEPTH else GlassDoors.OPEN_DEPTH
	return math.abs(offset.X) <= side
		and math.abs(offset.Z) <= depth
		and math.abs(offset.Y) <= GlassDoors.HEIGHT
end

function GlassDoors.want(anyNear: boolean, sinceNear: number): boolean
	return anyNear or sinceNear < GlassDoors.HOLD
end

function GlassDoors.step(t: number, open: boolean, dt: number): number
	if open then
		return math.min(1, t + dt / GlassDoors.OPEN_SECONDS)
	end
	return math.max(0, t - dt / GlassDoors.CLOSE_SECONDS)
end

-- Smootherstep: no speed and no push at either end, so the leaves start and settle softly, and a turn around midway
-- carries on from where they are.
function GlassDoors.ease(t: number): number
	local x = math.clamp(t, 0, 1)
	return x * x * x * (x * (x * 6 - 15) + 10)
end

type Leaf = { model: Model, home: CFrame, slide: number }
type Door = {
	model: Model,
	frame: CFrame,
	leaves: { Leaf },
	t: number, -- the slide's time, 0 shut to 1 open
	shown: number, -- the eased amount the leaves stand at now, -1 before the first write
	open: boolean,
	sinceNear: number,
}

local bound = false

local function asset(): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(GlassDoors.ASSET) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function spot(model: Model): Vector3?
	local part: Instance? = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if part and part:IsA("BasePart") and (part :: BasePart).Transparency < 1 then
		return (part :: BasePart).Position
	end
	return nil -- a customer hidden while it waits to set off
end

-- Where every walker is now.
local function walkers(): { Vector3 }
	local out: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute(GlassDoors.SHUT_ATTRIBUTE) == true then
			continue -- (carryStay) kept in with a cat in their arms: the doors stay shut for them
		end
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			table.insert(out, (root :: BasePart).Position)
		end
	end
	for _, tag in GlassDoors.WALKER_TAGS do
		for _, item in CollectionService:GetTagged(tag) do
			if item:IsA("Model") and item:IsDescendantOf(Workspace) then
				local at = spot(item :: Model)
				if at then
					table.insert(out, at)
				end
			end
		end
	end
	for _, name in GlassDoors.WALKER_FOLDERS do
		local folder = Workspace:FindFirstChild(name)
		for _, item in if folder then folder:GetChildren() else {} do
			if item:IsA("Model") then
				local at = spot(item :: Model)
				if at then
					table.insert(out, at)
				end
			end
		end
	end
	return out
end

local function place(door: Door, frame: CFrame)
	door.frame = frame
	door.model:PivotTo(frame)
	for _, leaf in door.leaves do
		leaf.model:PivotTo(frame * leaf.home)
	end
	door.shown = -1
end

local function build(source: Model, name: string, frame: CFrame, parent: Instance): Door
	local model = source:Clone() :: Model
	model.Name = name
	local pivot = model:GetPivot()
	local leaves: { Leaf } = {}
	for _, child in model:GetChildren() do
		local slide = child:GetAttribute(GlassDoors.SLIDE_ATTRIBUTE)
		if child:IsA("Model") and type(slide) == "number" then
			table.insert(leaves, {
				model = child :: Model,
				home = pivot:ToObjectSpace((child :: Model):GetPivot()),
				slide = slide,
			})
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	local door: Door = {
		model = model,
		frame = frame,
		leaves = leaves,
		t = 0,
		shown = -1,
		open = false,
		sinceNear = math.huge,
	}
	place(door, frame)
	model.Parent = parent
	return door
end

local function draw(door: Door, amount: number)
	if amount == door.shown then
		return
	end
	door.shown = amount
	for _, leaf in door.leaves do
		leaf.model:PivotTo(door.frame * leaf.home * CFrame.new(leaf.slide * amount, 0, 0))
	end
end

function GlassDoors.start(isOn: () -> boolean)
	if bound then
		return
	end
	bound = true
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local SpaLayout = require(Shared:WaitForChild("SpaLayout")) :: any
	local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort")) :: any
	local doors: { [number]: Door } = {}
	local folder: Folder? = nil

	local function clear()
		table.clear(doors)
		if folder then
			folder:Destroy()
			folder = nil
		end
	end

	-- A copy for every plot a player has, none for any other.
	local function refresh()
		local source = if isOn()
				and ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) == true
			then asset()
			else nil
		if source == nil then
			clear()
			return
		end
		local taken: { [number]: boolean } = {}
		for _, player in Players:GetPlayers() do
			local slot = SpaLayout.slotOf(player)
			if type(slot) == "number" then
				taken[slot] = true
			end
		end
		for slot, door in doors do
			if not taken[slot] or door.model.Parent == nil then
				door.model:Destroy()
				doors[slot] = nil
			end
		end
		for slot in taken do
			local frame = SpaLayout.slotFrame(slot) :: CFrame
			local door = doors[slot]
			if door == nil then
				local holder = folder
				if holder == nil or holder.Parent == nil then
					local made = Instance.new("Folder")
					made.Name = GlassDoors.FOLDER
					made.Parent = Workspace
					folder = made
					holder = made
				end
				doors[slot] = build(source :: Model, `Doors_{slot}`, frame, holder :: Folder)
			elseif door.frame ~= frame then
				place(door, frame) -- the street changed (wideStreet, townRing)
			end
		end
	end

	local sinceCheck, sinceSense = math.huge, math.huge
	RunService.Heartbeat:Connect(function(dt: number)
		sinceCheck += dt
		if sinceCheck >= GlassDoors.CHECK_SECONDS then
			sinceCheck = 0
			refresh()
		end
		if next(doors) == nil then
			return
		end
		if Comfort.reducedMotion() then
			for _, door in doors do
				door.t, door.open = 1, true
				draw(door, 1)
			end
			return
		end
		sinceSense += dt
		local sense = sinceSense >= GlassDoors.SENSE_SECONDS
		local found: { Vector3 } = if sense then walkers() else {}
		for _, door in doors do
			if sense then
				local doorway = door.frame * CFrame.new(GlassDoors.DOORWAY)
				local anyNear = false
				for _, at in found do
					if GlassDoors.near(doorway:PointToObjectSpace(at), door.open) then
						anyNear = true
						break
					end
				end
				door.sinceNear = if anyNear then 0 else door.sinceNear + sinceSense
				door.open = GlassDoors.want(anyNear, door.sinceNear)
			end
			door.t = GlassDoors.step(door.t, door.open, dt)
			draw(door, GlassDoors.ease(door.t))
		end
		if sense then
			sinceSense = 0
		end
	end)
end

return GlassDoors
