--!strict
-- HireLeadRules: the guide's hire a helper step leads to Hire by itself (switch hireLead, issue 3798; Derek
-- 2026-12-21: "when getting to the hiing helper step of tutorial stop showing take a cat so agressively and
-- annoyingly", "instead have an arrow poiint to helper menu oin left side", "then it should point to hire inside menu
-- after clicking (until clicked"). While the current goal is a hire step and does not wait for Claim, GuideController
-- keeps the goal arrow on the HUD's Helpers button, then on the helper's Hire button inside the window, with no Go
-- tap and no time limit, until the step moves on; and FirstTaskController keeps the "Take the cat" finger away.
-- Pure, so tests/specs/HireLeadRules.spec.luau covers it.
local GuideViewRules = require(script.Parent:WaitForChild("GuideViewRules"))

local HireLeadRules = {}

HireLeadRules.FLAG = "hireLead"
HireLeadRules.BUTTON = "Hire" -- the Go target's button on a hire step (GuideViewRules.target)

-- Whether the goal with this id leads to Hire now: the switch is on, the goal is a hire step and it does not wait
-- for Claim.
function HireLeadRules.leads(id: string?, ready: unknown, isOn: (flag: string) -> boolean): boolean
	if not isOn(HireLeadRules.FLAG) or ready == true then
		return false
	end
	local target = GuideViewRules.target(id)
	return target ~= nil and target.button == HireLeadRules.BUTTON
end

return table.freeze(HireLeadRules)
