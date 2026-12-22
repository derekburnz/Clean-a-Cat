--!strict
-- SmallFitRules: the numbers behind the switch smallFit (issue 3888), five windows on a small phone.
-- Pure, so tests/specs/SmallFitRules.spec.luau covers it. Design px (before the window's UIScale) unless said.
--
--   SmallFitRules.wordSize(text, most, least, room, high, measure) -> number   the largest text size whose words,
--                                     broken only at spaces, fit `room` across and `high` down
--   SmallFitRules.beside(cardH, minutes, pic, what, pill) -> boolean   a gift card too low to stack its parts
--   SmallFitRules.room(screenH, inset, scale) -> number   the tallest a card may be, its X tucked into its corner
--   SmallFitRules.tiles(width, gap, scale) -> number      how many named rewards fit side by side
local SmallFitRules = {}

SmallFitRules.FLAG = "smallFit"
SmallFitRules.LINE = 1.15 -- a line's height as a share of its text size
SmallFitRules.SLACK = 1.12 -- a phone draws words a little wider than they are measured
SmallFitRules.STACK_AIR = 4 -- between a gift card's amount and its pill
SmallFitRules.EDGE = 10 -- real px kept clear above and below a full height card, together
SmallFitRules.CLOSE_ROOM = 62 -- design px a full height card's first row ends short, clear of the X in its corner
SmallFitRules.UNDER_CLOSE = 20 -- design px under the title band where the X in the corner ends
SmallFitRules.TILE_LEAST = 62 -- real px: a tile narrower than this breaks "Snowflake"

export type Measure = (text: string, size: number) -> number

-- How many lines `text` takes at `size` in `room`, or nil when one word alone is too wide.
local function lines(text: string, size: number, room: number, measure: Measure): number?
	local count = 1
	local line = ""
	for word in string.gmatch(text, "%S+") do
		if measure(word, size) * SmallFitRules.SLACK > room then
			return nil
		end
		local longer = if line == "" then word else `{line} {word}`
		if measure(longer, size) * SmallFitRules.SLACK > room then
			count += 1
			line = word
		else
			line = longer
		end
	end
	return count
end

function SmallFitRules.wordSize(
	text: string,
	most: number,
	least: number,
	room: number,
	high: number,
	measure: Measure
): number
	for size = most, least, -1 do
		local count = lines(text, size, room, measure)
		if count and count * size * SmallFitRules.LINE <= high then
			return size
		end
	end
	return least
end

function SmallFitRules.beside(
	cardH: number,
	minutes: number,
	pic: number,
	what: number,
	pill: number
): boolean
	return cardH - (minutes + 6) - pic - (what + 3) - (pill + 5) < SmallFitRules.STACK_AIR
end

function SmallFitRules.room(screenH: number, inset: number, scale: number): number
	local k = if scale > 0 then scale else 1
	return math.floor((screenH - inset - SmallFitRules.EDGE) / k)
end

function SmallFitRules.tiles(width: number, gap: number, scale: number): number
	for count = 4, 2, -1 do
		if (width - (count - 1) * gap) / count * scale >= SmallFitRules.TILE_LEAST then
			return count
		end
	end
	return 1
end

return table.freeze(SmallFitRules)
