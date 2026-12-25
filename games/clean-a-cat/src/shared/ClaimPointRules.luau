--!strict
-- ClaimPointRules (switch firstClaimArrow, issue 4475): when the yellow arrow (UI/GuideArrow) points at the goal
-- card's Claim. Only a new player's first quest gets it, and only while all of these hold:
--   * a finished quest waits for a tap (QuestClaimRules.on) and the guide is on its list's first goal
--   * the card shows its Claim, with no recap card and no window open
--   * the player carries no cat: with one in the arms the tub is the next thing, and the opening's arrow shows it
--   * Hints are on (Settings)
--   * no other caller holds the arrow
-- The tap on Claim ends it; the quest is then done, so nothing needs to be saved. It opens and presses nothing and
-- takes no touch. Pure, so tests/specs/ClaimPointRules.spec.luau covers it; ClaimPointController asks it.
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))

local ClaimPointRules = {}

ClaimPointRules.FLAG = "firstClaimArrow"

export type Facts = {
	on: boolean, -- the switch
	at: unknown, -- the guide's place (GuideRules.AT_ATTRIBUTE); nil until the save loads
	hints: boolean, -- the player's Hints setting
	carrying: boolean, -- a cat is in the arms
	busy: boolean, -- a window or a recap card is open
	target: boolean, -- the card shows a Claim to tap
	free: boolean, -- no other caller's arrow is up
}

-- Whether the guide at `at` is on its list's first goal.
function ClaimPointRules.first(at: unknown): boolean
	if type(at) ~= "number" or at ~= at or at < 1 then
		return false
	end
	local _, base = GuideRules.listAt(at)
	return at - base == 1
end

function ClaimPointRules.due(facts: Facts): boolean
	return facts.on
		and ClaimPointRules.first(facts.at)
		and facts.hints
		and not facts.carrying
		and not facts.busy
		and facts.target
		and facts.free
end

return table.freeze(ClaimPointRules)
