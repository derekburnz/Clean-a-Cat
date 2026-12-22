--!strict
-- StationTitleViewRules: the short name floating over each station on Bubble Square (stationLayout, issue 2567; Derek
-- 2026-12-09: "make it clear what they actually are. Can use writing up top", and "playable from pictures" does not
-- mean no text: short clear words beside the pictures). UI/StationTitle draws it, StationTitleController hangs one on
-- every placed town prop while the switch is on. Pure, so tests/specs/StationTitleViewRules.spec.luau covers it.
--   text(station)        the name (TownPropRules.TITLES), nil for a station with none
--   width(text)          the pill's width in studs: its letters, at least MIN_STUDS
--   text(station, clear, winter)  (switch signClear, issue 3894) with `clear` the name its window has; `winter` while
--                        the Winter Bells event runs
--   box(x, y, depth, text, screenH, fov)  the pill's box on the screen
--   hides(box, blocks, hidden)  (signClear) whether the name steps away: it is over a HUD piece or the top bar
--   OVER, TALL           studs over the stand's BangAnchor (or its top) and the pill's height
local BellViewRules = require(script.Parent:WaitForChild("BellViewRules"))
local BoardRules = require(script.Parent:WaitForChild("BoardRules"))
local TownPropRules = require(script.Parent:WaitForChild("TownPropRules"))

local StationTitleViewRules = {}

StationTitleViewRules.NAME = "StationTitle" -- the BillboardGui's name on the stand
StationTitleViewRules.OVER = 1
StationTitleViewRules.TALL = 2.4
StationTitleViewRules.LETTER_STUDS = 1.05 -- about one Fredoka One letter at the pill's height
StationTitleViewRules.PAD_STUDS = 2 -- both sides together
StationTitleViewRules.MIN_STUDS = 5
StationTitleViewRules.MAX_DISTANCE = 140 -- studs: across the square, not from every spa

-- (signClear) A box on the screen in px, under the top bar: left, top, right, bottom.
export type Box = { l: number, t: number, r: number, b: number }

StationTitleViewRules.CLEAR_FLAG = "signClear"
StationTitleViewRules.MARGIN = 4 -- px between a name and a HUD piece
StationTitleViewRules.BACK_MARGIN = 14 -- px clear before a hidden name comes back, so it never flickers at an edge
StationTitleViewRules.BOOTH = "Event Booth" -- the booth's own sign with no event (BoothSignController)
-- The names that differ from TownPropRules.TITLES, each as its window's title bar has it.
StationTitleViewRules.WINDOW_TITLES = table.freeze({
	Board = BoardRules.NEWS_TITLE,
	Feedback = "Send feedback", -- FeedbackCard.TITLE
}) :: { [string]: string }

function StationTitleViewRules.text(station: string, clear: boolean?, winter: boolean?): string?
	if clear then
		if station == "EventBooth" then
			return if winter then BellViewRules.TITLE else StationTitleViewRules.BOOTH
		end
		local named: string? = StationTitleViewRules.WINDOW_TITLES[station]
		if named then
			return named
		end
	end
	local found: string? = TownPropRules.TITLES[station]
	return found
end

-- The pill's box with its middle at `x`, `y` on the screen, `depth` studs from the camera.
function StationTitleViewRules.box(
	x: number,
	y: number,
	depth: number,
	text: string,
	screenH: number,
	fov: number
): Box
	local px = screenH / (2 * math.tan(math.rad(fov) / 2) * math.max(depth, 0.1)) -- a stud's px there
	local w, h = StationTitleViewRules.width(text) * px / 2, StationTitleViewRules.TALL * px / 2
	return { l = x - w, t = y - h, r = x + w, b = y + h }
end

-- Whether the name in `box` steps away. `hidden`: it is away now, and comes back only well clear.
function StationTitleViewRules.hides(box: Box, blocks: { Box }, hidden: boolean): boolean
	local m = if hidden then StationTitleViewRules.BACK_MARGIN else StationTitleViewRules.MARGIN
	if box.t < m then
		return true -- the top bar's buttons
	end
	for _, block in blocks do
		if
			box.l < block.r + m
			and box.r > block.l - m
			and box.t < block.b + m
			and box.b > block.t - m
		then
			return true
		end
	end
	return false
end

function StationTitleViewRules.width(text: string): number
	return math.max(
		StationTitleViewRules.MIN_STUDS,
		#text * StationTitleViewRules.LETTER_STUDS + StationTitleViewRules.PAD_STUDS
	)
end

return table.freeze(StationTitleViewRules)
