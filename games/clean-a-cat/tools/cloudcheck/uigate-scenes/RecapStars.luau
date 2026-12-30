--!nocheck
-- RecapStars (issue 4762, switch recapStars): the wash card's score as five big stars. Each scene fails (a script
-- error, which the gate counts) when the card does not show five stars with as many gold ones as the score, when a
-- star is not taller than the total and Claim!, when the score is said again (the corner badge, "3/5"), when the
-- rows' coins do not add up to the total, when a row's words or joined pictures come under its amount, when the total
-- or Claim! leaves the card or the room, when Claim! is not there in the card's first frame, when rows that do not
-- fit do not scroll, or when the bar and the fade that say so (issue 4813) are not in view before any touch, cover a
-- whole row's amount, stay at the list's end or show beside rows that fit.
local h = ...

local ON = {
	"recapCard",
	"recapCalm",
	"recapClaim",
	"claimPic",
	"recapMiddle",
	"recapTidy",
	"recapEven",
	"recapLoneLeft",
	"recapPick",
	"recapPickWide",
	"textSizeFit",
	"dirtLevels",
	"rarityMark",
	"fiveStars",
	"starsPlain",
	"customerCarry",
	"nextCatCarry",
	"queuePick",
	"counterLine",
	"recapControls",
	"recapStars",
}

local CARDS = {
	-- a plain wash with no bonus: 1 of 5
	plain = {
		cat = "Cotton",
		rarity = "Common",
		coins = 8,
		tip = 2,
		bonus = 0,
		stars = 1,
		score = 1,
		earned = 1,
		isNew = false,
		full = true,
	},
	-- 3 of 5 with a few bonuses: they are one row
	three = {
		cat = "Muffin",
		rarity = "Rare",
		coins = 120,
		speed = 7,
		early = 12,
		dirt = 30,
		tip = 18,
		bonus = 24,
		stars = 5,
		score = 3,
		earned = 7,
		isNew = true,
		full = true,
	},
	-- every line there is, and 5 of 5
	most = {
		cat = "Jade",
		rarity = "Special",
		coins = 4800,
		speed = 1600,
		early = 480,
		dirt = 1200,
		bow = 1400,
		bowTier = "Ribbon",
		tip = 1500,
		bonus = 9000,
		friends = 1200,
		pass = 4800,
		passLine = "4x Coins and Golden Sponge",
		plus = 480,
		opening = 250,
		lucky = 9600,
		event = 1200,
		day = 1500,
		supply = 1200,
		stars = 9,
		score = 5,
		earned = 31,
		isNew = true,
		full = true,
	},
	suds = {
		cat = "Suds",
		rarity = "Common",
		coins = 0,
		tip = 0,
		bonus = 0,
		stars = 5,
		score = 5,
		earned = 31,
		isNew = false,
		full = true,
		mascot = true,
	},
}

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function shownIn(piece, root)
	local up = piece
	while up and up ~= root do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function find(name, under)
	local root = gui()
	for _, piece in root:GetDescendants() do
		if
			piece.Name == name
			and piece:IsA("GuiObject")
			and shownIn(piece, root)
			and piece:FindFirstAncestor(under)
		then
			return piece
		end
	end
	return nil
end

local function right(piece)
	return piece.AbsolutePosition.X + piece.AbsoluteSize.X
end
local function bottom(piece)
	return piece.AbsolutePosition.Y + piece.AbsoluteSize.Y
end

local function inside(piece, box, slack)
	return piece.AbsolutePosition.X >= box.AbsolutePosition.X - slack
		and piece.AbsolutePosition.Y >= box.AbsolutePosition.Y - slack
		and right(piece) <= right(box) + slack
		and bottom(piece) <= bottom(box) + slack
end

local function waiting()
	local QueueViewRules = h.UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
	local line = { "Muffin", "Toffee", "Patches", "LilacCloud" }
	h.UI.setRecapPickReady(function()
		return true
	end)
	h.UI.setQueue(QueueViewRules.cards(line, {}, {}, nil, { 2, 4, 3, 2, 1 }), "", {
		[2] = true,
		[3] = true,
		[4] = true,
	})
end

local function show(what)
	for _, name in ON do
		h.flag(name, true)
	end
	h.flag("recapBeforeAfter", false)
	h.hud(true)
	h.UI.setToolRow(nil)
	h.UI.setCoins(999999)
	if what ~= "suds" then
		waiting()
	end
	local recap = CARDS[what]
	h.UI.showRecap(recap)
	local claim = find("NextCat", "Card")
	if not (claim and claim.Active and claim.Visible) then
		error(`recapStars: {what}: no Claim! in the card's first frame`)
	end
	h.UIShim.advance(3) -- past the stars and their burst
	return recap
