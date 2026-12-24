--!nocheck
-- RecapClaim (issue 3333, switch recapClaim): a customer's recap card says "Claim!" on its green button, and the
-- waiting cats' faces are still there to tap. Each scene fails (a script error, which the gate counts) when the
-- button does not say Claim!, when its words are wider than the button or the button leaves the card or the screen,
-- when it is under the 44 px tap size, or when two cats wait to be picked and fewer faces show than with the switch
-- off. The strip scene checks the one line card the same way. Suds's naming card keeps "Open the spa!".
local h = ...

local NEEDS = { "customerCarry", "nextCatCarry", "queuePick", "counterLine", "recapControls" }

local function shownIn(piece, gui)
	local up = piece
	while up and up ~= gui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		if up:IsA("ScreenGui") and not up.Enabled then
			return false
		end
		up = up.Parent
	end
	return true
end

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function find(name)
	local root = gui()
	for _, piece in root:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and shownIn(piece, root) then
			return piece
		end
	end
	return nil
end

local function faces()
	local root = gui()
	local count = 0
	for _, piece in root:GetDescendants() do
		if
			piece:IsA("GuiButton")
			and string.sub(piece.Name, 1, 8) == "PickFace"
			and shownIn(piece, root)
		then
			count += 1
		end
	end
	return count
end

local function switches()
	for _, name in { "recapCard", "recapCalm", "recapNextFit", "dirtLevels", "rarityMark" } do
		h.flag(name, true)
	end
	for _, name in NEEDS do
		h.flag(name, true)
	end
	h.flag("recapPick", true)
	h.flag("recapPickWide", true)
	h.hud(true)
	h.UI.setToolRow(nil)
	h.UI.setCoins(999999)
end

local function waiting(line)
	local QueueViewRules = h.UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
	local cards = QueueViewRules.cards(line, {}, {}, nil, { 2, 4, 3, 2, 1 })
	local pickable = {}
	for place = 2, #line do
		pickable[place] = true
	end
	h.UI.setRecapPickReady(function()
		return true
	end)
	h.UI.setQueue(cards, "", pickable)
end

local function recap(full, mascot)
	h.UI.showRecap({
		cat = if mascot then "Suds" else "Cotton",
		rarity = "Common",
		coins = 8,
		tip = 2,
		bonus = 0,
		stars = 2,
		isNew = false,
		full = full,
		mascot = mascot,
		arrived = 1,
	})
	h.UIShim.advance(1.5) -- past the pop-in
end

-- The shown button says `say`, holds its words, is a tap size and is on the screen (and inside `inside`).
local function checkButton(say, inside)
	local button = find("NextCat")
	if not button then
		error("recapClaim: no button on the recap")
	end
	if button.Text ~= say then
		error(string.format("recapClaim: the button says %q, not %q", button.Text, say))
	end
	local view = workspace.CurrentCamera.ViewportSize
	local b0, b1 = button.AbsolutePosition, button.AbsolutePosition + button.AbsoluteSize
	if button.AbsoluteSize.X < 44 or button.AbsoluteSize.Y < 44 then
		error(
			string.format(
				"recapClaim: the button is %.1f x %.1f px, under the 44 px tap size",
				button.AbsoluteSize.X,
				button.AbsoluteSize.Y
			)
		)
	end
	if b0.X < 0 or b0.Y < 0 or b1.X > view.X + 0.5 or b1.Y > view.Y + 0.5 then
		error("recapClaim: the button runs off the screen")
	end
	local holder = find(inside)
	if holder then
		local c0, c1 = holder.AbsolutePosition, holder.AbsolutePosition + holder.AbsoluteSize
		if b0.X < c0.X - 0.5 or b1.X > c1.X + 0.5 or b0.Y < c0.Y - 0.5 or b1.Y > c1.Y + 4.5 then
			error(string.format("recapClaim: the button leaves the %s", inside))
		end
	end
	-- the words fit as drawn (TextBounds already holds the player's text size), with a tenth of room on top since the
	-- gate draws text a little narrower than a phone does
	local need = button.TextBounds.X * 1.1
	if need > button.AbsoluteSize.X then
		error(
			string.format(
				"recapClaim: %q needs %.0f px and the button is %.0f px wide",
				say,
				need,
				button.AbsoluteSize.X
			)
		)
	end
end

return {
	scenes = {
		{
			"RecapClaimCard",
			function()
				switches()
				waiting({ "Muffin", "Toffee", "Patches", "LilacCloud" })
				local pinned = game:GetService("ReplicatedStorage")
					:GetAttribute("UIGatePin_recapClaim")
				local before = nil
				if not pinned then
					h.flag("recapClaim", false)
					recap(true)
					checkButton("Next cat", "Card")
					before = faces()
				end
				h.flag("recapClaim", true)
				recap(true)
				checkButton("Claim!", "Card")
				local now = faces()
				if before ~= nil and now < before then
					error(
						string.format(
							"recapClaim: %d waiting cat faces with Claim!, %d without",
							now,
							before
						)
					)
				end
				if now < 1 then
					error("recapClaim: no waiting cat face beside Claim!")
				end
			end,
		},
		{
			"RecapClaimStrip",
			function()
				switches()
				waiting({ "Muffin" })
				h.flag("recapClaim", true)
				recap(false)
				local strip = find("NextCat")
				if strip and strip:FindFirstAncestor("Card") == nil then
					checkButton("Claim!", nil)
				else
					-- (recapEvery in dev's state) every recap is the full card: the card it is, then
					checkButton("Claim!", "Card")
				end
			end,
		},
		{
			-- (claimPic, issue 4263) the coin picture on Claim!, left of the word and inside the button
			"RecapClaimPic",
			function()
				switches()
				waiting({ "Muffin" })
				h.flag("recapClaim", true)
				h.flag("claimPic", true)
				recap(true)
				checkButton("Claim!", "Card")
				local button = find("NextCat")
				local pic = button:FindFirstChild("ClaimPic")
				if not (pic and pic.Visible) then
					error("claimPic: no coin picture on Claim!")
				end
				local icon = pic:FindFirstChild("Icon")
				if not (icon and icon:IsA("ImageLabel") and icon.Image ~= "") then
					error("claimPic: the picture on Claim! is not an uploaded image")
				end
				local left, right =
					pic.AbsolutePosition.X, pic.AbsolutePosition.X + pic.AbsoluteSize.X
				if left < button.AbsolutePosition.X or pic.AbsoluteSize.X < 16 then
					error("claimPic: the coin picture leaves the button or is too small to read")
				end
				local pad = button:FindFirstChildOfClass("UIPadding")
				local scale = button.AbsoluteSize.Y / button.Size.Y.Offset
				local inner0 = button.AbsolutePosition.X + pad.PaddingLeft.Offset * scale
				local inner1 = button.AbsolutePosition.X
					+ button.AbsoluteSize.X
					- pad.PaddingRight.Offset * scale
				local words0 = (inner0 + inner1) / 2 - button.TextBounds.X * 1.1 / 2
				if words0 < right then
					error(
						string.format(
							"claimPic: the word starts %.0f px under the coin picture",
							right - words0
						)
					)
				end
			end,
		},
		{
			"RecapClaimSuds",
			function()
				switches()
				waiting({ "Muffin" })
				h.flag("recapClaim", true)
				recap(true, true)
				checkButton("Open the spa!", "Card")
			end,
		},
	},
	close = function()
		h.UI.setRecapPickReady(nil)
		h.UI.setQueue({}, "", {})
	end,
}
