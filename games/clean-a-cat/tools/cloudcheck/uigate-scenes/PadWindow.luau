--!nocheck
-- PadWindow (issue 3263, switch padWindow): on a gamepad a window's X wears B's picture and its tab row the two
-- bumpers', and a bumper opens the next tab. PadWindow fails (a script error) when a picture is missing or the bumper
-- does not change the tab; the gate's checks keep the pictures on the card and the row clear of the X at every size.
-- PadWindowMouse: with no gamepad no picture shows. PadWindowClear (switch padClear, issue 3882): once the pictures are
-- there the X and the tab row's bumpers show them with no letter under them.
local h = ...

local Players = game:GetService("Players")

local WindowTabs = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.WindowTabs")

local PadKey = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PadKey")
local PadKeyImage = PadKey.image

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
			"PadWindowClear",
			function()
				open()
				h.flag("padClear", true)
				gamepad(true)
				PadKey.image = function()
					return "rbxasset://textures/ui/Controls/gate.png"
				end
				h.UI.open("Settings")
				h.UIShim.advance(1)
				PadKey.image = PadKeyImage
				local settings = windowOf("Settings")
				local seen = 0
				for _, name in { "PadBack", "PadTabBack", "PadTabOn" } do
					local key = settings:FindFirstChild(name, true)
					local picture = key and key:FindFirstChild("Picture")
					if picture then
						seen += 1
						picture.IsLoaded = true
					end
				end
				h.UIShim.advance(0.5)
				for _, name in { "PadBack", "PadTabBack", "PadTabOn" } do
					local key = settings:FindFirstChild(name, true)
					local picture = key and key:FindFirstChild("Picture")
					if picture and picture.IsLoaded and key.Disc.TextTransparency ~= 1 then
						error("padClear: " .. name .. " keeps its letter under the picture", 0)
					end
				end
				if seen == 0 then
					print("padClear: every picture was made by an earlier scene")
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
		PadKey.image = PadKeyImage
		gamepad(false)
	end,
}
