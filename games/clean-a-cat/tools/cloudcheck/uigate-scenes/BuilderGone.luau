--!nocheck
-- BuilderGone (issue 4735, switches builderGone and buildInstant): the game with no Second Builder in it. The Spa Starter
-- Pack window and its big Featured card with the Extra Worker in the builder's place, the Shop's Passes tab with one card
-- fewer, and Every Pass's info card. Each fails when a word about a builder or a Finish now is on the screen.
local h = ...

local ShopViewRules = h.UIShim.require("ReplicatedStorage.Shared.ShopViewRules")
local StarterViewRules = h.UIShim.require("ReplicatedStorage.Shared.StarterViewRules")
local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local PRICES = {
	DoubleCoins = 5,
	TripleCoins = 20,
	SecondBuilder = 99,
	GoldenSponge = 25,
	Lou = 99,
	SecondPetSlot = 99,
}
local PACK = { price = 99, name = "Spa Starter Pack" }
local EVERY = { price = 399, each = 772, save = "Save 373 (45%)", owned = false } -- 772 is every other pass at its regular price

local function price(key)
	return PRICES[key]
end

local function clean()
	h.UIShim.advance(0.6)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece:IsA("TextLabel") or piece:IsA("TextButton") then
			local shown, up = true, piece
			while up and up ~= gui do
				if
					(up:IsA("GuiObject") and not up.Visible)
					or (up:IsA("ScreenGui") and not up.Enabled)
				then
					shown = false
				end
				up = up.Parent
			end
			local text = string.lower(piece.Text)
			for _, word in { "builder", "2 builds", "finish now" } do
				if shown and string.find(text, word, 1, true) then
					error(`builderGone: "{piece.Text}" is still on the screen`)
				end
			end
		end
	end
end

local function start(pack)
	h.storeTabsState(pack)
	for _, name in
		{
			"buildInstant",
			"builderGone",
			"shopLook",
			"shopRevamp",
			"shopInfo",
			"passInfo",
			"passGrid",
			"starterHero",
			"starterPet",
			"starterBuilder",
			"starterTriple",
			"coinLadder",
			"coinSideBySide",
			"allPasses",
		}
	do
		h.flag(name, true)
	end
	for key, robux in PRICES do
		game:GetService("ReplicatedStorage"):SetAttribute("PassPrice_" .. key, robux)
	end
	h.UI.setShop(ShopViewRules.cards(price, function()
		return false
	end, LiveFlags.isOn))
	h.UI.setStore({}, if pack then PACK else nil, true, 299, 25, EVERY)
end

return {
	scenes = {
		{
			"BuilderGoneStarter",
			function()
				start(true)
				h.UI.setStarter(
					StarterViewRules.items(price, LiveFlags.isOn),
					99,
					os.time() + 44 * 3600
				)
				h.UI.open("Starter")
				clean()
			end,
		},
		{
			"BuilderGoneFeatured",
			function()
				start(true)
				h.UI.open("Shop")
				clean()
			end,
		},
		{
			"BuilderGonePasses",
			function()
				start(false)
				h.UI.open("Shop")
				h.UI.showShopTab("Passes")
				clean()
			end,
		},
		{
			"BuilderGoneEveryPass",
			function()
				start(false)
				h.UI.open("Shop")
				h.UI.showShopTab("Passes")
				h.UI.showShopInfo("AllPasses")
				clean()
			end,
		},
	},
	close = function()
		for key in PRICES do
			game:GetService("ReplicatedStorage"):SetAttribute("PassPrice_" .. key, nil)
		end
	end,
}
