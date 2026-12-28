--!strict
-- QuestArrowRules: an arrow points at a cat only while the current quest needs one (switch questArrow, issue 4584;
-- Derek 2026-12-25: "stop randomly pointing arrows at cats to go pick up for the next step ... it's pointing at a cat
-- when my next main quest is open a playtime gift", "it just stays there forever"). The arrow over the counter cat
-- (doorLead, pickupPointer) ran for the whole first 2 min 45 s of play and never read the quest, so it stayed through
-- the hire and play gift steps. With the switch on every arrow at a cat asks here:
--   * wantsCat: the ones that come by themselves (the arrow over the cat, the "Take the cat" finger, the opening's
--     edge arrow; CarryController)
--   * goMayPoint: the one the player asked for with Go (GuideController)
-- With no quest yet (the opening, before the guide starts) they show as before. The way to the tub with a cat in the
-- arms is not asked about. Pure, so tests/specs/QuestArrowRules.spec.luau covers it.
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))

local QuestArrowRules = {}

QuestArrowRules.FLAG = "questArrow"
-- The Player attributes the answer follows; the shampoo quest's own (coins, packs held) are read when asked.
QuestArrowRules.ATTRIBUTES = table.freeze({
	GuideRules.AT_ATTRIBUTE,
	GuideRules.READY_ATTRIBUTE,
	SupplyRules.READY_ATTRIBUTE,
})
-- What a quest counts (GuideRules.Step.counts) when it is done by washing a cat
QuestArrowRules.CAT_COUNTS = table.freeze({
	wash = true,
	any = true,
	bow = true,
	dirty = true,
	special = true,
}) :: { [string]: boolean }

type Get = (name: string) -> unknown -- reads a Player attribute
type IsOn = (flag: string) -> boolean

-- Whether the current quest is done with a cat; `earn`: also one that waits for the coins a wash pays.
local function needs(get: Get, isOn: IsOn, earn: boolean): boolean
	if not isOn(QuestArrowRules.FLAG) then
		return true
	end
	local at = get(GuideRules.AT_ATTRIBUTE)
	if at == nil then
		return true -- the opening: no quest yet
	end
	local step = GuideRules.stepNow(at, isOn)
	if step == nil or GuideRules.ended(step, isOn) or get(GuideRules.READY_ATTRIBUTE) == true then
		return false
	end
	-- the shampoo quests: the cat is next only once the shampoo is ready
	local stage: ShampooGoalRules.Stage? = ShampooGoalRules.stageFor(step.id, get, isOn)
	if stage ~= nil then
		return stage == ShampooGoalRules.CAT or (earn and ShampooGoalRules.toCat(stage, isOn))
	end
	return step.counts ~= nil and QuestArrowRules.CAT_COUNTS[step.counts] == true
end

-- Whether an arrow that comes by itself may point at a cat now.
function QuestArrowRules.wantsCat(get: Get, isOn: IsOn): boolean
	return needs(get, isOn, false)
end

-- Whether the arrow of the player's own Go may point at a cat now.
function QuestArrowRules.goMayPoint(get: Get, isOn: IsOn): boolean
	return needs(get, isOn, true)
end

return table.freeze(QuestArrowRules)
