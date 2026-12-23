--!strict
-- BuildTabRules: the Build window's tabs (issue 1392, Derek 2026-11-30: "make tabs for the build and upgrades
-- sections"), behind the live switch buildTabs, off by default. Build holds the builds, Decor the catalogue's decor
-- (DECOR_IDS, or a row marked group = "decor"; issue 1374), Upgrades the tools and bows. A tab shows only while it
-- has rows; a tab with a Buy the player can afford now shows a dot. Pure, so tests/specs/BuildTabRules.spec.luau covers it.
local BuildViewRules = require(script.Parent:WaitForChild("BuildViewRules"))
local TubLookRules = require(script.Parent:WaitForChild("TubLookRules"))

local BuildTabRules = {}

BuildTabRules.FLAG = "buildTabs"
BuildTabRules.BUILD = "Build"
BuildTabRules.DECOR = "Decor"
BuildTabRules.UPGRADES = "Upgrades"
-- (tubInBuild, issue 2349) Your tub: the Tub look line's rows, drawn as the tub cards (UI/HelperTubTab). One short
-- word, so four tabs and the "2 builders" pill still fit a phone's row
BuildTabRules.TUB = "Tub"
BuildTabRules.ORDER =
	{ BuildTabRules.BUILD, BuildTabRules.TUB, BuildTabRules.DECOR, BuildTabRules.UPGRADES }
local TUB_IDS: { [string]: boolean } = {}
for _, id in TubLookRules.IDS do
	TUB_IDS[id] = true
end
-- The catalogue's decor (BuildRules, CatalogueRules, issue 1374): their rows go in the Decor tab.
BuildTabRules.DECOR_IDS = table.freeze({
	PottedPlants = true,
	BubbleWallpaper = true,
	FishTank = true,
	Chandelier = true,
	RugSet = true,
}) :: { [string]: boolean }

-- (switch buildTabPics, issue 1716, Derek 2026-12-04: "add icons/images to the sections of build menu to be easy to
-- find like for build swithc to buildings for text with a symbol for that and decor and upgrades") Each tab wears a
-- small picture, and the Build tab reads "Buildings". The pictures are ones the game already has (Icons names).
BuildTabRules.PICS_FLAG = "buildTabPics"
BuildTabRules.PICTURES = table.freeze({
	[BuildTabRules.BUILD] = "ShopBuildSecondTub",
	[BuildTabRules.DECOR] = "ShopBuildPottedPlants",
	[BuildTabRules.UPGRADES] = "ShopToolProBrush",
	[BuildTabRules.TUB] = "ShopBuildTubLook1", -- the wood tub (tubInBuild)
}) :: { [string]: string }
local LABELS: { [string]: string } = { [BuildTabRules.BUILD] = "Buildings" }

-- (switch decorInBuild, issue 3940, Derek 2026-12-22: "maybe add the decor section into buildings its too plain to
-- have its own section") decor rows go in the Build tab, where the list's own order puts them (next to buy first,
-- built last), and there is no Decor tab.
BuildTabRules.MERGE_FLAG = "decorInBuild"

-- The words on tab `name`: its name, or with `pics` on "Buildings" for Build.
function BuildTabRules.label(name: string, pics: boolean): string
	return if pics then LABELS[name] or name else name
end

-- The tab a row belongs in; the Tub look rows go in Your tub when `tub` (tubInBuild with the tub view ready), decor
-- in Build when `merged` (decorInBuild).
function BuildTabRules.tabOf(row: BuildViewRules.Row, tub: boolean?, merged: boolean?): string
	if row.kind ~= "build" then
		return BuildTabRules.UPGRADES
	end
	if tub and TUB_IDS[row.id] then
		return BuildTabRules.TUB
	end
	if merged then
		return BuildTabRules.BUILD
	end
	local decor = row.group == "decor" or BuildTabRules.DECOR_IDS[row.id] == true
	return if decor then BuildTabRules.DECOR else BuildTabRules.BUILD
end

export type Tab = {
	name: string,
	rows: { BuildViewRules.Row },
	dot: boolean, -- a Buy the player can afford now
}

-- The tabs that have rows, in ORDER, each with its rows in their list order. `tub` and `merged` as for tabOf.
function BuildTabRules.tabs(
	builds: { BuildViewRules.Row },
	upgrades: { BuildViewRules.Row },
	tub: boolean?,
	merged: boolean?
): { Tab }
	local byName: { [string]: Tab } = {}
	for _, name in BuildTabRules.ORDER do
		byName[name] = { name = name, rows = {}, dot = false }
	end
	for _, list in { builds, upgrades } do
		for _, row in list do
			local tab = byName[BuildTabRules.tabOf(row, tub, merged)]
			table.insert(tab.rows, row)
			if row.state == "buy" and row.short ~= true then
				tab.dot = true
			end
		end
	end
	local shown: { Tab } = {}
	for _, name in BuildTabRules.ORDER do
		local tab = byName[name]
		if #tab.rows > 0 then
			table.insert(shown, tab)
		end
	end
	return shown
end

-- The tab to show: `wanted` while it has rows, else the first that has, else nil.
function BuildTabRules.pick(tabs: { Tab }, wanted: string?): Tab?
	for _, tab in tabs do
		if tab.name == wanted then
			return tab
		end
	end
	return tabs[1]
end

return BuildTabRules
