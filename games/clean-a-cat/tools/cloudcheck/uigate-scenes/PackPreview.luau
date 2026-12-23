--!nocheck
-- PackPreview (issue 3899, switch packPreview): the Shop's Packs tab with pictures of each pack in the game under its
-- card. Scenes: two packs (live today: the pictures fill the page), one of them owned, and four packs (the second row
-- of packs still shows at the foot). Each fails when the pictures are missing.
local h = ...

local shown = false

local function packs(four: boolean, owned: boolean)
	shown = true
	h.storeTabsState(false)
	h.flag("shopLook", true)
	h.flag("shopRevamp", true)
	h.flag("shopInfo", true)
	h.flag("passInfo", true)
	h.flag("passGrid", true)
	h.flag("looksPacks", true)
	h.flag("packPreview", true)
	local list = {
		{ key = "StylishPack", price = 199, owned = owned },
		{ key = "RoyalPack", price = 199, owned = false },
	}
	if four then
		h.flag("accessoryPacks", true)
		h.flag("petAccessories", true)
		table.insert(list, { key = "AdventurePack", price = 199, owned = false })
		table.insert(list, { key = "DreamyPack", price = 199, owned = false })
	end
	h.UI.setStore({}, nil, true, 299, 25, nil, list)
	h.UI.open("Shop")
	h.UI.showShopTab("Packs")
	local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local found = gui:FindFirstChild("PreviewPet_RoyalPack", true)
	if found == nil then
		error("PackPreview: no picture under the Royal Pack")
	end
end

return {
	scenes = {
		{
			"PackPreviewTwo",
			function()
				packs(false, false)
			end,
		},
		{
			"PackPreviewOwned",
			function()
				packs(false, true)
			end,
		},
		{
			"PackPreviewFour",
			function()
				packs(true, false)
			end,
		},
	},
	-- the packs go again, so no later Shop scene shows a Packs tab it did not ask for
	close = function()
		if shown then
			shown = false
			h.storeTabsState(false)
		end
	end,
}
