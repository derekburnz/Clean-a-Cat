--!nocheck
-- WindowTabRow (issue 2551, switch windowTabRow): the window tabs in their own labelled row under the title band, with
-- hudQuick, hudPolish and windowFit on as dev has them. Pets (Index, Pets, Looks), Settings (Settings, Profile) and
-- the Shop (Shop, Supplies)
-- and Check in (Daily, Advent with its red "!").
local h = ...

local function on()
	h.hud(true)
	h.flag("hudQuick", true)
	h.flag("hudPolish", true)
	h.flag("windowFit", true)
	h.flag("coinBand", true)
	h.flag("windowTabRow", true)
	h.UI.setCoins(12400)
end

return {
	scenes = {
		{
			"WindowTabRowPets",
			function()
				on()
				h.flag("petsWindow", true)
				h.flag("cosmeticsMenu", true)
				h.UI.setPets({
					{ id = 1, kind = "Clover", star = 1, slot = "player" },
					{ id = 2, kind = "Ooze", star = 1 },
				}, { Jo = true })
				h.UI.open("Pets")
			end,
		},
		{
			"WindowTabRowSettings",
			function()
				on()
				h.flag("settingsCard", true)
				h.flag("profile", true)
				h.UI.open("Settings")
			end,
		},
		{
			-- Derek's check in picture: the Daily and Advent tabs in their row, the Advent tab's red "!" while
			-- today's door waits
			"WindowTabRowCheckin",
			function()
				on()
				h.flag("checkinCard", true)
				h.flag("christmasEvent", true)
				h.flag("advent", true)
				h.UI.setCheckin(1, 0, true)
				local AdventRules = h.UIShim.require("ReplicatedStorage.Shared.AdventRules")
				local at = os.time({ year = 2026, month = 12, day = 9, hour = 12 })
				h.UI.setAdvent(
					true,
					true,
					{ doors = AdventRules.doors({}, at, true), nextText = "" }
				)
				h.UI.open("Checkin")
			end,
		},
		{
			"WindowTabRowShop",
			function()
				on()
				h.UI.open("Shop")
			end,
		},
	},
	close = function()
		h.flag("windowTabRow", false)
		h.flag("hudQuick", false)
		h.flag("hudPolish", false)
		h.flag("windowFit", false)
		h.flag("coinBand", false)
		h.flag("petsWindow", false)
		h.flag("cosmeticsMenu", false)
		h.flag("settingsCard", false)
		h.flag("profile", false)
		h.flag("checkinCard", false)
		h.flag("christmasEvent", false)
		h.flag("advent", false)
	end,
}
