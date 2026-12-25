--!nocheck
-- PadGiveUp (issue 4418, switch padGiveUp): in a wash on a controller the select button rings Give up. PadGiveUpWaits
-- fails when the pill does not show that button's picture, PadGiveUpRing when the press does not ring it, the picture
-- does not turn to A, a second press does not let go or the ring stays once the button is gone, PadGiveUpTouch when a
-- player with no controller sees the picture.
local h = ...

local GuiService = game:GetService("GuiService")

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function open(pad)
	GuiService.SelectedObject = nil
	for _, name in { "giveUp", "gamepadNav", "padMenu", "padClear", "padGiveUp" } do
		h.flag(name, true)
	end
	gamepad(pad)
	h.hud(true)
	h.UI.setGiveUp(true)
	h.UIShim.advance(1)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui:FindFirstChild("GiveUp", true)
end

local function key(b, code, what)
	local found = b:FindFirstChild("PadKey")
	local PadKey = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PadKey")
	if found == nil or found.Disc.Text ~= PadKey.letter(code) then
		error(`padGiveUp: Give up shows no {PadKey.letter(code)} {what}`, 0)
	end
end

return {
	scenes = {
		{
			"PadGiveUpWaits",
			function()
				key(open(true), Enum.KeyCode.ButtonSelect, "before the ring")
			end,
		},
		{
			"PadGiveUpRing",
			function()
				local b = open(true)
				h.UIShim.padPress(Enum.KeyCode.ButtonSelect)
				if GuiService.SelectedObject ~= b then
					error("padGiveUp: the select button does not ring Give up", 0)
				end
				h.UIShim.advance(0.2)
				key(b, Enum.KeyCode.ButtonA, "with the ring on it")
				h.UIShim.padPress(Enum.KeyCode.ButtonSelect)
				if GuiService.SelectedObject ~= nil then
					error("padGiveUp: a second press does not let go", 0)
				end
				h.UIShim.padPress(Enum.KeyCode.ButtonSelect)
				h.UI.setGiveUp(false)
				if GuiService.SelectedObject ~= nil then
					error(
						"padGiveUp: the ring stays on a hidden button, so the stick cannot walk",
						0
					)
				end
			end,
		},
		{
			"PadGiveUpTouch",
			function()
				if open(false):FindFirstChild("PadKey") ~= nil then
					error("padGiveUp: a player with no controller sees the picture", 0)
				end
			end,
		},
	},
	close = function()
		h.UI.setGiveUp(false)
		GuiService.SelectedObject = nil
		gamepad(false)
	end,
}
