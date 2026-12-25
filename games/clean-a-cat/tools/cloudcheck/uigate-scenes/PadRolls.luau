--!nocheck
-- PadRolls (issue 4416, switch padRolls): the two roll pop ups on a controller. PadRollsCrate fails when A does not
-- skip the crate's pet roll, PadRollsHint when "Press to skip" has no button picture, PadRollsGift when X does not
-- open the town gift's chances, B does not go back or A does not hurry and close it, PadRollsTouch when a player with
-- no controller sees a button picture.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local STRIP = {}
for index = 1, 40 do
	STRIP[index] = if index % 3 == 0 then "Tabby" else "Ginger"
end

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function layer(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui:FindFirstChild(name)
end

local function open(pad)
	for _, name in
		{
			"petRoll",
			"crateFlow",
			"christmasEvent",
			"townGifts",
			"giftReveal",
			"giftLand",
			"giftTick",
			"deviceWords",
			"padRolls",
		}
	do
		h.flag(name, true)
	end
	h.hud(true)
	gamepad(pad)
end

local function rollCrate()
	local PetRoll = h.UIShim.require(CLIENT .. "UI.PetRoll")
	local ended = { done = false }
	PetRoll.play(STRIP, true, function()
		ended.done = true
	end)
	h.UIShim.advance(1)
	return ended
end

local function gift(pose)
	local TownGiftRules = h.UIShim.require("ReplicatedStorage.Shared.TownGiftRules")
	local TownGiftRoll = h.UIShim.require(CLIENT .. "UI.TownGiftRoll")
	TownGiftRoll.clear()
	if pose then
		TownGiftRoll.pose(TownGiftRules.byId("crate"), 6, pose)
	else
		TownGiftRoll.play(TownGiftRules.byId("crate"), 6)
	end
	h.UIShim.advance(0.5)
	return layer("CleanACat_TownGiftRoll")
end

local function clear()
	for _, name in { "CleanACat_PetRoll", "CleanACat_TownGiftRoll" } do
		local found = layer(name)
		if found then
			found:Destroy()
		end
	end
	h.UIShim.require(CLIENT .. "UI.TownGiftRoll").clear()
end

return {
	scenes = {
		{
			"PadRollsHint",
			function()
				open(true)
				rollCrate()
				local hint = layer("CleanACat_PetRoll"):FindFirstChild("Hint", true)
				if hint == nil or hint:FindFirstChild("PadKey") == nil then
					error('padRolls: "Press to skip" shows no controller button', 0)
				end
			end,
		},
		{
			"PadRollsCrate",
			function()
				open(true)
				local ended = rollCrate()
				if ended.done then
					error(
						"padRolls: the roll ended before the press, so this scene checks nothing",
						0
					)
				end
				h.UIShim.padPress(Enum.KeyCode.ButtonA)
				h.UIShim.advance(1.2)
				if not ended.done then
					error("padRolls: A does not skip the crate's roll", 0)
				end
			end,
		},
		{
			"PadRollsGift",
			function()
				open(true)
				local gui = gift()
				local sheet = gui.Card.Odds
				h.UIShim.padPress(Enum.KeyCode.ButtonX)
				if not sheet.Visible then
					error("padRolls: X does not open the gift's chances", 0)
				end
				h.UIShim.padPress(Enum.KeyCode.ButtonB)
				if sheet.Visible then
					error("padRolls: B does not go back from the gift's chances", 0)
				end
				h.UIShim.padPress(Enum.KeyCode.ButtonA) -- to the prize
				h.UIShim.advance(1.5)
				if not gui.Card.Ok.Visible or gui.Card.Ok:FindFirstChild("PadKey") == nil then
					error("padRolls: A does not bring the prize, or its tick shows no button", 0)
				end
				h.UIShim.padPress(Enum.KeyCode.ButtonA)
				h.UIShim.advance(0.5)
				if layer("CleanACat_TownGiftRoll") ~= nil then
					error("padRolls: A does not close the gift", 0)
				end
				if h.UIShim.padPress(Enum.KeyCode.ButtonX) ~= nil then
					error("padRolls: X is still held after the gift closed", 0)
				end
			end,
		},
		{
			"PadRollsReveal",
			function()
				open(true)
				gift("reveal")
			end,
		},
		{
			"PadRollsOdds",
			function()
				open(true)
				gift("odds")
			end,
		},
		{
			"PadRollsTouch",
			function()
				open(false)
				local gui = gift("reveal")
				if gui:FindFirstChild("PadKey", true) ~= nil then
					error("padRolls: a player with no controller sees its buttons on the gift", 0)
				end
			end,
		},
	},
	close = function()
		clear()
		gamepad(false)
		h.flag("townGifts", false)
		h.flag("christmasEvent", false)
	end,
}
