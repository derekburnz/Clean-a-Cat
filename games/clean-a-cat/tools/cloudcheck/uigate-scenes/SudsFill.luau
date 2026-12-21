--!nocheck
-- SudsFill (issue 3706, switch sudsFill): the opening's "Meet Suds!" card with no big empty space under his line.
-- Fails when the card's button stands more than two rows' height under his line.
local h = ...

local function shownIn(piece, root)
	local up = piece
	while up and up ~= root do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		if up:IsA("ScreenGui") and not up.Enabled then
			return false
		end
		up = up.Parent
	end
	return true
end

local function find(name)
	local root = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in root:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and shownIn(piece, root) then
			return piece
		end
	end
	return nil
end

return {
	scenes = {
		{
			"SudsFill",
			function()
				h.flag("recapCard", true)
				h.flag("sudsFill", true)
				h.hud(true)
				h.UI.setCoins(0)
				h.UI.showRecap({
					cat = "Suds",
					rarity = "Common",
					coins = 0,
					tip = 0,
					bonus = 0,
					stars = 3,
					isNew = false,
					full = true,
					mascot = true,
				})
				h.UIShim.advance(1.5)
				local line, button = find("Welcome"), find("NextCat")
				if not line or not button then
					error("sudsFill: no line or no button on Suds's card")
				end
				local gap = button.AbsolutePosition.Y
					- (line.AbsolutePosition.Y + line.AbsoluteSize.Y)
				if gap > 2 * button.AbsoluteSize.Y then
					error(string.format("sudsFill: %.0f px of empty card under Suds's line", gap))
				end
			end,
		},
	},
}
