--!strict
-- rewardsOne: issue 3529 (Derek 2026-12-17: "merge playgifts/dailygifts/advent calendar into one and use red
-- exclamation marks to show rewards ready"; "the quests should be in the time reward slot"). With hudQuick on, Play
-- gifts, Daily and the advent calendar (and the free cat while offered) are tabs of one Rewards window opened from a
-- round present in the top row at Quests' old place, with a red "!" while any reward is ready; Quests moves to the
-- left quick menu at Claim's old place, and Claim has no button of its own. Rules: shared/RewardsOneRules; read by
-- HUD/SideButtons and UI/init. Client only. Off: nothing changes.
return { default = "off" }
