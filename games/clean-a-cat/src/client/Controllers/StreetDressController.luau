--!strict
-- StreetDressController: places the street's dressing on this client (StreetDressRules: switches streetArch, closedSpa
-- and codeStall, issues 1768 and 1769). Every copy lives in one Workspace folder of this client's, checked each
-- CHECK_SECONDS against what should stand: an arch at each street end, a closed spa over each plot nobody has (gone
-- the moment a player takes it) and the code stall, whose hand prompt opens the store on its Codes tab. Nothing opens
-- by itself and nothing goes over the network. A piece whose model or spot is missing is left out.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local StreetDressRules = require(Shared:WaitForChild("StreetDressRules"))
local WaitingSignRules = require(Shared:WaitForChild("WaitingSignRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local StreetDressController = {}

local CHECK_SECONDS = 3

local function asset(name: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(name) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function street(): Instance?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	return if plots then plots:FindFirstChild("Street") else nil
end

local function streetSpot(name: string): CFrame?
	local found = street()
	local spot = if found then found:FindFirstChild(name, true) else nil
	return if spot and spot:IsA("Attachment") then (spot :: Attachment).WorldCFrame else nil
end

local function freeSlots(): { number }
	local taken: { number } = {}
	for _, player in Players:GetPlayers() do
		local slot = SpaLayout.slotOf(player)
		if slot then
			table.insert(taken, slot)
		end
	end
	return WaitingSignRules.free(taken, SpaLayout.PLOT_COUNT)
end

-- The model and frame copy `name` stands with now, or nil when it cannot be placed.
local function plan(name: string): (string?, CFrame?)
	local arch = string.match(name, "^Arch_(.+)$")
	if arch then
		return StreetDressRules.ARCH_ASSET, streetSpot(arch)
	end
	local slot = tonumber(string.match(name, "^Closed_(%d+)$"))
	if slot then
		local closed = StreetDressRules.closedAsset(
			ReplicatedStorage:GetAttribute(SpaLayout.BIG_ATTRIBUTE) == true,
			ReplicatedStorage:GetAttribute(SpaLayout.INSIDE_ATTRIBUTE) == true
		)
		return closed, CFrame.new(SpaLayout.slotPivot(slot))
	end
	if name == "Stall" then
		return StreetDressRules.STALL_ASSET, streetSpot(StreetDressRules.STALL_SPOT)
	end
	return nil, nil
end

local function addStallPrompt(stall: Model)
	local anchor = stall:FindFirstChild(StreetDressRules.STALL_PROMPT, true)
	if not (anchor and anchor:IsA("Attachment")) then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CodesPrompt"
	prompt.ActionText = "Codes"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = StreetDressRules.STALL_REACH
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function()
		if StreetDressRules.stallOn(LiveFlags.isOn) then
			UI.open("Shop")
			UI.showShopTab("Codes")
		end
	end)
end

local function refresh()
	local placed = ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) == true
	local want: { [string]: boolean } = {}
	if placed then
		for _, name in StreetDressRules.wanted(LiveFlags.isOn, freeSlots()) do
			want[name] = true
		end
	end
	local holder = Workspace:FindFirstChild(StreetDressRules.FOLDER)
	if holder == nil then
		if next(want) == nil then
			return
		end
		local made = Instance.new("Folder")
		made.Name = StreetDressRules.FOLDER
		made.Parent = Workspace
		holder = made
	end
	local folder = holder :: Instance
	for _, child in folder:GetChildren() do
		if not want[child.Name] then
			child:Destroy()
		end
	end
	for name in want do
		local assetName, frame = plan(name)
		local source = if assetName then asset(assetName) else nil
		local current = folder:FindFirstChild(name)
		if source == nil or frame == nil then
			if current then
				current:Destroy()
			end
			continue
		end
		if current and current:GetAttribute("Asset") ~= assetName then
			current:Destroy() -- the plots changed (bigSpa, spaInside)
			current = nil
		end
		if current == nil then
			local made = (source :: Model):Clone() :: Model
			made.Name = name
			made:SetAttribute("Asset", assetName)
			for _, item in made:GetDescendants() do
				if item:IsA("BasePart") then
					(item :: BasePart).Anchored = true
				end
			end
			made:PivotTo(frame :: CFrame)
			made.Parent = folder
			if name == "Stall" then
				addStallPrompt(made)
			end
		elseif current:IsA("Model") and (current :: Model):GetPivot() ~= frame then
			(current :: Model):PivotTo(frame :: CFrame) -- the street changed (wideStreet)
		end
	end
end

function StreetDressController.Init(_controllers: { [string]: any }) end

function StreetDressController.Start()
	task.spawn(function()
		while true do
			refresh()
			task.wait(CHECK_SECONDS)
		end
	end)
end

return StreetDressController
