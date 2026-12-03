--!strict
-- SplitService: the server side of split tests and the holdout (switches splitTests and holdout, issue 1398;
-- SplitRules) and the scene_skip event (switch sceneSkip; SceneSkips).
-- - Sets each player's SplitRules attributes once their save loads, and again within CHECK_SECONDS of a switch
--   change: SplitGroup (from the user id), Holdout (a new save held out) and SplitTag (the analytics field
--   Telemetry.onboarding adds to every funnel step). The client's SplitController reads them; the split itself
--   happens there, through LiveFlags.setOverride.
-- - Logs ReportSkip as scene_skip (value: seconds watched; fields: scene, step, tag).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SceneSkips = require(Shared:WaitForChild("SceneSkips"))
local SplitRules = require(Shared:WaitForChild("SplitRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local CHECK_SECONDS = 10

local SplitService = {}

local function setIf(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function mark(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local on = LiveFlags.isOn(SplitRules.FLAG)
	local group: string? = if on then SplitRules.group(player.UserId) else nil
	local heldOut = on
		and LiveFlags.isOn(SplitRules.HOLDOUT_FLAG)
		and SplitRules.inHoldout(player.UserId, save.createdAt, os.time())
	setIf(player, SplitRules.GROUP_ATTRIBUTE, group)
	setIf(player, SplitRules.HOLDOUT_ATTRIBUTE, if heldOut then true else nil)
	setIf(player, SplitRules.TAG_ATTRIBUTE, SplitRules.tag(group, heldOut, LiveFlags.isOn))
end

local function onSkip(player: Player, rawScene: unknown, rawSeconds: unknown, rawStep: unknown)
	if not LiveFlags.isOn(SceneSkips.FLAG) then
		return
	end
	local scene, seconds, step = SceneSkips.clean(rawScene, rawSeconds, rawStep)
	if scene == nil then
		return
	end
	local tag = player:GetAttribute(SplitRules.TAG_ATTRIBUTE)
	Telemetry.event(player, SceneSkips.EVENT, seconds, {
		scene,
		tostring(step),
		if type(tag) == "string" then tag else "none",
	})
end

function SplitService.Init(_services: { [string]: any }) end

function SplitService.Start()
	DataService.onLoaded:Connect(function(player: Player)
		mark(player)
	end)
	NetService.on("ReportSkip", { perSecond = 1, burst = 3 }, onSkip)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for _, player in Players:GetPlayers() do
				mark(player)
			end
		end
	end)
end

return SplitService
