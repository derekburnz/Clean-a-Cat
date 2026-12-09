--!strict
-- StationTitleViewRules: the short name floating over each station on Bubble Square (stationLayout, issue 2567; Derek
-- 2026-12-09: "make it clear what they actually are. Can use writing up top", and "playable from pictures" does not
-- mean no text: short clear words beside the pictures). UI/StationTitle draws it, StationTitleController hangs one on
-- every placed town prop while the switch is on. Pure, so tests/specs/StationTitleViewRules.spec.luau covers it.
--   text(station)        the name (TownPropRules.TITLES), nil for a station with none
--   width(text)          the pill's width in studs: its letters, at least MIN_STUDS
--   OVER, TALL           studs over the stand's BangAnchor (or its top) and the pill's height
local TownPropRules = require(script.Parent:WaitForChild("TownPropRules"))

local StationTitleViewRules = {}

StationTitleViewRules.NAME = "StationTitle" -- the BillboardGui's name on the stand
StationTitleViewRules.OVER = 1
StationTitleViewRules.TALL = 2.4
StationTitleViewRules.LETTER_STUDS = 1.05 -- about one Fredoka One letter at the pill's height
StationTitleViewRules.PAD_STUDS = 2 -- both sides together
StationTitleViewRules.MIN_STUDS = 5
StationTitleViewRules.MAX_DISTANCE = 140 -- studs: across the square, not from every spa

function StationTitleViewRules.text(station: string): string?
	local found: string? = TownPropRules.TITLES[station]
	return found
end

function StationTitleViewRules.width(text: string): number
	return math.max(
		StationTitleViewRules.MIN_STUDS,
		#text * StationTitleViewRules.LETTER_STUDS + StationTitleViewRules.PAD_STUDS
	)
end

return table.freeze(StationTitleViewRules)
