--!strict
-- LockWordsRules (switch lockTierText, issue 2786; Derek 2026-12-10: "with the darkening of all sections locked just
-- say locked until tier # in text over it, should be darkened enough to see white text easily"). The words a locked
-- row or card shows in white over its dark shade, and how dark that shade is, so every menu says it the same way.
-- Read by UI/LockLook. The shade is the ink at SHADE_SEE: white words with an ink outline read at about 8.3 to 1 or better on
-- the white and pink cards (the old 0.42 shade gave about 4 to 1, under the 4.5 to 1 floor for text).
local LockWordsRules = {}

LockWordsRules.FLAG = "lockTierText"
LockWordsRules.SHADE_SEE = 0.2 -- the shade's transparency with the switch on (lockDark's alone is 0.42)
LockWordsRules.WORDS = "Locked"

-- (switch lockWhy, issue 3308; Derek 2026-12-16: "hotel rooms build just says locked but its not obvious why") A row
-- locked behind builds says what opens it: "Needs Cat Hotel" beside that build's picture, or "Needs" alone beside the
-- pictures of several. Read by BuildViewRules.
LockWordsRules.WHY_FLAG = "lockWhy"
LockWordsRules.NEEDS = "Needs"

function LockWordsRules.needs(name: string?): string
	if name and name ~= "" then
		return `{LockWordsRules.NEEDS} {name}`
	end
	return LockWordsRules.NEEDS
end

-- The line over a locked thing: "Locked until Tier 3" when a spa tier opens it, else the row's own short reason
-- ("Build the Foam Bar first") when it has one, else "Locked". "Tier" reads "Level" with plainWords, as everywhere.
-- `stacked` breaks the tier line in two for a narrow card ("Locked until" over "Tier 3").
function LockWordsRules.line(lockTier: number?, say: string?, stacked: boolean?): string
	if lockTier then
		return if stacked then `Locked until\nTier {lockTier}` else `Locked until Tier {lockTier}`
	end
	if say and say ~= "" then
		return say
	end
	return LockWordsRules.WORDS
end

-- Relative light of a colour (WCAG), for the spec's contrast check.
local function light(c: Color3): number
	local function one(v: number): number
		return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * one(c.R) + 0.7152 * one(c.G) + 0.0722 * one(c.B)
end

-- The contrast of white words on `under` with the shade `shade` at transparency `see` laid over it.
function LockWordsRules.contrast(shade: Color3, see: number, under: Color3): number
	local mixed = shade:Lerp(under, see)
	return 1.05 / (light(mixed) + 0.05)
end

return LockWordsRules
