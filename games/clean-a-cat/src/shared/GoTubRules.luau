--!strict
-- GoTubRules: where a wash goal's Go points (switch goTub, issue 3318; Derek 2026-12-16: "if you click go on wash a
-- cat but pick up a different one it doesn't stop showing the arrow for a bit make it instantly disapear and after
-- picking up any cat it just points at tub until game started"). Before, Go's arrow sat on the counter's first cat
-- for GuideViewRules.GO_SECONDS whatever the player did, so with another cat in their arms it still pointed at the
-- counter. Now it follows where the cat is (the Player attribute CarryRules.ATTRIBUTE): at the next cat while none
-- is carried, at the tub from the moment any cat is in the arms, and gone once that cat is in the tub (the wash
-- starts) or back on the counter. Pure, so tests/specs/GoTubRules.spec.luau covers it; GuideController draws it.
local CarryRules = require(script.Parent:WaitForChild("CarryRules"))

local GoTubRules = {}

GoTubRules.FLAG = "goTub"
GoTubRules.CAT = "cat" -- the arrow is on the next cat to take
GoTubRules.TUB = "tub" -- the arrow is on the player's tub

export type Phase = string -- GoTubRules.CAT or GoTubRules.TUB

-- Where Go's arrow starts for a player whose carry attribute is `carry`.
function GoTubRules.start(carry: unknown): Phase
	return if carry == CarryRules.ARMS then GoTubRules.TUB else GoTubRules.CAT
end

-- Where the arrow points after the carry attribute changed to `carry`, or nil when it goes. `phase` is where it
-- pointed before; nil (no Go is guiding) stays nil, so a pick up with no Go pressed shows nothing.
function GoTubRules.after(phase: Phase?, carry: unknown): Phase?
	if phase == nil then
		return nil
	end
	if carry == CarryRules.ARMS then
		return GoTubRules.TUB -- any cat in the arms, the one the arrow was on or another
	end
	if phase == GoTubRules.TUB then
		return nil -- in the tub (the wash starts) or put back on the counter
	end
	return GoTubRules.CAT
end

return table.freeze(GoTubRules)
