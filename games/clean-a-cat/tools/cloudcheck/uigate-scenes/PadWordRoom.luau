--!nocheck
-- PadWordRoom (issue 4431, switch padWordRoom): with a controller the X key's letter stands inside the mint button of
-- Suds' cards and the like ask, between the picture and the word. The button had no room for it, so it covered the
-- first letter of "Sure!" and "Show me". Fails when the letter touches the word or the word leaves its button.
local h = ...

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			return piece
		end
	end
	return nil
end

local function check(show)
	h.hud(true)
	for _, name in
		{
			"sudsBubble",
			"bubblePad",
			"contextAsks",
			"bubbleTitle",
			"showMePic",
			"bubblePics",
			"likeOneX",
			"padWordRoom",
		}
	do
		h.flag(name, true)
	end
	gamepad(true)
	h.UI.setWashStage(nil)
	show()
	h.UIShim.advance(1)
	local letter = find("PadPress")
	local go = letter and letter.Parent
	if not (letter and go:IsA("TextButton")) then
		error("PadWordRoom: no X letter in the mint button on a gamepad", 0)
	end
	local pad = go:FindFirstChildOfClass("UIPadding")
	local scale = go.AbsoluteSize.X / go.Size.X.Offset
	local left = go.AbsolutePosition.X + pad.PaddingLeft.Offset * scale
	local right = go.AbsolutePosition.X + go.AbsoluteSize.X
	local wordLeft = (left + right) / 2 - go.TextBounds.X / 2
	local letterRight = letter.AbsolutePosition.X + letter.AbsoluteSize.X
	if letterRight + 3 * scale > wordLeft then
		error(
			string.format(
				'PadWordRoom: the X letter ends at %.0f, "%s" starts at %.0f',
				letterRight,
				go.Text,
				wordLeft
			),
			0
		)
	end
	if wordLeft + go.TextBounds.X > right - 4 * scale then
		error(`PadWordRoom: "{go.Text}" stands on its button's edge`, 0)
	end
end

return {
	scenes = {
		{
			"PadWordRoomLike",
			function()
				check(function()
					h.UI.showLikeAsk("helper", function() end)
				end)
			end,
		},
		{
			"PadWordRoomShow",
			function()
				local rules = h.UIShim.require("ReplicatedStorage.Shared.BubbleRules")
				check(function()
					h.UI.showBubble(rules.pick({ firstCustomer = true }, {}, function(name)
						return name == rules.CONTEXT_FLAG
					end))
				end)
			end,
		},
	},
	close = function()
		gamepad(false)
		h.UI.hideBubble()
	end,
}
