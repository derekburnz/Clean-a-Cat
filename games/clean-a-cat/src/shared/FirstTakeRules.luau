--!strict
-- FirstTakeRules: the big arrow over a new player's very first cat (switch firstTakeBig, issue 4602; Derek
-- 2026-12-25: "Big drop off for customer at door and cat taken, so make that first arrow more obvious"). The guide to
-- that cat was a small finger on it, some 20 studs from the tub where the player stands. Until the save has taken its
-- first cat, a big yellow arrow points down at the cat with "Take the cat" over it. Within NEAR studs the player has
-- found the cat, and the finger on the Take button takes over; with the cat off the screen the edge arrow leads.
-- Pure, so tests/specs/FirstTakeRules.spec.luau covers it; Controllers/FirstTakeController draws it.
local FirstTakeRules = {}

FirstTakeRules.FLAG = "firstTakeBig"
-- (issue 4806) On a phone the event clock at the top middle stood right over the cat as seen from the tub, and the arrow
-- stayed away for some 20 px of it. With this switch it slides down on the cat until it is clear.
FirstTakeRules.UNDER_FLAG = "takeUnderClock"
-- (issue 5019) "Take the Epic cat" lay on the coin picture on a phone and on the idle card's words on an iPad. With this
-- switch its words keep off both, and stand on two lines where one line has no clear room.
FirstTakeRules.WORDS_FLAG = "takeWordsClear"
-- (issue 5133) Kept off things, the words jumped from side to side of the arrow and to two lines and back as the player
-- walked. With this switch the arrow, and the finger up close, have no words: they show the cat by themselves.
FirstTakeRules.NO_WORDS_FLAG = "takeNoWords"
FirstTakeRules.PAD = Vector2.new(14, 6) -- real px between the words and their pill's edge, on each side
FirstTakeRules.SLACK = 1.05 -- a pill is counted this much wider than its words measure
FirstTakeRules.TASK = "takeCat" -- ShowHowRules.TASK_SAY's id: what the save remembers once a cat was taken
FirstTakeRules.SIZE = 112 -- design px: the arrow's box (the finger's is about half)
FirstTakeRules.MIN_SIZE = 72 -- real px, on a small phone
FirstTakeRules.UP = 2.6 -- studs over the cat's pivot where the arrow's tip rests: clear of the heart bar at 2.1
FirstTakeRules.GAP = 6 -- real px between that spot and the tip at its lowest, and between the arrow and its words
FirstTakeRules.BOUNCE = 0.2 -- of the arrow's size
FirstTakeRules.SLIDE = 0.6 -- of its size: how far it may lean down on the cat where the screen ends
FirstTakeRules.PERIOD = 0.7 -- seconds a bounce takes
FirstTakeRules.NEAR = 7 -- studs along the floor: TakeButtonRules.CLOSE, where the Take button comes
FirstTakeRules.LEAVE = 9 -- once near, the arrow is back only past this, so it never flickers at the edge

export type Box = { min: Vector2, max: Vector2 }

-- Whether the arrow may show at all: the switch on, a cat waiting (`waiting`), and a save read (`saved`: the tasks it
-- has met, nil until then) that never took one.
function FirstTakeRules.wanted(
	on: boolean,
	waiting: boolean,
	saved: { [string]: boolean }?
): boolean
	return on and waiting and saved ~= nil and saved[FirstTakeRules.TASK] ~= true
end

-- Whether the player has found the cat, `away` studs along the floor; `was`: whether they had a moment ago.
function FirstTakeRules.near(away: number, was: boolean): boolean
	return away <= (if was then FirstTakeRules.LEAVE else FirstTakeRules.NEAR)
end

function FirstTakeRules.size(scale: number): number
	return math.max(FirstTakeRules.MIN_SIZE, math.floor(FirstTakeRules.SIZE * scale + 0.5))
end

-- How far (px) an arrow of `size` px is over its lowest spot at `t` seconds; still with Reduced Motion.
function FirstTakeRules.lift(t: number, size: number, still: boolean): number
	if still then
		return 0
	end
	return size * FirstTakeRules.BOUNCE * math.abs(math.sin(t * math.pi / FirstTakeRules.PERIOD))
end

