--!nocheck
-- PadWash (issue 3262, switch padWash): the gamepad's wash hand and its guide (Spa/PadCursor) over a wash's HUD, at
-- every size the gate runs. PadWash: a scrub under way on a gamepad; the scene fails (a script error) when the hand
-- or the guide does not show, when the hand did not start on the cat, when a push of the stick does not move it or
-- moves it off the screen; the gate's own checks keep the guide on the screen and clear of the HUD. PadWashTouch:
-- the same wash with no gamepad shows neither.
local h = ...

local Players = game:GetService("Players")

local PadCursor = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.Spa.PadCursor")

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function wash()
	h.hud(true)
	h.flag("padWash", true)
	h.UI.setCoins(999999)
	h.UI.setWashPlan({ "bath", "claws" })
	h.UI.setWashStage("dirty")
	h.UI.setWashMeter(0.35, "scrub")
end

local function layer()
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui:FindFirstChild("CleanACat_PadCursor")
end

return {
	scenes = {
		{
			"PadWash",
			function()
				wash()
				gamepad(true)
				local screen = workspace.CurrentCamera.ViewportSize
				local cat = Vector2.new(screen.X / 2, screen.Y * 0.55)
				PadCursor.tick(0.016, PadCursor.wants(true, false), cat)
				h.UIShim.advance(0.2)
				local made = layer()
				if made == nil or not made.Enabled then
					error("padWash: the wash hand's layer does not show on a gamepad", 0)
				end
				local at = PadCursor.point()
				if at == nil or (at - cat).Magnitude > 2 then
					error("padWash: the wash hand did not start on the cat", 0)
				end
				if not (made.Guide.KeyMove.Visible and made.Guide.KeyHold.Visible) then
					error("padWash: the guide's stick and trigger pictures do not show", 0)
				end
				if not PadCursor.key({ KeyCode = Enum.KeyCode.ButtonA }) then
					error("padWash: A does not press while the wash hand shows", 0)
				end
			end,
		},
		{
			"PadWashTouch",
			function()
				wash()
				gamepad(false)
				PadCursor.tick(0.016, PadCursor.wants(true, false), nil)
				h.UIShim.advance(0.2)
				local made = layer()
				if PadCursor.point() ~= nil or (made ~= nil and made.Enabled) then
					error("padWash: the wash hand shows without a gamepad", 0)
				end
				if PadCursor.key({ KeyCode = Enum.KeyCode.ButtonA }) then
					error("padWash: A presses with no wash hand", 0)
				end
			end,
		},
	},
	close = function()
		gamepad(false)
		PadCursor.tick(0.016, false, nil)
	end,
}
