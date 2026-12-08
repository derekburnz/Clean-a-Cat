--!strict
-- ReturnGiftRules: the come back tomorrow gift (issue 2055, from Catch a Cat Cafe's come-back-tomorrow lesson; Derek
-- 2026-12-08: "go with your recommendations"). Behind the switch returnGift, off by default. Once per account, on the
-- first join on a later UTC day than the account's first join (save.createdAt), the server banks one free Bubble
-- Crate (crate kind KIND) like any other crate and marks the save (returnGift), with a thank-you notice. It never
-- expires and costs nothing. Pure, so tests/specs/ReturnGiftRules.spec.luau covers it.
local ReturnGiftRules = {}

ReturnGiftRules.FLAG = "returnGift"
ReturnGiftRules.KIND = "normal" -- the Bubble Crate
ReturnGiftRules.COUNT = 1
ReturnGiftRules.NOTICE = "Welcome back! A free Bubble Crate is waiting in your Pets."
ReturnGiftRules.ICON = "CrateBubble"
local DAY = 86400

-- The UTC day number of time `t` (os.time()).
function ReturnGiftRules.day(t: number): number
	return t // DAY
end

-- Whether a save made at `createdAt`, given the gift already or not (`given`), gets it on a join at `now`.
function ReturnGiftRules.due(on: boolean, given: unknown, createdAt: unknown, now: number): boolean
	if not on or given == true or type(createdAt) ~= "number" then
		return false
	end
	return ReturnGiftRules.day(now) > ReturnGiftRules.day(createdAt :: number)
end

return table.freeze(ReturnGiftRules)
