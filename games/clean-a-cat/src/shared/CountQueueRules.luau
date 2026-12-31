--!strict
-- CountQueueRules (switch countQueue, issue 5415): how many counts the server may still send to Roblox. Roblox takes 120
-- a minute from a server and 20 more for each player in it, funnel steps, events and coins together, and refuses the
-- rest with "AnalyticsService: You have sent too many events". Telemetry keeps the queue.
-- Pure, so tests/specs/CountQueueRules.spec.luau covers it.
local CountQueueRules = {}

CountQueueRules.FLAG = "countQueue"
CountQueueRules.WINDOW = 60 -- seconds Roblox counts over
CountQueueRules.TICK = 0.5 -- seconds between looks at the queue
CountQueueRules.SHARE = 0.8 -- of Roblox's limit, for players who are here
CountQueueRules.LEAVE_SHARE = 1 -- for one who leaves: all of theirs is sent, and what is past this is counted as LOST
CountQueueRules.MAX_WAITING = 2000 -- counts held; past it the oldest one that is no funnel step goes
CountQueueRules.LOST = "counts_lost" -- (EventTallyRules) one for each count Roblox may have refused

-- Events only the game itself still listens to (badges, profiles): nobody reads them at Roblox, so they are not sent.
local unread: { [string]: boolean } = {
	achievement_ready = true,
	hidden_mark = true,
	supply_used = true,
	wash_stars = true,
}
CountQueueRules.UNREAD = table.freeze(unread)

-- How a visit ended: made as the player leaves, a few each, and never made to wait behind what else they did.
local atOnce: { [string]: boolean } = {
	build_wait = true,
	leave_where = true,
	quit_point = true,
	quit_when = true,
	return_who = true,
	session_end = true,
}
CountQueueRules.AT_ONCE = table.freeze(atOnce)

function CountQueueRules.limit(players: number): number
	return 120 + 20 * players
end

-- How many more may go out now. `times` holds when each count of the last minute was sent, oldest first; older ones are
-- taken out of it.
function CountQueueRules.room(
	times: { number },
	now: number,
	players: number,
	leaving: boolean
): number
	while times[1] ~= nil and now - times[1] >= CountQueueRules.WINDOW do
		table.remove(times, 1)
	end
	local share = if leaving then CountQueueRules.LEAVE_SHARE else CountQueueRules.SHARE
	return math.max(0, math.floor(CountQueueRules.limit(players) * share) - #times)
end

return table.freeze(CountQueueRules)
