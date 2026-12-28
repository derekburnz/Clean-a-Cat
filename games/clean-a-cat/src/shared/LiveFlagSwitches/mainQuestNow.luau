--!strict
-- mainQuestNow: a finished Main Quest is paid at once (issue 4722; Derek 2026-12-27: "not making main quests autoclaim
-- fast enough"). The server pays it by itself 0.2 seconds after it is done, also in a wash, under the recap card and
-- in an open window, where mainQuestPays waited for a clear screen and then 1 to 2 seconds more. The card shows Done!,
-- the coins fly and the next quest is up as soon as the card can be seen. Rules: MainQuestPayRules, GoalAutoRules;
-- GuideService pays, MainQuestPayController and UI/HUD/QuestTracker show it. Stands on mainQuestPays and
-- questTapClaim, which stay on. No remote and no save field. First session change.
return { default = "off" }
