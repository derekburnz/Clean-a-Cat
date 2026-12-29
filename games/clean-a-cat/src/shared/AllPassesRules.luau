--!strict
-- AllPassesRules: Every Pass (issue 2475; docs/design/clean-a-cat/features/all-passes.md), one game pass that gives
-- every game pass in shared/Passes that is made on this experience, now and later, behind the switch allPasses, off
-- by default. Derek, 2026-12-09: "a pass that gives all present and future passes in one purchase and can show the
-- value saved".
--
-- It is not in Passes.KEYS on purpose: Passes.KEYS is the list it covers, so a pass added there later is covered the
-- moment its id is made, with no change here and no rejoin (PassService.owns). Its key is saved in save.passes like
-- any pass. The switch only opens the sale: a player who owns it keeps every pass with the switch off, as with the
-- coin ladder; only the passes switch takes passes away (the rollback).
--
-- Honest value (monetization-policy, no dark patterns): the card's "buying each" total is the sum of Roblox's own
-- prices for the passes THIS player does not own yet and could buy one by one today (a coin rung only while its
-- ladder switch sells it). The saving is that total minus Every Pass's price, never rounded up. When it saves nothing
-- (a player who owns most passes) there is no card and the server refuses the prompt. A price Roblox has not given
-- yet hides the card: no saving is ever guessed. Pure, so tests/specs/AllPassesRules.spec.luau covers it.
--
-- While the launch sale is on (issue 2858, Derek 2026-12-10: "we can leave it at 399 we will have more passes later
-- and off sale it would save more so show the offsale total savings for the every pass"), each counted pass is
-- valued at its regular price (SaleRules.REGULAR_PASSES, the price it goes back to when the sale ends). The tag is
-- "Save 672 (60%)" on the sale and off it: with "vs regular prices" after it (until issue 4615) it ran under the price
-- button on a phone and over the card's edge on a computer. The card's "i" says regular prices are counted
-- (PassInfoRules). Roblox's own price must still be known, so an unpriced pass still hides the card.
local BuilderGoneRules = require(script.Parent:WaitForChild("BuilderGoneRules"))
local Products = require(script.Parent:WaitForChild("Products"))
local SaleRules = require(script.Parent:WaitForChild("SaleRules"))

local AllPassesRules = {}

AllPassesRules.KEY = "AllPasses" -- in save.passes, the Player attribute Pass_AllPasses and the RequestPass key
AllPassesRules.FLAG = "allPasses"
AllPassesRules.NAME = "Every Pass"
AllPassesRules.TEXT = "Every pass in the game, and every new one we add"
AllPassesRules.PRICE = 399 -- Robux; 599 until issue 2689 (more than every pass on the sale). Set on Roblox by store-setup; the server reads it back

-- The pass id per experience; 0 until Derek makes the pass in Creator Hub (then the card can show).
AllPassesRules.IDS_BY_GAME = table.freeze({
	[Products.DEV_GAME_ID] = table.freeze({ AllPasses = 2114809760 }), -- made off sale by store-setup 2026-12-09 (#2481)
	[Products.LIVE_GAME_ID] = table.freeze({ AllPasses = 2113995724 }), -- made off sale by store-setup 2026-12-09
}) :: { [number]: { [string]: number } }
AllPassesRules.NONE = table.freeze({ AllPasses = 0 }) :: { [string]: number }

local ids = Products.pick(AllPassesRules.IDS_BY_GAME, Products.currentGame(), AllPassesRules.NONE)
local priceIds = Products.priceSet(
	AllPassesRules.IDS_BY_GAME,
	Products.currentGame(),
	Products.inStudio(),
	AllPassesRules.NONE
)

local function positive(id: number?): number?
	return if type(id) == "number" and id > 0 then id else nil
end

-- Every Pass's id in the experience this runs in, or nil while it is not made.
function AllPassesRules.id(): number?
	return positive(ids.AllPasses)
end

-- The id whose price shows (the dev id in a local Studio copy). Never to sell or to check ownership.
function AllPassesRules.priceId(): number?
	return positive(priceIds.AllPasses)
end

-- The switches that sell a coin rung one by one (Passes.LADDER_FLAG, Passes.QUAD_FLAG); kept here as words so this
-- module needs no Passes require and the spec can pass any list.
local RUNG_NEEDS = table.freeze({
	TripleCoins = table.freeze({ "coinLadder" }),
	QuadCoins = table.freeze({ "coinLadder", "quadCoins" }),
}) :: { [string]: { string } }

-- Whether pass `key` can be bought one by one today, by the ladder's path if it is a rung. (builderGone, issue 4735)
-- The Second Builder can't, so it is never part of the saving.
function AllPassesRules.sellable(key: string, isOn: (flag: string) -> boolean): boolean
	if BuilderGoneRules.gone(key, isOn) then
		return false
	end
	local needs: { string }? = RUNG_NEEDS[key]
	if needs == nil then
		return true
	end
	for _, flag in needs do
		if not isOn(flag) then
			return false
		end
	end
	return true
end

export type Value = {
	keys: { string }, -- the passes it adds for this player, in the shop's order
	each: number, -- their Robux bought one by one
	price: number, -- Every Pass's Robux
	saves: number, -- each - price
	percent: number, -- saves as a percent of each, rounded down to a multiple of 5 (0 under 5)
	regular: boolean, -- true when each is summed at regular prices (launch sale on), so the "each" words say so
}

-- What Every Pass is worth to one player, or nil when the card must not show: no price for it yet, a price missing
-- for a pass it would count, or nothing saved. `keys` is Passes.KEYS; `made(key)` is true when that pass has an id
-- here; `priceOf(key)` is Roblox's price (nil while unknown).
function AllPassesRules.value(
	keys: { string },
	made: (key: string) -> boolean,
	owns: (key: string) -> boolean,
	isOn: (flag: string) -> boolean,
	priceOf: (key: string) -> number?,
	price: number?
): Value?
	if price == nil or price <= 0 then
		return nil
	end
	local adds: { string } = {}
	local each = 0
	local regular = SaleRules.running(isOn) -- (saleEnds) never the regular prices after the end
	for _, key in keys do
		if
			key == AllPassesRules.KEY
			or not made(key)
			or owns(key)
			or not AllPassesRules.sellable(key, isOn)
		then
			continue
		end
		local robux = priceOf(key)
		if robux == nil or robux <= 0 then
			return nil -- never a guessed total
		end
		table.insert(adds, key)
		local full: number? = if regular then SaleRules.REGULAR_PASSES[key] else nil
		each += if full ~= nil and full > robux then full else robux
	end
	local saves = each - price
	if saves <= 0 then
		return nil
	end
	return {
		keys = adds,
		each = each,
		price = price,
		saves = saves,
		percent = SaleRules.shownPercent(saves * 100 / each), -- down to a multiple of 5 (issue 2863)
		regular = regular,
	}
end

-- Whether a player owning Every Pass holds pass `key`: every pass made here but itself.
function AllPassesRules.covers(key: string, made: (key: string) -> boolean): boolean
	return key ~= AllPassesRules.KEY and made(key)
end

export type Card = {
	price: number, -- Every Pass's Robux
	each: number?, -- the passes it adds, one by one (struck on the button); nil once owned and with an own price
	save: string?, -- "Save 346 (36%)", "Save 35%" with an own price; nil once owned
	owned: boolean,
}

-- The card of a player who does not own it: `price` is what they pay. Where that is not the store's price, the totals
-- are not in what they pay, so only the percent is said.
function AllPassesRules.offer(value: Value, price: number): Card
	if price ~= value.price then
		return {
			price = price,
			each = nil,
			save = if value.percent > 0 then `Save {value.percent}%` else nil,
			owned = false,
		}
	end
	local _, save = AllPassesRules.words(value)
	return { price = price, each = value.each, save = save, owned = false }
end

-- (allPasses) The Shop card's numbers for one player, or nil for no card: switch off, the pass not made, no price,
-- or (not owned) nothing saved. `ownsIt` is whether the player holds Every Pass itself.
function AllPassesRules.card(
	keys: { string },
	made: (key: string) -> boolean,
	owns: (key: string) -> boolean,
	isOn: (flag: string) -> boolean,
	priceOf: (key: string) -> number?,
	ownsIt: boolean,
	storeOf: ((key: string) -> number?)? -- (ownPrice) the server's prices, where `priceOf` gives the player's own
): Card?
	local price = priceOf(AllPassesRules.KEY)
	if not isOn(AllPassesRules.FLAG) or AllPassesRules.id() == nil or price == nil then
		return nil
	end
	if ownsIt then
		return { price = price, each = nil, save = nil, owned = true }
	end
	-- (ownPrice, issue 5146) the saving is worked out in store prices, as the server does before a prompt. A player whose
	-- price is another one sees its percent alone (offer)
	local store: (key: string) -> number? = if storeOf then storeOf else priceOf
	local full = store(AllPassesRules.KEY)
	local value = AllPassesRules.value(keys, made, owns, isOn, store, full)
	if value == nil then
		return nil
	end
	return AllPassesRules.offer(value, price)
end

-- The card's two lines, in plain words: what it costs one by one (at regular prices while the launch sale is on), and
-- what is saved, short enough for the tag on every card (issue 4615). A percent under 5 is left out.
function AllPassesRules.words(value: Value): (string, string)
	local percent = if value.percent > 0 then ` ({value.percent}%)` else ""
	local each = if value.regular then "at regular prices" else "one by one"
	return `{value.each} {each}`, `Save {value.saves}{percent}`
end

return table.freeze(AllPassesRules)
