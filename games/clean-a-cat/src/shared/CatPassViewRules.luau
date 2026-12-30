--!strict
-- CatPassViewRules: what the CatPass window (UI/CatPassWindow, issue 1883) shows, from CatPassRules and the State the
-- server sends. One column per level: the free reward on top and the paid one under it, each a big picture with a
-- few words. A reward that waits has a green Claim, a claimed one a tick, and a paid one not bought a small lock.
-- For young players: the days left are a plain number beside a calendar picture (no clock, no "hurry" words), and
-- the paid track is shown once, quietly, under the free one. Pure, so tests/specs/CatPassViewRules.spec.luau covers it.
local BellViewRules = require(script.Parent:WaitForChild("BellViewRules"))
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local ClaimAllRules = require(script.Parent:WaitForChild("ClaimAllRules"))
local CosmeticsViewRules = require(script.Parent:WaitForChild("CosmeticsViewRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local PassWearRules = require(script.Parent:WaitForChild("PassWearRules"))

local CatPassViewRules = {}

CatPassViewRules.WINDOW = "CatPass"
CatPassViewRules.TITLE = "CatPass"
CatPassViewRules.FREE_LABEL = "Free"
CatPassViewRules.PAID_LABEL = "Plus"
CatPassViewRules.CLAIM = "Claim"
CatPassViewRules.CLAIM_ALL = "Claim all"

-- A cell's state.
CatPassViewRules.WAITS = "waits" -- reached and not claimed: the green Claim
CatPassViewRules.GOT = "got" -- claimed: a tick
CatPassViewRules.AHEAD = "ahead" -- not reached yet: drawn quietly
CatPassViewRules.SHUT = "shut" -- the paid track is not bought: a small lock

export type Cell = {
	icon: string, -- a UI Icons key
	words: string, -- a few words under the picture
	state: string,
	crate: string?, -- the crate kind when the reward is a crate, for its chance list
	says: string, -- the whole reward in words, for the tile's hint
	wearKind: string?, -- (switch passWear) a PassWearRules kind when the reward is one the player can put on
	wearItem: string?, -- and its id (PassWearRules.ITEMS)
	pet: string?, -- (catPassInfo, issue 2315) the season pet a level 30 reward gives: its tile shows the pet's face
}

export type Column = {
	level: number,
	reached: boolean,
	free: Cell,
	paid: Cell,
}

type IsOn = (flag: string) -> boolean

local SUPPLY_WORDS = table.freeze({
	BubbleShampoo = "Shampoo",
	SpeedySoap = "Soap",
	SilkRibbon = "Ribbon",
	CatnipBomb = "Bombs",
}) :: { [string]: string }

local CREDIT_WORDS = table.freeze({ "2 min", "1 h", "4 h", "12 h", "any" }) :: { string }

-- The crate's name as the game says it now (the "good" crate's name follows oddsLook).
local function crateName(kind: string, isOn: IsOn?): string
	if kind == "good" then
		return CrateRules.goodName(isOn)
	end
	return "Crate"
end

-- (switch passShortWords, issue 3004) a few Finish credits say "2x 1 h": the picture says Finish
CatPassViewRules.SHORT_WORDS_FLAG = "passShortWords"

-- A few words for a tile: "200", "5 Shampoo", "Crate", "Finish 1 h", "15 min", "Bow tie".
function CatPassViewRules.words(reward: CatPassRules.Reward, isOn: IsOn?): string
	local kind = reward.kind
	local count = reward.count or 1
	if kind == "coins" then
		return tostring(reward.coins or 0)
	elseif kind == "bells" then
		-- (passChristmas, issue 2207) the number beside the gold bell picture, as coins are
		return tostring(count)
	elseif kind == "roll" then
		-- (issue 2243) "x2" beside the snow globe picture
		return `x{count}`
	elseif kind == "cosmetic" then
		-- (bellsGone, issue 4744) the picture says which crate
		return if count == 1 then "Crate" else `{count} crates`
	elseif kind == "supply" then
		return `{count} {SUPPLY_WORDS[reward.item or ""] or "supplies"}`
	elseif kind == "crate" then
		return crateName(reward.crate or "", isOn)
	elseif kind == "credit" then
		local time = CREDIT_WORDS[reward.tier or 0] or ""
		if count > 1 and isOn and isOn(CatPassViewRules.SHORT_WORDS_FLAG) then
			-- (passShortWords, issue 3004) "2x Finish 1 h" ran to two lines on a phone's tile and lost its time; the
			-- tile's finish picture already says what it is
			return `{count}x {time}`
		end
		return if count > 1 then `{count}x Finish {time}` else `Finish {time}`
	elseif kind == "boost" then
		-- (noSkipRewards, issue 4736) "15 min" under the coin with the big x2
		return `{(reward.seconds or 0) // 60} min`
	elseif kind == "pet" then
		return if (reward.star or 1) > 1
			then `{reward.item} {reward.star} stars`
			else reward.item or ""
	end
	return reward.text
end

-- The whole reward in words, for the hint a tile says: "200 coins", "Crate", "Pompom, 2 stars and Gold frame".
function CatPassViewRules.says(reward: CatPassRules.Reward, isOn: IsOn?): string
	local text = if reward.kind == "crate" then crateName(reward.crate or "", isOn) else reward.text
	if reward.also then
		text ..= ` and {CatPassViewRules.says(reward.also, isOn)}`
	end
	return text
end

local function cell(reward: CatPassRules.Reward, state: string, isOn: IsOn?): Cell
	local item = reward.item
	local wearable = item ~= nil and PassWearRules.known(reward.kind, item)
	return {
		-- (cratePics, issue 1937) a crate reward shows its crate type's own picture
		icon = if reward.kind == "crate" then CrateRules.icon(reward.crate, isOn) else reward.icon,
		words = CatPassViewRules.words(reward, isOn),
		state = state,
		crate = if reward.kind == "crate" then reward.crate else nil,
		says = CatPassViewRules.says(reward, isOn),
		wearKind = if wearable then reward.kind else nil,
		wearItem = if wearable then item else nil,
		pet = if reward.kind == "pet" then item else nil,
	}
end

-- (switch passWear, PassWearRules) A claimed outfit or theme is a button on its own tile: no new row, so the window
-- stays the size it is on a small phone. WORN is the one that is on (a tap takes it off), OWNED one the player has
-- and is not on (a tap puts it on); nil for every other tile, and for all of them while `wear` is nil (the switch
-- off). Only what the server's State lists as owned is ever a button.
CatPassViewRules.WORN = "worn"
CatPassViewRules.OWNED = "owned"
CatPassViewRules.ON_WORDS = "On"
CatPassViewRules.PUT_WORDS = table.freeze({
	outfit = "Wear",
	face = "Wear",
	back = "Wear",
	theme = "Use",
}) :: { [string]: string }

function CatPassViewRules.wearOf(tile: Cell, wear: PassWearRules.State?): string?
	local kind, item = tile.wearKind, tile.wearItem
	if wear == nil or kind == nil or item == nil or tile.state ~= CatPassViewRules.GOT then
		return nil
	end
	if table.find(wear.owned[kind] or {}, item) == nil then
		return nil
	end
	-- (wearSlots, issue 3768) on in any of the kind's slots
	return if PassWearRules.isOn(wear, kind, item)
		then CatPassViewRules.WORN
		else CatPassViewRules.OWNED
end

-- (switch passNoWear, issue 5342) Whether the CatPass window has the On, Wear and Use buttons and the outfits page.
-- With the switch on they are gone, while the Looks window is there to put every look on and off.
CatPassViewRules.NO_WEAR_FLAG = "passNoWear"
function CatPassViewRules.wearsHere(isOn: IsOn): boolean
	return not (isOn(CatPassViewRules.NO_WEAR_FLAG) and isOn(CosmeticsViewRules.FLAG))
end

-- The pill's words on such a tile, and what a tap asks for: the item, or NONE to take the worn one off.
function CatPassViewRules.wearWords(tile: Cell, how: string): string
	if how == CatPassViewRules.WORN then
		return CatPassViewRules.ON_WORDS
	end
	return CatPassViewRules.PUT_WORDS[tile.wearKind or ""] or "Wear"
end

function CatPassViewRules.wearAsk(tile: Cell, how: string): string
	-- (wearSlots) a take-off names its slot: NONE for the kind's own
	return if how == CatPassViewRules.WORN
		then (if tile.wearKind and tile.wearItem
			then PassWearRules.offAsk(tile.wearKind, tile.wearItem)
			else PassWearRules.NONE)
		else tile.wearItem or PassWearRules.NONE
end

-- What the tile says for a screen reader and the gate: "Take off Bow tie", "Put on Bow tie".
function CatPassViewRules.wearSays(tile: Cell, how: string): string
	return if how == CatPassViewRules.WORN then `Take off {tile.says}` else `Put on {tile.says}`
end

-- (switch passWear, issue 1983; Derek, 2026-12-07: "a menu area to equip them in") The window's second page: every
-- outfit (then each accessory) on the top row and every theme under it, in PassWearRules.ITEMS' order. One the player owns is the same
-- button as on the track (On, Wear or Use); one not owned yet is drawn with the small lock. The page swaps with the
-- track inside the same window, so the window is no bigger on a small phone.
CatPassViewRules.WEAR_TOP = "Pets" -- the rows' labels, where the track says Free and Plus
CatPassViewRules.WEAR_BOTTOM = "Spa"
CatPassViewRules.WEAR_OPEN = "Outfits and themes" -- what the page's button says to a screen reader
CatPassViewRules.WEAR_BACK = "Back to the rewards"
local WEAR_ICONS =
	table.freeze({ outfit = "Pets", face = "Pets", back = "Pets", theme = "Build" }) :: {
		[string]: string,
	}
local KEPT_ICON = "Star"

export type WearColumn = {
	top: Cell?, -- an outfit or an accessory
	bottom: Cell?, -- a theme
}

-- The picture a reward of this item has on a track, so the page and the track show the same one.
-- (christmasEvent, issue 2149) a Winter Bells item has the Christmas Shop's picture.
-- (adventStar, issue 2225) a kept look has its own picture (CosmeticsViewRules.KEPT_ICON: the star).
-- (switch wearPictures, issue 3778) Derek on dev, 2026-12-21: "lots of decor images missing". The season lookup below
-- reads the tracks as they are now, and while the Christmas Pass runs its Bow tie, Mint walls and the paid outfits and
-- walls are swapped for Winter Bells items, so none was found and every tile drew the page's row picture (the cat
-- head, the hammer). An owned pack or coin look is never on a track either. With the switch on the page uses the
-- Looks window's own picture for each item (CosmeticsViewRules.icon), which never depends on the tracks.
CatPassViewRules.WEAR_PICTURES_FLAG = "wearPictures"

