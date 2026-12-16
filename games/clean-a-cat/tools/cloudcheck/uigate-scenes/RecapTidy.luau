--!nocheck
-- RecapTidy (issue 3242, switch recapTidy): what the recapMiddle fix (issue 3223) left over. Each scene fails (a
-- script error, which the gate counts) when a coin row's words come within 8 px of its amount, when a card's middle is
-- more than 4 px from the middle of the room under the top bar, when the card with its X leaves the room, when on a
-- tablet, desktop or TV the card is under 45% of the room's height, or when Next cat's corner moves between cards.
local h = ...

local NEEDS = { "customerCarry", "nextCatCarry", "queuePick", "counterLine", "recapControls" }
local PROBE = false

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
			"recapTidy",
			"textSizeFit",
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

local CARDS = {
	-- a common cat: two rows
	common = {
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
	},
	-- five rows (two to a line on a phone), the doubled tip worth three digits beside its long words
	tip = {
		cat = "Muffin",
		rarity = "Rare",
		coins = 120,
		speed = 60,
		dirt = 120,
		tip = 888,
		bonus = 240,
		stars = 5,
		score = 5,
		isNew = false,
		full = true,
		arrived = 2,
	},
	-- nine rows, every amount three or four digits
	nine = {
		cat = "Jade",
		rarity = "Special",
		coins = 480,
		grade = 3,
		speed = 160,
		dirt = 120,
		bow = 140,
		bowTier = "Ribbon",
		tip = 1500,
		bonus = 900,
		friends = 120,
		pass = 480,
		lucky = 960,
		stars = 5,
		score = 5,
		isNew = true,
		full = true,
		arrived = 4,
	},
}

local notes = {}

