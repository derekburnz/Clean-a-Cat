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
--
-- With the switch dayTheme as well (THEME_FLAG, issue 1736; Derek 2026-12-04: "don't have it flash between days ...
-- then switch to 5 minutes until next event (don't show what it is so it makes people stay to see)"):
--   DayViewRules.steady(state, now)   the line's words and picture with no swap: the running event and its time
--                                     left, or in a gap "Next event in 4m" with the surprise picture and no name
--   DayViewRules.soon(seconds)        like left, but "42s" in the last minute
--   DayViewRules.started(was, now)    the id of an event that has just started (was another or none), else nil
--
-- With the switch eventIcons as well (SHORT_FLAG, issue 2336; Derek 2026-12-08: "too much text on some of the
-- events, like Speedy Day Build event. 15 minutes left is just a long banner ... just like a symbol and go like
-- Speedy Day, and then if someone clicks into it, have explain more"):
--   DayViewRules.short(state)         the line's words and picture: the picture and a short name only ("Speedy
--                                     Day"), no time; in a gap the present and "Soon". The time left is on the card
--
-- With the switch eventTimeLeft as well (TIME_FLAG, issue 2572; Derek 2026-12-09: "make sure the things like the
-- "big tips" is clear that its a day/event going on its hard to tell maybe add a small timer/time left on it"):
--   DayViewRules.timeLeft(state, now) the small countdown under the short name: "2h 14m left", "42s left" in the
--                                     last minute, "in 4m" in a gap. Honest: the server's own end time, nothing else
--   DayViewRules.kicker(state)        the card's small line over the name: "Today's event", or "Coming soon" in a gap

-- With the switch dayStart as well (START_FLAG, issue 3948; Derek 2026-12-22: "a little quick banner middle top of
-- screen when new event starts"):
--   DayViewRules.hello(id)            the start banner's title, few words of what it does and picture, nil for no event

local DayRules = require(script.Parent:WaitForChild("DayRules"))

local DayViewRules = {}

DayViewRules.SWAP_SECONDS = 6 -- the line shows the running event, then the next, each for this long
DayViewRules.GAP_PICTURE = "Star" -- the line's picture in a gap, when no event runs
DayViewRules.THEME_FLAG = "dayTheme"
DayViewRules.SURPRISE_PICTURE = "Gift" -- (dayTheme) the gap's picture: a wrapped present, the next event unsaid

DayViewRules.SHORT_FLAG = "eventIcons"
DayViewRules.SOON = "Soon" -- (eventIcons) the gap's word beside the present

DayViewRules.TIME_FLAG = "eventTimeLeft"
DayViewRules.START_FLAG = "dayStart"
-- (dayStart) a banner held back by a wash or a window still shows this long after the start, then never
DayViewRules.START_WAIT_SECONDS = 180
-- (cameraThruDay, issue below) the open card has no full-screen catcher button, so a right drag still turns the camera
DayViewRules.CAMERA_FLAG = "cameraThruDay"
DayViewRules.KICKER = "Today's event" -- (eventTimeLeft) over the card's name while an event runs
DayViewRules.KICKER_GAP = "Coming soon" -- (eventTimeLeft) over the card's name in a gap

-- (eventIcons) each event's short name on the HUD line; the card keeps the full name
local SHORT: { [string]: string } = {
	LuckyDay = "Lucky Day",
	BigTips = "Big Tips",
	QuickWash = "Quick Wash",
	BowDay = "Bow Day",
	BuildDay = "Speedy Day",
}
DayViewRules.SHORT = table.freeze(SHORT)

local PICTURES: { [string]: string } = {
	LuckyDay = "Sparkle",
	BigTips = "Coins",
	QuickWash = "ShopGoldenSponge",
	BowDay = "Bow",
	BuildDay = "Build", -- (buildDay, issue 1994) the hammer
}
DayViewRules.PICTURES = table.freeze(PICTURES)

-- (dayStart) what each event does in a few words, read in the banner's few seconds; the card has the full line
local HELLO: { [string]: string } = {
	LuckyDay = `{DayRules.LUCKY_TIMES}x rare cats`,
	BigTips = "Bigger hand wash tips",
	QuickWash = "You wash faster",
	BowDay = `Bows pay {DayRules.BOW_TIMES}x`,
	BuildDay = `Builds go {DayRules.BUILD_TIMES}x faster`,
}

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

function DayViewRules.soon(seconds: number): string
	if seconds < 60 then
		return `{math.max(1, math.ceil(seconds))}s`
	end
	return DayViewRules.left(seconds)
end

-- (dayTheme) The line's words and picture at `now`, the same every second: no swap to the next event, and in a gap
-- the next event's name is not said (a gentle surprise; nothing is sold with it).
function DayViewRules.steady(state: State, now: number): (string?, string?)
	local running = DayRules.get(state.event)
	if running and state.ends then
		return `{running.name} {DayViewRules.soon(state.ends - now)} left`, PICTURES[running.id]
	end
	if state.nextAt then
		return `Next event in {DayViewRules.soon(state.nextAt - now)}`,
			DayViewRules.SURPRISE_PICTURE
	end
	return nil, nil
end

-- (eventIcons) The line's words and picture: a short name and the picture, no time (the card has it). In a gap the
-- present and "Soon", the next event unsaid as with dayTheme.
function DayViewRules.short(state: State): (string?, string?)
	local running = DayRules.get(state.event)
	if running and state.ends then
		return SHORT[running.id] or running.name, PICTURES[running.id]
	end
	if state.nextAt then
		return DayViewRules.SOON, DayViewRules.SURPRISE_PICTURE
	end
	return nil, nil
end

-- (eventTimeLeft) The countdown under the short name at `now`, or nil when there is nothing to show: the running
-- event's time left, or in a gap the time until the next one starts (its name still unsaid).
function DayViewRules.timeLeft(state: State, now: number): string?
	local running = DayRules.get(state.event)
	if running and state.ends then
		return `{DayViewRules.soon(state.ends - now)} left`
	end
	if state.nextAt then
		return `in {DayViewRules.soon(state.nextAt - now)}`
	end
	return nil
end

-- (eventTimeLeft) The card's small line over the name.
function DayViewRules.kicker(state: State): string?
	if DayRules.get(state.event) and state.ends then
		return DayViewRules.KICKER
	end
	if state.nextAt then
		return DayViewRules.KICKER_GAP
	end
	return nil
end

-- (dayTheme) The event that has just started when the running event changed from `was` to `now`, or nil: a gap,
-- the same event, or an unknown id starts nothing.
function DayViewRules.started(was: unknown, now: unknown): string?
	local known = DayRules.clean(now)
	if known and known ~= DayRules.clean(was) then
		return known
	end
	return nil
end

-- (dayStart) The start banner's title, words and picture for an event; nil for an unknown id.
function DayViewRules.hello(id: unknown): (string?, string?, string?)
	local entry = DayRules.get(id)
	if entry == nil then
		return nil, nil, nil
	end
	return `{SHORT[entry.id] or entry.name} started!`,
		HELLO[entry.id] or entry.says,
		PICTURES[entry.id]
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
