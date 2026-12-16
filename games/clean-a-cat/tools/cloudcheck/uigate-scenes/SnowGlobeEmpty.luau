--!nocheck
-- SnowGlobeEmpty (issue 3253): the Snow Globe before any roll (no results under the shards), where the three roll
-- cards sat flush with the top of their list and lost their outline there on tablets and desktop.
local h = ...

return {
	scenes = {
		{
			"SnowGlobeEmpty",
			function()
				h.flag("christmasEvent", true)
				h.flag("eventGacha", true)
				h.allButtons(true)
				h.UI.setWashStage(nil)
				local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
				h.UI.setGacha(true, {
					bells = "1,240",
					sure = GachaViewRules.sureText(7),
					shards = "0",
					rolls = GachaViewRules.rolls(500, { [1] = 49, [5] = 229, [10] = 449 }),
					featured = GachaViewRules.featured({}, 0),
					results = {},
				})
				h.UI.open("SnowGlobe")
			end,
		},
	},
	close = function()
		h.UI.close("SnowGlobe")
		h.flag("eventGacha", false)
		h.flag("christmasEvent", false)
	end,
}
