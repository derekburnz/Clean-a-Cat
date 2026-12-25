--!strict
-- GoalFunnelService (switch goalFunnel, issue 4010): the goals funnel (GoalFunnelRules), once per save. It only reads:
-- once a second, and once more as the save is written for the last time, it looks at the save's place in its goals
-- (save.guide, kept by GuideService), for goals_v3 also at what is finished and not yet claimed (issue 4612), and sends
-- the steps that are due. Creator Hub's own platform filter gives the device, and no name goes out; the only field is the
-- ad campaign's word (adWord, issue 4363). Sends nothing with the switch off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GoalFunnelRules = require(Shared:WaitForChild("GoalFunnelRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local GuideService = require(script.Parent:WaitForChild("GuideService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local GoalFunnelService = {}

local TICK = 1 -- seconds between looks

local lastAt: { [Player]: number } = {} -- the place already looked at, for a save in the funnel: no change, no work

-- Until the switches are read every one shows its default, so a save's list of goals would look wrong: wait.
local function running(): boolean
	return LiveFlags.isOn(GoalFunnelRules.FLAG)
		and LiveFlags.isOn(GuideRules.FLAG)
		and LiveFlags.read()
end

local function check(player: Player, save: SaveSchema.Save)
	if save.guide == nil then
		return
	end
	local shown = SudsRules.cleanStage(save.suds) == SudsRules.DONE
	local guide = GuideRules.clean(save.guide)
	local at = guide.at
	local finished: number? = nil
	if GoalFunnelRules.follows(save.funnel, at, LiveFlags.isOn) then
		-- (issue 4612) goals_v3: a goal can finish with the place unmoved, so look every time
		local state, offered = GuideService.progress(save)
		finished = GoalFunnelRules.finishedAt(
			guide,
			state,
			save.guideWait,
			LiveFlags.isOn,
			offered
		)
	elseif lastAt[player] == at then
		return
	end
	local funnel, steps = GoalFunnelRules.plan(LiveFlags.isOn) -- goals_v2 (shampooEarly) or goals_v3 (crateGoalGone)
	for _, step in GoalFunnelRules.due(save.funnel, at, shown, LiveFlags.isOn, finished) do
		local fields = Telemetry.adFields(player, {})
		Telemetry.funnelStep(player, funnel, step, steps[step].name, fields)
	end
	if save.funnel[GoalFunnelRules.key(1, funnel)] then
		lastAt[player] = at
	end
end

function GoalFunnelService.Init(_services: { [string]: any }) end

function GoalFunnelService.Start()
	-- a goal done in the last second before leaving
	DataService.beforeRelease(function(player: Player, save: SaveSchema.Save)
		if running() then
			check(player, save)
		end
		lastAt[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastAt[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			if running() then
				for _, player in Players:GetPlayers() do
					local save = DataService.get(player)
					if save then
						check(player, save)
					end
				end
			end
		end
	end)
end

return GoalFunnelService