end

-- (issue 4813) the bar at the scrolling rows' side and the fade over the cut one
local function checkMore(scroll, fail)
	local card = find("Card", "Recap")
	local track, fade = find("ScrollTrack", "RowsBox"), find("MoreFade", "RowsBox")
	local thumb = track and track:FindFirstChild("Thumb")
	if not (thumb and thumb.Visible and thumb.AbsoluteSize.Y > 0) then
		fail("no scroll bar in view before a touch")
		return
	elseif not fade then
		fail("no fade over the cut row")
		return
	end
	if scroll.ScrollBarThickness ~= 0 then
		fail("the list's own bar shows beside the track")
	end
	if not inside(track, card, 0.5) or not inside(thumb, track, 0.5) then
		fail("the scroll bar leaves the card")
	end
	if thumb.AbsoluteSize.Y >= track.AbsoluteSize.Y - 1 then
		fail("the bar is as long as its track: it says nothing is below")
	end
	local whole, cut = 0, 0
	for _, row in scroll:GetDescendants() do
		if row:IsA("GuiObject") and string.sub(row.Name, 1, 4) == "Row_" then
			local value = row:FindFirstChild("Value")
			if right(row) > track.AbsolutePosition.X then
				fail("%s runs under the scroll bar", row.Name)
			end
			if bottom(row) <= bottom(scroll) + 0.5 then
				whole += 1
				if bottom(value) > fade.AbsolutePosition.Y + 2 then
					fail("%s: the fade lies on its amount", row.Name)
				end
			elseif row.AbsolutePosition.Y < bottom(scroll) then
				cut += 1
			end
		end
	end
	if whole == 0 or cut == 0 then
		fail("%d whole rows in view and %d cut ones", whole, cut)
	end
	-- down to the end: the thumb is at its track's foot and the fade is gone; then back up. In both units the engine may
	-- count CanvasPosition in (issue 5336; Studio: on-screen px)
	local top = thumb.AbsolutePosition.Y
	for _, screenPx in { true, false } do
		h.UIShim.canvasInScreenPx = screenPx
		local reach = scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y
		local unit = if screenPx then 1 else track.AbsoluteSize.X / 12
		scroll.CanvasPosition = Vector2.new(0, reach / unit)
		h.UIShim.advance(0.1)
		if thumb.AbsolutePosition.Y <= top or math.abs(bottom(thumb) - bottom(track)) > 1.5 then
			fail("the bar does not follow the list to its end (screen px: %s)", tostring(screenPx))
		end
		if fade.Visible then
			fail("the fade stays at the list's end (screen px: %s)", tostring(screenPx))
		end
		scroll.CanvasPosition = Vector2.zero
		h.UIShim.advance(0.1)
		if not fade.Visible or math.abs(thumb.AbsolutePosition.Y - top) > 1 then
			fail("the bar and the fade do not come back at the top")
		end
	end
	h.UIShim.canvasInScreenPx = nil
end

