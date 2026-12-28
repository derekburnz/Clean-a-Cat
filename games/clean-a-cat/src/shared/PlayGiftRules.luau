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
-- (playGiftSteps, issue 2550) Derek, 2026-12-09: "don't just do up to 30 minutes. You can do closer intervals like 1
-- minute, 5 minutes, 10 minutes, 15, 20". With the switch on the ladder is HOUR_STEPS: ten gifts at 1, 5, 10, 15, 20,
-- 25, 30, 40, 50 and 60 minutes, after Derek's Cat Cafe daily gifts (ten steps from 1 to 60 minutes). Every function
-- below reads the ladder in play (steps()). A save keeps how many gifts it took, so a switch flip in the middle of a
-- day carries that count to the other ladder.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local CosmeticCrateRules = require(script.Parent:WaitForChild("CosmeticCrateRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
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

PlayGiftRules.STEPS_FLAG = "playGiftSteps"

local function coins(amount: number): CheckinRules.Reward
	return table.freeze({ coins = amount, text = `{amount} coins` }) :: CheckinRules.Reward
end

-- Design numbers (issue 2550). Steady gaps: every 5 minutes to half an hour, then every 10 to an hour. `short` is
-- what the track says under each picture.
PlayGiftRules.HOUR_STEPS = table.freeze({
	table.freeze({ at = 1 * 60, reward = coins(25) }),
	table.freeze({
		at = 5 * 60,
		reward = table.freeze({
			supplies = {
				{ item = SupplyRules.SHAMPOO, uses = 2 },
				{ item = SupplyRules.SOAP, uses = 2 },
			},
			text = "2 Bubble Shampoo + 2 Speedy Soap",
			short = "x4",
		}) :: CheckinRules.Reward,
	}),
	table.freeze({ at = 10 * 60, reward = coins(100) }),
	table.freeze({
		at = 15 * 60,
		reward = table.freeze({
			supplies = { { item = SupplyRules.RIBBON, uses = 2 } },
			text = "2 Silk Ribbons",
			short = "x2",
		}) :: CheckinRules.Reward,
	}),
	table.freeze({
		at = 20 * 60,
		reward = table.freeze({ credit = 2, worth = 300, text = "Finish now", short = "Finish" }) :: CheckinRules.Reward,
	}),
	table.freeze({ at = 25 * 60, reward = coins(150) }),
	table.freeze({
		at = 30 * 60,
		reward = table.freeze({ crate = "normal", text = "Bubble crate", short = "Crate" }) :: CheckinRules.Reward,
	}),
	table.freeze({ at = 40 * 60, reward = coins(250) }),
	table.freeze({
		at = 50 * 60,
		reward = table.freeze({
			supplies = {
				{ item = SupplyRules.SHAMPOO, uses = 3 },
				{ item = SupplyRules.SOAP, uses = 3 },
			},
			text = "3 Bubble Shampoo + 3 Speedy Soap",
			short = "x6",
		}) :: CheckinRules.Reward,
	}),
	-- the good crate; the crate window shows its chances before it is opened
	table.freeze({
		at = 60 * 60,
		reward = table.freeze({ crate = "good", text = "Good crate", short = "Crate" }) :: CheckinRules.Reward,
	}),
}) :: { Step }

-- (switch noSkipRewards, issue 4736; Derek, 2026-12-27: "Remove all build skip rewards and replace it with other
-- stuff") Each ladder with its saved Finish now, the 20 minute gift, as 2 Catnip Bubble Bombs: the next two customers
-- each bring a Rare cat or better (SupplyRules). Worth 400 coins at the least, where the skip was worth 300.
PlayGiftRules.NO_SKIP_FLAG = CheckinRules.NO_SKIPS_FLAG
local function withoutSkip(ladder: { Step }, short: string): { Step }
	local out = table.clone(ladder)
	for index, step in ladder do
		if step.reward.credit then
			out[index] = table.freeze({
				at = step.at,
				reward = table.freeze({
					supplies = { { item = SupplyRules.BOMB, uses = 2 } },
					text = "2 Catnip Bubble Bombs",
					short = short,
				}) :: CheckinRules.Reward,
			}) :: Step
		end
	end
	return table.freeze(out)
end
PlayGiftRules.NO_SKIP_STEPS = withoutSkip(PlayGiftRules.STEPS, "2 Bombs")
PlayGiftRules.NO_SKIP_HOUR_STEPS = withoutSkip(PlayGiftRules.HOUR_STEPS, "x2")

-- (switch cosmeticCrates, issue 4743) `ladder` with its gift at CosmeticCrateRules.PLAY_MINUTES as a Cosmetic Crate, in
-- place of what noSkipRewards put there. Made once for each ladder.
local cosmeticLadders: { [{ Step }]: { Step } } = {}
function PlayGiftRules.withCosmetic(ladder: { Step }): { Step }
	local made = cosmeticLadders[ladder]
	if made then
		return made
	end
	local out = table.clone(ladder)
	for index, step in ladder do
		if step.at == CosmeticCrateRules.PLAY_MINUTES * 60 then
			out[index] = table.freeze({
				at = step.at,
				reward = table.freeze({
					cosmetic = CosmeticCrateRules.PLAY,
					worth = CosmeticCrateRules.OVER,
					text = CosmeticCrateRules.NAME,
					short = "Crate",
				}) :: CheckinRules.Reward,
			}) :: Step
		end
	end
	cosmeticLadders[ladder] = table.freeze(out) :: { Step }
	return cosmeticLadders[ladder]
end

-- The most gifts any ladder has: a save's count is kept up to it, so a switch flip loses nothing.
PlayGiftRules.MAX_STEPS = math.max(#PlayGiftRules.STEPS, #PlayGiftRules.HOUR_STEPS)

-- The ladder in play: HOUR_STEPS with playGiftSteps on, else STEPS; with noSkipRewards on, the same with no skip in it;
-- with cosmeticCrates on, any of them with a Cosmetic Crate at 20 minutes.
function PlayGiftRules.steps(): { Step }
	local hour = LiveFlags.isOn(PlayGiftRules.STEPS_FLAG)
	local ladder = if hour then PlayGiftRules.HOUR_STEPS else PlayGiftRules.STEPS
	if LiveFlags.isOn(PlayGiftRules.NO_SKIP_FLAG) then
		ladder = if hour then PlayGiftRules.NO_SKIP_HOUR_STEPS else PlayGiftRules.NO_SKIP_STEPS
	end
	return if CosmeticCrateRules.on() then PlayGiftRules.withCosmetic(ladder) else ladder
end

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
		got = wholeAtLeast(data.got, 0, PlayGiftRules.MAX_STEPS),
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
	local step = PlayGiftRules.steps()[index]
	if step == nil or record.seconds < step.at then
		return nil
	end
	return index
end

-- (claimAll, issue 2549) The last step a Claim all would take now: every step after `got` whose time has come, in
-- order, so the save's count jumps to it. Nil when none waits.
function PlayGiftRules.readyThrough(record: Record): number?
	local last: number? = nil
	for index, step in PlayGiftRules.steps() do
		if index > record.got then
			if record.seconds < step.at then
				break
			end
			last = index
		end
	end
	return last
end

-- How many gifts wait for a tap now.
function PlayGiftRules.waiting(seconds: number, got: number): number
	local count = 0
	for index, step in PlayGiftRules.steps() do
		if index > got and seconds >= step.at then
			count += 1
		end
	end
	return count
end

-- The share of the way from the last gift's time to the next gift's, 0 to 1, for the button's ring; 1 when a gift
-- waits and once all are taken.
function PlayGiftRules.ringFill(seconds: number, got: number): number
	local steps = PlayGiftRules.steps()
	local nextStep = steps[got + 1]
	if nextStep == nil or seconds >= nextStep.at then
		return 1
	end
	local before = steps[got]
	local from = if before then before.at else 0
	return math.clamp((seconds - from) / (nextStep.at - from), 0, 1)
end

export type TileState = "got" | "ready" | "next" | "later"

-- Each gift's state for the card: taken, waiting for a tap, the one the clock runs toward, or later.
function PlayGiftRules.tiles(seconds: number, got: number): { TileState }
	local out: { TileState } = {}
	local toward = false
	for index, step in PlayGiftRules.steps() do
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
	local step = PlayGiftRules.steps()[index]
	return if step then `{step.at // 60} min` else ""
end

-- The notice for a gift just taken: "Play gift: Royal Crate!", a crate by its current name (CheckinRules.nameOf, issue
-- 4390). `isOn` stands in for LiveFlags.isOn in tests.
function PlayGiftRules.notice(
	reward: CheckinRules.Reward,
	isOn: ((flag: string) -> boolean)?
): string
	return `Play gift: {CheckinRules.nameOf(reward, isOn)}!`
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
	return wholeAtLeast(raw, 0, PlayGiftRules.MAX_STEPS)
end

return table.freeze(PlayGiftRules)
