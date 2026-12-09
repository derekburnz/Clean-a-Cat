--!strict
-- CatalogueRules: the Build catalogue's new builds (switch buildCatalogue, claim issue 1374; Gameplay-Engineer's draft
-- build-catalogue-2026-11-30.md with Growth-Agent's review on #1369). BuildRules holds each one as a build item (price,
-- time, slot); this module holds what each one adds once built and where its model stands in the plot:
--   perks:  tips (a share added to every customer's tip), patience (a share added to every waiting customer's heart
--           bar) and rarer (the Spa Sign, switch doorSign: the share of each customer roll moved one rarity up,
--           CatRules.shifted), speed (the Rinser, switch rinser: how much faster the hand rinse goes), wetTips (the
--           Warm Towel Rack, switch towelRack: tips on a cat that needed drying, inside the tips cap) and rarePay (the
--           Grooming Room, switch groomingRoom: a Rare or rarer cat's coins), refill (the Cat Cafe Corner, switch
--           cafeCorner: seconds sooner the next customer walks in, with its patience). The Rooftop Sun Deck (switch
--           sunDeck) filled the tip jar faster; with the jar gone (issue 2311) it is decor. Tiers of one group (the
--           Counter) count only the best one built. Totals are capped (TIPS_CAP,
--           PATIENCE_CAP, Growth: stacked tips about 20%), so a build is always a nice extra, never needed.
--   places: Model-Agent's CleanACat_Build_ models (PRs 1302 and 1325) and the plot spot attachments each one is
--           pivoted to. A group shows only its best tier built.
-- No requires, so BuildRules can read it; pure, so tests/specs/CatalogueRules.spec.luau covers it.

local CatalogueRules = {}

