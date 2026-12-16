--!nocheck
-- RecapStripFit (issue 3120): the recap strip at its widest, a Legendary cat's star split wash (three stars, the gold
-- "+4" pill and "+7 stars") with the before and after pair and a five figure coin total. At Largest text on a small
-- phone it ran Next cat 8.8 px off the right edge; the strip now squeezes its gaps, padding and shift first. Each
-- scene fails (a script error, which the gate counts) when any piece of the strip leaves the screen.
local h = ...

-- each switch as it was before these scenes set it, put back in close (uigate.mjs also does this since issue 2855;
-- kept here too so the file stands on its own, as TabRowStill does)
local before = {}
local function set(name, on)
	if before[name] == nil then
		before[name] = game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
			== true
	end
	h.flag(name, on)
end

local function strip()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Strip" and piece:IsA("GuiObject") and piece:FindFirstChild("NextCat") then
			return piece
		end
	end
	return nil
end

local function fits()
	h.UIShim.advance(1.5) -- past the pop-in and the wipe
	local holder = strip()
	if not holder or not holder.Visible then
		error("recapStripFit: no recap strip on show")
	end
	local camera = workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else math.huge
	local left = holder.AbsolutePosition.X
	local right = left + holder.AbsoluteSize.X
	if left < -0.5 or right > width + 0.5 then
		error(
			string.format(
				"recapStripFit: the strip spans x %.1f to %.1f on a %.0f px screen",
				left,
				right,
				width
			)
		)
	end
	local nextCat = holder:FindFirstChild("NextCat")
	if nextCat.AbsoluteSize.Y < 44 - 0.5 then
		error(
			string.format(
				"recapStripFit: Next cat is %.1f px tall, under the 44 px tap size",
				nextCat.AbsoluteSize.Y
			)
		)
	end
end

local function show(coins)
	set("starSplit", true)
	set("recapCard", true)
	set("recapSide", false)
	h.hud(true)
	h.UI.setCoins(999999)
	h.UI.showRecap({
		cat = "Marshmallow",
		rarity = "Legendary",
		coins = coins,
		tip = 15,
		bonus = 12,
		grade = 3,
		stars = 7,
		isNew = true,
		full = false,
	})
end

return {
	scenes = {
		{
			"RecapStripFitSplit",
			function()
				show(80)
				fits()
			end,
		},
		{
			"RecapStripFitWide",
			function()
				set("recapBeforeAfter", true)
				set("textSizeFit", true)
				show(48000)
				fits()
			end,
		},
	},
	close = function()
		for name, was in before do
			h.flag(name, was)
		end
		table.clear(before)
	end,
}
