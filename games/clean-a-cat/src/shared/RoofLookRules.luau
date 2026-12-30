--!strict
-- RoofLookRules (switch roofSplit, issue 3924; Derek 2026-12-22: "some wallpaper adds roof decorations that conflict
-- with the roof decorations spots so make it 2 seperate things like diamond roof and diamond wallpaper for example").
-- A spa look that also hangs something from the ceiling is two looks: the look itself (its walls, tree, wreath or
-- counter) and its roof look (`<Look>Roof`: the garlands, bunting, lanterns or ornaments), worn in the one roof slot
-- with Snowy roof (PassWearRules.THEME_GROUP), so only one set ever hangs.
--   * A roof look comes with its look: who owns the look owns its roof (PassWearRules.withRoofs). Nothing to buy.
--   * The advent star hangs in the middle of the ceiling, where a CatPass or pack roof has its middle lantern, disco
--     ball or crown: that one piece makes room while the star is on (`isCentre`).
--   * The ceiling's and roof's colour stays with the wall look (ceilingLooks, roofLooks): colour never overlaps.
-- Needs wearSlots (the roof slot). Pure, so tests/specs/RoofLookRules.spec.luau covers it.

local RoofLookRules = {}

RoofLookRules.FLAG = "roofSplit"
RoofLookRules.TAIL = "Roof" -- a roof look's id is its look's id and this

-- `own`: the pieces are part of the look's own model (CleanACat_Theme_<Look>), told apart by `isCeiling`. The others
-- have an overhead model of their own (ThemeInsideRules.OVERHEADS, switch overheadLooks).
export type Roof = { id: string, base: string, name: string, own: boolean }

local function roof(base: string, name: string, own: boolean): Roof
	return table.freeze({
		id = base .. RoofLookRules.TAIL,
		base = base,
		name = name,
		own = own,
	}) :: Roof
end

-- In the order of PassWearRules.ITEMS.theme.
RoofLookRules.ROOFS = table.freeze({
	roof("Mint", "Mint roof", true),
	roof("Peach", "Peach roof", true),
	roof("Lilac", "Lilac roof", true),
	roof("Moonbeam", "Moonbeam roof", true),
	roof("Rainbow", "Rainbow roof", true),
	roof("StarryNight", "Starry night roof", true),
	roof("Wreath", "Holly roof", false),
	roof("LitTree", "Gold star roof", false),
	roof("GingerbreadCounter", "Gingerbread roof", false),
	roof("BubbleWallpaper", "Bubble roof", false),
	roof("Disco", "Disco roof", true),
	roof("Royal", "Royal roof", true),
	roof("CandyStripes", "Candy roof", false),
	roof("PicnicPlaid", "Picnic roof", false),
	roof("Diamonds", "Diamond roof", false),
	roof("PawPrints", "Paw print roof", false),
	-- (moreWalls, issue 5199)
	roof("Hearts", "Heart roof", false),
	roof("Clouds", "Cloud roof", false),
	roof("Daisies", "Daisy roof", false),
	roof("Checkers", "Checkered roof", false),
	roof("Fish", "Fish roof", false),
	roof("RainbowStripes", "Rainbow stripe roof", false),
}) :: { Roof }

local byId: { [string]: Roof } = {}
local byBase: { [string]: Roof } = {}
local ids: { string } = {}
for _, entry in RoofLookRules.ROOFS do
	byId[entry.id] = entry
	byBase[entry.base] = entry
	table.insert(ids, entry.id)
end
RoofLookRules.IDS = table.freeze(ids) :: { string }

-- The roof look `id`, or nil for anything that is not one (Snowy roof is a look of its own, not one of these).
function RoofLookRules.get(id: string?): Roof?
	if id == nil then
		return nil
	end
	return byId[id]
end

-- The roof look that comes with spa look `base`, or nil for one that hangs nothing.
function RoofLookRules.of(base: string?): Roof?
	if base == nil then
		return nil
	end
	return byBase[base]
end

RoofLookRules.WALL_X = 22 -- a look's own piece further out than this is a banner on a side wall, not on the ceiling
RoofLookRules.CENTRE = 2 -- a piece this close to the ceiling's middle hangs where the advent star does
RoofLookRules.CENTRE_WIDE = 4 -- and is no longer than this (the rail and the bunting's cords cross the middle)

-- Whether the piece of a look's own model at `at` (the model's own frame) hangs from the ceiling.
function RoofLookRules.isCeiling(at: Vector3): boolean
	return math.abs(at.X) < RoofLookRules.WALL_X
end

-- Whether the ceiling piece at `at`, `size` big, is the roof's middle piece, in the advent star's place.
function RoofLookRules.isCentre(at: Vector3, size: Vector3): boolean
	return math.abs(at.X) < RoofLookRules.CENTRE
		and math.abs(at.Z) < RoofLookRules.CENTRE
		and math.max(size.X, size.Y, size.Z) < RoofLookRules.CENTRE_WIDE
end

return table.freeze(RoofLookRules)
