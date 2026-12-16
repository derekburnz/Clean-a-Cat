--!strict
-- RecapTidyRules (switch recapTidy, issue 3242): what the recap card's move to the middle (recapMiddle, issue 3223)
-- left over. Derek, 2026-12-15: "the menus are off centred and not using the entire screen still they are like
-- towards the bottom" and "make issue/qa all of menus make sure they show properly on all devices". With the switch
-- on, the middle card:
--   * keeps every coin row's words clear of its amount (`fitRow`): rows two to a line left "Happy owner tip,
--     doubled" under a three digit amount at every text size; the two rows of a line now share its width by what
--     each needs (`pairSplit`), and words still too long shrink to their room, to a floor;
--   * holds any number of coin rows in the one frame (`rowHeight`): a fifth line of rows made the card taller than
--     the frame, so it stood off the middle (17 px on a phone) and Next cat moved; the rows now share the frame's
--     height, and a card that still comes out taller is scaled to the room (`fitTall`) and centred;
--   * grows on a tablet, a desktop and a TV (`grow`), where it was centred but small (48% of an iPad Pro's height).
-- Pure, so tests/specs/RecapTidyRules.spec.luau covers it; UI/Recap reads it.
local RecapMiddleRules = require(script.Parent.RecapMiddleRules)

local RecapTidyRules = {}

RecapTidyRules.FLAG = "recapTidy"

RecapTidyRules.GAP = 8 -- real px kept clear between a row's words and its amount
RecapTidyRules.TEXT_FLOOR = 11 -- real px: a row's words and amount never draw smaller than this to fit
RecapTidyRules.KEEP = 0.85 -- the words alone shrink as far as this share of their size; past it the amount shrinks too
RecapTidyRules.SLACK = 1.2 -- a phone draws words about 15% wider than TextService measures (issue 2483)
RecapTidyRules.ROW_MIN = 24 -- design px: the least height of a coin row (its picture is this tall on a phone)
RecapTidyRules.LINE_GAP = 2 -- design px between lines of rows squeezed into the frame
RecapTidyRules.SHARE = 0.62 -- the share of the room's height the card grows towards on a big screen
RecapTidyRules.WIDE = 0.9 -- the most of the room's width the widest card with its X takes there
RecapTidyRules.GROW_MAX = 1.3 -- the most the card grows over the screen's own scale there

function RecapTidyRules.on(isOn: (name: string) -> boolean): boolean
	return isOn(RecapTidyRules.FLAG) and RecapMiddleRules.on(isOn)
end

-- (issue 3249) The doubled tip row has the longest words on the card ("Happy owner tip, doubled", RecapRules.rows) and
-- was the row that had to shrink; with the switch on it says TIP_SHORT beside the same heart picture.
RecapTidyRules.TIP_LONG = "Happy owner tip, doubled"
RecapTidyRules.TIP_SHORT = "Happy tip x2"

-- The words a coin row shows: `say` as RecapRules.rows gives it, but the short words for the doubled tip row.
function RecapTidyRules.say(key: string, say: string): string
	return if key == "tip" and say == RecapTidyRules.TIP_LONG then RecapTidyRules.TIP_SHORT else say
end

-- A row's fit, design px: the size its words draw at, the size its amount draws at, the room the words have, and
-- whether the words show whole. Where both fit, nothing changes. Where the words alone can give way by a little
-- (to KEEP of their size), only they shrink; else the words and the amount shrink together, neither under the floor
-- (TEXT_FLOOR real px at the card's `scale`), and only past that are the words cut at their room. `inner` is the
-- row's inside, `icon` and `iconGap` its picture and the gap after it, `say` and `value` the usual drawn sizes of
-- the words and the amount, `wide` and `amount` their measured widths at those sizes.
function RecapTidyRules.fitRow(
	inner: number,
	icon: number,
	iconGap: number,
	say: number,
	wide: number,
	value: number,
	amount: number,
	scale: number
): (number, number, number, boolean)
	local gap = if scale > 0 then RecapTidyRules.GAP / scale else RecapTidyRules.GAP
	local room = math.max(0, inner - icon - iconGap - gap - 2)
	local wideNeed, amountNeed = wide * RecapTidyRules.SLACK, amount * RecapTidyRules.SLACK
	if wideNeed + amountNeed <= room or say <= 0 or wide <= 0 then
		return say, value, math.max(0, room - amountNeed), true
	end
	local alone = (room - amountNeed) / wideNeed
	if alone >= RecapTidyRules.KEEP or value <= 0 or amount <= 0 then
		local floor = math.min(say, if scale > 0 then RecapTidyRules.TEXT_FLOOR / scale else say)
		local size = math.max(floor, say * math.max(alone, 0))
		return size, value, math.max(0, room - amountNeed), size <= say * alone + 0.001
	end
	local least = if scale > 0 then RecapTidyRules.TEXT_FLOOR / scale else 0
	local small = math.max(math.min(value, least), value * room / (wideNeed + amountNeed))
	local left = math.max(0, room - amountNeed * small / value)
	local size = math.clamp(say * left / wideNeed, math.min(say, least), say)
	return size, small, left, wideNeed * size / say <= left + 0.001
end

-- The width a row needs to show its words whole at their usual size, design px: `fixed` (its padding, its picture and
-- the gap after it), the words (`wide`) and the amount (`amount`) as measured, and the gap kept between them.
function RecapTidyRules.rowNeed(fixed: number, wide: number, amount: number, scale: number): number
	local gap = if scale > 0 then RecapTidyRules.GAP / scale else RecapTidyRules.GAP
	return fixed + (wide + amount) * RecapTidyRules.SLACK + gap + 2
end

-- The width of the first of two rows that share a line `total` design px wide, from what each needs (`rowNeed`):
-- half each where both fit a half (the rows then line up down the card); else the one with the longer words takes
-- what it needs from the other's spare room; where both together are too long they share by need, and each row's
-- words shrink to what it got (`fitRow`).
function RecapTidyRules.pairSplit(total: number, first: number, second: number): number
	local half = total / 2
	if total <= 0 or (first <= half and second <= half) then
		return half
	end
	if first + second <= total then
		return if first > half then first else total - second
	end
	return total * first / (first + second)
end

-- The height of each line of coin rows, design px, so `lines` of them with `gap` between fit the frame's `room`:
-- `row` where they fit already, never under ROW_MIN.
function RecapTidyRules.rowHeight(lines: number, room: number, gap: number, row: number): number
	if lines <= 0 or lines * row + (lines - 1) * gap <= room then
		return row
	end
	local fit = math.floor((room - (lines - 1) * gap) / lines)
	return math.clamp(fit, math.min(row, RecapTidyRules.ROW_MIN), row)
end

-- The card's scale on a big screen (a tablet, a desktop, a TV): grown from `base` (the screen's own) until the frame
-- (`ref` design px tall) is SHARE of the room's height, as far as the widest card (`width` design px, its X standing
-- out each side) keeps to WIDE of the room's width and the frame with its X keeps in the room. Never under `base`,
-- never over GROW_MAX times it. One scale for every card on the screen, so Next cat keeps its spot.
function RecapTidyRules.grow(
	base: number,
	roomW: number,
	roomH: number,
	width: number,
	ref: number
): number
	if base <= 0 or width <= 0 or ref <= 0 or roomW <= 0 or roomH <= 0 then
		return base
	end
	local out, edge = RecapMiddleRules.X_OUT, RecapMiddleRules.EDGE
	local want = RecapTidyRules.SHARE * roomH / ref
	local most = math.min(
		RecapTidyRules.WIDE * roomW / (width + 2 * out),
		(roomH - 2 * edge) / (ref + 2 * out),
		base * RecapTidyRules.GROW_MAX
	)
	return math.max(base, math.min(want, most))
end

-- The scale of a card that came out taller than its frame (`height` design px, more rows than the frame's rows can
-- squeeze to hold): `scale` while the card with its X fits the room's height, else as small as fits it.
function RecapTidyRules.fitTall(scale: number, height: number, roomH: number): number
	if scale <= 0 or height <= 0 or roomH <= 0 then
		return scale
	end
	local out, edge = RecapMiddleRules.X_OUT, RecapMiddleRules.EDGE
	return math.min(scale, (roomH - 2 * edge) / (height + 2 * out))
end

return table.freeze(RecapTidyRules)
