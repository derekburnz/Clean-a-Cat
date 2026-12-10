--!nocheck
-- IndexOneList (issue 2709, switch indexOneList): the tabbed Index as one scrolling list, no chip row. The Cats tab
-- with the long roster dev has (moreCats, newCoats, catVariants, special visitors) and both milestone goals, then the
-- same list scrolled to its Legendary header with a "?" card picked, then Pets during Winter Bells (the event's block
-- first) and Cosmetics.
local h = ...

local function base()
	h.hud(true)
	h.UI.setCoins(999999)
	h.flag("catIndexWindow", true)
	h.flag("indexTabs", true)
	h.flag("indexOneList", true)
end

local function longRoster()
	h.flag("moreCats", true)
	h.flag("newCoats", true)
	h.flag("catVariants", true)
	h.flag("specialVisitors", true)
end

return {
	scenes = {
		{
			"IndexOneListCats",
			function()
				base()
				longRoster()
				h.flag("indexMilestones", true)
				h.flag("indexNext", true)
				local entries = h.indexMilestoneEntries(30)
				h.UI.setIndex(entries, { Muffin = true }, 2)
				h.UI.setIndexMilestones(h.indexMilestoneRows(entries, {}), {})
				h.UI.open("CatIndex")
			end,
		},
		{
			"IndexOneListLegendary",
			function()
				base()
				longRoster()
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.open("CatIndex")
				local CatRules = h.UIShim.require("ReplicatedStorage.Shared.CatRules")
				h.UI.showIndexTab("Cats", "Legendary", CatRules.roster().Legendary[1])
			end,
		},
		{
			"IndexOneListPets",
			function()
				base()
				h.flag("pets", true)
				workspace:SetAttribute("ChristmasOn", true)
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.setPets({
					{ id = 1, kind = "Clover", star = 1 },
					{ id = 2, kind = "Angler", star = 2 },
				}, {}, false)
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Pets", nil, nil)
			end,
		},
		{
			"IndexOneListCosmetics",
			function()
				base()
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.setPassWear({
					owned = { outfit = { "BowTie" }, theme = { "Mint" } },
					wear = {},
				})
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cosmetics", "Spa looks", "theme:Mint")
			end,
		},
	},
	-- only this file's own switch (Scenes.close runs every file's close after every scene)
	close = function()
		h.flag("indexOneList", false)
	end,
}
