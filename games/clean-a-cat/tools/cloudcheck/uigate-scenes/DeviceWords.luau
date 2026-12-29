--!nocheck
-- DeviceWords (issue 3265, switch deviceWords): the guide lines name the device in use. Each scene fails (a script
-- error, which the gate counts) when its line does not read for that device: Press on a controller, Click with a
-- mouse, Tap on touch, and Move for Drag on a controller. The gate's own checks then hold the longer words to their
-- pills and cards at every size.
local h = ...

local function input(kind)
	local service = game:GetService("UserInputService")
	service.PreferredInput = if kind == "pad"
		then Enum.PreferredInput.Gamepad
		elseif kind == "mouse" then Enum.PreferredInput.KeyboardAndMouse
		elseif kind == "touch" then Enum.PreferredInput.Touch
		elseif service.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if kind == "pad" then Enum.UserInputType.Gamepad1 else nil)
end

-- every line a showing label or button draws
local function lines()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local found = {}
	for _, piece in gui:GetDescendants() do
		if (piece:IsA("TextLabel") or piece:IsA("TextButton")) and piece.Text ~= "" then
			local shown, at = true, piece
			while at and at ~= gui do
				if
					(at:IsA("GuiObject") and not at.Visible)
					or (at:IsA("ScreenGui") and not at.Enabled)
				then
					shown = false
					break
				end
				at = at.Parent
			end
			if shown then
				-- a notice sets its own line breaks (popSteady, issue 4757): its words read on over them
				table.insert(found, (string.gsub(piece.Text, "%s+", " ")))
			end
		end
	end
	return found
end

local function reads(want)
	for _, line in lines() do
		if string.find(line, want, 1, true) then
			return true
		end
	end
	return false
end

local function must(want, never)
	if not reads(want) then
		error(`deviceWords: no line reads "{want}"`, 0)
	end
	if never and reads(never) then
		error(`deviceWords: a line still reads "{never}"`, 0)
	end
end

-- a switch dev has on stays on in dev's switch state, whatever a scene asks (uigate-scenes.luau's flag)
local function pinned(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_" .. name) == true
end

-- A build waits for its tap only with buildInstant off (issue 4734: with it on no pill shows). Dev has the switch on, so
-- it is held off here and put back.
local function timed(hold)
	game:GetService("ReplicatedStorage")
		:SetAttribute("LiveFlag_buildInstant", not hold and pinned("buildInstant"))
end

local function readyPill()
	timed(true)
	h.allButtons(true)
	h.flag("buildTrack", true)
	h.UI.setBuildTrack(
		{ room = { item = "VipRoom", endsAt = os.time() + 5400 } },
		0,
		{ "ThirdTub" }
	)
	if pinned("buildPin") then
		h.UI.open("Build") -- (buildPin) on dev the pills stand in the Build window's strip
	end
	h.UIShim.advance(0.5)
end

-- false in dev's switch state: kidWords is on there and the step line is the one word "Bow!", with no Drag in it
local function bowLine()
	if pinned("kidWords") then
		return false
	end
	h.hud(true)
	h.flag("kidWords", false)
	h.flag("bowDrag", true)
	h.UI.setCoins(1240)
	h.UI.setWashPlan({ "bath", "fluffed" })
	h.UI.setWashStage("fluffed")
	h.UIShim.advance(0.5)
	return true
end

local function closeHint()
	h.hud(true)
	h.flag("toastCards", true)
	h.flag("rewardPop", true)
	h.UI.setCoins(1240)
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_crateNotes", false) -- (issue 5137) no crate pops up with it
	h.UI.toast("Ginger left you a crate!", "info")
	h.UIShim.advance(1.5)
end

return {
	scenes = {
		{
			"DeviceWordsPadPill",
			function()
				h.flag("deviceWords", true)
				input("pad")
				readyPill()
				must("Press to finish", "Tap to finish")
			end,
		},
		{
			"DeviceWordsMousePill",
			function()
				h.flag("deviceWords", true)
				input("mouse")
				readyPill()
				must("Click to finish", "Tap to finish")
			end,
		},
		{
			-- touch keeps its words, and the line follows a change of device while it shows
			"DeviceWordsTouchThenPad",
			function()
				h.flag("deviceWords", true)
				input("touch")
				readyPill()
				must("Tap to finish", "Press to finish")
				input("pad")
				h.UIShim.advance(0.5)
				must("Press to finish", "Tap to finish")
			end,
		},
		{
			-- the switch off: a controller reads the lines as written
			"DeviceWordsOffPad",
			function()
				h.flag("deviceWords", false)
				input("pad")
				readyPill()
				if not pinned("deviceWords") then
					must("Tap to finish", "Press to finish")
				end
			end,
		},
		{
			"DeviceWordsPadBow",
			function()
				h.flag("deviceWords", true)
				input("pad")
				if bowLine() then
					must("Move a bow onto the cat", "Drag a bow")
				end
			end,
		},
		{
			-- a mouse drags as a finger does
			"DeviceWordsMouseBow",
			function()
				h.flag("deviceWords", true)
				input("mouse")
				if bowLine() then
					must("Drag a bow onto the cat", "Move a bow")
				end
			end,
		},
		{
			"DeviceWordsPadPop",
			function()
				h.flag("deviceWords", true)
				input("pad")
				closeHint()
				must("Press to close", "Tap to close")
			end,
		},
		{
			-- a popup drawn for a mouse turns to the controller's words when the player picks the controller up
			"DeviceWordsPopFollows",
			function()
				h.flag("deviceWords", true)
				input("mouse")
				closeHint()
				must("Click to close", "Tap to close")
				input("pad")
				h.UIShim.advance(0.2)
				must("Press to close", "Click to close")
			end,
		},
		{
			-- (issue 3302) a line the server sends: the plain notice names the device. With rewardPop on (dev's state)
			-- the popup says where the crate is and never "it to open"; either way no Tap on a controller.
			"DeviceWordsPadToast",
			function()
				h.flag("deviceWords", true)
				input("pad")
				h.hud(true)
				h.flag("toastCards", true)
				h.flag("rewardPop", false)
				h.UI.setCoins(1240)
				h.UI.toast("Third Tub is ready. Tap it to finish", "info")
				h.UIShim.advance(1)
				must("Press it to finish", "Tap it to finish")
			end,
		},
		{
			"DeviceWordsMouseToast",
			function()
				h.flag("deviceWords", true)
				input("mouse")
				h.hud(true)
				h.flag("toastCards", true)
				h.flag("rewardPop", false)
				h.UI.setCoins(1240)
				h.UI.toast("Third Tub is ready. Tap it to finish", "info")
				h.UIShim.advance(1)
				must("Click it to finish", "Tap it to finish")
			end,
		},
	},
	close = function()
		timed(false)
		input(nil)
	end,
}
