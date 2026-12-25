--!strict
-- padClaim: issue 4379: on a controller the select button rings the quest card while its Claim waits, the pill shows
-- that button's picture and then A, and the ring lets go after the Claim (UI/PadMenu, UI/HUD/QuestTracker and
-- GoalCard). Needs padMenu and questTapClaim. Client only. First session.
return { default = "off" }