local function iconOf(kind: string, item: string, isOn: IsOn): string
	if isOn(CatPassViewRules.WEAR_PICTURES_FLAG) then
		return CosmeticsViewRules.icon(kind, item)
	end
	if PassWearRules.isChristmas(kind, item) then
		return BellViewRules.icon(item)
	end
	if PassWearRules.isKept(kind, item) then
		return KEPT_ICON
	end
	for _, season in CatPassRules.SEASONS do
		for _, track in { CatPassRules.FREE, CatPassRules.PAID } do
			for _, reward in CatPassRules.rewards(season, track) do
				if reward.kind == kind and reward.item == item then
					return reward.icon
				end
			end
		end
	end
	return WEAR_ICONS[kind] or "Pets"
end

local function wearCell(kind: string, item: string?, wear: PassWearRules.State, isOn: IsOn): Cell?
	if item == nil then
		return nil
	end
	local name = PassWearRules.NAMES[item] or item
	return {
		icon = iconOf(kind, item, isOn),
		words = name,
		state = if table.find(wear.owned[kind] or {}, item)
			then CatPassViewRules.GOT
			else CatPassViewRules.SHUT,
		says = name,
		wearKind = kind,
		wearItem = item,
	}
end

-- The items of `kind` the page shows: every CatPass one of the season running, and one of another season only once
-- owned (issue 4769: `now` says which season runs, nil for now); and (christmasEvent, issue 2149) a Winter Bells one only once
-- owned, so the page never shows a shut Christmas tile; (adventStar) the same for a kept look, (wallLooks) and a built one.
-- (passPageOwn, issue 3762; Derek 2026-12-21: "why can i toggle hammer on in battlepass decor section") a built, pack
-- or pattern look is not on the page even once owned: it had no CatPass picture (the stand-in hammer) and it is worn
-- from the Looks window, where it has its own.
CatPassViewRules.PAGE_OWN_FLAG = "passPageOwn"
local function shown(
	kind: string,
	wear: PassWearRules.State,
	passOnly: boolean,
	now: number?
): { string }
	local out: { string } = {}
	local owned = wear.owned[kind] or {}
	for _, item in PassWearRules.ITEMS[kind] do
		local other = PassWearRules.isBuilt(kind, item) -- (wallLooks) a build's look, not a CatPass one
			or PassWearRules.isPack(kind, item) -- (looksPacks) a pack's look, not a CatPass one
			or PassWearRules.isPattern(kind, item) -- (patternLooks) a coin look, not a CatPass one
		if PassWearRules.isRoof(kind, item) then
			continue -- (roofSplit, issue 3924) a look's roof: worn from Spa decor only
		end
		if passOnly and other then
			continue
		end
		local hidden = PassWearRules.isChristmas(kind, item)
			or PassWearRules.isKept(kind, item)
			or other
			or not CatPassRules.listed(item, now)
		if not hidden or table.find(owned, item) then
			table.insert(out, item)
		end
	end
	return out
