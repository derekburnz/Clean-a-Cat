--!nocheck
-- PadNames (issue 4417, switch padNames): on a PlayStation controller Suds's bubble and the Take button name that
-- controller's buttons. PadNamesBubble and PadNamesTake fail when an Xbox letter shows (its X is Square there),
-- PadNamesXbox when an Xbox controller stops seeing X and B.
local h = ...

local function gamepad(on, family)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
	h.UIShim.setPad(family)
end

local function piece(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui:FindFirstChild(name, true)
end

local function bubble(family)
	h.hud(true)
	for _, name in { "sudsBubble", "bubblePad", "likeOneX", "padNames" } do
		h.flag(name, true)
	end
	gamepad(true, family)
	local BubbleRules = h.UIShim.require("ReplicatedStorage.Shared.BubbleRules")
	h.UI.showBubble(BubbleRules.get("longBuild"))
	h.UIShim.advance(1)
end

local function says(name, want)
	local disc = piece(name)
	if disc == nil or not disc.Visible or disc.Text ~= want then
		error(`padNames: {name} says {if disc then disc.Text else "nothing"}, not {want}`, 0)
	end
end

return {
	scenes = {
		{
			"PadNamesBubble",
			function()
				bubble("ps")
				says("PadPress", "Sq")
				says("PadClose", "O")
			end,
		},
		{
			"PadNamesXbox",
			function()
				bubble(nil)
				says("PadPress", "X")
				says("PadClose", "B")
			end,
		},
		{
			"PadNamesTake",
			function()
				h.hud(true)
				h.flag("padNames", true)
				gamepad(true, "ps")
				local TakeButton =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.TakeButton")
				TakeButton.set(true, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
				h.UIShim.advance(1)
				local pill = TakeButton.pill()
				local key = pill and pill:FindFirstChild("Key", true)
				if key == nil or key.Text ~= "Sq" then
					error(
						`padNames: the Take button says {if key then key.Text else "nothing"}, not Sq`,
						0
					)
				end
			end,
		},
	},
	close = function()
		gamepad(false, nil)
		h.UI.hideBubble()
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.TakeButton").set(false)
	end,
}
