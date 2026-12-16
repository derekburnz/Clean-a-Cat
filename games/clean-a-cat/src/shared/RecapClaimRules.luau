--!strict
-- RecapClaimRules (switch recapClaim, issue 3333; Derek 2026-12-16: "don't make the grab next cat actually go and do
-- it just change that button to be like a claim! for the rewards card and perhaps highlights next cat if thats their
-- current task", and "I like the our pick section of cat that can make it grab the next cat if they select it
-- still"). With the switch on the recap card's green button says "Claim!" and only closes the card: the player is not
-- walked off to the next cat (nextCatCarry's fetch). The waiting cats' faces (recapPick) still fetch the cat tapped.
-- After a Claim the next cat on the counter is pointed out, with the goal Go's own marker, when the player's goal is
-- one done at the line (a wash, bow or visitor goal) and does not wait for its own claim.
--
-- The coins on the card were paid by the server when the wash ended (SpaService); the button pays nothing and sends
-- nothing. Pure, so tests/specs/RecapClaimRules.spec.luau covers it; UI/Recap and RecapController read it.
local GuideViewRules = require(script.Parent:WaitForChild("GuideViewRules"))

local RecapClaimRules = {}

RecapClaimRules.FLAG = "recapClaim"
RecapClaimRules.SAY = "Claim!"
-- How the card closed: its Claim! button (card and strip).
RecapClaimRules.CLAIM = "claim"
-- The goal Go's marker over the next cat needs its switch.
RecapClaimRules.POINT_NEEDS = GuideViewRules.GO_FLAG

-- The words of a customer's card button: `usual` ("Next cat") with the switch off.
function RecapClaimRules.says(usual: string, on: boolean): string
	return if on then RecapClaimRules.SAY else usual
end

-- How a tap on the card's button closes it: `usual` (WashUiFixesRules.NEXT) with the switch off.
function RecapClaimRules.how(usual: string, on: boolean): string
	return if on then RecapClaimRules.CLAIM else usual
end

-- Whether a close the way `how` says still fetches a cat, given the answer without this switch (`fetches`,
-- WashUiFixesRules.fetches). A Claim never fetches; a face tap and every older way keep their answer.
function RecapClaimRules.fetches(how: string?, fetches: boolean): boolean
	if how == RecapClaimRules.CLAIM then
		return false
	end
	return fetches
end

-- Whether a Claim points out the next cat: the player's goal (`goal`, the goal card's line, or nil) is done at the
-- line, is not waiting for its own claim, and the Go marker's switch is on (`goOn`).
function RecapClaimRules.points(
	how: string?,
	goal: GuideViewRules.Line?,
	goOn: boolean,
	isOn: ((string) -> boolean)?
): boolean
	if how ~= RecapClaimRules.CLAIM or goal == nil or not goOn or goal.ready == true then
		return false
	end
	local where = GuideViewRules.go(goal.id, isOn)
	return where.window == nil and where.spot == "line"
end

return table.freeze(RecapClaimRules)
