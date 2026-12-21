--!strict
-- CatPassInfoViewRules: what the CatPass is, said in pictures at the top of its window (switch catPassInfo, issue
-- 2315; Derek on his phone, 2026-12-08: "Cat pass is missing proper pictures and images and the description as to
-- what it actually is"). Off by default; the window looks as before with it off.
--
--   steps(paidOn)        the row of pictures: how points come (a quest, a washed cat) and what they fill (paws to a
--                        level, a level to a reward), then the Paid track's crown while it can be bought. Each with a
--                        short number or word under it and a whole sentence for its hint
--   line(levels, paidOn) the plain sentence under the row on a big screen, for a grown up reading along
--   endsText(daysLeft)   the true countdown beside the calendar: "Ends in 12 days", "Ends today" on the last day
--
-- Every number comes from CatPassRules (the points a source gives, the points in a level, the level count), never
-- typed here, so the row cannot promise what the pass does not do. No clock and no "hurry" words: the days are a
-- plain number, as the spec asks for young players. With the switch on, the season pet's tile (level 30) shows the
-- pet's own face (CatPassViewRules.Cell.pet, UI/Portraits) in place of the plain pets picture. Pure, so tests/specs/CatPassInfoViewRules.spec.luau covers it.
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local PawLess = require(script.Parent:WaitForChild("PawLess"))

local CatPassInfoViewRules = {}

CatPassInfoViewRules.FLAG = "catPassInfo"

export type Step = {
	icon: string, -- a UI Icons key
	words: string, -- a number or one short word under the picture
	says: string, -- the whole step in words, for its hint
	arrow: boolean, -- an arrow after it, to the next step
	paid: boolean, -- the Paid track's step: drawn in gold, apart from the rest
}

local function step(icon: string, words: string, says: string, arrow: boolean, paid: boolean): Step
	return table.freeze({
		icon = icon,
		words = words,
		says = says,
		arrow = arrow,
		paid = paid,
	}) :: any
end

-- The row: a daily quest and a cat washed by hand give paws, LEVEL_POINTS paws fill a level, each level gives a
-- reward; then, while the paid track can be bought, the crown for the Paid row's extra reward on every level.
function CatPassInfoViewRules.steps(paidOn: boolean): { Step }
	local daily = CatPassRules.POINTS.daily.points
	local wash = (CatPassRules.source("wash", LiveFlags.isOn(CatPassRules.FAST_FLAG)) :: any).points -- (catPassFast)
	local level = CatPassRules.LEVEL_POINTS
	local points = PawLess.words() -- (pawLess) "pass stars", to match their picture
	local out = {
		step("Quests", `+{daily}`, `A quest done gives {daily} {points}`, false, false),
		step("QuestWash", `+{wash}`, `A cat washed gives {wash} {points}`, true, false),
		step(
			PawLess.icon("passPoint"),
			tostring(level),
			`{level} {points} fill a level`,
			true,
			false
		),
		step("Gift", "Reward", "Every level gives a reward", false, false),
	}
	if paidOn then
		table.insert(
			out,
			step("Crown", "Paid", "Paid gives one more reward on every level", false, true)
		)
	end
	return out
end

-- The sentence under the row on a big screen.
function CatPassInfoViewRules.line(levels: number, paidOn: boolean): string
	local points = PawLess.words()
	local text =
		`Do quests and wash cats to get {points}. Every {CatPassRules.LEVEL_POINTS} {points} is a level, and each of the {levels} levels gives a reward.`
	if paidOn then
		text ..= " Paid adds one more reward on every level."
	end
	return text
end

-- The countdown beside the calendar: whole days left, the last day counting as 1 (CatPassRules.daysLeft).
function CatPassInfoViewRules.endsText(daysLeft: number): string
	local days = math.max(0, math.floor(daysLeft))
	if days <= 1 then
		return "Ends today"
	end
	return `Ends in {days} days`
end

return table.freeze(CatPassInfoViewRules)
