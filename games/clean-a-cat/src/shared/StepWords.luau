--!strict
-- StepWords: the step line's words match what the hand is doing (switch stepWords, issue 1880). Derek on dev,
-- 2026-12-06: "some spa minigames do not line up with the task they are actually doing like shows \"foam up cat\"
-- even tho I am rinsing foam off".
--
-- The Bubble Bath is one step on the bar and two jobs for the hand: the lather, then the rinse. The line kept the
-- lather's words through both. With the switch on it reads RINSE while the wash meter's bar is the rinse's.
-- Pure, so tests/specs/StepWords.spec.luau walks every step; UI/HUD draws the line.
local StepWords = {}

StepWords.FLAG = "stepWords"

StepWords.RINSE = "Rinse the foam off"
StepWords.DRY = "Blow dry the cat" -- (switch dryHold, issue 3327) the meter's step "dry"

-- The step bar's stage (the HUD's names) each of the wash meter's steps is done in.
StepWords.STAGE = table.freeze({
	scrub = "dirty",
	brush = "clean",
	lather = "bath",
	rinse = "bath",
	claws = "claws",
	perfume = "perfume",
	dry = "fluffed", -- (dryHold, issue 3327) the player's own dry, before the bows show
}) :: { [string]: string }

-- The line's words: `stage` is the step bar's stage now, `meterStep` the wash meter's step (nil with no bar) and
-- `words` that stage's usual words. `isOn` reads a switch.
function StepWords.say(
	stage: string,
	meterStep: string?,
	words: string,
	isOn: (string) -> boolean
): string
	if meterStep == "dry" then
		return StepWords.DRY -- (dryHold, issue 3327) the dry runs in the bow's stage, before the bows show
	end
	if stage == "bath" and meterStep == "rinse" and isOn(StepWords.FLAG) then
		return StepWords.RINSE
	end
	return words
end

-- Whether a change of the meter's step from `before` to `after` changes any stage's words, so the line is drawn again.
function StepWords.changed(before: string?, after: string?): boolean
	return (before == "rinse") ~= (after == "rinse") or (before == "dry") ~= (after == "dry")
end

return table.freeze(StepWords)
