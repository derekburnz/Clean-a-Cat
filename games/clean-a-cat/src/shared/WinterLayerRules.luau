--!strict
-- WinterLayerRules: the winter layers on the stalls and the spa fronts (issue 2434; Model-Agent's models from PR 2433,
-- issue 2365). Looks only, while the winter town stands (Workspace SpaLayout.WINTER_ON_ATTRIBUTE, switch townWinter;
-- no switch of their own).
--
-- Stalls: each prop TownMapService places (TownPropRules) whose asset has a model named <asset>Winter in
-- ReplicatedStorage.Assets gets a copy of it on the prop's pivot, in the town's StationsWinter folder (not inside the
-- prop, so nothing that reads a prop's parts or screens finds snow). A swapped prop gets its swap's layer
-- (CleanACat_Prop_LeaderboardsWide wears CleanACat_Prop_LeaderboardsWideWinter). The Event Booth and the Advent Board
-- are Christmas pieces already and have none.
-- Spa fronts: CleanACat_Area_SpaFrontWinter at each of the six plot pivots, owned or closed, in Workspace.SpaPlots'
-- SpaFrontsWinter folder. Its show pieces (..._Show_Tier<n>_..., the tier 2 awning snow) follow the plot's own show
-- pieces (SpaTierRules.showTiers and pieceShown, as SpaShowService does), and stand on no closed spa.
-- Pure, so tests/specs/WinterLayerRules.spec.luau covers it.
local SpaTierRules = require(script.Parent:WaitForChild("SpaTierRules"))

local WinterLayerRules = {}

WinterLayerRules.SUFFIX = "Winter" -- a prop's layer is its asset's name with this on the end
WinterLayerRules.STALL_FOLDER = "StationsWinter" -- Workspace.SpaPlots.Town.StationsWinter
WinterLayerRules.LAYER_ATTRIBUTE = "WinterLayer" -- on each placed layer: the asset it was cloned from
WinterLayerRules.SPA_FRONT_ASSET = "CleanACat_Area_SpaFrontWinter"
WinterLayerRules.SPA_FRONT_FOLDER = "SpaFrontsWinter" -- Workspace.SpaPlots.SpaFrontsWinter
WinterLayerRules.SPA_FRONT_PREFIX = "SpaFront" -- each spa front layer is named SpaFront<slot>
WinterLayerRules.SHOWN_ATTRIBUTE = "WinterShown" -- on each spa front layer: the show key it was drawn for

-- The layer to stand on a prop cloned from `asset`: <asset>Winter while `winter` and the game has it (`has`), else nil.
function WinterLayerRules.stallLayer(
	asset: string,
	winter: boolean,
	has: (string) -> boolean
): string?
	if not winter then
		return nil
	end
	local layer = asset .. WinterLayerRules.SUFFIX
	return if has(layer) then layer else nil
end

-- The name the layer of the placed prop `propName` stands under in STALL_FOLDER.
function WinterLayerRules.stallName(propName: string): string
	return propName .. WinterLayerRules.SUFFIX
end

-- Whether a piece of the spa front layer called `name` stands, on a plot that is `owned` by a spa of `tier` (nil: the
-- tiers are off or the save is not read yet, so every plot show piece stands and so does this). Pieces that are not
-- show pieces always stand; show pieces stand on no closed spa.
function WinterLayerRules.frontPieceShown(name: string, owned: boolean, tier: number?): boolean
	local first, last = SpaTierRules.showTiers(name)
	if first == nil or last == nil then
		return true
	end
	if not owned then
		return false
	end
	return SpaTierRules.pieceShown(first, last, tier)
end

-- A short key for what a spa front shows (owned, tier), so a layer is drawn again only when that changes.
function WinterLayerRules.frontKey(owned: boolean, tier: number?): string
	if not owned then
		return "closed"
	end
	return if tier == nil then "all" else `tier{tier}`
end

return table.freeze(WinterLayerRules)
