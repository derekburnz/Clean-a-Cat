--!strict
-- QuestLeadRules: the Main Quests after "Hire Jo" lead by themselves too (switch questLead, issue 5112; Derek 2026-12-27:
-- the steps new players stop at "more obvious"). Most new players who hired Jo never did "Use Bubble Shampoo": nothing
-- pointed at it until they tapped Go, and its Supplies tab has no HUD button of its own. As on a hire quest
-- (HireLeadRules) the goal arrow is on the way to the quest's button with no Go tap and no time limit, until the quest
-- is done; GuideController's own waits hold it back (no coins: GoAffordRules, nothing to do there: GoalDoRules).
-- (switch questLeadLate, issue 5167) Quests 6, 7, 9 and 10 the same way, each a window. Quest 8, the Market, is a place:
-- the floor arrow Go shows is there by itself between washes (`walks`), as nothing on the screen leads to it.
-- Only the ten step Main Quest (questTen). Pure, so tests/specs/QuestLeadRules.spec.luau covers it.
local CarryRules = require(script.Parent:WaitForChild("CarryRules"))
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))
local HireSpotRules = require(script.Parent:WaitForChild("HireSpotRules"))
local MarketLeadRules = require(script.Parent:WaitForChild("MarketLeadRules"))
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))

local QuestLeadRules = {}

QuestLeadRules.FLAG = "questLead"
-- The quests that lead, by their id in GuideRules.TEN
QuestLeadRules.STEPS = table.freeze({
	[ShampooGoalRules.USE_STEP] = true,
	secondTub = true,
	checkin = true,
}) :: { [string]: boolean }
QuestLeadRules.LATE_FLAG = "questLeadLate"
QuestLeadRules.LATE_STEPS = table.freeze({
	crate1 = true,
	petJo = true,
	spaTier2 = true,
	hotel = true,
}) :: { [string]: boolean }

type IsOn = (flag: string) -> boolean

-- Whether the quest `id` leads by itself now; `ready`: it is done and waits for its pay.
function QuestLeadRules.leads(id: string?, ready: unknown, isOn: IsOn): boolean
	return id ~= nil
		and ready ~= true
		and (QuestLeadRules.STEPS[id] == true or (QuestLeadRules.LATE_STEPS[id] == true and isOn(
			QuestLeadRules.LATE_FLAG
		)))
		and isOn(QuestLeadRules.FLAG)
		and GuideRules.tenOn(isOn)
end

-- Whether the arrow on the HUD's button rests for the quest `id`: with a cat in the arms (`carry`, the Player attribute
-- CarryRules.ATTRIBUTE) the arrow to the tub is the only one. (hireAgain, issue 5187) "Hire Jo" (HireLeadRules) too.
function QuestLeadRules.rests(id: string?, carry: unknown, isOn: IsOn): boolean
	return carry == CarryRules.ARMS
		and (
			QuestLeadRules.leads(id, false, isOn)
			or (id == HireSpotRules.STEP and isOn(HireSpotRules.AGAIN_FLAG))
		)
end

-- (questLeadLate) Whether the floor arrow to the Market is there by itself for the quest `id`. `busy`: a wash is under way.
function QuestLeadRules.walks(
	id: string?,
	ready: unknown,
	carry: unknown,
	busy: boolean,
	isOn: IsOn
): boolean
	return ready ~= true
		and carry ~= CarryRules.ARMS
		and not busy
		and isOn(QuestLeadRules.LATE_FLAG)
		and isOn(QuestLeadRules.FLAG)
		and GuideRules.tenOn(isOn)
		and MarketLeadRules.leads(id, isOn)
end

return table.freeze(QuestLeadRules)
