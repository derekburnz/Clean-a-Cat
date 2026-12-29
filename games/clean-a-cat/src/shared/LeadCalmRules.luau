--!strict
-- LeadCalmRules (switch leadCalm, issue 5121): nothing talks over a quest that leads by itself (QuestLeadRules, and "Hire
-- Jo"). The Studio look at questLead: "Build an upgrade" opened about 4 s after Build was lit for "Use Bubble Shampoo",
-- took the ring and the dim away and asked for something else. With the switch on:
--   - a guide card that waits for calm (CalmCardRules) also waits while that quest's arrow is on a button of the screen
--     or that button is lit. No arrow (too few coins, a cat in the arms, the quest done): the cards come as before
--   - the quest's arrow keeps off the coin picture too (UI/ArrowRoom.pick)
-- Pure, so tests/specs/LeadCalmRules.spec.luau covers it; BubbleController asks it.
local CalmCardRules = require(script.Parent:WaitForChild("CalmCardRules"))

local LeadCalmRules = {}

LeadCalmRules.FLAG = "leadCalm"

-- Whether the card `id` waits now; `leading`: a leading quest shows its way on the screen.
function LeadCalmRules.waits(
	id: string?,
	leading: boolean,
	isOn: (flag: string) -> boolean
): boolean
	return leading and isOn(LeadCalmRules.FLAG) and CalmCardRules.holds(id, isOn)
end

return table.freeze(LeadCalmRules)
