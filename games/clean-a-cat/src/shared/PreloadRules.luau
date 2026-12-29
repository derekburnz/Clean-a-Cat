--!strict
-- PreloadRules (switch firstPreload, issue 1183): which pictures UI/Preload fetches as the HUD starts, in what order,
-- and which of them it keeps drawn through the opening so their first real draw is never blank.
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local LooksPackRules = require(script.Parent:WaitForChild("LooksPackRules"))
local PackPreviewRules = require(script.Parent:WaitForChild("PackPreviewRules"))
local PassPitchRules = require(script.Parent:WaitForChild("PassPitchRules"))
local StarterViewRules = require(script.Parent:WaitForChild("StarterViewRules"))

local PreloadRules = {}

PreloadRules.FLAG = "firstPreload"
PreloadRules.FIRST = { "Suds", "Midas" } -- the portraits the opening shows (Meet Suds!, the Starter pack's pet)

-- Icons the opening's cards draw: the Meet Suds! card's stars, rows and coins, and the Starter ad's pictures.
PreloadRules.WARM_ICONS = {
	"Star",
	"StarBig", -- (recapStars) the wash card's five stars, gold and empty
	"StarEmpty",
	"Coins",
	"Paw",
	"Heart",
	"Sparkle",
	"Station",
	"Mud",
	"Bow",
	"Sponge",
	"ShopGoldenSponge",
	"ShopBuilder2",
	StarterViewRules.PET_ICON,
	StarterViewRules.PLAIN_ICON, -- (starterPlain) Midas with no sparkles
}
PreloadRules.WARM_SECONDS = 300

-- (switch shopOnly, issue 2314; Derek 2026-12-08: "a lot of the passes are fuzzy and loading when I go to open shop for
-- the first time") the Shop's pictures: every pass, the Starter Pack, a crate, the tab pictures and the marks on the
-- cards. With `shop` they load right after the opening's portraits and stay warm with the opening's icons, so the
-- first Shop open draws them sharp.
PreloadRules.SHOP_FLAG = "shopOnly"
PreloadRules.SHOP_ICONS = {
	"ShopCoins2x",
	"ShopCoins3x",
	"ShopCoins4x",
	"ShopEveryPass",
	"ShopCatPass", -- the CatPass card and tab (issue 2720)
	"ShopBuilder2",
	"ShopGoldenSponge",
	"ShopExtraWorker",
	"ShopPetSlot2",
	StarterViewRules.PET_ICON,
	StarterViewRules.PLAIN_ICON, -- (starterPlain) Midas with no sparkles
	"Crate",
	"CrateBubble", -- (crateNow, issue 4617) what the plain crate draws now
	"Shop",
	"Star",
	"Crown",
	"Coins",
	"Paw",
	"Gift",
	"Lock",
	"Check",
}
-- (issue 4753) the vibrant pictures of the one page Shop (issue 4752), by Icons name. No window draws them yet, so
-- `order` leaves them out of the join preload unless it is told `cards`: that page passes its own switch.
PreloadRules.SHOP_CARDS = {
	"ShopCardCoins2x",
	"ShopCardCoins3x",
	"ShopCardCoins4x",
	"ShopCardPetSlot2",
	"ShopCardExtraWorker",
	"ShopCardGoldenSponge",
	"ShopCardEveryPass",
	"ShopCardCatPass1",
	"ShopCardThankYou",
	"ShopCardStarterPet",
	"ShopCardPackStylish",
	"ShopCardPackRoyal",
	"ShopCardPackAdventure",
	"ShopCardPackDreamy",
}
-- (switch shopScroll, issue 5176; Derek 2026-12-29: "shop menu when scrolling is slightly laggy at start") the pictures
-- further down the Shop's one page, which UI/Preload keeps drawn for the whole visit: Roblox made each one ready only as
-- it first scrolled into view, and nothing had even fetched the CatPass card's. The SHOP_CARDS, the pet in each looks
-- pack, and what the pass of the season at `now` shows. Empty ids and repeats are left out.
PreloadRules.SCROLL_FLAG = "shopScroll"
function PreloadRules.pageList(icons: { [string]: string }, now: number): { string }
	local list: { string } = {}
	local function add(id: string?)
		if id and id ~= "" and not table.find(list, id) then
			table.insert(list, id)
		end
	end
	for _, name in PreloadRules.SHOP_CARDS do
		add(icons[name])
	end
	for _, pack in LooksPackRules.PACKS do
		local pics = PackPreviewRules.picsOf(pack.key)
		if pics[1] then
			add(icons[pics[1].icon])
		end
	end
	local season = CatPassRules.seasonAt(now)
	if season then
		for _, card in PassPitchRules.cards(CatPassRules.rewards(season, CatPassRules.PAID)) do
			add(card.picture)
		end
	end
	return list
end
-- (switch hudDeclutter, issue 2713; Derek 2026-12-10: "the ui button icon ... takes too long to load sometimes") the
-- HUD's own pictures: the round icon row, the quick menu and the coins. With `hud` they load right after the opening's
-- portraits and stay warm with the opening's icons, so no HUD button pops in late.
PreloadRules.HUD_FLAG = "hudDeclutter"
PreloadRules.HUD_ICONS = {
	"Settings",
	"Quests",
	"CatPassTicket",
	"Calendar",
	"Pets",
	"Bow",
	"Index",
	"Shop",
	"Build",
	"TabUpgrades",
	"TabBuildings", -- with "Build", the two pictures of BuildHouse (buildName, issue 3939)
	"Helpers",
	"Gift",
	"Coins",
	"Friends",
}
-- (switch hudReady, issue 3872; Derek 2026-12-22: "my ui buttons was empty and is slowly loading in... this should never
-- happen") every picture a HUD menu button or the coin pill can draw at join, by Icons name: these load before all the
-- rest, and the buttons and the loading screen wait for them (UI/HUD/PictureReady). A new HUD button's picture goes
-- here; the UI gate's HudReady scene fails when a button draws one that is not listed.
PreloadRules.READY_FLAG = "hudReady"
PreloadRules.HUD_FIRST = {
	"Shop",
	"TabUpgrades",
	"Build", -- with "TabBuildings", the two pictures of the Build button (buildName, issue 3939)
	"TabBuildings",
	"Index",
	"Helpers",
	"Pets",
	"Quests",
	"Coins",
	"Gift",
	"CatPassTicket",
	"ShopCatPass", -- the ticket with passBanner on
	"Settings",
	"ShopCoins2x", -- the coin boost button
	"GiftOpen", -- (groupGift) the group's FREE gift
	StarterViewRules.PET_ICON, -- the Starter button
	StarterViewRules.PLAIN_ICON, -- (starterPlain) the Starter button with no sparkles
	"ShopPetSlot2", -- (starterStack) the other things in the Starter Pack's pile
	"ShopCoins3x",
	"ShopExtraWorker",
}
PreloadRules.HUD_HOLD = 10 -- seconds from the client's start: after this the buttons show whatever is still loading
PreloadRules.HUD_ALONE = 5 -- seconds the rest of the join preload waits for the HUD's pictures at most

-- The ids of HUD_FIRST, each once, empty ones left out.
function PreloadRules.hudList(icons: { [string]: string }): { string }
	local list: { string } = {}
	for _, name in PreloadRules.HUD_FIRST do
		local id = icons[name]
		if id and id ~= "" and not table.find(list, id) then
			table.insert(list, id)
		end
	end
	return list
end

-- Whether the HUD still waits for its pictures `elapsed` seconds after the client's start.
-- (skipNow, issue 4178) `skipped`: the player pressed the loading screen's Skip, so nothing is held any more.
function PreloadRules.hudHeld(allIn: boolean, elapsed: number, skipped: boolean?): boolean
	return not allIn and skipped ~= true and elapsed < PreloadRules.HUD_HOLD
end

-- Switch skipNow (issue 4178; Derek 2026-12-23: "IF SKIPPING loading screen at start nothing loads even if a player
-- skips the ui especially and spa part of the game should pretty much instantly load"). The loading screen covered
-- two waits of our own, and Skip showed them: the HUD's buttons stayed hidden until their pictures were in (HUD_HOLD),
-- and the join preload (every icon, the cats' portraits, then the windows' pictures) asked Roblox for hundreds of
-- pictures ahead of the spa's own meshes and textures. With the switch on, Skip ends the HUD's hold at once (a late
-- picture shows its stand-in), and the join preload takes its turn after the world: once the game is loaded and
-- Roblox's download queue is empty, WORLD_TURN seconds after the game loaded at most, WORLD_CAP from the client's
-- start whatever happens. The HUD's own pictures still go first.
PreloadRules.NOW_FLAG = "skipNow"
PreloadRules.WORLD_TURN = 6 -- seconds after the game is loaded: the join preload starts then whatever is left
PreloadRules.WORLD_CAP = 15 -- seconds from the client's start: it starts then even if the game never says loaded

-- (skipNow) Whether the world has had its turn, so the join preload may start. `loaded` is game:IsLoaded(), `queue`
-- Roblox's download queue now (not a number counts as empty), `sinceLoaded` seconds since the game was first seen
-- loaded (nil before), `elapsed` seconds since the client started.
function PreloadRules.worldHad(
	loaded: boolean,
	queue: unknown,
	sinceLoaded: number?,
	elapsed: number
): boolean
	if elapsed ~= elapsed or elapsed >= PreloadRules.WORLD_CAP then
		return true
	end
	if not loaded or sinceLoaded == nil then
		return false
	end
	local left = if type(queue) == "number" and queue == queue then queue else 0
	return left <= 0 or sinceLoaded >= PreloadRules.WORLD_TURN
end

-- How many cats' clean portraits load ahead when the caller names the cats to prefer. The group upload of 2026-12-07
-- took the table from about 50 clean portraits to over 130 (512 px each): fetching them all at join is a lot of data
-- and picture memory for a phone, so the commonest cats load ahead and the rest load when first drawn.
PreloadRules.CATS = 48

-- The opening's pictures, by id: the FIRST portraits and the WARM_ICONS (and with `shop` the SHOP_ICONS). Empty ids
-- and repeats are left out.
function PreloadRules.warmList(
	icons: { [string]: string },
	portraits: { [string]: string },
	shop: boolean?,
	hud: boolean?
): { string }
	local list: { string } = {}
	local seen: { [string]: boolean } = {}
	local function add(id: string?)
		if id and id ~= "" and not seen[id] then
			seen[id] = true
			table.insert(list, id)
		end
	end
	for _, name in PreloadRules.FIRST do
		add(portraits[name])
	end
	if hud then
		for _, name in PreloadRules.HUD_ICONS do
			add(icons[name])
		end
	end
	for _, name in PreloadRules.WARM_ICONS do
		add(icons[name])
	end
	if shop then
		for _, name in PreloadRules.SHOP_ICONS do
			add(icons[name])
		end
	end
	return list
end

-- The images in the order they load: the opening's portraits, every icon by name, then each cat's clean portrait.
-- Empty ids (no upload yet) and repeats are left out. With `prefer` (cat names, the likeliest to be seen first) only
-- those cats' portraits follow the icons, in that order, CATS of them at most. With `shop` the SHOP_ICONS come right
-- after the opening's portraits, before the other icons; with `hud` the HUD_ICONS come before those. The SHOP_CARDS are
-- left out unless `cards`.
function PreloadRules.order(
	icons: { [string]: string },
	portraits: { [string]: string },
	prefer: { string }?,
	shop: boolean?,
	hud: boolean?,
	cards: boolean?
): { string }
	local list: { string } = {}
	local seen: { [string]: boolean } = {}
	local function add(id: string?)
		if id and id ~= "" and not seen[id] then
			seen[id] = true
			table.insert(list, id)
		end
	end
	for _, name in PreloadRules.FIRST do
		add(portraits[name])
	end
	if hud then
		for _, name in PreloadRules.HUD_ICONS do
			add(icons[name])
		end
	end
	if shop then
		for _, name in PreloadRules.SHOP_ICONS do
			add(icons[name])
		end
	end
	local iconNames: { string } = {}
	for name in icons do
		if cards or not table.find(PreloadRules.SHOP_CARDS, name) then
			table.insert(iconNames, name)
		end
	end
	table.sort(iconNames)
	for _, name in iconNames do
		add(icons[name])
	end
	if prefer then
		local count = 0
		for _, name in prefer do
			if count >= PreloadRules.CATS then
				break
			end
			local id: string? = portraits[name]
			if id and id ~= "" and not seen[id] then
				add(id)
				count += 1
			end
		end
		return list
	end
	local cats: { string } = {}
	for name in portraits do
		if not string.find(name, "_", 1, true) then
			table.insert(cats, name)
		end
	end
	table.sort(cats)
	for _, name in cats do
		add(portraits[name])
	end
	return list
end

-- (switch windowPreload, issue 3649; Derek 2026-12-19: "crates menu when opened you can see everything load in
-- quickly but its weird seeing it all load in") the windows' own pictures. The join batch above covers every icon and
-- the commonest cats; the windows also draw the other cats' clean portraits (Queue, Hotel, Index), every pet's portrait
-- and whole picture (Pets, Crates, Crate) and the players' faces (Town map). With the switch on, IDLE_WAIT seconds
-- after the join batch is in, the rest of them load BATCH at a time, BATCH_GAP seconds apart, so a first open of any
-- window draws them at once. Dirt level portraits (432) are too many for that: Preload.cats fetches those of the cats
-- in line as the line changes.
PreloadRules.WINDOW_FLAG = "windowPreload"
PreloadRules.IDLE_WAIT = 1
PreloadRules.BATCH = 24
PreloadRules.BATCH_GAP = 0.1
PreloadRules.FACE_SIZE = 150 -- the Town map card's face (UI/TownMapCard)

-- Every portrait not already in `loaded` (ids), clean ones only (no "_Dirty"), cats and pets by name first, then the
-- pets' whole pictures ("PetWhole_"), each once. Empty ids are left out.
function PreloadRules.windowList(
	portraits: { [string]: string },
	loaded: { [string]: boolean }
): { string }
	local heads: { string } = {}
	local wholes: { string } = {}
	for name in portraits do
		if string.find(name, "_Dirty", 1, true) then
			continue
		end
		if string.sub(name, 1, 9) == "PetWhole_" then
			table.insert(wholes, name)
		else
			table.insert(heads, name)
		end
	end
	table.sort(heads)
	table.sort(wholes)
	local list: { string } = {}
	local seen: { [string]: boolean } = table.clone(loaded)
	for _, names in { heads, wholes } do
		for _, name in names do
			local id = portraits[name]
			if id ~= "" and not seen[id] then
				seen[id] = true
				table.insert(list, id)
			end
		end
	end
	return list
end

-- A player's face as the Town map card draws it.
function PreloadRules.face(userId: number): string
	return `rbxthumb://type=AvatarHeadShot&id={userId}&w={PreloadRules.FACE_SIZE}&h={PreloadRules.FACE_SIZE}`
end

return table.freeze(PreloadRules)
