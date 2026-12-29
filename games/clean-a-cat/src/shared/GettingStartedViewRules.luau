--!strict
-- GettingStartedViewRules: the Getting Started line (switch gettingStarted, issue 2210, from Derek's barber game
-- references, take item 1). In a player's first days the side panel (UI/HUD/QuestTracker) shows one line in place
-- of the quest list: the next goal as a picture with its reward, its place on the path ("5 / 24"), and a row of seven
-- day dots that ends in the check in card's day 7 prize. Tapping the line shows the way (the guide's Go); nothing
-- opens by itself. Days are days played (CheckinRules), so there is no countdown and nothing is lost by missing one.
-- Pure, so tests/specs/GettingStartedViewRules.spec.luau covers it.
--
--   GettingStartedViewRules.shows(line, isOn)          true while the line takes the panel: the switch is on and
--                                                      the guide's step is on its fixed list (not "Wash N cats")
--   GettingStartedViewRules.header(line)               "5 / 24", or nil
--   GettingStartedViewRules.days(ready, days, week, isOn)  the day row: seven dots and the prize's picture, or nil
--                                                      when it hides (check in off, or the first card is done)
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local CheckinViewRules = require(script.Parent:WaitForChild("CheckinViewRules"))
local GuideViewRules = require(script.Parent:WaitForChild("GuideViewRules"))

local GettingStartedViewRules = {}

GettingStartedViewRules.FLAG = "gettingStarted"
GettingStartedViewRules.TITLE = "Goal" -- short, so the reward fits beside "Goal 5 / 24" on a phone

export type Dot = { day: number, got: boolean, today: boolean }
export type Days = { dots: { Dot }, prize: string }

type IsOn = (flag: string) -> boolean

function GettingStartedViewRules.shows(line: GuideViewRules.Line?, isOn: IsOn): boolean
	return line ~= nil
		and line.place ~= nil
		and line.total ~= nil
		and isOn(GettingStartedViewRules.FLAG)
end

function GettingStartedViewRules.header(line: GuideViewRules.Line?): string?
	if line == nil or line.place == nil or line.total == nil then
		return nil
	end
	return `{line.place} / {line.total}`
end

-- The day row from the check in attributes (CheckinReady, CheckinDays, CheckinWeek; raw values, checked here).
-- Hidden once the first card is done: a week count above 1 (checkinPlus, checkinBest) or all seven days taken.
function GettingStartedViewRules.days(
	readyRaw: unknown,
	daysRaw: unknown,
	weekRaw: unknown,
	isOn: IsOn
): Days?
	if not isOn(CheckinRules.FLAG) then
		return nil
	end
	local ready, days = CheckinViewRules.read(readyRaw, daysRaw)
	if CheckinViewRules.week(weekRaw) > 1 or days >= CheckinRules.DAYS then
		return nil
	end
	local dots: { Dot } = {}
	for day = 1, CheckinRules.DAYS do
		table.insert(
			dots,
			{ day = day, got = day <= days, today = CheckinRules.waits(day, ready, days) }
		)
	end
	local rewards = CheckinRules.rewards(isOn(CheckinRules.PLUS_FLAG), isOn(CheckinRules.BEST_FLAG))
	local last = rewards[CheckinRules.DAYS]
	return { dots = dots, prize = if last then CheckinViewRules.icon(last) else "Gift" }
end

return table.freeze(GettingStartedViewRules)
