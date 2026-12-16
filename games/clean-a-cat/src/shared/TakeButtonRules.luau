--!strict
-- TakeButtonRules: the steady Take button (switch takeButton, issue 3296). Derek on his phone, 2026-12-16: "pickup
-- button is not that easy to click on mobile should be frictionless like a button to take in middle of screen ish
-- like on top of the cat or right below it", then "doesn't need to be bigger just easier to click and see".
--
-- What made the pill hard to hit: it hung over the cat's heart bar in the world, so it moved on the screen with every
-- camera turn and step; it showed only within 10 studs; and its tap was exactly its 44 px.
-- With the switch on the take is one button on the screen (UI/HUD/TakeButton): always at the same spot, the middle
-- across and a little under the middle down, where the cat is seen when the player faces the counter; it shows from
-- as far as a tap on the cat reaches (REACH), and one press walks up and takes the cat. The pill is as tall as before
-- (44 px); the tap around it is wider (PAD). The pill over the cat is not drawn meanwhile, so there is one thing to
-- press. A keyboard's key and a gamepad's button press it too and show on it. Pure, so tests/specs covers it.

local TakeButtonRules = {}

TakeButtonRules.FLAG = "takeButton"
TakeButtonRules.NEEDS = "takeSteady" -- its pick of one counter cat is the cat the button takes
-- studs: CarryController's CLICK_REACH_COUNTER, the reach of a tap on the cat itself, so both show the same cats
TakeButtonRules.REACH = 32
TakeButtonRules.HEIGHT = 44 -- design px: the pill, as tall as the pill over the cat was
TakeButtonRules.MIN_HEIGHT = 44 -- real px: a thumb's tap
TakeButtonRules.PAD = Vector2.new(18, 12) -- real px of tap on each side of the pill, which shows nothing
TakeButtonRules.AT = 0.66 -- the pill's middle, as a share of the screen's height
TakeButtonRules.FLOOR = 8 -- real px kept clear under the tap, on a very short screen
TakeButtonRules.TEXT = 22 -- design px
TakeButtonRules.MIN_TEXT = 18 -- real px
TakeButtonRules.AGAIN_SECONDS = 0.5 -- a second press (the key and the button at once, a double tap) inside this is one

-- Whether the button shows: the switch and takeSteady on, a counter cat picked within REACH, the cat waiting to be
-- taken (`waiting`: at the door, or held for Suds's tip), the player not already walking up, and prompts allowed (no
-- window open, not in the wash).
function TakeButtonRules.shows(
	on: boolean,
	away: number?,
	waiting: boolean,
	walking: boolean,
	promptsOn: boolean
): boolean
	if not on or away == nil or away ~= away then
		return false
	end
	return away <= TakeButtonRules.REACH and waiting and not walking and promptsOn
end

-- The pill's height in real px at screen scale `scale`.
function TakeButtonRules.height(scale: number): number
	return math.max(TakeButtonRules.MIN_HEIGHT, math.floor(TakeButtonRules.HEIGHT * scale + 0.5))
end

-- The words' size in real px at screen scale `scale`.
function TakeButtonRules.text(scale: number): number
	return math.max(TakeButtonRules.MIN_TEXT, math.floor(TakeButtonRules.TEXT * scale + 0.5))
end

-- Where the pill's middle stands from the top of a screen `screenHeight` real px tall, for a pill `height` tall: AT
-- of the way down, and never so low that its tap would leave the screen.
function TakeButtonRules.middle(screenHeight: number, height: number): number
	local at = math.floor(screenHeight * TakeButtonRules.AT + 0.5)
	local lowest = screenHeight - TakeButtonRules.FLOOR - TakeButtonRules.PAD.Y - height / 2
	return math.max(math.min(at, math.floor(lowest)), math.ceil(height / 2 + TakeButtonRules.PAD.Y))
end

-- What the button shows for the way the player plays (`input`: Enum.PreferredInput's name): "pad" a gamepad's
-- button picture, "key" a keyboard's key, "none" on a touch screen, where the button itself is tapped.
function TakeButtonRules.hint(input: string?): "pad" | "key" | "none"
	if input == "Gamepad" then
		return "pad"
	elseif input == "KeyboardAndMouse" then
		return "key"
	end
	return "none"
end

-- Whether a press at `now` counts, given the last one that did at `last` (os.clock seconds).
function TakeButtonRules.counts(now: number, last: number?): boolean
	return last == nil or now - last >= TakeButtonRules.AGAIN_SECONDS or now < last
end

return TakeButtonRules
