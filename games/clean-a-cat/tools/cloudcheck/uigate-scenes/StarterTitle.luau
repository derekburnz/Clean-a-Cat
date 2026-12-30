--!nocheck
-- StarterTitle (issue 5364, switch starterTitle; Derek 2026-12-30: "Add starter pack text well formatted and looking
-- good for monetization to the pack."). Each scene fails (a script error, which the gate counts) when the words are not
-- whole on screen or, on the pile, when they run past it, stand over the time or the "i", or come out under LEAST px.
--   StarterTitleHud    the pile with its name, the time and the price
--   StarterTitleShop   the Shop's big card with the same name
local h = ...

local HUD = "StarterPlayer.StarterPlayerScripts.Client.UI.HUD."
local LEAST = 13 -- real px the words are tall at least
local INTO = 0.3 -- of a line's box is air over its letters

local function wordsIn(root)
	local title = root:FindFirstChild("PackName", true)
	if title == nil or not title.Visible then
		error("starterTitle: no name on it")
	end
	local first, second = title.Starter, title.Pack
	if first.Text ~= "STARTER" or second.Text ~= "PACK" then
		error("starterTitle: the name is not STARTER PACK")
	end
	return first, second
end

local function hudScene()
	h.allButtons(true)
	for _, name in
		{
			"hudTidy",
			"hudQuick",
			"hudPolish",
			"topIconRow",
			"topRightClear",
			"hudDeclutter",
			"hudCompact",
			"starterCard",
			"starterPet",
			"starterStay",
			"starterPlain",
			"starterTile",
			"starterTriple",
			"questTracker",
			"guideQuest",
			"goalCardPanel",
			"phoneMenu",
			"petsLeft",
			"inviteTop",
			"oneInvite",
			"coinBoostButton",
			"boostPrice",
			"boostPriceBelow",
			"boostBeside",
			"offerBeside",
			"starterTwenty",
			"starterStack",
			"offerSmall",
			"coinsBare",
			"starterTitle",
		}
	do
		h.flag(name, true)
	end
	h.UI.setCoins(999999)
	h.UI.setCoinBoost({
		key = "DoubleCoins",
		icon = "ShopCoins2x",
		price = 5,
		caption = "5 Robux",
		says = "2x Coins for 5 Robux",
	})
	h.UI.setSideNote("Starter", "19:35")
	h.UIShim.advance(3)
	local card = h.UIShim.require(HUD .. "StarterStack").card()
	if card == nil then
		error("starterTitle: the pile is not on screen")
	end
	local first, second = wordsIn(card)
	local time, dot = card:FindFirstChild("Time", true), card:FindFirstChild("Dot", true)
	local left, right =
		card.AbsolutePosition.X - 6, card.AbsolutePosition.X + card.AbsoluteSize.X + 6
	for _, words in { first, second } do
		local at, size = words.AbsolutePosition, words.AbsoluteSize
		if at.X < left or at.X + size.X > right then
			error(string.format("starterTitle: %s is wider than the pile", words.Text))
		end
		if size.Y < LEAST then
			error(string.format("starterTitle: %s is %.1f px tall", words.Text, size.Y))
		end
		local low = at.Y + size.Y * (1 - INTO)
		if
			low > time.AbsolutePosition.Y + time.AbsoluteSize.Y * INTO
			or low > dot.AbsolutePosition.Y + 3
		then
			error(string.format("starterTitle: %s is over the time or the i", words.Text))
		end
	end
end

local function shopScene()
	h.storeTabsState(true)
	for _, name in
		{
			"shopLook",
			"starterHero",
			"starterPet",
			"starterBuilder",
			"starterTriple",
			"starterTitle",
		}
	do
		h.flag(name, true)
	end
	local rs = game:GetService("ReplicatedStorage")
	rs:SetAttribute("PassPrice_SecondPetSlot", 99)
	rs:SetAttribute("PassPrice_SecondBuilder", 99)
	rs:SetAttribute("PassPrice_Lou", 99) -- (builderGone) in its place
	rs:SetAttribute("PassPrice_TripleCoins", 20)
	h.UI.setStore({}, { price = 99, name = "Spa Starter Pack" }, true, 299)
	h.UI.open("Shop")
	h.UIShim.advance(1)
	local shop = nil -- the big card's words: the HUD has a "Shop" button and the pile its own name
	for _, piece in h.UIShim.playerGui:GetDescendants() do
		if piece.Name == "PackName" and piece.Parent.Name == "Name" then
			shop = piece.Parent
		end
	end
	if shop == nil then
		error("starterTitle: the Shop's big card has no name")
	end
	local first, second = wordsIn(shop)
	if second.AbsolutePosition.X < first.AbsolutePosition.X + first.AbsoluteSize.X then
		error("starterTitle: the Shop's words run into each other")
	end
end

return {
	scenes = {
		{ "StarterTitleHud", hudScene },
		{ "StarterTitleShop", shopScene },
	},
	close = function()
		h.UI.setSideNote("Starter", nil)
		h.UI.setCoinBoost(nil)
		for _, name in { "starterTitle", "offerSmall", "coinsBare", "starterStack", "starterHero" } do
			h.flag(name, false)
		end
		local rs = game:GetService("ReplicatedStorage")
		for _, name in { "SecondPetSlot", "SecondBuilder", "Lou", "TripleCoins" } do
			rs:SetAttribute("PassPrice_" .. name, nil)
		end
		local side = h.UIShim.require(HUD .. "SideButtons")
		side.setLook("CoinBoost", "ShopCoins2x", "", "")
		local button = side.find("CoinBoost")
		if button then
			button:SetAttribute("Says", nil)
		end
	end,
}
