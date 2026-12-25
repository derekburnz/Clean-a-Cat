--!strict
-- GoalDoRules (switch arrowGate, issue 4607): whether the player can do the current goal in its window now, coins aside
-- (those are GoAffordRules'). Before, a goal's yellow arrow and the idle hand stayed on a menu button with nothing to do
-- behind it: a locked row, a row whose one builder is busy (its tap offers the paid second builder), a play gift not
-- ready yet, a check in already claimed, no Index reward waiting, no pet to give, too few pets to fuse, no crate held.
-- UI/GoalDo gathers the facts. Pure, so tests/specs/GoalDoRules.spec.luau covers it.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local CrateGoalRules = require(script.Parent:WaitForChild("CrateGoalRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local FuseAllRules = require(script.Parent:WaitForChild("FuseAllRules"))
local GuideViewRules = require(script.Parent:WaitForChild("GuideViewRules"))
local PlayGiftRules = require(script.Parent:WaitForChild("PlayGiftRules"))

local GoalDoRules = {}

-- A Build window row as the window has it: BuildViewRules.Row's own fields
export type Row = { state: string, busy: boolean?, short: boolean?, maxed: boolean? }

export type Facts = {
	get: (name: string) -> unknown, -- reads a Player attribute
	row: (kind: string, id: string) -> Row?, -- the Build window's row; nil before the window has its rows
	pets: () -> { CrateRules.Pet },
	away: () -> { [number]: boolean }, -- pets asleep in the hotel or out on an expedition
	indexReward: () -> boolean, -- a reached Cat Index reward waits for its Claim
	serverNow: () -> number,
}

-- Whether a tap on that row does what the arrow says. A row not known yet (nil) does not hold the arrow back.
function GoalDoRules.rowOpen(row: Row?): boolean
	if row == nil then
		return true
	end
	return (row.state == "buy" or row.state == "ready") and row.busy ~= true and row.maxed ~= true
end

local function anyPet(facts: Facts): boolean
	local away = facts.away()
	for _, pet in facts.pets() do
		if not away[pet.id] then
			return true
		end
	end
	return false
end

-- Whether the goal `id` can be done in its window now. A goal this knows nothing about always can.
function GoalDoRules.can(id: string?, facts: Facts): boolean
	local get = facts.get
	local target = GuideViewRules.target(id)
	if target and target.kind and target.row then
		return GoalDoRules.rowOpen(facts.row(target.kind, target.row))
	elseif target and target.helper then
		local hired = get(`WorkerLevel_{target.helper}`) ~= nil
		return hired == (target.button == "Level")
	elseif target and target.slot then
		return get("WorkerLevel_Jo") ~= nil and anyPet(facts)
	elseif id == "fuse1" then
		return FuseAllRules.plan(facts.pets(), facts.away()).fuses > 0
	elseif id == "indexClaim" then
		return facts.indexReward()
	elseif id == "checkin" then
		return get(CheckinRules.READY_ATTRIBUTE) ~= nil
	elseif id == "playGift" then
		local seconds =
			PlayGiftRules.secondsFrom(get(PlayGiftRules.START_ATTRIBUTE), facts.serverNow())
		return seconds ~= nil
			and PlayGiftRules.waiting(
					seconds,
					PlayGiftRules.gotFrom(get(PlayGiftRules.GOT_ATTRIBUTE))
				)
				> 0
	elseif id == CrateGoalRules.FIRST_STEP or id == CrateGoalRules.STEP then
		return CrateGoalRules.holds(get)
	end
	return true
end

return table.freeze(GoalDoRules)
