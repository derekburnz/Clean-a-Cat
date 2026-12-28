--!strict
-- ShampooFirstRules: a player's first pack of Bubble Shampoo costs SupplyRules.FIRST_PRICE coins, once a save (switch
-- shampooFirst, issue 4700; Derek 2026-12-25: "make it just give the first one for like 10 coins so they always have
-- enough (but only first one)"). It is there for the quest "Buy Bubble Shampoo", so a save that is past that quest
-- bought its first pack at the full price and pays that again.
--   * the save keeps `shampooFirst` = true from its first pack on (SupplyService sets it, whatever the switch says)
--   * a player with fewer coins than that pays what they have, so nobody can be stuck on the quest
--   * a pack bought before the quest came up counts for it (boughtEarly): nobody has to buy a second one at full price
-- The rest of the switch is in ShampooGoalRules (firstOn, toCat), DoneCloseRules and GuideController: Go always opens
-- the Supplies tab, and the tab stays open after the buy until Use is pressed.
-- Pure, so tests/specs/ShampooFirst.spec.luau covers it.
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))

local ShampooFirstRules = {}

ShampooFirstRules.FLAG = ShampooGoalRules.FIRST_FLAG
-- Seconds after the first pack in which another shampoo buy is ignored: a second fast tap would pay the full price.
ShampooFirstRules.QUIET = 1.5

type IsOn = (flag: string) -> boolean

-- The parts of a save these rules read.
export type Save = { guide: unknown?, shampooFirst: unknown? }

-- Whether the guide `raw` still has the quest that buys the shampoo ahead of it, or is on it with no pack bought.
local function ahead(raw: unknown, isOn: IsOn): boolean
	local guide = if raw == nil
		then GuideRules.new(GuideRules.baseFor(isOn))
		else GuideRules.clean(raw)
	local list, base = GuideRules.listNow(guide.at, isOn)
	local wanted = if base == GuideRules.TEN_BASE
		then ShampooGoalRules.USE_STEP -- (questTen) one quest for the buy and the use
		elseif ShampooGoalRules.early(isOn) then ShampooGoalRules.BUY_STEP
		else ShampooGoalRules.STEP
	for index = 1, #list do
		local step = GuideRules.stepNow(base + index, isOn)
		if step and step.id == wanted then
			local place = base + index
			return guide.at < place or (guide.at == place and guide.count < step.goal)
		end
	end
	return false -- no such quest on this list
end

-- Whether the save's next pack of Bubble Shampoo is its first and costs SupplyRules.firstPrice.
function ShampooFirstRules.due(save: Save, isOn: IsOn): boolean
	return ShampooGoalRules.firstOn(isOn) and save.shampooFirst ~= true and ahead(save.guide, isOn)
end

-- Whether `guide` is on "Buy Bubble Shampoo" and the save bought its pack before the quest came up.
function ShampooFirstRules.boughtEarly(save: Save, guide: GuideRules.Guide, isOn: IsOn): boolean
	if save.shampooFirst ~= true or not ShampooGoalRules.firstOn(isOn) then
		return false
	end
	local step = GuideRules.stepNow(guide.at, isOn)
	return step ~= nil and step.id == ShampooGoalRules.BUY_STEP
end

return table.freeze(ShampooFirstRules)
