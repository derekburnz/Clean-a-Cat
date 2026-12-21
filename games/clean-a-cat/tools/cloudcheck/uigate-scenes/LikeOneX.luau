--!nocheck
-- LikeOneX (issue 3706, switch likeOneX; live bug hunt 2026-12-20 with Studio's controller emulator: the like card
-- "What a special visitor!" showed two close X buttons and covered the goal card). On a gamepad the X key's letter
-- stands inside the mint button, left of "Sure!", not on its corner where it read as a second close X; and the card
-- sits under the goal card. Fails (a script error, which the gate counts) when the X letter is outside the mint
-- button, or when the card crosses the goal card.
local h = ...

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function shownIn(piece, root)
	local up = piece
	while up and up ~= root do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and shownIn(piece, gui) then
			return piece
		end
	end
	return nil
end

local function inside(a, b)
	local a0, a1 = a.AbsolutePosition, a.AbsolutePosition + a.AbsoluteSize
	local b0, b1 = b.AbsolutePosition, b.AbsolutePosition + b.AbsoluteSize
	return a0.X >= b0.X - 0.5 and a1.X <= b1.X + 0.5 and a0.Y >= b0.Y - 0.5 and a1.Y <= b1.Y + 0.5
end

local function crosses(a, b)
	local a0, a1 = a.AbsolutePosition, a.AbsolutePosition + a.AbsoluteSize
	local b0, b1 = b.AbsolutePosition, b.AbsolutePosition + b.AbsoluteSize
	return math.min(a1.X, b1.X) - math.max(a0.X, b0.X) > 0.5
		and math.min(a1.Y, b1.Y) - math.max(a0.Y, b0.Y) > 0.5
end

local function ask(pad)
	h.hud(true)
	for _, name in
		{
			"sudsBubble",
			"bubblePad",
			"calmCards",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"likeOneX",
		}
	do
		h.flag(name, true)
	end
	gamepad(pad)
	h.UI.setCoins(1240)
	h.UI.setWashStage(nil)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	h.UI.showLikeAsk("special", function() end)
	h.UIShim.advance(1)
	local go = find("Go")
	if pad then
		local letter = find("PadPress")
		if not (letter and go) then
			error("likeOneX: no X letter or no mint button on a gamepad", 0)
		end
		if not inside(letter, go) then
			error("likeOneX: the X letter is not inside the mint button", 0)
		end
	end
	local goal = find("QuestTracker")
	if goal and go then
		local bubble = go.Parent
		if bubble and crosses(bubble, goal) then
			error("likeOneX: the like card covers the goal card", 0)
		end
	end
end

return {
	scenes = {
		{
			"LikeOneXPad",
			function()
				ask(true)
			end,
		},
		{
			"LikeOneXTouch",
			function()
				ask(false)
			end,
		},
	},
	close = function()
		gamepad(false)
		h.UI.hideBubble()
		h.UI.setGuide(nil)
	end,
}
