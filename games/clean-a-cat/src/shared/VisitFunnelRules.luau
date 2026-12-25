--!strict
-- VisitFunnelRules (switch visitFunnel, issue 4532; Derek, 2026-12-25: "also make a funnel for time checking when
-- players leave 1,2,3,4,5,6,7,8,9,10,15,20,30,1h for time"): the funnel visit_v1, one run per visit. Step 1 is the save
-- loading, then one step for each minute mark of that visit, so the drop before a step is the players who left in that
-- stretch. VisitFunnelService sends it.
--
-- playtime_v3 stays beside it: that one runs once per brand new save and adds up all its visits, so it says how long a
-- player plays in all, not when they leave.
--
-- A changed list of marks needs a new funnel name (visit_v2) once this one has sent on live.
-- Pure, so tests/specs/VisitFunnelRules.spec.luau covers it.
local VisitFunnelRules = {}

VisitFunnelRules.FLAG = "visitFunnel"
VisitFunnelRules.FUNNEL = "visit_v1"
VisitFunnelRules.MINUTES =
	table.freeze({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 20, 30, 60 }) :: { number }

-- The step names by number: joined, then stayed_1m to stayed_30m and stayed_1h.
local steps: { string } = { "joined" }
for _, minutes in VisitFunnelRules.MINUTES do
	table.insert(steps, if minutes < 60 then `stayed_{minutes}m` else `stayed_{minutes // 60}h`)
end
VisitFunnelRules.STEPS = table.freeze(steps) :: { string }

-- The steps to send now, in order. `logged` is the last step this visit sent (0 before joined) and `seconds` how long
-- the visit has lasted. A visit already past its first mark never starts the funnel: when the switch goes on, only the
-- players who had not left yet would be in it, and it would read as if nobody leaves early.
function VisitFunnelRules.due(logged: number, seconds: number): { number }
	local due: { number } = {}
	if logged < 1 then
		if seconds >= VisitFunnelRules.MINUTES[1] * 60 then
			return due
		end
		table.insert(due, 1)
	end
	for index, minutes in VisitFunnelRules.MINUTES do
		local step = index + 1
		if seconds < minutes * 60 then
			break
		end
		if step > logged then
			table.insert(due, step)
		end
	end
	return due
end

return table.freeze(VisitFunnelRules)
