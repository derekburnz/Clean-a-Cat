--!strict
-- StationTitleController: hangs the short name (UI/StationTitle) over every station prop standing on Bubble Square
-- while stationLayout is on, and takes them away when it goes off (issue 2567). Looks once a second, like the walk-up
-- rings; client only, fires nothing. With signClear (issue 3894) each name is its window's, and ten times a second a
-- name that stands over a HUD piece or the top bar is hidden until it is clear. With teleportSpa (issue 4005) every
-- name is hidden from the moment a window opens until the last one closes. With freePetSign (issue 4054) the free
-- pet sign's name is the loud "FREE PET!" while it still holds a gift for this player (FreePetSignRules.loud).
-- With titleStay (issue 4171) no name hides for a HUD piece or the top bar any more: the HUD draws over it by itself.
-- With freePetWait (issue 4180) the free pet stand's words follow what it still holds (FreePetSignRules.name).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FreePetSignRules = require(Shared:WaitForChild("FreePetSignRules"))
local GroupStandRules = require(Shared:WaitForChild("GroupStandRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local StationTitleViewRules = require(Shared:WaitForChild("StationTitleViewRules"))
local TownMapRules = require(Shared:WaitForChild("TownMapRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local StationTitle = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("StationTitle"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local StationTitleController = {}

local LOOK_SECONDS = 1
local CLEAR_SECONDS = 0.1
local EVENT_FLAG = "christmasEvent" -- Winter Bells runs (BoothSignController)

local named: { Model } = {} -- the stands whose name steps away at times (signClear, teleportSpa)
local cleared = false -- the names stepped away from HUD pieces at the last look (signClear on, titleStay off)
local covered = false -- (teleportSpa) the names are hidden behind an open window now

-- This player's free pet stand, from their Player attributes; nil before the player is known.
local function standView(): GroupStandRules.View?
	local player = Players.LocalPlayer
	if player == nil then
		return nil
	end
	return GroupStandRules.read(function(name: string): unknown
		return player:GetAttribute(name)
	end)
end

-- Whether the free pet stand still holds a gift for this player.
local function giftLeft(): boolean
	local stand = standView()
	return stand ~= nil and GroupStandRules.left(stand)
end

local function look()
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	if stations == nil then
		return
	end
	local on = LiveFlags.isOn(TownPropRules.LAYOUT_FLAG)
	local clear = LiveFlags.isOn(StationTitleViewRules.CLEAR_FLAG)
	local winter = LiveFlags.isOn(EVENT_FLAG)
	local sign = LiveFlags.isOn(FreePetSignRules.FLAG)
	local wait = LiveFlags.isOn(FreePetSignRules.WAIT_FLAG)
	-- (titleStay, issue 4171) the names keep their window's words but no longer hide for a HUD piece
	local away = StationTitleViewRules.stepsAway(
		on and clear,
		LiveFlags.isOn(StationTitleViewRules.STAY_FLAG)
	)
	local kept = away or covered or LiveFlags.isOn(TownMapRules.TELEPORT_FLAG)
	local found: { Model } = {}
	local prefix = TownPropRules.NAME_PREFIX
	for _, child in stations:GetChildren() do
		if not child:IsA("Model") or string.sub(child.Name, 1, #prefix) ~= prefix then
			continue
		end
		local station = string.sub(child.Name, #prefix + 1)
		local model = child :: Model
		local text = if on then StationTitleViewRules.text(station, clear, winter) else nil
		local asset = model:GetAttribute(TownPropRules.ASSET_ATTRIBUTE)
		local loud = text ~= nil and sign and FreePetSignRules.loud(station, asset, giftLeft())
		local shown = if loud then FreePetSignRules.headline(LiveFlags.isOn) else text
		-- (freePetWait) once the pet is taken the words say what is left: the crate's wait, the crate, or nothing
		local stand = if wait and text ~= nil then standView() else nil
		if stand then
			local words, big = FreePetSignRules.name(station, asset, stand, sign)
			if words then
				shown, loud = words, big
			end
		end
		StationTitle.set(model, shown, loud)
		if on and kept then
			table.insert(found, model)
			if covered then
				StationTitle.hide(model) -- (teleportSpa) one hung while a window is open
			end
		end
		if cleared and not away and not covered then
			StationTitle.keepClear(model, nil) -- the names stopped stepping away: every one shows again
		end
	end
	named, cleared = found, away
end

local function keepClear()
	if #named == 0 or covered then
		return
	end
	local blocks = if cleared then StationTitle.hudBoxes() else nil
	for _, model in named do
		if model.Parent then
			StationTitle.keepClear(model, blocks)
		end
	end
end

-- (teleportSpa, issue 4005) The names go the moment a window opens and come back when the last one closes.
local function cover(open: boolean)
	local hide = open and LiveFlags.isOn(TownMapRules.TELEPORT_FLAG)
	if hide == covered then
		return
	end
	covered = hide
	for _, model in named do
		if model.Parent and hide then
			StationTitle.hide(model)
		elseif model.Parent then
			StationTitle.keepClear(model, nil) -- back on show, then the look below hides one over a HUD piece
		end
	end
	keepClear()
end

function StationTitleController.Init(_controllers: { [string]: any }) end

function StationTitleController.Start()
	UI.onWindowsChanged(cover)
	task.spawn(function()
		while true do
			local ok, problem = pcall(function()
				look()
				return nil :: any
			end)
			if not ok then
				warn(`[StationTitle] {problem}`)
			end
			local untilLook = os.clock() + LOOK_SECONDS
			repeat
				task.wait(if cleared then CLEAR_SECONDS else LOOK_SECONDS)
				keepClear()
			until os.clock() >= untilLook
		end
	end)
end

return StationTitleController
