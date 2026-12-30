--!nocheck
-- MenuFrameOff (issue 3561, Review-QA's two should-fixes on PR 3560): with switch menuFrame off a window gets none of
-- the frame's pieces (MenuFrameOffBare: no side pictures, lines or panel in the Settings window), and a window placed
-- while the switch was on shows its round badge and its left title again once the switch is off and it opens again
-- (MenuFrameOffAgain). Each fails (a script error) when a piece is there or the badge stays hidden. Left out where the
-- size pins menuFrame on (dev's state): the switch cannot go off there.
local h = ...

local function pinned()
	return game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_menuFrame") == true
end

-- the open Settings window's band, card and badge
local function settings()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, band in gui:GetDescendants() do
		if band.Name == "Band" and band:IsA("Frame") then
			local layer = band.Parent
			while layer and layer.Name ~= "Settings" do
				layer = layer.Parent
			end
			local card = band.Parent
			while card and card.Name ~= "Card" do
				card = card.Parent
			end
			if
				layer
				and layer:IsA("GuiObject")
				and layer.Visible
				and card
				and card.Name == "Card"
			then
				return band, card, card:FindFirstChild("Badge")
			end
		end
	end
	error("MenuFrameOff: no open Settings window", 0)
end

return {
	scenes = {
		{
			"MenuFrameOffBare",
			function()
				if pinned() then
					return
				end
				h.hud(true)
				h.flag("menuFrame", false)
				h.UI.open("Settings")
				h.UIShim.advance(1)
				local band, card = settings()
				for _, name in { "CrestIconL", "CrestIconR", "CrestLineL", "CrestLineR" } do
					if band:FindFirstChild(name) then
						error(`MenuFrameOff: {name} built with menuFrame off`, 0)
					end
				end
				if card:FindFirstChild("Panel") then
					error("MenuFrameOff: the body panel built with menuFrame off", 0)
				end
			end,
		},
		{
			"MenuFrameOffAgain",
			function()
				if pinned() then
					return
				end
				h.hud(true)
				h.flag("menuFrame", true)
				h.UI.open("Settings")
				h.UIShim.advance(1)
				local band, card, badge = settings()
				assert(
					band:FindFirstChild("CrestIconL"),
					"MenuFrameOff: no side pictures with menuFrame on"
				)
				h.UI.closeAll()
				h.UIShim.advance(1)
				h.flag("menuFrame", false)
				h.UI.open("Settings")
				h.UIShim.advance(1)
				if badge and not badge.Visible then
					error("MenuFrameOff: the badge stays hidden after menuFrame went off", 0)
				end
				for _, name in { "CrestIconL", "CrestIconR", "CrestLineL", "CrestLineR" } do
					local piece = band:FindFirstChild(name)
					if piece and piece.Visible then
						error(`MenuFrameOff: {name} still shows after menuFrame went off`, 0)
					end
				end
				local panel = card:FindFirstChild("Panel")
				if panel and panel.Visible then
					error("MenuFrameOff: the body panel still shows after menuFrame went off", 0)
				end
			end,
		},
	},
	close = function()
		h.flag("menuFrame", false)
	end,
}
