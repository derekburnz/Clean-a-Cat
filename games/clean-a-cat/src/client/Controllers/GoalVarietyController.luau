--!strict
-- GoalVarietyController: this player's own gift for the "Find your gift" goal (switch goalVariety, issue 3365).
-- GoalVarietyService puts the gift's spot in this player's Player attribute GIFT_ATTRIBUTE; only this client draws a
-- gift box there, with the same turn, bob and red ! as the town gifts (Effects/TownGiftFx, and the ! shows by the same
-- rule: outside the player's own spa, or in sight of it). Other players never get a box, so nobody else sees it. The
-- server saves the gift as found when the player walks to it, and clears the attribute; here the box goes with a
-- pickup burst when the player was next to it. Nothing here fires a remote.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GoGoneRules = require(Shared:WaitForChild("GoGoneRules"))
local GoalVarietyRules = require(Shared:WaitForChild("GoalVarietyRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownGiftRules = require(Shared:WaitForChild("TownGiftRules"))

local TownGiftFx = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("TownGiftFx"))

local GoalVarietyController = {}

local TICK = 0.25
local WHITE = Color3.fromHex("FFF8FB")
local PINK = Color3.fromHex("FF6FA8")

local player = Players.LocalPlayer
local gift: Model? = nil
local giftAt: Vector3? = nil
local hooked = false -- (goGone) the gift attribute's change is followed

local function part(model: Model, size: Vector3, at: Vector3, color: Color3, ball: boolean?): Part
	local piece = Instance.new("Part")
	piece.Size = size
	piece.Shape = if ball then Enum.PartType.Ball else Enum.PartType.Block
	piece.Color = color
	piece.Material = Enum.Material.SmoothPlastic
	piece.Anchored = true
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.CFrame = CFrame.new(at)
	piece.Parent = model
	return piece
end

-- The town gift's model when the game has it, else the white box with the pink ribbon and bow.
local function newModel(): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(TownGiftRules.ASSET) else nil
	if asset and asset:IsA("Model") then
		local model = (asset :: Model):Clone() :: Model
		for _, piece in model:GetDescendants() do
			if piece:IsA("BasePart") then
				local solid = piece :: BasePart
				solid.Anchored = true
				solid.CanCollide = false
				solid.CanQuery = false
				solid.CanTouch = false
			elseif piece:IsA("Script") or piece:IsA("LocalScript") then
				piece:Destroy()
			end
		end
		return model
	end
	local model = Instance.new("Model")
	local box = part(model, Vector3.new(2.2, 2, 2.2), Vector3.new(0, 1, 0), WHITE)
	part(model, Vector3.new(2.45, 0.45, 2.45), Vector3.new(0, 2.1, 0), WHITE)
	part(model, Vector3.new(2.5, 2.4, 0.42), Vector3.new(0, 1.2, 0), PINK)
	part(model, Vector3.new(0.42, 2.4, 2.5), Vector3.new(0, 1.2, 0), PINK)
	part(model, Vector3.new(0.75, 0.75, 0.75), Vector3.new(-0.42, 2.62, 0), PINK, true)
	part(model, Vector3.new(0.75, 0.75, 0.75), Vector3.new(0.42, 2.62, 0), PINK, true)
	model.PrimaryPart = box
	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

local function folder(): Folder
	local found = Workspace:FindFirstChild(GoalVarietyRules.GIFT_FOLDER)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = GoalVarietyRules.GIFT_FOLDER
	made.Parent = Workspace
	return made
end

local function feet(): Vector3?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then (root :: BasePart).Position else nil
end

local function clear(found: boolean)
	local model, at = gift, giftAt
	gift, giftAt = nil, nil
	if model then
		model:Destroy()
	end
	if found and at then
		TownGiftFx.burst(at)
	end
end

local function step()
	local raw = player:GetAttribute(GoalVarietyRules.GIFT_ATTRIBUTE)
	local at = if typeof(raw) == "Vector3" and LiveFlags.isOn(GoalVarietyRules.FLAG)
		then raw :: Vector3
		else nil
	if at == nil then
		if gift then
			local here = feet()
			clear(here ~= nil and giftAt ~= nil and GoalVarietyRules.within(here, giftAt, 12))
		end
		return
	end
	if giftAt ~= at then
		clear(false)
		local model = newModel()
		model.Name = "GoalGift"
		model:PivotTo(CFrame.new(at))
		model.Parent = folder()
		gift, giftAt = model, at
		TownGiftFx.attach(model)
		-- (goGone, issue 4144) the box goes in the moment the server says the gift was picked up, not a tick later;
		-- followed from the first gift shown with the switch on
		if not hooked and LiveFlags.isOn(GoGoneRules.FLAG) then
			hooked = true
			player:GetAttributeChangedSignal(GoalVarietyRules.GIFT_ATTRIBUTE):Connect(function()
				if LiveFlags.isOn(GoGoneRules.FLAG) then
					step()
				end
			end)
		end
	end
	local model = gift
	if model then
		local slot = SpaLayout.slotOf(player)
		local spa = if slot then SpaLayout.slotFrame(slot).Position else nil
		TownGiftFx.setMarker(model, TownGiftRules.markerShown(feet(), at, spa))
	end
end

-- Where this player's gift stands, or nil (for the goal's Go).
function GoalVarietyController.giftAt(): Vector3?
	return giftAt
end

function GoalVarietyController.Init(_controllers: { [string]: any }) end

function GoalVarietyController.Start()
	task.spawn(function()
		while true do
			task.wait(TICK)
			step()
		end
	end)
end

return GoalVarietyController
