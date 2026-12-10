--!nocheck
-- Dropdowns (issue 2716, switch settingsDropdowns): the Settings card with HUD size and Songs as dropdowns, closed,
-- then each with its list open over the card (Songs with six songs, so the list scrolls).
local h = ...

local function settingsCard()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Settings")
end

local VIEW = {
	track = "xmasWish",
	shuffle = false,
	tracks = {
		{ id = "spaMusicA", name = "Warm Bubbles", kind = "spa" },
		{ id = "spaMusicB", name = "Fluff and Fold", kind = "spa" },
		{ id = "xmasBells", name = "Jingle Bells", kind = "xmas" },
		{ id = "xmasHalls", name = "Deck the Halls", kind = "xmas" },
		{ id = "xmasWish", name = "Merry Christmas", kind = "xmas" },
		{ id = "xmasNight", name = "Silent Night", kind = "xmas" },
	},
}

local function open()
	h.flag("settingsCard", true)
	h.flag("hudQuick", true)
	h.flag("hudSize", true)
	h.flag("musicPlayer", true)
	h.flag("settingsDropdowns", true)
	h.UI.showSettings({
		music = 1,
		sounds = 1,
		lessShake = false,
		lessSparkle = false,
		hudSize = "large",
		rareShouts = true,
	})
	settingsCard().setMusic(VIEW)
	h.UI.open("Settings")
end

return {
	scenes = {
		{
			"SettingsDropdowns",
			function()
				open()
			end,
		},
		{
			"SettingsDropHudSize",
			function()
				open()
				settingsCard().showDropList("hudSize", true)
			end,
		},
		{
			"SettingsDropSongs",
			function()
				open()
				settingsCard().showSongList(true)
			end,
		},
	},
	close = function()
		settingsCard().showDropList("hudSize", false)
		settingsCard().showDropList("song", false)
		settingsCard().setMusic(nil)
	end,
}
