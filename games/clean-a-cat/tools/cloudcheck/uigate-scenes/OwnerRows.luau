--!nocheck
-- OwnerRows (issues 3385 and 3386): the Settings card as the game owner sees it, with Owner mode and Spectate rows, the
-- Owner mode list open, then the Spectate bar. Other players never see these rows (no OwnerAccount attribute).
local h = ...

local function settingsCard()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Settings")
end

local function open()
	h.flag("settingsCard", true)
	h.flag("settingsDropdowns", true)
	h.flag("ownerMode", true)
	h.flag("ownerSpectate", true)
	game:GetService("Players").LocalPlayer:SetAttribute("OwnerAccount", true)
	h.UI.showSettings({
		music = 1,
		sounds = 1,
		lessShake = false,
		lessSparkle = false,
		hudSize = "normal",
		rareShouts = true,
	})
	h.UI.open("Settings")
end

return {
	scenes = {
		{
			"OwnerRows",
			function()
				open()
			end,
		},
		{
			"OwnerModeList",
			function()
				open()
				settingsCard().showDropList("ownerMode", true)
			end,
		},
		{
			"SpectateBar",
			function()
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.SpectateBar")
					.show("Whiskers123")
			end,
		},
	},
	close = function()
		settingsCard().showDropList("ownerMode", false)
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.SpectateBar").show(nil)
		game:GetService("Players").LocalPlayer:SetAttribute("OwnerAccount", nil)
	end,
}