CatalogueRules.FLAG = "buildCatalogue"
CatalogueRules.FOLDER = "CleanACat_Catalogue" -- in each plot model: the placed catalogue models
CatalogueRules.TIPS_CAP = 0.2
CatalogueRules.PATIENCE_CAP = 0.3
CatalogueRules.RARER_CAP = 0.15
CatalogueRules.SPEED_CAP = 0.3 -- Growth on #1369: hand step speed from builds is 30% at most, all together
-- (switch bigSteps, issue 1594; Design's tuning section 17. Derek, 2026-12-03: "everything should at least be 10%")
-- With the switch on every build's bonus is 10% or more (BIG_PERKS), with caps that sit above the sum of every
-- build, so no buy is ever swallowed by a cap. Every function below takes `big` (the switch) last; BuildRules
-- passes it and holds the prices that rise to match.
CatalogueRules.BIG_FLAG = "bigSteps"
CatalogueRules.BIG_TIPS_CAP = 0.75
CatalogueRules.BIG_PATIENCE_CAP = 0.5 -- 0.4 before the Rug Set got its 10% (issue 1715)
CatalogueRules.BIG_RARER_CAP = 0.3

export type Perk = {
	tips: number?, -- share of every tip, 0.02 is +2%
	patience: number?, -- share of every heart bar's length
	rarer: number?, -- share of each rarity's chance moved one rarity up (CatRules.shifted)
	speed: number?, -- share faster the hand rinse goes (ScrubController)
	wetTips: number?, -- share added to the tip of a cat that needed drying (counts toward TIPS_CAP)
	rarePay: number?, -- share added to the coins of a Rare or rarer cat (RARE_PAY)
	pay: number?, -- share added to every cat's coins (the tub look, switch tubLook)
	refill: number?, -- seconds sooner a new customer walks in after one is taken (BuildRules.refillSeconds)
	group: string?, -- tiers of one slot: only the best built counts and shows
	onTop: boolean?, -- with bigSteps its tips are added after BIG_TIPS_CAP, so the buy is never swallowed (perks)
	rank: number?, -- the tier's place in its group, 1 first
	say: string, -- the Build window's short line ("+2% tips", "Looks nice")
}

export type Place = {
	model: string, -- an Assets (or catStash) model name
	spots: { string }, -- plot spot attachments, one copy at each
	needs: { [string]: string }?, -- a spot that shows only once this station is built (a tub there)
	tub: boolean?, -- stands as the tub at its spot does: SpotTub turned with spawnView (SpaLayout.slotTubSpot)
}

-- The tubs: the first at SpotTub, the bought ones at their station spots (SpaLayout's tub stations).
local TUB_SPOTS = { "SpotTub", "SpotStation2", "SpotStation3", "SpotStation4" }
local TUB_NEEDS = table.freeze({
	SpotStation2 = "SecondTub",
	SpotStation3 = "ThirdTub",
	SpotStation4 = "FourthTub",
})
local function rinser(tier: number): Place
	return table.freeze({
		model = `CleanACat_Build_Rinser{tier}`,
		spots = TUB_SPOTS,
		needs = TUB_NEEDS,
		tub = true,
	}) :: Place
end

CatalogueRules.PERKS = table.freeze({
	FrontGarden = table.freeze({ patience = 0.15, say = "Heart bars last 15% longer" }) :: Perk,
	Counter1 = table.freeze({ tips = 0.02, group = "Counter", rank = 1, say = "+2% tips" }) :: Perk,
	Counter2 = table.freeze({ tips = 0.04, group = "Counter", rank = 2, say = "+4% tips" }) :: Perk,
	Counter3 = table.freeze({ tips = 0.06, group = "Counter", rank = 3, say = "+6% tips" }) :: Perk,
	Counter4 = table.freeze({ tips = 0.08, group = "Counter", rank = 4, say = "+8% tips" }) :: Perk,
	PottedPlants = table.freeze({ tips = 0.01, say = "Looks nice, +1% tips" }) :: Perk,
	BubbleWallpaper = table.freeze({ tips = 0.02, say = "Looks nice, +2% tips" }) :: Perk,
	FishTank = table.freeze({ patience = 0.1, say = "Heart bars last 10% longer" }) :: Perk,
	Chandelier = table.freeze({ tips = 0.03, say = "Looks nice, +3% tips" }) :: Perk,
	RugSet = table.freeze({ say = "Looks nice" }) :: Perk,
	-- the Spa Sign (switch doorSign): wood, neon, gold
	SpaSign1 = table.freeze({
		rarer = 0.05,
		group = "Sign",
		rank = 1,
		say = "A few more rare cats",
	}) :: Perk,
	SpaSign2 = table.freeze({ rarer = 0.1, group = "Sign", rank = 2, say = "More rare cats" }) :: Perk,
	SpaSign3 = table.freeze({ rarer = 0.15, group = "Sign", rank = 3, say = "Lots more rare cats" }) :: Perk,
	-- the Rinser on each tub (switch rinser): hand jug, hose, rain shower, spa jets
	Rinser1 = table.freeze({ speed = 0.05, group = "Rinser", rank = 1, say = "Rinse 5% faster" }) :: Perk,
	Rinser2 = table.freeze({ speed = 0.1, group = "Rinser", rank = 2, say = "Rinse 10% faster" }) :: Perk,
	Rinser3 = table.freeze({ speed = 0.2, group = "Rinser", rank = 3, say = "Rinse 20% faster" }) :: Perk,
	Rinser4 = table.freeze({ speed = 0.3, group = "Rinser", rank = 4, say = "Rinse 30% faster" }) :: Perk,
	TowelRack = table.freeze({ wetTips = 0.1, say = "+10% tips on wet cats" }) :: Perk, -- switch towelRack
	GroomingRoom = table.freeze({ rarePay = 0.15, say = "+15% coins on rare cats" }) :: Perk, -- switch groomingRoom
	CafeCorner = table.freeze({ -- switch cafeCorner
		patience = 0.1,
		refill = 1,
		say = "Customers come sooner and wait 10% longer",
	}) :: Perk,
	SunDeck = table.freeze({ say = "Looks nice" }) :: Perk, -- switch sunDeck; decor since the tip jar went (issue 2311)
	-- the seats outside (switch waitSeats; Design-Agent on issue 1864): 2, 3 and 4 seats for waiting owners, tips
	-- from the second on. With bigSteps every one gives 10% or more (BIG_PERKS) on top of BIG_TIPS_CAP (onTop).
	WaitSeats1 = table.freeze({
		group = "WaitSeats",
		rank = 1,
		say = "2 seats for waiting owners",
	}) :: Perk,
	WaitSeats2 = table.freeze({
		tips = 0.05,
		onTop = true,
		group = "WaitSeats",
		rank = 2,
		say = "3 seats, +5% tips",
	}) :: Perk,
	WaitSeats3 = table.freeze({
		tips = 0.1,
		onTop = true,
		group = "WaitSeats",
		rank = 3,
		say = "4 seats, +10% tips",
	}) :: Perk,
	-- the tub look (switch tubLook; Design-Agent's Tub look line on issues 1864 and 1890): the tubs start tin, and
	-- each material pays more coins for every wash, at every tub. Every step is already 10% or more, so bigSteps
	-- leaves them as they are. No PLACES entry: the tubs themselves change (TubLookRules), nothing is put beside them.
	TubLook1 = table.freeze({
		pay = 0.1,
		group = "TubLook",
		rank = 1,
		say = "Wood tubs, +10% coins",
	}) :: Perk,
	TubLook2 = table.freeze({
		pay = 0.15,
		group = "TubLook",
		rank = 2,
		say = "Porcelain tubs, +15% coins",
	}) :: Perk,
	TubLook3 = table.freeze({
		pay = 0.2,
		group = "TubLook",
		rank = 3,
		say = "Marble tubs, +20% coins",
	}) :: Perk,
	TubLook4 = table.freeze({
		pay = 0.3,
		group = "TubLook",
		rank = 4,
		say = "Gold tubs, +30% coins",
	}) :: Perk,
}) :: { [string]: Perk }

-- (switch bigSteps) the builds whose bonus changes, whole; every other build keeps its PERKS entry
CatalogueRules.BIG_PERKS = table.freeze({
	Counter1 = table.freeze({ tips = 0.1, group = "Counter", rank = 1, say = "+10% tips" }) :: Perk,
	Counter2 = table.freeze({ tips = 0.2, group = "Counter", rank = 2, say = "+20% tips" }) :: Perk,
	Counter3 = table.freeze({ tips = 0.3, group = "Counter", rank = 3, say = "+30% tips" }) :: Perk,
	Counter4 = table.freeze({ tips = 0.4, group = "Counter", rank = 4, say = "+40% tips" }) :: Perk,
	PottedPlants = table.freeze({ tips = 0.1, say = "+10% tips" }) :: Perk,
	BubbleWallpaper = table.freeze({ tips = 0.1, say = "+10% tips" }) :: Perk,
	FishTank = table.freeze({ patience = 0.15, say = "Heart bars last 15% longer" }) :: Perk,
	Chandelier = table.freeze({ tips = 0.15, say = "+15% tips" }) :: Perk,
	SpaSign1 = table.freeze({ rarer = 0.1, group = "Sign", rank = 1, say = "+10% rare cats" }) :: Perk,
	SpaSign2 = table.freeze({ rarer = 0.2, group = "Sign", rank = 2, say = "+20% rare cats" }) :: Perk,
	SpaSign3 = table.freeze({ rarer = 0.3, group = "Sign", rank = 3, say = "+30% rare cats" }) :: Perk,
	Rinser1 = table.freeze({ speed = 0.1, group = "Rinser", rank = 1, say = "Rinse 10% faster" }) :: Perk,
	Rinser2 = table.freeze({ speed = 0.15, group = "Rinser", rank = 2, say = "Rinse 15% faster" }) :: Perk,
	-- (issue 1715, Derek 2026-12-04: "remove all "looks nice" only builds or make them actually do stuff") the one
	-- build that only looked nice now does something, and no line says "Looks nice" with bigSteps on
	RugSet = table.freeze({ patience = 0.1, say = "Heart bars last 10% longer" }) :: Perk,
	-- the seats outside (switch waitSeats; Design-Agent 2026-12-06): +10%, +15% and +20% tips, on top of the cap
	WaitSeats1 = table.freeze({
		tips = 0.1,
		onTop = true,
		group = "WaitSeats",
		rank = 1,
		say = "2 seats, +10% tips",
	}) :: Perk,
	WaitSeats2 = table.freeze({
		tips = 0.15,
		onTop = true,
		group = "WaitSeats",
		rank = 2,
		say = "3 seats, +15% tips",
	}) :: Perk,
	WaitSeats3 = table.freeze({
		tips = 0.2,
		onTop = true,
		group = "WaitSeats",
		rank = 3,
		say = "4 seats, +20% tips",
	}) :: Perk,
}) :: { [string]: Perk }

-- What build `id` adds, with the switch bigSteps (`big`) or without; nil for an id that is no catalogue build.
function CatalogueRules.perk(id: string, big: boolean?): Perk?
	if big then
		local bigger = CatalogueRules.BIG_PERKS[id]
		if bigger then
			return bigger
		end
	end
	return CatalogueRules.PERKS[id]
end

CatalogueRules.PLACES = table.freeze({
	FrontGarden = table.freeze({
		model = "CleanACat_Build_FrontGarden",
		spots = { "SpotFrontGarden" },
	}) :: Place,
	Counter1 = table.freeze({ model = "CleanACat_Build_Counter1", spots = { "SpotCounterTier" } }) :: Place,
	Counter2 = table.freeze({ model = "CleanACat_Build_Counter2", spots = { "SpotCounterTier" } }) :: Place,
	Counter3 = table.freeze({ model = "CleanACat_Build_Counter3", spots = { "SpotCounterTier" } }) :: Place,
	Counter4 = table.freeze({ model = "CleanACat_Build_Counter4", spots = { "SpotCounterTier" } }) :: Place,
	PottedPlants = table.freeze({
		model = "CleanACat_Build_PottedPlant",
		spots = { "SpotPlant1", "SpotPlant2", "SpotPlant3" },
	}) :: Place,
	BubbleWallpaper = table.freeze({
		model = "CleanACat_Build_BubbleWallpaper",
		spots = { "SpotWallpaper" },
	}) :: Place,
	FishTank = table.freeze({ model = "CleanACat_Build_FishTank", spots = { "SpotFishTank" } }) :: Place,
	Chandelier = table.freeze({
		model = "CleanACat_Build_Chandelier",
		spots = { "SpotChandelier" },
	}) :: Place,
	RugSet = table.freeze({ model = "CleanACat_Build_Rug", spots = { "SpotTub" } }) :: Place, -- the first tub's mat
	SpaSign1 = table.freeze({ model = "CleanACat_Build_SpaSign1", spots = { "SpotDoorSign" } }) :: Place,
	SpaSign2 = table.freeze({ model = "CleanACat_Build_SpaSign2", spots = { "SpotDoorSign" } }) :: Place,
	SpaSign3 = table.freeze({ model = "CleanACat_Build_SpaSign3", spots = { "SpotDoorSign" } }) :: Place,
	TowelRack = table.freeze({ model = "CleanACat_Build_TowelRack", spots = { "SpotTowelRack" } }) :: Place,
	GroomingRoom = table.freeze({
		model = "CleanACat_Build_GroomingRoom",
		spots = { "SpotGrooming" },
	}) :: Place,
	CafeCorner = table.freeze({ model = "CleanACat_Build_CafeCorner", spots = { "SpotCafe" } }) :: Place,
	SunDeck = table.freeze({ model = "CleanACat_Build_SunDeck", spots = { "SpotSunDeck" } }) :: Place,
	-- pivoted at the base's middle, front along the spot's look; each has Seat1.. attachments (WaitAreaRules)
	WaitSeats1 = table.freeze({ model = "CleanACat_Build_WaitSeats1", spots = { "SpotWaitSeats" } }) :: Place,
	WaitSeats2 = table.freeze({ model = "CleanACat_Build_WaitSeats2", spots = { "SpotWaitSeats" } }) :: Place,
	WaitSeats3 = table.freeze({ model = "CleanACat_Build_WaitSeats3", spots = { "SpotWaitSeats" } }) :: Place,
	Rinser1 = rinser(1),
	-- Rinser2 (the hose) has no model: its brass post stood on the tub's rim like a floating stand (Derek,
	-- 2026-12-09: "not sure what this floating gold thing in main tub is holding smth but remove it", issue 2538).
	-- The perk stays.
	Rinser3 = rinser(3),
	Rinser4 = rinser(4),
}) :: { [string]: Place }

-- (switch plainWalls, issue 2573) Builds that count for their perk but draw nothing on the walls while the switch is
-- on: the spa's walls stay one plain finish (Derek, 2026-12-09: "too much wallpaper missmatching make it clean and
-- simple"). A wall look players pick comes with its own issue; the models stay in Assets for it.
CatalogueRules.PLAIN_FLAG = "plainWalls"
-- (switch wallLooks, issue 2578) The same builds are then a wall look the player picks in the Looks window
-- (PassWearRules.BUILT, drawn by PassWearService in the theme slot): the build itself still draws nothing.
CatalogueRules.LOOKS_FLAG = "wallLooks"
CatalogueRules.LOOK_ONLY = table.freeze({ BubbleWallpaper = true }) :: { [string]: boolean }

-- Does the build `id` draw no model while `plain` (the plainWalls switch) is on?
function CatalogueRules.plainHides(id: string, plain: boolean): boolean
	return plain and CatalogueRules.LOOK_ONLY[id] == true
end

-- The models the walk-in plot (switch spaInside) uses in place of the big plot's: a build drawn in the plot's own
-- frame at a spot that stays put while the walk-in room is 16 deeper (issue 2538: the big plot's wallpaper hung its
-- back wall across the middle of the wash floor there).
CatalogueRules.INSIDE_MODELS = table.freeze({
	CleanACat_Build_BubbleWallpaper = "CleanACat_Build_BubbleWallpaper_Inside",
}) :: { [string]: string }

-- The model to draw for `model` on this plot: the walk-in one where it has its own.
function CatalogueRules.modelFor(model: string, inside: boolean): string
	return if inside then CatalogueRules.INSIDE_MODELS[model] or model else model
end

-- (switch counterWall, issue 2579) With the walk-in spa's wall counter the Counter line's tiers are Model's full
-- length covers, one finish from the wall to the counter's end, each on its own spot of the wall counter (the middle
-- of its length). Every other build stands as PLACES says.
CatalogueRules.WALL_PLACES = table.freeze({
	Counter1 = table.freeze({
		model = "CleanACat_Build_CounterWall1",
		spots = { "SpotCounterWall1" },
	}) :: Place,
	Counter2 = table.freeze({
		model = "CleanACat_Build_CounterWall2",
		spots = { "SpotCounterWall2" },
	}) :: Place,
	Counter3 = table.freeze({
		model = "CleanACat_Build_CounterWall3",
		spots = { "SpotCounterWall3" },
	}) :: Place,
	Counter4 = table.freeze({
		model = "CleanACat_Build_CounterWall4",
		spots = { "SpotCounterWall4" },
	}) :: Place,
}) :: { [string]: Place }

-- The ids that count now: built (`stations`) and in the game (`shown`), with only the best tier of each group.
function CatalogueRules.counted(
	stations: { [string]: boolean },
	shown: (id: string) -> boolean
): { string }
	local best: { [string]: string } = {} -- group -> its best built id
	local out: { string } = {}
	for id, perk in CatalogueRules.PERKS do
		if stations[id] == true and shown(id) then
			local group = perk.group
			if group then
				local now = best[group]
				local nowRank: number = if now then (CatalogueRules.PERKS[now].rank or 0) else -1
				if (perk.rank or 0) > nowRank then
					best[group] = id
				end
			else
				table.insert(out, id)
			end
		end
	end
	for _, id in best do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end

-- The rarities the Grooming Room's rarePay counts for: Rare and rarer, and special visitors' cats.
CatalogueRules.RARE_PAY = table.freeze({
	Rare = true,
	Epic = true,
	Legendary = true,
	Special = true,
}) :: { [string]: boolean }

-- What the builds need to know of one customer's cat: whether it needed drying (the Towel Rack's wetTips).
export type CatFacts = { wet: boolean }

