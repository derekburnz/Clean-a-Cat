--!strict
-- QuestStepService (switch questSteps, issue 5135): the funnel quest_steps_v1 (QuestStepRules), once per new save. It has
-- no loop of its own: FunnelService calls tick (once a second) and quit, and hands over the wash moments, the Hire tap
-- and the device's window reports. All else is read off the save and where the character stands. A made up report only
-- moves our own chart. Fields: 1 the device, 2 the ad campaign's word (adWord). With the switch off it does nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local GoalFunnelRules = require(Shared:WaitForChild("GoalFunnelRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestFinaleRules = require(Shared:WaitForChild("QuestFinaleRules"))
local QuestStepRules = require(Shared:WaitForChild("QuestStepRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local ShampooGoalRules = require(Shared:WaitForChild("ShampooGoalRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local GuideService = require(script.Parent:WaitForChild("GuideService"))
local LeaveWhereService = require(script.Parent:WaitForChild("LeaveWhereService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local QuestStepService = {}

-- The save and the quest it stands on, for a save in the funnel; nil for any other and with the switch off.
local function inFunnel(player: Player): (SaveSchema.Save?, number?)
	if
		not LiveFlags.isOn(QuestStepRules.FLAG)
		or not LiveFlags.isOn(GuideRules.FLAG)
		or not LiveFlags.read()
	then
		return nil, nil
	end
	local save = DataService.get(player)
	if save == nil or save.guide == nil then
		return nil, nil
	end
	local at = GuideRules.clean(save.guide).at
	local shown = SudsRules.cleanStage(save.suds) == SudsRules.DONE
	if not QuestStepRules.follows(save.funnel, at, shown) then
		return nil, nil
	end
	return save, QuestStepRules.place(at)
end

local function atMarket(player: Player): boolean
	local spot = SpaLayout.townAttachment(TownStallRules.SPOT)
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return spot ~= nil
		and root ~= nil
		and root:IsA("BasePart")
		and ((root :: BasePart).Position - spot.WorldPosition).Magnitude <= TownStallRules.REACH
end

-- What the save and the character show of the quest at `place`.
local function look(player: Player, save: SaveSchema.Save, place: number, state: GuideRules.State)
	local logged = save.funnel
	local quest: GuideRules.Step? = GuideRules.TEN[place]
	if quest == nil then
		if save.questFinale == QuestFinaleRules.SEEN then
			QuestStepRules.remember(logged, place, "final_scene_seen")
		end
	elseif quest.build then
		local item = BuildRules.item(quest.build, LiveFlags.isOn)
		if item and save.coins >= (item.price or 0) then
			QuestStepRules.rememberKind(logged, place, "coins")
		end
		if state[`{quest.id}Started`] then
			QuestStepRules.remember(logged, place, `q{place}_build_started`)
		end
	elseif quest.id == ShampooGoalRules.USE_STEP then
		if SupplyRules.count(save.supplies or {}, ShampooGoalRules.ITEM) > 0 then
			QuestStepRules.remember(logged, place, "q3_has_shampoo")
		end
	elseif quest.id == "visitStall" then
		local where = LeaveWhereService.place(player)
		if where == "town" or where == "other_spa" then
			QuestStepRules.remember(logged, place, "q8_out_in_town")
		end
		if atMarket(player) then
			QuestStepRules.remember(logged, place, "q8_at_the_market")
		end
	end
end

-- Once a second, and once more as the save is written for the last time.
function QuestStepService.tick(player: Player, device: string?)
	local save, place = inFunnel(player)
	if save == nil or place == nil then
		return
	end
	local state, offered = GuideService.progress(save)
	look(player, save, place, state)
	local finished = GoalFunnelRules.finishedAt(
		GuideRules.clean(save.guide),
		state,
		save.guideWait,
		LiveFlags.isOn,
		offered
	)
	for _, step in
		QuestStepRules.due(save.funnel, place, QuestStepRules.place(finished) or place)
	do
		local fields = Telemetry.adFields(player, { device or "unknown" })
		Telemetry.funnelStep(
			player,
			QuestStepRules.FUNNEL,
			step,
			QuestStepRules.STEPS[step].name,
			fields
		)
	end
end

-- A wash moment (FunnelService's momentV3) or the Hire tap.
function QuestStepService.moment(player: Player, name: string)
	local step = if name == "hire_asked" then "q2_hire_tapped" else QuestStepRules.WASH[name]
	if step then
		local save, place = inFunnel(player)
		if save and place then
			QuestStepRules.remember(save.funnel, place, step)
		end
	end
end

-- The device says the window of the quest `rawId` is open: taken only for the quest the save stands on.
function QuestStepService.window(player: Player, rawId: unknown)
	local save, place = inFunnel(player)
	local quest: GuideRules.Step? = if place then GuideRules.TEN[place] else nil
	if save and place and quest and quest.id == rawId then
		QuestStepRules.rememberKind(save.funnel, place, "window")
	end
end

return QuestStepService
