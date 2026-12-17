--!nocheck
-- PauseSummary (issue 2539): the full screen summary behind Roblox's Escape menu with every row filled (window cats'
-- tips while away, tomorrow's gift, gift days, the next quest) and this visit's coins. At phone sizes the cards make
-- way for the top coin pill and the bottom chips (issue 2721). `close` hides it and empties it again.
local h = ...

return {
	scenes = {
		{
			"PauseSummaryFull",
			function()
				h.flag("pauseSummary", true)
				local Rules = h.UIShim.require("ReplicatedStorage.Shared.PauseSummaryRules")
				local rows = Rules.rows({
					windowCats = 4,
					checkin = true,
					ready = nil,
					days = 2,
					quests = {
						{
							id = "wash5",
							text = "Wash 5 cats",
							goal = 5,
							progress = 2,
							done = false,
						},
					},
				})
				h.UI.setPauseSummary("+1,284", rows)
				h.UI.showPauseSummary(true)
			end,
		},
	},
	close = function()
		h.UI.showPauseSummary(false)
		h.UI.setPauseSummary(nil, {})
		h.flag("pauseSummary", false)
	end,
}
