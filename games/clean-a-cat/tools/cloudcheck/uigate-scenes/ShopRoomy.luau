--!nocheck
-- ShopRoomy (issue 4615, switch shopRoomy): the Shop on a phone with clear room between its cards and nothing past
-- its card or the screen. Words are measured as a phone draws them (Kit.minText's floor is screen px, which the gate's
-- pictures do not show at the normal text size), so with the switch off these scenes fail: Every Pass's gold tag runs
-- over its card, its info card runs off the screen, cards stand under 8 px apart and a buy button is cut by the foot.
-- Every Pass's tag has the game's own words for the launch sale, the longest it says, and no tag may run under its
-- card's buy button: "Save 373 (45%) vs regular prices" did on a phone, and ran off its card on a computer.
local h = ...

local AllPassesRules = h.UIShim.require("ReplicatedStorage.Shared.AllPassesRules")

local APART = 8 -- real px between two cards on a touch screen
local SLIVER = 4 -- real px of the next row's button that still read as that card's edge
local shown = false

local function shop(pack: boolean, sale: boolean?)
	shown = true
	h.storeTabsState(pack)
	for _, key in
		{
			"shopLook",
			"shopRevamp",
			"shopInfo",
			"passInfo",
			"shopTrue",
			"allPasses",
			"passGrid",
			"shopTrim",
			"shopCards",
			"shopOneBar",
			"smallFit",
			"featuredBuys",
			"starterInPasses",
			"starterBuyNow",
			"looksPacks",
			"accessoryPacks",
			"packPreview",
			"edgeRoom",
			"shopRoomy",
		}
	do
		h.flag(key, true)
	end
	if sale then
		h.flag("launchSale", true)
	end
	local _, save = AllPassesRules.words({
		keys = {},
		each = 1071,
		price = 399,
		saves = 672,
		percent = 60,
		regular = true,
	})
	h.UI.setStore(
		{},
		if pack then { price = 99, name = "Spa Starter Pack" } else nil,
		true,
		299,
		25,
		{ price = 399, each = 1071, save = save, owned = false },
		{
			{ key = "StylishPack", price = 199, owned = false },
			{ key = "RoyalPack", price = 199, owned = false },
			{ key = "AdventurePack", price = 199, owned = false },
			{ key = "DreamyPack", price = 199, owned = false },
		}
	)
	h.UI.open("Shop")
end

local TextService = game:GetService("TextService")

-- The words' width and height as a phone draws them, in screen px.
local function drawn(label, scale: number)
	if label.TextScaled then
		return label.TextBounds
	end
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
	local size = math.max(label.TextSize * scale, if limit then limit.MinTextSize else 1)
	local wide = if label.TextWrapped then label.AbsoluteSize.X else 10000
	return TextService:GetTextSize(
		string.gsub(label.Text, "<.->", ""),
		size,
		label.Font,
		Vector2.new(wide, 10000)
	)
end

local function touch(): boolean
	return game:GetService("UserInputService").TouchEnabled
end

local function screen()
	local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
	local scale, short = Kit.screenScale()
	return scale, short
end

local function find(name: string, holds: string)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:FindFirstChild(holds) and piece.AbsoluteSize.X > 0 then
			return piece
		end
	end
	error(`ShopRoomy: no {name}`)
end

