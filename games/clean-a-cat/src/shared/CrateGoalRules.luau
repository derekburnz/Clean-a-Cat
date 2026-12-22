--!strict
-- CrateGoalRules: the goal "Open 1 crate" (switch crateGoal, issue 4024; Derek 2026-12-22: "for open 3 crates make it
-- 1 crate (3 seems a bit much if they already used all) and dont point at pets [menu] with an arrow for this goal
-- unless they actually have the crates"). GuideRules swaps the goal's size in place. Go and the stuck pointer lead to
-- the Pets window only while the player holds a crate; with none, Go's floor arrow leads to a town stand that has one:
-- the free pet stand until its group gift crate is taken, then the Market, whose stock always has a crate for coins.
-- Client only besides the size. Pure, so tests/specs/CrateGoalRules.spec.luau covers it.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local GiftRules = require(script.Parent:WaitForChild("GiftRules"))

local CrateGoalRules = {}

CrateGoalRules.FLAG = "crateGoal"
CrateGoalRules.STEP = "crates3" -- the goal's id in GuideRules.VARIETY, kept from when it asked for three
CrateGoalRules.FREE_STAND = "Gift" -- TownPropRules stations
CrateGoalRules.SHOP_STAND = "Stall"

-- Whether the player holds a pet crate of any kind. `get(name)` reads a Player attribute.
function CrateGoalRules.holds(get: (name: string) -> unknown): boolean
	for _, kind in CrateRules.KINDS do
		local count = get(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind)
		if type(count) == "number" and count > 0 then
			return true
		end
	end
	return false
end

-- The town stands Go tries, best first, when goal `id` needs a crate and the player holds none; nil when Go leads
-- where it always did (another goal, a crate held or the switch off).
function CrateGoalRules.stands(
	id: string?,
	get: (name: string) -> unknown,
	isOn: (flag: string) -> boolean
): { string }?
	if id ~= CrateGoalRules.STEP or not isOn(CrateGoalRules.FLAG) or CrateGoalRules.holds(get) then
		return nil
	end
	if get(GiftRules.CLAIMED_ATTRIBUTE) == true then
		return { CrateGoalRules.SHOP_STAND }
	end
	return { CrateGoalRules.FREE_STAND, CrateGoalRules.SHOP_STAND }
end

return table.freeze(CrateGoalRules)
