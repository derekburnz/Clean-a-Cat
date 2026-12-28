--!strict
-- GoalAutoRules (switch goalAutoClaim, issue 3334; Derek 2026-12-16: "possibly make the goal milestone auto claim
-- with a money animation going into up into balance so that players don't need to keep clicking claim as its
-- boring"). With guideClaim a finished Next goal waited for a tap on Claim. With this switch on as well, the server
-- claims it itself: the goal card shows the goal done for BEAT seconds, then GuideService pays it through the same
-- GuideRules.claim the Claim remote uses, and coins fly from the card into the coin balance (UI/CoinFly). A player
-- with several finished goals sees them pay one after another, a BEAT apart. Nothing new comes from the client: the
-- flight only shows a payment the server has made.
--
-- Pure, so tests/specs/GoalAutoRules.spec.luau covers it; GuideService, UI/HUD/QuestTracker and UI/CoinFly read it.
local MainQuestPayRules = require(script.Parent:WaitForChild("MainQuestPayRules"))
local QuestClaimRules = require(script.Parent:WaitForChild("QuestClaimRules"))

local GoalAutoRules = {}

GoalAutoRules.FLAG = "goalAutoClaim"
GoalAutoRules.NEEDS = "guideClaim" -- GuideRules.CLAIM_FLAG: the step waits ready, then is claimed
GoalAutoRules.BEAT = 0.4 -- seconds a finished goal shows as done before the server pays it
-- (Derek 2026-12-16: "lots of the goal completions seem to be delayed a couple seconds after finishing") A goal that
-- is a state of the save (a hire, a build, a pet given) is found by looking, which GuideService did every 2 seconds.
-- With the switch on it looks every CHECK seconds, so the goal shows done as the thing is done.
GoalAutoRules.CHECK = 0.4
GoalAutoRules.CHECK_USUAL = 2

-- Seconds between GuideService's looks at the state goals.
function GoalAutoRules.checkEvery(isOn: (flag: string) -> boolean): number
	if MainQuestPayRules.now(isOn) then
		return MainQuestPayRules.CHECK
	end
	return if GoalAutoRules.flies(isOn) then GoalAutoRules.CHECK else GoalAutoRules.CHECK_USUAL
end

-- Seconds a finished goal shows as done before the server pays it.
function GoalAutoRules.beat(isOn: (flag: string) -> boolean): number
	return if MainQuestPayRules.now(isOn) then MainQuestPayRules.BEAT else GoalAutoRules.BEAT
end
GoalAutoRules.DONE = "Done!"

-- The flight: COINS_LEAST to COINS_MOST coins leave GAP seconds apart and each takes SECONDS to reach the balance.
GoalAutoRules.SECONDS = 0.5
GoalAutoRules.GAP = 0.06
GoalAutoRules.COINS_LEAST = 3
GoalAutoRules.COINS_MOST = 8
GoalAutoRules.PER_COIN = 10 -- coins of pay for each coin drawn
GoalAutoRules.ARC = 0.18 -- how far the path bows sideways, of its length
GoalAutoRules.SIZE = 26 -- design px: a flying coin

-- Whether the server claims a finished goal by itself. Not with questTapClaim (issue 4297): the player taps Claim, or
-- (mainQuestPays) their device does; with mainQuestNow (issue 4722) the server does again.
function GoalAutoRules.on(isOn: (flag: string) -> boolean): boolean
	if MainQuestPayRules.now(isOn) then
		return true
	end
	return isOn(GoalAutoRules.FLAG) and isOn(GoalAutoRules.NEEDS) and not QuestClaimRules.on(isOn)
end

-- Whether a paid goal's coins fly to the balance and a finished goal is looked for quickly: paid by itself or by a tap.
function GoalAutoRules.flies(isOn: (flag: string) -> boolean): boolean
	return GoalAutoRules.on(isOn) or QuestClaimRules.on(isOn)
end

-- What the goal card knows of a goal: GuideViewRules.Line's id, ready and reward.
export type Goal = { id: string?, ready: boolean?, reward: string }

-- The coins a goal's reward words ("+25") stand for, or 0.
function GoalAutoRules.amount(reward: string): number
	local digits = string.match(reward, "%d+")
	local value = if digits then tonumber(digits) else nil
	return if value then value else 0
end

-- The coins just paid, as the card went from `before` to `now`: `before` was done and waiting, and the card moved on
-- (another goal, or the same repeating goal started again). 0 for anything else: a join, a goal that only counted, the
-- card going away.
function GoalAutoRules.paid(before: Goal?, now: Goal?): number
	if before == nil or now == nil or before.ready ~= true then
		return 0
	end
	if now.ready == true and now.id == before.id then
		return 0
	end
	return GoalAutoRules.amount(before.reward)
end

-- How many coins fly for a pay of `amount`.
function GoalAutoRules.coins(amount: number): number
	if amount <= 0 then
		return 0
	end
	return math.clamp(
		math.ceil(amount / GoalAutoRules.PER_COIN),
		GoalAutoRules.COINS_LEAST,
		GoalAutoRules.COINS_MOST
	)
end

-- Seconds from the first coin leaving to the last one landing.
function GoalAutoRules.total(count: number): number
	return if count <= 0 then 0 else GoalAutoRules.SECONDS + (count - 1) * GoalAutoRules.GAP
end

-- Coin `index` (from 1) at `t` seconds: how far along its path (0 to 1, eased in so it speeds up into the balance),
-- how far it bows sideways (of the path's length; odd and even coins bow to opposite sides), and how much of it shows
-- (0 hidden before it leaves and once it has landed).
function GoalAutoRules.at(t: number, index: number): (number, number, number)
	local u = (t - (index - 1) * GoalAutoRules.GAP) / GoalAutoRules.SECONDS
	if u <= 0 or u >= 1 then
		return if u >= 1 then 1 else 0, 0, 0
	end
	local along = u * u
	local side = if index % 2 == 0 then -1 else 1
	local bow = side * GoalAutoRules.ARC * math.sin(math.pi * u)
	local seen = if u < 0.15 then u / 0.15 else 1
	return along, bow, seen
end

return table.freeze(GoalAutoRules)
