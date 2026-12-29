--!strict
-- BoxPointRules (switch boxPoint, issue 4599): the size and the bounce of the big arrow on the opening's closed box
-- (Effects/BoxPointer). Pure, so tests/specs/BoxPointRules.spec.luau covers it.
local BoxPointRules = {}

BoxPointRules.FLAG = "boxPoint"
BoxPointRules.SIZE = 110 -- design px: the arrow's box, as big as the floor trail's goal arrow (boxArrow's was 64)
BoxPointRules.LEAST = 84 -- real px: never smaller, so a small phone's arrow is still big and easy to tap
BoxPointRules.LIFT = 0.3 -- studs from the box's top to the arrow's tip at rest
BoxPointRules.BOB = 0.7 -- studs it bounces up
BoxPointRules.BEAT = 0.55 -- seconds a bounce takes (the other guide arrows' own)
BoxPointRules.REACH = 40 -- studs: a tap on the arrow opens the box from here, as a tap on the box itself does
BoxPointRules.GAP = 4 -- real px between the arrow and a tip: the tip's ink edge
BoxPointRules.KEEP = 12 -- real px a tip the arrow pushed away stays clear of it, so it never blinks at the edge
BoxPointRules.WORDS_GAP = 4 -- real px between the arrow and the words over it (boxWalkOpen)

-- How tall the words' pill over an arrow of `px` is, and the size of its text (real px): "Take" fills the pill's width.
function BoxPointRules.words(px: number): (number, number)
	return math.floor(px * 0.42 + 0.5), math.floor(px * 0.3 + 0.5)
end

-- The arrow's box in real px on a screen of `scale` (Kit.screenScale).
function BoxPointRules.size(scale: number): number
	return math.max(BoxPointRules.LEAST, math.floor(BoxPointRules.SIZE * scale + 0.5))
end

-- How far over the box's top the tip stands at `t` seconds; `still` (Reduced Motion) holds it at rest.
function BoxPointRules.lift(t: number, still: boolean): number
	if still then
		return BoxPointRules.LIFT
	end
	return BoxPointRules.LIFT
		+ BoxPointRules.BOB * math.abs(math.sin(t * math.pi / BoxPointRules.BEAT))
end

-- Whether the arrow's middle is on the screen: `tip` is its tip as the camera sees it (px, Z the depth ahead), `px` its
-- box, `view` the screen. While it is, no edge arrow points to the box too (issue 4642).
function BoxPointRules.onScreen(tip: Vector3, px: number, view: Vector2): boolean
	local middle = tip.Y - px / 2
	return tip.Z > 0 and tip.X >= 0 and tip.X <= view.X and middle >= 0 and middle <= view.Y
end

-- (switch boxTipClear, issue 5094) Whether the arrow meets the box `min` to `max` (px on the screen) anywhere in its
-- bounce: `low` and `high` are its tip at rest and at the top of it, as onScreen's `tip`. `keep`: px of air it needs too.
function BoxPointRules.meets(
	low: Vector3,
	high: Vector3,
	px: number,
	min: Vector2,
	max: Vector2,
	keep: number
): boolean
	return low.Z > 0
		and low.X + px / 2 + keep > min.X
		and low.X - px / 2 - keep < max.X
		and low.Y + keep > min.Y
		and high.Y - px - keep < max.Y
end

return table.freeze(BoxPointRules)
