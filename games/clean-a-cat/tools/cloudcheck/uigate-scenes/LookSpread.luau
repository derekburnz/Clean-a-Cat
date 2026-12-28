--!nocheck
-- LookSpread (issue 4685, switch lookSpread): hidden menu pieces that arrive when the frame is full get their warm
-- colours in later frames, or in the very step their window is shown, and end up as pieces coloured at once do. The
-- scene fails (a script error, which the gate counts) when a hidden piece does not wait, when a piece on screen does,
-- when one is still purple the moment its window shows, or when any colour differs from the one step's.
local h = ...

local PURPLE_INK, PURPLE_FILL = Color3.fromHex("45226B"), Color3.fromHex("DCC8F2")

local function lookTurns()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.LookTurns")
end

-- A small window in the old purple: a face with a gradient, and words with the old thin edge and an outline.
local function window(name, shown, root)
	local card = Instance.new("Frame")
	card.Name = name
	card.Size = UDim2.fromOffset(220, 80)
	card.Position = UDim2.fromOffset(200, 140)
	card.BackgroundColor3 = PURPLE_FILL
	card.Visible = shown
	for row = 1, 4 do
		local words = Instance.new("TextLabel")
		words.Name = "Row" .. row
		words.Size = UDim2.fromOffset(200, 18)
		words.Position = UDim2.fromOffset(10, row * 18 - 14)
		words.BackgroundTransparency = 1
		words.Text = "Row " .. row
		words.TextSize = 16
		words.TextColor3 = PURPLE_INK
		words.TextStrokeColor3 = PURPLE_INK
		local face = Instance.new("UIGradient")
		face.Color = ColorSequence.new(PURPLE_FILL, Color3.new(1, 1, 1))
		face.Parent = words
		words.Parent = card
	end
	card.Parent = root
	return card
end

local function colours(card)
	local out = { card.BackgroundColor3:ToHex() }
	for row = 1, 4 do
		local words = card:FindFirstChild("Row" .. row)
		table.insert(out, words.TextColor3:ToHex())
		table.insert(out, words.TextStrokeColor3:ToHex())
		table.insert(
			out,
			words:FindFirstChildOfClass("UIGradient").Color.Keypoints[1].Value:ToHex()
		)
	end
	return table.concat(out, " ")
end

local made = {}
local function clear()
	for _, card in made do
		card:Destroy()
	end
	table.clear(made)
	h.UIShim.workSeconds = 0
end

return {
	scenes = {
		{
			"LookSpreadHidden",
			function()
				h.flag("warmTheme", true)
				h.flag("lookOnce", true)
				h.flag("lookSpread", true)
				h.hud(true)
				local LookTurns = lookTurns()
				local root = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
					:FindFirstChild("HUD")
				-- one look that takes a tenth of a second of the game's clock: the frame is full after it
				local slow = LookTurns.new(function()
					h.UIShim.work += 1
				end)
				local function fill()
					h.UIShim.workSeconds = 0.1
					slow.add(root)
					h.UIShim.workSeconds = 0
				end
				local function keep(card)
					table.insert(made, card)
					return card
				end

				local want = colours(keep(window("LookAtOnce", false, root)))
				local raw = colours(keep(window("LookNever", false, nil)))
				if want == raw then
					error(
						"lookSpread: the warm theme changed nothing, so this scene proves nothing"
					)
				end

				fill()
				local onScreen = keep(window("LookOnScreen", true, root))
				if colours(onScreen) ~= want then
					error("lookSpread: a window on screen did not get its colours at once")
				end
				local later = keep(window("LookLater", false, root))
				local opened = keep(window("LookOpened", false, root))
				if LookTurns.waiting() == 0 or colours(later) == want then
					error("lookSpread: hidden pieces did not wait although the frame was full")
				end
				opened.Visible = true
				if colours(opened) ~= want then
					error("lookSpread: a window that opened still showed " .. colours(opened))
				end
				h.UIShim.advance(0.5)
				if LookTurns.waiting() ~= 0 then
					error(string.format("lookSpread: %d pieces still wait", LookTurns.waiting()))
				end
				if colours(later) ~= want then
					error(
						string.format("lookSpread: %s in turns, %s at once", colours(later), want)
					)
				end
				clear()
			end,
		},
	},
}
