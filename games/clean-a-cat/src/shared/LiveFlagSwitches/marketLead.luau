--!strict
-- marketLead: on the quest that takes the Market's free gift, Go's floor arrow stays until the Market opens (120 seconds
-- at most, not 12), and then the yellow arrow is on FREE until the gift is taken (issue 4950, seen in the Studio look of
-- issue 4759). MarketLeadRules, GuideController. Client only. Needs guideGo, goArrow, arrowGate and marketFree with its
-- own switches. First session change.
return { default = "off" }
