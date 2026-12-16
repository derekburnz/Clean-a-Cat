--!nocheck
-- LoadingScreen (switch loadingScreen, issue 2719): the quick loading screen at every size, its background over the
-- whole screen (no bars on a phone) and its words and Skip inside the safe area.
-- LoadingScreenSkip, LoadingScreenSkipPad (switch skipClean, issue 3285): the small white and pink Skip, by touch or
-- mouse and on a gamepad. They fail (a script error) when the small pill is missing, when the controller's button
-- shows with no gamepad or is missing with one, or when the tap pad is under 44 px tall.
local h = ...

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local function gamepad(on)
	UserInputService.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif UserInputService.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
end

local function skip(pad)
	h.flag("loadingScreen", true)
	h.flag("skipClean", true)
	gamepad(pad)
	h.UI.showLoading(64)
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local front = gui:FindFirstChild("LoadingScreenFront")
	local button = front and front:FindFirstChild("Skip", true)
	local pill = button and button:FindFirstChild("Pill", true)
	if pill == nil then
		error("skipClean: the small Skip pill is missing", 0)
	end
	local key = pill:FindFirstChild("PadKey")
	if key == nil or key.Visible ~= pad then
		error(
			if pad
				then "skipClean: no controller button on Skip with a gamepad"
				else "skipClean: the controller button shows with no gamepad",
			0
		)
	end
	if button.AbsoluteSize.Y < 44 or button.AbsoluteSize.X < 44 then
		error(
			`skipClean: Skip's tap pad is {button.AbsoluteSize.X} x {button.AbsoluteSize.Y} px, under 44`,
			0
		)
	end
	if pill.AbsoluteSize.Y >= button.AbsoluteSize.Y then
		error("skipClean: the pill is as tall as its tap pad, so it is not small", 0)
	end
end

return {
	scenes = {
		{
			"LoadingScreen",
			function()
				h.flag("loadingScreen", true)
				h.flag("skipClean", false)
				h.UI.showLoading(64)
			end,
		},
		{
			"LoadingScreenSkip",
			function()
				skip(false)
			end,
		},
		{
			"LoadingScreenSkipPad",
			function()
				skip(true)
			end,
		},
	},
	close = function()
		h.UI.showLoading(nil)
		gamepad(false)
	end,
}
