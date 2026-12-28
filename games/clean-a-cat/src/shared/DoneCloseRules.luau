--!strict
-- DoneCloseRules: a goal done by one tap in a window closes that window (switch doneClose; Derek 2026-12-21: "for
-- steps like upgrade brush that doesn't need another thing clicked in menu after goal after its clicked upgrade just
-- auto close menu so that they can see the goal finishing and next step immediately"). The goals whose Go leads to a
-- button inside a window (GuideViewRules.target: a tool upgrade, a build, a hire, a level, a helper's pet) close that
-- window the moment the goal is done, unless the next goal is done in the same window. GuideController calls it.
-- Switch claimClose (issue 4370): with questTapClaim the next goal only starts after the tap on Claim, and the card with
-- that Claim steps away while a window is open (trackerClear). So a done goal then closes its window also when the next
-- goal is in the same one (Buy Bubble Shampoo then Use it, Bubble Soap then the Second Tub), or the player would stand
-- in an open menu with no arrow and no Claim.
-- Switch shampooFirst (issue 4700): "Buy Bubble Shampoo" never closes the Supplies tab. The next thing to press is Use on
-- the same row, and pressing it closes the tab (GuideController's useNow).
-- Pure, so tests/specs/DoneCloseRules.spec.luau covers it.
local GuideViewRules = require(script.Parent:WaitForChild("GuideViewRules"))
local QuestClaimRules = require(script.Parent:WaitForChild("QuestClaimRules"))
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))

local DoneCloseRules = {}

DoneCloseRules.FLAG = "doneClose"
DoneCloseRules.CLAIM_FLAG = "claimClose"

-- The window to close now that the goal `doneId` is done and `nextId` is the goal after it (nil when not known yet),
-- or nil.
function DoneCloseRules.closes(
	doneId: string?,
	nextId: string?,
	isOn: (flag: string) -> boolean
): string?
	if not isOn(DoneCloseRules.FLAG) or doneId == nil or GuideViewRules.target(doneId) == nil then
		return nil
	end
	if doneId == ShampooGoalRules.BUY_STEP and ShampooGoalRules.firstOn(isOn) then
		return nil -- (shampooFirst) Use comes next, on the same row
	end
	local window = GuideViewRules.go(doneId, isOn).window
	if window == nil then
		return nil
	end
	-- (claimClose) the done goal waits for its Claim, which only shows with the window closed
	local claims = isOn(DoneCloseRules.CLAIM_FLAG) and QuestClaimRules.on(isOn)
	if
		not claims
		and nextId ~= nil
		and nextId ~= doneId
		and GuideViewRules.go(nextId, isOn).window == window
	then
		return nil -- the next goal is in this same window
	end
	return window
end

return table.freeze(DoneCloseRules)
