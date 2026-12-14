--!nocheck
-- RecapBeforeAfter (issue 3093, switch recapBeforeAfter): the recap's muddy and clean pictures side by side on the
-- middle card, the strip, the side card and the tallest card (eight rows), and the naming card. Each scene fails (a
-- script error, which the gate counts) when the pair is missing or Next cat leaves the card or the screen.
local h = ...

local Recap = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Recap")

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			local shown = true
			local up = piece.Parent
			while up and up:IsA("GuiObject") do
				if not up.Visible then
					shown = false
					break
				end
				up = up.Parent
			end
			if shown then
				return piece
			end
		end
	end
	return nil
end

-- The pair shows, and Next cat is inside the card (or strip) and the screen.
local function holds(holderName)
	h.UIShim.advance(1.5) -- past the pop-in and the wipe
	local pair = find("BeforeAfter")
	if not pair then
		error("recapBeforeAfter: no before and after pair on the recap")
	end
	local before, after = pair:FindFirstChild("Before"), pair:FindFirstChild("After")
	if not before or not after then
		error("recapBeforeAfter: the pair is missing a picture")
	end
	local nextCat = find("NextCat")
	local holder = nextCat and nextCat:FindFirstAncestor(holderName)
	if nextCat and holder then
		local right = nextCat.AbsolutePosition.X + nextCat.AbsoluteSize.X
		local edge = holder.AbsolutePosition.X + holder.AbsoluteSize.X
		if right > edge + 0.5 then
			error(
				string.format(
					"recapBeforeAfter: Next cat ends at x %.1f past the %s's %.1f",
					right,
					holderName,
					edge
				)
			)
		end
		local camera = workspace.CurrentCamera
		local bottom = nextCat.AbsolutePosition.Y + nextCat.AbsoluteSize.Y
		if camera and bottom > camera.ViewportSize.Y + 0.5 then
			error(
				string.format("recapBeforeAfter: Next cat ends at y %.1f under the screen", bottom)
			)
		end
	end
end

local function rows(arrived)
	h.flag("recapCard", true)
	h.hud(true)
	h.UI.setCoins(999999)
	h.UI.showRecap({
		cat = "Marshmallow",
		rarity = "Legendary",
		coins = 80,
		grade = 3,
		speed = 12,
		early = 6,
		dirt = 20,
		bow = 8,
		bowTier = "Ribbon",
		tip = 15,
		bonus = 12,
		friends = 10,
		pass = 80,
		stars = 5,
		isNew = true,
		full = true,
		arrived = arrived,
	})
end

return {
	scenes = {
		{
			"RecapBeforeAfterFull",
			function()
				h.flag("recapBeforeAfter", true)
				h.flag("recapNextFit", true)
				h.recap(true)
				holds("Card")
			end,
		},
		{
			"RecapBeforeAfterStrip",
			function()
				h.flag("recapBeforeAfter", true)
				h.recap(false)
				holds("Strip")
			end,
		},
		{
			"RecapBeforeAfterRows",
			function()
				h.flag("recapBeforeAfter", true)
				h.flag("recapNextFit", true)
				rows(2)
				holds("Card")
			end,
		},
		{
			"RecapBeforeAfterSuds",
			function()
				h.flag("recapBeforeAfter", true)
				h.flag("recapCard", true)
				h.hud(true)
				h.UI.setCoins(0)
				h.UI.showRecap({
					cat = "Suds",
					rarity = "Common",
					coins = 0,
					tip = 0,
					bonus = 0,
					stars = 3,
					isNew = false,
					full = true,
					mascot = true,
				})
				holds("Card")
			end,
		},
		-- last: the side card (switch recapSide) stays on into any later scene of this file
		{
			"RecapBeforeAfterSide",
			function()
				h.flag("recapBeforeAfter", true)
				h.flag("recapSide", true)
				Recap.sideOnPhones = true
				h.recap(true)
				holds("Card")
			end,
		},
	},
}
