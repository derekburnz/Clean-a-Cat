--!strict
-- WashLookRules: how a watched cat looks while he is washed, as it is sent to the game's owner (switch
-- ownerSpectateDirt, issue 4755). WashWatchRules sends the wash's step, camera and hand; this is what is on the cat:
-- the mud rubbed so far, the tangles brushed out, the wet coat, the claws cut, the parts still to brush, the foam and
-- the bow. Both lists travel inside the same wash, as buffers: bytes and no names, so a whole wash stays small.
--   * the Look goes whole with every wash (about 30 bytes), so watching can start at any moment;
--   * the Foam goes as what changed: each clump that came, grew or went, 10 bytes. All of it goes at the start and
--     every FOAM_ALL seconds, so a lost wash heals.
-- A clump's place is told from the biggest block of the body, head, tail or front leg it sits on, not from the room:
-- he turns, breathes and tilts his head by himself on each device. Pure: tests/specs/WashLookRules.spec.luau.
--   packLook(look) -> buffer      readLook(raw) -> Look?      nil when anything in it is not as it should be
--   packFoam(foam) -> buffer      readFoam(raw) -> Foam?
--   worn(look) -> (see, size)     a mud patch as see-through as `look` says, and its share of its full size then
--   group(name) -> number         the GROUPS index of a piece right under the cat, by its name
--   anchor(boxes) -> number?      which of a group's blocks its clumps are told from
--   merge(known, foam)            brings the owner's list of clumps up to date
local ScrubRules = require(script.Parent:WaitForChild("ScrubRules"))

local WashLookRules = {}

WashLookRules.FLAG = "ownerSpectateDirt"
WashLookRules.FOAM_ALL = 10 -- seconds between two washes that carry all of the foam
WashLookRules.MOST_PIECES = 32 -- mud patches at most; a cat has 20
WashLookRules.MOST_FOAM = 400 -- clumps in one wash; a full coat is 260 (FoamCoat.MAX)
WashLookRules.REACH = 24 -- studs: a clump is never further than this from the block it is told from
WashLookRules.MOST_SIZE = 2.55 -- studs across
WashLookRules.GONE = 0.99 -- a mud patch at this or more is off

-- The pieces right under a cat that move by themselves. A cat's other blocks are his body.
WashLookRules.GROUPS = table.freeze({ "Body", "Head", "Tail", "LegF1", "LegF2" })
-- The parts he is brushed in, by their bit (BrushPartsRules.PARTS has the same four).
WashLookRules.PARTS = table.freeze({ "Head", "Body", "Tail", "Paws" })
WashLookRules.WATER = table.freeze({ full = 0, low = 1, claws = 2 })

export type Look = {
	mud: { number }, -- each patch in number order: how see-through it is rubbed, 0 untouched to 1 gone
	tangles: number, -- a bit for each tangle in number order: brushed out
	claws: number, -- a bit for each long claw in number order: not on him, or cut
	wet: number, -- 0 dry to 1 just washed
	swept: number, -- the shines over his coat so far, and the sparkles: counted round, 0 to 255
	sparkled: number,
	brush: number, -- a bit for each of PARTS still to brush
	brushed: number, -- and for each that is done
	water: number, -- WATER: whole, seen through for the mud on his paws, or for his claws
	shaking: boolean, -- he shakes it off now
}

export type Clump = {
	id: number, -- the washer's own count
	group: number, -- the GROUPS index of what it sits on
	at: Vector3, -- from that group's anchor block, in that block's own space
	size: number, -- studs across; 0 when it is gone
}

export type Foam = {
	all: boolean, -- every clump there is: one that is not named is gone
	list: { Clump },
}

local HEAD = 10 -- the Look's bytes beside its mud
local ENTRY = 10
local STEPS = 256 -- a stud is told in this many

local function byte(share: number): number
	return math.floor(math.clamp(share, 0, 1) * 255 + 0.5)
end

