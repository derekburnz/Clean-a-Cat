--!strict
-- PlayGiftRules: the playtime gift ladder (issue 2060, switch playGifts). Five gifts a day for time played that day,
-- seen from the first minute: at 2, 5, 10, 20 and 30 minutes, small coins, a supply pack, coins, a saved Finish now
-- and a Bubble crate. The server keeps the clock in the save (Record: the player's own calendar day, SaveSchema.day,
-- the seconds played that day and how many of its gifts were taken), so leaving and joining again keeps the place,
-- and a new day starts the ladder again. Gifts are taken in order, one per tap; a gift whose time has come waits for
-- its tap with a dot, and nothing opens by itself (PlayGiftController, UI/PlayGiftLadder).
-- The rewards are CheckinRules.Reward shapes, so CheckinService.give pays them the same way the check in card does
-- (supplies that do not fit, and a Finish now with finishNow off, pay their worth in coins).
-- Pure, so tests/specs/PlayGiftRules.spec.luau covers it; PlayGiftService and PlayGiftController use it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))

local PlayGiftRules = {}

PlayGiftRules.FLAG = "playGifts"
PlayGiftRules.REMOTE = "RequestPlayGift"

-- Player attributes the server keeps for the button and the card.
PlayGiftRules.START_ATTRIBUTE = "PlayGiftStart" -- server time (Workspace:GetServerTimeNow) today's clock read 0
PlayGiftRules.GOT_ATTRIBUTE = "PlayGiftGot" -- gifts taken today, 0 to #STEPS

export type Step = { at: number, reward: CheckinRules.Reward }

-- Design numbers (issue 2060). `at` is seconds played today.
PlayGiftRules.STEPS = table.freeze({
	table.freeze({
		at = 2 * 60,
		reward = table.freeze({ coins = 50, text = "50 coins" }) :: CheckinRules.Reward,
	}),
	table.freeze({
		at = 5 * 60,
		reward = table.freeze({
			supplies = {
				{ item = SupplyRules.SHAMPOO, uses = 3 },
				{ item = SupplyRules.SOAP, uses = 3 },
			},
			text = "3 Bubble Shampoo + 3 Speedy Soap",
			short = "6 supplies",
		}) :: CheckinRules.Reward,
	}),
	table.freeze({
		at = 10 * 60,
		reward = table.freeze({ coins = 150, text = "150 coins" }) :: CheckinRules.Reward,
	}),
	-- a saved Finish now that covers a build with up to an hour left (FinishRules.TIERS[2]); its worth with finishNow off
	table.freeze({
		at = 20 * 60,
		reward = table.freeze({ credit = 2, worth = 300, text = "Finish now" }) :: CheckinRules.Reward,
	}),
	-- the normal crate, the Bubble Crate under crateTypes; the crate window shows its chances before it is opened
	table.freeze({
		at = 30 * 60,
		reward = table.freeze({ crate = "normal", text = "Bubble crate" }) :: CheckinRules.Reward,
	}),
}) :: { Step }

PlayGiftRules.MAX_TICK = 30 -- seconds: a longer gap between two server ticks (a stall) counts as this much

export type Record = { day: number, seconds: number, got: number }

local function wholeAtLeast(value: unknown, low: number, high: number): number
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return low
	end
	return math.clamp(math.floor(value), low, high)
end

-- A save's record as it is safe to read: nil or broken fields read as a fresh day 0.
function PlayGiftRules.clean(raw: unknown): Record
	local data: { [string]: unknown } = if type(raw) == "table" then raw :: any else {}
	return {
		day = wholeAtLeast(data.day, 0, math.huge),
		seconds = wholeAtLeast(data.seconds, 0, 24 * 60 * 60),
		got = wholeAtLeast(data.got, 0, #PlayGiftRules.STEPS),
	}
end

-- The record for `today`: the same one on the same day, a fresh one (no seconds, no gifts taken) on any other.
function PlayGiftRules.forDay(record: Record, today: number): Record
	if record.day == today then
		return record
	end
	return { day = today, seconds = 0, got = 0 }
end

-- `passed` seconds of play added to `record`, a gap capped at MAX_TICK and never negative.
function PlayGiftRules.add(record: Record, passed: number): Record
	local step = if passed ~= passed then 0 else math.clamp(passed, 0, PlayGiftRules.MAX_TICK)
	return {
		day = record.day,
		seconds = math.min(record.seconds + step, 24 * 60 * 60),
		got = record.got,
	}
end

-- The step a tap now would take (got + 1) when its time has come, else nil.
function PlayGiftRules.ready(record: Record): number?
	local index = record.got + 1
	local step = PlayGiftRules.STEPS[index]
	if step == nil or record.seconds < step.at then
		return nil
	end
	return index
end

-- How many gifts wait for a tap now.
function PlayGiftRules.waiting(seconds: number, got: number): number
	local count = 0
	for index, step in PlayGiftRules.STEPS do
		if index > got and seconds >= step.at then
			count += 1
		end
	end
	return count
end

-- The share of the way from the last gift's time to the next gift's, 0 to 1, for the button's ring; 1 when a gift
-- waits and once all five are taken.
function PlayGiftRules.ringFill(seconds: number, got: number): number
	local nextStep = PlayGiftRules.STEPS[got + 1]
	if nextStep == nil or seconds >= nextStep.at then
		return 1
	end
	local before = PlayGiftRules.STEPS[got]
	local from = if before then before.at else 0
	return math.clamp((seconds - from) / (nextStep.at - from), 0, 1)
end

export type TileState = "got" | "ready" | "next" | "later"

-- Each gift's state for the card: taken, waiting for a tap, the one the clock runs toward, or later.
function PlayGiftRules.tiles(seconds: number, got: number): { TileState }
	local out: { TileState } = {}
	local toward = false
	for index, step in PlayGiftRules.STEPS do
		if index <= got then
			out[index] = "got"
		elseif seconds >= step.at then
			out[index] = "ready"
		elseif not toward then
			out[index] = "next"
			toward = true
		else
			out[index] = "later"
		end
	end
	return out
end

-- "1:05" for a gift `left` seconds away, "" when none.
function PlayGiftRules.clock(left: number): string
	if left <= 0 then
		return ""
	end
	local whole = math.ceil(left)
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- The minutes a step is at, as its tile says it: "2 min".
function PlayGiftRules.minutesText(index: number): string
	local step = PlayGiftRules.STEPS[index]
	return if step then `{step.at // 60} min` else ""
end

-- Today's seconds from the attribute START_ATTRIBUTE and the server time now; nil when the attribute is not a number.
function PlayGiftRules.secondsFrom(startRaw: unknown, serverNow: number): number?
	if type(startRaw) ~= "number" or startRaw ~= startRaw then
		return nil
	end
	return math.max(0, serverNow - startRaw)
end

-- The gifts taken from the attribute GOT_ATTRIBUTE, 0 when it is not a whole number in range.
function PlayGiftRules.gotFrom(raw: unknown): number
	return wholeAtLeast(raw, 0, #PlayGiftRules.STEPS)
end

return table.freeze(PlayGiftRules)
