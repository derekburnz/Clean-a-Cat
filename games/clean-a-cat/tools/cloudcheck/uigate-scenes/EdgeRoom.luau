--!nocheck
-- EdgeRoom (issue 2764, switch edgeRoom, UI QA round 2): the Index's Cosmetics tab with a look picked (its side panel's
-- words whole under a smaller picture, the "more below" mark while more waits), the Crates window with the event's
-- four cards and with three (the last card clear of the window's side), the Looks window's Pet outfits with every
-- outfit owned (more rows than show: the mark at the grid's foot) and the Upgrade window's tabs with a dot.
local h = ...

local SHELF = {
	"pets",
	"crateWindow",
	"crateMenu",
	"crateShelf",
	"crateTypes",
	"crateKinds",
	"cratePics",
	"snowCrate",
}

local BUILD = {
	"buildWindow",
	"buildTabs",
	"buildTabPics",
	"buildRead",
	"buildPrice",
	"builds",
	"toolsBoard",
	"bowTiers",
	"tubBuilds",
	"buildCatalogue",
	"tierSlots",
	"menuIcons",
	"lockDark",
	"tierBar",
}

local function crates(snow: boolean)
	h.flag("edgeRoom", true)
	for _, name in SHELF do
		h.flag(name, true)
	end
	local CrateShelfRules = h.UIShim.require("ReplicatedStorage.Shared.CrateShelfRules")
	h.UI.setCrateShelf(
		CrateShelfRules.cards({
			counts = { normal = 12, garden = 0, good = 2 },
			owned = { Clover = true, Sprout = true, Page = true },
			luck = { normal = 9, garden = 10, good = 10, snow = 3 },
			canBuy = true,
			types = true,
			kinds = true,
			snowEvent = snow,
			isOn = function()
				return true
			end,
		}),
		true
	)
end

return {
	scenes = {
		{
			"EdgeRoomIndexLooks",
			function()
				h.flag("edgeRoom", true)
				h.hud(true)
				h.UI.setCoins(999999)
				h.flag("catIndexWindow", true)
				h.flag("indexTabs", true)
				h.flag("indexOneList", true)
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.setPassWear({
					owned = { outfit = { "BowTie" }, theme = { "Mint" } },
					wear = {},
				})
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cosmetics", "Spa looks", "theme:Mint")
			end,
		},
		{
			"EdgeRoomCrates",
			function()
				crates(true)
			end,
		},
		{
			"EdgeRoomCratesThree",
			function()
				crates(false)
			end,
		},
		{
			"EdgeRoomLooks",
			function()
				h.flag("edgeRoom", true)
				h.hud(true)
				h.flag("cosmeticsMenu", true)
				h.flag("passWear", true)
				h.flag("collectionBonus", true)
				h.flag("looksClear", true)
				h.flag("windowFit", true)
				local PassWearRules = h.UIShim.require("ReplicatedStorage.Shared.PassWearRules")
				local CosmeticsViewRules =
					h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
				local wear = {
					owned = { outfit = table.clone(PassWearRules.ITEMS.outfit), theme = { "Mint" } },
					wear = { outfit = "SantaHat", theme = "Mint" },
				}
				local tiles = {}
				for _, tab in CosmeticsViewRules.TABS do
					tiles[tab.kind] = CosmeticsViewRules.tiles(tab.kind, wear, true)
				end
				h.UI.setCosmetics({ top = CosmeticsViewRules.top(true, 5, wear), tiles = tiles })
				h.UI.open("Cosmetics")
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow")
					.showTab("outfit")
			end,
		},
		{
			"EdgeRoomBuildDot",
			function()
				h.flag("edgeRoom", true)
				for _, name in BUILD do
					h.flag(name, true)
				end
				local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
				local function isOn(name: string): boolean
					return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
						== true
				end
				local built = { SecondTub = true }
				local builds = BuildViewRules.builds({}, built, 999999, isOn)
				BuildViewRules.numberPieces(builds, built, 1)
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
					.choose("Supplies")
				h.UI.setBuildOld(nil)
				h.UI.setBuild(
					builds,
					BuildViewRules.upgrades(isOn, function()
						return true
					end, "Ribbon")
				)
				h.UI.open("Build")
			end,
		},
	},
	-- only this file's own switch (Scenes.close runs every file's close after every scene)
	close = function()
		h.flag("edgeRoom", false)
	end,
}
