--!nocheck
-- WindowTabRow (issue 2551, switch windowTabRow): the window tabs in their own labelled row under the title band, with
-- hudQuick, hudPolish and windowFit on as dev has them. Pets (Index, Pets, Looks), Settings (Settings, Profile) and
-- the Shop (Shop, Supplies).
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
			"WindowTabRowShop",
			function()
				on()
				h.UI.open("Shop")
			end,
		},
	},
	-- only this file's own switch: Scenes.close runs every file's close after every scene, so turning off a switch
	-- other scenes leave on (hudQuick, windowFit) would change the scenes after it
	close = function()
		h.flag("windowTabRow", false)
	end,
}
