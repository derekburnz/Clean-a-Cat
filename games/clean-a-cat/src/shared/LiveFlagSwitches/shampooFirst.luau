--!strict
-- shampooFirst: issue 4700: the first pack of Bubble Shampoo costs 10 coins, once a save (ShampooFirstRules,
-- SupplyService); Go on the shampoo quests opens the Supplies tab whatever the coins, never a cat, until the shampoo
-- is ready; after the buy the tab stays open with the arrow on Use, and pressing Use closes it (GuideController
-- useNow). Needs shampooGoal, spaSupplies, doneClose and, for the quest that buys it, shampooEarly. First session.
return { default = "off" }
