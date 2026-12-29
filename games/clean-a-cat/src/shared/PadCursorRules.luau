--!strict
-- PadCursorRules: the wash hand a gamepad moves (switch padWash, issue 3262; Derek 2026-12-16: "playing wash
-- minigames should all be easy" on a controller). In the close-up wash view the camera is held, so a gamepad's old
-- point, the middle of the screen, could never travel over the cat: scrub, foam and brush need travel, and the bows
-- and the photo camera are not in the middle. With the switch on the left stick moves a hand over the screen
-- (Spa/PadCursor) and ScrubController reads the hand's point for a gamepad press. Pure, so
-- tests/specs/PadCursorRules.spec.luau covers it.
--
--   PadCursorRules.push(x, y) -> (x, y)     the stick with its dead zone taken out and a soft start, each -1 to 1
--   PadCursorRules.stick(leftX, leftY, rightX, rightY) -> (x, y)   (padSticks, issue 5125) the stick pushed further
--   PadCursorRules.step(x, y, stickX, stickY, dt, width, height) -> (x, y)
--       where the hand is after `dt` seconds of the stick at (stickX, stickY) (up is +y, as Roblox reports it), kept
--       EDGE px inside a screen `width` by `height`; the speed is a share of the screen's height, so a TV and a
--       handheld cross the cat in the same time
--   PadCursorRules.home(catX, catY, width, height) -> (x, y)   where the hand first shows: on the cat when its point
--       is known and on the screen, else the middle
--   PadCursorRules.wants(on, input, closeUp, steppedOut, windowOpen) -> boolean   the hand shows
--   PadCursorRules.presses(key, hand) -> boolean   the gamepad button `key` (its KeyCode's name) holds the tool
--       down: the right trigger always (as before the switch), A only while the hand shows
--   PadCursorRules.phase(step, stage) -> string     (padGaps, issue 3707) the wash part under way, for the guide:
--       the later step's name ("claws", "dry", ...), "bow" for a fluffed cat, "photo" for a styled one, else the stage
--   PadCursorRules.guide(phase) -> (key, word)      (padGaps) the guide's button and word for that part: A and
--       "Press" where one press does it (the claws, the photo), the right trigger and "Hold" for the rest
--   PadCursorRules.learned(phase, held, presses) -> boolean   (padGaps) the guide has been used enough to go for
--       this part: LEARNED seconds of moving with the button held, or PRESSES presses where a press does it
local PadCursorRules = {}

PadCursorRules.FLAG = "padWash"
PadCursorRules.STICKS_FLAG = "padSticks"
PadCursorRules.DEAD = 0.18 -- of the stick's throw: a worn stick at rest never drifts the hand
PadCursorRules.SPEED = 0.8 -- screen heights a second at full throw: the cat is crossed in about half a second
PadCursorRules.SOFT = 1.6 -- the throw's power: small pushes are slower, for the claws and the bows
PadCursorRules.EDGE = 24 -- px the hand keeps from each side of the screen
PadCursorRules.TRIGGER = "ButtonR2"
PadCursorRules.PRESS = "ButtonA"
PadCursorRules.LEARNED = 3 -- seconds of moving the hand with the button held after which a hold guide goes
PadCursorRules.PRESSES = 2 -- presses after which a press guide goes
PadCursorRules.BEAT = "beat" -- (perfumeBeat) the perfume's rhythm game: the hand does not show, its buttons still press
PadCursorRules.BOW = "bowPress" -- (padBow, issue 5113) the bow, picked with one press; "bow" keeps the hold guide
PadCursorRules.BOW_MOVED = 0.5 -- studs: a bow bobs on its table, and only one that went further is a new aim
PadCursorRules.HOLD_WORD = "Hold"
PadCursorRules.PRESS_WORD = "Press"
-- (padGaps) the parts of a wash done with one press each
local PRESS_PHASES =
	table.freeze({ claws = true, photo = true, bowPress = true }) :: { [string]: boolean }

function PadCursorRules.push(x: number, y: number): (number, number)
	if x ~= x or y ~= y then
		return 0, 0
	end
	local throw = math.sqrt(x * x + y * y)
	if throw <= PadCursorRules.DEAD then
		return 0, 0
	end
	local share = math.min((throw - PadCursorRules.DEAD) / (1 - PadCursorRules.DEAD), 1)
	local size = share ^ PadCursorRules.SOFT
	return x / throw * size, y / throw * size
end

function PadCursorRules.stick(
	leftX: number,
	leftY: number,
	rightX: number,
	rightY: number
): (number, number)
	if rightX * rightX + rightY * rightY > leftX * leftX + leftY * leftY then
		return rightX, rightY
	end
	return leftX, leftY
end

local function keep(value: number, room: number): number
	local edge = math.min(PadCursorRules.EDGE, room / 2)
	return math.clamp(value, edge, room - edge)
end

function PadCursorRules.step(
	x: number,
	y: number,
	stickX: number,
	stickY: number,
	dt: number,
	width: number,
	height: number
): (number, number)
	local pushX, pushY = PadCursorRules.push(stickX, stickY)
	local reach = PadCursorRules.SPEED * height * math.clamp(dt, 0, 0.1)
	return keep(x + pushX * reach, width), keep(y - pushY * reach, height)
end

function PadCursorRules.home(
	catX: number?,
	catY: number?,
	width: number,
	height: number
): (number, number)
	if
		catX ~= nil
		and catY ~= nil
		and catX >= 0
		and catX <= width
		and catY >= 0
		and catY <= height
	then
		return keep(catX, width), keep(catY, height)
	end
	return width / 2, height / 2
end

function PadCursorRules.wants(
	on: boolean,
	input: string,
	closeUp: boolean,
	steppedOut: boolean,
	windowOpen: boolean
): boolean
	return on and input == "Gamepad" and closeUp and not steppedOut and not windowOpen
end

function PadCursorRules.presses(key: string, hand: boolean): boolean
	return key == PadCursorRules.TRIGGER or (hand and key == PadCursorRules.PRESS)
end

function PadCursorRules.phase(step: string?, stage: string?): string
	if step ~= nil and step ~= "" then
		return step
	end
	if stage == "fluffed" then
		return "bow"
	end
	if stage == "styled" then
		return "photo"
	end
	return stage or ""
end

function PadCursorRules.guide(phase: string): (string, string)
	if PRESS_PHASES[phase] then
		return PadCursorRules.PRESS, PadCursorRules.PRESS_WORD
	end
	return PadCursorRules.TRIGGER, PadCursorRules.HOLD_WORD
end

function PadCursorRules.learned(phase: string, held: number, presses: number): boolean
	if PRESS_PHASES[phase] then
		return presses >= PadCursorRules.PRESSES
	end
	return held >= PadCursorRules.LEARNED
end

return PadCursorRules
