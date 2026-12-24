--!nocheck
-- TapOutBack (issue 4140, switch tapOutBack): a tap on the dim outside a window opened from the Shop goes back to the
-- Shop, as its X does. Scenes: the Shop on its Crates tab after a crate's odds opened from it closed by a tap on
-- their dim (fails if the Shop did not come back); the Shop after a tap outside a pass's info card (fails if the
-- card stayed or the Shop closed); then nothing open after a tap outside the Shop itself.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

-- a tap on the dim of the open window layer `name` (the Window's own DimTap, not one inside its card)
local function tapDim(name: string)
	for _, layer in gui():GetDescendants() do
		if layer.Name == name and layer:IsA("GuiObject") and layer.Visible then
			local backdrop = layer:FindFirstChild("Backdrop")
			local dimTap = backdrop and backdrop:FindFirstChild("DimTap")
			if dimTap then
				h.UIShim.fire(h.UIShim.eventOf(dimTap, "Activated"))
				h.UIShim.advance(0.1)
				return
			end
		end
	end
	error("TapOutBack: no dim to tap on " .. name)
end

-- whether one of these scenes ran: close puts the Shop back only then (it runs after every scene of the gate, and
-- storeTabsState left the Shop's cards and switches on for every scene after, which grew the Shop up into the coin pill)
local shown = false

local function shop(tab: string)
	shown = true
	h.storeTabsState(false)
	h.flag("windowBack", true)
	h.flag("tapOutClose", true)
	h.flag("tapOutBack", true)
	h.UI.open("Shop")
	h.UI.showShopTab(tab)
end

return {
	scenes = {
		{
			"TapOutBackShopCrate",
			function()
				h.flag("crateWindow", true)
				shop("Crates")
				local CrateViewRules = h.UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
				h.UI.showCrate("normal", 0, CrateViewRules.rows("normal", { Clover = true }))
				tapDim("Crate")
				if not h.UI.isOpen("Shop") then
					error(
						"TapOutBack: the Shop did not come back after a tap outside a crate's odds"
					)
				end
			end,
		},
		{
			"TapOutBackShopInfo",
			function()
				h.flag("shopLook", true)
				h.flag("shopRevamp", true)
				h.flag("shopInfo", true)
				h.flag("passInfo", true)
				h.flag("allPasses", true)
				h.UI.setStore(
					{},
					nil,
					true,
					299,
					25,
					{ price = 399, each = 945, save = "Save 546 (58%)", owned = false }
				)
				shop("Passes")
				h.UI.showShopInfo("GoldenSponge")
				local card = gui():FindFirstChild("InfoCard", true)
				local dimTap = card and card:FindFirstChild("DimTap", true)
				if dimTap == nil then
					error("TapOutBack: the info card has no dim to tap")
				end
				h.UIShim.fire(h.UIShim.eventOf(dimTap, "Activated"))
				h.UIShim.advance(0.1)
				if gui():FindFirstChild("InfoCard", true) then
					error("TapOutBack: the info card stayed after a tap outside it")
				end
				if not h.UI.isOpen("Shop") then
					error("TapOutBack: the Shop closed with its info card")
				end
			end,
		},
		{
			"TapOutBackShopCloses",
			function()
				shop("Passes")
				tapDim("Shop")
				if h.UI.anyWindowOpen() then
					error("TapOutBack: a tap outside the Shop itself did not close it")
				end
			end,
		},
	},
	close = function()
		if shown then
			shown = false
			h.UI.showShopInfo("")
			h.flag("allPasses", false)
			h.storeTabsState(false)
		end
	end,
}
