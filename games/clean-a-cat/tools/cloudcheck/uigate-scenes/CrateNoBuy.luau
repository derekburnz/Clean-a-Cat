--!nocheck
-- CrateNoBuy (issue 5338, switch crateNoBuy): no Robux crates in the Crates menu, through the real controllers, for a
-- player who holds no crate and may buy. Each scene fails on a miss.
--   CrateNoBuyShelf  the Bubble Crate's card says where it comes from, with no Get more; it had one with the switch off
--   CrateNoBuyOdds   the chances page from the Crates menu has no Robux row
--   CrateNoBuyShop   opened by a crate card in the Shop it still has them
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local Shelf = h.UIShim.require(CLIENT .. "Controllers.CrateShelfController")
local CrateWindow = h.UIShim.require(CLIENT .. "Controllers.CrateWindowController")
local CrateRules = h.UIShim.require(SHARED .. "CrateRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local Products = h.UIShim.require(SHARED .. "Products")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer

local PRICES = { CrateOne = 49, CrateFive = 199 }
local FLAGS = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"crateShop",
	"crateBuyRow",
	"crateBuyTidy",
	"openRoom",
}
local before = nil -- the prices as they were

local function check(ok, what)
	if not ok then
		error(`crateNoBuy: {what}`, 0)
	end
end

-- The switch written as the server writes it, so the off side also runs where dev's switches are pinned.
local function noBuy(on)
	ReplicatedStorage:SetAttribute(LiveFlags.ATTRIBUTE_PREFIX .. "crateNoBuy", on)
end

local function ready()
	for _, flag in FLAGS do
		h.flag(flag, true)
	end
	h.UI.closeAll()
	for _, kind in CrateRules.KINDS do
		player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, 0)
	end
	player:SetAttribute(CrateRules.SHOP_ATTRIBUTE, true)
	if before == nil then
		before = {}
		for key in PRICES do
			before[key] = ReplicatedStorage:GetAttribute(Products.PRICE_PREFIX .. key) or false
		end
	end
	for key, price in PRICES do
		ReplicatedStorage:SetAttribute(Products.PRICE_PREFIX .. key, price)
	end
	noBuy(true)
end

local function bubble()
	local card = player:FindFirstChildOfClass("PlayerGui"):FindFirstChild(`Card_{CrateRules.SHOP_KIND}`, true)
	check(card, "the Bubble Crate has no card")
	return card
end

-- Whether the open crate window shows its Robux rows.
local function sells()
	for _, d in player:FindFirstChildOfClass("PlayerGui"):GetDescendants() do
		if d.Name == "Shop" and d.Parent and d:FindFirstChild("Title") and d.Title.Text == "More crates" then
			return d.Visible
		end
	end
	error("crateNoBuy: the crate window has no Robux part to look at", 0)
end

return {
	scenes = {
		{
			"CrateNoBuyShelf",
			function()
				ready()
				noBuy(false)
				Shelf.show()
				h.UIShim.advance(1)
				check(bubble():FindFirstChild("GetMore", true), "no Get more with the switch off: the scene proves nothing")
				h.UI.closeAll()
				noBuy(true)
				Shelf.show()
				h.UIShim.advance(1)
				check(bubble():FindFirstChild("GetMore", true) == nil, "Get more still shows")
				check(bubble():FindFirstChild("From", true), "the card does not say where the crate comes from")
			end,
		},
		{
			"CrateNoBuyOdds",
			function()
				ready()
				CrateWindow.show(CrateRules.SHOP_KIND)
				h.UIShim.advance(1)
				check(not sells(), "the chances page still sells crates")
			end,
		},
		{
			"CrateNoBuyShop",
			function()
				ready()
				CrateWindow.show(CrateRules.SHOP_KIND, true)
				h.UIShim.advance(1)
				check(sells(), "the Shop's crate card leads to no Robux rows")
			end,
		},
	},
	close = function()
		if before == nil then
			return
		end
		h.UI.closeAll()
		h.UI.setCrateShop({})
		for key, price in before do
			ReplicatedStorage:SetAttribute(Products.PRICE_PREFIX .. key, price or nil)
		end
		before = nil
		player:SetAttribute(CrateRules.SHOP_ATTRIBUTE, nil)
		for _, kind in CrateRules.KINDS do
			player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, nil)
		end
	end,
}
