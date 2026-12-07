--!strict
-- AssetStashRules: which models in ReplicatedStorage.Assets the server keeps in ServerStorage until a player needs
-- them (switch catStash, issue 1329). Sync on 5bf701c: PR 1302's 148 models (the 20 moreCats cats and the Build
-- pieces) cost every client about 0.14 s more to join, about 135 MB and about 16,100 instances, seen or not. With the
-- switch on, AssetStashService moves them out at server start and back into Assets for good once anything needs
-- them: a cat by its kind (all its models at once: clean, _Dirty, _Sit, _Loaf and the rest), a Build piece by its own
-- name. ServerStorage never replicates, so a client only loads what its server has brought back. Pure.
--
-- API
--   AssetStashRules.groupOf(name) -> string?   the stash group of a model name (a cat kind, or the Build piece's own
--                                              name); nil for a model that always stays in Assets
--   AssetStashRules.isCatKind(kind) -> boolean
local AssetStashRules = {}

AssetStashRules.FLAG = "catStash"
AssetStashRules.FOLDER = "CleanACat_AssetStash" -- under ServerStorage
-- set true on ReplicatedStorage.Assets while the server holds stashed models, so a check that a cat's models exist
-- (CatRules' moreCats check) can trust the server to bring them back before the cat is used
AssetStashRules.ATTRIBUTE = "AssetStash"

local CAT_PREFIX = "CleanACat_Cat_"
local BUILD_PREFIX = "CleanACat_Build_"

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

local isKind: { [string]: boolean } = {}
for _, kind in AssetStashRules.CAT_KINDS do
	isKind[kind] = true
end

function AssetStashRules.isCatKind(kind: string): boolean
	return isKind[kind] == true
end

function AssetStashRules.groupOf(name: string): string?
	if string.sub(name, 1, #BUILD_PREFIX) == BUILD_PREFIX then
		return name
	end
	if string.sub(name, 1, #CAT_PREFIX) ~= CAT_PREFIX then
		return nil
	end
	local rest = string.sub(name, #CAT_PREFIX + 1)
	local cut = string.find(rest, "_", 1, true)
	local kind = if cut then string.sub(rest, 1, cut - 1) else rest
	return if isKind[kind] then kind else nil
end

return AssetStashRules
