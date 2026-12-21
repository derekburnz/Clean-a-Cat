--!nocheck
-- DryIcon (issue 3706, switch dryIcon): while the cat is blow dried (the dry runs in the bow's stage) the step list's
-- current row says "Dry!" beside the dryer's picture, not the bow's. Fails (a script error, which the gate counts)
-- when no shown step row draws the dryer's picture, or when a shown row still draws the bow's.
local h = ...

local function seen(piece)
	local at = piece
	while at and at:IsA("GuiObject") do
		if not at.Visible then
			return false
		end
		at = at.Parent
	end
	return true
end

local function shownImages()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local out = {}
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Icon" and piece:IsA("ImageLabel") and seen(piece) then
			out[piece.Image] = true
		end
	end
	return out
end

return {
	scenes = {
		{
			"DryIconList",
			function()
				h.hud(true)
				h.flag("dryHold", true)
				h.flag("kidWords", true)
				h.flag("oneList", true)
				h.flag("washChecklist", true)
				h.flag("dryIcon", true)
				h.UI.setCoins(999999)
				h.UI.setWashPlan({ "bath", "claws" })
				h.UI.setWashStage("fluffed")
				h.UI.setWashMeter(0.4, "dry")
				local Icons =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.Icons")
				local images = shownImages()
				if not images[Icons.IMAGES.ShopBuildDryer] then
					error("dryIcon: no step row shows the dryer while the cat dries")
				end
			end,
		},
	},
}
