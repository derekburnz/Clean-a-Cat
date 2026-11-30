--!strict
-- CheckinRules: the seven day check in card (issue 517; tuning section 12). Days are days played, not days in a row:
-- missing a day loses nothing. The first card is ready at about 3:45 of the first session (FIRST_AT seconds of
-- play), then once on each new day the player joins. After day 7 the card starts again at day 1. A day is the
-- player's own calendar day (SaveSchema.day, from the time zone saved once at first join), on the server's clock.
-- Pure, so tests/specs/CheckinRules.spec.luau covers it; CheckinService runs it. Behind the LiveFlags switch
-- checkinCard. The card itself is Design's (UI); it reads the Player attributes below and asks RequestCheckin.

local CrateRules = require(script.Parent:WaitForChild("CrateRules"))

local CheckinRules = {}

CheckinRules.FLAG = "checkinCard"
CheckinRules.DAYS = 7
CheckinRules.FIRST_AT = 225 -- seconds of play before the very first card (about 3:45)
CheckinRules.READY_ATTRIBUTE = "CheckinReady" -- Player attribute: the card's day (1 to 7) waiting, nil when none
CheckinRules.DAYS_ATTRIBUTE = "CheckinDays" -- Player attribute: days already taken on this card (0 to 7)

export type Reward = {
	coins: number?, -- coins straight to the wallet
	crate: string?, -- a crate kind (CrateRules.KINDS)
	crates: number?, -- (checkinPlus) how many of that crate, 1 when nil
	bow: string?, -- a bow tier (BowRules.TIERS); one already owned pays `worth` coins instead
	nextBow: boolean?, -- (checkinPlus) the next bow tier not owned; with every tier owned, `worth` coins instead
	worth: number?,
	lucky: number?, -- (checkinPlus) seconds of play of Lucky Hour: double coins from washes
	scaled: boolean?, -- (checkinPlus) the coins times the week count (weekTimes)
	text: string, -- what the card says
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
	return if reward.crate == "good" then CrateRules.goodName(isOn) else reward.text
end

function CheckinRules.textFor(
	reward: Reward,
	times: number,
	isOn: ((flag: string) -> boolean)?
): string
	local coins = CheckinRules.coinsFor(reward, times)
	if reward.crate and coins > 0 then
		return `{CheckinRules.nameOf(reward, isOn)} + {coins} coins`
	elseif reward.scaled then
		return `{coins} coins`
	end
	return CheckinRules.nameOf(reward, isOn)
end

-- The reward list in play: Design's new one with checkinPlus on (`plus`), else the first one.
function CheckinRules.rewards(plus: boolean): { Reward }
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

-- The day waiting to be claimed on `today`, or nil: one claim a day, and a save that never claimed waits until
-- FIRST_AT seconds of play.
function CheckinRules.ready(checkin: CheckIn, today: number, played: number): number?
	if checkin.lastDay >= today then
		return nil
	end
	local never = checkin.days <= 0 and checkin.lastDay <= 0
	if never and not (played >= CheckinRules.FIRST_AT) then
		return nil
	end
	return CheckinRules.nextDay(checkin)
end

-- Takes today's day on the card. Returns it and its reward, or nil when there is none to take.
function CheckinRules.claim(
	checkin: CheckIn,
	today: number,
	played: number,
	plus: boolean?
): (number?, Reward?)
	local day = CheckinRules.ready(checkin, today, played)
	if day == nil then
		return nil, nil
	end
	checkin.days = day
	checkin.lastDay = today
	local list = CheckinRules.rewards(plus == true)
	if plus and day == CheckinRules.DAYS then
		checkin.weeks = (checkin.weeks or 0) + 1 -- the card is done: the next one pays more
	end
	return day, list[day]
end

return table.freeze(CheckinRules)
