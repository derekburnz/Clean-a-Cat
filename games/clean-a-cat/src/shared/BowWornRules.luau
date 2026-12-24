--!strict
-- BowWornRules (switch bowInPictures, issue 4165; Derek, 2026-12-23: "the bow is missing from pictures of cats").
-- A washed cat's pictures (the photo's print on the screen, the result card's clean picture) were the cat's stock
-- clean portrait, so the bow just tied on was never in them. With the switch on those pictures draw the bow worn in
-- this wash over the portrait: the colour picked at the tub and the tier in use, on the head's top corner where the
-- model wears it. One picture per bow (15: three colours by four tiers, the Golden one also without its fan for a cat
-- with a head piece, as Spa/BowFit leaves it off) serves every cat, because BowWornPlaces (written by the script that
-- renders both, assets/clean-a-cat/blender/ui_renders.py) says where each cat's portrait has its bow slot.
-- Pure, so tests/specs/BowWornRules.spec.luau covers it. Looks only: nothing here is sent or saved.
--
--   BowWornRules.key(cat, bowId) -> string?      which bow picture ("PinkDouble"), nil when that cat wears none
--   BowWornRules.image(key) -> string            its name in UI/PortraitIds ("BowWorn_PinkDouble")
--   BowWornRules.place(cat, bowId, share?) -> Place?
--                                                the bow picture's square on the cat's portrait tile
--   BowWornRules.worn(cat) -> string?            the bow id a wash model wears now (its WornBow's BowId), nil when none
local BowWornPlaces = require(script.Parent:WaitForChild("BowWornPlaces"))

local BowWornRules = {}

BowWornRules.FLAG = "bowInPictures"
BowWornRules.PREFIX = "BowWorn_"
BowWornRules.NAME = "WornBow" -- Spa/BowFit's name for the bow model in the cat's head
BowWornRules.ID = "BowId" -- the attribute BowFit writes on it
BowWornRules.MAX_ID = 40 -- a bow id is never longer; anything longer is not one

export type Place = {
	key: string,
	x: number, -- the square's middle, of the tile's width from its left
	y: number, -- and of its height from its top
	size: number, -- the square's side, of the tile's side
	turn: number, -- degrees clockwise about the square's middle
}

-- Which picture shows bow `bowId` ("BowPink", "BowMintDouble": SpaRules.BOWS with a BowRules look) on `cat`.
function BowWornRules.key(cat: unknown, bowId: unknown): string?
	if type(cat) ~= "string" or type(bowId) ~= "string" or #bowId > BowWornRules.MAX_ID then
		return nil
	end
	local at: { number }? = BowWornPlaces.CATS[cat]
	local key = string.match(bowId, "^Bow(%a+)$")
	if at == nil or key == nil then
		return nil
	end
	if at[5] == 1 and BowWornPlaces.BOWS[key .. "NoFan"] ~= nil then
		key ..= "NoFan"
	end
	if BowWornPlaces.BOWS[key] == nil then
		return nil
	end
	return key
end

function BowWornRules.image(key: string): string
	return BowWornRules.PREFIX .. key
end

-- Where the bow picture goes on a portrait tile whose picture fills `share` of it, centred (UI/Portraits draws it at
-- 0.92). The picture's bow slot meets the portrait's, the bow is as big as the model's is beside that cat, and it is
-- turned as that cat wears it. A bow that would hang past the tile's edge is moved in by just that much, so nothing
-- pokes out of the frame; one wider than the tile is centred on that side.
function BowWornRules.place(cat: unknown, bowId: unknown, share: number?): Place?
	local key = BowWornRules.key(cat, bowId)
	if key == nil then
		return nil
	end
	local bow = BowWornPlaces.BOWS[key]
	local at = BowWornPlaces.CATS[cat :: string]
	local size = bow[3] * at[3]
	local turn = at[4]
	local angle = math.rad(turn)
	local cos, sin = math.cos(angle), math.sin(angle)
	-- a point of the bow picture (0 to 1) on the portrait, turned about the slot
	local function on(px: number, py: number): (number, number)
		local dx, dy = (px - bow[1]) * size, (py - bow[2]) * size
		return at[1] + dx * cos - dy * sin, at[2] + dx * sin + dy * cos
	end
	local x, y = on(0.5, 0.5)
	local left: number, top: number = math.huge, math.huge
	local right: number, bottom: number = -math.huge, -math.huge
	for _, corner in
		{ { bow[4], bow[5] }, { bow[6], bow[5] }, { bow[4], bow[7] }, { bow[6], bow[7] } }
	do
		local cx, cy = on(corner[1], corner[2])
		left = math.min(left, cx)
		right = math.max(right, cx)
		top = math.min(top, cy)
		bottom = math.max(bottom, cy)
	end
	local k = math.clamp(share or 1, 0.1, 1)
	local function tile(value: number): number
		return 0.5 + (value - 0.5) * k
	end
	-- how far to move a span of the portrait so it stays on the tile
	local function keep(from: number, to: number): number
		local low: number, high: number = tile(from), tile(to)
		if high - low >= 1 then
			return 0.5 - (low + high) / 2
		elseif low < 0 then
			return -low
		elseif high > 1 then
			return 1 - high
		end
		return 0
	end
	return {
		key = key,
		x = tile(x) + keep(left, right),
		y = tile(y) + keep(top, bottom),
		size = size * k,
		turn = turn,
	}
end

-- The bow id on the bow model `cat` wears (Spa/BowFit puts it in the head as WornBow), nil when he wears none.
function BowWornRules.worn(cat: Instance?): string?
	local bow = if cat then cat:FindFirstChild(BowWornRules.NAME, true) else nil
	local id = if bow then bow:GetAttribute(BowWornRules.ID) else nil
	if type(id) == "string" and id ~= "" and #id <= BowWornRules.MAX_ID then
		return id
	end
	return nil
end

return table.freeze(BowWornRules)
