--!nocheck
-- QuestFinale (switch questFinale, issue 4761; Derek, 2026-12-27: "show them a final cutscene and be like "Create the
-- best Spa!""): the words, the crate and the Skip button of the Main Quest's final scene at every size, with confetti,
-- in Reduced Motion and on a controller. It fails (a script error) when the words or the crate's line leave the screen,
-- when one is wider than its room, when they lie on each other or on Skip, when the crate shows before the words, when
-- the HUD still stands behind them or does not come back, and when Reduced Motion drops paper. The camera, the waiting
-- and the once a save are finishcheck's (`finale`) and playcheck's (`finale`).
local h = ...

local Players = game:GetService("Players")
local TextService = game:GetService("TextService")

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local card, stopSkip = nil, nil
local skips = 0

local function fail(what)
	error(`questFinale: {what}`, 0)
end

local function gui()
	return Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function away()
	if card then
		card.remove()
		card = nil
	end
	if stopSkip then
		stopSkip()
		stopSkip = nil
	end
end

local function layers()
	local words, paper = nil, nil
	for _, child in gui():GetChildren() do
		if child.Name == "QuestFinale" then
			if child:FindFirstChild("Words") then
				words = child.Words
			else
				paper = child
			end
		end
	end
	return words, paper
end

local function box(piece)
	local a = piece.AbsolutePosition
	local b = a + piece.AbsoluteSize
	return { a.X, a.Y, b.X, b.Y }
end
local function cross(a, b)
	return math.min(a[3], b[3]) - math.max(a[1], b[1]) > 0.5
		and math.min(a[4], b[4]) - math.max(a[2], b[2]) > 0.5
end

-- The box of a label's words, from what they measure on this screen.
local function ink(label, scale)
	local wide = TextService:GetTextSize(
		label.Text,
		label.TextSize,
		label.Font,
		Vector2.new(10000, 1000)
	).X * scale
	local b = box(label)
	local middle = (b[1] + b[3]) / 2
	if wide > b[3] - b[1] + 0.5 then
		fail(`"{label.Text}" is {wide} px in a room of {b[3] - b[1]}`)
	end
	return { middle - wide / 2, b[2], middle + wide / 2, b[4] }
end

local function show(still, pad)
	h.hud(true)
	h.flag("questFinale", true)
	gamepad(pad)
	local hud = gui():FindFirstChild("HUD")
	if hud == nil or not hud.Enabled then
		fail("the scene's HUD is not up")
	end
	skips = 0
	card = h.UIShim.require(CLIENT .. "UI.QuestFinaleCard").show(still)
	stopSkip = h.UIShim.require(CLIENT .. "UI.SceneSkip").show(function()
		skips += 1
	end)
	if hud.Enabled then
		fail("the HUD stands behind the words")
	end
	local words, paper = layers()
	if words.Title.Visible or words.Prize.Visible then
		fail("the words stand before their moment")
	end
	h.UIShim.advance(1)
	card.step(0.3)
	if words.Prize.Visible ~= still then
		fail("the crate does not follow the words")
	end
	card.step(1.6)
	h.UIShim.advance(0.1)

	local view = workspace.CurrentCamera.ViewportSize
	local scale = words:FindFirstChildOfClass("UIScale").Scale
	local title, prize = ink(words.Title, scale), box(words.Prize)
	ink(words.Prize.Text, scale)
	for name, b in { title = title, crate = prize } do
		if b[1] < 4 or b[2] < 4 or b[3] > view.X - 4 or b[4] > view.Y - 4 then
			fail(`the {name} leaves the screen`)
		end
	end
	if cross(title, prize) then
		fail("the words and the crate lie on each other")
	end
	local skip = gui().SceneSkip.Skip
	if cross(title, box(skip)) or cross(prize, box(skip)) then
		fail("the words lie on Skip")
	end
	local falling = 0
	for _, piece in paper:GetChildren() do
		if piece:IsA("Frame") and piece.Visible then
			falling += 1
		end
	end
	if still and falling > 0 then
		fail(`{falling} pieces of paper fall in Reduced Motion`)
	end
	return hud, falling
end

return {
	scenes = {
		{
			"QuestFinale",
			function()
				-- shown and taken away first: everything comes back
				local hud = show(false, false)
				away()
				if not hud.Enabled or layers() ~= nil or gui():FindFirstChild("SceneSkip") then
					fail("the HUD does not come back, or something is left standing")
				end
				local _, falling = show(false, false)
				local Comfort = h.UIShim.require(CLIENT .. "UI.Comfort")
				if falling == 0 and not Comfort.lessSparkle() then
					fail("no confetti falls")
				end
			end,
		},
		{
			"QuestFinaleStill",
			function()
				show(true, false)
			end,
		},
		{
			"QuestFinalePad",
			function()
				show(false, true)
				h.UIShim.padPress(Enum.KeyCode.ButtonB)
				if skips ~= 1 then
					fail("the controller's button on Skip does not press it")
				end
			end,
		},
	},
	close = function()
		if card then
			away()
			gamepad(false)
		end
	end,
}
