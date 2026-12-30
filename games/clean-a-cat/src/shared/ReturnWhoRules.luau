--!strict
-- ReturnWhoRules (switch returnWho, issue 5300): which new players come back the next day. return_v2 cannot tell: it
-- counts a player who joined today as one who did not come back. ReturnWhoService sends the custom event return_who, and
-- our own counts keep it (EventTallyRules). No name or id, every field a fixed short word:
--
--   field 1  first_day   a new save's first day is over for now: the player left
--            taken_back  they came again the same day and left with other words: the count before goes away again
--            next_day    they came back the next day, once
--   field 2  the first day in words (ReturnWhoRules.words), the same words on the next day
--   field 3  same_day, or after_midnight when it was sent on the day after the one it belongs to
--
-- So the new players of a day are first_day less taken_back, and next_day over those is who came back. Days are UTC. A
-- day is the one the visit began on, so playing on past midnight is no return. The words wait in the player's own save as
-- one mark in `funnel`, which goes away on any later day. An older server leaves that mark alone.
-- Pure, so tests/specs/ReturnWhoRules.spec.luau covers it.
local TelemetryRules = require(script.Parent:WaitForChild("TelemetryRules"))

local ReturnWhoRules = {}

ReturnWhoRules.FLAG = "returnWho"
ReturnWhoRules.EVENT = "return_who"

local MARK = "return_who:"

-- How long they played, whether a daily gift was claimed and whether a helper was hired.
function ReturnWhoRules.words(played: number, gift: boolean, helper: boolean): string
	local minutes = if played < 180 then "under_3m" elseif played < 600 then "3_10m" else "over_10m"
	return `{minutes}-{if gift then "gift" else "no_gift"}-{if helper then "helper" else "no_helper"}`
end

-- The words of the first day waiting in the save, or nil.
function ReturnWhoRules.waiting(funnel: { [string]: boolean }): string?
	for key in funnel do
		if string.sub(key, 1, #MARK) == MARK then
			return string.sub(key, #MARK + 1)
		end
	end
	return nil
end

local function when(createdAt: number, now: number, day: number): string
	return if TelemetryRules.dayOffset(createdAt, now) > day then "after_midnight" else "same_day"
end

-- A visit that began at `startedAt` is under way at `now`: the fields to send when it is the return, or nil. On any day
-- after the first the mark goes, so a save counts once and one that comes back later still never does.
function ReturnWhoRules.arrive(
	funnel: { [string]: boolean },
	createdAt: number,
	startedAt: number,
	now: number
): { string }?
	local day = TelemetryRules.dayOffset(createdAt, startedAt)
	if day < 1 then
		return nil
	end
	local words: string? = ReturnWhoRules.waiting(funnel)
	if words == nil then
		return nil
	end
	funnel[MARK .. words] = nil
	return if day == 1 then { "next_day", words, when(createdAt, now, 1) } else nil
end

-- The player leaves at `now` a visit that began at `startedAt`: the fields of each event to send, none when it was not on
-- the save's first day or nothing changed since the visit before.
function ReturnWhoRules.leave(
	funnel: { [string]: boolean },
	createdAt: number,
	startedAt: number,
	now: number,
	words: string
): { { string } }
	local before = ReturnWhoRules.waiting(funnel)
	if
		TelemetryRules.dayOffset(createdAt, startedAt) ~= 0
		or TelemetryRules.dayOffset(createdAt, now) > 1 -- a day and more in one visit: it has no next day to come back on
		or before == words
	then
		return {}
	end
	local out: { { string } } = {}
	local at = when(createdAt, now, 0)
	if before then
		funnel[MARK .. before] = nil
		table.insert(out, { "taken_back", before, at })
	end
	funnel[MARK .. words] = true
	table.insert(out, { "first_day", words, at })
	return out
end

return table.freeze(ReturnWhoRules)
