--!strict
-- questLead: on the Main Quests "Use Bubble Shampoo", "Build a Second Tub" and "Claim a Daily gift" the yellow arrow
-- leads by itself, with no Go tap: on the menu's HUD button, then on the button inside (QuestLeadRules,
-- GuideController; issue 5112). It waits while the quest cannot be done yet. No window opens by itself.
return { default = "off" }
