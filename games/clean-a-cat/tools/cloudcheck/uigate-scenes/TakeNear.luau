--!nocheck
-- TakeNear (issue 3491, switch takeNear): the Take button only close by and just under the counter cat. Each scene
-- fails (a script error) when the button shows with the cat out of view or at the screen's edge, or when a seen cat's
-- pill does not stand just under it (its top NEAR_UNDER px under the cat, the middles lined up) inside the zone.
-- TakeNearUnder: the cat in the middle. TakeNearLowLeft: the cat low on the left, so the pill keeps inside the zone
-- (the gate then checks it meets no other HUD piece at every size). TakeNearPad: as Under on a gamepad.
-- TakeNearBehind and TakeNearEdge: the cat behind the camera or at a corner, so no button.
local h = ...

local Rules = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("TakeButtonRules")
)

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

-- `under(screen)`: the cat's lowest point on the screen, nil for a cat behind the camera; `wants`: the button shows
local function show(pad, under, wants)
	h.UI.setTake(false)
	h.allButtons(true)
	h.flag("hudQuick", true)
	h.flag("takeButton", true)
	h.flag("takeNear", true)
	gamepad(pad)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local bar = gui:FindFirstChild("TakeBar")
	-- in screen px as WorldToScreenPoint gives them: the bar starts right of a notch
	local point = if under and bar
		then under(bar.AbsoluteSize) + Vector2.new(bar.AbsolutePosition.X, 0)
		else nil
	h.UI.setTake(true, Enum.KeyCode.E, Enum.KeyCode.ButtonX, point, true)
	h.UIShim.advance(1)
	local tap = bar and bar:FindFirstChild("Take")
	if not wants then
		if tap and tap.Visible then
			error("takeNear: the Take button shows with the cat out of view", 0)
		end
		return
	end
	if not (tap and tap.Visible) then
		error("takeNear: the Take button does not show for a cat in view", 0)
	end
	local pill = tap:FindFirstChild("Pill")
	local screen = bar.AbsoluteSize
	local corner = bar.AbsolutePosition
	local at = tap.AbsolutePosition + tap.AbsoluteSize / 2 - corner
	local zone = Rules.NEAR_ZONE
	if at.X < screen.X * zone.left - 2 or at.X > screen.X * zone.right + 2 then
		error(`takeNear: the button's middle is at {at.X} of {screen.X} across, out of its zone`, 0)
	end
	if at.Y < screen.Y * zone.top - 2 or at.Y > screen.Y * zone.bottom + 2 then
		error(`takeNear: the button's middle is at {at.Y} of {screen.Y} down, out of its zone`, 0)
	end
	local cat = Vector2.new(point.X - corner.X, point.Y)
	local free = cat.X >= screen.X * zone.left
		and cat.X <= screen.X * zone.right
		and cat.Y + Rules.NEAR_UNDER + pill.AbsoluteSize.Y <= screen.Y * zone.bottom
	local top = pill.AbsolutePosition.Y - corner.Y
	if free and (math.abs(at.X - cat.X) > 2 or math.abs(top - cat.Y - Rules.NEAR_UNDER) > 2) then
		error(
			`takeNear: the pill's top is at {top}, not {Rules.NEAR_UNDER} px under the cat at {cat.Y}`,
			0
		)
	end
	if pill.AbsoluteSize.Y < 44 then
		error(`takeNear: the pill is {pill.AbsoluteSize.Y} px tall, under 44`, 0)
	end
end

return {
	scenes = {
		{
			"TakeNearUnder",
			function()
				show(false, function(screen)
					return Vector2.new(math.floor(screen.X * 0.5), math.floor(screen.Y * 0.45))
				end, true)
			end,
		},
		{
			"TakeNearLowLeft",
			function()
				show(false, function(screen)
					return Vector2.new(math.floor(screen.X * 0.18), math.floor(screen.Y * 0.8))
				end, true)
			end,
		},
		{
			"TakeNearPad",
			function()
				show(true, function(screen)
					return Vector2.new(math.floor(screen.X * 0.6), math.floor(screen.Y * 0.4))
				end, true)
			end,
		},
		{
			"TakeNearBehind",
			function()
				show(false, nil, false)
			end,
		},
		{
			"TakeNearEdge",
			function()
				show(true, function()
					return Vector2.new(4, 4)
				end, false)
			end,
		},
	},
	close = function()
		gamepad(false)
		h.UI.setTake(false)
	end,
}
