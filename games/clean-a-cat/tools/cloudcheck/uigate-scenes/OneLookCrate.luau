--!nocheck
-- OneLookCrate (issue 5171, switch oneLookCrate): the Cosmetic Crate and the Decor Crate as one, through the real
-- controllers and the player's own attributes. Each scene fails on a miss.
--   OneCrateShelf      two held, a look and a decor piece owned: 18 tiles on the one card, no Decor Crate card
--   OneCrateShelfLeft  a Decor Crate still held keeps its own card beside it
--   OneCrateRollDecor  the roll lands on a decor piece
--   OneCrateMarket     the Market's card is the Cosmetic Crate, with a way to its odds
--   OneCrateMarketOdds its odds list: every prize with its chance, and the luck count last
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local Shelf = h.UIShim.require(CLIENT .. "Controllers.CrateShelfController")
local StallController = h.UIShim.require(CLIENT .. "Controllers.TownStallController")
local StallCard = h.UIShim.require(CLIENT .. "UI.StallCard")
local CrateRules = h.UIShim.require(SHARED .. "CrateRules")
local DecorCrateRules = h.UIShim.require(SHARED .. "DecorCrateRules")
local Remotes = h.UIShim.require(SHARED .. "Remotes")
local Rules = h.UIShim.require(SHARED .. "CosmeticCrateRules")
local StallRules = h.UIShim.require(SHARED .. "TownStallRules")
local player = game:GetService("Players").LocalPlayer

local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"petRoll",
	"crateFlow",
	"buildCatalogue",
	"decorCrates",
	"decorAny",
	"decorRoll",
	"phoneFill", -- these four as on dev and live: windows fit the phone
	"windowFit",
	"edgeRoom",
	"textSizeFit",
	Rules.FLAG,
	Rules.ONE_FLAG,
}
local MARKET_FLAGS = { "townStall", "stallStock", "stallTrim", "marketRoom", "coinBand" }
local OWNED = "SantaHat,RugSet"

local function check(ok, what)
	if not ok then
		error(`oneLookCrate: {what}`, 0)
	end
end

local function find(name)
	return player:FindFirstChildOfClass("PlayerGui"):FindFirstChild(name, true)
end

local function ready(decor)
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	h.UI.closeAll()
	h.UI.closePop()
	for _, kind in CrateRules.KINDS do
		player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, 0)
	end
	player:SetAttribute(Rules.OWNED_ATTRIBUTE, OWNED)
	player:SetAttribute(Rules.LUCK_ATTRIBUTE, 12)
	player:SetAttribute(Rules.ATTRIBUTE, 2)
	player:SetAttribute(DecorCrateRules.ATTRIBUTE, decor)
	player:SetAttribute(DecorCrateRules.POOL_ATTRIBUTE, "PottedPlants,FishTank,Chandelier")
end

