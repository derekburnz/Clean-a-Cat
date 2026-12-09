--!strict
-- WalkUpController: the stations whose window opens when the player walks onto their ring (WalkUpRules, issue 2335;
-- the walk-up rule of docs/design/clean-a-cat/features/cat-cafe-stations.md section 2, from Cat Cafe). One line in
-- STATIONS per station; today the Codes stand (switch codesWalkUp with codeStall), on the street (StreetDressController's
-- copy) and in town (TownMapService's TownCodes): walking onto its ring opens the Shop on Featured with the Codes tab
-- glowing, so the store is seen first. Walking off closes a window the ring opened. Once a visit, only while calm (no
-- window, recap or dim step up, no wash, no cat carried, the first session's tutorial over); a window closed by hand
-- stays shut until the player walks away and back, and a player who spawns inside a ring is not served until they step
-- out and in. While a station's walk-up is on, its hand prompt is off (the ring is the way in). Derek's own exception to
-- "no menu opens by itself" (2026-12-08). Measures on this client only and fires nothing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OutdoorWalkRules = require(Shared:WaitForChild("OutdoorWalkRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local StoreTabRules = require(Shared:WaitForChild("StoreTabRules"))
local StreetDressRules = require(Shared:WaitForChild("StreetDressRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
local WalkUpRules = require(Shared:WaitForChild("WalkUpRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local WalkUpController = {}

local PROMPT_EVERY = 20 -- looks between passes that switch the stations' hand prompts (2 s at LOOK_SECONDS)

type Station = {
	name: string,
	on: () -> boolean, -- its walk-up switch and the stand's own
	models: () -> { Model }, -- every copy standing now
	ring: string, -- the name ending of the ring's part in the model (its middle); else the model's pivot
	prompt: string?, -- the stand's hand prompt, off while the walk-up is on
	window: string,
	open: () -> (),
}

local function stationModel(name: string): Model?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild("Town") else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local found = if stations
		then stations:FindFirstChild(TownPropRules.NAME_PREFIX .. name)
		else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local STATIONS: { Station } = {
	{
		-- (codesWalkUp, issue 2335) Derek: "have it open into the store so that people have to see the store first ...
		-- but should be able to see the Codes tab on the left side"
		name = "Codes",
		on = function()
			return LiveFlags.isOn("codesWalkUp") and StreetDressRules.stallOn(LiveFlags.isOn)
		end,
		models = function()
			local out: { Model } = {}
			local street = Workspace:FindFirstChild(StreetDressRules.FOLDER)
			local stall = if street then street:FindFirstChild("Stall") else nil
			if stall and stall:IsA("Model") then
				table.insert(out, stall :: Model)
			end
			local town = stationModel("Codes")
			if town then
				table.insert(out, town)
			end
			return out
		end,
		ring = "_CodesCircle", -- Model-Agent's codes_stand.py
		prompt = "CodesPrompt", -- StreetDressController's
		window = "Shop",
		open = function()
			UI.open("Shop")
			UI.showShopTab(StoreTabRules.FIRST)
			if LiveFlags.isOn(StoreTabRules.CODES_FLAG) then
				UI.nudgeShopTab("Codes")
			end
		end,
	},
}

local states: { [string]: WalkUpRules.State } = {}
local opened: { [string]: boolean } = {} -- the ring opened this station's window on this visit
local looks = 0

local function ringAt(model: Model, ending: string): Vector3
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and string.sub(item.Name, -#ending) == ending then
			return (item :: BasePart).Position
		end
	end
	return model:GetPivot().Position
end

-- The flat distance to the nearest copy's ring and that ring's radius (nil with none standing).
local function nearest(station: Station, root: Vector3): (number?, number)
	local best: number? = nil
	local bestRadius = WalkUpRules.radiusOf(nil)
	for _, model in station.models() do
		local at = ringAt(model, station.ring)
		local distance = Vector3.new(at.X - root.X, 0, at.Z - root.Z).Magnitude
		local radius = WalkUpRules.radiusOf(model:GetAttribute("RingRadius"))
		if best == nil or distance - radius < (best :: number) - bestRadius then
			best, bestRadius = distance, radius
		end
	end
	return best, bestRadius
end

local function calm(): boolean
	local player = Players.LocalPlayer
	return player:GetAttribute(OutdoorWalkRules.ATTRIBUTE) == true
		and player:GetAttribute(CarryRules.ATTRIBUTE) == nil
		and not UI.busy()
		and not UI.washing()
end

local function prompts(station: Station, on: boolean)
	local name = station.prompt
	if name == nil then
		return
	end
	for _, model in station.models() do
		local prompt = model:FindFirstChild(name, true)
		if prompt and prompt:IsA("ProximityPrompt") then
			(prompt :: ProximityPrompt).Enabled = not on
		end
	end
end

local function look()
	looks += 1
	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local free: boolean? = nil -- read once a look, only when a station needs it
	for _, station in STATIONS do
		local on = station.on()
		if looks % PROMPT_EVERY == 0 then
			prompts(station, on)
		end
		local distance: number?, radius = nil, WalkUpRules.radiusOf(nil)
		if on and root and root:IsA("BasePart") then
			distance, radius = nearest(station, (root :: BasePart).Position)
		end
		if free == nil and distance ~= nil then
			free = calm()
		end
		local state = states[station.name] or WalkUpRules.ARRIVED
		local nextState, action = WalkUpRules.step(state, distance, radius, free == true)
		states[station.name] = nextState
		if action == "open" then
			opened[station.name] = true
			station.open()
		elseif action == "close" then
			if opened[station.name] and UI.isOpen(station.window) then
				UI.close(station.window)
			end
			opened[station.name] = nil
		end
	end
end

function WalkUpController.Init(_controllers: { [string]: any }) end

function WalkUpController.Start()
	task.spawn(function()
		while true do
			task.wait(WalkUpRules.LOOK_SECONDS)
			look()
		end
	end)
end

return WalkUpController
