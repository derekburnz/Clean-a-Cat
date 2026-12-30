--!nocheck
-- PassPitch (issue 4616, switch passPitch): the Shop's CatPass tab as a pitch. Scenes: not bought, on a real sale (the
-- old price crossed out), with the Winter Bells looks, bought, a new player at level 0, and scrolled to the foot. Each
-- fails when the price button is missing or not whole on screen before any scroll, when the free track shows, or when
-- a price is crossed out with no sale.
local h = ...

local ChristmasRules = h.UIShim.require("ReplicatedStorage.Shared.ChristmasRules")
local SaleRules = h.UIShim.require("ReplicatedStorage.Shared.SaleRules")
local Products = h.UIShim.require("ReplicatedStorage.Shared.Products")
local realGame = game.GameId
local PLAYER_SCRIPTS = "StarterPlayer.StarterPlayerScripts.Client.UI."

local function pass(owned, level)
	return {
		season = 1,
		daysLeft = 12,
		points = level * 100 + 40,
		level = level,
		inLevel = 40,
		free = {},
		paid = {},
		owned = owned,
		paidOn = true,
	}
end

local function shown(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local page = nil
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Hero" and piece.Parent.Name == "Cards" then
			page = piece.Parent
		end
	end
	return page and page:FindFirstChild(name, true), page
end

local function open(name, owned, level, price, sale, event)
	for _, key in
		{ "catPass", "catPassPaid", "passSales", "passPitch", "shopLook", "passPaidEarly" }
	do
		h.flag(key, true)
	end
	h.flag("christmasEvent", event == true)
	h.flag("passChristmas", event == true)
	h.flag("launchSale", sale)
	h.flag("saleEnds", sale and os.time() < SaleRules.ENDS_AT)
	-- the event's own clock, so its looks show whatever day the gate runs (it only shifts in dev)
	game.GameId = if event then Products.DEV_GAME_ID else realGame
	workspace:SetAttribute("ChristmasOn", if event then true else nil)
	workspace:SetAttribute(
		ChristmasRules.SHIFT_ATTRIBUTE,
		if event then ChristmasRules.START + 10 * 86400 - os.time() else nil
	)
	h.storeTabsState(false)
	h.UI.setCatPass(pass(owned, level), price, true)
	h.UI.setStore({}, nil, true, 199, 25, nil)
	h.UI.open("Shop")
	h.UIShim.advance(2)
	h.UIShim.require(PLAYER_SCRIPTS .. "ShopWindow").showTab("CatPass")
	h.UIShim.advance(3)
	local buy, page = shown("Buy")
	if page == nil then
		error(`{name}: the pitch is not on the CatPass tab`)
	end
	if (buy ~= nil) == owned then
		error(`{name}: the price button is {if owned then "there after the buy" else "missing"}`)
	end
	if buy then
		local foot = buy.AbsolutePosition.Y + buy.AbsoluteSize.Y
		if foot > page.AbsolutePosition.Y + page.AbsoluteSize.Y then
			error(`{name}: the price button is under the page's foot`)
		end
	end
	if (shown("Strike") ~= nil) ~= sale then
		error(`{name}: a crossed out price must show on a real sale and only then`)
	end
	if page:FindFirstChild("Free", true) then
		error(`{name}: the free track shows on the Shop's page`)
	end
	return page
end

return {
	scenes = {
		{
			"PassPitch",
			function()
				open("PassPitch", false, 6, 199, false)
			end,
		},
		{
			"PassPitchNew",
			function()
				open("PassPitchNew", false, 0, 199, false)
			end,
		},
		{
			"PassPitchSale",
			function()
				open("PassPitchSale", false, 6, 99, true)
			end,
		},
		{
			"PassPitchBought",
			function()
				open("PassPitchBought", true, 6, 199, false)
			end,
		},
		{
			"PassPitchFoot",
			function()
				local page = open("PassPitchFoot", false, 6, 199, false)
				page.CanvasPosition = Vector2.new(0, 100000)
				h.UIShim.advance(1)
			end,
		},
		{
			-- the server sends the pass every minute: the page must stay where the player scrolled it
			"PassPitchKeep",
			function()
				local page = open("PassPitchKeep", false, 6, 199, false)
				page.CanvasPosition = Vector2.new(0, 120)
				h.UIShim.advance(1)
				local at = page.CanvasPosition.Y
				if at < 1 then
					error("PassPitchKeep: the page has nothing to scroll")
				end
				h.UI.setCatPass(pass(false, 6), 199, true)
				h.UIShim.advance(1)
				local _, after = shown("Buy")
				if after == nil or math.abs(after.CanvasPosition.Y - at) > 1 then
					error("PassPitchKeep: the page jumped when the pass was sent again")
				end
			end,
		},
		-- last: turning the event on between scenes redraws the Shop
		{
			"PassPitchEvent",
			function()
				local page = open("PassPitchEvent", false, 6, 199, false, true)
				if page:FindFirstChild("ReindeerAntlers", true) == nil then
					error("PassPitchEvent: the Winter Bells looks are missing")
				end
				-- (bellsGone, issue 4744) with the event taken out, as in dev, the looks stay and no date does
				local dated = page:FindFirstChild("EventNote", true) ~= nil
				if dated == ChristmasRules.gone() then
					error(
						"PassPitchEvent: the day to claim by must show while the event runs, and only then"
					)
				end
			end,
		},
	},
	close = function()
		workspace:SetAttribute(ChristmasRules.SHIFT_ATTRIBUTE, nil)
		workspace:SetAttribute("ChristmasOn", nil)
		game.GameId = realGame
		h.UI.setCatPass(nil, nil, false)
	end,
}