local function shelf(decor)
	ready(decor)
	Shelf.setPets({ { id = 1, kind = "Clover", star = 1 } })
	Shelf.show()
	h.UIShim.advance(1)
	local card = find(`Card_{Rules.KIND}`)
	check(card, "the Cosmetic Crate's card is missing")
	check(#Rules.inside() == 18, `{#Rules.inside()} prizes, not 18`)
	for _, entry in Rules.inside() do
		local tile = card:FindFirstChild(`Look_{entry.id}`, true)
		check(tile, `{entry.id} is missing`)
		local owned = entry.id == "SantaHat" or entry.id == "RugSet"
		check((tile:FindFirstChild("Tick") ~= nil) == owned, `{entry.id} has the wrong tick`)
	end
	if decor == 0 then
		-- in sight, clear of the list's edge: the scene's picture is of this card
		local scroll = find("Shelf")
		local at = card.AbsolutePosition.X - scroll.AbsolutePosition.X - 12
		scroll.CanvasPosition = Vector2.new(math.max(0, at), 0)
	end
end

local remote = nil -- the server's stock event, made once: the gate has no server
local function market()
	for _, flag in MARKET_FLAGS do
		h.flag(flag, true)
	end
	ready(0)
	h.allButtons(true)
	h.UI.setCoins(4000)
	h.UI.setWashStage(nil)
	if remote == nil then
		-- as in SupporterAmounts: the folder is there only while the controller starts, which would wait for it unseen
		local RS = game:GetService("ReplicatedStorage")
		local other = RS:FindFirstChild(Remotes.FolderName)
		if other then
			other.Parent = nil
		end
		local folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		remote = Instance.new("RemoteEvent")
		remote.Name = StallRules.STOCK
		remote.Parent = folder
		folder.Parent = RS
		local up = false
		task.spawn(function()
			StallController.Start()
			up = true
		end)
		folder.Parent = nil
		if other then
			other.Parent = RS
		end
		check(up, "the Market's controller did not start")
	end
	local items = {}
	for _, offer in
		StallRules.stockOffers(3, function()
			return true
		end)
	do
		table.insert(items, {
			slot = offer.slot,
			id = offer.id,
			price = offer.price,
			rarity = offer.rarity,
			kind = offer.kind,
			left = offer.left,
			bought = false,
			open = true,
		})
	end
	h.UIShim.fire(remote.OnClientEvent, { window = 3, nextAt = 0, stock = true, items = items })
	h.UI.open(StallRules.WINDOW)
	h.UIShim.advance(1.5)
	local card = find("Slot_s2")
	check(card, "the Market has no crate row")
	check(card:FindFirstChild("Name", true).Text == Rules.NAME, "the row is not the Cosmetic Crate")
	-- the way to its odds: the card's Odds button, or with marketInfo the Market's one Crate info button
	check(card:FindFirstChild("OddsButton", true) or find("InfoButton"), "no way to the row's odds")
end

return {
	scenes = {
		{
			"OneCrateShelf",
			function()
				shelf(0)
				check(find("Card_decor") == nil, "a Decor Crate card with none held")
			end,
		},
		{
			"OneCrateShelfLeft",
			function()
				shelf(1)
				check(find("Card_decor"), "a held Decor Crate has no card")
			end,
		},
		{
			"OneCrateRollDecor",
			function()
				shelf(0)
				Shelf.cosmeticOpened("Chandelier", OWNED)
				for _ = 1, 160 do
					if
						string.sub(
							find("CleanACat_PetRoll"):FindFirstChild("Title", true).Text,
							1,
							7
						) == "You got"
					then
						break
					end
					h.UIShim.advance(0.05)
				end
				local title = find("CleanACat_PetRoll"):FindFirstChild("Title", true).Text
				check(title == "You got Chandelier!", `it landed on "{title}"`)
			end,
		},
		{ "OneCrateMarket", market },
		{
			"OneCrateMarketOdds",
			function()
				market()
				StallCard.showOdds("s2")
				h.UIShim.advance(0.5)
				local sheet = find("OddsSheet")
				check(sheet, "no odds list")
				local says = sheet:GetAttribute("Says")
				for _, row in Rules.marketOdds(Rules.readOwned(OWNED), 12) do
					check(string.find(says, row.name, 1, true), `{row.name} is not in the list`)
				end
				check(string.find(says, "In 12", 1, true), "no luck count")
			end,
		},
	},
	close = function()
		h.UIShim.advance(6)
		h.UI.closePop()
		h.UI.closeAll()
		for _, kind in CrateRules.KINDS do
			player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, nil)
		end
		for _, name in
			{
				Rules.ATTRIBUTE,
				Rules.OWNED_ATTRIBUTE,
				Rules.LUCK_ATTRIBUTE,
				DecorCrateRules.ATTRIBUTE,
				DecorCrateRules.POOL_ATTRIBUTE,
			}
		do
			player:SetAttribute(name, nil)
		end
		if remote then
			h.UIShim.fire(remote.OnClientEvent, nil) -- the controller goes quiet for the scenes after these
		end
		h.flag(Rules.ONE_FLAG, false)
		h.flag("stallTrim", false)
		h.flag("marketRoom", false)
	end,
}
