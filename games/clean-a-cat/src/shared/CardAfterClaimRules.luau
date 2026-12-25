--!strict
-- CardAfterClaimRules (switch cardAfterClaim, issue 4483): Suds's guide cards wait for the first quest's Claim.
-- Minutes one to three played on live 118: about 20 s after the first paid wash's recap, a player who stood still got
-- "Build an upgrade" with its "Show me", right under a goal card whose Claim nobody had pointed at yet. That Claim
-- opens "Hire Jo", the thing the first coins are for. With the switch on a card that waits for calm (CalmCardRules)
-- also waits while the first quest shows a Claim to tap. The tap lets it go; the opening's own cards never wait, and
-- later quests hold nothing, so a player who leaves Claims alone still gets every card.
-- Pure, so tests/specs/CardAfterClaimRules.spec.luau covers it; BubbleController asks it.
local CalmCardRules = require(script.Parent:WaitForChild("CalmCardRules"))
local ClaimPointRules = require(script.Parent:WaitForChild("ClaimPointRules"))

local CardAfterClaimRules = {}

CardAfterClaimRules.FLAG = "cardAfterClaim"

-- Whether the card `id` waits now. `at`: the guide's place (GuideRules.AT_ATTRIBUTE). `claim`: the goal card shows a
-- Claim to tap.
function CardAfterClaimRules.waits(
	id: string?,
	at: unknown,
	claim: boolean,
	isOn: (flag: string) -> boolean
): boolean
	return claim
		and isOn(CardAfterClaimRules.FLAG)
		and CalmCardRules.holds(id, isOn)
		and ClaimPointRules.first(at)
end

return table.freeze(CardAfterClaimRules)
