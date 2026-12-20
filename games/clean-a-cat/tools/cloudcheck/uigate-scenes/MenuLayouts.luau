--!nocheck
-- MenuLayouts (issue 3557, switches menuFrame and shopCards): Derek's reference menu layouts. Settings with the title
-- in the middle of its band, a picture each side clear of the X; the Shop's Crates tab as one crate row with a buy
-- button per pack side by side. Fails when the side pictures are missing, reach the X, or the crate row is not there.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

return {
	scenes = {
		{
			"MenuFrameSettings",
			function()
				h.hud(true)
				h.flag("menuFrame", true)
				h.UI.open("Settings")
				-- the open window: a Window band whose layer shows
				local band
				for _, item in gui():GetDescendants() do
					local layer = item.Parent
						and item.Parent.Parent
						and item.Parent.Parent.Parent
						and item.Parent.Parent.Parent.Parent
					if
						item.Name == "Band"
						and item:FindFirstChild("CrestIconL")
						and layer
						and layer.Visible
					then
						band = item
					end
				end
				assert(band, "MenuLayouts: no open window with the menuFrame band")
				local close = band.Parent.Parent:FindFirstChild("Close")
				local title = band:FindFirstChild("Title")
				local left, right =
					band:FindFirstChild("CrestIconL"), band:FindFirstChild("CrestIconR")
				assert(left and right, "MenuLayouts: the band has no side pictures")
				if title.Visible and left.Visible then
					local middle = band.AbsolutePosition.X + band.AbsoluteSize.X / 2
					local words = title.AbsolutePosition.X + title.AbsoluteSize.X / 2
					assert(
						math.abs(middle - words) <= 3,
						`MenuLayouts: title {words} not in the band's middle {middle}`
					)
					local reach = right.AbsolutePosition.X + right.AbsoluteSize.X
					assert(
						reach <= close.AbsolutePosition.X,
						`MenuLayouts: right picture {reach} reaches the X {close.AbsolutePosition.X}`
					)
				end
			end,
		},
		{
			"ShopCardsCrates",
			function()
				h.storeTabsState(false)
				h.flag("shopLook", true)
				h.flag("shopCards", true)
				h.UI.open("Shop")
				-- (shopTrim, issue 3580) dev's switch state pins shopTrim on: the Shop has no Crates tab there, so there
				-- is no crate row to check
				if
					game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_shopTrim") == true
				then
					return
				end
				h.UI.showShopTab("Crates")
				local row = gui():FindFirstChild("CrateRow", true)
				assert(row, "MenuLayouts: the Crates tab has no crate row")
				local buys = row:FindFirstChild("Buys", true)
				assert(
					buys and buys:FindFirstChild("Buy1") and buys:FindFirstChild("Buy2"),
					"MenuLayouts: the crate row needs a buy button per pack"
				)
			end,
		},
	},
}
