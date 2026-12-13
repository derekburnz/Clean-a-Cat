--!strict
-- OpeningTipRules: the opening's tip line ({ step, total, say }) for picking up Suds and washing him, under the
-- switches boxTip (issue 1230: "1/3 Open the box" first, so pick up and wash move to 2/3 and 3/3) and tubNoPill
-- (issue 2595: no "Wash him" pill, so the wash tip says where to take him). (issue 2968) The tub tip takes the wash
-- tip's place in the count, so with boxTip off it reads 2/3 after "1/3 Pick him up" instead of jumping to 3/3.
-- Pure, so tests/specs/OpeningTipRules.spec.luau covers it; OpeningController shows them.
local OpeningTipRules = {}

export type Tip = { step: number, total: number, say: string }
type IsOn = (flag: string) -> boolean

OpeningTipRules.BOX_FLAG = "boxTip"
OpeningTipRules.NO_PILL_FLAG = "tubNoPill" -- CarryRules.NO_PILL_FLAG
OpeningTipRules.OPEN = table.freeze({ step = 1, total = 3, say = "Open the box" }) :: Tip
OpeningTipRules.TUB_SAY = "Take him to the tub"

local PICK = table.freeze({ step = 1, total = 3, say = "Pick him up" }) :: Tip
local WASH = table.freeze({ step = 2, total = 3, say = "Wash him" }) :: Tip
local PICK_BOX = table.freeze({ step = 2, total = 3, say = "Pick him up" }) :: Tip
local WASH_BOX = table.freeze({ step = 3, total = 3, say = "Wash him" }) :: Tip

function OpeningTipRules.pick(isOn: IsOn): Tip
	return if isOn(OpeningTipRules.BOX_FLAG) then PICK_BOX else PICK
end

function OpeningTipRules.wash(isOn: IsOn): Tip
	local wash = if isOn(OpeningTipRules.BOX_FLAG) then WASH_BOX else WASH
	if isOn(OpeningTipRules.NO_PILL_FLAG) then
		return { step = wash.step, total = wash.total, say = OpeningTipRules.TUB_SAY }
	end
	return wash
end

return OpeningTipRules
