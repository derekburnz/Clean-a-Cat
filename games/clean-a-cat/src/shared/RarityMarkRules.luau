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
-- (switch rarityRing, issue 1923; Derek 2026-12-06: "no need for both the circle with colored background and symbol
-- juts choose one or the other"; Design-Agent's pick: keep the coloured circle round the face, drop the badge). With
-- it on the tag is the face in its ring and nothing else, and where the cats are close on screen a smaller face
-- stands in for the gem. The rarity's shape stays where there is no coloured circle (lists and chips).
RarityMarkRules.RING_FLAG = "rarityRing"
RarityMarkRules.SMALL_FACE = 26 -- px: the face where cats are close on screen
RarityMarkRules.RING_SIZE = Vector2.new(
	RarityMarkRules.FACE + 2 * RarityMarkRules.RING,
	RarityMarkRules.FACE + 2 * RarityMarkRules.RING
)
RarityMarkRules.RING_ROOM_FULL = RarityMarkRules.RING_SIZE.X + RarityMarkRules.GAP
RarityMarkRules.RING_ROOM_SMALL = RarityMarkRules.SMALL_FACE
	+ 2 * RarityMarkRules.RING
	+ RarityMarkRules.GAP
-- (issue 1922, Derek 2026-12-06: "cat take bubble now overlaps patience bar") On a counter cat's model (set on this
-- device by CounterCardController): Vector2(studs over the card's adornee, px over that) where the top of the cat's
-- heart bar and tag is, so the Take pill rests its bottom there and never covers them.
RarityMarkRules.OVER_ATTRIBUTE = "CardTop"
-- (switch tagAlways, issue 3286; Derek 2026-12-16: "always show cat bubbles of what the cats are when in spa area but
-- make them smaller further away you are also they seem a little too big up close") With it on the tag shows from
-- anywhere in the spa, never drops to nothing where the cats are close on screen, and its size follows how far the
-- camera is: NEAR_SCALE of the old size up to NEAR_STUDS away, then smaller in step with the cat itself, never under
-- MIN_SCALE so the face still reads.
RarityMarkRules.ALWAYS_FLAG = "tagAlways"
RarityMarkRules.SPA_FAR = 80 -- studs: the whole spa from any corner of it, and not the town beyond (the ring is 150)
RarityMarkRules.NEAR_SCALE = 0.85 -- up close: the 40 px face is 34
RarityMarkRules.NEAR_STUDS = 16 -- the camera at the counter is nearer than this
RarityMarkRules.MIN_SCALE = 0.45 -- far off: an 18 px face
RarityMarkRules.SCALE_STEP = 0.025 -- sizes go in steps of this, so a tag is redrawn only when it would show
-- (switch tagBig, issue 3492, with tagAlways; Derek 2026-12-17: "also make the bubbles at least 2x bigger") With it on
-- every size scaleAt gives is BIG_BY times as big: 1.7 up close (a 68 px face), never under 0.9 far off.
RarityMarkRules.BIG_FLAG = "tagBig"
RarityMarkRules.BIG_BY = 2
-- (switch tagInside, issue 3875, with tagAlways; Derek 2026-12-22: "cat bubbles show too far away outside spa") With
-- it on the tags show only while the player is in their own spa (its roof over them, client/Spa/OwnRoof): the tag is
-- drawn on top of everything, so from the town it showed through the spa's front wall.
RarityMarkRules.INSIDE_FLAG = "tagInside"
RarityMarkRules.OUT_SECONDS = 0.4 -- out from under the roof this long before the tags go: a gap overhead is no exit
-- (switch tagOneSize, issue 4586, with tagAlways and rarityRing; Derek 2026-12-25: "The changing of cat sizes, like the
-- icons at the counter on mobile, looks odd. Just keep it one steady size.") With it on the tag is one size wherever
-- the camera is: no shrinking with distance, no small face where the cats are close on screen, no pulse. The size
-- comes from the screen's height alone: ONE_LEAST on a phone (a 36 px face, the biggest that keeps neighbours apart
-- at the counter from the middle of the spa), more on a taller screen, never over ONE_MOST (tagBig's size up close).
RarityMarkRules.ONE_FLAG = "tagOneSize"
RarityMarkRules.ONE_LEAST = 0.9
RarityMarkRules.ONE_MOST = 1.7
RarityMarkRules.ONE_HEIGHT = 390 -- px: the phone screen height ONE_LEAST is for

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

-- The shapes that are one of the HUD's pictures (HUD/Icons); the others are drawn in code. The leaf is Model-Agent's
-- picture since its group upload (issue 1724, 2026-12-07).
RarityMarkRules.ICONS = table.freeze({
	leaf = "Leaf",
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
-- With `ring` (rarityRing) "gem" is the smaller face, and the rooms are the ring tag's.
-- With `always` (tagAlways) the tags are `scale` of their size, so the rooms are too, and "none" is never the
-- answer: the least that shows is "gem".
function RarityMarkRules.mode(
	room: number?,
	was: Mode?,
	ring: boolean?,
	always: boolean?,
	scale: number?
): Mode
	if room == nil then
		return "full"
	end
	if room ~= room then
		return was or "full"
	end
	local by = if always then scale or 1 else 1
	local full = by * if ring then RarityMarkRules.RING_ROOM_FULL else RarityMarkRules.ROOM_FULL
	local small = by * if ring then RarityMarkRules.RING_ROOM_SMALL else RarityMarkRules.ROOM_GEM
	local slackFull = if was == "full" then 0 else RarityMarkRules.ROOM_SLACK
	if room >= full + slackFull then
		return "full"
	end
	local slackGem = if was == "none" then RarityMarkRules.ROOM_SLACK else 0
	if room >= small + slackGem or always then
		return "gem"
	end
	return "none"
end

-- Is the tag shown all over the spa and sized by distance, for `isOn`?
function RarityMarkRules.always(isOn: (string) -> boolean): boolean
	return isOn(RarityMarkRules.ALWAYS_FLAG)
end

-- (tagAlways) The tag's scale with the camera `distance` studs from the cat: NEAR_SCALE up to NEAR_STUDS, then down
-- as one over the distance (as the cat itself shrinks on screen), never under MIN_SCALE; in steps of SCALE_STEP.
-- NEAR_SCALE for a distance that is not a number. With `big` (tagBig) all of it times BIG_BY.
function RarityMarkRules.scaleAt(distance: unknown, big: boolean?): number
	local by = if big == true then RarityMarkRules.BIG_BY else 1
	if
		type(distance) ~= "number"
		or distance ~= distance
		or distance <= RarityMarkRules.NEAR_STUDS
	then
		return by * RarityMarkRules.NEAR_SCALE
	end
	local raw = RarityMarkRules.NEAR_SCALE * RarityMarkRules.NEAR_STUDS / distance
	local stepped = math.floor(raw / RarityMarkRules.SCALE_STEP + 0.5) * RarityMarkRules.SCALE_STEP
	return by * math.clamp(stepped, RarityMarkRules.MIN_SCALE, RarityMarkRules.NEAR_SCALE)
end

-- Are the tags BIG_BY times their tagAlways size, for `isOn`? Only with tagAlways, which sizes them.
function RarityMarkRules.big(isOn: (string) -> boolean): boolean
	return isOn(RarityMarkRules.BIG_FLAG) and RarityMarkRules.always(isOn)
end

-- Is the tag one steady size, for `isOn`? Only with tagAlways (its tags can be sized) and rarityRing (the face alone).
function RarityMarkRules.oneSize(isOn: (string) -> boolean): boolean
	return isOn(RarityMarkRules.ONE_FLAG)
		and RarityMarkRules.always(isOn)
		and RarityMarkRules.ring(isOn)
end

-- (tagOneSize) The tag's one scale on a screen `height` px tall, in steps of SCALE_STEP. ONE_LEAST for a height that is
-- not a number.
function RarityMarkRules.oneScale(height: unknown): number
	if type(height) ~= "number" or height ~= height then
		return RarityMarkRules.ONE_LEAST
	end
	local raw = RarityMarkRules.ONE_LEAST * height / RarityMarkRules.ONE_HEIGHT
	local stepped = math.floor(raw / RarityMarkRules.SCALE_STEP + 0.5) * RarityMarkRules.SCALE_STEP
	return math.clamp(stepped, RarityMarkRules.ONE_LEAST, RarityMarkRules.ONE_MOST)
end

-- Do the tags show only from inside the spa, for `isOn`? Only with tagAlways, whose reach goes past the front wall.
function RarityMarkRules.insideOnly(isOn: (string) -> boolean): boolean
	return isOn(RarityMarkRules.INSIDE_FLAG) and RarityMarkRules.always(isOn)
end

-- (tagInside) Are the tags hidden `outFor` seconds after the own spa's roof was last over the player? 0 under it.
function RarityMarkRules.hiddenOutside(outFor: number): boolean
	return outFor >= RarityMarkRules.OUT_SECONDS
end

-- Is the tag the face in its ring alone, for `isOn`?
function RarityMarkRules.ring(isOn: (string) -> boolean): boolean
	return isOn(RarityMarkRules.RING_FLAG)
end

-- The whole tag's size in px: the face and its ring with `ring`, else with the gem's corner too.
function RarityMarkRules.size(ring: boolean?): Vector2
	return if ring then RarityMarkRules.RING_SIZE else RarityMarkRules.SIZE
end

-- How many px tall the part of the tag that shows in `mode` is, up from the tag's bottom edge: 0 for none.
function RarityMarkRules.tall(mode: Mode?, ring: boolean?): number
	if mode == "none" or mode == nil then
		return 0
	elseif mode == "gem" then
		return if ring
			then RarityMarkRules.SMALL_FACE + 2 * RarityMarkRules.RING
			else RarityMarkRules.GEM + 2 * RarityMarkRules.GEM_EDGE
	end
	return RarityMarkRules.size(ring).Y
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
-- `scale` (tagAlways) is the tag's scale: a smaller tag is moved up more of its own heights to rest in the same place.
-- `barTall` (tagOneSize) is the slim bar's height when it is px alone (CounterCardRules.oneBar).
function RarityMarkRules.offset(
	place: unknown,
	slim: boolean?,
	ring: boolean?,
	scale: number?,
	barTall: number?
): (number, number)
	local height = RarityMarkRules.size(ring).Y * (scale or 1)
	if slim and barTall then
		local px = barTall * (0.5 + CounterCardRules.slimLift(place)) + RarityMarkRules.GAP
		return CounterCardRules.SLIM_UP, 0.5 + px / height
	elseif slim then
		-- the bar is SLIM_SIZE.Y studs plus SLIM_PX.Y px tall, and lifted slimLift of that on screen
		local lift = CounterCardRules.slimLift(place)
		local studs = CounterCardRules.SLIM_UP + CounterCardRules.SLIM_SIZE.Y * (0.5 + lift)
		local px = CounterCardRules.SLIM_PX.Y * (0.5 + lift) + RarityMarkRules.GAP
		return studs, 0.5 + px / height
	end
	return CounterCardRules.up(place, false),
		0.5 + (CounterCardRules.SIZE.Y / 2 + RarityMarkRules.GAP) / height
end

-- (issue 1922) Where the top of everything over the cat at counter `place` is: studs over the cat's pivot and px
-- over that, with GAP px of air. `mode` is how much of the tag shows (nil for no tag at all). The Take pill rests
-- its bottom edge there. `scale` (tagAlways) is the tag's scale, `barTall` (tagOneSize) the px bar's height.
function RarityMarkRules.over(
	place: unknown,
	slim: boolean?,
	mode: Mode?,
	ring: boolean?,
	scale: number?,
	barTall: number?
): Vector2
	local studs: number, px: number
	if slim and barTall then
		studs = CounterCardRules.SLIM_UP
		px = barTall * (0.5 + CounterCardRules.slimLift(place)) + RarityMarkRules.GAP
	elseif slim then
		local lift = CounterCardRules.slimLift(place)
		studs = CounterCardRules.SLIM_UP + CounterCardRules.SLIM_SIZE.Y * (0.5 + lift)
		px = CounterCardRules.SLIM_PX.Y * (0.5 + lift) + RarityMarkRules.GAP
	else
		studs = CounterCardRules.up(place, false)
		px = CounterCardRules.SIZE.Y / 2 + RarityMarkRules.GAP
	end
	local tag = RarityMarkRules.tall(mode, ring) * (scale or 1)
	if tag > 0 then
		px += tag + RarityMarkRules.GAP
	end
	return Vector2.new(studs, px)
end

return table.freeze(RarityMarkRules)
