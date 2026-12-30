--!strict
-- StarterStackRules (switch starterStack, issue 4747): what the Starter Pack's pile on the screen shows and where each
-- thing lies in it, and the colours of the rainbow its price and the 2x money button share (UI/Rainbow). Pure, so
-- tests/specs/StarterStackRules.spec.luau covers it.
local StarterRules = require(script.Parent:WaitForChild("StarterRules"))
local StarterViewRules = require(script.Parent:WaitForChild("StarterViewRules"))

local StarterStackRules = {}

StarterStackRules.FLAG = "starterStack"
StarterStackRules.SMALL_FLAG = "offerSmall" -- (issue 5134) the smaller pile, and the 2x money's price close under it
StarterStackRules.TITLE_FLAG = "starterTitle" -- (issue 5364) STARTER PACK over the pile, drawn by UI/StarterTitle
StarterStackRules.SIGN = "\u{E002}" -- Roblox's own Robux sign, a letter of its fonts (nothing to upload)

type IsOn = (flag: string) -> boolean

-- The offer's sizes, design px. `side` is the room right of the pile that the "i" stands in, `foot` how far the price
-- hangs under it, `time` and `price` the words' sizes, `dot` the "i",
-- `up` how far its tap reaches above the piece: far on a phone, where it would else cover the small pile's middle, which buys; little
-- where the goal card's Go stands right above. `title` is the size of the pack's name over the pile and `head` the room
-- it takes there; none without starterTitle.
export type Sizes = {
	pile: number,
	side: number,
	foot: number,
	time: number,
	price: number,
	dot: number,
	up: number,
	title: number?,
	head: number?,
}
local FULL: Sizes = { pile = 148, side = 26, foot = 26, time = 46, price = 46, dot = 32, up = 6 }
local SHORT: Sizes = { pile = 104, side = 20, foot = 18, time = 33, price = 33, dot = 26, up = 6 }
-- (offerSmall, issue 5134; Derek 2026-12-29: "too in the middle of screen and to big on mobile and prob all devices")
local FULL_SMALL: Sizes =
	{ pile = 96, side = 18, foot = 18, time = 28, price = 33, dot = 26, up = 6 }
local SHORT_SMALL: Sizes =
	{ pile = 74, side = 16, foot = 14, time = 22, price = 26, dot = 22, up = 24 }
-- (starterTitle, issue 5364) the name over the pile, which gives a little of its height for it and no width
local FULL_TITLE: Sizes = {
	pile = 88,
	side = 24,
	foot = 14,
	time = 26,
	price = 31,
	dot = 26,
	up = 6,
	title = 24,
	head = 48,
}
local SHORT_TITLE: Sizes = {
	pile = 66,
	side = 22,
	foot = 10,
	time = 20,
	price = 25,
	dot = 22,
	up = 29,
	title = 18,
	head = 37,
}

-- The sizes on this screen: `short` is a phone held sideways (Kit.screenScale).
function StarterStackRules.sizes(isOn: IsOn, short: boolean): Sizes
	if isOn(StarterStackRules.SMALL_FLAG) then
		if isOn(StarterStackRules.TITLE_FLAG) then
			return if short then SHORT_TITLE else FULL_TITLE
		end
		return if short then SHORT_SMALL else FULL_SMALL
	end
	return if short then SHORT else FULL
end

-- One thing in the pile. `x` and `y` are its middle and `side` its square, in shares of the pile's square; a later one
-- lies on top.
export type Piece = { icon: string, x: number, y: number, side: number, turn: number }

type Slot = { x: number, y: number, side: number, turn: number }
-- two at the back, one at the front's right, and the biggest in front of them all
local BACK_LEFT: Slot = { x = 0.27, y = 0.46, side = 0.66, turn = -8 }
local BACK_RIGHT: Slot = { x = 0.7, y = 0.44, side = 0.72, turn = 6 }
local FRONT_RIGHT: Slot = { x = 0.75, y = 0.71, side = 0.6, turn = 4 }
local FRONT: Slot = { x = 0.37, y = 0.68, side = 0.78, turn = 0 }
local FRONT_ALONE: Slot = { x = 0.5, y = 0.68, side = 0.78, turn = 0 } -- the pack with no pet of its own

