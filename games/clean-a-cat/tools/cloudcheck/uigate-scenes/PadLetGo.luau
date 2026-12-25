--!nocheck
-- PadLetGo (issue 4421, switch padLetGo): PadLetGoRing fails when B on a controller does not let go of the HUD's ring
-- or takes B with nothing ringed; PadLetGoDrop when Y or Q drops the carried cat behind an open menu, or no longer
-- drops it with none open.
local h = ...

local GuiService = game:GetService("GuiService")
local PadMenu = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PadMenu")

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function open()
	h.allButtons(true)
	for _, name in { "hudQuick", "gamepadNav", "padMenu", "padClear", "dropButton", "padLetGo" } do
		h.flag(name, true)
	end
	GuiService.SelectedObject = nil
	gamepad(true)
	h.hud(true)
	h.UIShim.advance(1)
	PadMenu.sync()
end

local function key(code)
	h.UIShim.fire(
		h.UIShim.eventOf(game:GetService("UserInputService"), "InputBegan"),
		{ KeyCode = code, UserInputType = Enum.UserInputType.Gamepad1 },
		false
	)
end

return {
	scenes = {
		{
			"PadLetGoRing",
			function()
				open()
				h.UIShim.padPress(Enum.KeyCode.ButtonSelect)
				if GuiService.SelectedObject == nil then
					error(
						"padLetGo: the select button rings nothing, so this scene checks nothing",
						0
					)
				end
				h.UIShim.padPress(Enum.KeyCode.ButtonB)
				if GuiService.SelectedObject ~= nil then
					error("padLetGo: B leaves the HUD's ring on, so the stick cannot walk", 0)
				end
				if h.UIShim.padPress(Enum.KeyCode.ButtonB) ~= nil then
					error("padLetGo: B is taken with nothing ringed", 0)
				end
			end,
		},
		{
			"PadLetGoDrop",
			function()
				open()
				local drops = 0
				h.UI.onDrop(function()
					drops += 1
				end)
				h.UI.setDrop(true)
				h.UI.open("Settings")
				h.UIShim.advance(0.5)
				if not h.UI.anyWindowOpen() then
					error("padLetGo: no menu opened, so this scene checks nothing", 0)
				end
				key(Enum.KeyCode.ButtonY)
				key(Enum.KeyCode.Q)
				if drops ~= 0 then
					error("padLetGo: Drop is pressed behind an open menu", 0)
				end
				h.UI.close("Settings")
				h.UIShim.advance(0.5)
				key(Enum.KeyCode.ButtonY)
				if drops ~= 1 then
					error("padLetGo: Y no longer drops the cat with no menu open", 0)
				end
			end,
		},
	},
	close = function()
		h.UI.setDrop(false)
		h.UI.close("Settings")
		GuiService.SelectedObject = nil
		gamepad(false)
	end,
}
