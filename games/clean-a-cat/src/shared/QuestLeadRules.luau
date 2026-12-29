--!strict
-- QuestLeadRules: the Main Quests after "Hire Jo" lead by themselves too (switch questLead, issue 5112; Derek 2026-12-27:
-- the steps new players stop at "more obvious"). Most new players who hired Jo never did "Use Bubble Shampoo": nothing
-- pointed at it until they tapped Go, and its Supplies tab has no HUD button of its own. As on a hire quest
-- (HireLeadRules) the goal arrow is on the way to the quest's button with no Go tap and no time limit, until the quest
-- is done; GuideController's own waits hold it back (no coins: GoAffordRules, nothing to do there: GoalDoRules).
-- Only the ten step Main Quest (questTen). Pure, so tests/specs/QuestLeadRules.spec.luau covers it.
local CarryRules = require(script.Parent:WaitForChild("CarryRules"))
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))

local QuestLeadRules = {}

QuestLeadRules.FLAG = "questLead"
-- The quests that lead, by their id in GuideRules.TEN
QuestLeadRules.STEPS = table.freeze({
	[ShampooGoalRules.USE_STEP] = true,
	secondTub = true,
	checkin = true,
}) :: { [string]: boolean }

type IsOn = (flag: string) -> boolean

-- Whether the quest `id` leads by itself now; `ready`: it is done and waits for its pay.
function QuestLeadRules.leads(id: string?, ready: unknown, isOn: IsOn): boolean
	return id ~= nil
		and ready ~= true
		and QuestLeadRules.STEPS[id] == true
		and isOn(QuestLeadRules.FLAG)
		and GuideRules.tenOn(isOn)
end

-- Whether the arrow on the HUD's button rests for the quest `id`: with a cat in the arms (`carry`, the Player attribute
-- CarryRules.ATTRIBUTE) the arrow to the tub is the only one.
function QuestLeadRules.rests(id: string?, carry: unknown, isOn: IsOn): boolean
	return carry == CarryRules.ARMS and QuestLeadRules.leads(id, false, isOn)
end

return table.freeze(QuestLeadRules)
