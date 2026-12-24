--!strict
-- GoAffordRules: no goal arrow at something the player cannot pay for yet (switch goAfford, issue 4295; Derek
-- 2026-12-24: "don't keep showing arrow pointing to build for cat hotel unless they can afford it"). A goal's Go still
-- opens its window on the row; only the yellow arrow (UI/GuideArrow) waits, on the HUD's button and inside the window,
-- until the coins are there. One rule for every goal that spends coins: a Build row, a helper's Hire or Level up and
-- the Supplies row. A goal with no price (a pet to give, a crate to open) never waits, and neither does a row that
-- is locked: its window shows what opens it. GuideController asks every check; FirstTaskController asks so its finger
-- is back while a hire step's arrow waits. Pure, so tests/specs/GoAffordRules.spec.luau covers it.
local GuideViewRules = require(script.Parent:WaitForChild("GuideViewRules"))
local HelperViewRules = require(script.Parent:WaitForChild("HelperViewRules"))
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))
local Wallet = require(script.Parent:WaitForChild("Wallet"))

local GoAffordRules = {}

GoAffordRules.FLAG = "goAfford"

type Get = (name: string) -> unknown -- reads a Player attribute
type IsOn = (flag: string) -> boolean

-- Whether helper `id`'s Hire or Level up costs more than the player has.
local function helperShort(id: string, get: Get, isOn: IsOn): boolean
	local raw = get(Wallet.ATTRIBUTE)
	local coins = if type(raw) == "number" then raw else 0
	for _, row in HelperViewRules.rows(get, {}, isOn) do
		if row.id == id then
			local price: number? = if row.hired then row.nextCost else row.price
			return price ~= nil and coins < price
		end
	end
	return false
end

-- Whether the arrow for the goal `id` waits for coins now. `rowShort(kind, id)`: the Build window's
-- row is for sale and costs more than the player has.
function GoAffordRules.waits(
	id: string?,
	get: Get,
	rowShort: (kind: string, id: string) -> boolean,
	isOn: IsOn
): boolean
	if not isOn(GoAffordRules.FLAG) then
		return false
	end
	local target = GuideViewRules.target(id)
	if target == nil then
		return false
	end
	if target.kind and target.row then
		return rowShort(target.kind, target.row)
	elseif target.helper then
		return helperShort(target.helper, get, isOn)
	elseif target.supply then
		-- by the goal: "Buy Bubble Shampoo" wants a pack bought, also with some held
		return ShampooGoalRules.stageFor(id, get, isOn) == ShampooGoalRules.EARN
	end
	return false
end

return table.freeze(GoAffordRules)