-- the pile shows pictures only, so it asks no pass for its price
local function noPrice(_key: string): unknown
	return nil
end

-- The pile for the pack as it is now (StarterRules.contents, and Midas with starterPet): every thing in it, once.
function StarterStackRules.pile(isOn: IsOn): { Piece }
	local coins: string? = nil
	local rest: { string } = {}
	for _, item in StarterViewRules.items(noPrice, isOn) do
		if item.key == "DoubleCoins" or item.key == "TripleCoins" then
			coins = item.icon
		elseif item.key == "SecondPetSlot" then
			table.insert(rest, 1, item.icon)
		else
			table.insert(rest, item.icon)
		end
	end
	local out: { Piece } = {}
	local function lay(icon: string?, slot: Slot)
		if icon then
			table.insert(out, {
				icon = icon,
				x = slot.x,
				y = slot.y,
				side = slot.side,
				turn = slot.turn,
			})
		end
	end
	lay(rest[2], BACK_LEFT)
	lay(coins, BACK_RIGHT)
	if isOn(StarterViewRules.PET_FLAG) then
		lay(rest[1], FRONT_RIGHT)
		lay(StarterViewRules.PET_ICON, FRONT)
	else
		lay(rest[1], FRONT_ALONE)
	end
	return out
end

-- Whether the Starter Pack's offer is the pile: not while the launch coin offer has its spot.
function StarterStackRules.on(isOn: IsOn, coinOffer: boolean): boolean
	return isOn(StarterStackRules.FLAG) and not coinOffer
end

-- "199" and the Robux sign.
function StarterStackRules.price(robux: number): string
	return `{robux} {StarterStackRules.SIGN}`
end

-- The time across the pile's top from the offer's note (StarterViewRules.hudNote), or nil for no time: only the 20
-- minutes are shown there, never "New player offer" or days.
function StarterStackRules.time(note: string?, isOn: IsOn): string?
	if note == nil or not isOn(StarterRules.TWENTY_FLAG) or not string.find(note, "^%d+:%d%d$") then
		return nil
	end
	return note
end

-- The rainbow. One turn of the colours is STEPS pictures of it, one every EVERY seconds: slow, so it draws the eye
-- without flashing. Light colours, each at least LEAST to 1 against the words' ink edge (the spec checks it).
StarterStackRules.STEPS = 60
StarterStackRules.EVERY = 0.1 -- seconds: 6 seconds a turn
StarterStackRules.SPAN = 0.7 -- how much of the rainbow the words show at once
StarterStackRules.LEAST = 3
local POINTS = 7 -- colours across the words
local STRONG = 0.62 -- how strong the colours are: 1 is a pure one, too dark in the blues
local BLUE, WIDE, LIGHTER = 0.68, 0.14, 0.2 -- the blues and violets are the darkest: lighter there

function StarterStackRules.colour(hue: number): Color3
	local at = hue % 1
	local near = math.max(0, 1 - math.abs(at - BLUE) / WIDE)
	return Color3.fromHSV(at, STRONG - LIGHTER * near, 1)
end

-- The colours across the words at step `step`, left to right.
function StarterStackRules.sweep(step: number): { Color3 }
	local out: { Color3 } = {}
	local from = (step % StarterStackRules.STEPS) / StarterStackRules.STEPS
	for index = 0, POINTS - 1 do
		table.insert(
			out,
			-- minus: the colours slide to the right
			StarterStackRules.colour(index / (POINTS - 1) * StarterStackRules.SPAN - from)
		)
	end
	return out
end

return table.freeze(StarterStackRules)