local function checkPage()
	h.UIShim.advance(0.5)
	local scale, short = screen()
	local page = find("Rail", "Featured").Parent.Parent:FindFirstChild("Cards")
	local top, foot = page.AbsolutePosition.Y, page.AbsolutePosition.Y + page.AbsoluteSize.Y
	local cards = {}
	for _, piece in page:GetDescendants() do
		if piece:IsA("Frame") and piece:FindFirstChild("Button") then
			table.insert(cards, piece)
		end
	end
	if #cards < 3 then
		error(`ShopRoomy: {#cards} cards on the page`)
	end
	for i, card in cards do
		local a, aEnd = card.AbsolutePosition, card.AbsolutePosition + card.AbsoluteSize
		if
			a.X < page.AbsolutePosition.X
			or aEnd.X > page.AbsolutePosition.X + page.AbsoluteSize.X
		then
			error(`ShopRoomy: the {card.Name} card runs past the page`)
		end
		for j = i + 1, #cards do
			local b, bEnd =
				cards[j].AbsolutePosition, cards[j].AbsolutePosition + cards[j].AbsoluteSize
			local apart = math.max(b.X - aEnd.X, a.X - bEnd.X, b.Y - aEnd.Y, a.Y - bEnd.Y)
			if touch() and apart < APART then
				error(`ShopRoomy: {card.Name} and {cards[j].Name} stand {apart} px apart`)
			end
		end
		for _, label in card:GetDescendants() do
			if label:IsA("TextLabel") and label.Text ~= "" and label.Name ~= "Dot" then
				local over = label.AbsolutePosition.X + drawn(label, scale).X - (aEnd.X - 3)
				if over > 0 then
					error(
						`ShopRoomy: "{label.Text}" runs {over} px over the {card.Name} card's edge`
					)
				end
			end
		end
		local button = card:FindFirstChild("Button")
		local from, to =
			button.AbsolutePosition.Y, button.AbsolutePosition.Y + button.AbsoluteSize.Y
		for _, chip in card:GetDescendants() do
			local label = (chip.Name == "Tag" or chip.Name == "Sale")
				and chip:FindFirstChild("Text")
			if label then
				local high, low =
					chip.AbsolutePosition.Y, chip.AbsolutePosition.Y + chip.AbsoluteSize.Y
				-- the chip ends as far past its words as it starts before them
				local pad = label.AbsolutePosition.X - chip.AbsolutePosition.X
				local over = label.AbsolutePosition.X
					+ drawn(label, scale).X
					+ pad
					- button.AbsolutePosition.X
				local beside = chip.AbsolutePosition.X < button.AbsolutePosition.X
				if beside and high < to and low > from and over > 0 then
					error(
						`ShopRoomy: "{label.Text}" runs {over} px under the {card.Name} card's button`
					)
				end
			end
		end
		-- a phone's rows are cut to its page; a tablet's page scrolls at whatever height its window has
		if short and from < foot - SLIVER and to > foot + 1 then
			error(`ShopRoomy: the {card.Name} card's buy button is cut by the page's foot`)
		end
		if from < top - 1 then
			error(`ShopRoomy: the {card.Name} card's buy button is over the page's top`)
		end
	end
end

local function checkInfo()
	h.UIShim.advance(0.5)
	local scale = screen()
	local card = find("Card", "Line")
	local high = card.AbsoluteSize.Y
	for _, line in card:GetChildren() do
		if line.Name == "Line" then
			high += drawn(line, scale).Y - line.AbsoluteSize.Y
		end
	end
	-- the card stands in the middle of its window, so it grows both ways; the gate reads places from under the top bar
	local middle = card.AbsolutePosition.Y + card.AbsoluteSize.Y / 2
	local room = workspace.CurrentCamera.ViewportSize.Y
		- game:GetService("GuiService"):GetGuiInset().Y
	local over = math.max(high / 2 - middle, middle + high / 2 - room)
	if over > 0 then
		error(`ShopRoomy: the info card runs {over} px off the screen`)
	end
end

local function scene(name: string, pack: boolean, tab: string, info: string?, sale: boolean?)
	return {
		name,
		function()
			shop(pack, sale)
			h.UI.showShopTab(tab)
			if info then
				h.UI.showShopInfo(info)
				checkInfo()
			else
				checkPage()
			end
		end,
	}
end

return {
	scenes = {
		scene("ShopRoomyFeatured", true, "Featured"),
		scene("ShopRoomyFeaturedNoPack", false, "Featured"),
		scene("ShopRoomyPasses", false, "Passes"),
		scene("ShopRoomyPassesSale", true, "Passes"),
		scene("ShopRoomyPacks", false, "Packs"),
		scene("ShopRoomyInfoEveryPass", false, "Passes", "AllPasses"),
		scene("ShopRoomyInfoEveryPassSale", true, "Passes", "AllPasses", true),
		scene("ShopRoomyInfoPack", false, "Packs", "StylishPack"),
		scene("ShopRoomyInfoSponge", false, "Passes", "GoldenSponge"),
	},
	close = function()
		if shown then
			shown = false
			h.UI.showShopInfo("")
			h.storeTabsState(false)
		end
	end,
}
