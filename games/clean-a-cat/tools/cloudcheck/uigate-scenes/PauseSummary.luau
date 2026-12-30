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
		{
			"PauseSummaryLong", -- (issue 4861) the longest rows: the helpers' and the last gift's words, a long quest
			function()
				h.flag("pauseSummary", true)
				h.flag("helperAway", true)
				h.flag("workers", true)
				local Rules = h.UIShim.require("ReplicatedStorage.Shared.PauseSummaryRules")
				local rows = Rules.rows({
					windowCats = 0,
					helperLevels = { 10, 10, 10 },
					checkin = true,
					ready = nil,
					days = 6,
					plus = true,
					week = 12,
					quests = {
						{
							id = "wash5",
							text = "Wash 2 cats at dirt level 3 or 4",
							goal = 25,
							progress = 12,
							done = false,
						},
					},
				}, function()
					return true
				end)
				assert(rows[1].key == "helpers", "no helpers row")
				h.UI.setPauseSummary("+128,400", rows)
				h.UI.showPauseSummary(true)
			end,
		},
	},
	close = function()
		h.UI.showPauseSummary(false)
		h.UI.setPauseSummary(nil, {})
		h.flag("pauseSummary", false)
		h.flag("helperAway", false)
		h.flag("workers", false)
	end,
}
