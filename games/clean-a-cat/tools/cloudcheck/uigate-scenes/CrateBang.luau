--!nocheck
-- CrateBang (issue 2607, switch crateBang): two crates held, so the Pets window's crate wears a red "!" and its tab in
-- the labelled tab row (windowTabRow) shows one too.
local h = ...

return {
	scenes = {
		{
			"CrateBangPets",
			function()
				h.hud(true)
				h.flag("hudQuick", true)
				h.flag("windowFit", true)
				h.flag("windowTabRow", true)
				h.flag("petsWindow", true)
				h.flag("crateMenu", true)
				h.flag("crateBang", true)
				h.UI.setPets({
					{ id = 1, kind = "Clover", star = 1, slot = "player" },
					{ id = 2, kind = "Ooze", star = 1 },
				}, { Jo = true })
				h.UI.setPetCrates("normal", 2)
				h.UI.setSideAlert("Pets", true)
				h.UI.open("Pets")
			end,
		},
	},
	close = function()
		h.UI.setPetCrates(nil, 0)
		h.UI.setSideAlert("Pets", false)
		h.flag("crateBang", false)
		h.flag("crateMenu", false)
		h.flag("petsWindow", false)
		h.flag("windowTabRow", false)
		h.flag("windowFit", false)
		h.flag("hudQuick", false)
	end,
}
