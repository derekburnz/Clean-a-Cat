--!strict
-- DayViewRules: what the day events line and its card say (issue 1576; Design's tuning section 18, event.line and
-- event.drop), behind DayRules.FLAG (dayEvents), off by default. Gameplay's DayRules picks the event and mirrors it
-- into ReplicatedStorage attributes; this turns those into words and a picture for UI/DayBanner. Pure, so
-- tests/specs/DayViewRules.spec.luau covers it.
--
--   DayViewRules.picture(id)          the event's picture (an Icons name), so a child who cannot read knows it
--   DayViewRules.left(seconds)        "2h 14m", "41m"; never below "1m"
--   DayViewRules.line(state, now)     the line's words and picture now: the running event and its time left, and
--                                     every SWAP_SECONDS the next one instead; in a gap "Next event in 41m"
--   DayViewRules.clock(hour, minute)  "4:00 PM" from a 24 hour time (the player's own, from os.date)

local DayRules = require(script.Parent:WaitForChild("DayRules"))

local DayViewRules = {}

DayViewRules.SWAP_SECONDS = 6 -- the line shows the running event, then the next, each for this long
DayViewRules.GAP_PICTURE = "Star" -- the line's picture in a gap, when no event runs

local PICTURES: { [string]: string } = {
	LuckyDay = "Sparkle",
	BigTips = "Coins",
	QuickWash = "ShopGoldenSponge",
	BowDay = "Bow",
}
DayViewRules.PICTURES = table.freeze(PICTURES)

export type State = { event: string?, ends: number?, next: string?, nextAt: number? }

function DayViewRules.picture(id: unknown): string?
	local known = DayRules.clean(id)
	return if known then PICTURES[known] else nil
end

function DayViewRules.left(seconds: number): string
	local minutes = math.max(1, math.ceil(seconds / 60))
	local hours = math.floor(minutes / 60)
	local rest = minutes - hours * 60
	if hours > 0 then
		return `{hours}h {rest}m`
	end
	return `{rest}m`
end

-- The line's words and picture at `now` (Workspace:GetServerTimeNow() seconds), or nil when there is nothing to show.
function DayViewRules.line(state: State, now: number): (string?, string?)
	local running = DayRules.get(state.event)
	local coming = DayRules.get(state.next)
	local ends, nextAt = state.ends, state.nextAt
	local second = math.floor(now / DayViewRules.SWAP_SECONDS) % 2 == 1
	if running and ends then
		if second and coming and nextAt then
			return `Next: {coming.name} in {DayViewRules.left(nextAt - now)}`, PICTURES[coming.id]
		end
		return `{running.name} {DayViewRules.left(ends - now)} left`, PICTURES[running.id]
	end
	if nextAt then
		return `Next event in {DayViewRules.left(nextAt - now)}`, DayViewRules.GAP_PICTURE
	end
	return nil, nil
end

function DayViewRules.clock(hour: number, minute: number): string
	local half = if hour >= 12 then "PM" else "AM"
	local shown = hour % 12
	if shown == 0 then
		shown = 12
	end
	return string.format("%d:%02d %s", shown, minute, half)
end

return DayViewRules
