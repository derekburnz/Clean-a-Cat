--!strict
-- BuildWaitRules (switch buildWait, issue 4590): do players leave while a build is running, and which build? Derek on
-- 2026-12-25: "checks if players leave while waiting for a construction, and if so, which construction, just to see if
-- that's something holding them back". A custom event, not a funnel: Roblox takes ten funnels a day and all are in use.
--
--   build_wait   one event for each build a player waited on in a visit, sent as that wait ends. Value: the seconds
--                waited in this visit. Field 1 the build (word), field 2 how it ended (ENDS), field 3 first_ or later_
--                (the save's first session or not) and the time still on the timer (BANDS).
--
-- Players leave with nothing building too, so that time is a wait as well, on the build "none": it starts once the save
-- has started its first build and ends as the next one starts ("started") or the player leaves. `left` divided by the
-- summed seconds is how fast players leave, on a build and on "none", and only a build above "none" holds them back.
--
-- Pure, so tests/specs/BuildWaitRules.spec.luau covers it; BuildWaitService keeps the waits and sends.
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))

local BuildWaitRules = {}

BuildWaitRules.FLAG = "buildWait"
BuildWaitRules.EVENT = "build_wait"
BuildWaitRules.NONE = "none"

BuildWaitRules.ENDS = table.freeze({
	waited = "waited", -- the timer ran out with the player in the game
	skipped = "skipped", -- finished early (Finish now, a saved one, the group's hotel skip)
	left = "left", -- the player left with it running
	closed = "server_close", -- the server shut down: not the player's choice
	started = "started", -- "none" only: the next build began
})

BuildWaitRules.BANDS = table.freeze({
	{ upTo = 15, name = "0_15s" },
	{ upTo = 60, name = "15_60s" },
	{ upTo = 5 * 60, name = "1_5m" },
	{ upTo = 30 * 60, name = "5_30m" },
	{ upTo = 2 * 3600, name = "30m_2h" },
	{ upTo = math.huge, name = "2h_up" },
})

export type Wait = {
	since: number, -- os.clock() as it began in this visit
	endsAt: number?, -- os.time() its timer runs out; nil for "none"
}
export type Waits = { [string]: Wait } -- by build id, or NONE
export type Ended = { id: string, how: string, seconds: number, timeLeft: number? }

-- A build id as the word sent, in the shape of our step names: SecondTub is second_tub, TubLook1 is tub_look1.
function BuildWaitRules.word(id: string): string
	local word = id:gsub("(%l)(%u)", "%1_%2")
	return string.lower(word)
end

-- Whether the save has started a build before: only then is time with nothing building worth comparing with.
function BuildWaitRules.begun(save: { [string]: any }): boolean
	for _, key in { "stations", "builds", "readyBuilds" } do
		local value = save[key]
		if type(value) == "table" and next(value) ~= nil then
			return true
		end
	end
	return false
end

local function over(id: string, wait: Wait, how: string, clock: number, now: number): Ended
	local endsAt = wait.endsAt
	return {
		id = id,
		how = how,
		seconds = math.max(0, math.floor(clock - wait.since + 0.5)),
		timeLeft = if endsAt then math.max(0, endsAt - now) else nil,
	}
end

-- Brings `waits` in line with the builds that run at `now` (os.time(); `clock` is os.clock()) and returns the waits that
-- ended. A build whose time is up is over, tapped or not: waiting for the tap is not waiting for the build.
function BuildWaitRules.follow(
	waits: Waits,
	builds: { [string]: BuildRules.Build },
	begun: boolean,
	clock: number,
	now: number
): { Ended }
	local running: { [string]: number } = {}
	for _, build in builds do
		if build.endsAt > now then
			running[build.item] = build.endsAt
		end
	end
	local ended: { Ended } = {}
	for id, wait in waits do
		local endsAt = wait.endsAt
		if endsAt == nil then
			if next(running) ~= nil then
				table.insert(ended, over(id, wait, BuildWaitRules.ENDS.started, clock, now))
				waits[id] = nil
			end
		elseif running[id] == nil then
			local how = if now >= endsAt
				then BuildWaitRules.ENDS.waited
				else BuildWaitRules.ENDS.skipped
			table.insert(ended, over(id, wait, how, clock, now))
			waits[id] = nil
		end
	end
	for id, endsAt in running do
		local wait: Wait? = waits[id]
		if wait then
			wait.endsAt = endsAt -- a build day or a quick build moves it
		else
			waits[id] = { since = clock, endsAt = endsAt }
		end
	end
	if next(running) == nil and begun and waits[BuildWaitRules.NONE] == nil then
		waits[BuildWaitRules.NONE] = { since = clock }
	end
	return ended
end

-- Every wait still open as the player leaves; `closing` when the server is shutting down.
function BuildWaitRules.leave(waits: Waits, closing: boolean, clock: number, now: number): { Ended }
	local how = if closing then BuildWaitRules.ENDS.closed else BuildWaitRules.ENDS.left
	local ended: { Ended } = {}
	for id, wait in waits do
		table.insert(ended, over(id, wait, how, clock, now))
	end
	return ended
end

local function band(timeLeft: number?): string
	if timeLeft == nil then
		return "none"
	end
	for _, one in BuildWaitRules.BANDS do
		if timeLeft < one.upTo then
			return one.name
		end
	end
	return "2h_up"
end

-- The event of an ended wait: its value and fields. `first`: the save's first session.
function BuildWaitRules.event(ended: Ended, first: boolean): (number, { string })
	local left = if ended.how == BuildWaitRules.ENDS.waited then "done" else band(ended.timeLeft)
	return ended.seconds,
		{
			BuildWaitRules.word(ended.id),
			ended.how,
			`{if first then "first" else "later"}_{left}`,
		}
end

return table.freeze(BuildWaitRules)
