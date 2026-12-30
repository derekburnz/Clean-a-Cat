--!nocheck
-- WashMeterTv (issue 4996): on a TV the HUD keeps a margin at every edge, and what is placed from a measured screen
-- position must take that margin off. Runs at the TV size only. Each scene fails with a script error, which the gate
-- counts:
--   WashMeterTvStep  the wash bar starts just under the top step line (switches oneList and noStepCount both off: either
--                    one alone hides that line, and the scene would pass without the fix)
--   WashMeterTvTip   the same under the tutorial's tip
--   WashMeterTvAway  the "+N while away" pill, too long for the top bar row, starts just under the tip
local h = ...

local MOST = 24 -- real px between the two; the margin counted twice adds 54

local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")

local function seen(piece)
	local at = piece
	while at and at:IsA("GuiObject") do
		if not at.Visible then
			return false
		end
		at = at.Parent
	end
	return true
end

local function find(name)
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and seen(piece) then
			return piece
		end
	end
	return error("WashMeterTv: no " .. name .. " on the screen", 0)
end

local function isTv()
	return game:GetService("GuiService").ViewportDisplaySize == Enum.DisplaySize.Large
end

local function under(name, aboveName)
	local piece, above = find(name), find(aboveName)
	local gap = piece.AbsolutePosition.Y - (above.AbsolutePosition.Y + above.AbsoluteSize.Y)
	if gap < 0 or gap > MOST then
		error(string.format("WashMeterTv: %s starts %.0f px under %s", name, gap, aboveName), 0)
	end
end

local function setUp()
	h.hud(true)
	h.flag("comfortSettings", true) -- the TV's margins
	for _, name in
		{ "washChecklist", "washMeter", "autoTool", "kidWords", "stepLineRow", "tutorialTip" }
	do
		h.flag(name, true)
	end
	h.flag("oneList", false)
	h.flag("noStepCount", false)
	h.UI.setCoins(1240)
end

local function wash()
	setUp()
	h.UI.setWashPlan({ "bath", "claws" })
	h.UI.setWashStage("bath")
	h.UI.setWashMeter(0.4, nil)
end

local shown = false

return {
	scenes = {
		{
			"WashMeterTvStep",
			function()
				if not isTv() then
					return
				end
				shown = true
				wash()
				h.UIShim.advance(1)
				under("WashMeter", "WashSteps")
			end,
		},
		{
			"WashMeterTvTip",
			function()
				if not isTv() then
					return
				end
				shown = true
				wash()
				h.UI.setTip({ step = 2, total = 5, say = "Wash the cat" })
				h.UIShim.advance(1)
				under("WashMeter", "TipLine")
			end,
		},
		{
			"WashMeterTvAway",
			function()
				if not isTv() then
					return
				end
				shown = true
				setUp()
				h.UI.setWashStage(nil)
				h.UI.setWashMeter(nil, nil)
				for _, name in { "awayCoins", "helperAway", "awayTop" } do
					h.flag(name, true)
				end
				h.UI.setTip({ step = 2, total = 5, say = "Pick up a dirty cat" })
				h.UI.setAwayLine("+" .. string.rep("999,", 28) .. "999 while away", nil, true)
				h.UIShim.advance(1)
				under("AwayTop", "TipLine")
			end,
		},
	},
	close = function()
		if not shown then
			return
		end
		shown = false
		h.UI.setTip(nil)
		h.UI.setAwayLine(nil)
		h.UI.setWashStage(nil)
		h.UI.setWashMeter(nil, nil)
	end,
}
