--!nocheck
-- WindowFit (issue 2310, switch windowFit): windows from Derek's phone test, with hudQuick and hudPolish on as dev
-- has them. Check in (its X on the band, the "%" beside each crate picture), Settings (its two picture tabs inside
-- the band, no coins in the band), Helpers and the Shop (coins in the band: coins are spent there), all in the middle
-- of the room under the top bar.
local h = ...

local function on()
	h.hud(true)
	h.flag("hudQuick", true)
	h.flag("hudPolish", true)
	h.flag("windowFit", true)
	h.flag("coinBand", true)
	h.UI.setCoins(12400)
end

return {
	scenes = {
		{
			"WindowFitCheckin",
			function()
				on()
				h.flag("checkinCard", true)
				h.flag("checkinBest", true)
				h.flag("oddsCorner", true)
				h.UI.setCheckin(1, 0, true)
				h.UI.open("Checkin")
			end,
		},
		{
			"WindowFitHelpers",
			function()
				on()
				h.flag("helpersWindow", true)
				h.flag("workers", true)
				h.UI.open("Helpers")
			end,
		},
		{
			"WindowFitSettings",
			function()
				on()
				h.flag("settingsCard", true)
				h.flag("profile", true)
				h.UI.open("Settings")
			end,
		},
	},
}
