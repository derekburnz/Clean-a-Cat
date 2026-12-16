--!strict
-- RecapMiddleRules (switch recapMiddle, issue 3223). Derek's phone test, 2026-12-15: "the menus are off centred and
-- not using the entire screen still they are like towards the bottom", with a picture of the recap card ("Nice
-- wash!") in the bottom half of an iPhone 14, its foot on the screen's edge. Cause: recapCalm places the card by its
-- Next cat button, at the spot a four row card centred 33 px under the middle has it, so a card with fewer lines hung
-- down from the middle, and the card kept clear under the coin pill. With the switch on, the middle card:
--   * is one size on a screen: as tall as the four row card at least (`rowsMin` pads its rows), and on a phone as
--     wide as the wide card (rows two to a line), so every recap fills the same frame;
--   * sits in the middle of the room under Roblox's top bar, both ways (`middle`), so Next cat keeps one spot because
--     the frame does, not because the card hangs from it;
--   * grows with the room on a phone (`scale`), as far as its X and a small edge allow;
--   * has the coin pill and the goal card step away while it shows, as they do for a window (UI/init).
-- Pure, so tests/specs/RecapMiddleRules.spec.luau covers it; UI/Recap and UI/init read it.
local RecapMiddleRules = {}

RecapMiddleRules.FLAG = "recapMiddle"
-- It stands on recapCalm: that switch ends the foot with Next cat and places the card by it.
RecapMiddleRules.CALM_FLAG = "recapCalm"

RecapMiddleRules.X_OUT = 20 -- design px the X stands out past the card's top and right (UI/Recap's CLOSE_OUT)
RecapMiddleRules.EDGE = 4 -- real px kept clear between the card (with its X) and the room's edge
RecapMiddleRules.GROW_MAX = 1.25 -- the most the card grows over the screen's own scale

function RecapMiddleRules.on(isOn: (name: string) -> boolean): boolean
	return isOn(RecapMiddleRules.FLAG) and isOn(RecapMiddleRules.CALM_FLAG)
end

-- The card's scale: `base` (the screen's own, Kit.screenScale) on a big screen, and on a `short` one (a phone) as
-- large as a card `width` by `ref` design px fits the room (`roomW` by `roomH` real px) with its X standing out at
-- the top and the right, the card in the middle. Never under `base`, never over GROW_MAX times it.
function RecapMiddleRules.scale(
	base: number,
	short: boolean,
	roomW: number,
	roomH: number,
	width: number,
	ref: number
): number
	if not short or base <= 0 or width <= 0 or ref <= 0 then
		return base
	end
	local out, edge = RecapMiddleRules.X_OUT, RecapMiddleRules.EDGE
	local fit =
		math.min((roomW - 2 * edge) / (width + 2 * out), (roomH - 2 * edge) / (ref + 2 * out))
	return math.clamp(fit, base, base * RecapMiddleRules.GROW_MAX)
end

-- The least height of the card's rows, design px, so the card is `ref` tall whatever its rows: `ref` less the band,
-- the body's padding, the stars and the foot (RecapCalmRules.refHeight's own sum). 0 when the card is taller already.
function RecapMiddleRules.rowsMin(
	ref: number,
	band: number,
	pad: number,
	star: number,
	button: number
): number
	return math.max(0, ref - (band + (pad - 4) + star + 8 + 8 + (button + 6) + pad))
end

-- The middle of the room, real px: `at` is its top left corner, `size` its size.
function RecapMiddleRules.middle(at: Vector2, size: Vector2): Vector2
	return at + size / 2
end

return table.freeze(RecapMiddleRules)
