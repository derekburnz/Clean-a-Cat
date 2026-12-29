--!nocheck
-- looksBright (issue 5206; Derek 2026-12-29: "make most of the menus have the proper colring contrast"): the Looks
-- window in strong colours. Fails when a look has no strong face, when the worn one has the colour of an owned one, or
-- when the collection bar stands on a pale card. LooksBrightAll lists the locked ones too.
local h = ...

local WEAR = {
	owned = { outfit = { "BowTie", "SantaHat", "ReindeerAntlers" }, face = { "RoundSpecs" } },
	wear = { outfit = "SantaHat", face = "RoundSpecs" },
}

local function foot(gui): string
	local face = gui:FindFirstChild("BrightFace")
	if face == nil then
		error(`looksBright: {gui.Name} is pale`)
	end
	local keys = face.Color.Keypoints
	local c = keys[#keys].Value
	return string.format("%.2f,%.2f,%.2f", c.R, c.G, c.B)
end

local function looks(ownedOnly: boolean)
	h.hud(true)
	for _, key in
		{
			"cosmeticsMenu",
			"passWear",
			"collectionBonus",
			"looksClear",
			"looksEasy",
			"petAccessories",
			"windowFit",
			"looksSwap",
			"spaDecorTab",
			"looksBare",
			"looksBright",
		}
	do
		h.flag(key, true)
	end
	h.flag("looksOwned", ownedOnly)
	h.UI.setCoins(4987)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
	local tiles = {}
	for _, tab in Rules.tabsNow(true) do
		tiles[tab.kind] = Rules.tabTiles(tab, WEAR, true, nil)
	end
	h.UI.setCosmetics({ top = Rules.top(true, 5, WEAR), tiles = tiles })
	h.UI.open("Cosmetics")
	local window = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CosmeticsWindow")
	window.showFilter("all")
	window.showTab("outfit")
	h.UIShim.advance(0.8)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local layer = gui.HUD.Root.Cosmetics
	foot(layer:FindFirstChild("Collection", true))
	local feet = {}
	for _, item in layer:GetDescendants() do
		if item:IsA("TextButton") and string.sub(item.Name, 1, 5) == "Item_" then
			feet[item.Name] = foot(item)
		end
	end
	if feet.Item_SantaHat == nil or feet.Item_BowTie == nil then
		error("looksBright: the worn or the owned look is missing")
	end
	if feet.Item_SantaHat == feet.Item_BowTie then
		error("looksBright: the worn look has the colour of an owned one")
	end
end

return {
	scenes = {
		{
			"LooksBright",
			function()
				looks(true)
			end,
		},
		{
			"LooksBrightAll",
			function()
				looks(false)
			end,
		},
	},
}
