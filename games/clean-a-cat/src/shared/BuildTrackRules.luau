--!strict
-- BuildTrackRules: the build tracker on the left of the HUD (issue 1511, Derek 2026-12-02: "remove this bubble hovering
-- above head just make it a quick pop up like started building and show an ongoing time / building on the left side
-- of screen below menu's and when its completed just highlight it green to be ready to complete and have the person
-- click it to finish building"), behind the switch buildTrack, off by default.
--
-- One small pill per running build: its picture, its name (shortened when long) and the time left. When the time is
-- up the pill turns green and says "Tap to finish"; the player taps it (nothing finishes or opens by itself). Where
-- two pills do not fit they fold into one, "2 builds", with the soonest time. Pure, so
-- tests/specs/BuildTrackRules.spec.luau covers it; UI/HUD/BuildTracker draws it and BuildWindowController feeds it.
--
-- The server half (Gameplay-Engineer, issue 1511): with the switch on, a build whose time is up leaves the running
-- builds (its slot is free at once) and waits in the Builds remote's fifth value, `ready` (item ids, first ready
-- first), for a validated tap on COLLECT_REMOTE with that id. Until that remote exists, a ready pill's tap opens the
-- Build window instead.
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))
local BuildViewRules = require(script.Parent:WaitForChild("BuildViewRules"))
local TierClearRules = require(script.Parent:WaitForChild("TierClearRules"))

local BuildTrackRules = {}

BuildTrackRules.FLAG = "buildTrack"
BuildTrackRules.COLLECT_REMOTE = "RequestCollectBuild" -- (itemId: string, the ready build's item) Gameplay-Engineer's half of issue 1511
BuildTrackRules.NAME_MAX = 14 -- characters of a build's name on a pill before it is shortened
BuildTrackRules.READY_SAY = "Tap to finish"

export type Pill = {
	slot: string, -- the build slot (BuildRules.SLOTS)
	key: string, -- what a tap names: the slot for a running build, the item id for a ready one (COLLECT_REMOTE)
	item: string, -- the BuildRules id
	name: string, -- shortened to NAME_MAX
	icon: string, -- an Icons name
	endsAt: number,
	ready: boolean,
	say: string, -- "2m 10s" while it runs, READY_SAY once it is done
	count: number?, -- set on a folded pill: how many builds it stands for
	done: number, -- (buildProgress) the share built, 0 to 1 (1 once ready)
	total: number?, -- (buildProgress) the build's whole time in seconds while it runs; nil once ready
}

-- (switch buildProgress, issue 2609) The share of a build done with `left` of `total` seconds to go, 0 to 1. A build
-- started under a longer time than the item has now (a switch changed under it) starts at 0, never below.
function BuildTrackRules.done(left: number, total: number): number
	if total ~= total or left ~= left or total <= 0 then
		return 1
	end
	return math.clamp(1 - left / total, 0, 1)
end

type IsOn = (flag: string) -> boolean

-- (switch levelEvery, issue 3706; live bug hunt 2026-12-20: the running build's pill read "Spa Tier 2" where the Build
-- window says "Spa Level 2") a pill names a spa tier up with the Level word, as tierClear does in the Build window
local function nameOf(name: string, isOn: IsOn?): string
	if isOn and isOn(TierClearRules.EVERY_FLAG) then
		return TierClearRules.level(name)
	end
	return name
end

-- A build's name cut to `max` characters at a word break where one is near, with "…" when cut.
function BuildTrackRules.shortName(name: string, max: number?): string
	local limit = max or BuildTrackRules.NAME_MAX
	if utf8.len(name) == nil or (utf8.len(name) :: number) <= limit then
		return name
	end
	local cut = string.sub(name, 1, limit)
	if string.sub(name, limit + 1, limit + 1) ~= " " then
		-- the cut lands inside a word: step back to the last word break when it keeps over half the name
		local space = string.find(cut, " [^ ]*$")
		cut = if space and space > limit // 2
			then string.sub(cut, 1, space - 1)
			else string.sub(cut, 1, limit - 1)
	end
	return cut .. "…"
end

-- The time left on a pill: seconds as well under ten minutes ("2m 10s", "45s"), else BuildViewRules.time ("1h 30m").
function BuildTrackRules.left(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	if s >= 600 then
		return BuildViewRules.time(s)
	elseif s >= 60 then
		local rest = s % 60
		return if rest > 0 then `{s // 60}m {rest}s` else `{s // 60}m`
	end
	return `{s}s`
end

-- The pills: first the builds waiting for a tap, `ready` (item ids, first ready first, from the server), then the
-- running builds `builds` (BuildRules.cleanBuilds) at the server's time `now`, soonest first. A running build whose
-- time is up but that the server has not moved yet shows as ready too.
function BuildTrackRules.pills(
	builds: { [string]: BuildRules.Build },
	now: number,
	isOn: IsOn?,
	ready: { string }?
): { Pill }
	if BuildRules.allNow(isOn) then
		return {} -- (buildInstant, issue 4734) builds take no time: no pill, no bar and nothing to finish, anywhere
	end
	local waiting: { Pill } = {}
	local readyIds: { string } = ready or {}
	for index, id in readyIds do
		local item = BuildRules.item(id, isOn)
		if item then
			table.insert(waiting, {
				slot = item.slot,
				key = id,
				item = id,
				name = BuildTrackRules.shortName(nameOf(item.name, isOn)),
				icon = BuildViewRules.buildIcon(id),
				endsAt = index - 1e9, -- first ready first, ahead of every running build
				ready = true,
				say = BuildTrackRules.READY_SAY,
				done = 1,
			})
		end
	end
	local out: { Pill } = {}
	for slot, running in builds do
		local item = BuildRules.item(running.item, isOn)
		if item then
			local ready = running.endsAt <= now
			table.insert(out, {
				slot = slot,
				key = if ready then running.item else slot,
				item = running.item,
				name = BuildTrackRules.shortName(nameOf(item.name, isOn)),
				icon = BuildViewRules.buildIcon(running.item),
				endsAt = running.endsAt,
				ready = ready,
				say = if ready
					then BuildTrackRules.READY_SAY
					else BuildTrackRules.left(running.endsAt - now),
				done = if ready
					then 1
					else BuildTrackRules.done(running.endsAt - now, item.seconds),
				total = if ready then nil else item.seconds,
			})
		end
	end
	table.sort(out, function(a: Pill, b: Pill): boolean
		if a.endsAt ~= b.endsAt then
			return a.endsAt < b.endsAt
		end
		return a.slot < b.slot
	end)
	for index, pill in waiting do
		table.insert(out, index, pill)
	end
	return out
end

-- `pills` when `room` pills fit, else one pill for them all: the soonest build's picture and slot, "N builds" and the
-- soonest time (or READY_SAY when any is ready, since the first tap finishes that one).
function BuildTrackRules.fold(pills: { Pill }, room: number): { Pill }
	if #pills <= math.max(1, room) then
		return pills
	end
	local first = pills[1]
	return {
		{
			slot = first.slot,
			key = first.key,
			item = first.item,
			name = `{#pills} builds`,
			icon = first.icon,
			endsAt = first.endsAt,
			ready = first.ready,
			say = first.say,
			count = #pills,
			done = first.done,
			total = first.total,
		},
	}
end

return table.freeze(BuildTrackRules)
