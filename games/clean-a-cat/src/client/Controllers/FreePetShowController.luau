--!strict
-- FreePetShowController: the free pet stand's show on this device (switch freePetStand, issue 3600; the timing and
-- the rules are FreePetShowRules). While the town's TownGift model is CleanACat_Prop_FreePetStand and the camera is
-- within FreePetShowRules.NEAR studs, the group gift crate's pets take turns popping out of the stand's crate, its lid
-- bumps as each pops and its star turns. The popping pet is this client's own copy of CleanACat_Pet_<kind> (star 1,
-- anchored, no collision, touch or query), in Workspace.CurrentCamera so nobody else sees it or bumps it; the lid and
-- the star only move on this device. Far away, with the switch off or with the stand gone, the copy goes and the lid
-- and star go back as built. Reduced Motion: one pet stands still over the rim. Listening only: it fires no remote.
--   FreePetShowController.showing()   (freePetSign, issue 4054) the pet whose turn it is now, nil while no show runs:
--                                     the sign's board shows that pet's picture, rarity and chance
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local FreePetShowRules = require(Shared:WaitForChild("FreePetShowRules"))
local GroupStandRules = require(Shared:WaitForChild("GroupStandRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))

local FreePetShowController = {}

type Piece = { model: Model, base: CFrame } -- a moving piece of the stand and its frame in the stand's, as built
type Pet = { model: Model, parts: { BasePart }, kind: string, fade: number }

local stand: Model? = nil -- the stand the show runs on
local lid: Piece? = nil
local star: Piece? = nil
local seat: Attachment? = nil -- the stand's ShowSeat
local pet: Pet? = nil
local list: { string } = {} -- the gift crate's pets, in the card's order
local running = false
local still = false -- Reduced Motion when last looked
local started = 0 -- os.clock() the show started
local nextCheck = 0
local nextStep = 0

local function townStand(): Model?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local found = if stations
		then stations:FindFirstChild(TownPropRules.NAME_PREFIX .. GroupStandRules.STATION)
		else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

-- The stand's child Model whose name ends with `ending`, with its frame in the stand's.
local function piece(model: Model, ending: string): Piece?
	local pivot = model:GetPivot()
	for _, child in model:GetChildren() do
		if child:IsA("Model") and string.sub(child.Name, -#ending) == ending then
			return {
				model = child :: Model,
				base = pivot:ToObjectSpace((child :: Model):GetPivot()),
			}
		end
	end
	return nil
end

local function dropPet()
	if pet then
		pet.model:Destroy()
		pet = nil
	end
end

-- Puts the lid and the star back as built and drops the copy.
local function stop()
	local model = stand
	if model and model.Parent then
		local pivot = model:GetPivot()
		for _, moving in { lid, star } do
			if moving and moving.model.Parent then
				moving.model:PivotTo(pivot * moving.base)
			end
		end
	end
	dropPet()
	running = false
end

-- This device's copy of pet `kind`, sized for the show, hidden; nil when its model is missing.
local function makePet(kind: string, scale: number): Pet?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(`CleanACat_Pet_{kind}`) else nil
	if not (asset and asset:IsA("Model")) then
		return nil
	end
	local copy = (asset :: Model):Clone() :: Model
	local parts: { BasePart } = {}
	for _, item in copy:GetDescendants() do
		local level = item:GetAttribute("StarLevel")
		if
			(item:IsA("Model") and type(level) == "number" and level > 1)
			or item:IsA("Script")
			or item:IsA("LocalScript")
		then
			item:Destroy()
		end
	end
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.LocalTransparencyModifier = 1
			table.insert(parts, part)
		end
	end
	local own = FreePetShowRules.positive(copy:GetAttribute("PetScale"), 0.7)
	copy:ScaleTo(own * scale)
	copy.Name = FreePetShowRules.SHOW_NAME
	copy.Parent = Workspace.CurrentCamera
	return { model = copy, parts = parts, kind = kind, fade = 1 }
end

local function kinds(): { string }
	local out: { string } = {}
	for _, entry in CrateRules.odds(FreePetShowRules.CRATE) do
		table.insert(out, entry.pet)
	end
	return out
end

-- Looks up the stand, the switch, Reduced Motion and the camera's distance; starts or stops the show.
local function check(now: number)
	local model = townStand()
	if model ~= stand then
		stop()
		stand = model
		lid = if model then piece(model, FreePetShowRules.LID) else nil
		star = if model then piece(model, FreePetShowRules.STAR) else nil
		local found = if model then model:FindFirstChild(FreePetShowRules.SEAT, true) else nil
		seat = if found and found:IsA("Attachment") then found :: Attachment else nil
	end
	local camera = Workspace.CurrentCamera
	local distance = if model and camera
		then (camera.CFrame.Position - model:GetPivot().Position).Magnitude
		else math.huge
	local runs = FreePetShowRules.runs(
		LiveFlags.isOn(FreePetShowRules.FLAG),
		if model then model:GetAttribute(TownPropRules.ASSET_ATTRIBUTE) else nil,
		distance
	)
	local calm = Comfort.reducedMotion()
	if running and (not runs or calm ~= still) then
		stop()
	end
	if runs and not running then
		list = kinds()
		running = true
		still = calm
		started = now
	end
end

local function step(now: number)
	local model = stand
	if model == nil or model.Parent == nil then
		return
	end
	local index, t = FreePetShowRules.turn(now - started, #list)
	if index == 0 then
		return
	end
	local kind = if still then list[1] else list[index]
	local pose = if still then FreePetShowRules.still() else FreePetShowRules.pose(t)
	local pivot = model:GetPivot()
	if pet and (pet.kind ~= kind or pet.model.Parent == nil) then
		dropPet()
	end
	if pet == nil then
		pet = makePet(
			kind,
			FreePetShowRules.positive(model:GetAttribute(FreePetShowRules.SCALE_ATTRIBUTE), 1)
		)
	end
	local shown = pet
	local floor = seat
	if shown and floor and floor.Parent then
		local rise =
			FreePetShowRules.positive(model:GetAttribute(FreePetShowRules.RISE_ATTRIBUTE), 2)
		local at = CFrame.new(floor.WorldPosition) * pivot.Rotation
		shown.model:PivotTo(
			at * CFrame.new(0, pose.rise * rise + pose.bob, 0) * CFrame.Angles(0, pose.yaw, 0)
		)
		if pose.fade ~= shown.fade then -- a pet is up to 185 parts: only when it changes
			shown.fade = pose.fade
			for _, part in shown.parts do
				part.LocalTransparencyModifier = pose.fade
			end
		end
	end
	local moving = lid
	if moving and moving.model.Parent then
		local degrees =
			FreePetShowRules.positive(model:GetAttribute(FreePetShowRules.LID_ATTRIBUTE), 0)
		moving.model:PivotTo(
			pivot * moving.base * CFrame.Angles(math.rad(degrees * pose.lid), 0, 0)
		)
	end
	local turning = star
	if turning and turning.model.Parent and not still then
		local seconds = turning.model:GetAttribute(FreePetShowRules.SPIN_ATTRIBUTE)
		local angle =
			FreePetShowRules.spin(now - started, if type(seconds) == "number" then seconds else nil)
		turning.model:PivotTo(pivot * turning.base * CFrame.Angles(0, angle, 0))
	end
end

function FreePetShowController.showing(): string?
	if not running then
		return nil
	end
	if still then
		return list[1]
	end
	local index = FreePetShowRules.turn(os.clock() - started, #list)
	return list[index]
end

function FreePetShowController.Init(_controllers: { [string]: any }) end

function FreePetShowController.Start()
	if Players.LocalPlayer == nil then
		return
	end
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now >= nextCheck then
			nextCheck = now + FreePetShowRules.CHECK_SECONDS
			local ok, problem = pcall(function()
				check(now)
				return nil :: any
			end)
			if not ok then
				warn(`[FreePetShow] {problem}`)
				pcall(stop)
			end
		end
		if running and now >= nextStep then
			nextStep = now + FreePetShowRules.FRAME_SECONDS
			local ok, problem = pcall(function()
				step(now)
				return nil :: any
			end)
			if not ok then
				warn(`[FreePetShow] {problem}`)
				pcall(stop)
				nextCheck = now + 5 -- try again in a while, not every frame
			end
		end
	end)
end

return FreePetShowController
