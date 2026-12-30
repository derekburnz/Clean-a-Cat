--!strict
-- CheckinRules: the seven day check in card (issue 517; tuning section 12). Days are days played, not days in a row:
-- missing a day loses nothing. The first card is ready at about 3:45 of the first session (FIRST_AT seconds of
-- play), then once on each new day the player joins. After day 7 the card starts again at day 1. A day is the
-- player's own calendar day (SaveSchema.day, from the time zone saved once at first join), on the server's clock.
-- Pure, so tests/specs/CheckinRules.spec.luau covers it; CheckinService runs it. Behind the LiveFlags switch
-- checkinCard. The card itself is Design's (UI); it reads the Player attributes below and asks RequestCheckin.

local CosmeticCrateRules = require(script.Parent:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local FinishRules = require(script.Parent:WaitForChild("FinishRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))
local TrueWordsRules = require(script.Parent:WaitForChild("TrueWordsRules"))

local CheckinRules = {}

CheckinRules.FLAG = "checkinCard"
CheckinRules.DAYS = 7
CheckinRules.FIRST_AT = 225 -- seconds of play before the very first card (about 3:45)
CheckinRules.READY_ATTRIBUTE = "CheckinReady" -- Player attribute: the card's day (1 to 7) waiting, nil when none
CheckinRules.DAYS_ATTRIBUTE = "CheckinDays" -- Player attribute: days already taken on this card (0 to 7)

export type Supply = { item: string, uses: number }
export type Reward = {
	coins: number?, -- coins straight to the wallet
	crate: string?, -- a crate kind (CrateRules.KINDS)
	crates: number?, -- (checkinPlus) how many of that crate, 1 when nil
	bow: string?, -- a bow tier (BowRules.TIERS); one already owned pays `worth` coins instead
	nextBow: boolean?, -- (checkinPlus) the next bow tier not owned; with every tier owned, `worth` coins instead
	worth: number?,
	lucky: number?, -- (checkinPlus) seconds of play of Lucky Hour: double coins from washes
	scaled: boolean?, -- (checkinPlus) the coins times the week count (weekTimes)
	supplies: { Supply }?, -- (checkinBest) spa supplies (SupplyRules items), each with its uses
	credit: number?, -- (checkinBest) a saved Finish now of this tier (FinishRules.TIERS); `worth` coins with finishNow off
	text: string, -- what the card says
	short: string?, -- (checkinBest) the words on the card's small tile when `text` is too long for it
	pet: string?, -- (dailyRich) a sure pet of this kind (CrateRules pets), one star; `worth` coins with pets off
	does: string?, -- (checkinNoSkip) the card's plain line on what the gift does, when the usual one says too little
	doesShort: string?, -- (checkinNoSkip) the same in the fewest words, for the tile
	cosmetic: number?, -- (cosmeticCrates) this many Cosmetic Crates; alone, `worth` coins with the switch off
}

CheckinRules.REWARDS = table.freeze({
	table.freeze({ coins = 50, text = "50 coins" } :: Reward),
	table.freeze({ crate = "good", text = "Good crate" } :: Reward), -- "Day 2 the good crate"
	table.freeze({ coins = 100, text = "100 coins" } :: Reward),
	table.freeze({ bow = "Silk", worth = 150, text = "Silk bow" } :: Reward),
	table.freeze({ coins = 200, text = "200 coins" } :: Reward),
	table.freeze({ coins = 300, text = "300 coins" } :: Reward),
	table.freeze({ crate = "normal", text = "Crate" } :: Reward),
}) :: { Reward }

export type CheckIn = { days: number, lastDay: number, weeks: number?, lucky: number? }

-- (switch checkinPlus, issue 1286) Derek, 2026-11-30: "improve the checkin rewards being the same boring items but
-- make them really good and worth coming back for". Design-Agent's table (tuning section 12): bigger coins that grow
-- with each card finished (the week count: 1, 1.5, 2, 2.5, then it stays), the Cute crate, a Lucky Hour, the next
-- bow, two crates, and on day 7 the Star crate (CrateRules.CHANCES.star) with 1000 coins. Still days played, not in a
-- row, and nothing is ever lost for a missed day. Nothing here costs Robux.
CheckinRules.PLUS_FLAG = "checkinPlus"
CheckinRules.WEEK_ATTRIBUTE = "CheckinWeek" -- Player attribute: the week count the coins are multiplied by
CheckinRules.LUCKY_ATTRIBUTE = "LuckyUntil" -- Player attribute: server time Lucky Hour ends, nil when none runs
CheckinRules.WEEK_STEP = 0.5
CheckinRules.WEEK_MAX = 2.5
CheckinRules.LUCKY_SECONDS = 15 * 60
CheckinRules.LUCKY_TIMES = 2 -- a hand wash's pay while Lucky Hour runs
CheckinRules.PLUS_REWARDS = table.freeze({
	table.freeze({ coins = 150, scaled = true, text = "150 coins" } :: Reward),
	table.freeze({ crate = "good", text = "Good crate" } :: Reward), -- words from nameOf (switch oddsLook)
	table.freeze({ lucky = 15 * 60, text = "Lucky Hour" } :: Reward),
	table.freeze({ nextBow = true, worth = 500, text = "Next bow" } :: Reward),
	table.freeze({ crate = "normal", crates = 2, text = "2 crates" } :: Reward),
	table.freeze({ coins = 600, scaled = true, text = "600 coins" } :: Reward),
	table.freeze({ crate = "star", coins = 1000, scaled = true, text = "Star crate" } :: Reward),
}) :: { Reward }

-- (switch checkinBest, issue 1937) Derek, 2026-12-06: "make the rewards better don't do next bow for cats becauese
-- they might already be maxed, coins amounts are usually bad since coins are easy to get". Design-Agent's list
-- (features/checkin-best.md): no bow and no plain coin day; crates, supplies, saved Finish nows and Lucky Hour, and
-- on day 7 the Star crate with the only coins, which still grow with the week count. It takes the place of the
-- checkinPlus list while on, and works as checkinPlus does (the week count, Lucky Hour) whether that switch is on or
-- not. A saved Finish now of tier 2 covers a build with up to an hour left, tier 3 up to four hours (FinishRules).
CheckinRules.BEST_FLAG = "checkinBest"
CheckinRules.BEST_REWARDS = table.freeze({
	table.freeze({ crate = "good", text = "Good crate" } :: Reward),
	table.freeze({
		supplies = {
			{ item = SupplyRules.SHAMPOO, uses = 5 },
			{ item = SupplyRules.SOAP, uses = 5 },
		},
		text = "5 Bubble Shampoo + 5 Speedy Soap",
		short = "10 supplies",
	} :: Reward),
	table.freeze({ credit = 2, worth = 300, text = "Finish now" } :: Reward),
	table.freeze({ crate = "normal", crates = 2, text = "2 crates" } :: Reward),
	table.freeze({ lucky = 15 * 60, text = "Lucky Hour" } :: Reward),
	table.freeze({
		credit = 3,
		worth = 600,
		supplies = { { item = SupplyRules.BOMB, uses = 3 } },
		text = "Finish now + 3 Catnip Bubble Bombs",
		short = "Finish +3",
	} :: Reward),
	table.freeze({ crate = "star", coins = 1000, scaled = true, text = "Star crate" } :: Reward),
}) :: { Reward }

-- (switch checkinNoSkip, issue 3288) Derek, 2026-12-16: "remove the build skip as a reward its kinda lame". The
-- checkinBest list with its two saved Finish nows gone: day 3 is 3 Catnip Bubble Bombs (each makes the next customer
-- bring a Rare cat or better, SupplyRules), day 6 is 2 Royal Crates (the good crate: no Commons; its chance list
-- shows on the card's badge and before every open, as every crate's does). Nothing is sold and no day is random
-- beyond the crates the card already gave. It takes the place of the checkinBest list while both are on; a day
-- already taken is not paid again, and nothing in the save changes.
CheckinRules.NO_SKIP_FLAG = "checkinNoSkip"
CheckinRules.NO_SKIPS_FLAG = FinishRules.NO_REWARD_FLAG -- (issue 4736) no reward anywhere gives one: this list too
CheckinRules.NO_SKIP_REWARDS = table.freeze({
	CheckinRules.BEST_REWARDS[1],
	CheckinRules.BEST_REWARDS[2],
	table.freeze({
		supplies = { { item = SupplyRules.BOMB, uses = 3 } },
		text = "3 Catnip Bubble Bombs",
		short = "3 Bombs",
		does = "Your next 3 customers bring a Rare cat or better",
		doesShort = "3 Rare cats",
	} :: Reward),
	CheckinRules.BEST_REWARDS[4],
	CheckinRules.BEST_REWARDS[5],
	table.freeze({ crate = "good", crates = 2, text = "2 Good crates" } :: Reward), -- words from nameOf
	CheckinRules.BEST_REWARDS[7],
}) :: { Reward }

-- (switch dailyRich, issue 4739) Derek, 2026-12-27: "promise a really good reward for day 2 and update loot table no
-- need to be stingy". Day 2, the one the leaving screen promises a new player, is a sure Epic pet, shown by its own
-- picture; day 7 is a sure Legendary; the days between are Royal Crates (no Commons) and Star Crates (Rare or better),
-- and no day from day 2 on is worth less than the day before it (the spec sums each by the Bubble Crate's rarities;
-- features/checkin-best.md has the table). It takes the place of the checkinBest and checkinNoSkip lists while on.
-- Only gifts every save already holds (crates, pets, coins): nothing in the save changes, a card in the middle goes on
-- at its day, and a day already taken is not paid again.
CheckinRules.RICH_FLAG = "dailyRich"
CheckinRules.RICH_REWARDS = table.freeze({
	CheckinRules.BEST_REWARDS[1],
	table.freeze({
		pet = "Dragon",
		worth = 1000,
		text = "Epic Dragon pet",
		short = "Epic pet",
		does = "A sure Epic pet: Dragon",
		doesShort = "Dragon",
	} :: Reward),
	table.freeze({ crate = "good", crates = 2, text = "2 Good crates" } :: Reward), -- words from nameOf
	table.freeze({
		crate = "star",
		crates = 2,
		text = "2 Star crates",
		does = "2 pets, each Rare or better",
		doesShort = "2 pets inside",
	} :: Reward),
	table.freeze({ crate = "good", crates = 3, text = "3 Good crates" } :: Reward), -- words from nameOf
	table.freeze({
		crate = "star",
		crates = 3,
		text = "3 Star crates",
		does = "3 pets, each Rare or better",
		doesShort = "3 pets inside",
	} :: Reward),
	table.freeze({
		pet = "King",
		worth = 3000,
		coins = 2000,
		scaled = true,
		text = "Legendary King pet",
		short = "Legendary pet",
	} :: Reward),
}) :: { Reward }

-- (switch dailyCards, issue 4749) Player attribute: the server time (Unix seconds) the player's next calendar day begins,
-- when the next gift can be claimed. Set by CheckinService only while the switch is on; the card's time left reads it.
CheckinRules.CARDS_FLAG = "dailyCards"
CheckinRules.NEXT_ATTRIBUTE = "CheckinNextAt"

-- (switch cosmeticCrates, issue 4743) `list` with a Cosmetic Crate on top on days CosmeticCrateRules.CHECKIN_DAYS,
-- whichever list is in play, so no day becomes worse than the one before. Made once for each list.
local LOOK_LINE = " + 1 look" -- on the tile's line that says what is inside
CheckinRules.LOOK_LINE = LOOK_LINE
local cosmeticLists: { [{ Reward }]: { Reward } } = {}
local function withCosmetic(list: { Reward }): { Reward }
	local made = cosmeticLists[list]
	if made then
		return made
	end
	local out = table.clone(list)
	for _, day in CosmeticCrateRules.CHECKIN_DAYS do
		local copy = table.clone(out[day])
		copy.cosmetic = 1
		if copy.doesShort then
			copy.doesShort = string.gsub(copy.doesShort, " inside$", "") .. LOOK_LINE -- "3 pets + 1 look"
		end
		out[day] = table.freeze(copy) :: Reward
	end
	cosmeticLists[list] = table.freeze(out) :: { Reward }
	return cosmeticLists[list]
end

-- When the day after day number `today` (SaveSchema.day) begins, for a save in time zone `tz` (hours; UTC when nil).
function CheckinRules.nextAt(today: number, tz: number?): number
	return (today + 1) * 86400 - (tz or 0) * 3600
end

-- Whether the card works as checkinPlus does (the week count, Lucky Hour): with checkinPlus or checkinBest on.
function CheckinRules.plusOn(isOn: (flag: string) -> boolean): boolean
	return isOn(CheckinRules.PLUS_FLAG) or isOn(CheckinRules.BEST_FLAG)
end

-- (checkinBest) How long a build a saved Finish now of tier `tier` covers, as the card says it: "1 h", "4 h", "2 min";
-- nil for a tier that is not one, and for the last tier, which covers any build.
function CheckinRules.creditText(tier: number?): string?
	local info = if tier then FinishRules.TIERS[tier] else nil
	if info == nil or info.upTo == math.huge then
		return nil
	end
	local minutes = math.floor(info.upTo / 60 + 0.5)
	return if minutes >= 60 then `{math.floor(minutes / 60 + 0.5)} h` else `{minutes} min`
end

-- The week count for a save that finished `weeks` cards: 1, then WEEK_STEP more a card, at most WEEK_MAX.
function CheckinRules.weekTimes(weeks: number?): number
	local done = if type(weeks) == "number" and weeks == weeks
		then math.max(0, math.floor(weeks))
		else 0
	return math.min(1 + done * CheckinRules.WEEK_STEP, CheckinRules.WEEK_MAX)
end

-- What `reward` pays in coins at week count `times`: its coins, times `times` when it is scaled, rounded.
function CheckinRules.coinsFor(reward: Reward, times: number): number
	local coins = reward.coins or 0
	return if reward.scaled then math.floor(coins * times + 0.5) else coins
end

-- The card's words for `reward` at week count `times` ("300 coins", "Star crate + 2000 coins").
-- A reward's own words, with the good crate under its current name (CrateRules.goodName, switch oddsLook, issue
-- 1239). `isOn` stands in for LiveFlags.isOn in tests.
function CheckinRules.nameOf(reward: Reward, isOn: ((flag: string) -> boolean)?): string
	if reward.crate == "good" then
		local count = reward.crates or 1
		-- (checkinNoSkip) "2 Royal Crates"
		return if count > 1
			then `{count} {CrateRules.goodName(isOn)}s`
			else CrateRules.goodName(isOn)
	end
	return TrueWordsRules.now(reward.text, isOn) -- (trueWords) "Star Crate"
end

function CheckinRules.textFor(
	reward: Reward,
	times: number,
	isOn: ((flag: string) -> boolean)?
): string
	local coins = CheckinRules.coinsFor(reward, times)
	if (reward.crate or reward.pet) and coins > 0 then
		return `{CheckinRules.nameOf(reward, isOn)} + {coins} coins`
	elseif reward.scaled then
		return `{coins} coins`
	end
	return CheckinRules.nameOf(reward, isOn)
end

-- Everything `reward` gives, for the notice after the claim: textFor and the Cosmetic Crate that comes on top of it.
function CheckinRules.claimedText(
	reward: Reward,
	times: number,
	isOn: ((flag: string) -> boolean)?
): string
	local text = CheckinRules.textFor(reward, times, isOn)
	if reward.cosmetic and not CheckinRules.onlyCosmetic(reward) then
		return `{text} + {CosmeticCrateRules.NAME}`
	end
	return text
end

-- Whether Cosmetic Crates are all that `reward` gives (the play gift).
function CheckinRules.onlyCosmetic(reward: Reward): boolean
	return reward.cosmetic ~= nil
		and not (
			reward.coins
			or reward.crate
			or reward.pet
			or reward.bow
			or reward.nextBow
			or reward.lucky
			or reward.supplies
			or reward.credit
		)
end

-- Whether the checkinBest list gives no saved Finish now: checkinNoSkip, or noSkipRewards for every reward (issue 4736).
function CheckinRules.noSkip(isOn: (flag: string) -> boolean): boolean
	return isOn(CheckinRules.NO_SKIP_FLAG) or isOn(CheckinRules.NO_SKIPS_FLAG)
end

-- The reward list in play: the newest one with checkinBest on (`best`), Design's second with checkinPlus on (`plus`),
-- else the first one. With checkinNoSkip (or noSkipRewards) on as well as checkinBest (`noSkip`; read from the switches when nil, so the
-- server and every card that draws the list agree), the list with no saved Finish now. With dailyRich on as well as
-- checkinBest (`rich`; read from the switch when nil), the richest list, whatever checkinNoSkip says. With
-- cosmeticCrates on (`cosmetic`; read from the switch when nil) days 6 and 7 of any of them give a Cosmetic Crate too.
function CheckinRules.rewards(
	plus: boolean,
	best: boolean?,
	noSkip: boolean?,
	rich: boolean?,
	cosmetic: boolean?
): { Reward }
	local looks = if cosmetic == nil then CosmeticCrateRules.on() else cosmetic
	if looks then
		return withCosmetic(CheckinRules.rewards(plus, best, noSkip, rich, false))
	end
	if best then
		local richest = if rich == nil then LiveFlags.isOn(CheckinRules.RICH_FLAG) else rich
		if richest then
			return CheckinRules.RICH_REWARDS
		end
		local without = if noSkip == nil then CheckinRules.noSkip(LiveFlags.isOn) else noSkip
		return if without then CheckinRules.NO_SKIP_REWARDS else CheckinRules.BEST_REWARDS
	end
	return if plus then CheckinRules.PLUS_REWARDS else CheckinRules.REWARDS
end

-- The first bow tier in BowRules order not in `owned` (tier name -> true), or nil when all are owned.
function CheckinRules.nextBow(tiers: { string }, owned: { [string]: boolean }): string?
	for _, tier in tiers do
		if not owned[tier] then
			return tier
		end
	end
	return nil
end

-- Lucky Hour after `played` seconds of play pass with `left` seconds left: what is left, never below 0.
function CheckinRules.luckyLeft(left: number?, played: number): number
	local now = if type(left) == "number" and left == left then left else 0
	return math.max(0, now - math.max(0, played))
end

-- The card's day the next claim takes: 1 to 7, back to 1 after 7.
function CheckinRules.nextDay(checkin: CheckIn): number
	local days = if checkin.days == checkin.days then math.floor(checkin.days) else 0
	return (math.clamp(days, 0, CheckinRules.DAYS) % CheckinRules.DAYS) + 1
end

-- (switch dailyGoal, issue 4136) Derek, 2026-12-23: "the open daily gift should take you to daily gift page not the
-- timed gifts page and it should let you claim the \"today\" one instead of saying come back tommorow when opened".
-- A quick player reached the goal "Claim a check in gift" before FIRST_AT seconds of play, so the Daily page had
-- nothing to claim and said day 1 waits for the next day played. With the switch on a new save's first gift waits
-- from the start. Only with checkinTap on, where the card never opens by itself: a card that opens by itself keeps
-- the wait, so it never lands on the opening minutes.
CheckinRules.NOW_FLAG = "dailyGoal"
CheckinRules.TAP_FLAG = "checkinTap" -- CheckinViewRules.TAP_FLAG, the same word

-- Seconds of play before a new save's first card, under the switches `isOn`.
function CheckinRules.firstAt(isOn: (flag: string) -> boolean): number
	if isOn(CheckinRules.NOW_FLAG) and isOn(CheckinRules.TAP_FLAG) then
		return 0
	end
	return CheckinRules.FIRST_AT
end

-- (switch dayTwoSure, issue 5297) Day 2's Epic pet is what every new player is promised for the next day, and a day is
-- only taken by a claim, so a player who left before claiming day 1 came back to day 1. With the switch on a save that
-- never claimed, on a later day than its first join, has days 1 and 2 waiting together: CheckinReady is 2 while
-- CheckinDays is 0, and one claim pays both.
CheckinRules.SURE_FLAG = "dayTwoSure"
CheckinRules.SURE_DAY = 2

-- The day waiting to be claimed on `today`, or nil: one claim a day, and a save that never claimed waits until
-- `firstAt` seconds of play (FIRST_AT when nil; CheckinRules.firstAt). `joined`: (dayTwoSure) the day of the save's
-- first join, nil with the switch off or when it is not known.
function CheckinRules.ready(
	checkin: CheckIn,
	today: number,
	played: number,
	firstAt: number?,
	joined: number?
): number?
	if checkin.lastDay >= today then
		return nil
	end
	local never = checkin.days <= 0 and checkin.lastDay <= 0
	if never and not (played >= (firstAt or CheckinRules.FIRST_AT)) then
		return nil
	end
	if never and joined ~= nil and today > joined then
		return CheckinRules.SURE_DAY
	end
	return CheckinRules.nextDay(checkin)
end

-- Whether the card's `day` is claimable now: the day waiting (`ready`), and (dayTwoSure) day 1 while it waits with day 2.
function CheckinRules.waits(day: number, ready: number?, days: number): boolean
	return day == ready or (day == 1 and ready == CheckinRules.SURE_DAY and days <= 0)
end

-- Takes today's day on the card. Returns it and its reward, or nil when there is none to take. Third: (dayTwoSure) day
-- 1's reward when this claim takes it too, which is paid as well.
function CheckinRules.claim(
	checkin: CheckIn,
	today: number,
	played: number,
	plus: boolean?,
	best: boolean?,
	firstAt: number?,
	joined: number?
): (number?, Reward?, Reward?)
	local day = CheckinRules.ready(checkin, today, played, firstAt, joined)
	if day == nil then
		return nil, nil, nil
	end
	local both = day == CheckinRules.SURE_DAY and CheckinRules.waits(1, day, checkin.days)
	checkin.days = day
	checkin.lastDay = today
	local list = CheckinRules.rewards(plus == true, best)
	if (plus or best) and day == CheckinRules.DAYS then
		checkin.weeks = (checkin.weeks or 0) + 1 -- the card is done: the next one pays more
	end
	return day, list[day], if both then list[1] else nil
end

return table.freeze(CheckinRules)
