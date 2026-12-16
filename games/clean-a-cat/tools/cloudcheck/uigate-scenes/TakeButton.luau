--!nocheck
-- TakeButton (issue 3296, switch takeButton): the steady Take button over the HUD with every HUD button drawn. Each
-- scene fails (a script error) when the button is missing, is not in the middle across, is not under the middle down,
-- its pill is under 44 px tall, its tap is not wider than the pill, or its key guide does not match the way the
-- player plays: none on touch, the key on a keyboard, the button picture or its letter on a gamepad. The gate then
-- checks it meets no other HUD piece at every size.
local h = ...

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function show(pad)
	h.allButtons(true)
	h.flag("hudQuick", true)
	h.flag("takeButton", true)
	gamepad(pad)
	h.UI.setTake(true, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
	h.UIShim.advance(1)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local bar = gui:FindFirstChild("TakeBar")
	local tap = bar and bar:FindFirstChild("Take")
	if not (tap and tap.Visible) then
		error("takeButton: the Take button does not show", 0)
	end
	local pill = tap:FindFirstChild("Pill")
	local screen = bar.AbsoluteSize
	local at = tap.AbsolutePosition + tap.AbsoluteSize / 2
	if math.abs(at.X - (bar.AbsolutePosition.X + screen.X / 2)) > 2 then
		error("takeButton: the button is not in the middle across", 0)
	end
	if at.Y <= screen.Y / 2 or at.Y >= screen.Y * 0.8 then
		error(`takeButton: the button's middle is at {at.Y} of {screen.Y}, not just under the middle`, 0)
	end
	if pill.AbsoluteSize.Y < 44 then
		error(`takeButton: the pill is {pill.AbsoluteSize.Y} px tall, under 44`, 0)
	end
	if tap.AbsoluteSize.X < pill.AbsoluteSize.X + 24 or tap.AbsoluteSize.Y < pill.AbsoluteSize.Y + 16 then
		error("takeButton: the tap is not wider than the pill", 0)
	end
	local hint = pill:FindFirstChild("Hint")
	local input = game:GetService("UserInputService").PreferredInput
	local wants = input ~= Enum.PreferredInput.Touch
	if hint.Visible ~= wants then
		error(`takeButton: key guide shown {hint.Visible} with input {input.Name}`, 0)
	end
	if wants then
		local key = hint:FindFirstChild("Key")
		local letter = if input == Enum.PreferredInput.Gamepad then "X" else "E"
		if not (key and key.Text == letter) then
			error(`takeButton: the key guide does not read {letter}`, 0)
		end
	end
end

return {
	scenes = {
		{
			"TakeButton",
			function()
				show(false)
			end,
		},
		{
			"TakeButtonPad",
			function()
				show(true)
			end,
		},
		{
			"TakeButtonOff",
			function()
				h.allButtons(true)
				h.flag("takeButton", true)
				gamepad(false)
				h.UI.setTake(false)
				local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
				local tap = gui:FindFirstChild("TakeBar") and gui.TakeBar:FindFirstChild("Take")
				if tap and tap.Visible then
					error("takeButton: the button shows with no cat to take", 0)
				end
			end,
		},
	},
	close = function()
		gamepad(false)
		h.UI.setTake(false)
	end,
}
