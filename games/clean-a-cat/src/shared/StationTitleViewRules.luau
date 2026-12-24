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
--   stepsAway(clear, stay)  (switch titleStay, issue 4171; Derek 2026-12-23: "whenevr ui goes infront of the station
--                        titles they disappear") whether a name hides for a HUD piece at all: not once titleStay is
--                        on. The HUD draws over a world name by itself, so the name stays and is only covered.
--   OVER, TALL           studs over the stand's BangAnchor (or its top) and the pill's height
--   (freePetSign, issue 4054; Derek 2026-12-22: "make the free pet for joining group obvious") a loud name: big gold
--   words with no pill, for the free pet sign while it still holds a gift (FreePetSignRules.loud)
--   over(loud), tall(loud), width(text, loud), box(..., loud)   the same measures for a loud name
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
StationTitleViewRules.LOUD_OVER = 0 -- the line's foot on the anchor: its capitals start 0.65 over it
StationTitleViewRules.LOUD_TALL = 3.4 -- the line's height: capitals 2.1 studs, where the pill's letters are 1.1
StationTitleViewRules.LOUD_CAPS_TOP = 0.8 -- the share of the line's height its capitals reach (Fredoka One)
StationTitleViewRules.LOUD_LETTER_STUDS = 1.65 -- a Fredoka One capital and its outline at that height
StationTitleViewRules.LOUD_ATTRIBUTE = "TitleLoud" -- on the BillboardGui: it is drawn loud

-- (signClear) A box on the screen in px, under the top bar: left, top, right, bottom.
export type Box = { l: number, t: number, r: number, b: number }

StationTitleViewRules.CLEAR_FLAG = "signClear"
StationTitleViewRules.STAY_FLAG = "titleStay"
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

-- The pill's box with its middle at `x`, `y` on the screen, `depth` studs from the camera. `loud`: a loud name's.
function StationTitleViewRules.box(
	x: number,
	y: number,
	depth: number,
	text: string,
	screenH: number,
	fov: number,
	loud: boolean?
): Box
	local px = screenH / (2 * math.tan(math.rad(fov) / 2) * math.max(depth, 0.1)) -- a stud's px there
	local w = StationTitleViewRules.width(text, loud) * px / 2
	local h = StationTitleViewRules.tall(loud) * px / 2
	return { l = x - w, t = y - h, r = x + w, b = y + h }
end

-- (titleStay) Whether names step away from HUD pieces at all. `clear`: signClear is on; `stay`: titleStay is on.
function StationTitleViewRules.stepsAway(clear: boolean, stay: boolean): boolean
	return clear and not stay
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

function StationTitleViewRules.width(text: string, loud: boolean?): number
	if loud then
		return math.max(
			StationTitleViewRules.MIN_STUDS,
			#text * StationTitleViewRules.LOUD_LETTER_STUDS
		)
	end
	return math.max(
		StationTitleViewRules.MIN_STUDS,
		#text * StationTitleViewRules.LETTER_STUDS + StationTitleViewRules.PAD_STUDS
	)
end

function StationTitleViewRules.tall(loud: boolean?): number
	return if loud then StationTitleViewRules.LOUD_TALL else StationTitleViewRules.TALL
end

function StationTitleViewRules.over(loud: boolean?): number
	return if loud then StationTitleViewRules.LOUD_OVER else StationTitleViewRules.OVER
end

return table.freeze(StationTitleViewRules)
