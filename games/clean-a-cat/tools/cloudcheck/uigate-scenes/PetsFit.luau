--!nocheck
-- PetsFit (issue 3511, switch petFit; Derek 2026-12-17: "this images in pets are getting cutoff a little bit if they are
-- big models and also the circles are a little too small for that box make it a little bigger"): the Pets window as
-- dev has it with big pets (Dragon, Midas, Blaze), one in a slot. Fails (a script error, which the gate counts) when a
-- tile's round picture leaves its tile, or is smaller than without petFit. Measured 2026-12-18: phone 48 to 78 px, desktop
-- 76 to 116 design px; a06dev keeps its 44 real px floor (the tile already fills the short screen).
local h = ...

local KINDS = { "Dragon", "Midas", "Blaze", "Nebula", "Ooze", "Clover" }

local function open(fit)
	h.hud(true)
	h.flag("pets", true)
	h.flag("petsWindow", true)
	h.flag("petsTidy", true)
	h.flag("equipBest", true)
	h.flag("petBreakdown", true)
	h.flag("slotPics", true)
	h.flag("crateMenu", true)
	h.flag("petFit", fit)
	h.UI.closeAll()
	local pets = {}
	for i, kind in KINDS do
		table.insert(pets, { id = i, kind = kind, star = if i == 2 then 3 else 1 })
	end
	h.UI.setPets(pets, { 1 }, false)
	h.UI.setPetCrates("normal", 0)
	h.UI.open("Pets")
	h.UIShim.advance(1.2)
end

-- every visible tile picture in the Pets window: { pic, tile }
local function pictures()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local found = {}
	for _, piece in gui:GetDescendants() do
		if
			piece.Name == "Pic"
			and piece:IsA("GuiObject")
			and piece.Parent
			and piece.Parent.Name == "Stack"
		then
			local tile = piece.Parent.Parent
			if tile and string.match(tile.Name, "^Pet%d+$") and tile:IsA("GuiObject") then
				table.insert(found, { pic = piece, tile = tile })
			end
		end
	end
	return found
end

local before = nil -- the first tile picture's width in px with petFit off, at this size (dev sizes keep it on)

return {
	scenes = {
		{
			"PetsFitBefore",
			function()
				open(false)
				local found = pictures()
				before = if #found > 0 then found[1].pic.AbsoluteSize.X else nil
			end,
		},
		{
			"PetsFit",
			function()
				open(true)
				local found = pictures()
				for _, item in found do
					local pic, tile = item.pic, item.tile
					local p0, p1 = pic.AbsolutePosition, pic.AbsolutePosition + pic.AbsoluteSize
					local t0, t1 = tile.AbsolutePosition, tile.AbsolutePosition + tile.AbsoluteSize
					if p0.X < t0.X - 1 or p1.X > t1.X + 1 or p0.Y < t0.Y - 1 or p1.Y > t1.Y + 1 then
						error(
							`PetsFit: {tile.Name}'s picture {p0} to {p1} leaves its tile {t0} to {t1}`
						)
					end
				end
				if before and #found > 0 and found[1].pic.AbsoluteSize.X < before - 0.5 then
					error(
						`PetsFit: the picture is {found[1].pic.AbsoluteSize.X} px, smaller than {before} px without petFit`
					)
				end
			end,
		},
	},
}
