--!strict
-- freePetSolo: (issue 3765, Derek 2026-12-21: "when at the free pet section only show them the join group for pet
-- crate that way they don't get distracted and actually join group") the free pet card (FreePetViewRules, with
-- freePetCard on) shows one gift at a time: the group gift crate with its Join until it is taken, then the playtime
-- crate alone; the like ask under it hides until every gift is taken, and the cards carry no 1 or 2 (issue 3800). Opened from the free pet stand's ring
-- (GiftCardController.open) the window shows no tab row (WindowTabs.solo); from the Rewards window it keeps its tabs.
-- Client only; off by default
return { default = "off" }
