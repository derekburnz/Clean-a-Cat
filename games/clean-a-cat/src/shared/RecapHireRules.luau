--!strict
-- RecapHireRules (switch recapHire, issue 5168; Derek 2026-12-29: "worry more about fully fixing funnel drop offs"):
-- while the Main Quest is "Hire Jo" and the coins are there, the result card itself carries the way to him: one gold
-- button with Jo's picture, "Hire Jo!", in the spot of the waiting cats' faces (recapPick). Those faces took a player
-- who washes on from the card straight to the next cat, so the lit Helpers button (HireSpotRules), which waits while a
-- cat is in the arms or the tub, never came for them.
-- A tap closes the card and opens Helpers, where the guide's arrow is on Hire (hireLead). Claim! and the X stay as they
-- are, and a cat on the counter can still be taken. The faces are back once Jo is hired.
-- Pure, so tests/specs/RecapHireRules.spec.luau covers it; UI/Recap draws it, RecapController asks and acts.
local HireSpotRules = require(script.Parent:WaitForChild("HireSpotRules"))
local RecapPickRules = require(script.Parent:WaitForChild("RecapPickRules"))

local RecapHireRules = {}

RecapHireRules.FLAG = "recapHire"
RecapHireRules.HOW = "hire" -- how the card closed (beside RecapPickRules.PICK and RecapClaimRules.CLAIM)
RecapHireRules.SAY = "Hire Jo!"
RecapHireRules.PICTURE = "StaffJo" -- an Icons name
RecapHireRules.WINDOW = HireSpotRules.WINDOW

-- The one entry of the pill beside the card: no counter place is 0, so it is never mistaken for a cat.
RecapHireRules.FACE = table.freeze({
	place = 0,
	cat = "Jo",
	rarity = "Common",
	isNew = false,
}) :: RecapPickRules.Face

-- Whether the card shows Jo now. `step`: the guide's step; `ready`: it is done and waits for its pay; `short`: too few
-- coins for him (GoAffordRules.waits).
function RecapHireRules.wanted(
	step: string?,
	ready: unknown,
	short: boolean,
	isOn: (flag: string) -> boolean
): boolean
	return step == HireSpotRules.STEP and ready ~= true and not short and isOn(RecapHireRules.FLAG)
end

function RecapHireRules.isJo(face: RecapPickRules.Face): boolean
	return face.place == RecapHireRules.FACE.place
end

-- The width of the button inside the card's foot, design px: `words` (picture and words) where the `room` holds it, else
-- the picture alone (`face`), else nil.
function RecapHireRules.inside(room: number, words: number, face: number): number?
	if words <= room then
		return words
	end
	return if face <= room then face else nil
end

return table.freeze(RecapHireRules)
