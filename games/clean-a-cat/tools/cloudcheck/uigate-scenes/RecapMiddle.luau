--!nocheck
-- RecapMiddle (issue 3223, switch recapMiddle; Derek's phone test 2026-12-15: the recap card sat in the bottom half of
-- an iPhone 14 with its foot on the screen's edge). Each scene fails (a script error, which the gate counts) when the
-- card's middle is more than a few px from the middle of the room under the top bar, when the card with its X leaves
-- the room, when the coin pill still shows beside it, when a common cat's card and a special visitor's differ in size
-- or put Next cat at different spots, or, with cats waiting, when fewer than two faces show on a phone.
local h = ...

local NEEDS = { "customerCarry", "nextCatCarry", "queuePick", "counterLine", "recapControls" }

local function playerGui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function shownIn(piece, gui)
	local up = piece
	while up and up ~= gui do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function find(name, under)
	local gui = playerGui()
	for _, piece in gui:GetDescendants() do
		if
			piece.Name == name
			and piece:IsA("GuiObject")
			and shownIn(piece, gui)
			and (under == nil or piece:FindFirstAncestor(under))
		then
			return piece
		end
	end
	return nil
end

local function switches()
	for _, name in
		{
			"recapCard",
			"recapCalm",
			"recapBeforeAfter",
			"recapNextFit",
			"dirtLevels",
			"rarityMark",
			"recapPick",
			"recapPickWide",
			"recapMiddle",
		}
	do
		h.flag(name, true)
	end
	for _, name in NEEDS do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.setToolRow(nil)
	h.UI.setCoins(999999)
end

local function common()
	h.UI.showRecap({
		cat = "Cotton",
		rarity = "Common",
		coins = 8,
		tip = 2,
		bonus = 0,
		stars = 2,
		score = 2,
		isNew = false,
		full = true,
		arrived = 1,
	})
	h.UIShim.advance(1.5) -- past the pop-in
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
		score = 5,
		isNew = true,
		full = true,
		arrived = 4,
	})
	h.UIShim.advance(1.5)
end

-- The card's box and Next cat's far corner, checked against the room (the recap's layer, under the top bar).
local function measure(what)
	local layer = find("Recap")
	local card = find("Card", "Recap")
	local nextCat = find("NextCat", "Card")
	local close = find("Close", "Card")
	if not (layer and card and nextCat and close) then
		error(`recapMiddle: {what}: no recap card with Next cat and an X`)
	end
	local room0, room1 = layer.AbsolutePosition, layer.AbsolutePosition + layer.AbsoluteSize
	local card0, card1 = card.AbsolutePosition, card.AbsolutePosition + card.AbsoluteSize
	local offX = (card0.X + card1.X) / 2 - (room0.X + room1.X) / 2
	local offY = (card0.Y + card1.Y) / 2 - (room0.Y + room1.Y) / 2
	if math.abs(offX) > 2 or math.abs(offY) > 3 then
		error(
			string.format(
				"recapMiddle: %s: the card's middle is %.1f px right and %.1f px below the room's",
				what,
				offX,
				offY
			)
		)
	end
	local x0, x1 = close.AbsolutePosition, close.AbsolutePosition + close.AbsoluteSize
	local left, top = math.min(card0.X, x0.X), math.min(card0.Y, x0.Y)
	local right, bottom = math.max(card1.X, x1.X), math.max(card1.Y, x1.Y)
	if
		left < room0.X - 0.5
		or top < room0.Y - 0.5
		or right > room1.X + 0.5
		or bottom > room1.Y + 0.5
	then
		error(
			string.format(
				"recapMiddle: %s: the card with its X spans %.1f, %.1f to %.1f, %.1f, out of the room %.1f, %.1f to %.1f, %.1f",
				what,
				left,
				top,
				right,
				bottom,
				room0.X,
				room0.Y,
				room1.X,
				room1.Y
			)
		)
	end
	if find("Coins", "HUD") then
		error(`recapMiddle: {what}: the coin pill still shows beside the card`)
	end
	return card.AbsoluteSize, nextCat.AbsolutePosition + nextCat.AbsoluteSize, layer.AbsoluteSize
end

local function same(what, a, b, slack)
	if (a - b).Magnitude > slack then
		error(
			string.format(
				"recapMiddle: %s differs between the two cards: %.1f, %.1f and %.1f, %.1f",
				what,
				a.X,
				a.Y,
				b.X,
				b.Y
			)
		)
	end
end

return {
	scenes = {
		{
			"RecapMiddleSteady",
			function()
				-- a common cat's card (two rows), then a special visitor's (seven rows, a big total, New!)
				switches()
				common()
				local size1, corner1, room = measure("common card")
				special()
				local size2, corner2 = measure("special card")
				same("Next cat's corner", corner1, corner2, 2)
				local camera = workspace.CurrentCamera
				local phone = camera and camera.ViewportSize.Y < 420
				if phone then
					same("the card's size", size1, size2, 2)
					-- a phone's card uses most of the room
					if size2.X < 0.8 * room.X or size2.Y < 0.7 * room.Y then
						error(
							string.format(
								"recapMiddle: the card is %.0f x %.0f px in a room of %.0f x %.0f",
								size2.X,
								size2.Y,
								room.X,
								room.Y
							)
						)
					end
				end
			end,
		},
		{
			"RecapMiddleFaces",
			function()
				-- four cats wait: the faces stand inside the card on a phone, and the card stays in the middle
				switches()
				local QueueViewRules = h.UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
				local line = { "Muffin", "Toffee", "Patches", "LilacCloud" }
				local cards = QueueViewRules.cards(line, {}, {}, nil, { 2, 4, 3, 2, 1 })
				local pickable = {}
				for place = 2, #line do
					pickable[place] = true
				end
				h.UI.setRecapPickReady(function()
					return true
				end)
				h.UI.setQueue(cards, "", pickable)
				common()
				measure("card with faces")
				local count = 0
				for _, piece in playerGui():GetDescendants() do
					if
						piece:IsA("GuiButton")
						and string.sub(piece.Name, 1, 8) == "PickFace"
						and shownIn(piece, playerGui())
					then
						count += 1
						if math.min(piece.AbsoluteSize.X, piece.AbsoluteSize.Y) < 44 then
							error(
								string.format(
									"recapMiddle: face %s is %.1f px",
									piece.Name,
									piece.AbsoluteSize.X
								)
							)
						end
					end
				end
				if count < 2 then
					error(`recapMiddle: {count} waiting cat faces show, with three cats to pick`)
				end
			end,
		},
	},
	close = function()
		h.UI.setRecapPickReady(nil)
		h.UI.closeAll()
	end,
}
