--!strict
-- DoneCloseRules: a goal done by one tap in a window closes that window (switch doneClose; Derek 2026-12-21: "for
-- steps like upgrade brush that doesn't need another thing clicked in menu after goal after its clicked upgrade just
-- auto close menu so that they can see the goal finishing and next step immediately"). The goals whose Go leads to a
-- button inside a window (GuideViewRules.target: a tool upgrade, a build, a hire, a level, a helper's pet) close that
-- window the moment the goal is done, unless the next goal is done in the same window. GuideController calls it.
-- Pure, so tests/specs/DoneCloseRules.spec.luau covers it.
local GuideViewRules = require(script.Parent:WaitForChild("GuideViewRules"))

local DoneCloseRules = {}

DoneCloseRules.FLAG = "doneClose"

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
	local window = GuideViewRules.go(doneId, isOn).window
	if window == nil then
		return nil
	end
	if nextId ~= nil and nextId ~= doneId and GuideViewRules.go(nextId, isOn).window == window then
		return nil -- the next goal is in this same window
	end
	return window
end

return table.freeze(DoneCloseRules)
