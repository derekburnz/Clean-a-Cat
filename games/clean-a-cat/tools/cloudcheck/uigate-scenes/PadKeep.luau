--!nocheck
-- PadKeep (issues 3294 and 3295, switches padKeep and padGuides; controller run 3259). On a gamepad:
--   PadKeepRedraw: the Shop's selected button is destroyed, as a tab press or a grid rebuild does; the window must
--     select one of its buttons again within a moment (before, the ring was gone and the D-pad dead).
--   PadKeepRecap: the recap card selects Next cat as it shows, with no select button first.
--   PadGuidesDrop: the Drop pill wears Y's picture over the full HUD while a cat is carried.
-- Each fails (an error, which the gate counts) when its point does not hold.
local h = ...

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function find(root, name)
	for _, item in root:GetDescendants() do
		if item.Name == name then
			return item
		end
	end
	return nil
end

return {
	scenes = {
		{
			"PadKeepRedraw",
			function()
				h.hud(true)
				h.flag("gamepadNav", true)
				h.flag("padKeep", true)
				h.flag("passes", true)
				gamepad(true)
				local GuiService = game:GetService("GuiService")
				local nav =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GamepadNav")
				local ShopViewRules = h.UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
				local prices =
					{ DoubleCoins = 199, SecondBuilder = 299, GoldenSponge = 99, Lou = 249 }
				h.UI.setShop(ShopViewRules.cards(function(key)
					return prices[key]
				end, function(key)
					return key == "Lou"
				end))
				h.UI.open("Shop")
				h.UIShim.advance(0.4)
				local frame = nav.openWindow()
				local first = GuiService.SelectedObject
				if frame == nil or first == nil or not first:IsDescendantOf(frame) then
					error("PadKeepRedraw: the Shop opened with nothing selected")
				end
				first:Destroy()
				h.UIShim.advance(0.5)
				local now = GuiService.SelectedObject
				if now == nil or now == first or not now:IsDescendantOf(frame) then
					error(
						"PadKeepRedraw: the selection died with its button and the window took none back"
					)
				end
				-- the Shop's one page (issue 4752) keeps a card whose content did not change, so the card that lost its
				-- "i" here is taken away: the next scene to set the Shop's cards gets it whole (PadPopsInfo looks for it)
				h.UI.setShop({})
				h.UI.closeAll()
				h.UIShim.advance(0.2)
			end,
		},
		{
			"PadKeepRecap",
			function()
				h.flag("gamepadNav", true)
				h.flag("padKeep", true)
				gamepad(true)
				h.recap(true)
				h.UIShim.advance(3)
				local GuiService = game:GetService("GuiService")
				local selected = GuiService.SelectedObject
				if selected == nil or selected.Name ~= "NextCat" then
					error(
						`PadKeepRecap: Next cat not selected (got {if selected
							then selected.Name
							else "nothing"})`
					)
				end
			end,
		},
		{
			"PadGuidesDrop",
			function()
				h.flag("dropButton", true)
				h.flag("padGuides", true)
				gamepad(true)
				h.allButtons(true)
				h.UI.setDrop(true)
				h.UIShim.advance(0.2)
				local playerGui = game:GetService("Players").LocalPlayer.PlayerGui
				local bar = playerGui:FindFirstChild("DropBar")
				local key = bar and find(bar, "PadKey")
				if key == nil or not key.Visible then
					error("PadGuidesDrop: the Drop pill shows no Y picture on a gamepad")
				end
			end,
		},
	},
	close = function()
		gamepad(false)
		game:GetService("GuiService").SelectedObject = nil
		h.UI.setDrop(false)
	end,
}
