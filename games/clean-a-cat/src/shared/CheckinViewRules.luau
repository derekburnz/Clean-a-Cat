--!strict
-- CheckinViewRules: what the check in card (UI/CheckinCard, issue 517) shows, from CheckinRules and the two Player
-- attributes CheckinService keeps: CheckinReady (the card's day waiting, 1 to 7, or nil) and CheckinDays (days taken
-- on this card, 0 to 7). Seven tiles, one per day played, not days in a row: no streak, nothing is lost by missing a
-- day, and the words never say "don't lose it". Pure, so tests/specs/CheckinViewRules.spec.luau covers it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local CosmeticCrateRules = require(script.Parent:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))

-- A reward's words, with the good crate under its current name (switch oddsLook)
local function textOf(reward: CheckinRules.Reward): string
	return CheckinRules.nameOf(reward)
end

local CheckinViewRules = {}

CheckinViewRules.LEAD =
	"A gift for each day you play. Come back any day, nothing is lost if you miss one."
CheckinViewRules.BIG_DAY = 2 -- the good crate, drawn bigger with its button for the chance list

export type Tile = {
	day: number,
	icon: string, -- an Icons name: Coins, Gift or Bow
	what: string, -- "50" for coins, else the reward's own words ("Good crate")
	got: boolean, -- taken already on this card: a tick
	today: boolean, -- waiting now: it glows (dayTwoSure: days 1 and 2 can wait together)
	big: boolean,
	crate: string?, -- the crate kind when the reward is a crate, for its chance list
	name: string, -- (checkinShow) the name line: `what`, but a crate with coins is only its name
	does: string, -- (checkinShow) one plain line on what the gift does: "Double coins for 15 min"
	doesShort: string, -- (windowRoom) the same in the fewest words, for a small phone's tile: "2x coins"
	last: boolean, -- (checkinShow) the card's last day, drawn as the big prize
	count: string?, -- (checkinBig) how many, on the picture's corner: "x2", "x10"; nil for one thing
	full: string, -- (dailyCards) the gift's whole name for a wide card: "2 Royal Crates", "Epic Dragon pet"
	coinsToo: number?, -- (dailyCards) coins that come with a pet or a crate: a coin picture stands beside it
	cosmeticToo: string?, -- (cosmeticCrates) the picture of the Cosmetic Crate that comes on top, beside the prize
}

local function whole(raw: unknown, low: number, high: number): number?
	if type(raw) ~= "number" or raw ~= raw then
		return nil
	end
	local n = math.floor(raw)
	return if n >= low and n <= high then n else nil
end

-- The attributes as the card reads them: ready nil or 1 to 7, days 0 to 7. Anything else counts as nothing.
function CheckinViewRules.read(readyRaw: unknown, daysRaw: unknown): (number?, number)
	return whole(readyRaw, 1, CheckinRules.DAYS), whole(daysRaw, 0, CheckinRules.DAYS) or 0
end

-- The week count as the card reads CheckinWeek (checkinPlus): a number of 1 or more, else 1.
function CheckinViewRules.week(raw: unknown): number
	return if type(raw) == "number" and raw == raw and raw >= 1 then raw else 1
end

-- A day that pays only coins (no crate, bow, next bow, Lucky Hour, supplies or saved Finish now)?
local function coinsOnly(reward: CheckinRules.Reward): boolean
	return reward.coins ~= nil
		and not reward.crate
		and not reward.pet
		and not reward.bow
		and not reward.nextBow
		and not reward.lucky
		and not reward.supplies
		and not reward.credit
end

local LOOK_INSIDE = "A new look inside" -- (cosmeticCrates) what a Cosmetic Crate on its own does

-- (checkinBest) each supply's picture (UI/HUD/Icons)
CheckinViewRules.SUPPLY_ICONS = table.freeze({
	BubbleShampoo = "SupplyShampoo",
	SpeedySoap = "SupplySoap",
	SilkRibbon = "SupplyRibbon",
	CatnipBomb = "SupplyBomb",
}) :: { [string]: string }
CheckinViewRules.CREDIT_ICON = "Build"

-- (dailyRich, issue 4739) A pet day's picture is the pet itself, whole: UI/HUD/Icons has one under this name for each
-- pet in CheckinRules.RICH_REWARDS.
CheckinViewRules.PET_ICON_PREFIX = "PetWhole_"

