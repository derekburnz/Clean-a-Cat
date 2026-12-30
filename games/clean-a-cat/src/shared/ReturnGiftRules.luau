--!strict
-- ReturnGiftRules: the come back tomorrow gift (issue 2055, from Catch a Cat Cafe's come-back-tomorrow lesson; Derek
-- 2026-12-08: "go with your recommendations"). Behind the switch returnGift, off by default. Once per account, on the
-- first join on a later UTC day than the account's first join (save.createdAt), the server banks one free Bubble
-- Crate (crate kind KIND) like any other crate and marks the save (returnGift), with a thank-you notice. It never
-- expires and costs nothing. (switch returnOwnDay, issue 4450) The day is the player's own, as every other daily thing
-- counts it: an evening in the US is already the next UTC day, so those players missed the crate the card promised. Pure, so tests/specs/ReturnGiftRules.spec.luau covers it.
--
-- The Tomorrow card (issue 2055, the client half): once, in the first session (Visits 1), after CARD_AT seconds of
-- play (well after the tutorial ends at SpaRules.TUTORIAL_ENDS_AT), at a calm moment (the ask line's free screen: no
-- wash, no window, no cat in the tub), a card slides up with up to three pictures of what waits tomorrow: the free
-- crate, tomorrow's Check in reward and the coins the spa earns while the player is away. It hides by itself after
-- CARD_SECONDS. No countdown and no "don't leave". TomorrowController and UI/TomorrowCard use these.
-- (switch tomorrowSoon, issue 5298) Most new players had left by CARD_AT, so the card comes as soon as the tutorial is over
-- and one customer's wash is paid, with one big picture: tomorrow's daily gift, as the server pays it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local CheckinViewRules = require(script.Parent:WaitForChild("CheckinViewRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local LeaveLoudRules = require(script.Parent:WaitForChild("LeaveLoudRules"))
local SpaRules = require(script.Parent:WaitForChild("SpaRules"))

local ReturnGiftRules = {}

ReturnGiftRules.FLAG = "returnGift"
ReturnGiftRules.OWN_DAY_FLAG = "returnOwnDay"
ReturnGiftRules.KIND = "normal" -- the Bubble Crate
ReturnGiftRules.COUNT = 1
ReturnGiftRules.NOTICE = "Welcome back! A free Bubble Crate is waiting in your Pets."
ReturnGiftRules.ICON = "CrateBubble"
local DAY = 86400

-- The day number of time `t` (os.time()) for a player `tz` whole hours from UTC (SaveSchema.day); nil counts as UTC.
function ReturnGiftRules.day(t: number, tz: number?): number
	return (t + (tz or 0) * 3600) // DAY
end

-- Whether a save made at `createdAt`, given the gift already or not (`given`), gets it on a join at `now`. `tz`: the
-- save's time zone (quests.tz) with returnOwnDay on, else nil.
function ReturnGiftRules.due(
	on: boolean,
	given: unknown,
	createdAt: unknown,
	now: number,
	tz: number?
): boolean
	if not on or given == true or type(createdAt) ~= "number" then
		return false
	end
	return ReturnGiftRules.day(now, tz) > ReturnGiftRules.day(createdAt :: number, tz)
end

ReturnGiftRules.ASK_ID = "tomorrow" -- the card's place in the ask line (AskRules.IDS)
ReturnGiftRules.CARD_AT = 8 * 60 -- seconds of play in the first session before the card may show
ReturnGiftRules.CARD_SECONDS = 12 -- the card hides by itself after this long
ReturnGiftRules.CARD_TITLE = "Tomorrow"
ReturnGiftRules.CARD_ICON = "Calendar"
ReturnGiftRules.AWAY_FLAG = "awayCoins" -- AwayRules.FLAG
ReturnGiftRules.AWAY_ICON = "Coins" -- coins earned while away (the jar left the game, issue 2401)

export type Pic = { icon: string, words: string }

-- Whether the card is wanted now: the switch on (with crates, `on`), the first session (`visits` exactly 1, so a
-- player whose Visits has not arrived yet waits) and at least CARD_AT seconds played, past the tutorial.
function ReturnGiftRules.cardDue(on: boolean, visits: unknown, played: number): boolean
	if not on or visits ~= 1 or played ~= played then
		return false
	end
	return played >= math.max(ReturnGiftRules.CARD_AT, SpaRules.TUTORIAL_ENDS_AT)
end

ReturnGiftRules.SOON_FLAG = "tomorrowSoon"
ReturnGiftRules.RECAP_FLAG = "tomorrowRecap" -- (issue 5316) the same picture, on the result card
ReturnGiftRules.READ_SECONDS = 5 -- (tomorrowSoon) a card the next step took away sooner than this comes again later

-- (tomorrowSoon, tomorrowRecap) As cardDue, from the end of the tutorial once a customer's wash was paid this session (`paid`).
function ReturnGiftRules.soonDue(
	on: boolean,
	visits: unknown,
	played: number,
	paid: boolean
): boolean
	return on and paid and visits == 1 and played >= SpaRules.TUTORIAL_ENDS_AT
end

-- (tomorrowSoon, tomorrowRecap) The one big picture: the daily gift the server pays tomorrow. A save that never claimed gets day 1
-- then, or with dayTwoSure day 2 as well (CheckinRules.ready). Nil with the daily gifts off.
function ReturnGiftRules.bigPic(
	isOn: (flag: string) -> boolean,
	daysRaw: unknown,
	weekRaw: unknown
): Pic?
	if not isOn(CheckinRules.FLAG) then
		return nil
	end
	local _, days = CheckinViewRules.read(nil, daysRaw)
	local day = if days > 0
		then ReturnGiftRules.tomorrowDay(nil, days)
		elseif isOn(CheckinRules.SURE_FLAG) then CheckinRules.SURE_DAY
		else 1
	local plus, best = CheckinRules.plusOn(isOn), isOn(CheckinRules.BEST_FLAG)
	local reward = CheckinRules.rewards(plus, best)[day]
	if reward == nil then
		return nil
	end
	local week = if plus or best then CheckinViewRules.week(weekRaw) else 1
	return {
		icon = CheckinViewRules.icon(reward),
		words = `FREE {LeaveLoudRules.gift(reward, week, isOn)}!`,
	}
end

-- Tomorrow's Check in day (1 to 7) from the card's attributes as CheckinViewRules.read gives them: the day after the
-- one waiting now, or after the days taken.
function ReturnGiftRules.tomorrowDay(ready: number?, days: number): number
	local base = if ready then ready else days
	return (math.clamp(base, 0, CheckinRules.DAYS) % CheckinRules.DAYS) + 1
end

-- The card's pictures, up to three, from the switches (`isOn`) and the Check in attributes as they stand (raw values).
function ReturnGiftRules.cardPics(
	isOn: (flag: string) -> boolean,
	readyRaw: unknown,
	daysRaw: unknown,
	weekRaw: unknown
): { Pic }
	local pics: { Pic } = {
		{ icon = CrateRules.icon(ReturnGiftRules.KIND, isOn), words = "Free crate" },
	}
	if isOn(CheckinRules.FLAG) then
		local ready, days = CheckinViewRules.read(readyRaw, daysRaw)
		local best = isOn(CheckinRules.BEST_FLAG)
		local list = CheckinRules.rewards(CheckinRules.plusOn(isOn), best)
		local reward = list[ReturnGiftRules.tomorrowDay(ready, days)]
		if reward then
			local week = CheckinViewRules.week(weekRaw)
			table.insert(pics, {
				icon = CheckinViewRules.icon(reward),
				words = CheckinViewRules.name(reward, week),
			})
		end
	end
	if isOn(ReturnGiftRules.AWAY_FLAG) then
		table.insert(pics, { icon = ReturnGiftRules.AWAY_ICON, words = "Away coins" })
	end
	return pics
end

return table.freeze(ReturnGiftRules)
