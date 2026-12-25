--!nocheck
-- BellBeside (issue 3759, switch bellBeside; Derek 2026-12-21: "make the +# bells pop up slightly bigger and move it
-- to be beside the money amount up here"). The Winter Bells "+N" chip shows just left of the coin pill, a quarter
-- bigger, over the busiest top right a player has (every button, the friend chip, the goal card). Each scene fails
-- (a script error, which the gate counts) when the chip is not left of the coin pill with its middle on the pill's
-- height, or overlaps it. bellWait is on in dev's state (it pins dev switches on), so a chip shows BellWaitRules.BEAT
-- (0.6 s) after its gains: the check looks 1 s in, and the picture's two gains come 0.8 s after, so the chip is fresh
-- when the picture is taken.
local h = ...

local BellViewRules = h.UIShim.require("ReplicatedStorage.Shared.BellViewRules")

local function find(name: string, kind: string)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA(kind) and piece.Visible then
			return piece
		end
	end
	return nil
end

local function bells(n: number)
	local pill = BellViewRules.pill(true, true, n, 350, true, false)
	h.UI.setBells(
		pill,
		{ bells = pill.text, gift = true, rows = BellViewRules.rows({}, n), presents = {} }
	)
end

local function beside(goal: boolean)
	h.allButtons(true)
	-- (issue 4585) bellQuiet hides the chip this scene checks; h.flag cannot turn off a switch dev's state pins
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_bellQuiet", false)
	for _, name in { "christmasEvent", "hudDeclutter", "bellBeside" } do
		h.flag(name, true)
	end
	workspace:SetAttribute("ChristmasOn", true)
	h.UI.setFriends(2)
	if goal then
		h.flag("guideQuest", true)
		h.flag("goalCardPanel", true)
		local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
		local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
		h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	end
	-- counts above the 12,345 that Scenes.close sets in dev's switch state, so the step back down is no gain
	bells(20000)
	bells(20450)
	bells(20900)
	h.UIShim.advance(1)
	local chip = find("BellPop", "Frame")
	local coins = find("Coins", "Frame")
	if chip == nil or coins == nil then
		error(`BellBeside: chip {chip ~= nil}, coin pill {coins ~= nil}`)
	end
	if not chip:GetAttribute("Beside") then
		error("BellBeside: the bells chip is not beside the coin pill")
	end
	local right = chip.AbsolutePosition.X + chip.AbsoluteSize.X
	local middle = chip.AbsolutePosition.Y + chip.AbsoluteSize.Y / 2
	local pillMiddle = coins.AbsolutePosition.Y + coins.AbsoluteSize.Y / 2
	if right > coins.AbsolutePosition.X or right < coins.AbsolutePosition.X - 40 then
		error(`BellBeside: chip right end {right}, coin pill left {coins.AbsolutePosition.X}`)
	end
	if math.abs(middle - pillMiddle) > 3 or chip.AbsolutePosition.X < 0 then
		error(
			`BellBeside: chip middle {middle}, coin pill middle {pillMiddle}, left {chip.AbsolutePosition.X}`
		)
	end
	task.delay(0.8, function()
		bells(21350)
		bells(29999) -- the second gain: the chip shows its widest likely number
	end)
end

return {
	scenes = {
		{
			"BellBeside",
			function()
				beside(false)
			end,
		},
		{
			"BellBesideGoal",
			function()
				beside(true)
			end,
		},
	},
}
