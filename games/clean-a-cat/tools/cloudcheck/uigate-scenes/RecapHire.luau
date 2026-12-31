--!nocheck
-- RecapHire (issue 5168, switch recapHire): on the "Hire Jo" quest the result card carries "Hire Jo!" in the spot of the
-- next cat faces, which took a player who washes on past the lit Helpers button. The real RecapController decides and
-- acts, the real GuideController puts the arrow. Each scene fails (a script error, which the gate counts) on a miss.
--   RecapHire      a new save's card (six coin rows) with cats waiting: one Jo button, a tap size, over nothing, no face;
--                  Claim! has not moved; its tap closes the card, fetches no cat and opens Helpers with the arrow on Hire
--   RecapHireRow   a card with two coin rows, the same
--   RecapHireIn    (recapHireIn) the button is in the card, with its words, by Claim! at every size, not beside the card
--   RecapHireNow   (recapHireNow) with his price on it, whole; its tap asks for Jo at once, from the card, and opens nothing
--   RecapHireFaces the faces, and no Jo, with too few coins, once he is hired, on another quest and with the switch off
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local RecapController = h.UIShim.require(CLIENT .. "Controllers.RecapController")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local HelperViewRules = h.UIShim.require(SHARED .. "HelperViewRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local MenuRules = h.UIShim.require(SHARED .. "MenuRules")
local QueueViewRules = h.UIShim.require(SHARED .. "QueueViewRules")
local Wallet = h.UIShim.require(SHARED .. "Wallet")
local player = game:GetService("Players").LocalPlayer

local HIRE = GuideRules.VARIETY_BASE + 2
local JO = "WorkerLevel_Jo"
local joWas = nil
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
	"helpersWindow",
	"workers",
	"menuOnly",
	"goArrow",
	"goAfford",
	"hireLead",
	"joPrice",
	"arrowGate",
	"recapHire",
}

-- The card's look in live since: big stars, tidy rows, wide at every size (the new scenes have it).
local LOOK = { "recapStars", "recapTidy", "recapEven", "fiveStars", "starsPlain" }
local lookWas = nil

local handler = nil
local fetched = 0
local asked = {}
local isIn, isNow = false, false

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

-- The new scenes' look on, or each of its switches back to what the size had.
local function look(on)
	if on and lookWas == nil then
		lookWas = {}
		for _, name in LOOK do
			lookWas[name] = LiveFlags.isOn(name)
			h.flag(name, true)
		end
	elseif not on and lookWas then
		for name, was in lookWas do
			h.flag(name, was)
		end
		lookWas = nil
	end
end

-- The card of a customer's wash with three cats waiting; `rows`: a new save's six coin rows.
local function card(rows, coins)
	h.allButtons(true)
	for _, name in ON do
		h.flag(name, true)
	end
	look(isIn)
	h.flag("recapHireIn", isIn)
	h.flag("recapHireNow", isNow)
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
			HelpersController = {
				hire = function(id, place)
					table.insert(asked, `{id} {place}`)
					return true
				end,
			},
		})
		RecapController.Start()
	end
	fetched = 0
	asked = {}
	if joWas == nil then
		joWas = player:GetAttribute(JO)
	end
	player:SetAttribute(JO, nil)
	player:SetAttribute(MenuRules.OPEN_ATTRIBUTE, true)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, HIRE)
	h.UI.setCoins(coins or 325)
	player:SetAttribute(Wallet.ATTRIBUTE, coins or 325)
	h.UI.setHelpers(
		HelperViewRules.rows(function(name)
			return player:GetAttribute(name)
		end, {}, LiveFlags.isOn),
		true,
		true
	)
	h.UI.setRecapPickReady(function()
		return true
	end)
	local line = { "Muffin", "Toffee", "Patches", "LilacCloud" }
	h.UI.setQueue(
		QueueViewRules.cards(line, {}, { 2, 4, 3, 2 }),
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
		score = if rows or isIn then 5 else nil,
		isNew = rows,
		earned = if isIn then 31 else nil, -- the big stars
		full = true,
		arrived = 1,
	}, function() end)
	h.UIShim.advance(5) -- past the print, the walk-out and the pop-in
end

local function none(what)
	if #buttons("HireJo") > 0 then
		error(`recapHire: {what}: "Hire Jo!" shows`, 0)
	end
	if #buttons("PickFace") == 0 then
		error(`recapHire: {what}: no next cat face`, 0)
	end
end

