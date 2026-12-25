--!strict
-- QuestClaimRules (switch questTapClaim, issue 4297; Derek 2026-12-24: "make quests something that needs to be claimed
-- not auto claim"). A finished Main Quest waits for the player's tap on Claim: with the switch on the server stops
-- claiming it by itself (goalAutoClaim, issue 3334). The tap goes through the Claim remote of guideClaim as before.
--
-- A goal can now wait for minutes, so the save keeps what a wait could lose, in its own key `guideWait`:
--   * the finished goal's id: a goal that is a state of the save (a pet given to a helper) stays claimable when that
--     state is undone before the tap
--   * what was washed or opened meanwhile, for the next goal: it starts with that much done
--
--   QuestClaimRules.on(isOn)      the switch, with guideClaim and goalTouch, which it stands on
--   QuestClaimRules.hold(...)     the wait of a guide whose current goal is done
--   QuestClaimRules.count(...)    a wash's facts, while a goal waits, counted for the goal after it
--   QuestClaimRules.held(...)     the state with the waiting goal still done
--   QuestClaimRules.start(...)    after a claim: gives the new goal what was counted for it
--
-- Pure, so tests/specs/QuestClaimRules.spec.luau covers it; GuideService, GoalAutoRules and UI/HUD/QuestTracker read it.
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))

local QuestClaimRules = {}

QuestClaimRules.FLAG = "questTapClaim"
QuestClaimRules.NEEDS = GuideRules.CLAIM_FLAG
-- (issue 4387) goalTouch puts the goal card's tap button where a finger reaches it. Turned off alone, a phone showed a
-- Claim no touch could press and quests stopped: so without it goalAutoClaim pays a finished quest again.
QuestClaimRules.TOUCH = "goalTouch"
-- Seconds a tapped Claim shows as taken while the server answers; after that the button is back for another try.
QuestClaimRules.ANSWER = 2
-- Seconds after a Claim in which a tap on the card does nothing: the second tap of a double tap lands on the next
-- goal's card, and its Go would open a window nobody asked for. A next goal already done can be claimed at once.
QuestClaimRules.SETTLE = 0.6

type IsOn = (flag: string) -> boolean

-- The save's `guideWait`: the done goal's id, and what is counted for the goal after it.
export type Wait = { id: string, nextId: string?, count: number }

function QuestClaimRules.on(isOn: IsOn): boolean
	return isOn(QuestClaimRules.FLAG)
		and isOn(QuestClaimRules.NEEDS)
		and isOn(QuestClaimRules.TOUCH)
end

-- A wait made safe, or nil. For a value from the save.
function QuestClaimRules.read(raw: unknown): Wait?
	if type(raw) ~= "table" then
		return nil
	end
	local data = raw :: { [string]: unknown }
	local id, nextId, count = data.id, data.nextId, data.count
	if type(id) ~= "string" then
		return nil
	end
	local whole = if type(count) == "number"
			and count == count
			and count > 0
			and count < 1e6
		then math.floor(count)
		else 0
	return { id = id, nextId = if type(nextId) == "string" then nextId else nil, count = whole }
end

-- `state` with the waiting goal done, whatever the save says now. Changes and returns `state`.
function QuestClaimRules.held(state: GuideRules.State, raw: unknown): GuideRules.State
	local wait = QuestClaimRules.read(raw)
	if wait then
		state[wait.id] = true
	end
	return state
end

-- The wait for a guide whose current goal is done (GuideRules.ready): the one the save has when it is for this goal,
-- else a new one.
function QuestClaimRules.hold(raw: unknown, guide: GuideRules.Guide, isOn: IsOn): Wait?
	local current = GuideRules.stepNow(guide.at, isOn)
	if current == nil then
		return nil
	end
	local wait = QuestClaimRules.read(raw)
	if wait and wait.id == current.id then
		return wait
	end
	return { id = current.id, nextId = nil, count = 0 }
end

-- Counts one wash's `facts` for the goal after the waiting one, when that goal counts them.
function QuestClaimRules.count(
	wait: Wait,
	guide: GuideRules.Guide,
	facts: GuideRules.Facts,
	isOn: IsOn,
	offered: GuideRules.Offered?
)
	local after: GuideRules.Guide = { at = guide.at + 1, count = 0 }
	GuideRules.ready(after, {}, isOn, offered) -- past the goals that are switched off
	local step = GuideRules.stepNow(after.at, isOn)
	if step == nil then
		return
	end
	if wait.nextId == step.id then
		after.count = wait.count
	end
	if GuideRules.count(after, facts, isOn, offered) then
		wait.nextId, wait.count = step.id, after.count
	end
end

-- The waiting goal was just claimed: the goal the guide is on now starts with what was counted for it.
function QuestClaimRules.start(
	raw: unknown,
	guide: GuideRules.Guide,
	isOn: IsOn,
	offered: GuideRules.Offered?
)
	local wait = QuestClaimRules.read(raw)
	if wait == nil or wait.nextId == nil then
		return
	end
	GuideRules.ready(guide, {}, isOn, offered) -- past the goals that are switched off
	local step = GuideRules.stepNow(guide.at, isOn)
	if step and step.id == wait.nextId then
		guide.count = math.max(guide.count, math.min(wait.count, step.goal))
	end
end

return table.freeze(QuestClaimRules)