end

-- `isOn` reads a switch (LiveFlags.isOn when nil), for tests.
function CatPassViewRules.wardrobe(
	wear: PassWearRules.State,
	isOn: IsOn?,
	now: number?
): { WearColumn }
	local read: IsOn = isOn or LiveFlags.isOn
	local passOnly = read(CatPassViewRules.PAGE_OWN_FLAG)
	local dress: { Cell } = {}
	for _, kind in PassWearRules.PET_KINDS do
		-- (petAccessories, issue 2995) the accessories only while pets show them
		if kind == PassWearRules.OUTFIT or read(PassWearRules.ACCESSORY_FLAG) then
			for _, item in shown(kind, wear, passOnly, now) do
				local made = wearCell(kind, item, wear, read)
				if made then
					table.insert(dress, made)
				end
			end
		end
	end
	local themes = shown(PassWearRules.THEME, wear, passOnly, now)
	local out: { WearColumn } = {}
	for index = 1, math.max(#dress, #themes) do
		table.insert(out, {
			top = dress[index],
			bottom = wearCell(PassWearRules.THEME, themes[index], wear, read),
		})
	end
	return out
end

-- The 30 columns of `state`'s season; an empty list for a season this client does not know.
function CatPassViewRules.columns(state: CatPassRules.State, isOn: IsOn?): { Column }
	local season = CatPassRules.season(state.season)
	local out: { Column } = {}
	if season == nil then
		return out
	end
	local free = CatPassRules.rewards(season, CatPassRules.FREE)
	local paid = CatPassRules.rewards(season, CatPassRules.PAID)
	for level = 1, CatPassRules.LEVELS do
		local key = tostring(level)
		local reached = level <= state.level
		local freeState = if state.free[key]
			then CatPassViewRules.GOT
			elseif reached then CatPassViewRules.WAITS
			else CatPassViewRules.AHEAD
		local paidState = if state.paid[key]
			then CatPassViewRules.GOT
			elseif not state.owned then CatPassViewRules.SHUT
			elseif reached then CatPassViewRules.WAITS
			else CatPassViewRules.AHEAD
		table.insert(out, {
			level = level,
			reached = reached,
			free = cell(free[level], freeState, isOn),
			paid = cell(paid[level], paidState, isOn),
		})
	end
	return out
end

-- How many rewards wait for a Claim.
function CatPassViewRules.waiting(columns: { Column }): number
	local count = 0
	for _, column in columns do
		if column.free.state == CatPassViewRules.WAITS then
			count += 1
		end
		if column.paid.state == CatPassViewRules.WAITS then
			count += 1
		end
	end
	return count
end

-- Every claim "Claim all" sends, lowest level first, free before paid.
function CatPassViewRules.claims(columns: { Column }): { { track: string, level: number } }
	local out = {}
	for _, column in columns do
		if column.free.state == CatPassViewRules.WAITS then
			table.insert(out, { track = CatPassRules.FREE, level = column.level })
		end
		if column.paid.state == CatPassViewRules.WAITS then
			table.insert(out, { track = CatPassRules.PAID, level = column.level })
		end
	end
	return out
end

-- "Claim all" shows when enough rewards wait (ClaimAllRules.least: two, or one with claimAllOne on).
function CatPassViewRules.claimAll(columns: { Column }, isOn: (flag: string) -> boolean): boolean
	return CatPassViewRules.waiting(columns) >= ClaimAllRules.least(isOn)
end

-- The bar's words: "Level 7", and the digits beside the paw, "40 / 100".
function CatPassViewRules.levelText(state: CatPassRules.State): string
	return `Level {state.level}`
end

function CatPassViewRules.pointsText(state: CatPassRules.State): string
	return `{state.inLevel} / {CatPassRules.LEVEL_POINTS}`
end

-- The bar's fill, 0 to 1.
function CatPassViewRules.fill(state: CatPassRules.State): number
	return math.clamp(state.inLevel / CatPassRules.LEVEL_POINTS, 0, 1)
end

-- The days left as a plain number beside the calendar: "23 days", "1 day". Never a clock.
function CatPassViewRules.daysText(state: CatPassRules.State): string
	local days = math.max(0, math.floor(state.daysLeft))
	return if days == 1 then "1 day" else `{days} days`
end

-- (christmasEvent, issue 2177; Derek's style reference ref-13-pass.png) The Christmas look: a winter scene on top with
-- the level badge and the next big reward, the level numbers on one line between the free row and the paid row, and
-- Claim all with how many rewards wait. Only the look changes: the rewards, the prices and the claims stay the same,
-- and the plain look comes back when the event ends. It shows only while the event runs: the switch on and the
-- Workspace's ChristmasOn true (BellService sets it inside the event's dates).
CatPassViewRules.EVENT_FLAG = ChristmasRules.FLAG
CatPassViewRules.EVENT_ATTRIBUTE = ChristmasRules.ON_ATTRIBUTE
CatPassViewRules.EVENT_TITLE = "Christmas Pass" -- Derek 2026-12-08: the game launches with the event on and the pass may be rethemed
CatPassViewRules.NEXT_BIG = "Next big reward"
CatPassViewRules.BIG_KINDS = table.freeze({
	crate = true,
	cosmetic = true,
	outfit = true,
	face = true,
	back = true,
	theme = true,
	pet = true,
	frame = true,
}) :: { [string]: boolean }

function CatPassViewRules.festive(on: boolean, running: unknown): boolean
	return on and running == true
end

export type Big = {
	level: number,
	paid: boolean, -- on the paid row (the window draws the crown beside it)
	cell: Cell,
}

-- The first big reward (a crate, an outfit, a theme, a pet or a frame) on a level not reached yet, the free row's
-- before the paid row's; nil past the last one or for a season this client does not know.
function CatPassViewRules.nextBig(state: CatPassRules.State, isOn: IsOn?): Big?
	local season = CatPassRules.season(state.season)
	if season == nil then
		return nil
	end
	local free = CatPassRules.rewards(season, CatPassRules.FREE)
	local paid = CatPassRules.rewards(season, CatPassRules.PAID)
	for level = math.max(state.level + 1, 1), CatPassRules.LEVELS do
		if CatPassViewRules.BIG_KINDS[free[level].kind] then
			return {
				level = level,
				paid = false,
				cell = cell(free[level], CatPassViewRules.AHEAD, isOn),
			}
		end
		if CatPassViewRules.BIG_KINDS[paid[level].kind] then
			local shut = if state.owned then CatPassViewRules.AHEAD else CatPassViewRules.SHUT
			return { level = level, paid = true, cell = cell(paid[level], shut, isOn) }
		end
	end
	return nil
end

-- The bar's words in the Christmas look: "40 / 100 to Level 5"; the plain digits on the last level.
function CatPassViewRules.toNext(state: CatPassRules.State): string
	if state.level >= CatPassRules.LEVELS then
		return CatPassViewRules.pointsText(state)
	end
	return `{CatPassViewRules.pointsText(state)} to Level {state.level + 1}`
end

-- The number on Claim all's red dot: how many rewards wait, "9+" past nine so it stays a small dot.
function CatPassViewRules.countText(waiting: number): string
	return if waiting > 9 then "9+" else tostring(math.max(waiting, 0))
end

-- Whether the buy button shows: the paid track sells and is not bought.
function CatPassViewRules.canBuy(state: CatPassRules.State): boolean
	return state.paidOn and not state.owned
end

-- The level the track scrolls to when the window opens: the first one with a reward waiting, else the one being
-- filled.
function CatPassViewRules.focus(state: CatPassRules.State, columns: { Column }): number
	for _, column in columns do
		if
			column.free.state == CatPassViewRules.WAITS
			or column.paid.state == CatPassViewRules.WAITS
		then
			return column.level
		end
	end
	return math.clamp(state.level + 1, 1, CatPassRules.LEVELS)
end

return CatPassViewRules
