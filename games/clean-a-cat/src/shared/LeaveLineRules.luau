--!strict
-- LeaveLineRules: the two lines shown above and below Roblox's own leave screen while its menu is open (issue 726,
-- Derek's ask of 2026-11-26), behind the switch leaveLines. Each line says something true for this player right now,
-- or is left out: never a guess, never guilt or a hurry (a young audience). Pure, so
-- tests/specs/LeaveLineRules.spec.luau covers it; UI/LeaveLines draws them and LeaveLinesController feeds them.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local JarRules = require(script.Parent:WaitForChild("JarRules"))

local LeaveLineRules = {}

LeaveLineRules.FLAG = "leaveLines"

-- Switch leaveScreen (issue 1569, Derek 2026-12-03: "what they show with a clean background when people go to leave
-- also should do this"): a clean backdrop behind Roblox's leave screen with this visit's coins on one side and what
-- keeps going while away on the other. Facts only: nothing shown when it would be zero, no bait to stay.
LeaveLineRules.SCREEN_FLAG = "leaveScreen"

-- The coins this visit has earned after the coin count went from `before` to `after`: what was added, never what was
-- spent (a buy lowers the count and earns nothing).
function LeaveLineRules.earned(before: number, after: number): number
	if before ~= before or after ~= after or after <= before then
		return 0
	end
	return math.floor(after - before)
end

-- The big number for this visit, "+820", or nil when nothing was earned.
function LeaveLineRules.visitText(coins: number): string?
	if coins ~= coins or coins < 1 then
		return nil
	end
	local whole = tostring(math.floor(coins))
	local grouped = string.gsub(string.reverse(whole), "(%d%d%d)", "%1,")
	local out = string.reverse(grouped)
	if string.sub(out, 1, 1) == "," then
		out = string.sub(out, 2)
	end
	return "+" .. out
end

-- What fills while away: "Tip jar: up to +240", or nil with no helpers or no jar.
function LeaveLineRules.awayText(
	workers: number,
	hours: number,
	times: number,
	jar: boolean
): string?
	if not jar or workers < 1 then
		return nil
	end
	local most = JarRules.cap(workers, hours, times)
	if most < 1 then
		return nil
	end
	local text = LeaveLineRules.visitText(most) :: string
	return `Tip jar: up to {text}`
end

export type State = {
	helpers: boolean, -- a helper is hired (any WorkerLevel_<id>)
	jar: boolean, -- the tip jar fills while away (switch tipJar, with workers)
	checkin: boolean, -- the check in card is on (switch checkinCard)
	ready: number?, -- the check in day waiting to be taken now (CheckinReady), nil when none
	days: number, -- check in days already taken (CheckinDays)
	plus: boolean?, -- Design's new check in rewards are in play (switch checkinPlus, issue 1286)
	best: boolean?, -- and the newest list (switch checkinBest, issue 1937)
	week: number?, -- their week count (CheckinWeek), 1 when nil
}

-- The top line, about what happens while the player is away, or nil.
function LeaveLineRules.top(state: State): string?
	if state.helpers and state.jar then
		return "Your helpers fill the tip jar while you're away!"
	end
	return nil
end

-- The bottom line, about the next visit, or nil.
function LeaveLineRules.bottom(state: State, isOn: ((flag: string) -> boolean)?): string?
	if not state.checkin then
		return nil
	end
	if state.ready ~= nil then
		return "Your check in gift is waiting in Gifts!"
	end
	local days = if state.days == state.days then math.floor(state.days) else 0
	if days < 1 then
		return nil -- nothing taken yet: the first gift comes after a few minutes of play, not tomorrow
	end
	local nextDay = CheckinRules.nextDay({ days = days, lastDay = 0 })
	local reward = CheckinRules.rewards(state.plus == true, state.best)[nextDay]
	if reward == nil then
		return nil
	end
	local what = if state.plus
		then CheckinRules.textFor(reward, state.week or 1, isOn)
		else CheckinRules.nameOf(reward, isOn)
	return `Come back tomorrow for day {nextDay}: {what}!`
end

return LeaveLineRules
