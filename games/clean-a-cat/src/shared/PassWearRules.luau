--!strict
-- PassWearRules: the CatPass rewards a player wears (issue 1883, claim issue 1979; Derek, 2026-12-06: "have it give
-- good rewards like crates and cat outfits for pets and spa themes ... make sure they work properly"). A claimed
-- outfit or theme was saved as owned (CatPassRules.Pass.items) and nothing showed it. Behind the switch passWear:
--   * one outfit slot: the outfit the player picks is worn by all their pets, on every player's screen
--     (Model-Agent's CleanACat_Outfit_<id>, on the pet's head or neck; the Player attribute OUTFIT_ATTRIBUTE);
--   * one spa theme: the theme the player picks stands in their spa (CleanACat_Theme_<id> at THEME_SPOT);
--   * a claimed outfit or theme goes on at once while nothing of its kind is on, so the reward is seen, and the
--     CatPass window lists what is owned to change it or take it off.
-- The server decides: the client sends a kind and an item (REMOTE), and only an item the save owns is ever put on.
-- What is on stays on between seasons: it is the save's, not a season's. Pure, so tests/specs/PassWearRules.spec
-- covers it; CatPassService runs it. Needs catPass.
-- (christmasEvent, issue 2149) The Winter Bells outfits and spa looks (ChristmasRules.ITEMS of kind outfit or theme)
-- fill the same two slots. They are owned in the save's bellsItems, not in Pass.items: the server shows them to these
-- rules through `withOwned`, and only while christmasEvent is on. The window lists one only once it is owned.
-- (adventStar, issue 2225) A kept item (KEPT) is a look no shop sells: the advent calendar's star (AdventRules.STAR)
-- is owned for good once door 24 is in the save's adventOpened. The server shows it to these rules through
-- `withKept` while adventStar is on, and fills the theme slot with Model-Agent's CleanACat_Theme_AdventStar like any
-- theme. The window lists it only once it is owned, so no one sees a star they can no longer get.
-- (looksPacks, issue 2361) A pack look (PACK: LooksPackRules' outfits and spa looks) is owned for good once its pack
-- is in the save's packs. The server shows them to these rules through `withPacks`, whatever the switch (it only
-- opens the sale). Looks only: CollectionRules never counts them.
-- (patternLooks, issue 2997) A pattern look (PATTERN: PatternLookRules' patterned wallpapers) is owned once bought with
-- coins (its letter in the save's catPass.wear, PatternLookRules.OWN_KEY). The server shows them to these rules through
-- `withPatterns` while patternLooks is on. Unlike the other looks, a locked one is listed (with its coin price), since
-- the Looks window is where it is bought. It has no model of its own: the pattern is built on the walls.
-- (petAccessories, issue 2995) Two more slots for pets, worn beside the outfit: FACE (glasses, goggles) and BACK (a
-- pack, wings, a cape), each its own kind with its own Player attribute (ATTRIBUTES). Model-Agent's accessories are
-- CleanACat_Outfit_<id> like the outfits, with Wear "Face", "Back" or "Chest" (a bandana or a bell collar, worn in
-- the outfit slot low on the chest). They come from the Winter Bells shop and the accessory packs only; the switch
-- shows them on pets (client) and lists them for sale. Looks only, as the other looks are.
-- (roofSplit, issue 3924) What a spa look hangs from the ceiling is a look of its own, worn in the roof slot
-- (RoofLookRules). It is owned with its look: the server shows them to these rules through `withRoofs` while roofSplit
-- is on. Listed only once owned, last in ITEMS.

local AdventRules = require(script.Parent:WaitForChild("AdventRules"))
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local LooksPackRules = require(script.Parent:WaitForChild("LooksPackRules"))
local PatternLookRules = require(script.Parent:WaitForChild("PatternLookRules"))
local RoofLookRules = require(script.Parent:WaitForChild("RoofLookRules"))

local PassWearRules = {}

PassWearRules.FLAG = "passWear"
PassWearRules.REMOTE = "RequestPassWear" -- client to server: kind (one of KINDS), item (NONE takes it off)
PassWearRules.NONE = "none"
PassWearRules.STATE_REMOTE = "PassWear" -- server to client: the State below, or nil with the switch off
PassWearRules.OUTFIT_ATTRIBUTE = "PetOutfit" -- Player attribute: the outfit id the player's pets wear, nil for none
PassWearRules.OUTFIT = "outfit"
PassWearRules.THEME = "theme"
-- (petAccessories) the face and back slots
PassWearRules.FACE = "face"
PassWearRules.BACK = "back"
PassWearRules.KINDS = table.freeze({ "outfit", "theme", "face", "back" }) :: { string }
PassWearRules.ACCESSORY_FLAG = "petAccessories"
PassWearRules.FACE_ATTRIBUTE = "PetFace" -- Player attribute: the face accessory the player's pets wear, nil for none
PassWearRules.BACK_ATTRIBUTE = "PetBack" -- and the back one
-- The pet kinds (worn by pets, not the spa) and the Player attribute each is shown in.
PassWearRules.ATTRIBUTES = table.freeze({
	outfit = PassWearRules.OUTFIT_ATTRIBUTE,
	face = PassWearRules.FACE_ATTRIBUTE,
	back = PassWearRules.BACK_ATTRIBUTE,
}) :: { [string]: string }
PassWearRules.PET_KINDS = table.freeze({ "outfit", "face", "back" }) :: { string }
local function byKind(): { [string]: { string } }
	return { outfit = {}, theme = {}, face = {}, back = {} }
end
local function frozen(lists: { [string]: { string } }): { [string]: { string } }
	local out: { [string]: { string } } = {}
	for kind, list in lists do
		out[kind] = table.freeze(list)
	end
	return table.freeze(out)
end
-- (christmasEvent) The Winter Bells outfits and looks by kind, in the shop's order.
local christmas: { [string]: { string } } = byKind()
for _, entry in ChristmasRules.ITEMS do
	local list = christmas[entry.kind]
	if list then
		table.insert(list, entry.id)
	end
end
PassWearRules.CHRISTMAS = frozen(christmas)
-- (adventStar) The kept looks by kind: owned for good from a calendar door, never sold. Listed after Christmas.
PassWearRules.KEPT_FLAG = "adventStar"
local kept = byKind()
kept.theme = { AdventRules.STAR }
PassWearRules.KEPT = frozen(kept)
-- (wallLooks, issue 2578; Derek, 2026-12-09: "too much wallpaper missmatching make it clean and simple and make
-- cosmetics to change it if needed") The built looks by kind: a wall look owned once its build is in the save's
-- stations, worn in the theme slot like any spa look, so one finish covers every wall and plain cream is the default
-- (no theme on). A build no longer papers the walls by itself while the switch is on (CatalogueRules.plainHides). The
-- build's own model is the look's model (BUILT_ASSETS). Listed after the kept looks, and only once owned. Looks only:
-- no collection bonus (CollectionRules counts CatPass and Winter Bells items only).
PassWearRules.BUILT_FLAG = "wallLooks"
-- (switch wallpaperOn, issue 3994) A built look goes on by itself when its build finishes, while no wallpaper is on
-- (BuildService calls PassWearService.gotten): after the wait, the build is on the walls with no trip to Spa decor.
-- A look the player picked is never taken off. Needs wallLooks. Off by default.
PassWearRules.BUILT_ON_FLAG = "wallpaperOn"
local built = byKind()
built.theme = { "BubbleWallpaper" }
PassWearRules.BUILT = frozen(built)
PassWearRules.BUILT_ASSETS = table.freeze({
	BubbleWallpaper = "CleanACat_Build_BubbleWallpaper",
}) :: { [string]: string }
-- (looksPacks, issue 2361) The pack looks by kind, in the Shop's pack order. Listed last, and only once owned.
local packs: { [string]: { string } } = byKind()
for _, entry in LooksPackRules.PACKS do
	for kind, list in LooksPackRules.looksOf(entry) do
		for _, id in list do
			table.insert(packs[kind], id)
		end
	end
end
PassWearRules.PACK = frozen(packs)
-- (patternLooks, issue 2997) The pattern looks by kind, in PatternLookRules' order. Listed after the pack looks.
PassWearRules.PATTERN_FLAG = PatternLookRules.FLAG
local pattern = byKind()
pattern.theme = table.clone(PatternLookRules.IDS)
PassWearRules.PATTERN = frozen(pattern)
-- Every outfit and theme the game has, in the order the window shows them: the free track's first, Christmas and
-- the kept looks last, then the built looks (wallLooks), then the pack looks (looksPacks), then the pattern looks
-- (patternLooks).
local items: { [string]: { string } } = byKind()
-- The CatPass's own first (CatPassRules.SEASONS): each season's free looks, then its paid ones, in the seasons' order.
for _, season in CatPassRules.SEASONS do
	for _, track in { season.free, season.paid } do
		for _, look in track do
			table.insert(items[look.kind], look.item)
		end
	end
end
for kind, list in christmas do
	for _, id in list do
		table.insert(items[kind], id)
	end
end
for kind, list in PassWearRules.KEPT do
	for _, id in list do
		table.insert(items[kind], id)
	end
end
for kind, list in PassWearRules.BUILT do
	for _, id in list do
		table.insert(items[kind], id)
	end
end
for kind, list in PassWearRules.PACK do
	for _, id in list do
		table.insert(items[kind], id)
	end
end
for kind, list in PassWearRules.PATTERN do
	for _, id in list do
		table.insert(items[kind], id)
	end
end
-- (roofSplit, issue 3924) The roof looks, after all the others.
for _, id in RoofLookRules.IDS do
	table.insert(items.theme, id)
end
PassWearRules.ITEMS = frozen(items)
local names: { [string]: string } = {
	SantaHat = "Santa hat",
	KnitScarf = "Knit scarf",
	ReindeerAntlers = "Reindeer antlers",
	ElfHat = "Elf hat",
	SnowflakeCollar = "Snowflake collar",
	Wreath = "Wreath",
	StringLights = "String lights",
	SnowyRoof = "Snowy roof",
	LitTree = "Lit tree",
	GingerbreadCounter = "Gingerbread counter",
	BubbleWallpaper = "Bubble wallpaper",
	AdventStar = "Big star", -- (cosmetic-crate spec)
	CoolCap = "Cool cap",
	GoldChain = "Gold chain",
	Disco = "Disco spa",
	Tiara = "Tiara",
	PearlCollar = "Pearl collar",
	Royal = "Royal spa",
	-- (patternLooks) PatternLookRules.LOOKS names
	CandyStripes = "Candy stripes",
	PicnicPlaid = "Picnic plaid",
	Diamonds = "Diamond wallpaper",
	PawPrints = "Paw print wallpaper",
	-- (petAccessories) the accessories
	SnowGoggles = "Snow goggles",
	CozyCape = "Cozy cape",
	ExplorerPack = "Explorer pack",
	Bandana = "Bandana",
	RoundSpecs = "Round glasses",
	FairyWings = "Fairy wings",
	HeartShades = "Heart shades",
	BellCollar = "Bell collar",
}
for _, season in CatPassRules.SEASONS do
	for _, track in { season.free, season.paid } do
		for _, look in track do
			names[look.item] = look.text -- the reward's own words, so a tile and its level never disagree
		end
	end
end
for _, entry in RoofLookRules.ROOFS do
	names[entry.id] = entry.name -- (roofSplit)
end
PassWearRules.NAMES = table.freeze(names) :: { [string]: string }
-- (petAccessories) The accessories, whatever their kind: listed (Index, Looks) only while that switch is on or once owned.
PassWearRules.ACCESSORIES = table.freeze({
	SnowGoggles = true,
	CozyCape = true,
	ExplorerPack = true,
	Bandana = true,
	RoundSpecs = true,
	FairyWings = true,
	HeartShades = true,
	BellCollar = true,
	-- CatPass season 2 (issue 4769)
	RainbowCloud = true,
	StarShades = true,
}) :: { [string]: boolean }

-- (petAccessories) Whether look `id` is listed for someone who does not own it: anything but an accessory, or an
-- accessory while `on` (the switch). A CatPass look only while its season runs at `now` (CatPassRules.listed): it can
-- be got at no other time.
function PassWearRules.listed(id: string, on: boolean, now: number?): boolean
	return (on or PassWearRules.ACCESSORIES[id] ~= true) and CatPassRules.listed(id, now)
end

local ASSET_PREFIX = table.freeze({
	outfit = "CleanACat_Outfit_",
	theme = "CleanACat_Theme_",
	face = "CleanACat_Outfit_",
	back = "CleanACat_Outfit_",
}) :: {
	[string]: string,
}
PassWearRules.THEME_SPOT = "SpotWallpaper" -- the room's middle on the floor: where Model-Agent's themes stand
PassWearRules.THEME_MODEL = "PassTheme" -- the placed theme's name in the plot

-- (switch treeAside, issue 3900; Derek 2026-12-22: "christmas tree feels a little too in the middle of spa") The Lit
-- tree was built for the plot's own counter, at x -9, z -2 in the plot's frame. With the wall counter that is the
-- aisle round the counter's open end, on the walk from the door to the tubs. It stands right of the door by the front
-- window instead, at x 6.4, z -13.9: between the potted plant (x 0.7) and Suds's bed (x 12), 1.7 studs across each
-- way, off the walks from the door to every counter place. Before waitWindow the waiting seats stand there, so the
-- tree stays where it was built.
PassWearRules.TREE_FLAG = "treeAside"
PassWearRules.TREE_ITEM = "LitTree"
PassWearRules.TREE_ASIDE = Vector3.new(15.4, 0, -11.9) -- from where the model was built, in the plot's frame

-- How far the theme `item` stands from where its model was built; nil for as built. `windowSeats` is whether the
-- waiting seats are under the left window (WaitWindowRules.on).
function PassWearRules.aside(
	item: string,
	windowSeats: boolean,
	isOn: (string) -> boolean
): Vector3?
	if item == PassWearRules.TREE_ITEM and windowSeats and isOn(PassWearRules.TREE_FLAG) then
		return PassWearRules.TREE_ASIDE
	end
	return nil
end

-- Whether `item` is one of the game's `kind`s.
function PassWearRules.known(kind: string, item: string): boolean
	local items = PassWearRules.ITEMS[kind]
	return items ~= nil and table.find(items, item) ~= nil
end

-- (wallLooks) Whether `item` is a built look (BUILT): owned only while its build is built.
function PassWearRules.isBuilt(kind: string, item: string): boolean
	local items = PassWearRules.BUILT[kind]
	return items ~= nil and table.find(items, item) ~= nil
end

-- The model's name in Assets for `item`, or nil for anything the game does not have.
function PassWearRules.asset(kind: string, item: string): string?
	if not PassWearRules.known(kind, item) then
		return nil
	end
	if PassWearRules.isBuilt(kind, item) then
		return PassWearRules.BUILT_ASSETS[item]
	end
	-- (roofSplit) a roof look's pieces are in its look's own model, or (RoofLookRules `own` false) hung by SpaInside
	local roof = if kind == PassWearRules.THEME then RoofLookRules.get(item) else nil
	if roof then
		return ASSET_PREFIX[kind] .. roof.base
	end
	return ASSET_PREFIX[kind] .. item
end

-- The outfit id a Player attribute holds, or nil for anything that is not one (the client trusts no more).
function PassWearRules.outfitOf(raw: unknown): string?
	return PassWearRules.wornOf(PassWearRules.OUTFIT, raw)
end

-- (petAccessories) The `kind` id a Player attribute holds, or nil for anything that is not one of that kind.
function PassWearRules.wornOf(kind: string, raw: unknown): string?
	if type(raw) == "string" and PassWearRules.known(kind, raw) then
		return raw
	end
	return nil
end

local function key(kind: string, item: string): string
	return `{kind}:{item}`
end

-- (christmasEvent) Whether `item` is a Winter Bells outfit or look.
function PassWearRules.isChristmas(kind: string, item: string): boolean
	local items = PassWearRules.CHRISTMAS[kind]
	return items ~= nil and table.find(items, item) ~= nil
end

-- (christmasEvent) `pass` as these rules should see it with the Winter Bells items `bellsItems` (a cleaned
-- ChristmasRules owned list) owned too: a copy of its items plus those, and the same wear table, so a `set` on the
-- view changes `pass`. Pass.items itself never gets a Christmas item, so turning christmasEvent off takes them away.
function PassWearRules.withOwned(pass: CatPassRules.Pass, bellsItems: { string }): CatPassRules.Pass
	local items = table.clone(pass.items)
	for _, id in bellsItems do
		for _, kind in PassWearRules.KINDS do
			if PassWearRules.isChristmas(kind, id) then
				items[key(kind, id)] = true
			end
		end
	end
	local view = table.clone(pass) :: any
	view.items = items
	view.wear = pass.wear
	return view :: CatPassRules.Pass
end

-- (adventStar) Whether `item` is a kept look (KEPT): owned only from a calendar door.
function PassWearRules.isKept(kind: string, item: string): boolean
	local items = PassWearRules.KEPT[kind]
	return items ~= nil and table.find(items, item) ~= nil
end

-- (adventStar) The kept looks a save's advent doors give: the star once door 24 is opened. `opened` is a cleaned
-- AdventRules opened list.
function PassWearRules.kept(opened: { number }): { string }
	if AdventRules.ownsStar(opened) then
		return { AdventRules.STAR }
	end
	return {}
end

-- (adventStar) `pass` as these rules should see it with the kept looks `ids` owned too, as `withOwned` does for the
-- Winter Bells items: a copy of its items plus those, and the same wear table, so a `set` on the view changes `pass`.
function PassWearRules.withKept(pass: CatPassRules.Pass, ids: { string }): CatPassRules.Pass
	local items = table.clone(pass.items)
	for _, id in ids do
		for _, kind in PassWearRules.KINDS do
			if PassWearRules.isKept(kind, id) then
				items[key(kind, id)] = true
			end
		end
	end
	local view = table.clone(pass) :: any
	view.items = items
	view.wear = pass.wear
	return view :: CatPassRules.Pass
end

-- (wallLooks) The built looks a save's stations give: each built look whose build is built.
function PassWearRules.built(stations: { [string]: boolean }?): { string }
	local out: { string } = {}
	for _, id in PassWearRules.BUILT.theme do
		if stations and stations[id] == true then
			table.insert(out, id)
		end
	end
	return out
end

-- (wallLooks) `pass` as these rules should see it with the built looks `ids` owned too, as `withKept` does: a copy of
-- its items plus those, and the same wear table, so a `set` on the view changes `pass`. Pass.items never gets one, so
-- turning wallLooks off (or losing the build) takes them away and the walls go back to plain.
function PassWearRules.withBuilt(pass: CatPassRules.Pass, ids: { string }): CatPassRules.Pass
	local items = table.clone(pass.items)
	for _, id in ids do
		for _, kind in PassWearRules.KINDS do
			if PassWearRules.isBuilt(kind, id) then
				items[key(kind, id)] = true
			end
		end
	end
	local view = table.clone(pass) :: any
	view.items = items
	view.wear = pass.wear
	return view :: CatPassRules.Pass
end

-- (looksPacks) Whether `item` is a pack look (PACK): owned only through a bought pack.
function PassWearRules.isPack(kind: string, item: string): boolean
	local items = PassWearRules.PACK[kind]
	return items ~= nil and table.find(items, item) ~= nil
end

-- (looksPacks) `pass` as these rules should see it with the looks of the packs `owned` (a cleaned LooksPackRules
-- list) owned too, as `withKept` does: a copy of its items plus those, and the same wear table, so a `set` on the view
-- changes `pass`. Pass.items never gets one.
function PassWearRules.withPacks(pass: CatPassRules.Pass, owned: { string }): CatPassRules.Pass
	local items = table.clone(pass.items)
	local given = LooksPackRules.items(owned)
	for _, kind in PassWearRules.KINDS do
		for _, id in ((given :: any)[kind] or {}) :: { string } do
			if PassWearRules.isPack(kind, id) then
				items[key(kind, id)] = true
			end
		end
	end
	local view = table.clone(pass) :: any
	view.items = items
	view.wear = pass.wear
	return view :: CatPassRules.Pass
end

-- (patternLooks) Whether `item` is a pattern look (PATTERN): owned once bought with coins.
function PassWearRules.isPattern(kind: string, item: string): boolean
	local items = PassWearRules.PATTERN[kind]
	return items ~= nil and table.find(items, item) ~= nil
end

-- (patternLooks) `pass` as these rules should see it with the pattern looks bought (PatternLookRules.owned of its own
-- wear table) owned too, as `withKept` does: a copy of its items plus those, and the same wear table. Pass.items never
-- gets one, so turning patternLooks off takes them off the walls (they stay bought).
function PassWearRules.withPatterns(pass: CatPassRules.Pass): CatPassRules.Pass
	local items = table.clone(pass.items)
	for _, id in PatternLookRules.owned(pass.wear) do
		if PassWearRules.isPattern(PassWearRules.THEME, id) then
			items[key(PassWearRules.THEME, id)] = true
		end
	end
	local view = table.clone(pass) :: any
	view.items = items
	view.wear = pass.wear
	return view :: CatPassRules.Pass
end

-- (roofSplit, issue 3924) Whether `item` is a roof look (RoofLookRules): owned with the look it belongs to.
function PassWearRules.isRoof(kind: string, item: string): boolean
	return kind == PassWearRules.THEME and RoofLookRules.get(item) ~= nil
end

-- (roofSplit) `pass` as these rules should see it with the roof look of every spa look it owns owned too, so call it
-- after the other views. `overheads` false leaves out the ones with no piece to hang (overheadLooks off). The same
-- wear table, and the mark `roofSplit`, which makes the roof slot a pick of its own (`wornIn`, `set`).
function PassWearRules.withRoofs(pass: CatPassRules.Pass, overheads: boolean): CatPassRules.Pass
	local items = table.clone(pass.items)
	for _, roof in RoofLookRules.ROOFS do
		if (roof.own or overheads) and pass.items[key(PassWearRules.THEME, roof.base)] == true then
			items[key(PassWearRules.THEME, roof.id)] = true
		end
	end
	local view = table.clone(pass) :: any
	view.items = items
	view.wear = pass.wear
	view.roofSplit = true
	return view :: CatPassRules.Pass
end

local function splits(pass: CatPassRules.Pass): boolean
	return (pass :: any).roofSplit == true
end

-- Whether the save owns `item`.
function PassWearRules.owns(pass: CatPassRules.Pass, kind: string, item: string): boolean
	return PassWearRules.known(kind, item) and pass.items[key(kind, item)] == true
end

-- The items of `kind` the save owns, in the window's order.
function PassWearRules.owned(pass: CatPassRules.Pass, kind: string): { string }
	local out: { string } = {}
	local items: { string }? = PassWearRules.ITEMS[kind]
	if items == nil then
		return out
	end
	for _, item in items do
		if pass.items[key(kind, item)] == true then
			table.insert(out, item)
		end
	end
	return out
end

-- (wearSlots, issue 3768; Derek 2026-12-21: "they should be able to be equipped together from different sections not
-- like how it is now where if I equip a wallpaper it takes off my counter decor", and "multiple cat accessories if not
-- the same type shouldn't force to turn the others off") One look per slot, not one per kind. A kind's first slot is
-- the kind itself (its key in Pass.wear, as before); the others have keys of their own in Pass.wear (SLOT_KEYS):
--   * theme: walls (the wall colours, wallpapers, patterns and pack spas: `theme`), counter, lights, roof and holiday
--     (THEME_GROUP, the same groups the Spa decor window's tabs show);
--   * outfit: on the head (`outfit`) and round the neck (NECK_PIECES: a Wear "Neck" or "Chest" piece, `outfitNeck`),
--     so a hat and a collar are worn together. Face and back were already slots of their own.
-- Ownership is unchanged (`outfit:<id>`, `theme:<id>`); only where the pick is kept. An old save's one pick stays on:
-- read in the slot it belongs to (`wornIn`), and moved there at the next pick (`settle`). With the switch off the
-- kind's own key is the only slot, as before. Each function below takes `slots`, the switch, from the caller.
PassWearRules.SLOT_FLAG = "wearSlots"
PassWearRules.NECK = "neck" -- a pet dress key (not a kind): the outfit round the neck, its own Player attribute
PassWearRules.NECK_ATTRIBUTE = "PetNeck"
-- The theme groups other than the walls. Keep to CosmeticsViewRules' Spa decor groups.
local groups: { [string]: string } = {
	GingerbreadCounter = "counter",
	StringLights = "lights",
	SnowyRoof = "roof",
	Wreath = "holiday",
	LitTree = "holiday",
	[AdventRules.STAR] = "holiday",
}
for _, id in RoofLookRules.IDS do
	groups[id] = "roof" -- (roofSplit)
end
PassWearRules.THEME_GROUP = table.freeze(groups) :: { [string]: string }
-- The outfits worn round the neck or on the chest (Model-Agent's Wear "Neck" or "Chest"); the rest sit on the head.
PassWearRules.NECK_PIECES = table.freeze({
	BowTie = true,
	Scarf = true,
	KnitScarf = true,
	SnowflakeCollar = true,
	GoldChain = true,
	PearlCollar = true,
	Bandana = true,
	BellCollar = true,
	MoonCollar = true, -- CatPass season 2 (issue 4769)
}) :: { [string]: boolean }
-- Each kind's slots, by their Pass.wear key (the kind's own first), and the group each key is.
PassWearRules.SLOT_KEYS = table.freeze({
	outfit = table.freeze({ "outfit", "outfitNeck" }),
	theme = table.freeze({ "theme", "themeCounter", "themeLights", "themeRoof", "themeHoliday" }),
	face = table.freeze({ "face" }),
	back = table.freeze({ "back" }),
}) :: { [string]: { string } }
local SLOT_OF_GROUP = table.freeze({
	counter = "themeCounter",
	lights = "themeLights",
	roof = "themeRoof",
	holiday = "themeHoliday",
	neck = "outfitNeck",
}) :: { [string]: string }
local GROUP_OF_SLOT: { [string]: string } = {}
for group, slot in SLOT_OF_GROUP do
	GROUP_OF_SLOT[slot] = group
end
local OFF_PREFIX = PassWearRules.NONE .. "_"

-- The Pass.wear key `item` of `kind` is kept under: the kind itself with `slots` off, else its slot's.
function PassWearRules.slotOf(kind: string, item: string, slots: boolean?): string
	if not slots then
		return kind
	end
	local group: string? = nil
	if kind == PassWearRules.THEME then
		group = PassWearRules.THEME_GROUP[item]
	elseif kind == PassWearRules.OUTFIT and PassWearRules.NECK_PIECES[item] then
		group = PassWearRules.NECK
	end
	return if group then SLOT_OF_GROUP[group] else kind
end

-- What a tap on worn `item` sends to take it off (REMOTE's item): NONE for one in its kind's own slot, else NONE and
-- its slot's group ("none_counter"), which a server with the switch off reads as NONE.
function PassWearRules.offAsk(kind: string, item: string): string
	local slot = PassWearRules.slotOf(kind, item, true)
	local group = GROUP_OF_SLOT[slot]
	return if slot ~= kind and group then OFF_PREFIX .. group else PassWearRules.NONE
end

-- The slot of `kind` a take-off ask names (NONE, or what offAsk sent), or nil for anything else.
function PassWearRules.offSlot(kind: string, ask: string, slots: boolean?): string?
	if ask == PassWearRules.NONE then
		return kind
	end
	if string.sub(ask, 1, #OFF_PREFIX) ~= OFF_PREFIX then
		return nil
	end
	local slot = SLOT_OF_GROUP[string.sub(ask, #OFF_PREFIX + 1)]
	if slot == nil or table.find(PassWearRules.SLOT_KEYS[kind] or {}, slot) == nil then
		return nil
	end
	return if slots then slot else kind
end

-- (roofSplit, issue 3924) The roof slot of a save that never picked a roof hangs what its looks hung before the split:
-- the walls' roof, else the holiday look's, else the counter look's. One set, never several. Picking or taking off a
-- roof, or any spa look after that, makes it a pick of its own (`pinRoof`), so a new wallpaper leaves the roof as it is.
-- NONE in the slot is a roof taken off.
local ROOF_SLOT = "themeRoof"
local ROOF_FROM = table.freeze({ "theme", "themeHoliday", "themeCounter" })

-- What is on now in Pass.wear key `slot` of `kind`: the save's pick while the save still owns it and it belongs there,
-- else nil. (wearSlots) An old save's one pick kept under the kind's own key is read in the slot it belongs to.
function PassWearRules.wornIn(
	pass: CatPassRules.Pass,
	kind: string,
	slot: string,
	slots: boolean?
): string?
	local item = pass.wear[slot]
	if
		item ~= nil
		and PassWearRules.owns(pass, kind, item)
		and PassWearRules.slotOf(kind, item, slots) == slot
	then
		return item
	end
	if slots and slot ~= kind and item == nil then
		local old = pass.wear[kind]
		if
			old ~= nil
			and PassWearRules.owns(pass, kind, old)
			and PassWearRules.slotOf(kind, old, true) == slot
		then
			return old
		end
	end
	if slots and slot == ROOF_SLOT and item == nil and splits(pass) then
		for _, from in ROOF_FROM do
			local roof = RoofLookRules.of(PassWearRules.wornIn(pass, kind, from, true))
			if roof and PassWearRules.owns(pass, kind, roof.id) then
				return roof.id
			end
		end
	end
	return nil
end

-- What is on now for `kind`: the save's pick while the save still owns it, else nil. (wearSlots) The kind's own
-- slot only (the walls, the head); `wornAll` gives every slot.
function PassWearRules.worn(pass: CatPassRules.Pass, kind: string, slots: boolean?): string?
	return PassWearRules.wornIn(pass, kind, kind, slots)
end

-- (wearSlots) What is on in each slot of `kind`, by Pass.wear key. With `slots` off only the kind's own key.
function PassWearRules.wornAll(
	pass: CatPassRules.Pass,
	kind: string,
	slots: boolean?
): { [string]: string }
	local out: { [string]: string } = {}
	local keys: { string } = if slots then PassWearRules.SLOT_KEYS[kind] or { kind } else { kind }
	for _, slot in keys do
		local item = PassWearRules.wornIn(pass, kind, slot, slots)
		if item then
			out[slot] = item
		end
	end
	return out
end

-- (wearSlots) Moves an old save's one pick of each kind, kept under the kind's own key, to the slot it belongs to
-- (dropped when that slot already holds another), so a pick in the kind's own slot does not take it off.
local function settle(pass: CatPassRules.Pass, kind: string)
	local old = pass.wear[kind]
	if old == nil then
		return
	end
	local slot = PassWearRules.slotOf(kind, old, true)
	if slot == kind then
		return
	end
	if pass.wear[slot] == nil then
		pass.wear[slot] = old
	end
	pass.wear[kind] = nil
end

-- (roofSplit) Writes down the roof hanging now, when it only followed the looks (`ROOF_FROM`), before a pick.
local function pinRoof(pass: CatPassRules.Pass, kind: string)
	if kind == PassWearRules.THEME and splits(pass) and pass.wear[ROOF_SLOT] == nil then
		local hanging = PassWearRules.wornIn(pass, kind, ROOF_SLOT, true)
		if hanging then
			pass.wear[ROOF_SLOT] = hanging
		end
	end
end

-- Puts `item` on, or takes a slot off for NONE (the kind's own) or an offAsk. False (and nothing changes) for a kind
-- or an item the game does not have, an item the save does not own, or no change. `slots` is the switch wearSlots.
function PassWearRules.set(
	pass: CatPassRules.Pass,
	kind: string,
	item: string,
	slots: boolean?
): boolean
	if table.find(PassWearRules.KINDS, kind) == nil then
		return false
	end
	if slots then
		settle(pass, kind)
		pinRoof(pass, kind)
	end
	local off = PassWearRules.offSlot(kind, item, slots)
	if off then
		if pass.wear[off] == nil then
			return false
		end
		if off == ROOF_SLOT and splits(pass) then
			-- (roofSplit) kept as NONE, so the roof does not follow the walls again
			if pass.wear[off] == PassWearRules.NONE then
				return false
			end
			pass.wear[off] = PassWearRules.NONE
			return true
		end
		pass.wear[off] = nil
		return true
	end
	local slot = PassWearRules.slotOf(kind, item, slots)
	if not PassWearRules.owns(pass, kind, item) or pass.wear[slot] == item then
		return false
	end
	pass.wear[slot] = item
	return true
end

-- An item just gotten (a claim, or a Christmas buy or present): it goes on by itself while nothing of its kind is
-- on (wearSlots: nothing in its slot). True when it did.
function PassWearRules.putOn(
	pass: CatPassRules.Pass,
	kind: string,
	item: string?,
	slots: boolean?
): boolean
	if item == nil or table.find(PassWearRules.KINDS, kind) == nil then
		return false
	end
	local slot = PassWearRules.slotOf(kind, item, slots)
	if PassWearRules.wornIn(pass, kind, slot, slots) ~= nil then
		return false
	end
	return PassWearRules.set(pass, kind, item, slots)
end

-- A reward just given: an outfit or theme goes on by itself while nothing of its kind is on. True when it did.
function PassWearRules.onGiven(
	pass: CatPassRules.Pass,
	reward: CatPassRules.Reward,
	slots: boolean?
): boolean
	return PassWearRules.putOn(pass, reward.kind, reward.item, slots)
end

-- What the client is sent: what is owned and what is on, for each kind.
-- (issue 2258) `paid` lists the owned Winter Bells items that came from Robux (ChristmasRules.PAID in the save's
-- bellsSource): looks only, so the Looks window shows no luck chip on them (CollectionRules.count leaves them out).
-- Nil from an older server, which reads as none.
-- (wearSlots) `more` holds what is on in each slot other than a kind's own, by Pass.wear key (SLOT_KEYS); nil or
-- empty with the switch off. `isOn` reads both.
export type State = {
	owned: { [string]: { string } },
	wear: { [string]: string },
	paid: { string }?,
	more: { [string]: string }?,
}

-- `paid` is the save's Winter Bells items from Robux (any list); only owned Winter Bells outfits and looks are kept.
function PassWearRules.state(pass: CatPassRules.Pass, paid: { string }?, slots: boolean?): State
	local owned: { [string]: { string } } = {}
	local wear: { [string]: string } = {}
	local more: { [string]: string } = {}
	local robux: { string } = {}
	local given: { string } = paid or {}
	for _, kind in PassWearRules.KINDS do
		owned[kind] = PassWearRules.owned(pass, kind)
		for slot, on in PassWearRules.wornAll(pass, kind, slots) do
			if slot == kind then
				wear[kind] = on
			else
				more[slot] = on
			end
		end
		for _, id in given do
			if
				PassWearRules.isChristmas(kind, id)
				and table.find(owned[kind], id)
				and not table.find(robux, id)
			then
				table.insert(robux, id)
			end
		end
	end
	return { owned = owned, wear = wear, paid = robux, more = more }
end

-- (wearSlots) Whether `state` says `item` of `kind` is on, in any of the kind's slots.
function PassWearRules.isOn(state: State?, kind: string, item: string): boolean
	if state == nil then
		return false
	end
	if state.wear[kind] == item then
		return true
	end
	local more = state.more
	if more == nil then
		return false
	end
	local keys: { string } = PassWearRules.SLOT_KEYS[kind] or {}
	for _, slot in keys do
		if slot ~= kind and more[slot] == item then
			return true
		end
	end
	return false
end

-- (issue 2258) The owned Winter Bells items whose save source is Robux, from the save's bellsItems and bellsSource.
function PassWearRules.paidOf(bellsItems: unknown, bellsSource: unknown): { string }
	local out: { string } = {}
	local sources = ChristmasRules.cleanSources(bellsSource)
	for _, id in ChristmasRules.cleanOwned(bellsItems) do
		if ChristmasRules.sourceOf(sources, id) == ChristmasRules.PAID then
			table.insert(out, id)
		end
	end
	return out
end

-- (issue 2258) Whether `state` says item `id` came from Robux.
function PassWearRules.isPaid(state: State?, id: string): boolean
	local paid = if state then state.paid else nil
	return paid ~= nil and table.find(paid, id) ~= nil
end

-- The State from whatever arrived (the client's side): only kinds and items the game has.
function PassWearRules.cleanState(raw: unknown): State
	local out: State = { owned = {}, wear = {} }
	local data: { [string]: any } = if type(raw) == "table" then raw :: any else {}
	local owned: any = if type(data.owned) == "table" then data.owned else {}
	local wear: any = if type(data.wear) == "table" then data.wear else {}
	local paid: any = if type(data.paid) == "table" then data.paid else {}
	local moreRaw: any = if type(data.more) == "table" then data.more else {}
	local more: { [string]: string } = {}
	local robux: { string } = {}
	for _, kind in PassWearRules.KINDS do
		local list: { string } = {}
		local got: any = owned[kind]
		if type(got) == "table" then
			for _, item in PassWearRules.ITEMS[kind] do
				if table.find(got, item) then
					table.insert(list, item)
				end
			end
		end
		out.owned[kind] = list
		local on: unknown = wear[kind]
		if type(on) == "string" and table.find(list, on) then
			out.wear[kind] = on
		end
		local keys: { string } = PassWearRules.SLOT_KEYS[kind] or {}
		for _, slot in keys do
			local extra: unknown = moreRaw[slot]
			if
				slot ~= kind
				and type(extra) == "string"
				and table.find(list, extra)
				and PassWearRules.slotOf(kind, extra, true) == slot
			then
				more[slot] = extra
			end
		end
		for _, id in list do
			if
				PassWearRules.isChristmas(kind, id)
				and table.find(paid, id)
				and not table.find(robux, id)
			then
				table.insert(robux, id)
			end
		end
	end
	out.paid = robux
	out.more = more
	return out
end

-- Where an outfit sits on a pet (pure maths in plain points, for the client's Spa/PetOutfit). Model-Agent's outfit has its
-- pivot (the Attachment OutfitSlot) on the crown for a "Head" outfit and in the middle of the collar for a "Neck"
-- one, its front toward -Z, at cat size before the pet's scale. A pet has no slot attachments of its own, so the
-- place is read from its parts, all in the pet's own space (its pivot's, the pet facing -Z) as the pet was made,
-- before it is scaled or posed:
--   Head  on top of the head part, sunk a little into the crown so it never floats;
--   Neck  at the neck joint's height (the head's own pivot), just in front of the chest, so the collar closes
--         under the chin and its bow shows in front of the body and not inside it.
-- `head` and `body` are the middles of the head's and the body's main parts, `neck` the head joint's pivot. The
-- answer is a point in the same space; the outfit stands upright there, as the pet does.
PassWearRules.WEAR_HEAD = "Head"
PassWearRules.WEAR_NECK = "Neck"
PassWearRules.HEAD_SINK = 0.04 -- of the head's height
PassWearRules.NECK_FRONT = 0.07 -- studs in front of the chest, at cat size
PassWearRules.HEAD_SLOT = "OutfitHead" -- a pet's own Attachment for a spot, where Model-Agent gives it one:
PassWearRules.NECK_SLOT = "OutfitNeck" -- it wins over the measured place
-- (petAccessories) Accessories have no measured place: they go only on a pet with its own slot (every pet model from
-- issue 2994 has all three). Face and Back are made at cat size and sized to the pet by its attribute SCALE_ATTRIBUTE
-- (its head's size to a cat's); a Chest piece is made at the chest's own size, as a Neck outfit is.
PassWearRules.WEAR_FACE = "Face"
PassWearRules.WEAR_BACK = "Back"
PassWearRules.WEAR_CHEST = "Chest"
PassWearRules.FACE_SLOT = "OutfitFace"
PassWearRules.BACK_SLOT = "OutfitBack"
PassWearRules.CHEST_SLOT = "OutfitChest"
PassWearRules.SCALE_ATTRIBUTE = "OutfitScale"

-- (petAccessories) The pet's slot an accessory with Wear `wear` goes on, and whether it is sized by SCALE_ATTRIBUTE;
-- nil for a Wear that is not an accessory's.
function PassWearRules.accessorySlot(wear: unknown): (string?, boolean)
	if wear == PassWearRules.WEAR_FACE then
		return PassWearRules.FACE_SLOT, true
	elseif wear == PassWearRules.WEAR_BACK then
		return PassWearRules.BACK_SLOT, true
	elseif wear == PassWearRules.WEAR_CHEST then
		return PassWearRules.CHEST_SLOT, false
	end
	return nil, false
end

-- (petAccessories) A pet's accessory scale from its attribute, 1 for anything that is not a sane number.
function PassWearRules.scaleOf(raw: unknown): number
	if type(raw) == "number" and raw == raw and raw > 0.05 and raw < 20 then
		return raw
	end
	return 1
end

function PassWearRules.place(
	wear: string,
	head: Vector3,
	headSize: Vector3,
	body: Vector3,
	bodySize: Vector3,
	neck: Vector3
): Vector3
	if wear == PassWearRules.WEAR_NECK then
		local front = body.Z - bodySize.Z / 2
		return Vector3.new(neck.X, neck.Y, front - PassWearRules.NECK_FRONT)
	end
	return head + Vector3.new(0, headSize.Y * (0.5 - PassWearRules.HEAD_SINK), 0)
end

return table.freeze(PassWearRules)
