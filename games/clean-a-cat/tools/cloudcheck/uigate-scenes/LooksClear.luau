--!nocheck
-- LooksClear (issue 2552, switch looksClear): the Looks window with its collection bar (5 looks toward 7, +1% next),
-- the "Pet outfits" and "Spa decor" tabs and named tiles with no luck chip, on both tabs.
local h = ...

local function looks(kind)
	h.hud(true)
	h.flag("cosmeticsMenu", true)
	h.flag("passWear", true)
	h.flag("collectionBonus", true)
	h.flag("looksClear", true)
	h.flag("windowFit", true)
	h.UI.setCoins(4987)
	local CosmeticsViewRules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local wear = {
		owned = {
			outfit = { "BowTie", "SantaHat", "ReindeerAntlers" },
			theme = { "Mint", "SnowyRoof" },
		},
		wear = { outfit = "SantaHat", theme = "Mint" },
	}
	local tiles = {}
	for _, tab in CosmeticsViewRules.TABS do
		tiles[tab.kind] = CosmeticsViewRules.tiles(tab.kind, wear, true)
	end
	h.UI.setCosmetics({ top = CosmeticsViewRules.top(true, 5, wear), tiles = tiles })
	h.UI.open("Cosmetics")
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow").showTab(kind)
end

return {
	scenes = {
		{
			"LooksClearOutfits",
			function()
				looks("outfit")
			end,
		},
		{
			"LooksClearSpa",
			function()
				looks("theme")
			end,
		},
	},
	close = function()
		h.flag("looksClear", false)
		h.flag("cosmeticsMenu", false)
		h.flag("passWear", false)
		h.flag("collectionBonus", false)
		h.flag("windowFit", false)
	end,
}
