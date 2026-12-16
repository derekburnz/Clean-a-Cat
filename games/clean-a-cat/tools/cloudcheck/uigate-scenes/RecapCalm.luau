--!nocheck
-- RecapCalm (issue 3182, switch recapCalm): a special visitor's recap with its crate popup waiting behind it, and the
-- popup once the card has closed. The first scene shows a common cat's card, then the special visitor's (more rows,
-- a bigger total), and fails (a script error, which the gate counts) when Next cat's corner moved between the two or
-- when the crate popup is up over the card. The second fails when the popup never shows after the card closes.
local h = ...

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

local function switches()
	for _, name in
		{ "recapCard", "recapCalm", "recapBeforeAfter", "recapNextFit", "rewardPop", "toastCards" }
	do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.setCoins(999999)
end

-- Next cat's bottom right corner once the card has settled.
local function corner()
	h.UIShim.advance(1.5) -- past the pop-in
	local nextCat = find("NextCat")
	if not nextCat or not nextCat:FindFirstAncestor("Card") then
		error("recapCalm: no Next cat on the recap card")
	end
	local camera = workspace.CurrentCamera
	local at = nextCat.AbsolutePosition + nextCat.AbsoluteSize
	if camera and (at.X > camera.ViewportSize.X + 0.5 or at.Y > camera.ViewportSize.Y + 0.5) then
		error(string.format("recapCalm: Next cat ends at %.1f, %.1f off the screen", at.X, at.Y))
	end
	return at
end

local function common()
	h.UI.showRecap({
		cat = "Cotton",
		rarity = "Common",
		coins = 8,
		tip = 0,
		bonus = 0,
		stars = 1,
		isNew = false,
		full = true,
		arrived = 1,
	})
end

local function special()
	h.UI.showRecap({
		cat = "Jade",
		rarity = "Special",
		coins = 480,
		grade = 3,
		speed = 60,
		dirt = 120,
		bow = 40,
		bowTier = "Ribbon",
		tip = 150,
		bonus = 90,
		stars = 5,
		isNew = true,
		full = true,
		arrived = 4,
	})
end

return {
	scenes = {
		{
			"RecapCalmSpecial",
			function()
				switches()
				common()
				local first = corner()
				special()
				h.UI.toast("Jade left you a crate! Tap it to open", "info", "Jade")
				local second = corner()
				-- On the shortest phone (705 x 338) the two cards cannot share one line: the tall card's top stops
				-- under the coin pill and the small card's bottom stops at the screen's, 9 px apart. A fifth of the
				-- 45 px button is allowed there, so the same tap still lands on it; everywhere else 2 px.
				local camera = workspace.CurrentCamera
				local slack = if camera and camera.ViewportSize.Y < 360 then 10 else 2
				if (first - second).Magnitude > slack then
					error(
						string.format(
							"recapCalm: Next cat's corner moved from %.1f, %.1f to %.1f, %.1f",
							first.X,
							first.Y,
							second.X,
							second.Y
						)
					)
				end
				if h.UI.popShown() then
					error("recapCalm: the crate popup is up over the recap card")
				end
			end,
		},
		{
			"RecapCalmCratePop",
			function()
				switches()
				special()
				h.UI.toast("Jade left you a crate! Tap it to open", "info", "Jade")
				h.UIShim.advance(1.5)
				if h.UI.popShown() then
					error("recapCalm: the crate popup is up over the recap card")
				end
				h.UI.closeAll() -- the card closes: now the popup shows
				h.UIShim.advance(2) -- (popsWait, on in dev's state) once the player has stood free a moment
				if not h.UI.popShown() then
					error("recapCalm: the crate popup never showed after the recap closed")
				end
			end,
		},
	},
	-- (issue 3202) These scenes leave a crate popup waiting (the recap holds it; with popsWait, on in dev's state, it
	-- then waits until the player stands free). Left there, it came up in a later scene: in the full run at every
	-- dev state size RewardBurstCoins found that old popup closing, not its own, and failed. Tap away whatever
	-- still waits, as a player would.
	close = function()
		for _ = 1, 8 do
			if h.UI.popsHeld() == 0 and not h.UI.popShown() then
				break
			end
			if h.UI.popShown() then
				h.UI.closePop()
			end
			h.UIShim.advance(2)
		end
	end,
}
