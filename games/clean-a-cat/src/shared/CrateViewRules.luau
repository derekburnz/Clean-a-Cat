--!strict
-- CrateViewRules: what the crate window (UI/CrateWindow, switch crateWindow, issue 526) shows, from CrateRules. Every
-- pet in the crate with its chance and its boost, read from CrateRules.odds, the very list the server rolls from, so a
-- shown chance is always the real one. Pure, so tests/specs/CrateViewRules.spec.luau covers it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local PerkRules = require(script.Parent:WaitForChild("PerkRules"))
local TrueWordsRules = require(script.Parent:WaitForChild("TrueWordsRules"))

local CrateViewRules = {}

CrateViewRules.FLAG = "crateWindow"
-- With the switch petLines (issue 927, the owner on 2026-11-26: "have a little description under the pets what they
-- give/do"), a pet's boost says what it boosts: the player's tips beside the player, a helper's pay beside a helper.
CrateViewRules.LINES_FLAG = "petLines"
-- (switch petBreakdown, issue 1249) Derek, 2026-11-29: "pet menu just shows stats not what that actually does should
-- be like +10% tip money like break it down". Each tile says both things a pet does in words ("+40% tip money" with
-- you, "+30% helper coins" with a helper, the helper cap applied), the slot rows say "Clover gives +5% tip money",
-- and a line along the top adds up what the pets give now.
CrateViewRules.BREAKDOWN_FLAG = "petBreakdown"
-- (issue 1461) The Pets and Helpers windows' words that were cut or too pale with dev's switches on: tile lines in
-- fewer words where the long ones do not fit, the line over the slots in ink, the gain lines in a deeper green and a
-- deeper green "+" badge. Off by default.
CrateViewRules.READ_FLAG = "petsRead"
-- (crateMenu, issue 1518; Derek 2026-12-03: "crates showing up in shop are kinda buggy / take up too much space maybe
-- just use exclamation marks and menu") a held crate is not placed in the spa: a red "!" on the Pets button, and the
-- Pets window's crates row opens the crate window. Client only; off by default.
CrateViewRules.MENU_FLAG = "crateMenu"
-- (petOddsRead, issue 1500) The crate's chance list: pictures inside their circle, a pet not owned yet as a dark shape,
-- and a boost line that always says what it gives. Client only; off by default.
CrateViewRules.ODDS_READ_FLAG = "petOddsRead"
-- (crateRowFit, issue 1599) The crate's chance list on a small phone: where a rarity pill and the boost cannot share
-- the line under the name, every row shows its rarity as a round gem in the rarity's colour, and "N more" is left
-- off a boost line it does not fit. Client only; off by default.
CrateViewRules.ROW_FIT_FLAG = "crateRowFit"
CrateViewRules.ODDS_PIC_FIT = 0.78 -- share of the round tile the picture takes, so ears and hair stay inside it
CrateViewRules.SHAPE_INK = Color3.fromRGB(24, 18, 34) -- the not-owned shape: a near black, a touch of the ink purple

-- Whether a boost is more than a helper's pets may add to their pay (CrateRules.PET_CAP).
function CrateViewRules.overCap(share: number): boolean
	return share > CrateRules.petCap() + 1e-9
end

-- A share as shown: 0.05 is "+5%".
local function plus(share: number): string
	return `+{math.floor(share * 100 + 0.5)}%`
end

-- What a pet's boost (a share, 0.05 is +5%) does, for its tile and its crate row: "+5% tips or pay" with petLines,
-- else "+5% boost". A helper's pets together raise their pay by at most CrateRules.PET_CAP, so a boost over the cap
-- says both true numbers: "+40% tips, +30% pay" (Review-QA on PR 953).
function CrateViewRules.effectText(share: number, isOn: ((flag: string) -> boolean)?): string
	local on = isOn ~= nil and isOn(CrateViewRules.LINES_FLAG)
	if not on then
		return `{plus(share)} boost`
	end
	if CrateViewRules.overCap(share) then
		return `{plus(share)} tips, {plus(CrateRules.petCap())} pay`
	end
	return `{plus(share)} tips or pay`
end

-- (petOddsRead, issue 1500) The fewest words that still say what a boost gives: "+5% tips". Never a bare "+5%".
function CrateViewRules.effectShort(share: number): string
	return `{plus(share)} tips`
end

-- (crateMenu) The crates row's words: "1 crate to open", "3 crates to open"; with none held (crateBuyRow) the crate
-- window's own "No crates yet".
function CrateViewRules.cratesLine(count: number): string
	if count <= 0 then
		return "No crates yet"
	end
	return if count == 1 then "1 crate to open" else `{count} crates to open`
end

-- (switch crateOpenNow, issue 1941) Derek, 2026-12-06: "for crates to open it should just be an open button look
-- inside should be like a details/info button ... most of the time people just want to open not see info". With the
-- switch on and a crate held, the Pets window's crates row button says Open and opens one crate; the chance list
-- stays one tap away on the round "i" beside it. With no crate held the row is unchanged, so the chances are still
-- seen before any buy.
CrateViewRules.OPEN_FLAG = "crateOpenNow"

-- (switch crateBuyRow, issue 1801) Sync's dev test of 2026-12-03: "the crate buy rows only show once the player
-- already owns a crate", because the crate window opens from a held crate only; and Derek, 2026-12-05: "make sure
-- everything that can be purchased in the game has images". With the switch on, the Pets window's crates row also
-- shows while the player holds no crate and may buy one (the row's Look inside opens the normal crate's window, where
-- the chance list sits beside the buy rows, so the odds are still seen before any buy), and each buy row shows the
-- crate's picture with how many it gives. Nothing opens by itself and no "!" is added for it.
CrateViewRules.BUY_FLAG = "crateBuyRow"

-- The crate kind and count the Pets window's crates row shows, or nil for no row. `menu`: crateMenu is on. `kind`
-- and `count`: the crates held. `canBuy`: crateBuyRow is on and a buy row would show (shopRows gives one).
function CrateViewRules.petsRow(
	menu: boolean,
	kind: string?,
	count: number,
	canBuy: boolean
): (string?, number)
	if kind ~= nil and count > 0 then
		if menu then
			return kind, count
		end
		return nil, 0 -- the held crate stands in the spa: its own tap opens the window
	end
	if canBuy then
		return CrateRules.SHOP_KIND, 0
	end
	return nil, 0
end

-- (petBreakdown) A tile's two lines: what the pet gives beside you, and beside a helper (at most the helper cap).
function CrateViewRules.tileLines(share: number): (string, string)
	return `{plus(share)} tip money`, `{plus(math.min(share, CrateRules.petCap()))} helper coins`
end

-- (petsRead, issue 1461) The same two lines in fewer words, for a tile too narrow for the long ones (a phone: "+30%
-- helper coins" ended in "..."). The slot rows and the line over them still say "tip money" and "coins" in full.
function CrateViewRules.tileLinesShort(share: number): (string, string)
	return `{plus(share)} tips`, `{plus(math.min(share, CrateRules.petCap()))} helper`
end

-- A pet's boost as shown: "+5%" for `kind` at `star`.
function CrateViewRules.boostText(kind: string, star: number): string
	return plus(CrateRules.boost(kind, star))
end

CrateViewRules.SUM_LINE = "The chances add up to 100%. " .. CrateRules.ODDS_NOTE

export type Row = {
	pet: string,
	rarity: string,
	chance: string, -- "25%", or one decimal place when it is not whole ("12.5%")
	boost: string, -- "+5%"
	share: number, -- the same boost as a share (0.05), for CrateViewRules.effectText
	power: string?, -- (crateKinds) a Garden or Royal pet's one line in place of tips: "+8% faster wash"
	powerShort: string?, -- the same in the fewest words: "+8% wash"
	owned: boolean, -- the player has this pet already (an unowned one draws as a shadow)
}

-- (switch petPerks, issue 1504) Every perk of pet `kind` at `star` in words, tips first, one perk a line, for the
-- chance list, the pet tiles and the slot rows: { "+16% tips", "+5% rare cats", "+5% faster helpers" }. With the
-- switch off it is the tips line alone, which is all the pet does then.
function CrateViewRules.perkLines(
	kind: string,
	star: number,
	isOn: ((flag: string) -> boolean)?
): { string }
	local lines = PerkRules.lines(kind, star)
	if isOn ~= nil and not isOn(PerkRules.FLAG) then
		return { lines[1] }
	end
	return lines
end

-- (petPerks, issue 1503) What pet `kind` at `star` does beyond tips, in one line for the windows: "+5% rare cats,
-- +5% faster helpers", or nil when it does nothing more (or the switch is off).
function CrateViewRules.alsoLine(
	kind: string,
	star: number,
	isOn: ((flag: string) -> boolean)?
): string?
	local lines = CrateViewRules.perkLines(kind, star, isOn)
	if isOn == nil or #lines < 2 then
		return nil
	end
	return table.concat(lines, ", ", 2)
end

-- (petPerks) The other perks in the fewest words, one a line, for a pet tile: { "+10% rare", "+10% helpers" }.
CrateViewRules.PERK_SHORT = table.freeze({
	rarer = "rare",
	patience = "patience",
	speed = "wash",
	helperSpeed = "helpers",
}) :: { [string]: string }

-- (switch crateKinds, issue 1892) A Garden or Royal pet does one thing in place of tips (CrateRules.POWERS). Its
-- line in full and in the fewest words: "+8% faster wash", "+8% wash"; nil, nil for a pet that gives tips. Every
-- window says this line where it would say a tips pet's "+5% tips", so a power pet never reads "+0%".
--
-- (switch petTileClear, issue 3873; Derek 2026-12-22: "this pet said +0% money which looks bugged") During a winter
-- event a Snow pet gives bells in place of tips (PerkRules.bellsOf), so its main line is "+20% bells" the same way.
-- `clear` (the switch) and `event` (a winter event runs) are for tests.
CrateViewRules.CLEAR_FLAG = "petTileClear"
function CrateViewRules.powerLines(
	kind: string,
	star: number,
	clear: boolean?,
	event: boolean?
): (string?, string?)
	local bells = PerkRules.bellsOf(kind, star, event)
	local on = if clear ~= nil then clear else LiveFlags.isOn(CrateViewRules.CLEAR_FLAG)
	if bells > 0 and on then
		local say = `+{CrateViewRules.percentText(bells * 100)} {PerkRules.SAY.bells}`
		return say, say
	end
	local perk = PerkRules.power(kind)
	if perk == nil or CrateRules.ladderOn() then
		-- (rarityLadder, issue 3761) every pet gives tips and all its perks: it reads as a tips pet
		return nil, nil
	end
	local share = (PerkRules.ofPet(kind, star) :: any)[perk] :: number
	local percent = CrateViewRules.percentText(share * 100)
	return `+{percent} {PerkRules.SAY[perk]}`, `+{percent} {CrateViewRules.PERK_SHORT[perk]}`
end

function CrateViewRules.alsoShort(
	kind: string,
	star: number,
	isOn: ((flag: string) -> boolean)?
): { string }
	local out: { string } = {}
	if isOn == nil or not isOn(PerkRules.FLAG) then
		return out
	end
	if CrateRules.POWERS[kind] and not CrateRules.ladderOn() then
		return out -- (crateKinds) its power is its main line, not an extra one (rarityLadder: one of its lines)
	end
	local perks = PerkRules.ofPet(kind, star) :: any
	for _, key in PerkRules.EXTRA do
		local share = perks[key] :: number
		if share > 0 then
			table.insert(out, `{plus(share)} {CrateViewRules.PERK_SHORT[key]}`)
		end
	end
	return out
end

-- (petPerks) A row too narrow for the other perks says how many there are; a tap shows them: "+20% tips, 2 more".
function CrateViewRules.moreText(share: number, count: number): string
	return `{plus(share)} tips, {count} more`
end

-- (petPerks) Everything a pet does, for the notice a tap on its chance row shows:
-- "Blaze: +20% tips, +10% rare cats, +10% faster helpers".
function CrateViewRules.perkNotice(
	kind: string,
	star: number,
	isOn: ((flag: string) -> boolean)?
): string
	return `{kind}: {table.concat(CrateViewRules.perkLines(kind, star, isOn), ", ")}`
end

-- A percent as the window writes it: whole numbers plain, anything else to one decimal place, and one that is exact at
-- two (the Bubble Crate's 2.25%, issue 4743) in full, so a list's chances add up to 100 as they read.
function CrateViewRules.percentText(percent: number): string
	local cents = math.floor(percent * 100 + 0.5)
	if cents % 10 ~= 0 and math.abs(percent * 100 - cents) < 1e-6 then
		return `{cents / 100}%`
	end
	local tenths = math.floor(percent * 10 + 0.5)
	if tenths % 10 == 0 then
		return `{tenths // 10}%`
	end
	return `{tenths / 10}%`
end

-- One row per pet in crate `kind`, Common first, rarest last. `owned` holds the kinds of the pets the player has.
function CrateViewRules.rows(kind: string, owned: { [string]: boolean }): { Row }
	local out: { Row } = {}
	for _, entry in CrateRules.odds(kind) do
		local power, powerShort = CrateViewRules.powerLines(entry.pet, 1)
		table.insert(out, {
			pet = entry.pet,
			rarity = entry.rarity,
			chance = CrateViewRules.percentText(entry.percent),
			boost = powerShort or plus(entry.boost),
			share = entry.boost,
			power = power,
			powerShort = powerShort,
			owned = owned[entry.pet] == true,
		})
	end
	return out
end

-- (issue 2486, odds rule 9) The chances of crate `kind` per rarity, Common first, for the Shop's crate cards: the
-- percents of CrateRules.odds (the list the server rolls from) added up per rarity, so the card always says what the
-- crate window and the roll say. A rarity the crate never gives is left out. `types` and `kinds` are for tests.
export type RarityChance = { rarity: string, percent: number, text: string }
function CrateViewRules.rarityChances(
	kind: string,
	types: boolean?,
	kinds: boolean?
): { RarityChance }
	local sums: { [string]: number } = {}
	for _, entry in CrateRules.odds(kind, types, kinds) do
		sums[entry.rarity] = (sums[entry.rarity] or 0) + entry.percent
	end
	local out: { RarityChance } = {}
	for _, rarity in CatRules.RARITIES do
		local sum: number? = sums[rarity]
		if sum ~= nil and sum > 0 then
			table.insert(
				out,
				{ rarity = rarity, percent = sum, text = CrateViewRules.percentText(sum) }
			)
		end
	end
	return out
end

-- The chances of crate `kind` added up (100 for every kind: CrateRules.CHANCES).
function CrateViewRules.total(kind: string): number
	local sum = 0
	for _, entry in CrateRules.odds(kind) do
		sum += entry.percent
	end
	return sum
end

function CrateViewRules.title(kind: string): string
	if kind == CrateRules.GIFT_KIND then
		return TrueWordsRules.now("Gift crate") -- the gift stand's crate (switch giftCrate, issue 859)
	end
	if kind == "star" then
		return TrueWordsRules.now("Star crate") -- the check in card's day 7 crate (switch checkinPlus, issue 1286)
	end
	-- (crateTypes, crateKinds, issue 1892) the Bubble, Garden and Royal Crates; else the good crate's name or "Crate"
	return CrateRules.nameOf(kind)
end

-- (crateTypes) The luck counter's line under the crate, short enough for one line on a phone: "Epic in 4", "Next is
-- Epic!" (the chance list says the rule in full: Epic or better). Nil
-- for a crate with no counter or a count not known yet.
function CrateViewRules.luckText(kind: string, left: unknown): string?
	if not CrateRules.hasLuck(kind) or type(left) ~= "number" then
		return nil
	end
	local n = math.clamp(math.floor(left), 1, CrateRules.LUCK_COUNT)
	return if n == 1 then "Next is Epic!" else `Epic in {n}`
end

-- (switch crateLuck, issue 2056) The luck counter as pictures, so a child who cannot read sees it: one paw mark per
-- crate in the count (LUCK_COUNT), `filled` of them lit for the crates opened since the last Epic or better, then an
-- Epic gem that lights up when the next crate is the sure one. `text` is the short count beside it, "6 / 10", or
-- "Next is Epic!". Nil for a crate with no counter, a count not known yet, or the switch off (`on` for crateLuck and
-- `types` for crateTypes are for tests).
CrateViewRules.LUCK_FLAG = "crateLuck"
export type LuckMarks = { filled: number, total: number, sure: boolean, text: string }
function CrateViewRules.luckMarks(
	kind: string,
	left: unknown,
	on: boolean?,
	types: boolean?
): LuckMarks?
	local isOn = if on ~= nil then on else LiveFlags.isOn(CrateViewRules.LUCK_FLAG)
	if not isOn or not CrateRules.hasLuck(kind, types) or type(left) ~= "number" then
		return nil
	end
	local total = CrateRules.LUCK_COUNT
	local n = math.clamp(math.floor(left), 1, total)
	local filled = total - n
	return {
		filled = filled,
		total = total,
		sure = n == 1,
		text = if n == 1 then "Next is Epic!" else `{filled} / {total}`,
	}
end

-- (switch luckBar, issue 2548; Derek 2026-12-09: the luck counter "is not obvious, make that more clear") the counter
-- as a bar that fills as crates open, with the Epic prize picture at its end and a short line over it. LUCK_BAR_FLAG
-- needs crateLuck (luckMarks). Client only; off by default.
CrateViewRules.LUCK_BAR_FLAG = "luckBar"

-- The bar's line: how many crates until the sure Epic or better, or that the next one is it.
function CrateViewRules.luckWords(marks: LuckMarks): string
	if marks.sure then
		return "Next crate: Epic or better!"
	end
	local n = marks.total - marks.filled
	return if n == 1 then "Epic or better in 1 crate" else `Epic or better in {n} crates`
end

-- The same in the fewest words, for a narrow box (a small phone): "Epic in 4", "Next is Epic!".
function CrateViewRules.luckWordsShort(marks: LuckMarks): string
	if marks.sure then
		return "Next is Epic!"
	end
	return `Epic in {marks.total - marks.filled}`
end

-- The bar's fill, 0 to 1: the crates opened since the last Epic or better, full when the next one is the sure one.
function CrateViewRules.luckFill(marks: LuckMarks): number
	if marks.sure or marks.total <= 0 then
		return 1
	end
	return math.clamp(marks.filled / marks.total, 0, 1)
end

-- (switch crateRowSlots, issue 2548; Derek 2026-12-09: the rarity tags "not in the same line", "make sure that it's
-- in a set spot where it doesn't move") every row of the chance list keeps its name, tag, boost and perk lines in
-- the same places: the lines start at one height whether a row has a perk line or not, and the tag starts at one x
-- (after the longest name in the list). Client only; off by default.
CrateViewRules.ROW_SLOTS_FLAG = "crateRowSlots"

-- The chance list's closing line for `kind`: the sum line, with the luck counter's rule where there is one.
function CrateViewRules.sumLine(kind: string): string
	local luck = CrateRules.luckLine(kind)
	return if luck then `{CrateViewRules.SUM_LINE} {luck}` else CrateViewRules.SUM_LINE
end

-- The line under the crate: how many of this kind the player holds. The good crate is the day 2 gift.
function CrateViewRules.haveLine(kind: string, count: number): string
	if count <= 0 then
		return "No crates yet"
	end
	if kind == "good" and not CrateRules.typed(kind) then
		return if count == 1
			then "Your day 2 gift"
			else `You have {count} {string.lower(CrateRules.goodName())}s`
	end
	return if count == 1 then "You have 1 crate" else `You have {count} crates`
end

-- The Robux crate rows (issue 514, switch crateShop): the same normal crate that is earned, for Robux. Shown only
-- on that crate's window, only while the server allows this player to buy (the Player attribute CrateShop, which
-- PolicyService gates), and only for a key whose real price is known. The chance list sits beside them on the same
-- screen, so it is seen before any buy. Plain words: no "best value", no hurry.
CrateViewRules.SHOP_TITLE = "More crates"

-- (switch crateNoBuy, issue 5338; Derek 2026-12-30: "Remove the Get More Crates button ... At least remove it from the
-- crate menu. If it's in shop, leave it") Whether crates may show for Robux: with the switch on, only when a crate card
-- in the Shop led there (`fromShop`).
CrateViewRules.NO_BUY_FLAG = "crateNoBuy"
function CrateViewRules.sellsHere(fromShop: boolean): boolean
	return fromShop or not LiveFlags.isOn(CrateViewRules.NO_BUY_FLAG)
end

export type ShopRow = {
	key: string, -- the Products key (CrateRules.SHOP_KEYS)
	label: string, -- "1 crate", "5 crates"
	price: number, -- Robux
	crates: number?, -- how many crates the row gives, for its picture (crateBuyRow)
}

function CrateViewRules.shopRows(
	kind: string,
	allowed: boolean,
	price: (key: string) -> unknown
): { ShopRow }
	local out: { ShopRow } = {}
	if not allowed or kind ~= CrateRules.SHOP_KIND then
		return out
	end
	for _, key in CrateRules.SHOP_KEYS do
		local raw = price(key)
		local crates = CrateRules.SHOP[key]
		if type(raw) == "number" and raw == raw and raw > 0 and raw < math.huge and crates then
			table.insert(out, {
				key = key,
				label = if crates == 1 then "1 crate" else `{crates} crates`,
				price = math.floor(raw),
				crates = crates,
			})
		end
	end
	return out
end

-- The kinds of every pet in a Pets list (the server's Pets remote), for `rows`.
function CrateViewRules.ownedKinds(pets: { CrateRules.Pet }): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, pet in pets do
		out[pet.kind] = true
	end
	return out
end

-- The pets window (UI/PetsWindow, switch petsWindow): the player's pets grouped by kind and star, and the slots.

CrateViewRules.PETS_FLAG = "petsWindow"
CrateViewRules.HELPERS = table.freeze({ "Jo", "Sam", "Lou" }) :: { string } -- WorkerRules.WORKERS, in hiring order

export type Group = {
	key: string, -- "<kind>:<star>"
	kind: string,
	rarity: string,
	star: number,
	count: number,
	ids: { number }, -- the pets' ids, the ones in a slot first (a fuse keeps the first, so a slotted pet stays put)
	free: { number }, -- the ids not in any slot
	slots: { string }, -- the slots holding one of these
	canFuse: boolean, -- three or more at home, below the top star
	own: number?, -- with petSingles: the one pet this tile is (its id), nil for a stacked tile
}

export type SlotRow = {
	slot: string,
	who: string, -- "You" or the helper's name
	helper: string?, -- the helper's id, nil for the player
	pet: CrateRules.Pet?,
	say: string, -- "Clover: tips +5%", "Angler, 2 stars: pay +18%", "No pet yet", "Comes when Lou is hired"
	locked: boolean,
	slot2: string?, -- the second slot beside the first, with the Second pet slot pass ("player2", "<id>2")
	pet2: CrateRules.Pet?,
}

local RARITY_ORDER: { [string]: number } =
	{ Legendary = 1, Epic = 2, Rare = 3, Uncommon = 4, Common = 5 }

local function boostPercent(kind: string, star: number): string
	return `+{math.floor(CrateRules.boost(kind, star) * 100 + 0.5)}%`
end

-- The player's pets as one group per kind and star: rarest first, then the higher star, then by name. The pets in
-- `away` (asleep in the Cat Hotel or out on an expedition) come last in `ids` and `free` and do not count for a fuse,
-- so a tap on a tile uses its pets that are home (issue 3861).
function CrateViewRules.groups(pets: { CrateRules.Pet }, away: { [number]: boolean }?): { Group }
	local byKey: { [string]: Group } = {}
	local out: { Group } = {}
	local gone: { [string]: { number } } = {} -- each group's away pets, by its key
	for _, pet in pets do
		local rarity = CrateRules.rarityOf(pet.kind)
		if rarity then
			local key = `{pet.kind}:{pet.star}`
			local group = byKey[key]
			if group == nil then
				local made: Group = {
					key = key,
					kind = pet.kind,
					rarity = rarity,
					star = pet.star,
					count = 0,
					ids = {},
					free = {},
					slots = {},
					canFuse = false,
					own = nil,
				}
				group = made
				byKey[key] = made
				gone[key] = {}
				table.insert(out, made)
			end
			group.count += 1
			if pet.slot then
				table.insert(group.ids, 1, pet.id)
				table.insert(group.slots, pet.slot)
			elseif away and away[pet.id] then
				table.insert(gone[key], pet.id)
			else
				table.insert(group.ids, pet.id)
				table.insert(group.free, pet.id)
			end
		end
	end
	for _, group in out do
		group.canFuse = #group.ids >= CrateRules.FUSE_COUNT and group.star < CrateRules.MAX_STAR
		for _, id in gone[group.key] do
			table.insert(group.ids, id)
			table.insert(group.free, id)
		end
	end
	table.sort(out, function(a: Group, b: Group): boolean
		local ra, rb = RARITY_ORDER[a.rarity] or 9, RARITY_ORDER[b.rarity] or 9
		if ra ~= rb then
			return ra < rb
		end
		if a.star ~= b.star then
			return a.star > b.star
		end
		return a.kind < b.kind
	end)
	return out
end

CrateViewRules.SINGLES_FLAG = "petSingles"

-- Whether a tile draws stars for `star` (issue 1035, Derek: "default should just be no star"): with petSingles a one
-- star pet shows none, so stars mean it has been fused up.
function CrateViewRules.showStars(star: number, singles: boolean): boolean
	return star > (if singles then 1 else 0)
end

-- The Pets window's tiles. Stacked (the old way): one per pet and star with its count. With `singles` (switch
-- petSingles, issue 1035, Derek: "they shouldnt stack like 2x copies"): one tile per pet, in the same order, each
-- counting 1. Its ids start with its own, then its twins', so Fuse on it fuses this pet with two of the same; only the
-- first tile of three or more twins shows Fuse, so a row of three has one Fuse and not three.
function CrateViewRules.tiles(
	pets: { CrateRules.Pet },
	singles: boolean,
	away: { [number]: boolean }?
): { Group }
	local groups = CrateViewRules.groups(pets, away)
	if not singles then
		return groups
	end
	local slotOf: { [number]: string } = {}
	for _, pet in pets do
		local slot: string? = pet.slot
		if slot ~= nil then
			slotOf[pet.id] = slot
		end
	end
	local out: { Group } = {}
	for _, group in groups do
		for index, id in group.ids do
			local ids = { id }
			for _, other in group.ids do
				if other ~= id then
					table.insert(ids, other)
				end
			end
			local slot: string? = slotOf[id]
			table.insert(out, {
				key = group.key,
				kind = group.kind,
				rarity = group.rarity,
				star = group.star,
				count = 1,
				ids = ids,
				free = if slot == nil then { id } else {},
				slots = if slot ~= nil then { slot } else {},
				canFuse = group.canFuse and index == 1,
				own = id,
			})
		end
	end
	return out
end

-- The three ids a Fuse on `group` sends, or nil when it cannot fuse.
function CrateViewRules.fuseIds(group: Group): { number }?
	if not group.canFuse then
		return nil
	end
	return { group.ids[1], group.ids[2], group.ids[3] }
end

-- What a pet in a slot says: its name (and stars past the first) and what it boosts.
function CrateViewRules.petLine(
	pet: CrateRules.Pet,
	slot: string,
	breakdown: boolean?,
	isOn: ((flag: string) -> boolean)?
): string
	local name = if pet.star > 1 then `{pet.kind}, {pet.star} stars` else pet.kind
	local power = CrateViewRules.powerLines(pet.kind, pet.star)
	if power then
		-- (crateKinds) its one thing, the same words in every slot; (petTileClear) a Snow pet beside the player also
		-- says its other perks after its bells, as a tips pet does
		local also = if breakdown and slot == CrateRules.PLAYER_SLOT
			then CrateViewRules.alsoLine(pet.kind, pet.star, isOn)
			else nil
		return if also then `{name}: {power}, {also}` else `{name}: {power}`
	end
	if breakdown then
		-- (petBreakdown) what it does in words: the player's tip money, or the coins a helper's washes bring
		local share = CrateRules.boost(pet.kind, pet.star)
		if slot == CrateRules.PLAYER_SLOT then
			-- (petPerks) beside the player its other perks too; beside a helper only the pay counts
			local also = CrateViewRules.alsoLine(pet.kind, pet.star, isOn)
			return if also
				then `{name}: {plus(share)} tip money, {also}`
				else `{name}: {plus(share)} tip money`
		end
		return `{name}: {plus(math.min(share, CrateRules.petCap()))} coins a wash`
	end
	local what = if slot == CrateRules.PLAYER_SLOT then "tips" else "pay"
	return `{name}: {what} {boostPercent(pet.kind, pet.star)}`
end

-- Switch slotPics (issues 1893 and 1862, Derek 2026-12-06: "less text more symbols/icons and numbers/percents"): a
-- slot row in the Pets window says what its pets give as small pictures with a number, summed over the row's pets:
-- a coin "+30%", then beside the player each other perk in its short words ("+10% rare"). A helper's coins stop at
-- the pet cap, as the pay does. The pet box of a row is also filled with its pet's rarity colour.
CrateViewRules.SLOT_PICS_FLAG = "slotPics"

export type SlotBit = { icon: string, text: string }

local BIT_ICON = table.freeze({
	rarer = "Sparkle",
	patience = "Heart",
	speed = "ShopGoldenSponge",
	helperSpeed = "Helper",
}) :: { [string]: string }

function CrateViewRules.slotBits(
	slot: string,
	pet: CrateRules.Pet?,
	pet2: CrateRules.Pet?,
	isOn: ((flag: string) -> boolean)?
): { SlotBit }
	local out: { SlotBit } = {}
	local mine = slot == CrateRules.PLAYER_SLOT
	local tips = 0
	local bells = 0 -- (petTileClear) a Snow pet's, in a winter event, from any slot
	local extra: { [string]: number } = {}
	local function count(held: CrateRules.Pet?)
		if held == nil then
			return
		end
		tips += CrateRules.boost(held.kind, held.star)
		if LiveFlags.isOn(CrateViewRules.CLEAR_FLAG) then
			bells += PerkRules.bellsOf(held.kind, held.star)
		end
		-- (crateKinds) a Garden or Royal pet does its one thing beside a helper too: that helper's washes, or
		-- rarer cats from any slot
		local power = CrateRules.POWERS[held.kind] ~= nil
		if (mine or power) and isOn ~= nil and isOn(PerkRules.FLAG) then
			local perks = PerkRules.ofPet(held.kind, held.star) :: any
			-- (slotTrue, issue 4429) beside a helper only that one power works; a pet's other perks are the player's
			-- and count beside the player alone (PerkRules.total, PetService.workerSpeed)
			local only: string? = nil
			if not mine and LiveFlags.isOn(PerkRules.TRUE_FLAG) then
				only = (PerkRules.power(held.kind))
			end
			for _, key in PerkRules.EXTRA do
				if only ~= nil and key ~= only then
					continue
				end
				extra[key] = (extra[key] or 0) + (perks[key] :: number)
			end
		end
	end
	count(pet)
	count(pet2)
	if not mine then
		tips = math.min(tips, CrateRules.petCap())
	end
	if tips > 0 then
		table.insert(out, { icon = "Coins", text = plus(tips) })
	end
	if bells > 0 then
		table.insert(
			out,
			{ icon = "WinterBell", text = plus(math.min(bells, CrateRules.BELLS_CAP)) }
		)
	end
	for _, key in PerkRules.EXTRA do
		-- (slotTrue) at most what counts; a helper's own wash stops where every helper speed does (helperSeconds)
		local cap = if key == "speed" and not mine then "helperSpeed" else key
		local share = PerkRules.shown(cap, extra[key] or 0)
		if share > 0 then
			table.insert(out, {
				icon = BIT_ICON[key],
				text = `+{CrateViewRules.percentText(share * 100)} {CrateViewRules.PERK_SHORT[key]}`,
			})
		end
	end
	return out
end

-- A pet's short boost for a row holding two: "Clover +5%".
local function shortLine(pet: CrateRules.Pet): string
	local _, power = CrateViewRules.powerLines(pet.kind, pet.star)
	if power then
		return `{pet.kind} {power}` -- (crateKinds) "Sprout +3% wash"
	end
	return `{pet.kind} {boostPercent(pet.kind, pet.star)}`
end

-- The slots in order: the player, then each helper. A helper not hired yet shows locked. `hired` holds the hired
-- helpers' ids (the server's WorkerLevel_<id> attributes). With `second` (the Second pet slot pass, issue 518) each
-- row holds two slots, "<slot>" and its second ("player2", "<id>2"), and says both pets in short.
function CrateViewRules.slotRows(
	pets: { CrateRules.Pet },
	hired: { [string]: boolean },
	second: boolean?,
	breakdown: boolean?,
	isOn: ((flag: string) -> boolean)?
): { SlotRow }
	local inSlot: { [string]: CrateRules.Pet } = {}
	for _, pet in pets do
		if pet.slot then
			inSlot[pet.slot] = pet
		end
	end
	local rows: { SlotRow } = {}
	local function add(slot: string, slot2: string, who: string, helper: string?, locked: boolean)
		local pet = inSlot[slot]
		local pet2 = if second then inSlot[slot2] else nil
		local say
		if locked then
			say = `Comes when {who} is hired`
		elseif second and (pet or pet2) then
			-- the pets there in short; an empty box shows as empty, so the line stays short on a phone
			if pet and pet2 then
				say = `{shortLine(pet)}, {shortLine(pet2)}`
			else
				say = shortLine((pet or pet2) :: CrateRules.Pet)
			end
		elseif pet then
			say = CrateViewRules.petLine(pet, slot, breakdown, isOn)
		elseif breakdown then
			say = "Empty: tap, then a pet"
		else
			say = if second then "No pets yet" else "No pet yet"
		end
		table.insert(rows, {
			slot = slot,
			who = who,
			helper = helper,
			pet = if locked then nil else pet,
			say = say,
			locked = locked,
			slot2 = if second then slot2 else nil,
			pet2 = if locked then nil else pet2,
		})
	end
	add(CrateRules.PLAYER_SLOT, CrateRules.PLAYER_SLOT .. "2", "You", nil, false)
	for _, id in CrateViewRules.HELPERS do
		add(`{id}1`, `{id}2`, id, id, hired[id] ~= true)
	end
	return rows
end

-- (petBreakdown) The line along the top: what the pets in slots give now, "+5% tip money for you · +18% coins from
-- Jo", or a hint when no pet is in a slot. `names[id]` is a helper's shown name.
function CrateViewRules.totals(
	pets: { CrateRules.Pet },
	hired: { [string]: boolean },
	second: boolean?,
	names: { [string]: string }?
): string
	local parts: { string } = {}
	local mine = CrateRules.boostOf(pets, CrateRules.playerSlots(second))
	if mine > 0 then
		table.insert(parts, `{plus(mine)} tip money for you`)
	end
	for _, id in CrateViewRules.HELPERS do
		if hired[id] then
			local theirs =
				CrateRules.boostOf(pets, CrateRules.workerSlots(id, second), CrateRules.petCap())
			if theirs > 0 then
				local name = if names and names[id] then names[id] else id
				table.insert(parts, `{plus(theirs)} coins from {name}`)
			end
		end
	end
	-- (crateKinds) the Garden and Royal pets in slots: rarer cats from any slot, a faster wash for whoever they
	-- sit beside
	local every = CrateRules.playerSlots(second)
	local fast = PerkRules.shown("speed", PerkRules.workerSpeed(pets, every))
	if fast > 0 then
		table.insert(parts, `+{CrateViewRules.percentText(fast * 100)} faster wash for you`)
	end
	for _, id in CrateViewRules.HELPERS do
		if hired[id] then
			local slots = CrateRules.workerSlots(id, second)
			local theirs = PerkRules.shown("helperSpeed", PerkRules.workerSpeed(pets, slots))
			if theirs > 0 then
				local name = if names and names[id] then names[id] else id
				table.insert(
					parts,
					`+{CrateViewRules.percentText(theirs * 100)} faster wash from {name}`
				)
			end
			every = table.clone(every)
			table.move(slots, 1, #slots, #every + 1, every)
		end
	end
	local rare = 0
	for _, pet in pets do
		if
			pet.slot ~= nil
			and table.find(every, pet.slot)
			and CrateRules.POWERS[pet.kind] == "luck"
		then
			rare += PerkRules.ofPet(pet.kind, pet.star).rarer
		end
	end
	rare = PerkRules.shown("rarer", rare)
	if rare > 0 then
		table.insert(parts, `+{CrateViewRules.percentText(rare * 100)} rare cats`)
	end
	if LiveFlags.isOn(CrateViewRules.CLEAR_FLAG) then
		local bells = PerkRules.bells(pets, every)
		if bells > 0 then
			table.insert(parts, `{plus(bells)} bells`)
		end
	end
	if #parts == 0 then
		return "Put a pet beside you or a helper to get a boost"
	end
	return "Now: " .. table.concat(parts, " · ")
end

-- The pet id a tap on `group` places in `slot`, and where it goes: the group's pet already in that slot comes off
-- (to nil, the pen); otherwise a free one goes in, or the group's slotted one moves over. Nil when there is none.
function CrateViewRules.placeFor(
	group: Group,
	slot: string,
	pets: { CrateRules.Pet }
): (number?, string?)
	local own = group.own
	if own ~= nil then
		-- one pet's tile: a tap takes that pet off the picked slot, else puts that pet in it
		for _, pet in pets do
			if pet.id == own then
				return own, if pet.slot == slot then nil else slot
			end
		end
		return nil, nil
	end
	for _, pet in pets do
		if pet.slot == slot and `{pet.kind}:{pet.star}` == group.key then
			return pet.id, nil
		end
	end
	local id = group.free[1] or group.ids[1]
	return id, slot
end

return CrateViewRules
