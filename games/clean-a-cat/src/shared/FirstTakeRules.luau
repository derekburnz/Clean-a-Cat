--!strict
-- FirstTakeRules: the big arrow over a new player's very first cat (switch firstTakeBig, issue 4602; Derek
-- 2026-12-25: "Big drop off for customer at door and cat taken, so make that first arrow more obvious"). The guide to
-- that cat was a small finger on it, some 20 studs from the tub where the player stands. Until the save has taken its
-- first cat, a big yellow arrow points down at the cat with "Take the cat" over it. Within NEAR studs the player has
-- found the cat, and the finger on the Take button takes over; with the cat off the screen the edge arrow leads.
-- Pure, so tests/specs/FirstTakeRules.spec.luau covers it; Controllers/FirstTakeController draws it.
local FirstTakeRules = {}

FirstTakeRules.FLAG = "firstTakeBig"
FirstTakeRules.TASK = "takeCat" -- ShowHowRules.TASK_SAY's id: what the save remembers once a cat was taken
FirstTakeRules.SIZE = 112 -- design px: the arrow's box (the finger's is about half)
FirstTakeRules.MIN_SIZE = 72 -- real px, on a small phone
FirstTakeRules.UP = 2.6 -- studs over the cat's pivot where the arrow's tip rests: clear of the heart bar at 2.1
FirstTakeRules.GAP = 6 -- real px between that spot and the tip at its lowest, and between the arrow and its words
FirstTakeRules.BOUNCE = 0.2 -- of the arrow's size
FirstTakeRules.PERIOD = 0.7 -- seconds a bounce takes
FirstTakeRules.NEAR = 7 -- studs along the floor: TakeButtonRules.CLOSE, where the Take button comes
FirstTakeRules.LEAVE = 9 -- once near, the arrow is back only past this, so it never flickers at the edge

export type Box = { min: Vector2, max: Vector2 }

-- Whether the arrow may show at all: the switch on, a cat waiting (`waiting`), and a save read (`saved`: the tasks it
-- has met, nil until then) that never took one.
function FirstTakeRules.wanted(on: boolean, waiting: boolean, saved: { [string]: boolean }?): boolean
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

-- The room the arrow needs over `tip` (px), its whole bounce included, and the room its words (`words` px) need over
-- that. The words keep still while the arrow bounces.
function FirstTakeRules.boxes(tip: Vector2, size: number, words: Vector2): (Box, Box)
	local foot = tip.Y - FirstTakeRules.GAP
	local top = foot - size * (1 + FirstTakeRules.BOUNCE)
	local over = top - FirstTakeRules.GAP
	return { min = Vector2.new(tip.X - size / 2, top), max = Vector2.new(tip.X + size / 2, foot) },
		{
			min = Vector2.new(tip.X - words.X / 2, over - words.Y),
			max = Vector2.new(tip.X + words.X / 2, over),
		}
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

return table.freeze(FirstTakeRules)
