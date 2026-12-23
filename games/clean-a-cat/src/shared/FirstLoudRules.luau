--!strict
-- FirstLoudRules (switch firstLoud, issue 3684; research #3682, Masty's "First Minute Maxxing"): the first minute
-- clicks louder.
--   * Suds' scrub: the opening kitten's mud takes a third of the rubbing a patch usually needs (after scrubFair and
--     scrubSpot have set it), so his mud wipes off in a few swipes and the loop lands at once. Only his wash, only the
--     scrub step; every customer's mud is unchanged.
--   * The first goal after the tutorial: the path's first goal "Wash a cat" (goal 1, so its bar could only be empty or
--     full) becomes "Wash 4 cats", and Suds' wash counts as the first of the four. The card opens at 1 / 4, a quarter
--     full, and the head start is honest: he was washed. The server sets the count (GuideService); the client only
--     draws it.
-- Switch firstTwo (issue 4134; Derek, 2026-12-23: "make the goal 1 wash 2 cats total (tutorial and 1 after) instead of
-- 4 it seems a little too repetitive for start"): that first goal is "Wash 2 cats" instead, Suds' wash still the first,
-- so the card opens at 1 / 2 and one customer's cat finishes it. It works with or without firstLoud, and the pay stays
-- COINS: a reward players already get is never cut.
-- Pure, so tests/specs/FirstLoudRules.spec.luau covers it.
--
--   FirstLoudRules.scrubNeed(need, on, mascot) -> number                  the rubbing a patch needs
--   FirstLoudRules.headStart(count, id, sudsDone, on) -> number           the first goal's count with the head start
--   FirstLoudRules.counted(isOn) -> boolean                               whether Suds' wash counts (either switch)
local FirstLoudRules = {}

FirstLoudRules.FLAG = "firstLoud"
FirstLoudRules.SCRUB = 3 -- Suds' patches need a third of the usual rubbing
FirstLoudRules.GOAL_ID = "wash1" -- GuideRules.PATH's first goal (VARIETY's too)
FirstLoudRules.GOAL = 4 -- "Wash 4 cats"
FirstLoudRules.COINS = 25 -- was 10 for one cat; the path's "Wash 5 cats" pays 25
FirstLoudRules.HEAD = 1 -- Suds' wash: 1 / 4, the bar opens 25% full
FirstLoudRules.TWO_FLAG = "firstTwo"
FirstLoudRules.TWO_GOAL = 2 -- (firstTwo) "Wash 2 cats": Suds and one customer's cat, the card opens at 1 / 2

local function good(n: number): boolean
	return n == n and n > 0 and n < math.huge
end

-- The rubbing a patch needs: `need` as the usual rules set it, a third of it for Suds (`mascot`) with the switch on.
function FirstLoudRules.scrubNeed(need: number, on: boolean, mascot: boolean): number
	if not on or not mascot or not good(need) then
		return need
	end
	return need / FirstLoudRules.SCRUB
end

-- The count of the current goal `id` with the head start: HEAD once Suds is washed (`sudsDone`), never down.
function FirstLoudRules.headStart(
	count: number,
	id: string?,
	sudsDone: boolean,
	on: boolean
): number
	if not on or not sudsDone or id ~= FirstLoudRules.GOAL_ID then
		return count
	end
	return math.max(count, FirstLoudRules.HEAD)
end

-- Whether Suds' wash counts toward the first goal under the switches `isOn` reads: firstLoud or firstTwo.
function FirstLoudRules.counted(isOn: (flag: string) -> boolean): boolean
	return isOn(FirstLoudRules.FLAG) or isOn(FirstLoudRules.TWO_FLAG)
end

return table.freeze(FirstLoudRules)
