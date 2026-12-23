--!strict
-- BuilderAwayRules: the builder only stands by the builder board while there is work (switch builderAway, issue 2493;
-- Derek, 2026-12-09: "don't have builder idly there if nothing is building").
--
-- The server (StationService) draws the builder and his toolbox when `step` says shown. He is shown while he has a
-- build: the station slot's build (stations and upgrades: tub, counter and spa tier ups are builds too), or under
-- tubBuilds whatever runs; the same test as his Building mark (issue 2575: shown for a room build he was not on, or
-- for a build waiting for its tap, he stood idle). When it ends he stays STAY seconds more, so the finish moment
-- (Effects/BuildMoment) still finds him to copy; the client hides him in that time (Effects/BuilderPuff walks his copy
-- home and puffs it out). Then the plot is drawn again without him. With the switch off he is always there, as
-- before. Pure, so tests/specs/BuilderAwayRules.spec.luau covers it.
--
--   BuilderAwayRules.busy(builds, tubsOn) -> boolean          he has a build: the station slot's, or any under tubBuilds
--   BuilderAwayRules.step(on, busy, last, now) -> (boolean, State)
--                                                             whether he is shown now, and the state to keep for the
--                                                             next draw of that plot (`last` nil on the first draw)

local BuildRules = require(script.Parent:WaitForChild("BuildRules"))

local BuilderAwayRules = {}

BuilderAwayRules.FLAG = "builderAway"
BuilderAwayRules.STAY = 6 -- seconds he stays after the last build ends (the drop finish moment is about 4.5)

export type State = {
	busy: boolean,
	stayUntil: number, -- os.clock() until which he stays though nothing builds; 0 when no stay is running
}

function BuilderAwayRules.busy(builds: unknown, tubsOn: boolean): boolean
	local running = BuildRules.cleanBuilds(builds)
	-- (anyTwoBuilds) the Second Builder's build keeps him busy too
	return running[BuildRules.ITEMS.BrushTable.slot] ~= nil
		or running[BuildRules.EXTRA] ~= nil
		or (tubsOn and running.room ~= nil)
end

function BuilderAwayRules.step(
	on: boolean,
	busy: boolean,
	last: State?,
	now: number
): (boolean, State)
	if not on or busy then
		return true, { busy = busy, stayUntil = 0 }
	end
	if last and last.busy then
		-- the last build just ended: he stays a moment for the finish
		return true, { busy = false, stayUntil = now + BuilderAwayRules.STAY }
	end
	if last and now < last.stayUntil then
		return true, { busy = false, stayUntil = last.stayUntil }
	end
	return false, { busy = false, stayUntil = 0 }
end

return table.freeze(BuilderAwayRules)
