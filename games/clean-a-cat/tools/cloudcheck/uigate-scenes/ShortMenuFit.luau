--!nocheck
-- ShortMenuFit (issue 2744, switch shortMenuFit): the tallest Settings (every row, Send feedback and Reset my game)
-- with the grid and dropdowns, and the CatPass with its info row and the paid track for sale, each with the switch
-- on. On the shortest phone (a06, 705 x 338, in dev's state) Settings ran 11 to 22 px past the bottom and the CatPass
-- cut its Paid row; with the switch Settings' rows scroll above the buttons and the CatPass fits both rows.
local h = ...

local function catPassState(points, owned, paidOn, daysLeft)
	return {
		season = 1,
		daysLeft = daysLeft,
		points = points,
		level = points // 100,
		inLevel = points % 100,
		free = { ["1"] = true },
		paid = if owned then { ["1"] = true, ["2"] = true } else {},
		owned = owned,
		paidOn = paidOn,
	}
end

return {
	scenes = {
		{
			"ShortMenuFitSettings",
			function()
				h.flag("shortMenuFit", true)
				h.flag("settingsCard", true)
				h.flag("feedback", true)
				h.flag("menuContrast3", true)
				h.flag("settingsGrid", true)
				h.flag("settingsDropdowns", true)
				h.UI.setFeedback(true, 1, 3)
				h.UI.setCanReset(true)
				h.UI.setVisitors(true)
				h.UI.open("Settings")
			end,
		},
		{
			"ShortMenuFitCatPass",
			function()
				h.flag("shortMenuFit", true)
				h.flag("catPass", true)
				h.flag("catPassPaid", true)
				h.flag("passLayout", true)
				h.flag("catPassInfo", true)
				h.UI.setCatPass(catPassState(340, false, true, 23), 199, true)
				h.UI.open("CatPass")
			end,
		},
	},
}
