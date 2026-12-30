--!nocheck
-- MomentOffer (issue 5142, switch momentOffer): the next coin pass as one small row on a wash recap, and in the card of
-- an item the player is short of coins for in Build and Supplies. The real controller runs. A scene fails (a script
-- error) when the row is missing where it has room, covers or moves anything (the total, the waiting faces and Claim!
-- stand where they do with the switch off), is under the 44 px tap, is as big as Claim!, says another number than the
-- wash's own, stands on two cards, or shows on more than one recap in three, to an owner of every coin pass, or after
-- its prompt was closed. Also (issue 5386) when a recap with the row does not tell the server so once, or one without it does.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local MomentOfferRules = h.UIShim.require("ReplicatedStorage.Shared.MomentOfferRules")
local Passes = h.UIShim.require("ReplicatedStorage.Shared.Passes")
local storage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local RUNGS = { DoubleCoins = 5, TripleCoins = 20, QuadCoins = 40 }
local RECAP = {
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
local BUILD = {
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"buildRead",
	"buildPrice",
	"builds",
	"toolsBoard",
	"bowTiers",
	"tubBuilds",
	"dirtLevels",
	"buildCatalogue",
	"tierSlots",
	"bigSteps",
	"waitSeats",
	"buildLines",
	"spaTiers",
	"buildPieces",
	"menuIcons",
	"lockDark",
	"tierBar",
	"tierClear",
	"lockTierText",
	"buildTrack",
	"buildPin",
	"bigBuild",
	"buildNow",
	"buildKeep",
	"shortRed",
	"buildBits",
	"spaSide",
	"spaTiersFree",
}

local function wash(isNew)
	return {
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
		isNew = isNew,
		full = true,
	}
end

local function gui()
	return player:FindFirstChildOfClass("PlayerGui")
end

local function shown(piece)
	local up = piece
	while up and up ~= gui() do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		up = up.Parent
	end
	return true
end

local function all(name)
	local out = {}
	for _, piece in gui():GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and shown(piece) then
			table.insert(out, piece)
		end
	end
	return out
end

local function under(name, above)
	for _, piece in all(name) do
		if piece:FindFirstAncestor(above) then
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

local function touch(a, b)
	return a.AbsolutePosition.X < right(b) - 0.5
		and b.AbsolutePosition.X < right(a) - 0.5
		and a.AbsolutePosition.Y < bottom(b) - 0.5
		and b.AbsolutePosition.Y < bottom(a) - 0.5
end

-- what the controller sends ReportShop: the gate has no server, so its remotes are ours while these scenes run
local Remotes = h.UIShim.require("ReplicatedStorage.Shared.Remotes")
local realEvent = Remotes.event
local told = {}

local started = false
local function start(owned, flags)
	rawset(Remotes, "event", function(name)
		return {
			FireServer = function(_, ...)
				table.insert(told, table.concat({ name, ... }, " "))
			end,
		}
	end)
	h.hud(true)
	for _, name in flags do
		h.flag(name, true)
	end
	for _, name in { "passes", "coinLadder", "quadCoins", "momentOffer" } do
		h.flag(name, true)
	end
	for key, price in RUNGS do
		storage:SetAttribute(Passes.PRICE_PREFIX .. key, price)
		player:SetAttribute(Passes.ATTRIBUTE_PREFIX .. key, if owned then true else nil)
	end
	player:SetAttribute("TutorialDone", true)
	if not started then
		started = true
		h.UIShim.require(CLIENT .. "Controllers.MomentOfferController").Start()
	end
end

-- The one row on screen, checked for what every place needs of it; nil when there is none.
local function row(where, says)
	local rows = all("MomentOffer")
	if #rows > 1 then
		error(`MomentOffer: {where}: {#rows} rows on screen`)
	end
	local one = rows[1]
	if one == nil then
		return nil
	end
	if one.AbsoluteSize.X < 44 or one.AbsoluteSize.Y < 44 then
		error(`MomentOffer: {where}: {one.AbsoluteSize.Y} px tall, under the tap`)
	end
	if one:GetAttribute("Says") ~= says then
		error(`MomentOffer: {where}: says "{one:GetAttribute("Says")}", not "{says}"`)
	end
	if one:GetAttribute("RobuxBuy") ~= true then
		error(`MomentOffer: {where}: a gamepad could pick it first`)
	end
	for _, words in { "Top", "Under", "Robux" } do
		local label = one:FindFirstChild(words, true)
		if label and label.TextBounds.X > label.AbsoluteSize.X + 0.5 then
			error(`MomentOffer: {where}: "{label.Text}" is wider than its room`)
		end
	end
	return one
end

local function waiting()
	local QueueViewRules = h.UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
	h.UI.setRecapPickReady(function()
		return true
	end)
	local line = { "Muffin", "Toffee", "Patches", "LilacCloud" }
	h.UI.setQueue(QueueViewRules.cards(line, {}, {}, nil, { 2, 4, 3, 2, 1 }), "", {
		[2] = true,
		[3] = true,
		[4] = true,
	})
end

local function recap(isNew)
	table.clear(told)
	h.UI.showRecap(wash(isNew))
	h.UIShim.advance(3)
	local want = if #all("MomentOffer") > 0 then "ReportShop offer DoubleCoins recap" else ""
	if table.concat(told, ", ") ~= want then
		error(`MomentOffer: a recap told the server "{table.concat(told, ", ")}", not "{want}"`)
	end
end

local function spots()
	local out = {}
	for _, name in
		{ "Total", "NextCat", "PickFace1", "PickFace2", "PickFace3", "DailyGift", "Card" }
	do
		local piece = under(name, "Card") or under(name, "Recap") or under(name, "RecapPick")
		if piece then
			out[name] = { piece.AbsolutePosition, piece.AbsoluteSize }
		end
	end
	return out
end

-- `way`: the quest's own button in the foot in place of the faces (RecapHireRules)
local function checkRecap(isNew, way)
	start(false, RECAP)
	h.UI.setRecapHire(if way
		then function()
			return way
		end
		else nil)
	h.flag("recapBeforeAfter", false)
	h.UI.setToolRow(nil)
	h.UI.setCoins(999999)
	waiting()
	h.flag("momentOffer", false)
	recap(isNew)
	if row("the switch off", "") then
		error("MomentOffer: a row with the switch off")
	end
	local before = spots()
	h.flag("momentOffer", true)
	local one = nil
	for _ = 1, 3 do -- one recap in three
		recap(isNew)
		one = row("recap", "+211 more with 2x Coins, 5 Robux")
		if one then
			break
		end
	end
	if one == nil then
		if isNew and workspace.CurrentCamera.ViewportSize.Y < (if way then 500 else 350) then
			return -- the lowest phones have no room under two chips: the offer waits for the next recap
		end
		error("MomentOffer: no row on three recaps")
	end
	local after = spots()
	for name, was in before do
		local now = after[name]
		if now == nil or (now[1] - was[1]).Magnitude > 0.5 or (now[2] - was[2]).Magnitude > 0.5 then
			error(`MomentOffer: {name} moved for the offer`)
		end
	end
	local claim, card = under("NextCat", "Card"), under("Card", "Recap")
	if one:FindFirstChild("Price").AbsoluteSize.X >= claim.AbsoluteSize.X then
		error("MomentOffer: the price is as big as Claim!")
	end
	if one.AbsolutePosition.X < card.AbsolutePosition.X or bottom(one) > bottom(card) then
		error("MomentOffer: the row leaves the card")
	end
	for _, name in { "Total", "NextCat", "TileBox", "PickFace1", "DailyGift", "RowsBox" } do
		local piece = under(name, "Card")
		if piece and touch(one, piece) then
			error(`MomentOffer: the row lies on {name}`)
		end
	end
	for _, name in if isNew then { "Name", "Rarity", "New" } else { "Name", "Rarity" } do
		local piece = under(name, "Who")
		if piece == nil then
			error(`MomentOffer: no {name} under the portrait`)
		elseif touch(one, piece) then
			error(`MomentOffer: the row lies on {name}`)
		end
	end
	for _, piece in card:GetDescendants() do
		if piece:IsA("GuiObject") and string.sub(piece.Name, 1, 4) == "Row_" and shown(piece) then
			if not under("RowsBox", "Card") and touch(one, piece) then
				error(`MomentOffer: the row lies on {piece.Name}`)
			end
		end
	end
end

local function build(built, coins)
	start(false, BUILD)
	h.UI.setBuildOld(nil)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	local Tabs = h.UIShim.require("ReplicatedStorage.Shared.BuildTabRules")
	local function isOn(name)
		return storage:GetAttribute("LiveFlag_" .. name) == true
	end
	h.UI.setBuild(
		Rules.markShort(Rules.builds({}, built, 1000, isOn), coins),
		Rules.markShort(
			Rules.upgrades(isOn, function(id)
				return id == "BubbleSoap"
			end, "Ribbon"),
			coins
		)
	)
	h.UIShim.require(CLIENT .. "UI.BuildWindow").choose(Tabs.BUILD)
	h.UI.setCoins(coins)
	h.UI.open("Build")
	h.UIShim.advance(2)
end

local function beside(where, one)
	local card = one.Parent
	for _, piece in card:GetDescendants() do
		if
			piece:IsA("TextLabel")
			and not piece:IsDescendantOf(one)
			and piece.Text ~= ""
			and shown(piece)
			and piece.AbsolutePosition.X + piece.TextBounds.X > one.AbsolutePosition.X
			and touch(one, piece)
		then
			error(`MomentOffer: {where}: the row lies on "{piece.Text}"`)
		end
	end
	local action = card:FindFirstChild("Action") or card:FindFirstChild("Buy")
	if action and touch(one, action) then
		error(`MomentOffer: {where}: the row lies on the button`)
	end
end

local WINDOW_SAYS = "2x Coins on every wash, 5 Robux"

local function supplies(coins)
	h.UI.setSupplies({ BubbleShampoo = 1, SpeedySoap = 2, SilkRibbon = 0, CatnipBomb = 0 }, {}, {
		{ rarity = "Rare", percent = 53.8 },
		{ rarity = "Epic", percent = 31 },
		{ rarity = "Legendary", percent = 15.2 },
	}, coins)
	h.UI.setCoins(coins)
	h.UI.open("Supplies")
	h.UIShim.advance(1)
end
local SUPPLIES =
	{ "spaSupplies", "supplyRow", "supplyShop", "warmTheme", "windowFit", "shortRed", "shortEvery" }

return {
	scenes = {
		{
			"MomentOfferRecap",
			function()
				checkRecap(false)
			end,
		},
		{
			"MomentOfferRecapNew",
			function()
				checkRecap(true)
			end,
		},
		{
			"MomentOfferRecapDaily",
			function()
				checkRecap(true, h.UIShim.require("ReplicatedStorage.Shared.RecapHireRules").DAILY)
			end,
		},
		{
			"MomentOfferBuild",
			function()
				build({ SecondTub = true, SpaTier2 = true }, 0)
				local one = row("Build", WINDOW_SAYS)
				if one == nil then
					error("MomentOffer: no row in Build")
				end
				beside("Build", one)
			end,
		},
		{
			"MomentOfferBuildRich",
			function()
				build({ SecondTub = true, SpaTier2 = true }, 1e9)
				if row("Build with coins", WINDOW_SAYS) then
					error("MomentOffer: a row in Build with coins enough")
				end
			end,
		},
		{
			"MomentOfferSupplies",
			function()
				start(false, SUPPLIES)
				supplies(1e6)
				if row("Supplies with coins", WINDOW_SAYS) then
					error("MomentOffer: a row in Supplies with coins enough")
				end
				supplies(60)
				local one = row("Supplies", WINDOW_SAYS)
				if one then
					beside("Supplies", one)
				elseif
					workspace.CurrentCamera.ViewportSize.Y >= 500
					or storage:GetAttribute("LiveFlag_tabRowWide") == true
				then
					-- (a phone has room only in the wide tab group, which every game has now)
					error("MomentOffer: no row in Supplies")
				end
			end,
		},
		{
			"MomentOfferOwner",
			function()
				start(true, RECAP)
				for _ = 1, 4 do
					recap(false)
					if row("an owner's recap", "") then
						error("MomentOffer: a row for an owner")
					end
				end
				h.UIShim.require(CLIENT .. "UI.Recap").close()
				start(true, SUPPLIES)
				supplies(60)
				if row("an owner's Supplies", "") then
					error("MomentOffer: a row for an owner")
				end
			end,
		},
		{
			-- last: the closed prompt counts for the rest of the visit
			"MomentOfferRest",
			function()
				start(false, RECAP)
				local count = 0
				for _ = 1, 9 do
					recap(false)
					if row("nine recaps", "+211 more with 2x Coins, 5 Robux") then
						count += 1
					end
				end
				if count ~= 3 then
					error(`MomentOffer: on {count} of 9 recaps`)
				end
				-- the gate's game has no pass ids, so the prompt's end is told straight to the controller
				h.UIShim.require(CLIENT .. "Controllers.MomentOfferController").rest()
				for _ = 1, 4 do
					recap(false)
					if row("after a closed prompt", "") then
						error("MomentOffer: a row after its prompt was closed")
					end
				end
			end,
		},
	},
	close = function()
		rawset(Remotes, "event", realEvent)
		for key in RUNGS do
			storage:SetAttribute(Passes.PRICE_PREFIX .. key, nil)
			player:SetAttribute(Passes.ATTRIBUTE_PREFIX .. key, nil)
		end
		player:SetAttribute("TutorialDone", nil)
		h.UI.setRecapPickReady(nil)
		h.UI.setRecapHire(nil)
		h.UI.setQueue({}, "", {})
	end,
}
