--!strict
-- GuideViewRules: what the side panel (UI/HUD/QuestTracker) shows for the guide quest (switch guideQuest, issue 1581,
-- Design-Agent's half). Gameplay's GuideRules holds the steps and GuideService sets the Player attributes; this turns
-- the current step into the panel's line. Pure, so tests/specs/GuideViewRules.spec.luau covers it.
--
--   GuideViewRules.line(at, count)   the panel's line for these attribute values, or nil when there is no step:
--                                    { text, picture, progress ("1 / 3", nil for a step that is done in one go),
--                                      reward ("+20") }
--
-- One step at a time with its picture, so a child who cannot read sees what to do next; the coins it pays show beside
-- it with the coin picture.
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))

local GuideViewRules = {}

GuideViewRules.TITLE = "Next goal"

export type Line = { text: string, picture: string, progress: string?, reward: string }

-- `small` is whether the switch guideSmall is on (GuideRules.SMALL_FLAG): the step's smaller goal and pay.
function GuideViewRules.line(at: unknown, count: unknown, small: boolean?): Line?
	local current = GuideRules.stepAt(at, small)
	if current == nil then
		return nil
	end
	local done = if type(count) == "number" and count == count
		then math.max(0, math.floor(count))
		else 0
	return {
		text = current.text,
		picture = current.picture,
		progress = if current.counts ~= nil
			then `{math.min(done, current.goal)} / {current.goal}`
			else nil,
		reward = `+{current.coins}`,
	}
end

return table.freeze(GuideViewRules)
