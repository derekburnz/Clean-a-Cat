--!nocheck
-- PassSeasonTwo (issue 4769): the CatPass on season 2's first evening, Starry Nights. The window with its own looks and
-- pet, the outfits page with this season's looks and only the owned ones of last season, and the Shop's page. Each
-- look has two states: the paid track for sale, and its product not made yet (no price: nothing may offer to buy).
-- Fails when a season 1 look shows, when a season 2 one is missing or has no picture, or when a price shows with no
-- product.
local h = ...

local CatPassRules = h.UIShim.require("ReplicatedStorage.Shared.CatPassRules")
local ChristmasRules = h.UIShim.require("ReplicatedStorage.Shared.ChristmasRules")
local CosmeticsViewRules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
local PassPitchRules = h.UIShim.require("ReplicatedStorage.Shared.PassPitchRules")
local Products = h.UIShim.require("ReplicatedStorage.Shared.Products")
local PLAYER_SCRIPTS = "StarterPlayer.StarterPlayerScripts.Client.UI."
local Icons = h.UIShim.require(PLAYER_SCRIPTS .. "HUD.Icons")
local Window = h.UIShim.require(PLAYER_SCRIPTS .. "CatPassWindow")

local SEASON = CatPassRules.SEASONS[2]
local realGame = game.GameId
local wear = {
	owned = {
		outfit = { "BowTie", "MoonCollar", "NightCap" },
		theme = { "Moonbeam" },
		face = { "StarShades" },
		back = { "RainbowCloud" },
	},
	wear = { outfit = "NightCap", face = "StarShades" },
}

local function shown(piece)
	while piece and piece:IsA("GuiObject") do
		if not piece.Visible then
			return false
		end
		piece = piece.Parent
	end
	return true
end

-- the evening season 2 starts, by the clock the seasons run on (the test shift, which works in the dev game only)
local function start(level, owned, price)
	game.GameId = Products.DEV_GAME_ID
	workspace:SetAttribute("ChristmasOn", nil)
	workspace:SetAttribute(ChristmasRules.SHIFT_ATTRIBUTE, SEASON.startsAt + 3600 - os.time())
	for _, key in
		{
			"catPass",
			"catPassPaid",
			"catPassInfo",
			"passLayout",
			"passBanner",
			"passKeep",
			"passPanel",
			"passPaidEarly",
			"passWear",
			"passPitch",
			"passSales",
			"passTabRests",
			"petAccessories",
			"wearPictures",
			"noSkipRewards",
			"shopLook",
			"shortMenuFit",
			"windowFit", -- on in the game: with no price panel the window is shorter, and this keeps it on a small phone
		}
	do
		h.flag(key, true)
	end
	for _, key in { "christmasEvent", "passChristmas", "launchSale", "saleEnds" } do
		h.flag(key, false)
	end
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_passNoWear", false) -- (issue 5342) it takes this page away
	h.UI.setPassWear(wear)
	local free, paid = {}, {}
	for each = 1, level - 2 do
		free[tostring(each)] = true
		paid[tostring(each)] = owned or nil
	end
	h.UI.setCatPass({
		season = 2,
		daysLeft = 28,
		points = level * 100 + 40,
		level = level,
		inLevel = 40,
		free = free,
		paid = paid,
		owned = owned,
		paidOn = price ~= nil,
	}, price, true)
end

local function root()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function windowLayer()
	for _, item in root():GetDescendants() do
		if item.Name == "CatPass" and item:FindFirstChild("Holder") then
			return item
		end
	end
	error("PassSeasonTwo: the window did not open")
end

local function says(layer)
	local words = {}
	for _, item in layer:GetDescendants() do
		if item:IsA("TextLabel") and shown(item) then
			table.insert(words, item.Text)
		end
	end
	return table.concat(words, "|")
end

local function want(name, text, piece, there)
	if (string.find(text, piece, 1, true) ~= nil) ~= there then
		error(`{name}: "{piece}" {if there then "is missing" else "should not show"}`)
	end
end

local function open(name, level, owned, price)
	start(level, owned, price)
	h.UI.open("CatPass")
	h.UIShim.advance(3)
	local layer = windowLayer()
	want(name, says(layer), "Robux", price ~= nil and not owned)
	return layer
