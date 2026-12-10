--!nocheck
-- CratesTidy (issue 2712, Derek 2026-12-09: "crates menu ui is a bit cluttered/has stuff overlapping"): the Crates
-- window during the Snow event with every card's luck counter (three perk lines each, which ran under the pets on a
-- phone held sideways) and four cards that fit side by side; then the Pets window with no crate held (petsRoomy:
-- no crates row) and the player's slot holding two pets, its rows' right edge clear of the list's scroll bar.
local h = ...

local SHELF = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"snowCrate",
}

return {
	scenes = {
		{
			"CratesTidyShelf",
			function()
				for _, name in SHELF do
					h.flag(name, true)
				end
				local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
				h.UI.setCrateShelf(
					CrateShelfRules.cards({
						counts = { normal = 12, garden = 0, good = 2 },
						owned = { Clover = true, Sprout = true, Page = true },
						luck = { normal = 9, garden = 10, good = 10, snow = 3 },
						canBuy = true,
						types = true,
						kinds = true,
						snowEvent = true,
						isOn = function()
							return true
						end,
					}),
					true
				)
			end,
		},
		{
			"CratesTidyPetsNoRow",
			function()
				for _, name in
					{
						"petsWindow",
						"petLines",
						"petSingles",
						"petBreakdown",
						"petPerks",
						"crateMenu",
					}
				do
					h.flag(name, true)
				end
				h.flag("crateBuyRow", true)
				h.flag("petsRoomy", true)
				h.UI.setPets({
					{ id = 1, kind = "Solstice", star = 2, slot = "player" },
					{ id = 2, kind = "Ooze", star = 1, slot = "player2" },
					{ id = 3, kind = "Ooze", star = 1 },
					{ id = 4, kind = "Lotus", star = 1, slot = "Jo1" },
				}, { Jo = true }, true)
				h.UI.setPetCrates("normal", 0)
				h.UI.open("Pets")
			end,
		},
	},
	close = function()
		h.UI.close("CrateShelf")
		h.UI.setPetCrates(nil, 0)
		for _, name in SHELF do
			h.flag(name, false)
		end
		h.flag("crateBuyRow", false)
		h.flag("petsRoomy", false)
	end,
}
