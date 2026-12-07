--!strict
-- RarityMarkRules: the small tag over each cat waiting on the counter that tells the cats apart and shows each one's
-- rarity at a glance (switch rarityMark, issue 1724; Derek 2026-12-04: "make something so its easier to differentiate
-- between cats waiting" and "be able to differntiate between rarity of cats should be obvious also"). Design-Agent's
-- spec is docs/design/clean-a-cat/features/rarity-mark.md.
--
-- The tag is the cat's own round face (its portrait at its dirt level, so the clean coat is not given away) with a
-- ring in the rarity's colour, and a round gem on the face's lower right corner: the rarity's colour again and a white
-- shape inside, so a child who cannot tell the colours apart still reads it. Pictures only, not pressable, nothing
-- new on the server: the cat's kind gives its rarity. It shows what a cat already is, so it carries no chance words
-- or numbers. It rides just over the cat's heart bar (CounterCardRules) and moves up with it.
-- Pure, so tests/specs/RarityMarkRules.spec.luau covers it; UI/RarityTag draws it, CounterCardController places it.
local CounterCardRules = require(script.Parent:WaitForChild("CounterCardRules"))

local RarityMarkRules = {}

RarityMarkRules.FLAG = "rarityMark"
RarityMarkRules.FACE = 40 -- px: the round portrait
RarityMarkRules.FACE_MIN = 36
RarityMarkRules.GEM = 28 -- px: the round badge
RarityMarkRules.GEM_MIN = 24
RarityMarkRules.RING = 3 -- px: the face's ring in the rarity's colour
RarityMarkRules.GEM_EDGE = 2 -- px: the gem's ink edge
RarityMarkRules.OVERLAP = 18 -- px of the gem that sits on the face, each way
-- the whole tag, in px: the face plus the part of the gem that pokes out to the right and below
RarityMarkRules.SIZE = Vector2.new(
	RarityMarkRules.FACE + RarityMarkRules.GEM - RarityMarkRules.OVERLAP,
	RarityMarkRules.FACE + RarityMarkRules.GEM - RarityMarkRules.OVERLAP
)
RarityMarkRules.GAP = 3 -- px between the heart bar's top and the tag's bottom
RarityMarkRules.PULSE_SCALE = 1.15
RarityMarkRules.PULSE_SECONDS = 0.3
-- The tag is a fixed size on screen, so from far off on a phone six tags over six cats ran into each other (Studio
-- check of 2026-12-06, iPhone 14). How much of the tag shows goes by the room on screen between two counter cats:
-- the whole tag, only its gem, or nothing.
RarityMarkRules.ROOM_FULL = RarityMarkRules.SIZE.X + RarityMarkRules.GAP -- px between two cats for whole tags
RarityMarkRules.ROOM_GEM = RarityMarkRules.GEM + 2 * RarityMarkRules.GEM_EDGE + RarityMarkRules.GAP -- for gems only
RarityMarkRules.ROOM_SLACK = 4 -- px more than that to grow back, so a tag at the edge does not flicker
RarityMarkRules.ROOM_SECONDS = 0.2 -- how often the room is measured

export type Shape = "dot" | "leaf" | "diamond" | "star" | "crown" | "sparkle"
export type Mode = "full" | "gem" | "none"

-- The gem's shape by rarity. A rarity not listed (a new one) is a dot.
local SHAPES: { [string]: Shape } = {
	Common = "dot",
	Uncommon = "leaf",
	Rare = "diamond",
	Epic = "star",
	Legendary = "crown",
	Special = "sparkle",
}
RarityMarkRules.SHAPES = table.freeze(SHAPES)

-- The shapes that are one of the HUD's pictures (HUD/Icons); the others are drawn in code. The leaf is a rounded
-- square in code until Model-Agent's picture is through the image gate.
RarityMarkRules.ICONS = table.freeze({
	star = "Star",
	crown = "Crown",
	sparkle = "Sparkle",
}) :: { [string]: string }

-- The rarities whose tag gives one soft pulse as the cat is set on the counter: Rare or better.
RarityMarkRules.PULSES = table.freeze({
	Rare = true,
	Epic = true,
	Legendary = true,
	Special = true,
}) :: { [string]: boolean }

-- Is the tag on, for `isOn` (LiveFlags.isOn)? It rides on the counter's cards, so it needs theirs too.
function RarityMarkRules.on(isOn: (string) -> boolean): boolean
	return isOn(RarityMarkRules.FLAG) and CounterCardRules.on(isOn)
end

function RarityMarkRules.shape(rarity: unknown): Shape
	local shape: Shape? = if type(rarity) == "string" then RarityMarkRules.SHAPES[rarity] else nil
	return shape or "dot"
end

function RarityMarkRules.pulses(rarity: unknown): boolean
	return type(rarity) == "string" and RarityMarkRules.PULSES[rarity] == true
end

-- The tag's scale `t` seconds into its pulse: up to PULSE_SCALE and back; 1 before, after and with Reduced Motion.
function RarityMarkRules.pulse(t: number, reduced: boolean?): number
	if reduced == true or t ~= t or t <= 0 or t >= RarityMarkRules.PULSE_SECONDS then
		return 1
	end
	return 1
		+ (RarityMarkRules.PULSE_SCALE - 1)
			* math.sin(math.pi * t / RarityMarkRules.PULSE_SECONDS)
end

-- How much of each tag shows with `room` px on screen between the two counter cats nearest each other: "full" (face
-- and gem), "gem" (the gem alone, centred) or "none". `room` nil is one cat alone: the whole tag. `was` is what
-- shows now; growing back needs ROOM_SLACK px more than shrinking did.
function RarityMarkRules.mode(room: number?, was: Mode?): Mode
	if room == nil then
		return "full"
	end
	if room ~= room then
		return was or "full"
	end
	local slackFull = if was == "full" then 0 else RarityMarkRules.ROOM_SLACK
	if room >= RarityMarkRules.ROOM_FULL + slackFull then
		return "full"
	end
	local slackGem = if was == "none" then RarityMarkRules.ROOM_SLACK else 0
	if room >= RarityMarkRules.ROOM_GEM + slackGem then
		return "gem"
	end
	return "none"
end

-- The least distance in px between any two of `points` (the counter cats on screen), or nil with fewer than two.
function RarityMarkRules.room(points: { Vector2 }): number?
	local least: number? = nil
	for i = 1, #points do
		for j = i + 1, #points do
			local d = (points[i] - points[j]).Magnitude
			if d == d and (least == nil or d < least) then
				least = d
			end
		end
	end
	return least
end

-- The dirt level for the portrait: a whole level 1 to 4, or nil (the clean picture) for anything else.
function RarityMarkRules.dirt(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw < 1 then
		return nil
	end
	return math.min(math.floor(raw), 4)
end

-- Where the tag sits for the cat at counter `place`: studs over the cat's pivot, and how many of its own heights it
-- is moved up on screen (BillboardGui.SizeOffset.Y), so its bottom rests GAP px over the top of the heart bar and
-- every second place's tag rides up with its bar. `slim` is the slim heart bar (counterSlim), sized in studs plus px.
function RarityMarkRules.offset(place: unknown, slim: boolean?): (number, number)
	local height = RarityMarkRules.SIZE.Y
	if slim then
		-- the bar is SLIM_SIZE.Y studs plus SLIM_PX.Y px tall, and lifted slimLift of that on screen
		local lift = CounterCardRules.slimLift(place)
		local studs = CounterCardRules.SLIM_UP + CounterCardRules.SLIM_SIZE.Y * (0.5 + lift)
		local px = CounterCardRules.SLIM_PX.Y * (0.5 + lift) + RarityMarkRules.GAP
		return studs, 0.5 + px / height
	end
	return CounterCardRules.up(place, false),
		0.5 + (CounterCardRules.SIZE.Y / 2 + RarityMarkRules.GAP) / height
end

return table.freeze(RarityMarkRules)
