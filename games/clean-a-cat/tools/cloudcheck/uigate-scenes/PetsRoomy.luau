--!nocheck
-- PetsRoomy (issue 2726, switch petsRoomy): the Pets window as dev has it (tidy, Equip Best, breakdown, slot
-- pictures, the crates row with none held) with the heading words, the "Now:" line and the empty crates row gone.
-- With a crate held the window is as before (the a06 size already warns there with these pets, issue 2730).
local h = ...

local function open(crates)
	h.hud(true)
	h.flag("pets", true)
	h.flag("petsWindow", true)
	h.flag("petsTidy", true)
	h.flag("equipBest", true)
	h.flag("petBreakdown", true)
	h.flag("slotPics", true)
	h.flag("crateMenu", true)
	h.flag("crateBuyRow", true)
	h.flag("petsRoomy", true)
	h.UI.setPets({
		{ id = 1, kind = "Midas", star = 1 },
		{ id = 2, kind = "Ooze", star = 1 },
		{ id = 3, kind = "Ooze", star = 1 },
		{ id = 4, kind = "Clover", star = 1 },
	}, {}, false)
	h.UI.setPetCrates("normal", crates)
	h.UI.open("Pets")
end

return {
	scenes = {
		{
			"PetsRoomy",
			function()
				open(0)
			end,
		},
	},
	close = function()
		if game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_petsRoomy") then
			h.UI.setPetCrates(nil, 0)
		end
		h.flag("petsRoomy", false)
	end,
}
