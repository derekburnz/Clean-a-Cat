--!nocheck
-- TakeButton (issue 3296, switch takeButton): the steady Take button over the HUD with every HUD button drawn. Each
-- scene fails (a script error) when the button is missing, its pill is under 44 px tall, its tap is not wider than
-- the pill, or its key guide does not match the way the player plays: none on touch, the key on a keyboard, the
-- button picture or its letter on a gamepad. TakeButton and TakeButtonPad: the cat is out of view, so it waits in
-- the middle across, under the middle down. TakeButtonUnder: the cat is seen at the screen's middle, so the pill's
-- top is 8 px under that point. TakeButtonTopLeft and TakeButtonLowRight: the cat is seen at a corner, and the button
-- keeps to the middle of the screen. The gate then checks it meets no other HUD piece at every size.
-- TakeButtonClear (switch padClear, issue 3933): the button's picture is never drawn over its letter.
local h = ...

local PadKey = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PadKey")

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

-- `under(screen)`: the cat's lowest point on the screen, nil for a cat out of view
local function show(pad, under)
	h.UI.setTake(false)
	h.allButtons(true)
	h.flag("hudQuick", true)
	h.flag("takeButton", true)
	gamepad(pad)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local bar = gui:FindFirstChild("TakeBar")
	local point = if under and bar then under(bar.AbsoluteSize) else nil
	h.UI.setTake(true, Enum.KeyCode.E, Enum.KeyCode.ButtonX, point)
	h.UIShim.advance(1)
	local tap = bar and bar:FindFirstChild("Take")
	if not (tap and tap.Visible) then
		error("takeButton: the Take button does not show", 0)
	end
	local pill = tap:FindFirstChild("Pill")
	local screen = bar.AbsoluteSize
	local at = tap.AbsolutePosition + tap.AbsoluteSize / 2
	local corner = bar.AbsolutePosition
	at -= corner
	if point == nil then
		if math.abs(at.X - screen.X / 2) > 2 then
			error("takeButton: the button is not in the middle across", 0)
		end
		if at.Y <= screen.Y / 2 or at.Y >= screen.Y * 0.8 then
			error(
				`takeButton: the button's middle is at {at.Y} of {screen.Y}, not just under the middle`,
				0
			)
		end
	else
		if at.X < screen.X * 0.35 - 2 or at.X > screen.X * 0.65 + 2 then
			error(
				`takeButton: the button's middle is at {at.X} of {screen.X} across, out of the middle`,
				0
			)
		end
		if at.Y < screen.Y * 0.4 - 2 or at.Y > screen.Y * 0.8 + 2 then
			error(
				`takeButton: the button's middle is at {at.Y} of {screen.Y} down, out of the middle`,
				0
			)
		end
		local inside = point.X - corner.X >= screen.X * 0.35
			and point.X - corner.X <= screen.X * 0.65
			and point.Y >= screen.Y * 0.4
			and point.Y <= screen.Y * 0.6
		local top = pill.AbsolutePosition.Y - corner.Y
		if
			inside
			and (math.abs(at.X - (point.X - corner.X)) > 2 or math.abs(top - point.Y - 8) > 2)
		then
			error(`takeButton: the pill's top is at {top}, not 8 px under the cat at {point.Y}`, 0)
		end
	end
	if pill.AbsoluteSize.Y < 44 then
		error(`takeButton: the pill is {pill.AbsoluteSize.Y} px tall, under 44`, 0)
	end
	if
		tap.AbsoluteSize.X < pill.AbsoluteSize.X + 24
		or tap.AbsoluteSize.Y < pill.AbsoluteSize.Y + 16
	then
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
			"TakeButtonClear",
			function()
				h.flag("padClear", true)
				local real = PadKey.image
				PadKey.image = function()
					return "rbxasset://textures/ui/Controls/gate.png"
				end
				local made, why = pcall(show, true)
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local hint = gui.TakeBar:FindFirstChild("Hint", true)
				local letter, picture = hint:FindFirstChild("Key"), hint:FindFirstChild("Picture")
				PadKey.image = real
				if not made then
					error(why, 0)
				end
				if picture == nil then
					error("padClear: no button picture on a gamepad", 0)
				end
				if letter.TextTransparency ~= 0 or picture.ImageTransparency < 0.9 then
					error("padClear: the picture is drawn over its letter", 0)
				end
				picture.IsLoaded = true
				h.UIShim.advance(0.5)
				if letter.TextTransparency ~= 1 or picture.ImageTransparency ~= 0 then
					error("padClear: the letter stays under a loaded picture", 0)
				end
			end,
		},
		{
			"TakeButtonUnder",
			function()
				show(false, function(screen)
					return Vector2.new(math.floor(screen.X * 0.45), math.floor(screen.Y * 0.5))
				end)
			end,
		},
		{
			"TakeButtonTopLeft",
			function()
				show(false, function()
					return Vector2.new(4, 4)
				end)
			end,
		},
		{
			"TakeButtonLowRight",
			function()
				show(true, function(screen)
					return Vector2.new(screen.X - 4, screen.Y - 4)
				end)
			end,
		},
		{
			"TakeButtonOff",
			function()
				h.allButtons(true)
				h.flag("takeButton", true)
				gamepad(false)
				h.UI.setTake(false)
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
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
