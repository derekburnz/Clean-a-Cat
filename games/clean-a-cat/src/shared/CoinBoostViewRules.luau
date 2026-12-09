--!strict
-- CoinBoostViewRules: the coin boost button in the HUD's quick menu (switch coinBoostButton, issue 2358;
-- docs/growth/monetization-deep-dive.md section 4, pick 2; Derek 2026-12-08: "especially with having something really
-- cheap like I do here for 2 times money to help hit the 100 highly engaged players faster").
--
-- The next rung of the coin ladder the player does not own, as the Shop offers it (Passes.offered through
-- ShopViewRules.cards, the same card): 2x Coins, then 3x once 2x is owned (coinLadder), then 4x once 3x is owned
-- (quadCoins), then nothing. The button is that pass's picture with its price under it; a tap opens the Shop on that
-- pass's card, where Buy asks the server for Roblox's prompt. It never opens anything by itself and is never a
-- purchase in one tap.
--
-- Not in the first minutes: only once the tutorial is done (the Player attribute TutorialDone) and HIDE_SECONDS of
-- this session have passed. Not while the launch coin offer (CoinOfferRules, switch coinOffer) holds the side spot
-- with the same pass, so one offer shows at a time. Nothing random is sold, so no odds. Pure, so
-- tests/specs/CoinBoostViewRules.spec.luau covers it; CoinBoostController and HUD/SideButtons use it.
local CoinOfferRules = require(script.Parent:WaitForChild("CoinOfferRules"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local ShopViewRules = require(script.Parent:WaitForChild("ShopViewRules"))

local CoinBoostViewRules = {}

CoinBoostViewRules.FLAG = "coinBoostButton"
CoinBoostViewRules.WINDOW = "CoinBoost" -- its HUD/SideButtons entry; a tap opens the Shop, not a window of its own
CoinBoostViewRules.READY_ATTRIBUTE = "TutorialDone" -- Player attribute: the first session's tutorial has ended
CoinBoostViewRules.HIDE_SECONDS = 180 -- of this session before it shows
CoinBoostViewRules.RUNGS = CoinOfferRules.RUNGS

export type Boost = {
	key: string, -- the Passes key the Shop opens on
	icon: string, -- the pass's Shop picture (coins with 2x, 3x or 4x)
	price: number, -- Robux, as Roblox charges
	caption: string, -- the word under the picture: the price
	says: string, -- the button's hint
}

type IsOn = (flag: string) -> boolean

-- The pass the button offers now, or nil: its switch and passes on, the player ready, the session old enough, the
-- launch offer not holding the same spot, and a rung the Shop offers now, priced, not owned and not greyed.
function CoinBoostViewRules.boost(
	price: (key: string) -> unknown,
	owns: (key: string) -> boolean,
	isOn: IsOn,
	ready: boolean,
	played: number
): Boost?
	if not isOn(CoinBoostViewRules.FLAG) or not isOn(Passes.FLAG) then
		return nil
	end
	if not ready or played < CoinBoostViewRules.HIDE_SECONDS then
		return nil
	end
	if CoinOfferRules.active(isOn) then
		return nil
	end
	for _, card in ShopViewRules.cards(price, owns, isOn) do
		if
			table.find(CoinBoostViewRules.RUNGS, card.key)
			and not card.owned
			and not card.locked
		then
			return {
				key = card.key,
				icon = card.icon,
				price = card.price,
				caption = ShopViewRules.priceText(card.price),
				says = `{card.name} for {card.price} Robux: see it in the Shop`,
			}
		end
	end
	return nil
end

return table.freeze(CoinBoostViewRules)