local function check(rows)
	card(rows)
	local jo = buttons("HireJo")
	if #jo ~= 1 then
		error(`recapHire: {#jo} ways to Jo on the card, not one`, 0)
	end
	if #buttons("PickFace") > 0 then
		error("recapHire: a next cat face stands by Jo", 0)
	end
	local view = workspace.CurrentCamera.ViewportSize
	local claim = buttons("NextCat")[1]
	local a0, a1 = box(jo[1])
	if jo[1].AbsoluteSize.X < 44 or jo[1].AbsoluteSize.Y < 44 - 0.5 then
		error(`recapHire: Jo's button is {jo[1].AbsoluteSize}, under a tap size`, 0)
	end
	if a0.X < 0 or a0.Y < 0 or a1.X > view.X or a1.Y > view.Y then
		error("recapHire: Jo's button runs off the screen", 0)
	end
	for _, piece in player.PlayerGui:GetDescendants() do
		if
			(
				piece:IsA("GuiButton")
				or (piece:IsA("TextLabel") and piece.Text ~= "")
				or piece.Name == "Total"
			)
			and piece:FindFirstAncestor("Recap")
			and piece ~= jo[1]
			and not piece:IsDescendantOf(jo[1])
			and piece.AbsoluteSize.X > 0
			and piece.AbsoluteSize.X < view.X * 0.9
			and shownNow(piece)
		then
			local b0, b1 = box(piece)
			if
				math.min(a1.X, b1.X) - math.max(a0.X, b0.X) > 0.5
				and math.min(a1.Y, b1.Y) - math.max(a0.Y, b0.Y) > 0.5
			then
				error(`recapHire: Jo's button lies over {piece:GetFullName()}`, 0)
			end
		end
	end
	return jo[1], claim
end

-- Claim!'s corner with the faces in place of Jo, from a card short of coins.
local function steady(rows, claim)
	local c0, c1 = box(claim)
	h.UI.closeAll()
	card(rows, 20)
	local d0, d1 = box(buttons("NextCat")[1])
	if (c0 - d0).Magnitude > 0.5 or (c1 - d1).Magnitude > 0.5 then
		error("recapHire: Claim! moved for Jo's button", 0)
	end
	h.UI.closeAll()
end

local function tap(rows)
	local jo = check(rows)
	local named = jo:FindFirstChild("Price") ~= nil
	h.UIShim.fire(h.UIShim.eventOf(jo, "Activated"))
	h.UIShim.advance(0.5)
	if h.UI.recapOpen() then
		error("recapHire: the card stays after the tap", 0)
	end
	if fetched > 0 then
		error("recapHire: the tap fetched a cat", 0)
	end
	if named then
		if asked[1] ~= "Jo recap" or #asked ~= 1 then
			error(`recapHireNow: the tap asked "{table.concat(asked, ", ")}", not for Jo once`, 0)
		end
		if h.UI.isOpen("Helpers") then
			error("recapHireNow: Helpers opened", 0)
		end
		return
	end
	if #asked > 0 then
		error("recapHire: a button with no price hired", 0)
	end
	if not h.UI.isOpen("Helpers") then
		error("recapHire: the tap did not open Helpers", 0)
	end
	Guide.check()
	h.UIShim.advance(0.5)
	local on = GuideArrow.pointed()
	if on == nil or on.Name ~= "Hire" then
		error("recapHire: no arrow on Hire in Helpers", 0)
	end
	h.UI.closeAll()
end

-- The button in the card with its words, and with `priced` his price whole on it and clear of the words.
local function inCard(rows, priced)
	return function()
		isIn, isNow = true, priced
		local jo, claim = check(rows)
		if jo:FindFirstAncestor("RecapPickIn") == nil or jo.Text ~= "Hire Jo!" then
			error("recapHireIn: the button is not in the card with its words", 0)
		end
		if priced then
			local price = jo:FindFirstChild("Price")
			if price == nil or price.Amount.Text ~= "300" then
				error("recapHireNow: no price on the button", 0)
			end
			local a0, a1 = box(price)
			local b0, b1 = box(jo)
			if a0.X < b0.X or a1.X > b1.X + 0.5 or not price.Amount.TextFits then
				error("recapHireNow: the price is cut", 0)
			end
		end
		steady(rows, claim)
		tap(rows)
		check(rows) -- the picture
		isIn, isNow = false, false
	end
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
		{ "RecapHire", scene(true) },
		{ "RecapHireRow", scene(false) },
		{ "RecapHireIn", inCard(true, false) },
		{ "RecapHireNow", inCard(true, true) },
		{ "RecapHireNowRow", inCard(false, true) },
		{
			"RecapHireFaces",
			function()
				card(true, 20)
				none("too few coins")
				h.UI.closeAll()
				card(true)
				player:SetAttribute(JO, 1)
				player:SetAttribute(GuideRules.AT_ATTRIBUTE, HIRE + 1)
				h.UIShim.advance(1)
				none("Jo hired under the open card")
				h.UI.closeAll()
				card(true)
				h.flag("recapHire", false)
				h.UIShim.advance(1)
				-- a size in dev's switch state may pin the switch
				if not LiveFlags.isOn("recapHire") then
					none("the switch off")
				end
			end,
		},
	},
	close = function()
		isIn, isNow = false, false
		look(false)
		h.UI.closeAll()
		h.UI.setRecapHire(nil)
		h.UI.setRecapPickReady(nil)
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		if joWas ~= nil then
			player:SetAttribute(JO, joWas)
			joWas = nil
			player:SetAttribute(MenuRules.OPEN_ATTRIBUTE, nil)
		end
		handler = nil
		Guide.check()
		GuideArrow.point(nil)
	end,
}
