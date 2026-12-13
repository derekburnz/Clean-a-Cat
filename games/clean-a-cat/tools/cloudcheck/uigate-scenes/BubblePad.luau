--!nocheck
-- BubblePad (issue 3015, switch bubblePad): Suds's help bubble on a gamepad shows the controller's X on its mint
-- button and B by its X; the scene fails (a script error) when either letter is missing, and the gate checks the
-- letters stay on the card and clear of the words at every size. On mouse and touch the letters never show.
local h = ...

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function letter(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local found = gui:FindFirstChild(name, true)
	return found ~= nil and found.Visible
end

return {
	scenes = {
		{
			"BubblePad",
			function()
				h.hud(true)
				h.flag("sudsBubble", true)
				h.flag("bubblePad", true)
				gamepad(true)
				local BubbleRules = h.UIShim.require("ReplicatedStorage.Shared.BubbleRules")
				h.UI.showBubble(BubbleRules.get("longBuild"))
				h.UIShim.advance(1)
				if not (letter("PadPress") and letter("PadClose")) then
					error("bubblePad: the gamepad's X and B letters do not show on the bubble", 0)
				end
			end,
		},
		{
			"BubblePadTouch",
			function()
				h.hud(true)
				h.flag("sudsBubble", true)
				h.flag("bubblePad", true)
				gamepad(false)
				local BubbleRules = h.UIShim.require("ReplicatedStorage.Shared.BubbleRules")
				h.UI.showBubble(BubbleRules.get("longBuild"))
				h.UIShim.advance(1)
				if letter("PadPress") or letter("PadClose") then
					error("bubblePad: the gamepad letters show without a gamepad", 0)
				end
			end,
		},
	},
	close = function()
		gamepad(false)
		h.UI.hideBubble()
	end,
}