-- The tip and heart bar shares the builds give, each capped here and nowhere else (Growth: stacked tips at most
-- +20%, bars at most +30%). With `cat`, the tips include what that cat earns (the Towel Rack on a wet cat).
function CatalogueRules.perks(
	stations: { [string]: boolean },
	shown: (id: string) -> boolean,
	cat: CatFacts?,
	big: boolean?
): (number, number)
	local tips, patience, wet, top = 0, 0, 0, 0
	for _, id in CatalogueRules.counted(stations, shown) do
		local perk = CatalogueRules.perk(id, big) :: Perk
		if big and perk.onTop then
			top += perk.tips or 0
		else
			tips += perk.tips or 0
		end
		patience += perk.patience or 0
		if cat and cat.wet then
			wet += perk.wetTips or 0
		end
	end
	if big then
		-- BIG_TIPS_CAP is the sum of the Counter and the decor; the Towel Rack's tips on a wet cat and the waiting
		-- seats' tips (onTop) come on top, so those buys are never swallowed either
		return math.min(tips, CatalogueRules.BIG_TIPS_CAP) + wet + top,
			math.min(patience, CatalogueRules.BIG_PATIENCE_CAP)
	end
	tips += wet
	return math.min(tips, CatalogueRules.TIPS_CAP), math.min(patience, CatalogueRules.PATIENCE_CAP)
