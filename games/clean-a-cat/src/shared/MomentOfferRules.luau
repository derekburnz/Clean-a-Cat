--!strict
-- MomentOfferRules (switch momentOffer, issue 5142): the next coin pass offered at the moment it matters. On a wash
-- recap: the coins that pass would have added to this very wash. In Build and Supplies: in the card of an item the
-- player is short of coins for. A calm row in what is already on screen; nothing opens by itself.
--
--   recap: from the second paid wash of a visit, on at most one recap in RECAP_EVERY
--   everywhere: never again in the visit once a coin pass's prompt was closed without buying, never a pass owned
--
-- The number is worked out from what the server paid (RecapRules.Recap) with the server's own functions, in the order
-- SpaService pays them; when they do not give back what it paid, no number is shown.
-- Pure, so tests/specs/MomentOfferRules.spec.luau covers it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local CoinOfferRules = require(script.Parent:WaitForChild("CoinOfferRules"))
local EventRules = require(script.Parent:WaitForChild("EventRules"))
local Guard = require(script.Parent:WaitForChild("Guard"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local RecapRules = require(script.Parent:WaitForChild("RecapRules"))
local ShopViewRules = require(script.Parent:WaitForChild("ShopViewRules"))

local MomentOfferRules = {}

MomentOfferRules.FLAG = "momentOffer"
-- Where a prompt was asked for: RequestPass's second argument and purchase_step's third field.
MomentOfferRules.RECAP = "recap"
MomentOfferRules.BUILD = "short_build"
MomentOfferRules.SUPPLIES = "short_supplies"
MomentOfferRules.PLACES = table.freeze({
	MomentOfferRules.RECAP,
	MomentOfferRules.BUILD,
	MomentOfferRules.SUPPLIES,
}) :: { string }
-- (issue 5386) What the client tells ReportShop, with the pass and the place, once for each recap the row is seen on, and
-- counted as the custom event offer_shown, so "never shown" and "shown, nobody tapped" are two answers.
MomentOfferRules.SHOWN = "offer"
MomentOfferRules.RECAP_FROM = 2 -- the first paid wash of a visit that may show it
MomentOfferRules.RECAP_EVERY = 3
MomentOfferRules.SHORT_SAY = "on every wash"

export type Offer = {
	key: string, -- the Passes key, what RequestPass names
	icon: string, -- an Icons name
	name: string, -- "2x Coins"
	price: number, -- Robux, as Roblox charges
	extra: number?, -- (recap) the coins it would have added to this wash
}

type IsOn = (flag: string) -> boolean
type Owns = (key: string) -> boolean

-- The next coin pass the Shop offers this player, or nil: with every one owned, no price yet, a switch off, or
-- `closed` (a coin pass's prompt was closed this visit).
function MomentOfferRules.offer(
	price: (key: string) -> unknown,
	owns: Owns,
	isOn: IsOn,
	closed: boolean
): Offer?
	if closed or not isOn(MomentOfferRules.FLAG) or not isOn(Passes.FLAG) then
		return nil
	end
	for _, card in ShopViewRules.cards(price, owns, isOn) do
		if table.find(CoinOfferRules.RUNGS, card.key) and not card.owned and not card.locked then
			return { key = card.key, icon = card.icon, name = card.name, price = card.price }
		end
	end
	return nil
end

-- Whether paid wash number `wash` of this visit may show the offer; `last` is the one that last did (nil: none yet).
function MomentOfferRules.recapDue(wash: number, last: number?): boolean
	return wash >= MomentOfferRules.RECAP_FROM
		and (last == nil or wash - last >= MomentOfferRules.RECAP_EVERY)
end

-- The extra coins this wash would have paid with pass `key` too, or nil when that cannot be said for certain.
-- `event`: a live event's coins value now (EventRules.ATTRIBUTE_PREFIX .. "coins").
function MomentOfferRules.extra(
	recap: RecapRules.Recap,
	key: string,
	owns: Owns,
	isOn: IsOn,
	event: number?
): number?
	-- the opening gift tops the first wash up to a set sum, so more pay would only make the gift smaller
	if recap.mascot or (recap.opening or 0) > 0 then
		return nil
	end
	local pass, plus = recap.pass or 0, recap.plus or 0
	local lucky, bonus = recap.lucky or 0, recap.event or 0
	local base = RecapRules.total(recap) - pass - plus - lucky - bonus
	local big = isOn(Passes.SPONGE_BIG_FLAG)
	-- SpaService's order: the passes on the wash's pay, Plus beside them, then Lucky Hour and the event on it all
	local function pay(has: Owns): (number, number, number)
		local more = Passes.handExtra(base, has, big)
		local before = base + more + plus
		return more,
			if lucky > 0 then math.floor(before * (CheckinRules.LUCKY_TIMES - 1)) else 0,
			if bonus > 0 then EventRules.coinExtra(before, event) else 0
	end
	local passNow, luckyNow, bonusNow = pay(owns)
	if passNow ~= pass or luckyNow ~= lucky or bonusNow ~= bonus then
		return nil -- a pass or an event changed since the pay
	end
	local passThen, luckyThen, bonusThen = pay(function(other: string): boolean
		return other == key or owns(other)
	end)
	local extra = passThen + luckyThen + bonusThen - pass - lucky - bonus
	return if extra > 0 then extra else nil
end

-- The offer's two lines of words: the wash's own number on a recap, else what the pass does.
function MomentOfferRules.words(offer: Offer): (string, string)
	if offer.extra then
		return `+{offer.extra} more`, `with {offer.name}`
	end
	return offer.name, MomentOfferRules.SHORT_SAY
end

-- offer_shown's two fields from a client's report, or nil: not that report, or a pass or place that is none of ours.
function MomentOfferRules.shown(what: unknown, key: unknown, place: unknown): { string }?
	local pass = Guard.oneOf(key, CoinOfferRules.RUNGS)
	local at = Guard.oneOf(place, MomentOfferRules.PLACES)
	return if what == MomentOfferRules.SHOWN and pass and at then { pass, at } else nil
end

-- What it says to a screen reader.
function MomentOfferRules.says(offer: Offer): string
	local top, under = MomentOfferRules.words(offer)
	return `{top} {under}, {offer.price} Robux`
end

return table.freeze(MomentOfferRules)
