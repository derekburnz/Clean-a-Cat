--!strict
-- ComeBackRules: the daily come back message that really sends (switch comeBackReal, issue 5299; needs comeBackNotify).
-- Derek, 2026-12-08: "send it every single day for you've earned this much, come back to the game". comeBackNotify
-- counted only window cats and needed strays. Here a player who leaves is told, a day later and each day after for
-- NotifyRules.COMEBACK_DAYS days, what their next join really pays: the coins their hired helpers earned
-- (HelperAwayRules, as HelperAwayService pays them) or, with none, the daily gift that waits (CheckinRules). What it
-- says is worked out when it is sent, with the switches as they are then.
-- Roblox takes one message a day from a game and does not say whether that is a calendar day or 24 hours, so a message
-- waits GAP_SECONDS after the player's last one, whatever that was, instead of being lost.
-- Pure, so tests/specs/ComeBackRules.spec.luau covers it; NotifyService runs it, NotifyAskRules has the ask's words.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local HelperAwayRules = require(script.Parent:WaitForChild("HelperAwayRules"))
local NotifyRules = require(script.Parent:WaitForChild("NotifyRules"))
local WindowRules = require(script.Parent:WaitForChild("WindowRules"))
local WorkerRules = require(script.Parent:WaitForChild("WorkerRules"))

local ComeBackRules = {}

ComeBackRules.FLAG = "comeBackReal"
-- ReplicatedStorage attribute, set by NotifyService at start: this server has both texts and the key
ComeBackRules.READY_ATTRIBUTE = "NotifyDailyReady"
ComeBackRules.GAP_SECONDS = NotifyRules.DAY_SECONDS + 300
ComeBackRules.RETRY_SECONDS = 3600 -- Roblox was busy: tried again after this
-- An event message is only for an event this soon after the leave: a later one would push the first come back message
-- far past the next day.
ComeBackRules.EVENT_WITHIN = 3 * 3600

-- (switch comeBackStore, issue 5408) The wait for a message is a time in a DataStore, not an entry in the shared memory:
-- NotifyService. Roblox gives that memory 64 KB and 1.2 KB for each player; a day of leavers alone was more.
ComeBackRules.STORE_FLAG = "comeBackStore"

type IsOn = (flag: string) -> boolean

