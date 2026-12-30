--!nocheck
-- TomorrowRecap (issue 5316, switch tomorrowRecap): tomorrow's gift on the first result card after the tutorial, with the
-- real TomorrowController. A miss is a script error, which the gate counts.
--   TomorrowRecapWhen  not before 2:45, not on Suds's card, not on a second visit; once; then the Tomorrow card stays away
--   TomorrowRecapJo    the card with the most rows and "Hire Jo!": the total, Jo and Claim! have not moved
--   TomorrowRecap      a new player's card with the waiting cats' faces, the same
local h = ...

local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local CheckinRules = UIShim.require(SHARED .. "CheckinRules")
local GuideArrow = UIShim.require(CLIENT .. "UI.GuideArrow")
local QueueViewRules = UIShim.require(SHARED .. "QueueViewRules")
local RecapHireRules = UIShim.require(SHARED .. "RecapHireRules")
local SpaRules = UIShim.require(SHARED .. "SpaRules")
local StarterRules = UIShim.require(SHARED .. "StarterRules")
local TomorrowCard = UIShim.require(CLIENT .. "UI.TomorrowCard")
local player = game:GetService("Players").LocalPlayer

local END = SpaRules.TUTORIAL_ENDS_AT
local ON = {
	"recapCard",
	"recapCalm",
	"recapClaim",
	"claimPic",
	"recapMiddle",
	"recapTidy",
	"recapEven",
	"recapStars",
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
	"recapHire",
	"returnGift",
	"pets",
	"askQueue",
	"checkinCard",
	"checkinPlus",
	"checkinBest",
	"dailyRich",
	"dayTwoSure",
	"tomorrowSoon",
	"tomorrowRecap",
}
local FEW = {
	cat = "Cotton",
	rarity = "Common",
	coins = 8,
	speed = 6,
	early = 4,
	dirt = 5,
	bow = 4,
	bowTier = "Ribbon",
	tip = 6,
	bonus = 0,
	stars = 5,
	score = 5,
	earned = 31,
	isNew = true,
	full = true,
}
local MOST = {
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
}
local SUDS = {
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
}

local used = false
local closed = nil

local function want(what, got, wanted)
	if got ~= wanted then
		error(`tomorrowRecap: {what}: {tostring(got)}, not {tostring(wanted)}`, 0)
	end
end

local function find(name)
	for _, piece in player.PlayerGui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece:FindFirstAncestor("Recap") then
			local up, shown = piece, true
			while shown and up:IsA("GuiObject") do
				shown = up.Visible
				up = up.Parent
			end
			if shown and not piece:FindFirstAncestor("Strip") then
				return piece
			end
		end
	end
	return nil
end

local function start(visits, jo)
	used = true
	for _, name in ON do
		h.flag(name, true)
	end
	h.flag("recapBeforeAfter", false)
	h.allButtons(true)
	h.hud(true)
	h.UI.closeAll()
	h.UI.setToolRow(nil)
	h.UI.setWashStage(nil)
	h.UI.setCoins(999)
	GuideArrow.clear()
	h.UI.setRecapPickReady(function()
		return true
	end)
	h.UI.setRecapHire(function()
		return if jo then RecapHireRules.JO else nil
	end)
	h.UI.setQueue(
		QueueViewRules.cards(
			{ "Muffin", "Toffee", "Patches", "LilacCloud" },
			{},
			{},
			nil,
			{ 2, 4, 3, 2 }
		),
		"",
		{ [2] = true, [3] = true, [4] = true }
	)
	player:SetAttribute(StarterRules.VISITS_ATTRIBUTE, visits)
	player:SetAttribute(CheckinRules.READY_ATTRIBUTE, 1)
	player:SetAttribute(CheckinRules.DAYS_ATTRIBUTE, 0)
	local first = UIShim.world.find(CLIENT .. "Controllers.TomorrowController")
	local copy = first:Clone()
	copy.Parent = first.Parent
	local controller = UIShim.world.require(copy)
	copy.Parent = nil
	local function yes()
		return true
	end
	local function nothing() end
	controller.Init({
		-- an ask line whose screen is always free: the Tomorrow card comes at once when it may
		AskController = {
			on = yes,
			free = yes,
			between = yes,
			takeNow = yes,
			want = yes,
			done = nothing,
			drop = nothing,
		},
		RecapController = {
			closed = {
				Connect = function(_, fn)
					closed = fn
				end,
			},
		},
	})
	task.spawn(controller.Start)