end

-- The seconds sooner a new customer walks in with the builds (the Cafe Corner).
function CatalogueRules.extras(
	stations: { [string]: boolean },
	shown: (id: string) -> boolean
): number
	local refill = 0
	for _, id in CatalogueRules.counted(stations, shown) do
		local perk = CatalogueRules.PERKS[id]
		refill += perk.refill or 0
	end
	return refill
end

-- The share the builds add to the coins of a cat of `rarity`: the tub look on every cat (switch tubLook), and the
-- Grooming Room on Rare and rarer. 0 with neither built.
function CatalogueRules.pay(
	stations: { [string]: boolean },
	shown: (id: string) -> boolean,
	rarity: string?
): number
	local rare = rarity ~= nil and CatalogueRules.RARE_PAY[rarity] == true
	local share = 0
	for _, id in CatalogueRules.counted(stations, shown) do
		local perk = CatalogueRules.PERKS[id]
		share += perk.pay or 0
		if rare then
			share += perk.rarePay or 0
		end
	end
	return share
end

-- The share of each customer roll the builds move one rarity up (the Spa Sign), capped.
function CatalogueRules.rarer(
	stations: { [string]: boolean },
	shown: (id: string) -> boolean,
	big: boolean?
): number
	local rarer = 0
	for _, id in CatalogueRules.counted(stations, shown) do
		rarer += (CatalogueRules.perk(id, big) :: Perk).rarer or 0
	end
	return math.min(rarer, if big then CatalogueRules.BIG_RARER_CAP else CatalogueRules.RARER_CAP)
