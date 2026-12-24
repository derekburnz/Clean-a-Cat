--!strict
-- MainQuestRules: what the guide's list of goals is called on screen (switch mainQuest, issue 4175, Derek 2026-12-23:
-- "change goal to be called main quest, or storyline", then "whatever you suggest"). The pick is "Main Quest": the
-- game already has a Quests window with daily and weekly quests, and this reads as the main line above them. Only
-- the words a player sees change; code names (GoalCard, GuideRules, the goal switches) stay.
--
--   MainQuestRules.title(isOn)               the heading with no count: "Main Quest", or "Next goal" with the switch
--                                            off (the goal card past its fixed list, and the stuck pointer's card)
--   MainQuestRules.heads(place, total, isOn)  the goal card's heading for goal `place` of `total`, as the forms to
--                                            try in order, each { words, widest }: the card shows the first whose
--                                            `widest` fits beside the reward
--
-- "Main Quest 14 / 26" is six letters longer than "Goal 14 / 26" and shares its line with the coin chip, so it does
-- not fit a phone's card. The forms get shorter: "Main Quest 14 / 26", "Main Quest 14/26", then "Main Quest" alone
-- (shorter than the old words, so it fits wherever they did). `widest` is the same form at the list's widest place
-- ("Main Quest 88 / 26"), so the form is picked once for the whole list and does not change from goal 9 to goal 10.
-- With the switch off there is one form, the old words.
--
-- The Quests window, its HUD button and "Today's quests" keep their names: "Main Quest" is one line with a place on
-- it, "Quests" are the daily and weekly lists. Pure, so tests/specs/MainQuestRules.spec.luau covers it.
local GettingStartedViewRules = require(script.Parent:WaitForChild("GettingStartedViewRules"))
local GuideViewRules = require(script.Parent:WaitForChild("GuideViewRules"))

local MainQuestRules = {}

MainQuestRules.FLAG = "mainQuest"
MainQuestRules.NAME = "Main Quest"

type IsOn = (flag: string) -> boolean

function MainQuestRules.title(isOn: IsOn): string
	return if isOn(MainQuestRules.FLAG) then MainQuestRules.NAME else GuideViewRules.TITLE
end

export type Head = { words: string, widest: string }

function MainQuestRules.heads(place: number?, total: number?, isOn: IsOn): { Head }
	if place == nil or total == nil then
		local words = MainQuestRules.title(isOn)
		return { { words = words, widest = words } }
	end
	if not isOn(MainQuestRules.FLAG) then
		local words = `{GettingStartedViewRules.TITLE} {place} / {total}`
		return { { words = words, widest = words } }
	end
	local name = MainQuestRules.NAME
	-- the widest place is as many 8s as the total has digits: 8 is the widest digit in the card's fonts
	local wide = string.rep("8", #tostring(total))
	return {
		{ words = `{name} {place} / {total}`, widest = `{name} {wide} / {total}` },
		{ words = `{name} {place}/{total}`, widest = `{name} {wide}/{total}` },
		{ words = name, widest = name },
	}
end

return table.freeze(MainQuestRules)
