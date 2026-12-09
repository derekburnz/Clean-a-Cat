--!nocheck
-- Advent (issue 2337): the advent calendar in Catch a Cat Cafe's look. Before the event starts (the card says when it
-- opens and every door is shut or missed), and on 20 December with doors 12 to 19 opened and 20 ready (the strip's
-- OPEN). The usual Advent and AdventBooth scenes in uigate-scenes.luau keep the 15 December look. Scenes.close puts
-- the calendar away.
local h = ...

local function card(opened, at, startText, nextText)
	h.flag("christmasEvent", true)
	h.flag("advent", true)
	h.allButtons(true)
	local AdventRules = h.UIShim.require("ReplicatedStorage.Shared.AdventRules")
	local running = startText == nil
	local today = if running then AdventRules.today(opened, at, true) else nil
	h.UI.setAdvent(true, today ~= nil, {
		doors = AdventRules.doors(opened, at, running),
		nextText = nextText,
		startText = startText,
	})
	h.UI.open("Advent")
end

return {
	scenes = {
		{
			"AdventSoon",
			function()
				local AdventRules = h.UIShim.require("ReplicatedStorage.Shared.AdventRules")
				-- 8 December, 18:00 UTC: four days before the start
				card({}, AdventRules.DECEMBER_1 + 7 * 86400 + 18 * 3600, "Dec 12, 10:00 AM", nil)
			end,
		},
		{
			"AdventLate",
			function()
				local AdventRules = h.UIShim.require("ReplicatedStorage.Shared.AdventRules")
				card(
					{ 12, 13, 14, 15, 16, 17, 18, 19 },
					AdventRules.DECEMBER_1 + 19 * 86400 + 9 * 3600,
					nil,
					nil
				)
			end,
		},
	},
}
