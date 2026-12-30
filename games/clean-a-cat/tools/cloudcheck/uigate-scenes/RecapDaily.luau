--!nocheck
-- RecapDaily (issue 5354, switch recapDaily): on the "Claim a Daily gift" quest the result card carries "Daily gift!" in
-- the spot of the next cat faces, which took a player who washes on past the lit Rewards button. The real
-- RecapController decides and acts, the real GuideController puts the arrow. Each scene fails on a miss.
--   RecapDaily      a new save's card (six coin rows) with cats waiting: one Daily gift button, a tap size, over nothing,
--                   no face; Claim! has not moved; its tap closes the card, fetches no cat and opens Daily with the
--                   arrow on Claim
--   RecapDailyRow   a card with two coin rows, the same
--   RecapDailyFaces the faces, and no Daily gift, with none to claim, once it is claimed, on another quest and with the
--                   switch off
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local RecapController = h.UIShim.require(CLIENT .. "Controllers.RecapController")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local CheckinRules = h.UIShim.require(SHARED .. "CheckinRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local QueueViewRules = h.UIShim.require(SHARED .. "QueueViewRules")
local player = game:GetService("Players").LocalPlayer

local DAILY = GuideRules.TEN_BASE + 5
local before = {}
local ON = {
	"recapCard",
	"recapCalm",
	"recapMiddle",
	"recapClaim",
	"claimPic",
	"dirtLevels",
	"rarityMark",
	"customerCarry",
	"nextCatCarry",
	"queuePick",
	"counterLine",
	"recapControls",
	"recapPick",
	"recapPickWide",
	"washUiFixes",
	"guideQuest",
	"guideGo",
	"guideClaim",
	"gettingStarted",
	"goalPath",
	"goalVariety",
	"questTen",
	"questLead",
	"checkinCard",
	"checkinTap",
	"checkinShow",
	"checkinBest",
	"checkinToday",
	"checkinBig",
	"goArrow",
	"goAfford",
	"arrowGate",
	"recapDaily",
}

local handler = nil
local fetched = 0

local function shownNow(piece)
	local at = piece
	while at and at ~= player.PlayerGui do
		if (at:IsA("GuiObject") and not at.Visible) or (at:IsA("ScreenGui") and not at.Enabled) then
			return false
		end
		at = at.Parent
	end
	return true
end

-- Every button the card and its pill show whose name starts with `name`.
local function buttons(name)
	local out = {}
	for _, piece in player.PlayerGui:GetDescendants() do
		if
			piece:IsA("GuiButton")
			and string.sub(piece.Name, 1, #name) == name
			and piece:FindFirstAncestor("Recap")
			and not piece:FindFirstAncestor("Strip")
			and shownNow(piece)
		then
			table.insert(out, piece)
		end
	end
	return out
end

local function box(piece)
	return piece.AbsolutePosition, piece.AbsolutePosition + piece.AbsoluteSize
end

-- The card of a customer's wash with three cats waiting; `rows`: a new save's six coin rows.
local function card(rows, none)
	h.allButtons(true)
	for _, name in ON do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.setToolRow(nil)
	h.UI.closeAll()
	if handler == nil then
		RecapController.Init({
			ScrubController = {
				setRecapHandler = function(fn)
					handler = fn
				end,
			},
			CarryController = {
				pickReady = function()
					return true
				end,
				fetchNext = function()
					fetched += 1
				end,
			},
			GuideController = Guide,
		})
		RecapController.Start()
	end
	fetched = 0
	for _, name in { CheckinRules.READY_ATTRIBUTE, GuideRules.READY_ATTRIBUTE, GuideRules.AT_ATTRIBUTE } do
		if before[name] == nil then
			before[name] = player:GetAttribute(name) or false
		end
	end
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, DAILY)
	player:SetAttribute(CheckinRules.READY_ATTRIBUTE, if none then nil else 1)
	h.UI.setCheckin(if none then nil else 1, if none then 1 else 0, true)
	h.UI.setRecapPickReady(function()
		return true
	end)
	local line = { "Muffin", "Toffee", "Patches", "LilacCloud" }
	h.UI.setQueue(
		QueueViewRules.cards(line, {}, {}, nil, { 2, 4, 3, 2 }),
		"",
		{ [2] = true, [3] = true, [4] = true }
	)
	handler({
		cat = "Cotton",
		rarity = "Common",
		coins = 8,
		grade = if rows then 3 else nil,
		speed = if rows then 6 else nil,
		early = if rows then 4 else nil,
		dirt = if rows then 5 else nil,
		bow = if rows then 4 else nil,
		bowTier = if rows then "Ribbon" else nil,
		tip = 6,
		bonus = 0,
		stars = 5,
		score = if rows then 5 else nil,
		isNew = rows,
		full = true,
		arrived = 1,
	}, function() end)
	h.UIShim.advance(5) -- past the print, the walk-out and the pop-in
end

local function none(what)
	if #buttons("DailyGift") > 0 then
		error(`recapDaily: {what}: "Daily gift!" shows`, 0)
	end
	if #buttons("PickFace") == 0 then
		error(`recapDaily: {what}: no next cat face`, 0)
	end
end

local function check(rows)
	card(rows)
	local gift = buttons("DailyGift")
	if #gift ~= 1 then
		error(`recapDaily: {#gift} ways to the gift on the card, not one`, 0)
	end
	if #buttons("PickFace") > 0 then
		error("recapDaily: a next cat face stands by it", 0)
	end
	local view = workspace.CurrentCamera.ViewportSize
	local claim = buttons("NextCat")[1]
	local a0, a1 = box(gift[1])
	if gift[1].AbsoluteSize.X < 44 or gift[1].AbsoluteSize.Y < 44 - 0.5 then
		error(`recapDaily: the button is {gift[1].AbsoluteSize}, under a tap size`, 0)
	end
	if a0.X < 0 or a0.Y < 0 or a1.X > view.X or a1.Y > view.Y then
		error("recapDaily: the button runs off the screen", 0)
	end
	for _, piece in player.PlayerGui:GetDescendants() do
		if
			(
				piece:IsA("GuiButton")
				or (piece:IsA("TextLabel") and piece.Text ~= "")
				or piece.Name == "Total"
			)
			and piece:FindFirstAncestor("Recap")
			and piece ~= gift[1]
			and not piece:IsDescendantOf(gift[1])
			and piece.AbsoluteSize.X > 0
			and piece.AbsoluteSize.X < view.X * 0.9
			and shownNow(piece)
		then
			local b0, b1 = box(piece)
			if
				math.min(a1.X, b1.X) - math.max(a0.X, b0.X) > 0.5
				and math.min(a1.Y, b1.Y) - math.max(a0.Y, b0.Y) > 0.5
			then
				error(`recapDaily: the button lies over {piece:GetFullName()}`, 0)
			end
		end
	end
	return gift[1], claim
end

-- Claim!'s corner with the faces in its place, from a card with no gift to claim.
local function steady(rows, claim)
	local c0, c1 = box(claim)
	h.UI.closeAll()
	card(rows, true)
	local d0, d1 = box(buttons("NextCat")[1])
	if (c0 - d0).Magnitude > 0.5 or (c1 - d1).Magnitude > 0.5 then
		error("recapDaily: Claim! moved for the button", 0)
	end
	h.UI.closeAll()
end

local function tap(rows)
	local gift = check(rows)
	h.UIShim.fire(h.UIShim.eventOf(gift, "Activated"))
	h.UIShim.advance(0.5)
	if h.UI.recapOpen() then
		error("recapDaily: the card stays after the tap", 0)
	end
	if fetched > 0 then
		error("recapDaily: the tap fetched a cat", 0)
	end
	if not h.UI.isOpen("Checkin") then
		error("recapDaily: the tap did not open Daily", 0)
	end
	Guide.check()
	h.UIShim.advance(0.5)
	local on = GuideArrow.pointed()
	if on == nil or on.Name ~= "Claim" or not on:IsDescendantOf(h.UI.windowFrame("Checkin")) then
		error("recapDaily: no arrow on Claim in Daily", 0)
	end
	h.UI.closeAll()
end

local function scene(rows)
	return function()
		local _, claim = check(rows)
		steady(rows, claim)
		tap(rows)
		check(rows) -- the picture
	end
end

return {
	scenes = {
		{ "RecapDaily", scene(true) },
		{ "RecapDailyRow", scene(false) },
		{
			"RecapDailyFaces",
			function()
				card(true, true)
				none("no gift to claim")
				h.UI.closeAll()
				card(true)
				player:SetAttribute(CheckinRules.READY_ATTRIBUTE, nil)
				h.UIShim.advance(1)
				none("claimed under the open card")
				h.UI.closeAll()
				card(true)
				player:SetAttribute(GuideRules.AT_ATTRIBUTE, DAILY + 1)
				h.UIShim.advance(1)
				none("another quest")
				h.UI.closeAll()
				card(true)
				h.flag("recapDaily", false)
				h.UIShim.advance(1)
				-- a size in dev's switch state may pin the switch
				if not LiveFlags.isOn("recapDaily") then
					none("the switch off")
				end
			end,
		},
	},
	close = function()
		h.UI.closeAll()
		h.UI.setRecapHire(nil)
		h.UI.setRecapPickReady(nil)
		for name, was in before do
			player:SetAttribute(name, was or nil)
		end
		table.clear(before)
		if handler then
			h.UI.setCheckin(nil, 0, true)
		end
		handler = nil
		Guide.check()
		GuideArrow.point(nil)
	end,
}