function CheckinViewRules.icon(reward: CheckinRules.Reward): string
	if reward.pet then
		return CheckinViewRules.PET_ICON_PREFIX .. reward.pet
	end
	if reward.bow or reward.nextBow then
		return "Bow"
	end
	if reward.credit then
		return CheckinViewRules.CREDIT_ICON
	end
	local first = if reward.supplies then reward.supplies[1] else nil
	if first then
		return CheckinViewRules.SUPPLY_ICONS[first.item] or "Gift"
	end
	if reward.crate then
		-- (cratePics, issue 1937) the crate type's own picture; the gift box while there is none
		local pic = CrateRules.icon(reward.crate)
		return if pic == CrateRules.PLAIN_ICON then "Gift" else pic
	end
	if CheckinRules.onlyCosmetic(reward) then
		return CosmeticCrateRules.ICON
	end
	return "Coins"
end

-- The tile words: a coin day shows just its number beside the coin (times the week count `week` when the reward is
-- scaled, checkinPlus); other days their own words.
function CheckinViewRules.what(reward: CheckinRules.Reward, week: number?): string
	if coinsOnly(reward) then
		return tostring(CheckinRules.coinsFor(reward, week or 1))
	end
	-- (checkinPlus) a crate with coins says both, short, so it fits a tile: "Star crate +1500" (issue 1365)
	local coins = CheckinRules.coinsFor(reward, week or 1)
	if reward.crate and coins > 0 then
		return `{textOf(reward)} +{coins}`
	elseif reward.pet and coins > 0 then
		return `{CheckinViewRules.tileName(reward.short or textOf(reward))} +{coins}` -- (dailyRich) "Legendary +2000"
	end
	return reward.short or textOf(reward) -- (checkinBest) the short words where the full ones do not fit a tile
end

