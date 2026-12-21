--!strict
-- SureButtonRules: the look of the "are you sure" button, the one a price turns into after its first tap (switch
-- sureClean, issue 3283; Derek 2026-12-16: "the green on green buttons for confirming things looks bad"). The old
-- button was the mint green tick picture on a green face. With the switch on it is a white round badge with a deep
-- green tick, and one short word beside it, on the same green face: green still means buy, and nothing green sits
-- on green. Pure, so tests/specs/SureButtonRules.spec.luau covers the words, the tick's shape and the contrast.
--
--   SureButtonRules.word(kind)   the word beside the badge: "buy" or "roll"
--   SureButtonRules.width(badge, words)   the button's width in design px with its word
--   SureButtonRules.keepsWord(badge, words, room, snug?)   false when a tile is too narrow: the badge then stands alone
--   SureButtonRules.faceWidth(badge, words)   the button's face alone, its outlines left out (a snug tile)
--   SureButtonRules.BARS         the tick's two bars inside the badge, in shares of the badge's side
local SureButtonRules = {}

SureButtonRules.FLAG = "sureClean"

SureButtonRules.BUY = "Buy?"
SureButtonRules.ROLL = "Roll?"

export type Kind = "buy" | "roll"

function SureButtonRules.word(kind: Kind): string
	return if kind == "roll" then SureButtonRules.ROLL else SureButtonRules.BUY
end

-- The button across, in design px, as the windows' picButton lays it out: its ink border, its padding, the badge, a
-- gap and the words with their outline.
SureButtonRules.EDGE = 4 -- the button's border, each side (Window.button)
SureButtonRules.PAD = 22 -- left 10 and right 12
SureButtonRules.GAP = 6
SureButtonRules.OUTLINE = 3 -- the words' ink outline, each side (Kit.outlined)
SureButtonRules.SLACK = 1.2 -- a phone draws words wider than they measure (issue 2483)
-- (shardFit, issue 3852) A snug tile: the Snow Globe's shard tiles are 140 design px on a phone and "Buy?" with its
-- badge draws a 128 px face, so the full width with SLACK (145) dropped the word at every text size. A snug tile
-- measures the face alone, the outlines sitting over the tile's own rim, with a smaller slack: a phone that draws 15%
-- wider still fits at the normal text size, and from Large up the word goes.
SureButtonRules.TILE_SLACK = 1.1

-- The button's width with its word: `badge` is the badge's side, `words` the word's measured width.
function SureButtonRules.width(badge: number, words: number): number
	return 2 * SureButtonRules.EDGE
		+ SureButtonRules.PAD
		+ badge
		+ SureButtonRules.GAP
		+ math.ceil(words * SureButtonRules.SLACK)
		+ 2 * SureButtonRules.OUTLINE
end

-- The button's face across with its word, its ink border and the words' outline left out (they draw outside it).
function SureButtonRules.faceWidth(badge: number, words: number): number
	return SureButtonRules.PAD
		+ badge
		+ SureButtonRules.GAP
		+ math.ceil(words * SureButtonRules.TILE_SLACK)
end

-- Whether the word stays beside the badge in a tile `room` design px wide (nil: a row with room to spare). A
-- player's larger text size can make "Buy?" wider than the price it took the place of; the badge alone still says
-- yes, and the button never spills over the next tile. `snug`: a tile that only just holds the word, measured by
-- the face (faceWidth).
function SureButtonRules.keepsWord(
	badge: number,
	words: number,
	room: number?,
	snug: boolean?
): boolean
	if room == nil then
		return true
	end
	return (
		if snug
			then SureButtonRules.faceWidth(badge, words)
			else SureButtonRules.width(badge, words)
	) <= room
end

SureButtonRules.BADGE_FILL = Color3.new(1, 1, 1)
SureButtonRules.TICK = Color3.fromHex("1E7A45") -- Kit.TICK_STRONG: 5.4 to 1 on the white badge
SureButtonRules.RIM = 2 -- design px: the badge's ink edge
SureButtonRules.THICK = 0.16 -- a bar's thickness, of the badge's side

export type Bar = {
	x: number, -- the bar's middle, of the badge's side
	y: number,
	length: number, -- end to end with its round caps, of the badge's side
	turn: number, -- degrees, clockwise on screen
}

-- A bar from (x1, y1) to (x2, y2), both in shares of the badge's side, with round caps of half the thickness.
local function bar(x1: number, y1: number, x2: number, y2: number): Bar
	local dx, dy = x2 - x1, y2 - y1
	return {
		x = (x1 + x2) / 2,
		y = (y1 + y2) / 2,
		length = math.sqrt(dx * dx + dy * dy) + SureButtonRules.THICK,
		turn = math.deg(math.atan2(dy, dx)),
	}
end

-- The tick: a short stroke down to the corner, a long one up from it. Both meet at the corner (0.43, 0.68).
SureButtonRules.BARS = {
	bar(0.27, 0.52, 0.43, 0.68),
	bar(0.43, 0.68, 0.73, 0.33),
} :: { Bar }

return SureButtonRules
