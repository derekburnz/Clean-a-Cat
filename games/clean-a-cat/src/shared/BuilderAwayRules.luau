--!strict
-- BuilderAwayRules: the builder only stands by the builder board while there is work (switch builderAway, issue 2493;
-- Derek, 2026-12-09: "don't have builder idly there if nothing is building").
--
-- The server (StationService) draws the builder and his toolbox when `step` says shown. He is shown while a build or
-- an upgrade runs (save.builds; tub, counter and spa tier ups are builds too) or waits for the player's tap
-- (save.readyBuilds, switch buildTrack). When the last one ends he stays STAY seconds more, so the finish moment
-- (Effects/BuildMoment) still finds him to copy, then the plot is drawn again without him. With the switch off he is
-- always there, as before. Pure, so tests/specs/BuilderAwayRules.spec.luau covers it.
--
--   BuilderAwayRules.busy(builds, readyBuilds) -> boolean     any build running or waiting for its tap
--   BuilderAwayRules.step(on, busy, last, now) -> (boolean, State)
--                                                             whether he is shown now, and the state to keep for the
--                                                             next draw of that plot (`last` nil on the first draw)

local BuildReadyRules = require(script.Parent:WaitForChild("BuildReadyRules"))
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))

local BuilderAwayRules = {}

BuilderAwayRules.FLAG = "builderAway"
BuilderAwayRules.STAY = 6 -- seconds he stays after the last build ends (the drop finish moment is about 4.5)

export type State = {
	busy: boolean,
	stayUntil: number, -- os.clock() until which he stays though nothing builds; 0 when no stay is running
}

function BuilderAwayRules.busy(builds: unknown, readyBuilds: unknown): boolean
	return next(BuildRules.cleanBuilds(builds)) ~= nil
		or next(BuildReadyRules.clean(readyBuilds)) ~= nil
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
