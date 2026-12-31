--!nocheck
-- RecapShampoo (issue 5416, switch recapShampoo): on the "Use Bubble Shampoo" quest the result card carries "Shampoo!"
-- with the pack's price in the spot of the next cat faces. The real RecapController decides and acts. Each scene fails
-- (a script error, which the gate counts) on a miss.
--   RecapShampoo      a new save's card (six coin rows) with cats waiting: one button in the card, picture, words and price
--                     whole, a tap size, over nothing, no face; Claim! has not moved; its tap closes the card, asks for
--                     the pack once and opens nothing
--   RecapShampooRow   a card with two coin rows, the same
--   RecapShampooFaces the faces, and no shampoo, with no coins, with some held, on another quest and with the switch off
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local RecapController = h.UIShim.require(CLIENT .. "Controllers.RecapController")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local MenuRules = h.UIShim.require(SHARED .. "MenuRules")
local SupplyRules = h.UIShim.require(SHARED .. "SupplyRules")
local QueueViewRules = h.UIShim.require(SHARED .. "QueueViewRules")
local Wallet = h.UIShim.require(SHARED .. "Wallet")
local player = game:GetService("Players").LocalPlayer

local SHAMPOO = GuideRules.TEN_BASE + 3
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
	"spaSupplies",
	"supplyShop",
	"shampooGoal",
	"shampooFirst",
	"shampooOn",
	"menuOnly",
	"goArrow",
	"goAfford",
	"arrowGate",
	"recapHireIn",
	"recapShampoo",
}

-- The card's look in live since: big stars, tidy rows, wide at every size (the new scenes have it).
local LOOK = { "recapStars", "recapTidy", "recapEven", "fiveStars", "starsPlain" }
local lookWas = nil

local handler = nil
local fetched = 0
local asked = {}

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
local function card(rows, coins, held)
	h.allButtons(true)
	for _, name in ON do
		h.flag(name, true)
	end
	look(true)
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
			SupplyController = {
				buy = function(item, place)
					table.insert(asked, `{item} {place}`)
				end,
			},
		})
		RecapController.Start()
	end
	fetched = 0
	asked = {}
	for _, name in
		{
			SupplyRules.ATTRIBUTE,
			SupplyRules.FIRST_ATTRIBUTE,
			Wallet.ATTRIBUTE,
			MenuRules.OPEN_ATTRIBUTE,
		}
	do
		if before[name] == nil then
			before[name] = player:GetAttribute(name) or false
		end
	end
	player:SetAttribute(SupplyRules.ATTRIBUTE, held)
	player:SetAttribute(SupplyRules.FIRST_ATTRIBUTE, true)
	player:SetAttribute(MenuRules.OPEN_ATTRIBUTE, true)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, SHAMPOO)
	h.UI.setCoins(coins or 85)
	player:SetAttribute(Wallet.ATTRIBUTE, coins or 85)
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
		score = 5,
		isNew = rows,
		earned = 31, -- the big stars
		full = true,
		arrived = 1,
	}, function() end)
	h.UIShim.advance(5) -- past the print, the walk-out and the pop-in
end

local function none(what)
	if #buttons("BuyShampoo") > 0 then
		error(`recapShampoo: {what}: "Shampoo!" shows`, 0)
	end
	if #buttons("PickFace") == 0 then
		error(`recapShampoo: {what}: no next cat face`, 0)
	end
end

local function check(rows)
	card(rows)
	local jo = buttons("BuyShampoo")
	if #jo ~= 1 then
		error(`recapShampoo: {#jo} such buttons on the card, not one`, 0)
	end
	if #buttons("PickFace") > 0 then
		error("recapShampoo: a next cat face stands by it", 0)
	end
	local view = workspace.CurrentCamera.ViewportSize
	local claim = buttons("NextCat")[1]
	local a0, a1 = box(jo[1])
	if jo[1].AbsoluteSize.X < 44 or jo[1].AbsoluteSize.Y < 44 - 0.5 then
		error(`recapShampoo: the button is {jo[1].AbsoluteSize}, under a tap size`, 0)
	end
	if a0.X < 0 or a0.Y < 0 or a1.X > view.X or a1.Y > view.Y then
		error("recapShampoo: the button runs off the screen", 0)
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
				error(`recapShampoo: the button lies over {piece:GetFullName()}`, 0)
			end
		end
	end
	return jo[1], claim
end

-- Claim!'s corner with the faces in its place, from a card with some held.
local function steady(rows, claim)
	local c0, c1 = box(claim)
	h.UI.closeAll()
	card(rows, 85, SupplyRules.text({ [SupplyRules.SHAMPOO] = 2 }))
	local d0, d1 = box(buttons("NextCat")[1])
	if (c0 - d0).Magnitude > 0.5 or (c1 - d1).Magnitude > 0.5 then
		error("recapShampoo: Claim! moved for the button", 0)
	end
	h.UI.closeAll()
end

local function scene(rows)
	return function()
		local button, claim = check(rows)
		if button:FindFirstAncestor("RecapPickIn") == nil or button.Text ~= "Shampoo!" then
			error("recapShampoo: the button is not in the card with its words", 0)
		end
		local price = button:FindFirstChild("Price")
		if price == nil or price.Amount.Text ~= "10" then
			error("recapShampoo: no price on the button", 0)
		end
		local a0, a1 = box(price)
		local b0, b1 = box(button)
		if a0.X < b0.X or a1.X > b1.X + 0.5 or not price.Amount.TextFits then
			error("recapShampoo: the price is cut", 0)
		end
		steady(rows, claim)
		button = check(rows)
		h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
		h.UIShim.advance(0.5)
		if h.UI.recapOpen() then
			error("recapShampoo: the card stays after the tap", 0)
		end
		if fetched > 0 then
			error("recapShampoo: the tap fetched a cat", 0)
		end
		if asked[1] ~= `{SupplyRules.SHAMPOO} recap` or #asked ~= 1 then
			error(`recapShampoo: the tap asked "{table.concat(asked, ", ")}", not one pack`, 0)
		end
		if h.UI.anyWindowOpen() then
			error("recapShampoo: a window opened", 0)
		end
		check(rows) -- the picture
	end
end

return {
	scenes = {
		{ "RecapShampoo", scene(true) },
		{ "RecapShampooRow", scene(false) },
		{
			"RecapShampooFaces",
			function()
				card(true, 85, SupplyRules.text({ [SupplyRules.SHAMPOO] = 2 }))
				none("some held")
				h.UI.closeAll()
				card(true)
				player:SetAttribute(SupplyRules.FIRST_ATTRIBUTE, nil)
				h.UI.setCoins(0)
				player:SetAttribute(Wallet.ATTRIBUTE, 0)
				h.UIShim.advance(1)
				none("too few coins")
				h.UI.closeAll()
				card(true)
				player:SetAttribute(GuideRules.AT_ATTRIBUTE, SHAMPOO + 1)
				h.UIShim.advance(1)
				none("bought under the open card")
				h.UI.closeAll()
				card(true)
				h.flag("recapShampoo", false)
				h.UIShim.advance(1)
				-- a size in dev's switch state may pin the switch
				if not LiveFlags.isOn("recapShampoo") then
					none("the switch off")
				end
			end,
		},
	},
	close = function()
		look(false)
		h.UI.closeAll()
		h.UI.setRecapHire(nil)
		h.UI.setRecapPickReady(nil)
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		for name, was in before do
			player:SetAttribute(name, was or nil)
		end
		table.clear(before)
		handler = nil
		Guide.check()
		GuideArrow.point(nil)
	end,
}
