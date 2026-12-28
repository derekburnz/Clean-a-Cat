--!strict
-- MarketLeadRules (switch marketLead, issue 4950; seen in the Studio look of issue 4759): the way to the Market's free
-- gift. Go's floor arrow stayed GuideViewRules.GO_SECONDS, 12 seconds, and a straight run from the tub takes 10.6, so a
-- player who stopped on the way lost it; and in the Market nothing pointed at FREE. Now it stays until the Market opens,
-- and the yellow arrow is on FREE until the gift is taken. Only for the quest that taking the free gift does: the same
-- quest without marketFree is a visit, and there is no FREE to point at. Pure, so tests/specs/MarketLeadRules.spec.luau
-- covers it; GuideController draws it.
local GoalVarietyRules = require(script.Parent:WaitForChild("GoalVarietyRules"))
local GuideViewRules = require(script.Parent:WaitForChild("GuideViewRules"))
local TownStallRules = require(script.Parent:WaitForChild("TownStallRules"))

local MarketLeadRules = {}

MarketLeadRules.FLAG = "marketLead"
MarketLeadRules.WINDOW = TownStallRules.WINDOW
MarketLeadRules.BUTTON = "Free" -- UI/StallCard's name for the FREE button
MarketLeadRules.SECONDS = 120 -- the floor arrow goes after this even when the player never gets there

type IsOn = (flag: string) -> boolean

-- Whether the quest `id` is the one that taking the Market's free gift does.
function MarketLeadRules.leads(id: string?, isOn: IsOn): boolean
	return id == GoalVarietyRules.MARKET_STEP
		and isOn(MarketLeadRules.FLAG)
		and TownStallRules.freeOn(isOn)
end

-- How long Go's floor arrow to a place stays for the quest `id`, when nothing ends it sooner.
function MarketLeadRules.seconds(id: string?, isOn: IsOn): number
	return if MarketLeadRules.leads(id, isOn)
		then MarketLeadRules.SECONDS
		else GuideViewRules.GO_SECONDS
end

return table.freeze(MarketLeadRules)
