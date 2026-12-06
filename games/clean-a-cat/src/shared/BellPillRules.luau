--!strict
-- BellPillRules: the long build bell on a build's pill in the Build window (switch pillBell, issue 1837). Follow-up to
-- issue 1756 (Derek, 2026-12-04: "remove this random builds billboard its not needed"): with the Builds board gone
-- (spaTidy) its bell prompt "Tell me when it's done" went too, so the bell moves to the pinned pill.
--
-- With the switch on (and longBuildOffer and buildPin, which make the notification and the pill): the pill of the
-- long build that finishes last (an hour or more, NotifyRules.isLong: the one the server's message is for) has a
-- small bell button beside it, only for a player Roblox says can be asked. Only the player's own tap opens Roblox's
-- opt-in prompt, once a build; the bell then goes. A player Roblox would not ask (under 13, or already opted in)
-- sees no bell: the pill's own countdown already says when it is done. The Builds board's bell stands down while
-- this is on, so one place asks and one place reports (ReportOptIn, the same reports as before).
-- Pure, so tests/specs/BellPillRules.spec.luau covers it.
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))
local NotifyRules = require(script.Parent:WaitForChild("NotifyRules"))

local BellPillRules = {}

BellPillRules.FLAG = "pillBell"
BellPillRules.OFFER_FLAG = "longBuildOffer"
BellPillRules.PIN_FLAG = "buildPin"
BellPillRules.ICON = "Bell" -- an Icons name
BellPillRules.SAYS = "Tell me when it's done" -- what the picture button says to a screen reader

type IsOn = (flag: string) -> boolean

-- True when the bell is on the pill and the Builds board's bell stands down.
function BellPillRules.active(isOn: IsOn): boolean
	return isOn(BellPillRules.FLAG)
		and isOn(BellPillRules.OFFER_FLAG)
		and isOn(BellPillRules.PIN_FLAG)
end

-- The slot of the running long build that finishes last at `now`, or nil with none. Two that end together: the
-- slot that sorts first, so the bell never jumps between them.
function BellPillRules.pick(builds: { [string]: BuildRules.Build }, now: number): string?
	local found: string? = nil
	local last = 0
	for slot, build in builds do
		if NotifyRules.isLong(build.item) and build.endsAt > now then
			local current = found
			if
				current == nil
				or build.endsAt > last
				or (build.endsAt == last and slot < current)
			then
				found, last = slot, build.endsAt
			end
		end
	end
	return found
end

-- What marks one build in `asked`: its slot and end time, so a later build in the same slot is asked afresh.
function BellPillRules.key(slot: string, build: BuildRules.Build): string
	return `{slot}:{build.endsAt}`
end

-- The slot whose pill wears the bell, or nil: the switches on, Roblox would show this player the prompt (`canAsk`,
-- nil while not known yet), a long build running and its bell not tapped before (`asked`, by `key`).
function BellPillRules.slot(
	builds: { [string]: BuildRules.Build },
	now: number,
	canAsk: boolean?,
	asked: { [string]: boolean },
	isOn: IsOn
): string?
	if not BellPillRules.active(isOn) or canAsk ~= true then
		return nil
	end
	local slot = BellPillRules.pick(builds, now)
	if slot == nil or asked[BellPillRules.key(slot, builds[slot])] then
		return nil
	end
	return slot
end

return table.freeze(BellPillRules)