-- Shows a card and checks it; returns Next cat's far corner.
local function check(what)
	h.UI.showRecap(CARDS[what])
	h.UIShim.advance(1.5) -- past the pop-in
	local layer = find("Recap")
	local card = find("Card", "Recap")
	local nextCat = find("NextCat", "Card")
	local close = find("Close", "Card")
	if not (layer and card and nextCat and close) then
		error(`recapTidy: {what}: no recap card with Next cat and an X`)
	end
	local fails = {}
	local room0, room1 = layer.AbsolutePosition, layer.AbsolutePosition + layer.AbsoluteSize
	local card0, card1 = card.AbsolutePosition, card.AbsolutePosition + card.AbsoluteSize
	local offX = (card0.X + card1.X) / 2 - (room0.X + room1.X) / 2
	local offY = (card0.Y + card1.Y) / 2 - (room0.Y + room1.Y) / 2
	if math.abs(offX) > 4 or math.abs(offY) > 4 then
		table.insert(
			fails,
			string.format("middle %.1f px right and %.1f px below the room's", offX, offY)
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
		table.insert(
			fails,
			string.format(
				"card with its X spans %.0f, %.0f to %.0f, %.0f, out of the room %.0f, %.0f to %.0f, %.0f",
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
	-- every coin row: its words end 8 px or more before its amount, and both stay inside the row
	local least, leastRow, rows, smallest = math.huge, "", 0, math.huge
	for _, row in card:GetDescendants() do
		if row:IsA("GuiObject") and string.sub(row.Name, 1, 4) == "Row_" then
			local say, value = row:FindFirstChild("Say"), row:FindFirstChild("Value")
			if say and value then
				rows += 1
				local gap = value.AbsolutePosition.X - (say.AbsolutePosition.X + say.AbsoluteSize.X)
				if gap < least then
					least, leastRow = gap, row.Name
				end
				smallest = math.min(smallest, say.AbsoluteSize.Y)
				-- (issue 3249) the doubled tip row has its short words, so it never has to shrink far
				if row.Name == "Row_tip" and string.find(say.Text, "doubled", 1, true) then
					table.insert(fails, `Row_tip still says "{say.Text}"`)
				end
				if say.TextTruncate ~= Enum.TextTruncate.None then
					table.insert(fails, `{row.Name}: the words are cut short`)
				end
				if
					value.AbsolutePosition.X + value.AbsoluteSize.X
					> row.AbsolutePosition.X + row.AbsoluteSize.X + 0.5
				then
					table.insert(fails, `{row.Name}: the amount runs out of its row`)
				end
			end
		end
	end
	if rows == 0 then
		table.insert(fails, "no coin rows")
	elseif least < 8 then
		table.insert(fails, string.format("%s: words %.1f px from the amount", leastRow, least))
	end
	local share = card.AbsoluteSize.Y / layer.AbsoluteSize.Y
	local camera = workspace.CurrentCamera
	local phone = camera and camera.ViewportSize.Y < 420
	if not phone and share < 0.45 then
		table.insert(
			fails,
			string.format(
				"card %.0f px tall in a room of %.0f (%.0f%%)",
				card.AbsoluteSize.Y,
				layer.AbsoluteSize.Y,
				share * 100
			)
		)
	end
	table.insert(
		notes,
		string.format(
			"%s off %.0f,%.0f gap %.0f txt %.0f card %.0fx%.0f %.0f%%",
			what,
			offX,
			offY,
			least,
			smallest,
			card.AbsoluteSize.X,
			card.AbsoluteSize.Y,
			share * 100
		)
	)
	if #fails > 0 then
		error(`recapTidy: {what} card: {table.concat(fails, "; ")}`)
	end
	return nextCat.AbsolutePosition + nextCat.AbsoluteSize
end

local function same(a, b, whatA, whatB)
	if (a - b).Magnitude > 2 then
		error(
			string.format(
				"recapTidy: Next cat's corner moves between the %s and %s cards: %.1f, %.1f and %.1f, %.1f",
				whatA,
				whatB,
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
			"RecapTidyRows",
			function()
				switches()
				notes = {}
				local ok, problem = pcall(function()
					local common = check("common")
					local tip = check("tip")
					same(common, tip, "common", "doubled tip")
				end)
				if PROBE then
					error(
						table.concat(notes, " | ")
							.. (if ok then "" else " !! " .. tostring(problem))
					)
				elseif not ok then
					error(problem, 0)
				end
			end,
		},
		{
			"RecapTidyNine",
			function()
				switches()
				notes = {}
				local ok, problem = pcall(function()
					local common = check("common")
					local nine = check("nine")
					same(common, nine, "common", "nine row")
				end)
				if PROBE then
					error(
						table.concat(notes, " | ")
							.. (if ok then "" else " !! " .. tostring(problem))
					)
				elseif not ok then
					error(problem, 0)
				end
			end,
		},
		{
			"RecapTidyFaces",
			function()
				-- four cats wait: the grown card on a tablet or a TV still leaves the waiting cat faces their place
				switches()
				notes = {}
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
				for _, what in { "common", "nine" } do
					check(what)
					local count = 0
					for _, piece in playerGui():GetDescendants() do
						if
							piece:IsA("GuiButton")
							and string.sub(piece.Name, 1, 8) == "PickFace"
							and shownIn(piece, playerGui())
						then
							count += 1
							local layer = find("Recap")
							local at, size = piece.AbsolutePosition, piece.AbsoluteSize
							if
								math.min(size.X, size.Y) < 44
								or at.X < layer.AbsolutePosition.X
								or at.X + size.X
									> layer.AbsolutePosition.X + layer.AbsoluteSize.X
							then
								error(
									string.format(
										"recapTidy: %s card: face %s is %.0f px at %.0f, out of the room or too small",
										what,
										piece.Name,
										size.X,
										at.X
									)
								)
							end
						end
					end
					if count < 2 then
						error(
							`recapTidy: {what} card: {count} waiting cat faces show, with three cats to pick`
						)
					end
				end
			end,
		},
	},
	close = function()
		h.UI.setRecapPickReady(nil)
		h.UI.closeAll()
	end,
}
