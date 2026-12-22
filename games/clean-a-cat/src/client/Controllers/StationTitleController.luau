--!strict
-- StationTitleController: hangs the short name (UI/StationTitle) over every station prop standing on Bubble Square
-- while stationLayout is on, and takes them away when it goes off (issue 2567). Looks once a second, like the walk-up
-- rings; client only, fires nothing. With signClear (issue 3894) each name is its window's, and ten times a second a
-- name that stands over a HUD piece or the top bar is hidden until it is clear.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local StationTitleViewRules = require(Shared:WaitForChild("StationTitleViewRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local StationTitle = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("StationTitle"))

local StationTitleController = {}

local LOOK_SECONDS = 1
local CLEAR_SECONDS = 0.1
local EVENT_FLAG = "christmasEvent" -- Winter Bells runs (BoothSignController)

local named: { Model } = {} -- the stands that carry a name now
local cleared = false -- signClear was on at the last look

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
	local found: { Model } = {}
	local prefix = TownPropRules.NAME_PREFIX
	for _, child in stations:GetChildren() do
		if not child:IsA("Model") or string.sub(child.Name, 1, #prefix) ~= prefix then
			continue
		end
		local station = string.sub(child.Name, #prefix + 1)
		local model = child :: Model
		StationTitle.set(
			model,
			if on then StationTitleViewRules.text(station, clear, winter) else nil
		)
		if on and clear then
			table.insert(found, model)
		elseif cleared then
			StationTitle.keepClear(model, nil) -- the switch went off: every name shows again
		end
	end
	named, cleared = found, on and clear
end

local function keepClear()
	if #named == 0 then
		return
	end
	local blocks = StationTitle.hudBoxes()
	for _, model in named do
		if model.Parent then
			StationTitle.keepClear(model, blocks)
		end
	end
end

function StationTitleController.Init(_controllers: { [string]: any }) end

function StationTitleController.Start()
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
