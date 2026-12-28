--!strict
-- CoinTile: what the quick menu's coin boost button (HUD/SideButtons "CoinBoost", switch coinBoostButton) shows.
-- Usually CoinBoostController's own boost: the next coin pass not owned, its picture and price, a tap opens the Shop
-- on it. With the switch coinOfferTile (issue 3241, CoinOfferRules.tiled) the same button also stands in for the
-- launch coin offer on a short screen, where the offer's card near the top middle hides (HUD/StarterAd.coinTiled):
-- the offer's picture and the price Roblox charges, and a tap opens the Shop on that pass (the offer's "i" handler),
-- never a purchase prompt. One button, one way in, nothing opens by itself and nothing here fires a remote.
--   CoinTile.setBoost(boost)   CoinBoostViewRules.boost's pass, or nil
--   CoinTile.onTap(fn)         fn() on a tap while the button shows the controller's boost
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoinBoostViewRules = require(Shared:WaitForChild("CoinBoostViewRules"))
local CoinOfferRules = require(Shared:WaitForChild("CoinOfferRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PhoneMenuRules = require(Shared:WaitForChild("PhoneMenuRules"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))
local StarterStackRules = require(Shared:WaitForChild("StarterStackRules"))

local SideButtons = require(script.Parent:WaitForChild("SideButtons"))
local StarterAd = require(script.Parent:WaitForChild("StarterAd"))

local CoinTile = {}

local WINDOW = CoinBoostViewRules.WINDOW
local boost: CoinBoostViewRules.Boost? = nil
local tap: (() -> ())? = nil
local hooked = false

-- (phoneMenu, issue 3834) the coin with its big "x2" in place of the Shop card's picture
local function icon(name: string): string
	return PhoneMenuRules.boostIcon(LiveFlags.isOn(PhoneMenuRules.FLAG), name)
end

-- (starterStack, issue 4747) "5" and Roblox's Robux sign in rainbow colours in place of "5 Robux"
local function words(price: number, usual: string): string
	return if LiveFlags.isOn(CoinBoostViewRules.RAINBOW_FLAG)
		then StarterStackRules.price(price)
		else usual
end

local function sync()
	local offer = StarterAd.coinTiled()
	local own = boost
	if offer then
		SideButtons.setLook(
			WINDOW,
			icon(offer.icon),
			words(offer.price, ShopViewRules.priceText(offer.price)),
			CoinOfferRules.tileSays(offer)
		)
	elseif own then
		SideButtons.setLook(WINDOW, icon(own.icon), words(own.price, own.caption), own.says)
	end
	SideButtons.setOffered(WINDOW, offer ~= nil or own ~= nil)
end

local function hook()
	if hooked then
		return
	end
	hooked = true
	StarterAd.onTile(sync) -- the offer came, went or changed, or the screen turned
	SideButtons.onChanged(sync) -- (phoneMenu) its switch flipped: the picture changes
	SideButtons.onTap(WINDOW, function()
		local offer = StarterAd.coinTiled()
		if offer then
			StarterAd.coinInfo(offer.key)
		elseif tap then
			tap()
		end
	end)
end

function CoinTile.setBoost(new: CoinBoostViewRules.Boost?)
	boost = new
	hook()
	sync()
end

function CoinTile.onTap(fn: () -> ())
	tap = fn
	hook()
end

return CoinTile
