--!strict
-- AssetStashRules: which models in ReplicatedStorage.Assets the server keeps in ServerStorage until a player needs
-- them (switch catStash, issue 1329). Sync on 5bf701c: PR 1302's 148 models (the 20 moreCats cats and the Build
-- pieces) cost every client about 0.14 s more to join, about 135 MB and about 16,100 instances, seen or not. With the
-- switch on, AssetStashService moves them out at server start and back into Assets for good once anything needs
-- them: a cat by its kind (all its models at once: clean, _Dirty, _Sit, _Loaf and the rest), a Build piece by its own
-- name. ServerStorage never replicates, so a client only loads what its server has brought back. Pure.
--
-- (switch stashMore, issue 4354) Models no client ever draws stay on the server too, for good: the streets, towns and
-- spa plots PlotService places once, the spa themes PassWearService stands, the town square's stands and their snow
-- (TownPropRules, issue 4393). So do the first ten special cats and
-- Starcoat until one is needed, the street's far backdrops while the town ring stands, and a save's Cat Index no
-- longer brings its cats back (the Index draws pictures).
-- (switch stashBack, issue 4355) A cat nobody in the server has had for BACK_AFTER seconds goes back to the stash, so
-- a server that has been up for hours does not hold every cat on every client.
--
-- API
--   AssetStashRules.groupOf(name) -> string?   the stash group of a model name (a cat kind, the Build piece's own
--                                              name, a server model's own name); nil for a model that always stays
--   AssetStashRules.isCatKind(kind) -> boolean
--   AssetStashRules.isServerOnly(group) -> boolean   never brought back: the server clones it out of the stash
--   AssetStashRules.isOn(group, isOn) -> boolean     whether the switches keep this group back
--   AssetStashRules.kindsIn(value, more, found)      adds every cat kind in a save (or any table) to `found`
--   AssetStashRules.idle(used, now, limit) -> { string }   the cats to put back now, longest unused first
local SpaLayout = require(script.Parent:WaitForChild("SpaLayout"))
local StreetDressRules = require(script.Parent:WaitForChild("StreetDressRules"))
local TownPropRules = require(script.Parent:WaitForChild("TownPropRules"))
local WinterLayerRules = require(script.Parent:WaitForChild("WinterLayerRules"))

local AssetStashRules = {}

AssetStashRules.FLAG = "catStash"
AssetStashRules.MORE_FLAG = "stashMore" -- needs catStash
AssetStashRules.BACK_FLAG = "stashBack" -- needs catStash
AssetStashRules.FOLDER = "CleanACat_AssetStash" -- under ServerStorage
-- set true on ReplicatedStorage.Assets while the server holds stashed models, so a check that a cat's models exist
-- (CatRules' moreCats check) can trust the server to bring them back before the cat is used
AssetStashRules.ATTRIBUTE = "AssetStash"

-- (stashBack) seconds a cat stays out after the last time anyone had it: longer than any walk, wash or visit it is
-- drawn for after it has left the server's own lists
AssetStashRules.BACK_AFTER = 15 * 60
AssetStashRules.SAVE_DEPTH = 6 -- how deep a save is searched for cat kinds
AssetStashRules.BACKDROP_GROUP = "Backdrop" -- (stashMore) the four street backdrops, one group

local CAT_PREFIX = "CleanACat_Cat_"
local BUILD_PREFIX = "CleanACat_Build_"
local THEME_PREFIX = "CleanACat_Theme_" -- (stashMore) PassWearService stands them; no client clones one
local BACKDROP_PREFIX = "CleanACat_Area_Backdrop" -- BackdropController clones one, only on the street without the ring

-- (stashMore) the areas only the server clones (PlotService, SpaFrontWinterService). An area a client's effect clones
-- (BuildScene's rooms and doors, the wash room) must never be listed here.
local SERVER_AREAS: { [string]: boolean } = {}
for _, name in
	{
		SpaLayout.ASSET,
		SpaLayout.STREET_ASSET,
		SpaLayout.BIG_ASSET,
		SpaLayout.BIG_STREET_ASSET,
		SpaLayout.WIDE_STREET_ASSET,
		SpaLayout.INSIDE_ASSET,
		SpaLayout.INSIDE_STREET_ASSET,
		SpaLayout.RING_ASSET,
		SpaLayout.WINTER_ASSET,
		SpaLayout.COUNTER_WALL_ASSET,
		WinterLayerRules.SPA_FRONT_ASSET,
	}
do
	SERVER_AREAS[name] = true
end

-- (stashMore, issue 4393) the town square's stands and their winter layers, which TownMapService places once
-- (BoardService the ideas board on the old street). The code stall stays: StreetDressController clones it.
local TOWN_PROPS: { [string]: boolean } = {}
local function addProp(asset: string)
	if asset ~= StreetDressRules.STALL_ASSET then
		TOWN_PROPS[asset] = true
	end
	TOWN_PROPS[asset .. WinterLayerRules.SUFFIX] = true
end
for _, prop in TownPropRules.PROPS do
	addProp(prop.asset)
	local swap = prop.swap
	if swap then
		addProp(swap.asset)
		if swap.over then
			addProp(swap.over.asset)
		end
	end
end

-- Model-Agent's 20 new cats (PR 1302; CatRules.MORE_ROSTER under moreCats, issue 1274)
AssetStashRules.CAT_KINDS = table.freeze({
	"Biscuit",
	"Pepper",
	"Pumpkin",
	"Misty",
	"Acorn",
	"Domino",
	"Latte",
	"Bramble",
	"Peaches",
	"Smoky",
	"Mossy",
	"Sprinkles",
	"Bluebell",
	"Copper",
	"Aurora",
	"Mocha",
	"Tigerlily",
	"Seafoam",
	"Sunbeam",
	"Cosmo",
	-- Model-Agent's eight coats (CatRules.NEW_ROSTER under newCoats): out of every client until one is needed
	"Splash",
	"Toadstool",
	"Maple",
	"Peppermint",
	"Firefly",
	"HarvestMoon",
	"Pharaoh",
	"Wisp",
	-- Model-Agent's 60 cats (CatRules.VARIANT_ROSTER and VARIANT_SPECIALS under catVariants): the same
	"Oatmeal",
	"Dusty",
	"Marshmallow",
	"Cocoa",
	"Freckle",
	"Noodle",
	"Button",
	"Mittens",
	"Sooty",
	"Ginger",
	"Pickle",
	"Waffle",
	"Bean",
	"Socks",
	"Pebble",
	"Caramel",
	"Zigzag",
	"Hazel",
	"Checkers",
	"Sandy",
	"Bandit",
	"Cinnamon",
	"Ripple",
	"Honeycomb",
	"Stormy",
	"Butterscotch",
	"Fudge",
	"Dapple",
	"Truffle",
	"Nutmeg",
	"Saffron",
	"Marmalade",
	"Blueberry",
	"Lavender",
	"Mintleaf",
	"Rosebud",
	"Frosty",
	"Coral",
	"Sapphire",
	"Amber",
	"Plum",
	"Seashell",
	"Jellybean",
	"Cherry",
	"Snowdrop",
	"Peacock",
	"Lemondrop",
	"Bubblegum",
	"Opal",
	"Sorbet",
	"Galaxy",
	"Candyfloss",
	"Comet",
	"Glacier",
	"Ember",
	"Rainbow",
	"Thunder",
	"Lullaby",
	"Clockwork",
	"Lantern",
}) :: { string }

-- (stashMore) the first ten special visitors' cats (CatRules.SPECIAL_CATS) and the Legendary Starcoat: most players
-- never meet one in a sitting
AssetStashRules.MORE_KINDS = table.freeze({
	"Bathtile",
	"Sherbet",
	"Stardust",
	"Rosette",
	"Prism",
	"Jade",
	"Phoenix",
	"Moonstag",
	"Djinn",
	"WhiteTiger",
	"Starcoat",
}) :: { string }

local isKind: { [string]: boolean } = {}
local isMore: { [string]: boolean } = {}
for _, kind in AssetStashRules.CAT_KINDS do
	isKind[kind] = true
end
for _, kind in AssetStashRules.MORE_KINDS do
	isKind[kind] = true
	isMore[kind] = true
end

local function starts(name: string, prefix: string): boolean
	return string.sub(name, 1, #prefix) == prefix
end

function AssetStashRules.isCatKind(kind: string): boolean
	return isKind[kind] == true
end

function AssetStashRules.isServerOnly(group: string): boolean
	return SERVER_AREAS[group] == true or TOWN_PROPS[group] == true or starts(group, THEME_PREFIX)
end

function AssetStashRules.groupOf(name: string): string?
	if starts(name, BUILD_PREFIX) or AssetStashRules.isServerOnly(name) then
		return name
	end
	if starts(name, BACKDROP_PREFIX) then
		return AssetStashRules.BACKDROP_GROUP
	end
	if not starts(name, CAT_PREFIX) then
		return nil
	end
	local rest = string.sub(name, #CAT_PREFIX + 1)
	local cut = string.find(rest, "_", 1, true)
	local kind = if cut then string.sub(rest, 1, cut - 1) else rest
	return if isKind[kind] then kind else nil
end

function AssetStashRules.isOn(group: string, isOn: (flag: string) -> boolean): boolean
	if not isOn(AssetStashRules.FLAG) then
		return false
	end
	local more = isMore[group] == true
		or group == AssetStashRules.BACKDROP_GROUP
		or AssetStashRules.isServerOnly(group)
	return not more or isOn(AssetStashRules.MORE_FLAG)
end

-- The parts of a save that only the Cat Index window reads.
local INDEX_KEYS = table.freeze({ index = true, indexMarks = true }) :: { [string]: boolean }

-- `more` is stashMore: the Cat Index's own tables are passed over.
function AssetStashRules.kindsIn(
	value: unknown,
	more: boolean,
	found: { [string]: boolean },
	depth: number?
)
	local left = depth or AssetStashRules.SAVE_DEPTH
	if type(value) == "string" then
		if isKind[value] then
			found[value] = true
		end
	elseif type(value) == "table" and left > 0 then
		for key, inner in value :: { [unknown]: unknown } do
			if more and type(key) == "string" and INDEX_KEYS[key] then
				continue
			end
			AssetStashRules.kindsIn(key, more, found, left - 1)
			AssetStashRules.kindsIn(inner, more, found, left - 1)
		end
	end
end

-- The cats to put back: those in `used` (cat kind -> when anyone last had it) unused for BACK_AFTER seconds at `now`,
-- longest unused first, at most `limit`.
function AssetStashRules.idle(used: { [string]: number }, now: number, limit: number): { string }
	local out: { string } = {}
	for group, at in used do
		if isKind[group] and now - at >= AssetStashRules.BACK_AFTER then
			table.insert(out, group)
		end
	end
	table.sort(out, function(a: string, b: string): boolean
		if used[a] ~= used[b] then
			return used[a] < used[b]
		end
		return a < b
	end)
	for index = #out, limit + 1, -1 do
		out[index] = nil
	end
	return out
end

return AssetStashRules
