--!nocheck
-- PadMenu (issue 3264, switch padMenu): on a gamepad the guide under the quick menu shows the select button's picture
-- and "Menu", and the button's first pick is a quick menu button that is no Robux offer. PadMenu fails (a script
-- error) when the guide or the pick is missing or the guide stays under an open window; the gate's checks keep it on
-- the screen and clear of the HUD at every size. PadMenuTouch: with no gamepad it never shows.
local h = ...

local Players = game:GetService("Players")

local PadMenu = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PadMenu")

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function layer()
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui:FindFirstChild("CleanACat_PadMenu")
end

local function hud()
	h.hud(true)
	h.allButtons(false)
	for _, flag in { "hudQuick", "gamepadNav", "padMenu" } do
		h.flag(flag, true)
	end
end

return {
	scenes = {
		{
			"PadMenu",
			function()
				hud()
				gamepad(true)
				h.UIShim.advance(0.5)
				PadMenu.sync()
				local made = layer()
				if made == nil or not made.Enabled then
					error("padMenu: the guide does not show over the quick menu on a gamepad", 0)
				end
				local first = PadMenu.first()
				if first == nil then
					error("padMenu: the select button has no quick menu button to pick", 0)
				end
				local says = first:GetAttribute("Says")
				if type(says) == "string" and string.find(string.lower(says), "robux", 1, true) then
					error("padMenu: the select button's first pick is a Robux offer", 0)
				end
			end,
		},
		{
			"PadMenuWindow",
			function()
				hud()
				gamepad(true)
				h.UI.open("Settings")
				h.UIShim.advance(1)
				local made = layer()
				if made ~= nil and made.Enabled then
					error("padMenu: the guide stays while a window is open", 0)
				end
			end,
		},
		{
			"PadMenuTouch",
			function()
				hud()
				gamepad(false)
				h.UIShim.advance(0.5)
				PadMenu.sync()
				local made = layer()
				if made ~= nil and made.Enabled then
					error("padMenu: the guide shows without a gamepad", 0)
				end
			end,
		},
	},
	close = function()
		gamepad(false)
		PadMenu.sync()
	end,
}