end

local function card(recap)
	h.UI.showRecap(recap)
	UIShim.advance(3)
	return find("GiftBox")
end

local function spots(jo)
	local out = {}
	for _, name in { "Total", "NextCat", if jo then "HireJo" else "PickFace1" } do
		local piece = find(name)
		if piece == nil then
			error(`tomorrowRecap: no {name} on the card`, 0)
		end
		out[name] = { piece.AbsolutePosition, piece.AbsoluteSize }
	end
	return out
end

local function inside(piece, box)
	local a0, a1 = piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
	local b0, b1 = box.AbsolutePosition, box.AbsolutePosition + box.AbsoluteSize
	return a0.X >= b0.X - 0.5 and a0.Y >= b0.Y - 0.5 and a1.X <= b1.X + 0.5 and a1.Y <= b1.Y + 0.5
end

local function scene(recap, jo)
	return function()
		start(1, jo)
		want("the gift before the tutorial ends", card(recap), nil)
		local before = spots(jo)
		h.UI.closeAll()
		UIShim.advance(END, 1)
		local gift = card(recap)
		if gift == nil then
			error("tomorrowRecap: no gift on the card", 0)
		end
		for name, at in spots(jo) do
			if
				(at[1] - before[name][1]).Magnitude > 0.5
				or (at[2] - before[name][2]).Magnitude > 0.5
			then
				error(`tomorrowRecap: {name} moved for the gift`, 0)
			end
		end
		want("the coin rows beside it", find("Rows"), nil)
		want("its words", gift.Words.Text, "FREE EPIC PET!")
		want("its title", gift.Title.Text, "TOMORROW")
		if gift.Pic.AbsoluteSize.Y < 48 then
			error(`tomorrowRecap: the picture is {gift.Pic.AbsoluteSize.Y} px tall`, 0)
		end
		if gift.AbsolutePosition.Y + gift.AbsoluteSize.Y > find("NextCat").AbsolutePosition.Y then
			error("tomorrowRecap: the gift runs under Claim!", 0)
		end
		if not inside(gift, find("Card")) or not inside(gift.Pic, gift) then
			error("tomorrowRecap: the gift or its picture leaves its box", 0)
		end
	end
end

return {
	scenes = {
		{
			"TomorrowRecapWhen",
			function()
				start(2, false)
				UIShim.advance(END + 5, 1)
				want("the gift on a second visit", card(FEW), nil)
				h.UI.closeAll()
				start(1, false)
				want("the gift before the tutorial ends", card(FEW), nil)
				h.UI.closeAll()
				UIShim.advance(END, 1)
				want("the gift on Suds's card", card(SUDS), nil)
				h.UI.closeAll()
				want("the gift on the first customer's card", card(FEW) ~= nil, true)
				h.UI.closeAll()
				closed(false)
				UIShim.advance(10)
				want("the Tomorrow card after it", TomorrowCard.isShown(), false)
				want("the gift a second time", card(FEW), nil)
				want("the coin rows on the next card", find("Rows") ~= nil, true)
			end,
		},
		{ "TomorrowRecapJo", scene(MOST, true) },
		{ "TomorrowRecap", scene(FEW, false) },
	},
	close = function()
		if not used then
			return
		end
		used = false
		h.UI.closeAll()
		TomorrowCard.hide()
		h.UI.setRecapGift(nil, nil)
		h.UI.setRecapHire(nil)
		h.UI.setRecapPickReady(nil)
		h.UI.setQueue({}, "", {})
		for _, name in
			{
				StarterRules.VISITS_ATTRIBUTE,
				CheckinRules.READY_ATTRIBUTE,
				CheckinRules.DAYS_ATTRIBUTE,
			}
		do
			player:SetAttribute(name, nil)
		end
	end,
}
