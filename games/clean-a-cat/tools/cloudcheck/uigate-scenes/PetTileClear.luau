--!nocheck
-- PetTileClear (issue 3873, switches petTileClear and petTrim; Derek 2026-12-22: "fuse showing overtop of buffs",
-- "this pet said +0% money which looks bugged"): the Pets window with dev's pet switches, a winter event running, three
-- Jester (Fuse shows), a King (all five buffs), an Icicle (a Snow pet, whose tips are bells now) and a Clover.
-- Fails (a script error) when a Fuse button covers a line of its tile, a line leaves its tile, any line reads "+0%",
-- or the Icicle does not say bells. PetTileClearFull has three Queens in their place: Fuse under
-- all five buffs, the tallest tile there is.
local h = ...

local FLAGS = {
	"pets",
	"petsWindow",
	"petsTidy",
	"petSingles",
	"equipBest",
	"petBreakdown",
	"petOneLine",
	"petPerks",
	"bigSteps",
	"rarityLadder",
	"bonusPics",
	"slotPics",
	"petsRead",
	"petFit",
	"fuseShow",
	"fuseSoft",
	"fuseAll",
	"petTileClear",
	"windowFit",
	"coinBand",
	"windowClear",
	"windowRoom",
	"windowCentre",
	"snowCrate",
	"christmasEvent",
}

local ChristmasRules = h.UIShim.require("ReplicatedStorage.Shared.ChristmasRules")

local function check(tile)
	local stack = tile:FindFirstChild("Stack")
	local fuse = tile:FindFirstChild("Fuse", true)
	local tileEnd = tile.AbsolutePosition.Y + tile.AbsoluteSize.Y
	local seen = {}
	for _, line in stack:GetDescendants() do
		if
			line:IsA("TextLabel") and (line.Name == "Gives" or string.match(line.Name, "^Also%d$"))
		then
			local bottom = line.AbsolutePosition.Y + line.AbsoluteSize.Y
			table.insert(seen, line.Text)
			if string.find(line.Text, "+0%", 1, true) then
				error(`PetTileClear: {tile.Name} says "{line.Text}"`, 0)
			end
			local left = line.AbsolutePosition.X
			if
				left < tile.AbsolutePosition.X - 0.5
				or left + line.AbsoluteSize.X
					> tile.AbsolutePosition.X + tile.AbsoluteSize.X + 0.5
			then
				error(`PetTileClear: {tile.Name}'s "{line.Text}" runs past its tile's side`, 0)
			end
			if bottom > tileEnd + 0.5 then
				error(`PetTileClear: {tile.Name}'s "{line.Text}" leaves its tile`, 0)
			end
			-- under the lines, or (fuseCalm, issue 5339) over them in the tile's corner
			local over = fuse
				and fuse.AbsolutePosition.Y + fuse.AbsoluteSize.Y
					<= line.AbsolutePosition.Y + 0.5
			if fuse and not over and bottom > fuse.AbsolutePosition.Y + 0.5 then
				error(
					`PetTileClear: Fuse covers {tile.Name}'s "{line.Text}" ({bottom} under {fuse.AbsolutePosition.Y})`,
					0
				)
			end
		end
	end
	-- two lines beside a Legendary's five: Fuse stands under its own lines, in the list's view with no scroll (three
	-- quarters of it: a06dev is 5 px too short for a two line tile with its picture at 44 px)
	local view = tile.Parent
	if fuse and #seen <= 2 then
		local shown = view.AbsolutePosition.Y + view.AbsoluteSize.Y - fuse.AbsolutePosition.Y
		if shown < 0.75 * fuse.AbsoluteSize.Y then
			error(`PetTileClear: only {shown} px of Fuse are in the list's view`, 0)
		end
	end
	return seen, fuse ~= nil
end

local function open(kind)
	h.hud(true)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	h.flag("petTrim", true)
	h.UI.closeAll()
	-- the gate's clock stands at 1 November: a day into the event while the window draws
	local was = os.time
	os.time = function()
		return ChristmasRules.START + 86400
	end
	local ok, problem = pcall(function()
		h.UI.setPets({
			{ id = 1, kind = kind, star = 1 },
			{ id = 2, kind = kind, star = 1 },
			{ id = 3, kind = kind, star = 1 },
			{ id = 4, kind = "King", star = 1 },
			{ id = 5, kind = "Icicle", star = 1, slot = "player" },
			{ id = 6, kind = "Clover", star = 1 },
		}, {}, false)
		h.UI.setPetCrates("normal", 0)
		h.UI.open("Pets")
		h.UIShim.advance(1.2)
		local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local tiles, fuses, bells = 0, 0, false
		for _, piece in gui:GetDescendants() do
			if
				string.match(piece.Name, "^Pet%d+$")
				and piece:IsA("GuiObject")
				and piece:FindFirstChild("Stack")
			then
				local seen, fuse = check(piece)
				tiles += 1
				fuses += if fuse then 1 else 0
				local name = piece.Stack:FindFirstChild("Name")
				if name and name.Text == "Icicle" then
					bells = string.match(seen[1] or "", "^%+20%%") ~= nil -- "+20% bells", or "+20%" beside its bell
				end
			end
		end
		-- (bellsGone, issue 4744) with the event taken out, as in dev, a Snow pet says its tips
		if tiles ~= 6 or fuses ~= 1 or bells == ChristmasRules.gone() then
			error(`PetTileClear: {tiles} tiles, {fuses} Fuse buttons, bells {bells}`, 0)
		end
	end)
	os.time = was
	if not ok then
		error(problem, 0)
	end
end

return {
	scenes = {
		{
			"PetTileClear",
			function()
				open("Jester")
			end,
		},
		{
			"PetTileClearFull",
			function()
				open("Queen")
			end,
		},
	},
	close = function()
		h.UI.setPets({}, {}, false)
	end,
}
