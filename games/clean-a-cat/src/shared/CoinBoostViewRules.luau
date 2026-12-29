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
-- boostBuyNow (issue 4135, Derek 2026-12-23: "should just prompt you with the buy for 5 robux right away not take
-- you to this pop up"): the tap asks the server for Roblox's own purchase prompt for that pass at once (RequestPass,
-- as the coinOffer card and busyBuy do) and no Shop opens. Roblox's prompt shows the price and asks the player to
-- confirm, so it is still never a purchase in one tap.
--
-- boostBack (issue 4181, Derek 2026-12-23: "2x money disappeared after rejoin which shouldnt happen"): the session
-- wait is for a new player's first minutes only. The server marks the tutorial done from saved play time, so a
-- player who comes back gets the mark seconds after joining, while a first session gets it at
-- SpaRules.TUTORIAL_ENDS_AT seconds of play (2:45). A mark seen in the first BACK_SECONDS of the session means the
-- tutorial ended in an earlier session, and the button shows at once instead of 3 minutes after every rejoin
-- (CoinBoostViewRules.wait). BACK_SECONDS is well under the tutorial's length, so a client that started late behind
-- a long loading screen is never taken for a returning player.
--
-- boostPrice (issue 4212, Derek 2026-12-23: "make the 5 robux for 2x easier to see the text for and notice not same
-- as all the other menu text"): the price under the button's picture is a price tag, white on a green pill with an
-- ink rim (green is the colour of Buy everywhere), where every other menu word is bare outlined text. It does not
-- move, flash or pulse. HUD/SideButtons draws it (CoinBoostViewRules.tagged).
--
-- boostSooner (issue 5144): about half of new players leave before the three minutes are up and never saw it, so it
-- comes with the second customer's cat they washed by hand and were paid for, or with the end of the tutorial, whichever
-- is first, and no wait on top (CoinBoostViewRules.ready and wait).
--
-- Not in the first minutes (without boostSooner): only once the tutorial is done (the Player attribute TutorialDone) and HIDE_SECONDS of
-- this session have passed. Not while the launch coin offer (CoinOfferRules, switch coinOffer) holds the side spot
-- with the same pass, so one offer shows at a time. Nothing random is sold, so no odds. Pure, so
-- tests/specs/CoinBoostViewRules.spec.luau covers it; CoinBoostController and HUD/SideButtons use it.
local CoinOfferRules = require(script.Parent:WaitForChild("CoinOfferRules"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local ShopViewRules = require(script.Parent:WaitForChild("ShopViewRules"))

local CoinBoostViewRules = {}

CoinBoostViewRules.FLAG = "coinBoostButton"
CoinBoostViewRules.BUY_FLAG = "boostBuyNow" -- (issue 4135) a tap asks for the purchase prompt at once, no Shop
CoinBoostViewRules.BACK_FLAG = "boostBack" -- (issue 4181) no session wait for a player who comes back
CoinBoostViewRules.BACK_SECONDS = 60 -- of this session: a tutorial mark seen before this came with the save
CoinBoostViewRules.SOON_FLAG = "boostSooner" -- (issue 5144) from the second paid wash on
CoinBoostViewRules.SOON_WASHES = 2 -- customers' cats washed by hand and paid for on this visit
CoinBoostViewRules.PRICE_FLAG = "boostPrice" -- (issue 4212) the price under the picture is a green price tag
CoinBoostViewRules.BELOW_FLAG = "boostPriceBelow" -- (issue 4579) the tag stands under the picture, not over its "x2"
CoinBoostViewRules.BELOW_PICTURE = 0.82 -- the picture's side then, of the button's: both end above the goal card
CoinBoostViewRules.RAINBOW_FLAG = "starterStack" -- (issue 4747) its "x2" and its price in rainbow colours, no pill
CoinBoostViewRules.RAINBOW_WORDS = 1.4 -- the price's size then, of the menu words': "5" and a sign is short
CoinBoostViewRules.CLOSE_FLAG = "offerSmall" -- (issue 5134) that price close under the "x2"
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

-- (boostBuyNow) Whether a tap asks for Roblox's purchase prompt at once instead of opening the Shop on the pass.
function CoinBoostViewRules.buysNow(isOn: IsOn): boolean
	return isOn(CoinBoostViewRules.FLAG) and isOn(CoinBoostViewRules.BUY_FLAG)
end

-- (boostPrice) Whether `window`'s quick menu word `word` is drawn as a price tag: the coin boost button's price.
function CoinBoostViewRules.tagged(isOn: IsOn, window: string, word: string): boolean
	return window == CoinBoostViewRules.WINDOW
		and word ~= ""
		and isOn(CoinBoostViewRules.FLAG)
		and isOn(CoinBoostViewRules.PRICE_FLAG)
end

-- (starterStack, issue 4747) Whether they are drawn in the rainbow the Starter Pack's price has.
function CoinBoostViewRules.rainbow(isOn: IsOn, window: string, word: string): boolean
	return window == CoinBoostViewRules.WINDOW
		and word ~= ""
		and isOn(CoinBoostViewRules.FLAG)
		and isOn(CoinBoostViewRules.RAINBOW_FLAG)
end

-- (boostPriceBelow) How far under the button's top the price starts, design px: under the whole picture, `picture` px
-- high, and the pill's `rim`. (offerSmall, issue 5134; Derek 2026-12-29: "the gap between the 2x couns and the cost
-- 5robux showing is too big") With no pill the bare words start where the "x2" on the picture ends (`wordEnds`, a
-- share of it), so their ink edges meet and neither covers the other.
function CoinBoostViewRules.priceTop(
	isOn: IsOn,
	picture: number,
	rim: number,
	wordEnds: number,
	rainbow: boolean
): number
	if rainbow and isOn(CoinBoostViewRules.CLOSE_FLAG) then
		return math.ceil(picture * wordEnds)
	end
	return picture + rim + 1
end

-- Whether the player is far enough in: the tutorial's mark, or (boostSooner) `washes` paid hand washes.
function CoinBoostViewRules.ready(isOn: IsOn, tutorialDone: boolean, washes: number): boolean
	return tutorialDone
		or (isOn(CoinBoostViewRules.SOON_FLAG) and washes >= CoinBoostViewRules.SOON_WASHES)
end

-- Seconds of this session the button waits. `readyAt` is the session second at which the tutorial's mark was first
-- seen (nil: not noted). (boostBack) A mark seen in the first BACK_SECONDS means the player came back with the
-- tutorial done: no wait. (boostSooner) No wait for anyone.
function CoinBoostViewRules.wait(isOn: IsOn, readyAt: number?): number
	if isOn(CoinBoostViewRules.SOON_FLAG) then
		return 0
	end
	if
		isOn(CoinBoostViewRules.BACK_FLAG)
		and readyAt ~= nil
		and readyAt == readyAt
		and readyAt < CoinBoostViewRules.BACK_SECONDS
	then
		return 0
	end
	return CoinBoostViewRules.HIDE_SECONDS
end

-- The pass the button offers now, or nil: its switch and passes on, the player ready, the session old enough
-- (CoinBoostViewRules.wait, with `readyAt` the session second the player became ready), the launch offer not holding
-- the same spot, and a rung the Shop offers now, priced, not owned and not greyed.
function CoinBoostViewRules.boost(
	price: (key: string) -> unknown,
	owns: (key: string) -> boolean,
	isOn: IsOn,
	ready: boolean,
	played: number,
	readyAt: number?
): Boost?
	if not isOn(CoinBoostViewRules.FLAG) or not isOn(Passes.FLAG) then
		return nil
	end
	if not ready or played < CoinBoostViewRules.wait(isOn, readyAt) then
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
				says = if CoinBoostViewRules.buysNow(isOn)
					then `{card.name} for {card.price} Robux`
					else `{card.name} for {card.price} Robux: see it in the Shop`,
			}
		end
	end
	return nil
end

return table.freeze(CoinBoostViewRules)
