--!nocheck
-- SceneSkip (switch sceneSkipButton, issue 4737; Derek, 2026-12-27: "make the build animation a skip button in bottom
-- right not tap to skip because people will accidentally tap and ksip it"): the Skip button of a build's finish scene
-- over the full HUD at every size, with Suds's bubble up, and on a controller. It fails (a script error) when Skip is
-- missing, under 44 px, outside the bottom right corner or off the screen, when the phone's thumbstick and jump button
-- still show under it or do not come back after it, when it covers Suds's X, or when the controller's button is not
-- drawn on it, does not press it, or A presses it, or when it stands over an open window. That a tap elsewhere plays on is finishcheck's (`button:`).
local h = ...

local Players = game:GetService("Players")

local shown = nil
local skips = 0

local function module()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.SceneSkip")
end

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function fail(what)
	error(`sceneSkipButton: {what}`, 0)
end

local function gui()
	return Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function draw(pad)
	h.hud(true)
	h.flag("sceneSkipButton", true)
	gamepad(pad)
	skips = 0
	shown = module().show(function()
		skips += 1
	end)
	h.UIShim.advance(1)
	local layer = gui():FindFirstChild("SceneSkip")
	local skip = layer and layer:FindFirstChild("Skip")
	if skip == nil then
		fail("no Skip button")
	end
	local at, size = skip.AbsolutePosition, skip.AbsoluteSize
	if size.X < 44 or size.Y < 44 then
		fail(`Skip is {size.X} x {size.Y} px, under 44`)
	end
	local view = workspace.CurrentCamera.ViewportSize
	if at.X + size.X > view.X - 4 or at.Y + size.Y > view.Y - 4 then
		fail("Skip touches the screen's edge")
	end
	if at.X < view.X * 0.6 or at.Y < view.Y * 0.6 then
		fail(`Skip stands at {at.X}, {at.Y}, not in the bottom right corner`)
	end
	if h.UIShim.touchControls() then
		fail("the thumbstick and the jump button still show under Skip")
	end
	local key = skip:FindFirstChild("PadKey")
	if key == nil or key.Visible ~= pad then
		fail(
			`the controller's button is {if pad
				then "missing from"
				else "drawn without a controller on"} Skip`
		)
	end
	return skip
end

local function away()
	if shown then
		shown()
		shown = nil
	end
end

return {
	scenes = {
		{
			"SceneSkip",
			function()
				-- shown once and taken away: the controls come back, then shown again for the picture
				draw(false)
				away()
				h.UIShim.advance(0.1)
				if gui():FindFirstChild("SceneSkip") then
					fail("Skip is left standing after its scene")
				end
				if not h.UIShim.touchControls() then
					fail("the thumbstick and the jump button did not come back")
				end
				local skip = draw(false)
				h.UIShim.fire(h.UIShim.eventOf(skip, "Activated"))
				h.UIShim.fire(h.UIShim.eventOf(skip, "Activated"))
				if skips ~= 1 then
					fail(`two presses on Skip skipped {skips} times`)
				end
			end,
		},
		{
			"SceneSkipBubble",
			function()
				h.flag("sudsBubble", true)
				h.hud(true)
				local BubbleRules = h.UIShim.require("ReplicatedStorage.Shared.BubbleRules")
				h.UI.showBubble(BubbleRules.get("longBuild"))
				draw(false)
			end,
		},
		{
			-- a window opened while the scene plays: Skip steps aside and B is the window's; it is back once that closes
			"SceneSkipWindow",
			function()
				local skip = draw(true)
				h.UI.open("Settings")
				h.UIShim.advance(0.5)
				if skip.Visible then
					fail("Skip stands over an open window")
				end
				h.UIShim.padPress(Enum.KeyCode.ButtonB)
				if skips ~= 0 then
					fail("B skipped the scene under an open window")
				end
				h.UI.closeAll()
				h.UIShim.advance(0.5)
				if not skip.Visible then
					fail("Skip did not come back after the window closed")
				end
			end,
		},
		{
			-- (finaleShow, issue 5136; Derek, 2026-12-29: "have the skip button show itself loading in ... and make them wait
			-- at least 3 seconds") half full for the picture: a press does nothing until it is full
			"SceneSkipFill",
			function()
				h.hud(true)
				local function filling(seconds)
					skips = 0
					away()
					shown = module().show(function()
						skips += 1
					end, seconds)
					return gui():FindFirstChild("SceneSkip").Skip
				end
				local skip = filling(3)
				for _ = 1, 28 do
					h.UIShim.advance(0.1)
					h.UIShim.fire(h.UIShim.eventOf(skip, "Activated"))
				end
				if skips ~= 0 or skip:FindFirstChild("Fill") == nil then
					fail("Skip works, or looks ready, before its 3 seconds")
				end
				h.UIShim.advance(0.4)
				if skip:FindFirstChild("Fill") then
					fail("Skip never gets full")
				end
				h.UIShim.fire(h.UIShim.eventOf(skip, "Activated"))
				if skips ~= 1 then
					fail("a full Skip does nothing")
				end
				filling(30)
				h.UIShim.advance(12)
			end,
		},
		{
			"SceneSkipPad",
			function()
				draw(true)
				h.UIShim.padPress(Enum.KeyCode.ButtonA)
				if skips ~= 0 then
					fail("A (jump) skipped")
				end
				h.UIShim.padPress(Enum.KeyCode.ButtonB)
				if skips ~= 1 then
					fail("the button drawn on Skip does not press it")
				end
			end,
		},
	},
	close = function()
		if shown then
			away()
			gamepad(false)
			h.UI.hideBubble()
		end
	end,
}