-- The room the arrow needs over `tip` (px), its whole bounce included. A cat high on a short screen leaves too little
-- over it: the arrow then slides down, by SLIDE of its size at most, so it leans on the cat and is still whole.
function FirstTakeRules.arrowBox(tip: Vector2, size: number): Box
	local tall = size * (1 + FirstTakeRules.BOUNCE)
	local top = tip.Y - FirstTakeRules.GAP - tall
	top += math.clamp(FirstTakeRules.GAP - top, 0, size * FirstTakeRules.SLIDE)
	return {
		min = Vector2.new(tip.X - size / 2, top),
		max = Vector2.new(tip.X + size / 2, top + tall),
	}
end

-- Where its words (`words` px) may stand, best first: over it, then beside it on the right and the left. They keep
-- still while the arrow bounces.
function FirstTakeRules.wordBoxes(arrow: Box, words: Vector2): { Box }
	local middle, gap = (arrow.min + arrow.max) / 2, FirstTakeRules.GAP
	local out: { Box } = {}
	for _, from in
		{
			Vector2.new(middle.X - words.X / 2, arrow.min.Y - gap - words.Y),
			Vector2.new(arrow.max.X + gap, middle.Y - words.Y / 2),
			Vector2.new(arrow.min.X - gap - words.X, middle.Y - words.Y / 2),
		}
	do
		table.insert(out, { min = from, max = from + words })
	end
	return out
end

-- `text` on two lines, broken at the space nearest its middle; as it is with no space.
function FirstTakeRules.twoLines(text: string): string
	local best: number? = nil
	for at = 1, #text do
		if string.sub(text, at, at) == " " then
			if best == nil or math.abs(at - #text / 2) < math.abs(best - #text / 2) then
				best = at
			end
		end
	end
	if best == nil then
		return text
	end
	return string.sub(text, 1, best - 1) .. "\n" .. string.sub(text, best + 1)
end

-- The pill round words that measure `words` px.
function FirstTakeRules.pill(words: Vector2): Vector2
	return Vector2.new(math.ceil(words.X * FirstTakeRules.SLACK), words.Y) + FirstTakeRules.PAD * 2
end

-- Which of `pills` (px, best first) stands clear by the arrow, and where; nil when none does.
function FirstTakeRules.wordsAt(
	arrow: Box,
	pills: { Vector2 },
	screen: Vector2,
	zones: { Box }
): (number?, Box?)
	for index, pill in pills do
		for _, box in FirstTakeRules.wordBoxes(arrow, pill) do
			if FirstTakeRules.fits(box, screen, zones) then
				return index, box
			end
		end
	end
	return nil, nil
end

-- Whether `box` is whole on a screen of `screen` px and off every one of `zones` (the HUD's buttons and words).
function FirstTakeRules.fits(box: Box, screen: Vector2, zones: { Box }): boolean
	if box.min.X < 0 or box.min.Y < 0 or box.max.X > screen.X or box.max.Y > screen.Y then
		return false
	end
	for _, zone in zones do
		if
			box.min.X < zone.max.X
			and box.max.X > zone.min.X
			and box.min.Y < zone.max.Y
			and box.max.Y > zone.min.Y
		then
			return false
		end
	end
	return true
end

-- Where the arrow over `tip` goes: its own spot when that is clear, else (`under`) the highest one below the zones in
-- its way, SLIDE of its size down at most. nil: no clear room.
function FirstTakeRules.place(
	tip: Vector2,
	size: number,
	screen: Vector2,
	zones: { Box },
	under: boolean
): Box?
	local own = FirstTakeRules.arrowBox(tip, size)
	if FirstTakeRules.fits(own, screen, zones) then
		return own
	elseif not under then
		return nil
	end
	local tall = own.max.Y - own.min.Y
	local lowest = tip.Y - FirstTakeRules.GAP - tall + size * FirstTakeRules.SLIDE
	local best: Box? = nil
	for _, zone in zones do
		local top = zone.max.Y + FirstTakeRules.GAP
		if top > own.min.Y and top <= lowest and (best == nil or top < best.min.Y) then
			local box: Box = {
				min = Vector2.new(own.min.X, top),
				max = Vector2.new(own.max.X, top + tall),
			}
			if FirstTakeRules.fits(box, screen, zones) then
				best = box
			end
		end
	end
	return best
end

return table.freeze(FirstTakeRules)