-- Switch checkinShow (issue 1737, Derek 2026-12-04: "not really obvious as to what they are giving/doing make them
-- better with a better explanation and make them look OP"): bigger pictures on a glow, the picture stays after the
-- day is taken with a small tick in the corner, a plain line under each gift, and day 7 drawn as the big prize.
CheckinViewRules.SHOW_FLAG = "checkinShow"

-- (checkinBest) each supply's short name on a tile, for one and for more
CheckinViewRules.SUPPLY_WORDS = table.freeze({
	BubbleShampoo = { "Shampoo", "Shampoo" },
	SpeedySoap = { "Soap", "Soap" },
	SilkRibbon = { "Ribbon", "Ribbons" },
	CatnipBomb = { "Bomb", "Bombs" },
}) :: { [string]: { string } }

-- (checkinBest) "5 Shampoo, 5 Soap": each supply of a day with its count, short enough for two lines of a tile
local function supplyWords(supplies: { CheckinRules.Supply }): string
	local parts: { string } = {}
	for _, supply in supplies do
		local words = CheckinViewRules.SUPPLY_WORDS[supply.item]
		local info = SupplyRules.info(supply.item)
		local name = if words
			then words[if supply.uses > 1 then 2 else 1]
			elseif info then info.name
			else supply.item
		table.insert(parts, `{supply.uses} {name}`)
	end
	return table.concat(parts, ", ")
end

-- One plain line on what `reward` does at week count `week`, true to what the server gives.
function CheckinViewRules.does(reward: CheckinRules.Reward, week: number?): string
	if reward.does then
		return reward.does -- (checkinNoSkip) the gift's own line
	end
	if reward.pet then
		local coins = CheckinRules.coinsFor(reward, week or 1)
		return if coins > 0 then `{textOf(reward)} +{coins} coins` else textOf(reward)
	end
	if reward.lucky then
		return `Double coins for {math.floor(reward.lucky / 60 + 0.5)} min`
	end
	if reward.bow or reward.nextBow then
		return "A new bow for your cats"
	end
	if reward.credit then
		-- (checkinBest) how long a build it finishes, and the supplies that come with it
		local covers = CheckinRules.creditText(reward.credit)
		if reward.supplies then
			return `Skips {covers or "a build"}, {supplyWords(reward.supplies)}`
		end
		return if covers then `Skips a {covers} build` else "Skips any build"
	end
	if reward.supplies then
		return supplyWords(reward.supplies)
	end
	if reward.crate then
		local count = reward.crates or 1
		local pets = if count > 1 then `{count} pets inside` else "A pet inside"
		local coins = CheckinRules.coinsFor(reward, week or 1)
		return if coins > 0 then `{pets} +{coins} coins` else pets
	end
	return if CheckinRules.onlyCosmetic(reward) then LOOK_INSIDE else "Coins to spend"
end

-- (checkinShow) The tile's name line: a crate that also pays coins is just its name, since the plain line under it
-- says the coins.
-- (crateKinds, issue 1892) A crate's name over TILE_NAME letters loses its last word, "Crate": "Royal Crate" is one
-- letter longer than "Cute crate" and was cut with "..." on a small phone's tile at the smallest text, and the tile's
-- picture is the crate.
CheckinViewRules.TILE_NAME = 10

function CheckinViewRules.tileName(text: string): string
	if #text > CheckinViewRules.TILE_NAME then
		local first = string.match(text, "^(.+) [Cc]rates?$") -- "2 Royal Crates" is "2 Royal" (checkinNoSkip)
		if first then
			return first
		end
		local rarity = string.match(text, "^(.+) pet$") -- (dailyRich) "Legendary pet" is "Legendary"
		if rarity then
			return rarity
		end
	end
	return text
end

function CheckinViewRules.name(reward: CheckinRules.Reward, week: number?): string
	if reward.crate then
		return CheckinViewRules.tileName(textOf(reward))
	elseif reward.pet then
		return CheckinViewRules.tileName(reward.short or textOf(reward)) -- (dailyRich) "Epic pet"
	end
	return CheckinViewRules.what(reward, week)
end

-- (windowRoom, issue 2483: on a small phone the tile has room for one short line and cut "Skips a 1 h build" to
-- "Skips a 1 h") `does` in the fewest words, for that one line: "Skips 1 h", "2x coins"; the rest as `does`.
-- Issue 2736: every tile now draws this one line (the longer `does` was cut with "..." on phones and iPad), so each kind
-- has its short form: "5 Shampoo, 5 Soap" is "5 + 5" under its "10 supplies" name and pictures, a crate with coins is
-- "A pet +1000", a bow is "New bow".
function CheckinViewRules.doesShort(reward: CheckinRules.Reward, week: number?): string
	if reward.doesShort then
		return reward.doesShort -- (checkinNoSkip) the gift's own line
	end
	if reward.pet then
		local coins = CheckinRules.coinsFor(reward, week or 1)
		return if coins > 0 then `{reward.pet} +{coins}` else reward.pet -- (dailyRich) "King +2000"
	end
	if reward.lucky then
		return "2x coins"
	end
	if reward.credit then
		local covers = CheckinRules.creditText(reward.credit)
		return if covers then `Skips {covers}` else "Skips a build"
	end
	if reward.bow or reward.nextBow then
		return "New bow"
	end
	if reward.supplies then
		if #reward.supplies == 1 then
			return supplyWords(reward.supplies)
		end
		local counts: { string } = {}
		for _, supply in reward.supplies do
			table.insert(counts, tostring(supply.uses))
		end
		return table.concat(counts, " + ")
	end
	if reward.crate then
		local count = reward.crates or 1
		local pets = if count > 1 then `{count} pets` else "A pet"
		local coins = CheckinRules.coinsFor(reward, week or 1)
		return if coins > 0 then `{pets} +{coins}` else `{pets} inside`
	end
	return if CheckinRules.onlyCosmetic(reward) then "New look" else "Coins" -- under the tile's number and coin picture
end

-- Switch tinyPhone (issue 4438): the smallest phone's cards are narrower than "2 pets inside" and "A pet +1000" at the
-- text floor, so the words ran over the card's edges. The same line in fewer words, for a card it does not fit:
-- "2 pets", "Pet +1000"; (dailyRich) "King +2000" is "+2000" under "Legendary" and the pet's picture. Any other line
-- stays as it is.
CheckinViewRules.TINY_FLAG = "tinyPhone"

function CheckinViewRules.doesTiny(short: string): string
	local tiny = string.gsub(short, "^(.+) inside$", "%1")
	if string.sub(tiny, -#CheckinRules.LOOK_LINE) == CheckinRules.LOOK_LINE then
		return string.sub(tiny, 1, -#CheckinRules.LOOK_LINE - 1) -- (cosmeticCrates) the crate's picture says it
	end
	if string.match(tiny, "^%a+ %+%d+$") then
		return (string.gsub(tiny, "^%a+ ", "")) -- a named pet with coins
	end
	return (string.gsub(tiny, "^A pet %+", "Pet +"))
end

-- Switch checkinBig (issue 3287, Derek 2026-12-16): the card has no Claim row (Claim sits on today's card), each
-- picture fills its card and carries a count, and the day after today's reads "Tomorrow" once today's is taken.
-- UI/CheckinCard draws it; needs checkinShow and checkinToday. Client only.
CheckinViewRules.BIG_FLAG = "checkinBig"
CheckinViewRules.BIG_CLAIM = "Claim" -- the button on today's card: the card above it shows what it gives

-- (checkinBig) How many things the day gives, for the picture's corner: "x2" for two crates, "x10" for ten supply
-- uses in all. Nil for one thing, for coins and for Lucky Hour, whose lines say their numbers.
function CheckinViewRules.count(reward: CheckinRules.Reward): string?
	local n = 0
	if reward.crate then
		n = reward.crates or 1
	elseif reward.supplies and not reward.credit then
		for _, supply in reward.supplies do
			n += supply.uses
		end
	end
	return if n > 1 then `x{n}` else nil
end

-- (checkinBig) The tag on today's card and on the day after it. Days are days played, so the next gift comes
-- tomorrow at the soonest: with today's taken (`waiting` false) the next card says "Tomorrow". Never a countdown.
function CheckinViewRules.tag(today: boolean, waiting: boolean): string
	if today then
		return "Today"
	end
	return if waiting then "Next" else "Tomorrow"
end

-- Switch dailyCards (issue 4749, Derek 2026-12-27: "make our daily rewards similar to this format (without the buttons
-- for days that overlap/go outside of the box"): two rows of bright cards, days 1 to 4 over 5, 6 and a day 7 two cards
-- wide. UI/DailyCards draws them; UI/CheckinCard lays them out. Needs what checkinBig needs, and takes its place.
CheckinViewRules.CARDS_FLAG = CheckinRules.CARDS_FLAG
CheckinViewRules.CARDS_TOP = 4 -- cards in the top row
CheckinViewRules.CARDS_TITLE = "Daily Rewards"
-- beside the title: LEAD in one short line, as LEAD itself is cut there while plainWords is off
CheckinViewRules.CARDS_LEAD = "A gift each day you play. Miss a day? You lose nothing."

-- (dailyCards) A gift's whole name, as the wide cards have the room for it.
function CheckinViewRules.fullName(reward: CheckinRules.Reward, week: number?): string
	if coinsOnly(reward) then
		return `{CheckinRules.coinsFor(reward, week or 1)} coins`
	elseif reward.pet then
		return reward.text
	end
	return reward.short or textOf(reward)
end

-- (dailyCards) The width of card `day` and the height of every card, in rows `inner` wide and `high` tall together,
-- with `gap` between cards and rows. Day 7 is two cards and their gap wide, so both rows end at the same edge.
function CheckinViewRules.cardSize(
	day: number,
	inner: number,
	high: number,
	gap: number
): (number, number)
	local one =
		math.floor((inner - (CheckinViewRules.CARDS_TOP - 1) * gap) / CheckinViewRules.CARDS_TOP)
	local wide = if day == CheckinRules.DAYS then 2 * one + gap else one
	return wide, math.floor((high - gap) / 2)
end

-- (dailyCards) The time left until the next gift, `seconds` away, in whole minutes rounded up so it never promises the
-- gift early: "5h 12m", "12m"; "Soon" at 0, while the server turns the day over. Nil when the time is not known (a
-- server from before the switch) or cannot be a day's wait.
function CheckinViewRules.timeLeft(seconds: number?): string?
	if seconds == nil or seconds ~= seconds or seconds > 86400 + 60 then
		return nil
	elseif seconds <= 0 then
		return "Soon"
	end
	local minutes = math.ceil(seconds / 60)
	return if minutes < 60 then `{minutes}m` else `{minutes // 60}h {minutes % 60}m`
end

-- (dailyCards) What the foot of a card says. "claim" is today's button; "next" is the card after it, whose words are
-- the time left when it is known.
export type Foot = "claimed" | "claim" | "next" | "later"

function CheckinViewRules.foot(tile: Tile, nextDay: number?): Foot
	if tile.today then
		return "claim"
	elseif tile.got then
		return "claimed"
	end
	return if tile.day == nextDay then "next" else "later"
end

-- The seven tiles. A day 1 waiting after day 7 starts a fresh card, so nothing shows ticked then. With `plus`
-- (switch checkinPlus, issue 1286) they are Design's new rewards at week count `week`, the ones the server gives.
function CheckinViewRules.tiles(
	ready: number?,
	days: number,
	plus: boolean?,
	week: number?,
	best: boolean?
): { Tile }
	local fresh = ready == 1
	local out: { Tile } = {}
	for day, reward in CheckinRules.rewards(plus == true, best) do
		table.insert(out, {
			day = day,
			icon = CheckinViewRules.icon(reward),
			what = CheckinViewRules.what(reward, week),
			got = not fresh and day <= days,
			today = CheckinRules.waits(day, ready, days),
			big = day == CheckinViewRules.BIG_DAY,
			crate = reward.crate,
			does = CheckinViewRules.does(reward, week),
			doesShort = CheckinViewRules.doesShort(reward, week),
			name = CheckinViewRules.name(reward, week),
			last = day == CheckinRules.DAYS,
			count = CheckinViewRules.count(reward),
			full = CheckinViewRules.fullName(reward, week),
			coinsToo = if reward.coins and not coinsOnly(reward)
				then CheckinRules.coinsFor(reward, week or 1)
				else nil,
			cosmeticToo = if reward.cosmetic then CosmeticCrateRules.ICON else nil,
		})
	end
	return out
end

-- The claim button's words for day `day`, or nil when nothing waits (the button hides). `plus`, `week` and `best` as
-- tiles.
function CheckinViewRules.claimText(
	ready: number?,
	plus: boolean?,
	week: number?,
	best: boolean?
): string?
	if ready == nil then
		return nil
	end
	local reward = CheckinRules.rewards(plus == true, best)[ready]
	if reward == nil then
		return nil
	end
	if reward.supplies or reward.credit then
		return "Claim your gift" -- (checkinBest) the tile says what it is; its words are too long for the button
	end
	if reward.pet then
		return `Claim the {reward.text}` -- (dailyRich) a pet keeps its name's capital: "Claim the Epic Dragon pet"
	end
	if coinsOnly(reward) then
		return `Claim {CheckinRules.coinsFor(reward, week or 1)} coins`
	end
	if reward.lucky then
		return `Claim the {reward.text}` -- "Claim the Lucky Hour": its name keeps its capitals
	end
	if reward.crate and reward.coins then
		return `Claim the {string.lower(CheckinRules.textFor(reward, week or 1))}` -- "the star crate + 1000 coins"
	end
	if reward.bow then
		return `Claim the {reward.text}` -- a bow keeps its name's capital: "Claim the Silk bow"
	end
	return `Claim the {string.lower(textOf(reward))}`
end

-- The line beside the button: when the next gift comes. Never a countdown and never a warning.
function CheckinViewRules.note(ready: number?, days: number): string
	if ready then
		-- issue 2736: while today's gift waits for its Claim the line says nothing about the next one ("Next gift
		-- tomorrow" beside "Claim the royal crate" read as two messages); it comes once today's is taken
		return if ready == CheckinRules.DAYS
			then "Day 7 is the last on this card. A new card starts after it."
			else ""
	end
	if days >= CheckinRules.DAYS then
		return "All seven taken! A new card starts the next day you play."
	end
	return `Day {days + 1} waits for the next day you play.`
end

-- (switch checkinTap, issue 1604; Design-Agent, 2026-12-04: "no menu opens by itself is the rule") With the switch on
-- the card never opens by itself: a red "!" on its button says a day is waiting, and the card opens on a tap.
CheckinViewRules.TAP_FLAG = "checkinTap"

-- Whether the card may open by itself: never with checkinTap on.
function CheckinViewRules.opensItself(tapOnly: boolean): boolean
	return not tapOnly
end

-- Whether the card's button shows its red "!": a day is waiting (`readyRaw`, the CheckinReady attribute) and either
-- the side menu's own "!" switch (moreArrow) or checkinTap is on. With checkinTap the "!" is the only sign a day is
-- waiting, so it does not depend on the other switch.
function CheckinViewRules.alert(readyRaw: unknown, moreArrow: boolean, tapOnly: boolean): boolean
	return (moreArrow or tapOnly) and type(readyRaw) == "number" and readyRaw == readyRaw
end

-- (tabFill, issue 3595) The seven big cards' rows when the Rewards window's frame gives them more height than one row
-- needs: `inner` design px across, `high` design px down for the cards (with the fill), `gap` between cards and rows,
-- `chrome` design px of a card that is not picture (tag, lines, gaps) and `side` kept each side of the picture.
-- Two rows (four over three) when their pictures come out bigger than one row's, which stay as wide as a seventh of
-- the row however tall the cards grow; else one. Returns the rows and each card's width and height.
function CheckinViewRules.fillRows(
	inner: number,
	high: number,
	gap: number,
	chrome: number,
	side: number
): (number, number, number)
	local oneW = math.floor((inner - 6 * gap) / 7)
	local onePic = math.min(oneW - 2 * side, high - chrome)
	local twoW = math.floor((inner - 3 * gap) / 4)
	local twoH = math.floor((high - gap) / 2)
	local twoPic = math.min(twoW - 2 * side, twoH - chrome)
	if twoPic > onePic + 0.5 then
		return 2, twoW, twoH
	end
	return 1, oneW, high
end

return table.freeze(CheckinViewRules)
