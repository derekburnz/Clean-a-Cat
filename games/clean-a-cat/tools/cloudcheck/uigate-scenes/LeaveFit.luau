--!nocheck
-- LeaveFit (issue 4445, switches leaveFit and meterClear). LeaveFitLong and LeaveFitTwo: the leave screen with the longest
-- gift waiting, then with both hooks; every word shown stands inside its pill or card (off, the smallest phone's line
-- was half as wide again as its pill, and the largest text ran over a tablet's cards). MeterClear: the wash bar with
-- 999,999 coins ends before the coin pill at the largest text (off, it lay over it on the smallest phone).
local h = ...

local LARGEST = 0.39 -- how much wider the largest text makes the coin number, as measured at a size drawn with it
local extra = nil

local function gui()
	return game:GetService("Players").LocalPlayer.PlayerGui
end

local function on(flag)
	return flag == "helperAway" or flag == "workers" or flag == "leaveOnce"
end

local function leave(input)
	for _, name in { "pauseSummary", "leaveSell", "leaveOnce", "textSizeFit", "leaveFit" } do
		h.flag(name, true)
	end
	input.checkin, input.plus, input.best = true, true, true
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.LeaveSellRules")
	h.UI.setPauseSummary("+1,284", {})
	h.UI.setLeaveSell(Rules.hooks(input, on))
	h.UI.showPauseSummary(true)
	h.UIShim.advance(0.2)
	local seen = 0
	for _, word in gui().LeaveSell:GetDescendants() do
		local shown = word:IsA("TextLabel") and word.Text ~= ""
		local up = word
		while shown and up ~= gui().LeaveSell do
			shown = up.Visible
			up = up.Parent
		end
		if shown then
			seen += 1
			local wide, box = word.TextBounds.X, word.AbsoluteSize.X
			if wide > box then
				error(`LeaveFit: "{word.Text}" is {wide} px wide in {box}`, 0)
			end
		end
	end
	if seen < 2 then
		error(`LeaveFit: {seen} words on the leave screen`, 0)
	end
end

return {
	scenes = {
		{
			"LeaveFitLong",
			function()
				leave({ ready = 7, days = 6, week = 2.5, windowCats = 0, helperLevels = {} })
			end,
		},
		{
			"LeaveFitTwo",
			function()
				leave({ days = 1, week = 1, windowCats = 4, helperLevels = { 3, 2 } })
			end,
		},
		{
			"MeterClear",
			function()
				h.hud(true)
				h.flag("meterClear", true)
				h.UI.setCoins(999999)
				h.UI.setWashStage("scrub")
				h.UI.setWashMeter(0.4, "scrub")
				h.UIShim.advance(1)
				local bar = gui():FindFirstChild("WashMeter", true)
				local coins = gui():FindFirstChild("Coins", true)
				if
					game:GetService("GuiService").PreferredTextSize
					~= Enum.PreferredTextSize.Largest
				then
					-- the gate draws a size at its own text setting: as much room again in the pill stands for it
					local scale = coins.AbsoluteSize.Y / 49
					extra = Instance.new("Frame")
					extra.BackgroundTransparency = 1
					extra.LayoutOrder = 9
					extra.Size = UDim2.fromOffset(coins.Amount.AbsoluteSize.X * LARGEST / scale, 1)
					extra.Parent = coins
					h.UIShim.advance(0.2)
				end
				if not (bar and bar.Visible and coins and coins.Visible) then
					error("MeterClear: no wash bar or no coins", 0)
				end
				local right = bar.AbsolutePosition.X + bar.AbsoluteSize.X
				local under = bar.AbsolutePosition.Y
					>= coins.AbsolutePosition.Y + coins.AbsoluteSize.Y
				if not under and right + 4 > coins.AbsolutePosition.X then
					error(
						`MeterClear: the bar ends at {right}, the coins start at {coins.AbsolutePosition.X}`,
						0
					)
				end
			end,
		},
	},
	close = function()
		h.UI.setLeaveSell(nil)
		h.UI.showPauseSummary(false)
		h.UI.setPauseSummary(nil, {})
		h.UI.setWashMeter(nil, nil)
		h.UI.setWashStage(nil)
		if extra then
			extra:Destroy()
			extra = nil
		end
	end,
}
