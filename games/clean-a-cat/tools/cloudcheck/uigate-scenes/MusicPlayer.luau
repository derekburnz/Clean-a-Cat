--!nocheck
-- MusicPlayer (issue 2514, switch musicPlayer): the Settings card's Songs row (shuffle, song list, skip) with a
-- Christmas song playing, and the song list open over the card.
local h = ...

local function settingsCard()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Settings")
end

local VIEW = {
	track = "xmasWish",
	shuffle = true,
	tracks = {
		{ id = "spaMusicA", name = "Warm Bubbles", kind = "spa" },
		{ id = "spaMusicB", name = "Fluff and Fold", kind = "spa" },
		{ id = "xmasBells", name = "Jingle Bells", kind = "xmas" },
		{ id = "xmasHalls", name = "Deck the Halls", kind = "xmas" },
		{ id = "xmasWish", name = "Merry Christmas", kind = "xmas" },
		{ id = "xmasNight", name = "Silent Night", kind = "xmas" },
	},
}

local function open(listOpen: boolean)
	h.flag("settingsCard", true)
	h.flag("musicPlayer", true)
	h.UI.showSettings({
		music = 1,
		sounds = 1,
		lessShake = false,
		lessSparkle = false,
		hudSize = "normal",
		rareShouts = true,
	})
	settingsCard().setMusic(VIEW)
	h.UI.open("Settings")
	settingsCard().showSongList(listOpen)
end

return {
	scenes = {
		{
			"SettingsSongs",
			function()
				open(false)
			end,
		},
		{
			"SettingsSongList",
			function()
				open(true)
			end,
		},
	},
	close = function()
		settingsCard().showSongList(false)
		settingsCard().setMusic(nil)
	end,
}
