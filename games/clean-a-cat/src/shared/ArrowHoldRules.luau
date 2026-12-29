--!strict
-- ArrowHoldRules (switch arrowHold, issue 4300; Derek 2026-12-24: "arrow for expiditions is flashing in and out
-- buggy", "same with autofill arrow"): who holds the one yellow arrow (UI/GuideArrow). Several guides look at the
-- screen a few times a second and move or clear the arrow, and a goal's guide cleared it whoever had it, so the
-- expedition lesson's arrow went and came back at every look. Now:
--   * a guide clears only the arrow it holds
--   * a guide takes the arrow from none, from itself or from one after it in ORDER, never from one before it
-- Pure, so tests/specs/ArrowHoldRules.spec.luau covers it; GuideArrow.point asks it.
local ArrowHoldRules = {}

ArrowHoldRules.FLAG = "arrowHold"

export type Holder = "bubble" | "walls" | "goal" | "claim" | "ready" | "best" | "trip"

-- bubble: a Show me card (BubbleController); walls: the first wallpaper (FirstWallController), a minute's side step the
-- goal waits for; goal: a goal's Go and ready: a ready build (GuideController); claim:
-- the first quest's Claim (ClaimPointController); best: Equip Best (EquipPointController); trip: the first expedition
-- (TripTeachController). All but the first three also wait by themselves while another guide's arrow is up.
ArrowHoldRules.ORDER = table.freeze({
	bubble = 1,
	walls = 2,
	goal = 3,
	claim = 4,
	ready = 5,
	best = 6,
	trip = 7,
}) :: { [string]: number }

-- Whether `who` may move the arrow (or clear it, `clear`) while `holder` has it; nil: nobody does.
function ArrowHoldRules.may(holder: Holder?, who: Holder, clear: boolean): boolean
	if holder == nil or holder == who then
		return true
	end
	return not clear and ArrowHoldRules.ORDER[who] < ArrowHoldRules.ORDER[holder]
end

return table.freeze(ArrowHoldRules)
