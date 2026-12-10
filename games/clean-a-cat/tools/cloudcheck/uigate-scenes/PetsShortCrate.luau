--!nocheck
-- PetsShortCrate (issue 2730): the Pets window as dev has it (tidy, Equip Best, breakdown, slot pictures, the crates
-- row) with a crate held and Midas, two Ooze and Clover, on the shortest phone (a06, 705 x 338). Clover's perk line
-- "+16% helper coins" was cut with "..." and the window's X covered the coin pill there, in a scene without petsRead
-- and the window switches; with them on, as on dev and live, the line says "+16% helper" and the X has the band.
-- PetsShortCrateBig is the same with windowBig on.
local h = ...

local function open(big)
	h.hud(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"pets",
			"petsWindow",
			"petsTidy",
			"equipBest",
			"petBreakdown",
			"slotPics",
			"crateMenu",
			"crateBuyRow",
			"petsRead",
			"windowFit",
			"coinBand",
			"windowClear",
			"windowRoom",
			"windowCentre",
		}
	do
		h.flag(name, true)
	end
	h.UI.setPets({
		{ id = 1, kind = "Midas", star = 1 },
		{ id = 2, kind = "Ooze", star = 1 },
		{ id = 3, kind = "Ooze", star = 1 },
		{ id = 4, kind = "Clover", star = 1 },
	}, {}, false)
	h.UI.setPetCrates("normal", 2)
	h.flag("windowBig", big)
	h.UI.open("Pets")
end

return {
	scenes = {
		{
			"PetsShortCrate",
			function()
				open(false)
			end,
		},
		{
			"PetsShortCrateBig",
			function()
				open(true)
			end,
		},
	},
	close = function()
		h.UI.setPetCrates(nil, 0)
		h.flag("windowBig", false)
	end,
}
