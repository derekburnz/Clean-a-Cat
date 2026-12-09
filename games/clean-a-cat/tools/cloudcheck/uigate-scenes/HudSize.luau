--!nocheck
-- HudSize (issue 2216, switch hudSize): the quick menu at Small and Large, and the Settings card's HUD size row.
local h = ...

local function hudSize()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HudSize")
end

return {
	scenes = {
		-- (hudSize, issue 2216) the quick menu at Small and Large: Small never under the 44 px tap, Large still above the
		-- thumbstick on a short screen. SettingsHudSize: the Settings card with the HUD size row, Large picked.
		{
			"HudQuickSmall",
			function()
				h.allButtons(true)
				h.flag("hudQuick", true)
				h.flag("hudSize", true)
				h.flag("playGifts", true)
				local side =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
				side.setOffered("PlayGifts", true)
				side.setAlert("PlayGifts", true)
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.HudSize")
					.set("small")
			end,
		},
		{
			"HudQuickLarge",
			function()
				h.allButtons(true)
				h.flag("hudQuick", true)
				h.flag("hudSize", true)
				h.flag("playGifts", true)
				local side =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
				side.setOffered("PlayGifts", true)
				side.setAlert("PlayGifts", true)
				side.setNote("Checkin", "Day 3")
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.HudSize")
					.set("large")
			end,
		},
		{
			"SettingsHudSize",
			function()
				h.flag("settingsCard", true)
				h.flag("hudQuick", true)
				h.flag("hudSize", true)
				h.UI.showSettings({
					music = 1,
					sounds = 1,
					lessShake = false,
					lessSparkle = false,
					hudSize = "large",
					rareShouts = true,
				})
				h.UI.open("Settings")
			end,
		},
	},
	close = function()
		hudSize().set("normal")
	end,
}