end

local function shop(name, price)
	start(6, false, price)
	h.storeTabsState(false)
	h.UI.setStore({}, nil, true, price, 25, nil)
	h.UI.open("Shop")
	h.UIShim.advance(2)
	h.UIShim.require(PLAYER_SCRIPTS .. "ShopWindow").showTab("CatPass")
	h.UIShim.advance(3)
	local page
	for _, piece in root():GetDescendants() do
		if piece.Name == "Hero" and piece.Parent.Name == "Cards" then
			page = piece.Parent
		end
	end
	if page == nil then
		error(`{name}: no page on the CatPass tab`)
	end
	if (page:FindFirstChild("Buy", true) ~= nil) ~= (price ~= nil) then
		error(`{name}: the price button is {if price then "missing" else "there with no product"}`)
	end
	local pictures = {}
	for _, piece in page:GetDescendants() do
		if piece:IsA("ImageLabel") or piece:IsA("ImageButton") then
			pictures[piece.Image] = true
		end
	end
	for _, look in SEASON.paid do
		if not pictures[PassPitchRules.PICS[look.item]] then
			error(`{name}: no picture of {look.text}`)
		end
	end
	if not pictures[PassPitchRules.PICS[SEASON.pet]] then
		error(`{name}: no picture of {SEASON.pet}`)
	end
end

return {
	scenes = {
		{
			"PassSeasonTwoWindow",
			function()
				open("PassSeasonTwoWindow", 6, false, 199)
			end,
		},
		{
			"PassSeasonTwoOwned",
			function()
				open("PassSeasonTwoOwned", 9, true, 199)
			end,
		},
		{
			-- before Derek's product is made: the season runs, the paid track is seen and nothing sells it
			"PassSeasonTwoNoSale",
			function()
				open("PassSeasonTwoNoSale", 6, false, nil)
			end,
		},
		{
			-- (issue 4952) nothing on sale and nothing to claim: no button makes the head row tall, and the page button at
			-- its end was cut by the row under it
			"PassSeasonTwoFirstMinute",
			function()
				local layer = open("PassSeasonTwoFirstMinute", 0, false, nil)
				local button = layer:FindFirstChild("WearTab", true)
				local row = button.Parent
				local over = button.AbsoluteSize.Y - row.AbsoluteSize.Y
				if not shown(button) or over > 2 then -- a tap size rounded up stands 1 px over, inside the gap
					error(
						string.format(
							"PassSeasonTwoFirstMinute: the page button is %.0f px taller than its row",
							over
						)
					)
				end
			end,
		},
		{
			"PassSeasonTwoWear",
			function()
				local layer = open("PassSeasonTwoWear", 6, false, 199)
				Window.showWear(true)
				h.UIShim.advance(1)
				-- an owned tile says Wear or On in place of its name, so the pictures tell them apart
				local pictures = {}
				for _, piece in layer:GetDescendants() do
					if piece:IsA("ImageLabel") then
						pictures[piece.Image] = true
					end
				end
				local function tile(icon, there)
					if (pictures[Icons.IMAGES[icon]] == true) ~= there then
						error(
							`PassSeasonTwoWear: {icon} {if there
								then "is missing"
								else "should not show"}`
						)
					end
				end
				for _, list in { SEASON.free, SEASON.paid } do
					for _, look in list do
						tile(CosmeticsViewRules.icon(look.kind, look.item), true)
					end
				end
				tile("OutfitBowTie", true) -- owned from season 1
				tile("OutfitSailorHat", false) -- not owned: it can not be got any more
				tile("ThemeMint", false)
			end,
		},
		{
			"PassSeasonTwoShop",
			function()
				shop("PassSeasonTwoShop", 199)
			end,
		},
		{
			"PassSeasonTwoShopNoSale",
			function()
				shop("PassSeasonTwoShopNoSale", nil)
			end,
		},
	},
	close = function()
		Window.showWear(false)
		workspace:SetAttribute(ChristmasRules.SHIFT_ATTRIBUTE, nil)
		game.GameId = realGame
		h.UI.setPassWear(nil)
		h.UI.setCatPass(nil, nil, false)
	end,
}
