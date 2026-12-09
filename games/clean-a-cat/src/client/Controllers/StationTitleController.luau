--!strict
-- StationTitleController: hangs the short name (UI/StationTitle) over every station prop standing on Bubble Square
-- while stationLayout is on, and takes them away when it goes off (issue 2567). Looks once a second, like the walk-up
-- rings; client only, fires nothing.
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

local function look()
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	if stations == nil then
		return
	end
	local on = LiveFlags.isOn(TownPropRules.LAYOUT_FLAG)
	local prefix = TownPropRules.NAME_PREFIX
	for _, child in stations:GetChildren() do
		if not child:IsA("Model") or string.sub(child.Name, 1, #prefix) ~= prefix then
			continue
		end
		local station = string.sub(child.Name, #prefix + 1)
		StationTitle.set(child :: Model, if on then StationTitleViewRules.text(station) else nil)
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
			task.wait(LOOK_SECONDS)
		end
	end)
end

return StationTitleController
