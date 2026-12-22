--!nocheck
-- PetsOut (issue 3861): a pet out on an expedition is away in the Pets window, as the server counts it
-- (PetService.petsAway). Four Clover and the only Dragon, one Clover and the Dragon out: the Dragon's tile says
-- "Out", Equip Best leaves the Dragon alone, and with a second Clover out Fuse all is not offered.
-- Each scene fails (a script error) when the window still treats such a pet as at home.
local h = ...

local FLAGS = {
	"pets",
	"petsWindow",
	"petsTidy",
	"equipBest",
	"equipBestBatch",
	"bestAlways",
	"crateMenu",
	"petsRead",
	"fuseShow",
	"windowFit",
	"coinBand",
	"windowClear",
	"windowRoom",
	"windowCentre",
	"tabRowStill", -- without it an open window never grows back from a smaller scale it had for a moment
	"fuseAll",
}
local moves = nil
local listening = false

local function own(name, class)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui.HUD.Root.Pets:GetDescendants() do
		if piece.Name == name and piece:IsA(class) then
			return piece
		end
	end
	return nil
end

local function open(out)
	h.hud(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.UI.setPetsAway({})
	h.UI.setPetsOut(out)
	h.UI.setPets({
		{ id = 1, kind = "Clover", star = 1, slot = "player" },
		{ id = 2, kind = "Clover", star = 1 },
		{ id = 3, kind = "Clover", star = 1 },
		{ id = 4, kind = "Clover", star = 1 },
		{ id = 5, kind = "Dragon", star = 2 },
	}, {}, false)
	h.UI.open("Pets")
	h.UIShim.advance(1)
end

return {
	scenes = {
		{
			"PetsOut",
			function()
				open({ [4] = true, [5] = true })
				local plate = own("Asleep", "TextLabel")
				if plate == nil or not string.find(plate.Text, "Out", 1, true) then
					error("petsOut: no Out plate on a pet that is on an expedition", 0)
				end
				local fuse = own("FuseAll", "TextButton")
				if fuse == nil or not fuse.Visible then
					error("petsOut: three Clover at home, but Fuse all does not show", 0)
				end
				if not listening then
					listening = true
					h.UI.onPetEquipBest(function(list)
						moves = list
					end)
				end
				moves = nil
				h.UIShim.fire(h.UIShim.eventOf(own("EquipBest", "TextButton"), "Activated"))
				for _, move in moves or {} do
					if move.id == 4 or move.id == 5 then
						error(
							`petsOut: Equip Best sends pet {move.id}, which is on an expedition`,
							0
						)
					end
				end
			end,
		},
		{
			"PetsOutFuse",
			function()
				open({ [3] = true, [4] = true })
				local fuse = own("FuseAll", "TextButton")
				if fuse and fuse.Visible then
					error("petsOut: Fuse all counts pets that are on an expedition", 0)
				end
			end,
		},
		{
			-- one tile a pet (petSingles): only the two that are out carry the plate, not their twins at home
			"PetsOutSingles",
			function()
				h.flag("petSingles", true)
				open({ [3] = true, [4] = true })
				local plates = 0
				for _, piece in
					game:GetService("Players").LocalPlayer
						:FindFirstChildOfClass("PlayerGui").HUD.Root.Pets
						:GetDescendants()
				do
					if piece.Name == "Asleep" then
						plates += 1
					end
				end
				if plates ~= 2 then
					error(`petsOut: {plates} tiles say Out, not the 2 pets that are out`, 0)
				end
			end,
		},
	},
	close = function()
		h.UI.setPetsOut({})
	end,
}
