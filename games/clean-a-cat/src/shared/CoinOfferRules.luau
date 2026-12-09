--!strict
-- CoinOfferRules: the launch coin offer on the side of the HUD (switch coinOffer, issue 1807). Derek, decisions page,
-- 2026-12-05: "make something like the 2x money really cheap like 10 robux and show it on screen until purchased,
-- then have it change to be 3x money similar to how we did it on catch a cat ... then can put prices back to normal".
-- Design-Agent's spec is on the issue.
--
-- With the switch on (and passes): one small card in the side ad spot shows the next rung of the coin ladder the
-- player does not own: 2x Coins, then 3x Coins once 2x is owned (coinLadder), then 4x Coins once 3x is owned
-- (quadCoins, issue 2368), then nothing. It shows the pass's
-- picture, its name and the price Roblox charges, with the regular price struck beside it only when the sale is on
-- and the live price really is lower (SaleRules.was, through ShopViewRules.cards: the same card the Shop shows). A
-- tap asks the server for Roblox's purchase prompt (RequestPass, which checks everything again and shows the price
-- once more); the round "i" opens the Shop on that pass. The Starter Pack's ad leaves the side spot while the switch
-- is on and stays in the Shop.
--
-- Never in the first session's tutorial: the server marks the player (SettledRules.ATTRIBUTE) once the tutorial's
-- time is up and the first cat is washed. No timer, no "hurry", nothing bobs and nothing opens by
-- itself. Prices are not in code: the owner sets them on Roblox.
-- Pure, so tests/specs/CoinOfferRules.spec.luau covers it.
local Passes = require(script.Parent:WaitForChild("Passes"))
local SettledRules = require(script.Parent:WaitForChild("SettledRules"))
local ShopViewRules = require(script.Parent:WaitForChild("ShopViewRules"))

local CoinOfferRules = {}

CoinOfferRules.FLAG = "coinOffer"
CoinOfferRules.READY_ATTRIBUTE = SettledRules.ATTRIBUTE -- Player attribute: true once the first session has settled
CoinOfferRules.RUNGS = table.freeze({ "DoubleCoins", "TripleCoins", "QuadCoins" }) :: { string }

export type Offer = {
	key: string, -- the Passes key, what RequestPass names
	icon: string, -- an Icons name
	title: string,
	price: number, -- Robux, as Roblox charges
	was: number?, -- the regular price, only when the sale is on and `price` really is lower
}

type IsOn = (flag: string) -> boolean

-- True when the offer has the side spot (and the Starter Pack's ad does not).
function CoinOfferRules.active(isOn: IsOn): boolean
	return isOn(CoinOfferRules.FLAG) and isOn(Passes.FLAG)
end

-- The offer to show, or nil: the switches on, the player marked `ready`, and a rung of the ladder that the Shop
-- offers now, that has a price and that the player does not own. `price(key)` reads the price attribute, `owns(key)`
-- the player's pass attribute.
function CoinOfferRules.offer(
	price: (key: string) -> unknown,
	owns: (key: string) -> boolean,
	isOn: IsOn,
	ready: boolean
): Offer?
	if not CoinOfferRules.active(isOn) or not ready then
		return nil
	end
	for _, card in ShopViewRules.cards(price, owns, isOn) do
		if table.find(CoinOfferRules.RUNGS, card.key) and not card.owned and not card.locked then
			return {
				key = card.key,
				icon = card.icon,
				title = card.name,
				price = card.price,
				was = card.was,
			}
		end
	end
	return nil
end

-- What the card says to a screen reader.
function CoinOfferRules.says(offer: Offer): string
	if offer.was then
		return `{offer.title}: {offer.price} Robux instead of {offer.was}`
	end
	return `{offer.title}: {offer.price} Robux`
end

return table.freeze(CoinOfferRules)