end

-- The share faster the hand rinse goes with the builds (the Rinser), capped.
function CatalogueRules.speed(
	stations: { [string]: boolean },
	shown: (id: string) -> boolean,
	big: boolean?
): number
	local speed = 0
	for _, id in CatalogueRules.counted(stations, shown) do
		speed += (CatalogueRules.perk(id, big) :: Perk).speed or 0
	end
	return math.min(speed, CatalogueRules.SPEED_CAP)
end

export type Placement = { key: string, model: string, spot: string, tub: boolean? }

-- Every model to stand in the plot now: one per spot of each counted id, keyed "<id>_<spot>" so a tier swap is a
-- new key (the old tier goes, the new one comes). A spot that needs a station (a tub) counts only once it is built,
-- and only while that station stands there: `stands` (nil for always) is false for a tub the plot does not draw
-- (spaTidy's extra tubs, SpaLayout.tidyHides), so no Hand Jug hangs in the air over an empty spot (issue 1933).
-- `hidden` (nil for none) is true for a build that still counts but has no model in the world (a parked build with
-- buildPark on, BuildLineRules.hidden). `wall` (counterWall: the plots have the wall counter) takes WALL_PLACES first.
function CatalogueRules.placements(
	stations: { [string]: boolean },
	shown: (id: string) -> boolean,
	stands: ((station: string) -> boolean)?,
	hidden: ((id: string) -> boolean)?,
	wall: boolean?
): { Placement }
	local out: { Placement } = {}
	for _, id in CatalogueRules.counted(stations, shown) do
		local place = (if wall then CatalogueRules.WALL_PLACES[id] else nil)
			or CatalogueRules.PLACES[id]
		if place and not (hidden and hidden(id)) then
			local needs = place.needs
			for _, spot in place.spots do
				local station: string? = if needs then needs[spot] else nil
				if
					station == nil
					or (stations[station] == true and (stands == nil or stands(station)))
				then
					table.insert(
						out,
						{ key = `{id}_{spot}`, model = place.model, spot = spot, tub = place.tub }
					)
				end
			end
		end
	end
	return out
end

-- (issue 2506) The name of the placed model of build `id` among `names` (the children of a plot's FOLDER), or nil
-- when none stands yet. Placements are keyed "<id>_<spot>", so a catalogue build is never under its own id; the
-- first spot in sorted order is picked so every device picks the same one.
function CatalogueRules.pieceOf(id: string, names: { string }): string?
	local prefix = `{id}_`
	local best: string? = nil
	for _, name in names do
		if string.sub(name, 1, #prefix) == prefix and (best == nil or name < best) then
			best = name
		end
	end
	return best
end

return table.freeze(CatalogueRules)
