--!nocheck
-- RoofSplit (issue 3924, switch roofSplit): the Roof tab of Upgrades > Spa decor with several roof looks owned, one
-- on. Fails (a script error, which the gate counts) when the tab does not list them all or another tab lists one.
local h = ...

local function find(name, parent)
	for _, piece in parent:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			return piece
		end
	end
	return nil
end

local scenes = {
	{
		"RoofSplit",
		function()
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
					"decorOwned",
					"patternLooks",
					"wearSlots",
					"roofSplit",
				}
			do
				h.flag(key, true)
			end
			h.UI.setCoins(4987)
			local Rules = h.UIShim.require("ReplicatedStorage.Shared.CosmeticsViewRules")
			local roofs = { "SnowyRoof", "MintRoof", "LitTreeRoof", "RoyalRoof", "DiamondsRoof" }
			local wear = {
				owned = {
					outfit = {},
					theme = { "Mint", "LitTree", "Royal", "Diamonds", table.unpack(roofs) },
				},
				wear = { theme = "Mint" },
				more = { themeRoof = "DiamondsRoof" },
			}
			local tiles = {}
			for _, tab in Rules.tabsNow(true) do
				tiles[tab.kind] = Rules.tabTiles(tab, wear, true, nil, true)
			end
			h.UI.setCosmetics({ top = Rules.top(true, 2, wear), tiles = tiles })
			h.UI.open("Build")
			h.UIShim.advance(0.6)
			local root = game:GetService("Players").LocalPlayer
				:FindFirstChildOfClass("PlayerGui").HUD.Root
			local tab = find(Rules.SPA_WINDOW, root)
			if not tab then
				-- the shipped switches give Upgrades no tab row (hudQuick is a dev switch), as in DecorOwned
				if h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("hudQuick") then
					error("RoofSplit: Upgrades has no Spa decor tab")
				end
				h.UI.closeAll()
				return
			end
			h.UIShim.fire(h.UIShim.eventOf(tab, "Activated"))
			h.UIShim.advance(0.6)
			local layer = root:FindFirstChild(Rules.SPA_WINDOW)
			local roof = find("Tab_" .. Rules.DECOR_PREFIX .. "roof", layer)
			if not roof then
				error("RoofSplit: no Roof tab")
			end
			h.UIShim.fire(h.UIShim.eventOf(roof, "Activated"))
			h.UIShim.advance(0.5)
			local count = 0
			local grid = find("Inside", layer)
			for _, tile in (grid and grid:GetChildren() or {}) do
				if tile:IsA("TextButton") then
					count += 1
				end
			end
			if count ~= #roofs then
				error("RoofSplit: the Roof tab shows " .. count .. " looks, want " .. #roofs)
			end
		end,
	},
}

return { scenes = scenes }
