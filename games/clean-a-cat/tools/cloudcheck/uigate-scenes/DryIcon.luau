--!nocheck
-- DryIcon (issue 3706, switch dryIcon): while the cat is blow dried (the dry runs in the bow's stage) the step list's
-- current row says "Dry!" beside the dryer's picture, not the bow's. Fails (a script error, which the gate counts)
-- when no shown step row draws the dryer's picture, or when a shown row still draws the bow's. DryBadgeMeter (switch
-- dryBadge, issue 3736): the top wash bar's badge draws the dryer, not the water drop.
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
		{
			-- (switch dryBadge, issue 3736) the top wash bar's badge draws the dryer during the dry, not the water drop
			"DryBadgeMeter",
			function()
				h.hud(true)
				h.flag("dryHold", true)
				h.flag("washMeter", true)
				h.flag("dryBadge", true)
				h.UI.setCoins(999999)
				h.UI.setWashPlan({ "bath", "claws" })
				h.UI.setWashStage("fluffed")
				h.UI.setWashMeter(0.4, "dry")
				local Icons =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.Icons")
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local badge = {}
				for _, box in gui:GetDescendants() do
					if box.Name == "IconBox" and seen(box) then
						for _, piece in box:GetDescendants() do
							if piece:IsA("ImageLabel") then
								badge[piece.Image] = true
							end
						end
					end
				end
				if not badge[Icons.IMAGES.ShopBuildDryer] then
					error(
						"dryBadge: the wash bar's badge does not show the dryer while the cat dries"
					)
				end
				if badge[Icons.IMAGES.Wet] then
					error(
						"dryBadge: the wash bar's badge still shows the water drop while the cat dries"
					)
				end
			end,
		},
	},
	close = function()
		-- runs after every gate scene: the switch this file turns on goes back off (vault gate-scene-switch-leak)
		h.flag("dryBadge", false)
	end,
}
