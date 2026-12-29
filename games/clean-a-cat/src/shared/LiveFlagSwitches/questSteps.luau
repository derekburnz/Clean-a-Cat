--!strict
-- questSteps: the funnel quest_steps_v1, inside each of the ten Main Quests (issue 5135, shared/QuestStepRules.luau,
-- server/Services/QuestStepService.luau): the quest shown, the coins there, its window opened, bought or started,
-- finished, once per new save. While it is on event_v1 (eventFunnel) sends nothing, because Roblox takes ten funnels a
-- game. Analytics only. Needs questTen, and leaveWhere for the step q8_out_in_town.
return { default = "off" }
