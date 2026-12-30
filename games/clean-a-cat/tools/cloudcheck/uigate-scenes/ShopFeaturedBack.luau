--!nocheck
-- ShopFeaturedBack (issue 4705, switch keepFull): the Shop's Featured tab after a taller tab. The window keeps the tall
-- tab's height, so on an iPad mini Featured's two rows stood over an empty band of 150 px. Fails when Featured's page ends
-- short of the rail's row, or its last row leaves more than a card gap's share under it.
local h = ...

-- whether this scene ran: close puts the Shop back only then. It runs after every scene of the gate, and storeTabsState
-- leaves the Shop's cards on, which grows the Shop up into the coin pill in scenes that have none of it
local shown = false

local function cards()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Cards" and piece.Parent.Name == "Passes" then
			return piece
		end
	end
	error("ShopFeaturedBack: the Shop has no page")
end

return {
	scenes = {
		{
			"ShopFeaturedBack",
			function()
				shown = true
				h.storeTabsState(false)
				for _, key in { "shopLook", "windowSteady", "windowBig", "roomFill", "keepFull" } do
					h.flag(key, true)
				end
				h.UI.setStore({}, nil, true, 299, 25, nil)
				h.UI.open("Shop")
				h.UI.showShopTab("Passes")
				h.UIShim.advance(1)
				h.UI.showShopTab("Featured")
				h.UIShim.advance(1)
				local page = cards()
				local foot = page.AbsolutePosition.Y + page.AbsoluteSize.Y
				local grid = page.Parent
				local gridFoot = grid.AbsolutePosition.Y + grid.AbsoluteSize.Y
				if math.abs(foot - gridFoot) > 2 then
					error(
						`ShopFeaturedBack: the page ends at {foot}, the window's room at {gridFoot}`
					)
				end
				local picks = page:FindFirstChild("Picks")
				if picks == nil then
					error("ShopFeaturedBack: no second row")
				end
				local left = foot - picks.AbsolutePosition.Y - picks.AbsoluteSize.Y
				local above = page:FindFirstChildWhichIsA("GuiObject").AbsolutePosition.Y
					- page.AbsolutePosition.Y
				if left < 0 or left > above + 12 then
					error(
						`ShopFeaturedBack: {left} px under the last row, {above} px above the first`
					)
				end
			end,
		},
	},
	close = function()
		if shown then
			shown = false
			h.storeTabsState(false)
		end
	end,
}
