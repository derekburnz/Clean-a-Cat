--!nocheck
-- LoadingScreen (switch loadingScreen, issue 2719): the quick loading screen at every size, its background over the
-- whole screen (no bars on a phone) and its words and Skip inside the safe area.
-- LoadingScreenSkip, LoadingScreenSkipPad (switch skipClean, issue 3285): the small white and pink Skip, by touch or
-- mouse and on a gamepad. They fail (a script error) when the small pill is missing, when the controller's button
-- shows with no gamepad or is missing with one, or when the tap pad is under 44 px tall.
-- LoadingScreenTips, LoadingScreenTipsNew (switch loadingTips, issue 3313): the line of tips and updates under Skip,
-- on a join that shows a tip and one that shows an update. They fail when the line is missing, has no words or no
-- picture, shows the wrong kind for the join count, or overlaps Skip.
-- LoadingScreenSlow (switch saveSlow, issue 4461): the same line while Roblox is slow to load the save.
-- LoadingScreenSkipClear (switch padClear, issue 3933): the button's picture is never drawn over its letter.
local h = ...

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local PadKey = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PadKey")

local function gamepad(on)
	UserInputService.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif UserInputService.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
end

local function skip(pad)
	h.flag("loadingScreen", true)
	h.flag("skipClean", true)
	h.flag("loadingTips", false)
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

local function tips(visits, new, slow)
	h.flag("loadingScreen", true)
	h.flag("skipClean", true)
	h.flag("loadingTips", true)
	gamepad(false)
	Players.LocalPlayer:SetAttribute("Visits", visits)
	h.UI.showLoading(if slow then 97 else 64, slow)
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local front = gui:FindFirstChild("LoadingScreenFront")
	local row = front and front:FindFirstChild("Tip", true)
	local line = row and row:FindFirstChild("Line")
	if line == nil or line.Text == "" then
		error("loadingTips: the line under Skip is missing or has no words", 0)
	end
	local picture = row:FindFirstChild("Picture")
	if
		picture == nil or (picture:FindFirstChild("Icon") == nil and not picture.StandIn.Visible)
	then
		error("loadingTips: the line has no picture", 0)
	end
	if slow and not string.find(line.Text, "slow", 1, true) then
		error(`saveSlow: the line says "{line.Text}", not that the save is slow`, 0)
	end
	if (string.sub(line.Text, 1, 5) == "New: ") ~= new then
		error(
			`loadingTips: join {visits} shows "{line.Text}", expected {if new
				then "an update"
				else "a tip"}`,
			0
		)
	end
	local skipButton = front:FindFirstChild("Skip", true)
	if skipButton.AbsolutePosition.Y + skipButton.AbsoluteSize.Y > row.AbsolutePosition.Y + 1 then
		error("loadingTips: the line overlaps Skip", 0)
	end
end

return {
	scenes = {
		{
			"LoadingScreen",
			function()
				h.flag("loadingScreen", true)
				h.flag("skipClean", false)
				h.flag("loadingTips", false)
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
		{
			"LoadingScreenSkipClear",
			function()
				h.flag("padClear", true)
				local real = PadKey.image
				PadKey.image = function()
					return "rbxasset://textures/ui/Controls/gate.png"
				end
				local made, why = pcall(skip, true)
				local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
				local key = gui.LoadingScreenFront:FindFirstChild("PadKey", true)
				local letter, picture = key:FindFirstChild("Disc"), key:FindFirstChild("Picture")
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
			"LoadingScreenTips",
			function()
				tips(1, false) -- the second in the list is a tip, with or without updates
			end,
		},
		{
			"LoadingScreenSlow",
			function()
				h.flag("saveSlow", true)
				tips(2, false, true)
			end,
		},
		{
			"LoadingScreenTipsNew",
			function()
				h.flag("washFinal", true) -- an update's own switch, so the list has one whatever else is on
				tips(0, true) -- the first in the list: the newest update
			end,
		},
	},
	close = function()
		h.UI.showLoading(nil)
		gamepad(false)
		-- back to setup's first join, not nil: (saveWait) UI.init's join screen may still be waiting for the switches
		-- to be read, and a nil Visits then would start it over every later scene
		Players.LocalPlayer:SetAttribute("Visits", 1)
	end,
}
