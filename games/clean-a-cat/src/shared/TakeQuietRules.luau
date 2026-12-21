--!strict
-- TakeQuietRules: "Take the cat" and "Put the cat in the tub" stop pointing again and again once the tutorial's
-- first cats are done (switch takeQuiet; Derek 2026-12-21: "stop showing take the cat so often after tutorial first
-- cats done its annoying", "random take the cat popups even the I am on goal 8 its annoying"). everyTip (issue 3502)
-- made those two point again whenever the player stood still 2 s with the task waiting, at every point of the game,
-- even out in the town. With this switch the repeat runs only while the guide is still on its list's first goal (the
-- first cats); after it, only the first time ever (ShowHowRules.taskDue) points. Pure, so
-- tests/specs/TakeQuietRules.spec.luau covers it.
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))

local TakeQuietRules = {}

TakeQuietRules.FLAG = "takeQuiet"

-- Whether the idle repeat of the take and tub tips may run with the guide at `at` (GuideRules.AT_ATTRIBUTE). With no
-- guide place (nil, or a broken value) it runs as before.
function TakeQuietRules.repeats(at: unknown, isOn: (flag: string) -> boolean): boolean
	if not isOn(TakeQuietRules.FLAG) then
		return true
	end
	if type(at) ~= "number" or at ~= at or at < 1 then
		return true
	end
	local _, base = GuideRules.listAt(at)
	return at - base <= 1
end

return table.freeze(TakeQuietRules)
