--!strict
-- RecapEvenRules (switch recapEven, issue 3501): with recapTidy on, the two coin rows of a line shared its width by
-- what each needed (RecapTidyRules.pairSplit), so a line with long words ("4x Coins and Golden Sponge") had one wide
-- box and one short one, and a lone last row took the width it needed from the left edge. Derek, 2026-12-17: "the
-- boxes sizes are not consistent and some are longer / miscentered". With the switch on every row box of a paired
-- card is the same width, half the line, in an even grid, and a lone last row stands centred; words too long for
-- their half shrink to it (RecapTidyRules.fitRow).
-- Pure, so tests/specs/RecapEvenRules.spec.luau covers it; UI/Recap reads it.
local RecapTidyRules = require(script.Parent.RecapTidyRules)

local RecapEvenRules = {}

RecapEvenRules.FLAG = "recapEven"

function RecapEvenRules.on(isOn: (name: string) -> boolean): boolean
	return isOn(RecapEvenRules.FLAG) and RecapTidyRules.on(isOn)
end

-- (issue 3501) The pass row's words are the longest on the card ("4x Coins and Golden Sponge", Passes.LINES) and
-- shrank far in their half; with the switch on they say "4x Coins + Sponge" beside the same picture.
function RecapEvenRules.say(say: string): string
	local short = string.match(say, "^(%dx Coins) and Golden Sponge$")
	return if short then `{short} + Sponge` else say
end

-- The width of every row box of a paired card, design px: half of the line `column` wide less the `gap` between
-- the two rows of a line.
function RecapEvenRules.width(column: number, gap: number): number
	return math.max(0, (column - gap) / 2)
end

return table.freeze(RecapEvenRules)
