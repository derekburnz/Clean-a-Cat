--!strict
-- CatalogueRules: the Build catalogue's new builds (switch buildCatalogue, claim issue 1374; Gameplay-Engineer's draft
-- build-catalogue-2026-11-30.md with Growth-Agent's review on #1369). BuildRules holds each one as a build item (price,
-- time, slot); this module holds what each one adds once built and where its model stands in the plot:
--   perks:  tips (a share added to every customer's tip), patience (a share added to every waiting customer's heart
--           bar) and rarer (the Spa Sign, switch doorSign: the share of each customer roll moved one rarity up,
--           CatRules.shifted). Tiers of one group (the Counter) count only the best one built. Totals are capped (TIPS_CAP,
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

export type Perk = {
	tips: number?, -- share of every tip, 0.02 is +2%
	patience: number?, -- share of every heart bar's length
	rarer: number?, -- share of each rarity's chance moved one rarity up (CatRules.shifted)
	group: string?, -- tiers of one slot: only the best built counts and shows
	rank: number?, -- the tier's place in its group, 1 first
	say: string, -- the Build window's short line ("+2% tips", "Looks nice")
}

export type Place = {
	model: string, -- an Assets (or catStash) model name
	spots: { string }, -- plot spot attachments, one copy at each
}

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
	SpaSign1 = table.freeze({ rarer = 0.05, group = "Sign", rank = 1, say = "+5% rarer cats" }) :: Perk,
	SpaSign2 = table.freeze({ rarer = 0.1, group = "Sign", rank = 2, say = "+10% rarer cats" }) :: Perk,
	SpaSign3 = table.freeze({ rarer = 0.15, group = "Sign", rank = 3, say = "+15% rarer cats" }) :: Perk,
}) :: { [string]: Perk }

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

-- The tip and heart bar shares the builds give, each capped.
function CatalogueRules.perks(
	stations: { [string]: boolean },
	shown: (id: string) -> boolean
): (number, number)
	local tips, patience = 0, 0
	for _, id in CatalogueRules.counted(stations, shown) do
		local perk = CatalogueRules.PERKS[id]
		tips += perk.tips or 0
		patience += perk.patience or 0
	end
	return math.min(tips, CatalogueRules.TIPS_CAP), math.min(patience, CatalogueRules.PATIENCE_CAP)
end

-- The share of each customer roll the builds move one rarity up (the Spa Sign), capped.
function CatalogueRules.rarer(
	stations: { [string]: boolean },
	shown: (id: string) -> boolean
): number
	local rarer = 0
	for _, id in CatalogueRules.counted(stations, shown) do
		rarer += CatalogueRules.PERKS[id].rarer or 0
	end
	return math.min(rarer, CatalogueRules.RARER_CAP)
end

export type Placement = { key: string, model: string, spot: string }

-- Every model to stand in the plot now: one per spot of each counted id, keyed "<id>_<spot>" so a tier swap is a
-- new key (the old tier goes, the new one comes).
function CatalogueRules.placements(
	stations: { [string]: boolean },
	shown: (id: string) -> boolean
): { Placement }
	local out: { Placement } = {}
	for _, id in CatalogueRules.counted(stations, shown) do
		local place = CatalogueRules.PLACES[id]
		if place then
			for _, spot in place.spots do
				table.insert(out, { key = `{id}_{spot}`, model = place.model, spot = spot })
			end
		end
	end
	return out
end

return table.freeze(CatalogueRules)