-- One player's queued message: they left at `leftAt`; this is message `day` (1 to COMEBACK_DAYS). `levels`: their
-- helpers' levels; `residents`: their window cats; `gift`: the daily gift's day that waits (1 to 7), `weeks`: the cards
-- they finished. `at`: when it is due, if later than its day.
export type Entry = {
	leftAt: number,
	day: number,
	levels: { number },
	residents: number,
	gift: number?,
	weeks: number,
	at: number?,
	said: string?, -- the coins or gift the last message named
}
-- `kind`: NotifyRules.COMEBACK_KIND (the text's {coins}) or GIFT_KIND (its {gift}); `value` fills it.
export type Message = { kind: string, parameter: string, value: string }

function ComeBackRules.on(isOn: IsOn): boolean
	return isOn(ComeBackRules.FLAG) and isOn(NotifyRules.COMEBACK_FLAG)
end

function ComeBackRules.stored(isOn: IsOn): boolean
	return isOn(ComeBackRules.STORE_FLAG) and ComeBackRules.on(isOn)
end

-- Whether experience `gameId` has both texts, and the key was found: only then may the ask promise the daily message.
function ComeBackRules.ready(gameId: number, hasKey: boolean): boolean
	return hasKey
		and NotifyRules.messageId(NotifyRules.COMEBACK_KIND, gameId) ~= ""
		and NotifyRules.messageId(NotifyRules.GIFT_KIND, gameId) ~= ""
end

-- When `entry` is due.
function ComeBackRules.dueAt(entry: Entry): number
	return math.max(entry.leftAt + entry.day * NotifyRules.DAY_SECONDS, entry.at or 0)
end

-- The coins the next join pays when `entry` is due.
function ComeBackRules.coins(entry: Entry, isOn: IsOn): number
	local away = entry.day * NotifyRules.DAY_SECONDS
	local coins = 0
	if isOn(HelperAwayRules.FLAG) and isOn(WorkerRules.FLAG) then
		coins += HelperAwayRules.coins(entry.levels, away)
	end
	if isOn(NotifyRules.STRAYS_FLAG) then
		coins += WindowRules.tips(entry.residents, away, true)
	end
	return coins
end

-- The daily gift that waits, in the card's words, or nil: no gift, or one that may be paid as something else.
function ComeBackRules.giftText(entry: Entry, isOn: IsOn): string?
	if entry.gift == nil or not isOn(CheckinRules.FLAG) then
		return nil
	end
	local list = CheckinRules.rewards(
		CheckinRules.plusOn(isOn),
		isOn(CheckinRules.BEST_FLAG),
		CheckinRules.noSkip(isOn),
		isOn(CheckinRules.RICH_FLAG),
		false
	)
	local reward = list[entry.gift]
	if
		reward == nil
		or reward.bow
		or reward.nextBow
		or reward.credit
		or ((reward.pet or reward.crate) and not isOn(CrateRules.FLAG))
	then
		return nil
	end
	local times = if CheckinRules.plusOn(isOn) then CheckinRules.weekTimes(entry.weeks) else 1
	return CheckinRules.textFor(reward, times, isOn)
end

-- What `entry` says, or nil when nothing waits for the player.
function ComeBackRules.message(entry: Entry, isOn: IsOn): Message?
	local coins = ComeBackRules.coins(entry, isOn)
	if coins > 0 then
		return {
			kind = NotifyRules.COMEBACK_KIND,
			parameter = "coins",
			value = NotifyRules.coinsText(coins),
		}
	end
	local gift = ComeBackRules.giftText(entry, isOn)
	return if gift then { kind = NotifyRules.GIFT_KIND, parameter = "gift", value = gift } else nil
end

-- Whether a join pays what the last message to `entry` named: `coins` earned away, or a gift that waits (`ready` and
-- `days` as CheckinService shows them). (dayTwoSure) Day 1's gift waits together with day 2's.
function ComeBackRules.keeps(
	entry: Entry,
	coins: number?,
	ready: number?,
	days: number,
	isOn: IsOn
): boolean
	if coins ~= nil and NotifyRules.coinsText(coins) == entry.said then
		return true
	end
	for day = 1, CheckinRules.DAYS do
		if CheckinRules.waits(day, ready, days) then
			local gift = table.clone(entry)
			gift.gift = day
			if entry.said ~= nil and ComeBackRules.giftText(gift, isOn) == entry.said then
				return true
			end
		end
	end
	return false
end

-- The message after `entry`, tried at `now`: the same one again when it could not go yet (`again`) and its day is not
-- over, else the next day's; nil after the last. Never sooner than GAP_SECONDS after the last message sent (`lastSent`).
function ComeBackRules.following(
	entry: Entry,
	now: number,
	lastSent: number?,
	again: boolean
): Entry?
	local out = table.clone(entry)
	local at = if lastSent then lastSent + ComeBackRules.GAP_SECONDS else 0
	if again and at <= now then
		at = now + ComeBackRules.RETRY_SECONDS
	end
	if not again or at >= entry.leftAt + (entry.day + 1) * NotifyRules.DAY_SECONDS then
		-- days nobody could send on (no server was open) are not made up for
		local passed = math.floor((now - entry.leftAt) / NotifyRules.DAY_SECONDS)
		out.day = math.max(entry.day, passed) + 1
	end
	if out.day > NotifyRules.COMEBACK_DAYS then
		return nil
	end
	out.at = if at > 0 then at else nil
	return out
end

local function whole(raw: unknown, least: number, most: number): number?
	if type(raw) ~= "number" or raw % 1 ~= 0 or raw < least or raw > most then
		return nil
	end
	return raw
end

-- An entry read back from the MemoryStore, checked.
function ComeBackRules.clean(raw: unknown): Entry?
	if type(raw) ~= "table" then
		return nil
	end
	local entry = raw :: { [string]: unknown }
	local leftAt = NotifyRules.cleanTime(entry.leftAt)
	local day = whole(entry.day, 1, NotifyRules.COMEBACK_DAYS)
	local residents = whole(entry.residents, 0, WindowRules.CUSHIONS)
	if leftAt == nil or day == nil or residents == nil then
		return nil
	end
	local levels: { number } = {}
	if type(entry.levels) == "table" then
		for index, level in entry.levels :: { unknown } do
			if index > #WorkerRules.IDS then
				break
			end
			table.insert(levels, WorkerRules.cleanLevel(level))
		end
	end
	return {
		leftAt = leftAt,
		day = day,
		levels = levels,
		residents = residents,
		gift = whole(entry.gift, 1, CheckinRules.DAYS),
		weeks = whole(entry.weeks, 0, 1e6) or 0,
		at = NotifyRules.cleanTime(entry.at),
		said = if type(entry.said) == "string" then string.sub(entry.said, 1, 100) else nil,
	}
end

-- (comeBackStore) What keeps() needs of a message that was sent, as one short text, and back.
function ComeBackRules.packSaid(entry: Entry): string
	return `{entry.weeks}|{entry.said or ""}`
end

function ComeBackRules.unpackSaid(raw: unknown): Entry?
	local weeks, said = string.match(if type(raw) == "string" then raw else "", "^(%d+)|(.+)$")
	if weeks == nil then
		return nil
	end
	return ComeBackRules.clean({
		leftAt = 0,
		day = 1,
		residents = 0,
		weeks = tonumber(weeks),
		said = said,
	})
end

return table.freeze(ComeBackRules)
