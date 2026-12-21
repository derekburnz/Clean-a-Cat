--!nocheck
-- RecapEven (issue 3501, switch recapEven): Derek 2026-12-17, "the boxes sizes are not consistent and some are longer
-- / miscentered", with a picture of an eight row recap whose last line had a short "Spa stations bonus" box beside a
-- wide "4x Coins and Golden Sponge" one. Each scene fails (a script error, which the gate counts) when two coin row
-- boxes differ in width by more than 1 px, when the grid's middle is more than 2 px from the row column's middle,
-- when a lone last row is off the middle (RecapLoneLeft, switch recapLoneLeft, issue 3735: off the left column), or
-- when a row's words come within 8 px of its amount or run out of it.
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

local function switches(side)
	h.flag("recapLoneLeft", side == true)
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
			"recapEven",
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
	-- Derek's picture: eight rows, the last line a short and a long one
	picture = {
		cat = "Jade",
		rarity = "Special",
		coins = 24,
		grade = 4,
		score = 4,
		speed = 2,
		early = 7,
		dirt = 20,
		bow = 12,
		bowTier = "Golden",
		tip = 11,
		bonus = 4,
		pass = 400,
		passLine = "4x Coins and Golden Sponge",
		stars = 4,
		isNew = false,
		full = true,
		arrived = 3,
	},
	-- seven rows, a lone last row, four digit amounts
	lone = {
		cat = "Muffin",
		rarity = "Rare",
		coins = 1200,
		speed = 600,
		dirt = 1200,
		tip = 8888,
		bonus = 2400,
		pass = 4800,
		passLine = "4x Coins and Golden Sponge",
		lucky = 960,
		stars = 5,
		score = 5,
		isNew = false,
		full = true,
		arrived = 2,
	},
}

local function check(what, side)
	h.UI.showRecap(CARDS[what])
	h.UIShim.advance(1.5) -- past the pop-in
	local card = find("Card", "Recap")
	if not card then
		error(`recapEven: {what}: no recap card`)
	end
	local rows = {}
	for _, row in card:GetDescendants() do
		if
			row:IsA("GuiObject")
			and string.sub(row.Name, 1, 4) == "Row_"
			and shownIn(row, playerGui())
		then
			table.insert(rows, row)
		end
	end
	if #rows < 5 then
		error(`recapEven: {what}: {#rows} coin rows, want five or more (two to a line)`)
	end
	local fails = {}
	local wide, narrow = -math.huge, math.huge
	local left, right = math.huge, -math.huge
	for _, row in rows do
		wide = math.max(wide, row.AbsoluteSize.X)
		narrow = math.min(narrow, row.AbsoluteSize.X)
		left = math.min(left, row.AbsolutePosition.X)
		right = math.max(right, row.AbsolutePosition.X + row.AbsoluteSize.X)
		local say, value = row:FindFirstChild("Say"), row:FindFirstChild("Value")
		if say and value then
			local gap = value.AbsolutePosition.X - (say.AbsolutePosition.X + say.AbsoluteSize.X)
			if gap < 8 then
				table.insert(
					fails,
					string.format("%s: words %.1f px from the amount", row.Name, gap)
				)
			end
			if
				value.AbsolutePosition.X + value.AbsoluteSize.X
				> row.AbsolutePosition.X + row.AbsoluteSize.X + 0.5
			then
				table.insert(fails, `{row.Name}: the amount runs out of its row`)
			end
		end
	end
	if wide - narrow > 1 then
		table.insert(fails, string.format("row boxes %.0f to %.0f px wide", narrow, wide))
	end
	local holder = rows[1].Parent and rows[1].Parent.Parent
	if holder and holder:IsA("GuiObject") then
		local mid = holder.AbsolutePosition.X + holder.AbsoluteSize.X / 2
		local off = (left + right) / 2 - mid
		if math.abs(off) > 2 then
			table.insert(fails, string.format("the grid stands %.1f px off the middle", off))
		end
		if #rows % 2 == 1 then
			local last = rows[1]
			for _, row in rows do
				if row.AbsolutePosition.Y > last.AbsolutePosition.Y then
					last = row
				end
			end
			-- in dev's switch state (--devstate) recapLoneLeft is pinned on: the lone row keeps to the left there
			if
				side
				or game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_recapLoneLeft") == true
			then
				-- (recapLoneLeft, issue 3735) the lone last row keeps to the left column
				local off = last.AbsolutePosition.X - left
				if math.abs(off) > 2 then
					table.insert(
						fails,
						string.format("the lone last row stands %.1f px off the left column", off)
					)
				end
			else
				local lone = last.AbsolutePosition.X + last.AbsoluteSize.X / 2 - mid
				if math.abs(lone) > 2 then
					table.insert(
						fails,
						string.format("the lone last row stands %.1f px off the middle", lone)
					)
				end
			end
		end
	end
	if #fails > 0 then
		error(`recapEven: {what} card: {table.concat(fails, "; ")}`)
	end
end

return {
	scenes = {
		{
			"RecapEvenPicture",
			function()
				switches()
				check("picture")
			end,
		},
		{
			"RecapEvenLone",
			function()
				switches()
				check("lone")
			end,
		},
		{
			"RecapLoneLeft",
			function()
				switches(true)
				check("lone", true)
			end,
		},
	},
	close = function()
		h.flag("recapLoneLeft", false) -- the RecapLoneLeft scene turns it on; put it back for the scenes after
		h.UI.closeAll()
	end,
}
