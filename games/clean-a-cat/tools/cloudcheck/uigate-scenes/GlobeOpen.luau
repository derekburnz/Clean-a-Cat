--!nocheck
-- GlobeOpen (globeOpen, issue 3588): the Snow Globe's opening held still: the globe mid shake, one item settled
-- (a new Legendary, a duplicate Rare with its shards, a pet with the longest name kind) and the x5 and x10 summaries.
-- close takes it away; the switches go back by themselves.
local h = ...

local function item(id, rarity, new, shards)
	return { id = id, icon = "Bells" .. id, say = id, rarity = rarity, new = new, shards = shards }
end

local TEN = {
	item("Wreath", "Rare", true, 0),
	item("SantaHat", "Rare", false, 10),
	item("ElfHat", "Epic", true, 0),
	item("StringLights", "Rare", false, 10),
	item("KnitScarf", "Rare", true, 0),
	item("GingerbreadCounter", "Legendary", true, 0),
	item("SnowyRoof", "Rare", false, 10),
	item("SnowflakeCollar", "Epic", false, 25),
	item("ReindeerAntlers", "Rare", true, 0),
	item("LitTree", "Epic", false, 25),
}

local function pose(items, moment)
	h.flag("christmasEvent", true)
	h.flag("eventGacha", true)
	h.flag("globeOpen", true)
	-- cleaned as GachaController cleans the remote's results: real names and pictures
	local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
	local GlobeOpen = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GlobeOpen")
	GlobeOpen.pose(GachaViewRules.results(items), moment)
end

return {
	scenes = {
		{
			"GlobeOpenShake",
			function()
				pose(TEN, "globe")
			end,
		},
		{
			"GlobeOpenLegendary",
			function()
				pose({ item("GingerbreadCounter", "Legendary", true, 0) }, "item")
			end,
		},
		{
			"GlobeOpenDuplicate",
			function()
				pose(
					{ item("ReindeerAntlers", "Rare", false, 10), item("Wreath", "Rare", true, 0) },
					"item"
				)
			end,
		},
		{
			"GlobeOpenPet",
			function()
				pose({ item("Jingle", "Epic", true, 0) }, "item")
			end,
		},
		{
			"GlobeOpenFive",
			function()
				pose({ TEN[1], TEN[2], TEN[3], TEN[4], TEN[5] }, "summary")
			end,
		},
		{
			"GlobeOpenTen",
			function()
				pose(TEN, "summary")
			end,
		},
	},
	close = function()
		local GlobeOpen = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GlobeOpen")
		GlobeOpen.clear()
	end,
}
