--!nocheck
-- Shrinking words (issue 4861): labels measured in Studio 0.751 on a phone at text size Medium (both runs are on the
-- issue) must come out here as Roblox draws them, or the gate passes a word that players see cut off. Until then it drew a
-- label with TextScaled on and TextWrapped turned off after it shrunk and whole, where Roblox turns TextScaled off
-- with TextWrapped and draws the word at full size, ending in "...". The measured labels are taken away before the
-- screen is read.
local h = ...

local WORD = "Legendary King pet"
local ONE = "Legendary"
-- words, box width and height, floor, most, wrap turned off after TextScaled, UIScale, may end in "...", then as measured:
-- the drawn size, its lines, and whether it is whole
local MEASURED = {
	{ WORD, 150, 40, 12, 30, true, 1, true, 30, 1, false },
	{ WORD, 150, 40, 12, 30, true, 1, false, 30, 1, false },
	{ WORD, 70, 40, 12, 30, true, 1, true, 30, 1, false },
	{ WORD, 300, 40, 12, 30, true, 1, true, 30, 1, true },
	{ WORD, 150, 40, 12, 20, true, 1, true, 20, 1, false },
	{ WORD, 150, 40, 12, 30, true, 0.7, false, 21, 1, false },
	{ WORD, 150, 40, 12, 30, false, 1, false, 20, 2, true },
	{ WORD, 150, 40, 12, 30, false, 1, true, 20, 2, true },
	{ WORD, 150, 18, 12, 30, false, 1, true, 18, 1, true },
	{ WORD, 80, 14, 12, 30, false, 1, false, 12, 2, false }, -- its last word is left out, with no "..."
	{ WORD, 100, 26, 14, 30, false, 1, false, 14, 2, false },
	{ WORD, 100, 30, 14, 30, false, 1, false, 15, 2, true },
	{ WORD, 150, 40, 12, 30, false, 0.7, false, 14, 2, true },
	{ ONE, 60, 40, 12, 30, false, 1, false, 13, 1, true }, -- no word is broken to draw it larger
	{ ONE, 40, 18, 14, 30, false, 1, false, 14, 1, false },
	{ "King", 150, 24, 12, 30, false, 1, false, 24, 1, true },
}

return {
	scenes = {
		{
			"WordCut",
			function()
				local gui = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("HUD")
				local holder = Instance.new("Frame")
				holder.Name = "WordCut"
				holder.BackgroundTransparency = 1
				holder.Size = UDim2.fromOffset(320, 40)
				holder.Parent = gui
				local scaler = Instance.new("UIScale")
				scaler.Parent = holder
				local bad = {}
				-- a label that does not shrink grows with a larger text size, and only Medium was measured
				local medium = game:GetService("GuiService").PreferredTextSize
					== Enum.PreferredTextSize.Medium
				for i, m in MEASURED do
					local text, wide, tall, floor, most, off, scale, dots, size, lines, whole =
						table.unpack(m)
					scaler.Scale = scale
					local label = Instance.new("TextLabel")
					label.Size = UDim2.fromOffset(wide, tall)
					label.Font = Enum.Font.FredokaOne
					label.TextSize = 30
					local limit = Instance.new("UITextSizeConstraint")
					limit.MinTextSize, limit.MaxTextSize = floor, most
					limit.Parent = label
					label.Text = text
					label.TextWrapped = false -- before TextScaled it does nothing: TextScaled turns it on
					label.TextScaled = true
					if off then
						label.TextWrapped = false
					end
					label.TextTruncate = if dots
						then Enum.TextTruncate.AtEnd
						else Enum.TextTruncate.None
					label.Parent = holder
					local high = label.TextBounds.Y / lines
					if label.TextScaled == off or label.TextWrapped == off then
						table.insert(
							bad,
							`{i}: TextScaled {label.TextScaled}, TextWrapped {label.TextWrapped}`
						)
					elseif off and not medium then
					-- only the pair of settings is read
					elseif math.abs(high - size) > 1 or label.TextFits ~= whole then
						table.insert(
							bad,
							`{i}: {lines} line(s) of {high} px, whole {label.TextFits}; Studio {size} px, {whole}`
						)
					end
					label:Destroy()
				end
				holder:Destroy()
				if #bad > 0 then
					error("WordCut: not as measured in Studio. " .. table.concat(bad, "; "), 0)
				end
			end,
		},
	},
}