function WashLookRules.packLook(look: Look): buffer
	local count = math.min(#look.mud, WashLookRules.MOST_PIECES)
	local out = buffer.create(HEAD + count)
	buffer.writeu8(out, 0, count)
	for index = 1, count do
		buffer.writeu8(out, index, byte(look.mud[index]))
	end
	local at = count + 1
	buffer.writeu16(out, at, look.tangles % 65536)
	buffer.writeu16(out, at + 2, look.claws % 65536)
	buffer.writeu8(out, at + 4, byte(look.wet))
	buffer.writeu8(out, at + 5, look.swept % 256)
	buffer.writeu8(out, at + 6, look.sparkled % 256)
	buffer.writeu8(out, at + 7, look.brush % 16 + (look.brushed % 16) * 16)
	buffer.writeu8(out, at + 8, look.water + (if look.shaking then 4 else 0))
	return out
end

function WashLookRules.readLook(raw: unknown): Look?
	if type(raw) ~= "buffer" then
		return nil
	end
	local from = raw :: buffer
	local size = buffer.len(from)
	if size < HEAD then
		return nil
	end
	local count = buffer.readu8(from, 0)
	if count > WashLookRules.MOST_PIECES or size ~= HEAD + count then
		return nil
	end
	local mud: { number } = {}
	for index = 1, count do
		mud[index] = buffer.readu8(from, index) / 255
	end
	local at = count + 1
	local parts = buffer.readu8(from, at + 7)
	local last = buffer.readu8(from, at + 8)
	if last >= 8 or last % 4 > WashLookRules.WATER.claws then
		return nil
	end
	return {
		mud = mud,
		tangles = buffer.readu16(from, at),
		claws = buffer.readu16(from, at + 2),
		wet = buffer.readu8(from, at + 4) / 255,
		swept = buffer.readu8(from, at + 5),
		sparkled = buffer.readu8(from, at + 6),
		brush = parts % 16,
		brushed = parts // 16,
		water = last % 4,
		shaking = last >= 4,
	}
end

function WashLookRules.packFoam(foam: Foam): buffer
	local count = math.min(#foam.list, WashLookRules.MOST_FOAM)
	local out = buffer.create(1 + ENTRY * count)
	buffer.writeu8(out, 0, if foam.all then 1 else 0)
	local most = WashLookRules.REACH
	for index = 1, count do
		local clump = foam.list[index]
		local at = 1 + ENTRY * (index - 1)
		buffer.writeu16(out, at, clump.id % 65536)
		buffer.writeu8(out, at + 2, clump.group)
		buffer.writeu8(
			out,
			at + 3,
			math.floor(math.clamp(clump.size, 0, WashLookRules.MOST_SIZE) * 100 + 0.5)
		)
		for axis, value in { clump.at.X, clump.at.Y, clump.at.Z } do
			local steps = math.floor(math.clamp(value, -most, most) * STEPS + 0.5)
			buffer.writei16(out, at + 2 + axis * 2, steps)
		end
	end
	return out
end

function WashLookRules.readFoam(raw: unknown): Foam?
	if type(raw) ~= "buffer" then
		return nil
	end
	local from = raw :: buffer
	local size = buffer.len(from)
	if size < 1 or (size - 1) % ENTRY ~= 0 or (size - 1) // ENTRY > WashLookRules.MOST_FOAM then
		return nil
	end
	local kind = buffer.readu8(from, 0)
	if kind > 1 then
		return nil
	end
	local list: { Clump } = {}
	local most = WashLookRules.REACH * STEPS
	for at = 1, size - 1, ENTRY do
		local group = buffer.readu8(from, at + 2)
		local x, y, z =
			buffer.readi16(from, at + 4), buffer.readi16(from, at + 6), buffer.readi16(from, at + 8)
		if
			group < 1
			or group > #WashLookRules.GROUPS
			or math.max(math.abs(x), math.abs(y), math.abs(z)) > most
		then
			return nil
		end
		table.insert(list, {
			id = buffer.readu16(from, at),
			group = group,
			size = buffer.readu8(from, at + 3) / 100,
			at = Vector3.new(x, y, z) / STEPS,
		})
	end
	return { all = kind == 1, list = list }
end

-- The size goes with the see-through (ScrubRules.wear and wearSize), so only one of the two is sent.
function WashLookRules.worn(look: number): (number, number)
	if look >= WashLookRules.GONE then
		return 1, 1
	end
	local first, last = ScrubRules.WEAR_FIRST, ScrubRules.WEAR_SEE_THROUGH
	local share = math.clamp((look - first) / (last - first), 0, 1)
	return math.max(look, 0), 1 - share * (1 - ScrubRules.WEAR_SMALL)
end

function WashLookRules.group(name: string): number
	for index, group in WashLookRules.GROUPS do
		if string.sub(name, -#group - 1) == "_" .. group then
			return index
		end
	end
	return 1
end

-- The biggest block; of two as big (the tail's) the one nearest the cat's middle. The blocks do not come in the same
-- order on two devices, so the order never counts.
function WashLookRules.anchor(boxes: { { volume: number, away: number } }): number?
	local most = 0
	for _, box in boxes do
		most = math.max(most, box.volume)
	end
	local best: number? = nil
	local near = math.huge
	for index, box in boxes do
		if box.volume >= most * 0.98 and box.away < near then
			best, near = index, box.away
		end
	end
	return best
end

function WashLookRules.merge(known: { [number]: Clump? }, foam: Foam)
	if foam.all then
		table.clear(known)
	end
	for _, clump in foam.list do
		known[clump.id] = if clump.size > 0 then clump else nil
	end
end

return table.freeze(WashLookRules)
