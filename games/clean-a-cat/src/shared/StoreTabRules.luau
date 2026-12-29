--!strict
-- StoreTabRules: the Shop as picture tabs (issue 1769; Design-Agent's spec store-tabs.md, 2026-12-08), behind the
-- switch storeTabs, off by default. Derek, 2026-12-04: "the actual store from the catch a cat cafe design is quite
-- good ... made it to claim codes you go through store and it starts on the top featured so people see it".
--
-- A column of round picture tabs on the left and the tab's cards on the right. The window opens on Featured every
-- time. Each card is one picture, one name and one price button; an owned pass says "Yours" and goes to the end of its
-- tab. Nothing here sells anything new or changes a price: the cards are the same passes, crates and pack.
--   Featured  the Starter Pack while its clock runs (one wide card), then the passes on the launch sale, then the
--             two best passes not owned yet (ShopViewRules.FEATURE_ORDER)
--   Passes    every pass but the coin boosts
--   Boosts    2x, 3x and 4x Coins (BOOSTS)
--   Crates    the Robux crate rows (CrateViewRules.shopRows, only while PolicyService allows paid random items). A tap
--             opens the crate window with its chance list, where the buy button is: chances always show first (rule 9)
--   CatPass   one card that opens the CatPass window, the one place to buy the paid track; only with catPass on
-- (thankYouItem, issue 2426) Featured also carries the Thank You card (a gold heart, "Thank You", its price button;
-- a tap opens Roblox's prompt through ThankYouController) after the CatPass, only while Roblox's price is known. It
-- never says "buy again", counts buys or runs a clock, and looks the same after a buy.
--   Codes     the code box; only with the switch codes on (its own build)
-- (looksPacks, issue 2361) Packs, right after Featured and only with that switch on: one card per looks pack
-- (LooksPackRules), its picture showing every item, its name, a line naming what is in it, a gold tag "3 looks" and
-- its price button; a tap asks the server for Roblox's prompt (LooksPackService). Bought: "Yours", at the end. Never on
-- Featured, never on sale, no clock.
-- (shopTrim, issue 3580) Derek 2026-12-19: "remove boosts and crate section of store like tabs of the left they are juts
-- not needed for now". With the switch on, the Boosts and Crates tabs are gone; the coin boosts join the Passes tab
-- (Input.boostsInPasses) and a call for Boosts opens Passes. Crates still sell from the crate window as before.
-- (passTabRests, issue 4804) Between CatPass seasons there is no CatPass tab and no CatPass card: passShown.
-- Pure, so tests/specs/StoreTabRules.spec.luau covers it.
local AllPassesRules = require(script.Parent:WaitForChild("AllPassesRules"))
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local LooksPackRules = require(script.Parent:WaitForChild("LooksPackRules"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local ShopViewRules = require(script.Parent:WaitForChild("ShopViewRules"))

local StoreTabRules = {}

StoreTabRules.FLAG = "storeTabs"
StoreTabRules.CODES_FLAG = "codes"
StoreTabRules.CATPASS_FLAG = "catPass"
StoreTabRules.TRIM_FLAG = "shopTrim"
StoreTabRules.FIRST = "Featured"
StoreTabRules.OWNED_WORD = "Yours"
StoreTabRules.FEATURED_PASSES = 2 -- the best passes on Featured after the pack and the sale

export type Tab = { id: string, icon: string, word: string }

local function tab(id: string, icon: string, word: string): Tab
	return (table.freeze({ id = id, icon = icon, word = word }) :: any) :: Tab
end

-- Every tab in order, with its picture (an Icons name) and the short word under it on a wide screen.
StoreTabRules.TABS = table.freeze({
	tab("Featured", "Star", "Featured"),
	tab("Packs", "ShopPackStylish", "Packs"), -- (looksPacks)
	tab("Passes", "Crown", "Passes"),
	tab("Boosts", "Coins", "Boosts"),
	tab("Crates", "Crate", "Crates"),
	tab("CatPass", "ShopCatPass", "CatPass"), -- issue 2720: was the plain paw
	tab("Codes", "Gift", "Codes"),
}) :: { Tab }

-- The passes on the Boosts tab: what pays more coins on every wash.
StoreTabRules.BOOSTS =
	table.freeze({ DoubleCoins = true, TripleCoins = true, QuadCoins = true }) :: { [string]: boolean }

-- kind: "pass" buys the pass (Roblox's prompt), "crate" opens the crate window on the shop crate, "starter" opens the
-- Starter Pack window, "catpass" opens the CatPass window, "thankyou" asks for the Thank You item's prompt. `wide` is the Featured pack card, a whole row.
export type Entry = {
	kind: string,
	key: string,
	name: string,
	icon: string,
	price: number?,
	was: number?,
	off: string?, -- the sale's percent words (ShopViewRules.Card)
	owned: boolean,
	wide: boolean,
	locked: boolean?, -- coinSideBySide: greyed, needs 2x first (ShopViewRules.NEEDS)
	each: number?, -- (allPasses) Every Pass: its passes one by one, struck on its button (never a sale tag)
	save: string?, -- (allPasses) Every Pass: "Save 346 (36%)", its tag
	filler: boolean?, -- (featuredFull) an owned card that keeps Featured full; its button says FILLER_WORD
	top: boolean?, -- (starterInPasses) a wide card that shares the top row with the wide card before it
}

export type Input = {
	passes: { ShopViewRules.Card }, -- ShopViewRules.cards
	crates: { { key: string, label: string, price: number, crates: number? } }, -- CrateViewRules.shopRows
	starter: { price: number?, name: string }?, -- while the pack's clock runs, else nil
	catPass: boolean, -- the CatPass shows (passShown)
	catPassPrice: number?, -- (shopLook) the season's paid track in Robux, when Roblox's price is known
	thankYouPrice: number?, -- (thankYouItem) the Thank You item's Robux price; nil hides its card
	buyersFirst: boolean?, -- (featuredBuys) Featured holds only what players buy; Thank You moves to Passes
	everyPass: AllPassesRules.Card?, -- (allPasses) Every Pass's card; nil hides it
	fillOwned: boolean?, -- (featuredFull) owned passes fill Featured once nothing else is left to offer
	packs: { { key: string, price: number?, owned: boolean } }?, -- (looksPacks) each pack's price and whether owned
	tidyGrid: boolean?, -- (passGrid) an owned Every Pass joins the owned cards instead of sitting alone on a wide row
	boostsInPasses: boolean?, -- (shopTrim) the Boosts tab is gone, so the Passes tab lists the coin boosts too
	starterInPasses: boolean?, -- (starterInPasses) the Passes tab's top row holds the Starter Pack while it is offered
}

-- The Starter Pack's card, or nil when it is not offered (Input.starter is set only while its clock runs and the
-- player can still buy it: StarterService sets the offer's end only then).
function StoreTabRules.starterEntry(input: Input): Entry?
	local starter = input.starter
	if starter == nil then
		return nil
	end
	return {
		kind = "starter",
		key = "StarterPack",
		name = starter.name,
		icon = "ShopStarterPet",
		price = starter.price,
		was = nil,
		owned = false,
		wide = true,
	}
end

-- Switch starterInPasses (issue 4138, Derek 2026-12-23: "add starter pack into passes top row until its no longer
-- available", and "aswell as featured (how it is now)"): the Passes tab starts with the Starter Pack's card for as
-- long as it is offered, and Featured keeps its own. It shares the top row with Every Pass, two cards side by side
-- (Entry.top; rows and tidyRows); with no Every Pass card it has the row to itself. Bought or ended, Input.starter
-- is nil and the tab is as before. Nothing new is sold: the card is Featured's, with the same button.
StoreTabRules.STARTER_PASSES_FLAG = "starterInPasses"

-- (allPasses, issue 2475) Every Pass: one wide card at the top of the Passes tab, and on Featured right after the
-- Starter Pack while it saves this player Robux (AllPassesRules.card). Its button strikes the real one by one total
-- and its tag says the saving; never "50% off" or a clock. Bought: "Yours", at the end of the Passes tab.
StoreTabRules.EVERY_PASS_ICON = "ShopEveryPass" -- Icons: CleanACat_UI_Shop_EveryPass, a gold crown on a cushion

function StoreTabRules.everyPassEntry(input: Input): Entry?
	local card = input.everyPass
	if card == nil then
		return nil
	end
	return {
		kind = "everypass",
		key = AllPassesRules.KEY,
		name = AllPassesRules.NAME,
		icon = StoreTabRules.EVERY_PASS_ICON,
		price = card.price,
		was = nil,
		owned = card.owned,
		wide = not (card.owned and input.tidyGrid == true),
		each = card.each,
		save = card.save,
	}
end

local function everyPassFeatured(input: Input, out: { Entry })
	local entry = StoreTabRules.everyPassEntry(input)
	if entry and not entry.owned then
		table.insert(out, entry)
	end
end

-- Switch featuredBuys (issue 2473, Derek 2026-12-09: "feature the passes that people will actually buy not like thank
-- you or a plane pass buy image that people can already see when pass is open feature things like the starter pack
-- extra builder 2x money, extra worker"). With it on, Featured is the Starter Pack, the next coin step, then BUY_ORDER;
-- the CatPass card (its own tab) and the Thank You card (end of the Passes tab) leave Featured.
StoreTabRules.BUYS_FLAG = "featuredBuys"
StoreTabRules.BUY_ORDER =
	table.freeze({ "SecondBuilder", "Lou", "SecondPetSlot", "GoldenSponge" }) :: { string }
StoreTabRules.FEATURED_BUYS = 3 -- (featuredBuys) passes on the old Featured after the pack and the sale

StoreTabRules.THANK_YOU = "ThankYou" -- the card's key (ThankYouRules.PRODUCT)
StoreTabRules.THANK_YOU_NAME = "Thank You"
StoreTabRules.THANK_YOU_ICON = "ThankYouHeart" -- a gold heart (Icons stand-in, no upload)

-- (thankYouItem) The Thank You card, or nil without a price.
function StoreTabRules.thankYouEntry(input: Input): Entry?
	local price = input.thankYouPrice
	if price == nil or price <= 0 then
		return nil
	end
	return {
		kind = "thankyou",
		key = StoreTabRules.THANK_YOU,
		name = StoreTabRules.THANK_YOU_NAME,
		icon = StoreTabRules.THANK_YOU_ICON,
		price = price,
		was = nil,
		owned = false, -- it can be bought again; the card never changes after a buy
		wide = false,
	}
end

type IsOn = (flag: string) -> boolean

-- Switch passTabRests (issue 4804): whether the Shop shows the CatPass at `now` (server time). Between seasons its card
-- had no price and opened a window with no levels, so the tab and the card go when a season ends and come back by
-- themselves when the next one starts. With the switch off they stay as long as catPass is on.
StoreTabRules.REST_FLAG = "passTabRests"

function StoreTabRules.passShown(isOn: IsOn, now: number): boolean
	return isOn(StoreTabRules.CATPASS_FLAG)
		and (not isOn(StoreTabRules.REST_FLAG) or CatPassRules.seasonAt(now) ~= nil)
end

-- The tabs shown, in order: CatPass only with catPass on, Codes only with codes on, Boosts and Crates only with
-- shopTrim off. (passTabRests) `catPass` is passShown's answer; false leaves the CatPass tab out.
function StoreTabRules.tabs(isOn: IsOn, catPass: boolean?): { Tab }
	local out: { Tab } = {}
	local trim = isOn(StoreTabRules.TRIM_FLAG)
	local rests = catPass == false and isOn(StoreTabRules.REST_FLAG)
	for _, entry in StoreTabRules.TABS do
		local shown = if entry.id == "Boosts" or entry.id == "Crates"
			then not trim
			elseif entry.id == "CatPass" then isOn(StoreTabRules.CATPASS_FLAG) and not rests
			elseif entry.id == "Codes" then isOn(StoreTabRules.CODES_FLAG)
			elseif entry.id == LooksPackRules.TAB then isOn(LooksPackRules.FLAG)
			else true
		if shown then
			table.insert(out, entry)
		end
	end
	return out
end

-- A tab id from anything: one of the shown tabs, else FIRST. (shopTrim) Boosts gives Passes, where the boosts are.
function StoreTabRules.clean(raw: unknown, isOn: IsOn, catPass: boolean?): string
	if raw == "Boosts" and isOn(StoreTabRules.TRIM_FLAG) then
		return "Passes"
	end
	for _, entry in StoreTabRules.tabs(isOn, catPass) do
		if entry.id == raw then
			return entry.id
		end
	end
	return StoreTabRules.FIRST
end

local function passEntry(card: ShopViewRules.Card): Entry
	return {
		kind = "pass",
		key = card.key,
		name = card.name,
		icon = card.icon,
		price = card.price,
		was = card.was,
		off = card.off,
		owned = card.owned,
		wide = false,
		locked = card.locked,
	}
end

-- What can be bought first, then what is owned, each in the order given.
local function ownedLast(entries: { Entry }): { Entry }
	local out: { Entry } = {}
	for _, owned in { false, true } do
		for _, entry in entries do
			if entry.owned == owned then
				table.insert(out, entry)
			end
		end
	end
	return out
end

-- Switch featuredFull (issue 2680, Derek 2026-12-09: "make the featured part of store start with the same featured
-- items but don't ever let it get empty if something sells fill it another pass in featured until it runs out of items
-- to put then just put owned under the items"). Featured starts with the same picks; a bought pass leaves and the next
-- pass not owned takes its place (the fill loops below already do that); once nothing is left to offer, owned passes
-- fill the free places, in Featured's own order (Every Pass, the coin boosts, BUY_ORDER, then shop order), each a
-- filler whose button says FILLER_WORD. A filler never sells: an owned card has no buy button. Never empty while the
-- passes are known.
StoreTabRules.FULL_FLAG = "featuredFull"
StoreTabRules.FILLER_WORD = "Owned"

local function fillOwned(input: Input, out: { Entry }, most: number)
	local taken: { [string]: boolean } = {}
	for _, entry in out do
		taken[entry.key] = true
	end
	local function add(entry: Entry)
		if #out < most and entry.owned and not taken[entry.key] then
			entry.filler = true
			table.insert(out, entry)
			taken[entry.key] = true
		end
	end
	local every = StoreTabRules.everyPassEntry(input)
	if every then
		every.wide = false
		add(every)
	end
	local order: { string } = {}
	for _, card in input.passes do
		if StoreTabRules.BOOSTS[card.key] then
			table.insert(order, card.key)
		end
	end
	table.move(StoreTabRules.BUY_ORDER, 1, #StoreTabRules.BUY_ORDER, #order + 1, order)
	for _, card in input.passes do
		table.insert(order, card.key)
	end
	for _, key in order do
		for _, card in input.passes do
			if card.key == key and not card.locked then
				add(passEntry(card))
			end
		end
	end
end

local function featured(input: Input): { Entry }
	local out: { Entry } = {}
	local taken: { [string]: boolean } = {}
	local starter = StoreTabRules.starterEntry(input)
	if starter then
		table.insert(out, starter)
	end
	everyPassFeatured(input, out)
	for _, card in input.passes do
		if card.was ~= nil and not card.owned and not card.locked then
			table.insert(out, passEntry(card))
			taken[card.key] = true
		end
	end
	local buyers = input.buyersFirst == true
	local thanks = if buyers then nil else StoreTabRules.thankYouEntry(input)
	if thanks then
		table.insert(out, thanks)
	end
	local most = if buyers then StoreTabRules.FEATURED_BUYS else StoreTabRules.FEATURED_PASSES
	local order: { string } = ShopViewRules.FEATURE_ORDER
	if buyers then
		-- one coin step (the first boost on offer in shop order), then the passes players buy
		order = {}
		for _, card in input.passes do
			if StoreTabRules.BOOSTS[card.key] and not card.owned and not card.locked then
				table.insert(order, card.key)
				break
			end
		end
		table.move(StoreTabRules.BUY_ORDER, 1, #StoreTabRules.BUY_ORDER, #order + 1, order)
	end
	local best = 0
	for _, key in order do
		for _, card in input.passes do
			if
				card.key == key
				and not card.owned
				and not card.locked
				and not taken[key]
				and best < most
			then
				table.insert(out, passEntry(card))
				taken[key] = true
				best += 1
			end
		end
	end
	-- with the best ones owned, the next passes not owned fill the two places
	for _, card in input.passes do
		if not card.owned and not card.locked and not taken[card.key] and best < most then
			table.insert(out, passEntry(card))
			taken[card.key] = true
			best += 1
		end
	end
	if input.fillOwned == true then
		fillOwned(input, out, StoreTabRules.FEATURED_MOST)
	end
	return out
end

-- (looksPacks) The Packs tab's cards: each pack with a known price, or owned, in LooksPackRules order; owned last.
function StoreTabRules.packEntries(input: Input): { Entry }
	local out: { Entry } = {}
	local rows: { { key: string, price: number?, owned: boolean } } = input.packs or {}
	for _, row in rows do
		local pack = LooksPackRules.packOf(row.key)
		local owned: boolean = row.owned == true
		local price: number? = if owned then nil else row.price
		if pack and (owned or (price ~= nil and price > 0)) then
			local entry: Entry = {
				kind = "pack",
				key = pack.key,
				name = pack.name,
				icon = pack.icon,
				price = price,
				was = nil,
				owned = owned,
				wide = false,
			}
			table.insert(out, entry)
		end
	end
	return ownedLast(out)
end

-- The cards of tab `id`.
function StoreTabRules.entries(id: string, input: Input): { Entry }
	if id == "Featured" then
		return featured(input)
	elseif id == LooksPackRules.TAB then
		return StoreTabRules.packEntries(input)
	elseif id == "Passes" or id == "Boosts" then
		local boosts = id == "Boosts"
		local out: { Entry } = {}
		local every = if boosts then nil else StoreTabRules.everyPassEntry(input)
		local pack = if boosts or input.starterInPasses ~= true
			then nil
			else StoreTabRules.starterEntry(input)
		if pack then
			-- (starterInPasses) first in the top row; Every Pass, while it is a wide card, sits beside it
			pack.top = true
			table.insert(out, pack)
			if every and every.wide then
				every.top = true
			end
		end
		if every then
			table.insert(out, every)
		end
		for _, card in input.passes do
			if
				input.boostsInPasses == true and not boosts
				or (StoreTabRules.BOOSTS[card.key] == true) == boosts
			then
				table.insert(out, passEntry(card))
			end
		end
		local sorted = ownedLast(out)
		local thanks = if not boosts and input.buyersFirst == true
			then StoreTabRules.thankYouEntry(input)
			else nil
		if thanks then
			table.insert(sorted, thanks)
		end
		return sorted
	elseif id == "Crates" then
		local out: { Entry } = {}
		for _, row in input.crates do
			table.insert(out, {
				kind = "crate",
				key = row.key,
				name = row.label,
				icon = "Crate",
				price = row.price,
				was = nil,
				owned = false,
				wide = false,
			})
		end
		return out
	elseif id == "CatPass" then
		if not input.catPass then
			return {}
		end
		return {
			{
				kind = "catpass",
				key = "CatPass",
				name = "CatPass",
				icon = "ShopCatPass",
				price = input.catPassPrice, -- issue 2738: the buy button says what it costs, as on Featured
				was = nil,
				owned = false,
				wide = false,
			},
		}
	end
	return {}
end

-- Cards a row: two on a phone, three on a wider screen (`short` is Kit.screenScale's short screen).
function StoreTabRules.perRow(short: boolean): number
	return if short then 2 else 3
end

-- (starterInPasses) Whether the wide entry at `index` joins the row of the wide entry right before it: both carry
-- `top`, and that row holds one card so far (the top row is two cards at most, on a phone too).
local function sharesTop(entries: { Entry }, index: number): boolean
	local entry, before = entries[index], entries[index - 1]
	if before == nil or not (entry.wide and entry.top and before.wide and before.top) then
		return false
	end
	local earlier = entries[index - 2]
	return not (earlier ~= nil and earlier.wide and earlier.top)
end

-- The entries split into rows: a wide entry alone on its row (two that share the top row, Entry.top, side by side),
-- the rest `perRow` a row.
function StoreTabRules.rows(entries: { Entry }, perRow: number): { { Entry } }
	local out: { { Entry } } = {}
	local row: { Entry } = {}
	for index, entry in entries do
		if entry.wide then
			if #row > 0 then
				table.insert(out, row)
				row = {}
			end
			if sharesTop(entries, index) then
				table.insert(out[#out], entry)
			else
				table.insert(out, { entry })
			end
		else
			table.insert(row, entry)
			if #row >= perRow then
				table.insert(out, row)
				row = {}
			end
		end
	end
	if #row > 0 then
		table.insert(out, row)
	end
	return out
end

-- Switch passGrid (issue 3387, Derek 2026-12-16: "passes organization is a little odd"): the cards that are not wide
-- are split into rows of equal size, so no row is short and no card sits alone: 5 cards on three a row are 3 and 2,
-- not 3 and a half empty row. `fills` tells the window to widen each row's cards to the whole row. A wide card still
-- takes its own row.
StoreTabRules.GRID_FLAG = "passGrid"

function StoreTabRules.tidyRows(entries: { Entry }, perRow: number): { { Entry } }
	local out: { { Entry } } = {}
	local run: { Entry } = {}
	local function flush()
		if #run == 0 then
			return
		end
		local count = #run
		local rowCount = math.ceil(count / perRow)
		local index = 1
		for rowNo = 1, rowCount do
			-- spread the remainder over the first rows: 5 on 3 a row is 3 then 2, 7 is 3, 2, 2
			local size = count // rowCount + (if rowNo <= count % rowCount then 1 else 0)
			local row: { Entry } = {}
			for _ = 1, size do
				table.insert(row, run[index])
				index += 1
			end
			table.insert(out, row)
		end
		run = {}
	end
	for index, entry in entries do
		if entry.wide then
			flush()
			if sharesTop(entries, index) then
				table.insert(out[#out], entry)
			else
				table.insert(out, { entry })
			end
		else
			table.insert(run, entry)
		end
	end
	flush()
	return out
end

-- Switch shopLook (issues 2335 and 2314, Derek 2026-12-08: "honestly make our store closer to the Catch a Cat Cafe
-- design" and "right now, the shop, you have to scroll to see all the tabs"): the same tabs and cards, drawn the Cat
-- Cafe way (UI/ShopLook). Every tab shows down the left with no scrolling (rail), Featured is one big card across the
-- top and the three next under it (featuredLook), each card carries a gold tag with a real number (tagOf), and the
-- pictures move gently (UI/ShopMotion). Client only; off by default.
StoreTabRules.LOOK_FLAG = "shopLook"
StoreTabRules.FEATURED_MOST = 4 -- the big card and three under it: Featured fits every screen with no scrolling

-- What a pass adds, as a real number on a gold tag (monetization deep dive, pick 6: "value tags state real numbers,
-- never best deal"). `isOn` swaps the Golden Sponge's number with spongeBig.
local TAGS: { [string]: string } = {
	DoubleCoins = "+100% coins",
	TripleCoins = "+200% coins",
	QuadCoins = "+300% coins",
	GoldenSponge = "+20% coins",
	SecondBuilder = "2 builds",
	Lou = "+1 helper",
	SecondPetSlot = "+1 pet",
	StarterPack = "3 items",
	CatPass = "30 levels",
	StylishPack = "3 looks", -- (looksPacks)
	RoyalPack = "3 looks",
	AdventurePack = "3 looks", -- (accessoryPacks)
	DreamyPack = "3 looks",
}
StoreTabRules.TAGS = table.freeze(TAGS)

-- (shopTrue, issue 4366) the Shop's cards ask `isOn` for the tag, so it matches the card's line
StoreTabRules.TRUE_FLAG = "shopTrue"

function StoreTabRules.tagOf(key: string, isOn: IsOn?): string?
	local tag = TAGS[key]
	if tag and key == "GoldenSponge" then
		return Passes.spongeText(tag, isOn) -- spongeBig: "+200% coins"
	end
	return tag
end

-- (shopLook) Featured, the Cat Cafe order (monetization deep dive, pick 6): the Starter Pack while its clock runs,
-- then the next coin step (2x, 3x once 2x is owned, 4x once 3x is owned), then the CatPass, then (thankYouItem) the
-- Thank You card while it has a price, then the best passes not owned (ShopViewRules.FEATURE_ORDER, then shop order), FEATURED_MOST in all. The first is the big card. Owned
-- and greyed passes never show here. (featuredBuys) No CatPass or Thank You card; BUY_ORDER after the coin step.
function StoreTabRules.featuredLook(input: Input): { Entry }
	local out: { Entry } = {}
	local taken: { [string]: boolean } = {}
	local function full(): boolean
		return #out >= StoreTabRules.FEATURED_MOST
	end
	local function offer(card: ShopViewRules.Card)
		if not full() and not card.owned and not card.locked and not taken[card.key] then
			table.insert(out, passEntry(card))
			taken[card.key] = true
		end
	end
	local starter = StoreTabRules.starterEntry(input)
	if starter then
		table.insert(out, starter)
	end
	everyPassFeatured(input, out)
	-- the next coin step: the first of the boosts in shop order not owned
	for _, card in input.passes do
		if StoreTabRules.BOOSTS[card.key] and not card.owned and not card.locked then
			offer(card)
			break
		end
	end
	local buyers = input.buyersFirst == true
	if input.catPass and not buyers and not full() then
		table.insert(out, {
			kind = "catpass",
			key = "CatPass",
			name = "CatPass",
			icon = "ShopCatPass",
			price = input.catPassPrice,
			was = nil,
			owned = false,
			wide = false,
		})
	end
	local thanks = if buyers then nil else StoreTabRules.thankYouEntry(input)
	if thanks and not full() then
		table.insert(out, thanks)
	end
	local order: { string } = if buyers
		then StoreTabRules.BUY_ORDER
		else ShopViewRules.FEATURE_ORDER
	for _, key in order do
		for _, card in input.passes do
			if card.key == key and not StoreTabRules.BOOSTS[key] then
				offer(card)
			end
		end
	end
	for _, card in input.passes do
		if not StoreTabRules.BOOSTS[card.key] then
			offer(card)
		end
	end
	if input.fillOwned == true then
		fillOwned(input, out, StoreTabRules.FEATURED_MOST)
	end
	return out
end

-- (shopLook) The tab rail: `count` tabs in `room` design px of height, each ideally `want` tall, never under `least`
-- (the 44 px tap), `gap` between. One column while they fit, at `want` or shrunk toward `least`; else two columns of
-- round pictures. Returns the columns and each tab's height.
function StoreTabRules.rail(
	count: number,
	room: number,
	want: number,
	least: number,
	gap: number
): (number, number)
	if count <= 0 then
		return 1, want
	end
	local function fits(columns: number, size: number): boolean
		local rows = math.ceil(count / columns)
		return rows * size + (rows - 1) * gap <= room
	end
	if fits(1, want) then
		return 1, want
	end
	local shrunk = math.floor((room - (count - 1) * gap) / count)
	if shrunk >= least then
		return 1, math.min(shrunk, want)
	end
	local rows = math.ceil(count / 2)
	local size = math.floor((room - (rows - 1) * gap) / rows)
	return 2, math.max(least, math.min(size, want))
end

-- Switch shopOneBar (issue 4493, Derek 2026-12-25: "the shop should have the proper one bar down the left side on mobile
-- not 2 rows"): the phone's round tabs are always one column. `count` tabs in `room` design px of height, each `want`
-- tall at most and never under `least` (the 44 px tap), `gap` between at most. The tabs shrink toward `least` first,
-- then the gap closes (UI/ShopLook draws each circle inside its tap, so they never touch). Where even that is too
-- tall the bar scrolls, and the gap is set so half a tab shows at its foot: a child sees there is more.
-- Returns each tab's height, the gap and whether the bar scrolls.
StoreTabRules.ONE_BAR_FLAG = "shopOneBar"

function StoreTabRules.oneBar(
	count: number,
	room: number,
	want: number,
	least: number,
	gap: number
): (number, number, boolean)
	if count <= 1 then
		return want, gap, false
	end
	local size = math.min(want, math.floor((room - (count - 1) * gap) / count))
	if size >= least then
		return size, gap, false
	end
	local left = room - count * least
	if left >= 0 then
		return least, math.floor(left / (count - 1)), false
	end
	local whole = math.max(1, math.floor(room / least - 0.5)) -- tabs that show in full over the half one
	return least, math.max(0, math.floor((room - (whole + 0.5) * least) / whole)), true
end

-- (shopOneBar) How far down a bar that scrolls starts, so tab `index` (the open or glowing one) stands mid-bar.
function StoreTabRules.oneBarScroll(
	index: number,
	count: number,
	room: number,
	size: number,
	gap: number
): number
	local most = math.max(0, count * size + (count - 1) * gap - room)
	local middle = (index - 1) * (size + gap) + size / 2
	return math.clamp(math.floor(middle - room / 2), 0, most)
end

return table.freeze(StoreTabRules)
