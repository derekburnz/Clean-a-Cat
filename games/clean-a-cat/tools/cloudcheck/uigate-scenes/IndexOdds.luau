--!nocheck
-- IndexOdds (issue 4464, switch indexOdds): the Index on Lucky Day with a Rare cat picked (its chance is the day's own),
-- and the Pets tab during Winter Bells with the Snow Crate's pets on the event's chip, one of them picked.
local h = ...

local function base()
	h.hud(true)
	h.UI.setCoins(999999)
	for _, name in { "catIndexWindow", "indexTabs", "indexOdds", "indexOneList", "indexLegend" } do
		h.flag(name, true)
	end
end

return {
	scenes = {
		{
			"IndexOddsLucky",
			function()
				base()
				local DayRules = h.UIShim.require("ReplicatedStorage.Shared.DayRules")
				local CatRules = h.UIShim.require("ReplicatedStorage.Shared.CatRules")
				h.UI.setIndex(h.indexEntries(), {}, 3, 0.2, DayRules.rush("LuckyDay", nil))
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Cats", "Rare", CatRules.roster().Rare[1])
			end,
		},
		{
			"IndexOddsSnow",
			function()
				base()
				for _, name in { "pets", "crateTypes", "crateKinds", "snowCrate", "eventGacha" } do
					h.flag(name, true)
				end
				workspace:SetAttribute("ChristmasOn", true)
				h.UI.setIndex(h.indexEntries(), {}, 2)
				h.UI.setPets({
					{ id = 1, kind = "Flurry", star = 1 },
					{ id = 2, kind = "Clover", star = 2 },
				}, {}, false)
				h.UI.open("CatIndex")
				h.UI.showIndexTab("Pets", "Event", "Flurry")
			end,
		},
	},
}