local function check(what)
	local recap = show(what)
	local fails = {}
	local function fail(...)
		table.insert(fails, string.format(...))
	end
	local card, layer = find("Card", "Recap"), find("Recap", "Root") or find("Card", "Recap").Parent
	local claim, stars = find("NextCat", "Card"), find("Stars", "Card")
	local gold, empty, side = 0, 0, math.huge
	for _, box in stars:GetChildren() do
		if box:IsA("GuiObject") then
			local isGold = box:FindFirstChild("Gold") ~= nil
			gold += if isGold then 1 else 0
			empty += if isGold then 0 else 1
			local picture = box:FindFirstChild(if isGold then "Gold" else "Empty")
			side = math.min(side, picture.AbsoluteSize.X, picture.AbsoluteSize.Y)
			if not (picture.Visible and picture:FindFirstChild("Icon")) then
				fail("%s shows no picture", box.Name)
			end
			if not inside(box, card, 0.5) then
				fail("%s leaves the card", box.Name)
			end
		end
	end
	if gold ~= recap.score or gold + empty ~= 5 then
		fail("%d gold and %d empty stars for %d of 5", gold, empty, recap.score)
	end
	if stars:FindFirstChild("Burst", true) then
		fail("the burst is still there")
	end
	local total = find("Total", "Card")
	for _, piece in { claim, total or claim } do
		if side <= piece.AbsoluteSize.Y then
			fail("a star is %.0f px and %s is %.0f px tall", side, piece.Name, piece.AbsoluteSize.Y)
		end
		if not inside(piece, card, 0.5) or not inside(piece, layer, 0.5) then
			fail("%s leaves the card or the room", piece.Name)
		end
	end
	if claim.AbsoluteSize.Y < 44 or claim.AbsoluteSize.X < 44 then
		fail("Claim! is under the 44 px tap")
	end
	if find("Badge", "Card") or find("Earned", "Card") or find("Bonus", "Card") then
		fail("the score is said again beside the stars")
	end
	-- the rows add up to the total, and nothing in one runs into its amount
	local sum, rows = 0, 0
	for _, row in card:GetDescendants() do
		if
			row:IsA("GuiObject")
			and string.sub(row.Name, 1, 4) == "Row_"
			and shownIn(row, gui())
		then
			rows += 1
			local say, value = row:FindFirstChild("Say"), row:FindFirstChild("Value")
			sum += tonumber(string.sub(value.Text, 2))
			local edge = right(say)
			for _, piece in row:GetChildren() do
				if string.sub(piece.Name, 1, 7) == "Joined_" then
					if piece.AbsolutePosition.X < right(say) then
						fail("%s: %s lies on the words", row.Name, piece.Name)
					end
					edge = math.max(edge, right(piece))
				end
			end
			if value.AbsolutePosition.X - edge < 4 then
				fail("%s: %.0f px before the amount", row.Name, value.AbsolutePosition.X - edge)
			end
			if say.TextTruncate ~= Enum.TextTruncate.None then
				fail("%s: the words are cut short", row.Name)
			end
		end
	end
	if not recap.mascot then
		local said = tonumber(string.sub(find("Amount", "Total").Text, 2))
		if sum ~= said then
			fail("the rows add up to %d and the total says %d", sum, said)
		end
	end
	local scroll = find("RowsScroll", "Card")
	if scroll then
		checkMore(scroll, fail)
	elseif find("ScrollTrack", "Card") or find("MoreFade", "Card") then
		fail("a scroll bar or a fade beside rows that fit")
	end
	if what == "most" then
		if not scroll then
			-- a big screen has room for all of them
			if workspace.CurrentCamera.ViewportSize.Y < 420 then
				fail("%d rows on a phone and no scroll", rows)
			elseif bottom(find("Rows", "Card")) > claim.AbsolutePosition.Y then
				fail("the rows run under Claim!")
			end
		elseif scroll.AbsoluteCanvasSize.Y <= scroll.AbsoluteSize.Y + 4 then
			fail("the scroll has nothing to scroll to")
		elseif bottom(scroll) > claim.AbsolutePosition.Y then
			fail("the rows' list runs under Claim!")
		end
	elseif scroll then
		fail("%d rows scroll", rows)
	end
	if #fails > 0 then
		error(`recapStars: {what}: {table.concat(fails, "; ")}`, 0)
	end
	return claim.AbsolutePosition + claim.AbsoluteSize
end

return {
	scenes = {
		{
			"RecapStarsPlain",
			function()
				check("plain")
			end,
		},
		{
			"RecapStarsThree",
			function()
				local plain = check("plain")
				local three = check("three")
				if (plain - three).Magnitude > 2 then
					error("recapStars: Claim! moves between two cards")
				end
			end,
		},
		{
			"RecapStarsMost",
			function()
				check("most")
			end,
		},
		{
			"RecapStarsSuds",
			function()
				check("suds")
			end,
		},
		{
			-- the stars still fill when the gate looks: the pops and the burst draw nothing off the card's row
			"RecapStarsBurst",
			function()
				show("three")
				task.delay(0.3, function()
					h.UI.showRecap(CARDS.most)
				end)
				task.delay(0.3 + 0.12 + 0.13 * 4 + 0.28 + 0.2, function()
					local burst = find("Burst", "Stars")
					local claim = find("NextCat", "Card")
					if
						not (burst and #burst:GetChildren() >= 5)
						and not game:GetService("GuiService").ReducedMotionEnabled
					then
						error("recapStars: no burst at 5 of 5")
					end
					if not claim or not claim.Active then
						error("recapStars: Claim! waits for the stars")
					end
				end)
			end,
		},
	},
	close = function()
		h.UI.setRecapPickReady(nil)
		h.UI.setQueue({}, "", {})
	end,
}
