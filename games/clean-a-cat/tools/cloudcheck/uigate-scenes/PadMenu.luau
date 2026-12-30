--!nocheck
-- PadMenu (issue 3264, switch padMenu): on a gamepad the guide under the quick menu shows the select button's picture
-- and "Menu", and the button's first pick is a quick menu button that is no Robux offer. PadMenu fails (a script
-- error) when the guide or the pick is missing or the guide stays under an open window; the gate's checks keep it on
-- the screen and clear of the HUD at every size. PadMenuTouch: with no gamepad it never shows.
-- (switch padClear, issue 3882) PadMenuPick: the select button rings the menu's first button from nothing and from a
-- ring elsewhere on the HUD, a second press lets go, and Roblox's own pick is off meanwhile, also after the mouse
-- moved. PadKeyClear: a button guide shows its letter until its picture is there, then the picture and no letter.
local h = ...

local Players = game:GetService("Players")

local PadMenu = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PadMenu")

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
			"PadMenuPick",
			function()
				hud()
				h.flag("padClear", true)
				gamepad(true)
				h.UIShim.advance(0.5)
				PadMenu.sync()
				local gui = game:GetService("GuiService")
				local first = PadMenu.first()
				gui.SelectedObject = nil
				PadMenu.press()
				if first == nil or first.Name ~= "Shop" or gui.SelectedObject ~= first then
					error("padClear: the select button does not ring Shop", 0)
				end
				PadMenu.press()
				if gui.SelectedObject ~= nil then
					error("padClear: a second press does not let go", 0)
				end
				local other = Instance.new("TextButton")
				other.Name = "Elsewhere"
				other.Visible = false
				other.Parent = layer()
				gui.SelectedObject = other
				PadMenu.press()
				local landed = gui.SelectedObject == first
				gui.SelectedObject = nil
				other:Destroy()
				if not landed then
					error("padClear: a ring elsewhere on the HUD does not move onto the menu", 0)
				end
				gamepad(false) -- the mouse moved: the next press must still be ours
				PadMenu.sync()
				if gui.AutoSelectGuiEnabled ~= false then
					error("padClear: Roblox's own pick is still on", 0)
				end
				gamepad(true)
				PadMenu.sync()
			end,
		},
		{
			"PadKeyClear",
			function()
				hud()
				h.flag("padClear", true)
				gamepad(true)
				PadKey.image = function()
					return "rbxasset://textures/ui/Controls/gate.png"
				end
				local key = PadKey.new(Enum.KeyCode.ButtonL1, 30, "GateKey")
				PadKey.image = PadKeyImage
				key.Parent = layer()
				h.UIShim.advance(0.5)
				local disc, picture = key.Disc, key.Picture
				local letterFirst = disc.Visible
					and disc.TextTransparency == 0
					and picture.ImageTransparency > 0.9
				picture.IsLoaded = true
				h.UIShim.advance(0.5)
				local pictureAfter = disc.Visible
					and disc.TextTransparency == 1
					and picture.ImageTransparency == 0
				key:Destroy()
				if not letterFirst then
					error(
						"padClear: no letter, or a picture over it, before the picture is there",
						0
					)
				end
				if not pictureAfter then
					error("padClear: the letter stays under a loaded picture", 0)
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
		PadKey.image = PadKeyImage
		gamepad(false)
		PadMenu.sync()
	end,
}
