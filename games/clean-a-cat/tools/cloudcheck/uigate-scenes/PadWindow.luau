--!nocheck
-- PadWindow (issue 3263, switch padWindow): on a gamepad a window's X wears B's picture and its tab row the two
-- bumpers', and a bumper opens the next tab. PadWindow fails (a script error) when a picture is missing or the bumper
-- does not change the tab; the gate's checks keep the pictures on the card and the row clear of the X at every size.
-- PadWindowMouse: with no gamepad no picture shows.
local h = ...

local Players = game:GetService("Players")

local WindowTabs = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.WindowTabs")

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function open()
	h.hud(true)
	for _, flag in
		{ "hudQuick", "windowTabRow", "gamepadNav", "padWindow", "settingsCard", "profile" }
	do
		h.flag(flag, true)
	end
end

local function shown(window, name)
	local found = window:FindFirstChild(name, true)
	return found ~= nil and found.Visible
end

local function windowOf(name)
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui.HUD.Root:FindFirstChild(name)
end

return {
	scenes = {
		{
			"PadWindow",
			function()
				open()
				gamepad(true)
				h.UI.open("Settings")
				h.UIShim.advance(1)
				local settings = windowOf("Settings")
				if not shown(settings, "PadBack") then
					error("padWindow: B's picture does not show on the X on a gamepad", 0)
				end
				if #WindowTabs.tabsOf("Settings") >= 2 and WindowTabs.lead("Settings") ~= nil then
					local stepped = WindowTabs.step(1)
					h.UIShim.advance(1)
					if stepped then
						if h.UI.isOpen("Settings") then
							error("padWindow: the bumper did not open the next tab", 0)
						end
						WindowTabs.step(-1)
						h.UIShim.advance(1)
						if not h.UI.isOpen("Settings") then
							error("padWindow: the other bumper did not come back", 0)
						end
						if not (shown(settings, "PadTabBack") and shown(settings, "PadTabOn")) then
							error("padWindow: the bumpers' pictures do not show on the tab row", 0)
						end
					end
				end
			end,
		},
		{
			"PadWindowMouse",
			function()
				open()
				gamepad(false)
				h.UI.open("Settings")
				h.UIShim.advance(1)
				local settings = windowOf("Settings")
				if shown(settings, "PadBack") or shown(settings, "PadTabBack") then
					error("padWindow: a gamepad picture shows without a gamepad", 0)
				end
			end,
		},
	},
	close = function()
		gamepad(false)
	end,
}
