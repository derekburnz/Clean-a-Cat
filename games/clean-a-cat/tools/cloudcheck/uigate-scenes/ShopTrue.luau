--!nocheck
-- ShopTrue (issue 4366, switch shopTrue): the Shop's Passes tab with the Golden Sponge card's tag saying the same number
-- as its line (fails while the tag says "+20%" with spongeBig on), and Every Pass's info card with its dim past
-- every edge of the screen (fails while a lighter band shows along the top of a phone) and room between the pictures'
-- two-line words and the sentence under them.
local h = ...

local shown = false

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function passes()
	shown = true
	h.storeTabsState(false)
	h.flag("shopLook", true)
	h.flag("shopRevamp", true)
	h.flag("shopInfo", true)
	h.flag("passInfo", true)
	h.flag("allPasses", true)
	h.flag("spongeBig", true)
	h.flag("shopTrue", true)
	h.flag("keepFull", true) -- (issue 4677) the Shop was open before with other cards (ShopTrack)
	h.UI.setStore(
		{},
		nil,
		true,
		299,
		25,
		{ price = 399, each = 945, save = "Save 546 (58%)", owned = false }
	)
	h.UI.open("Shop")
	h.UI.showShopTab("Passes")
end

return {
	scenes = {
		{
			"ShopTrueTag",
			function()
				passes()
				h.UIShim.advance(0.1)
				local seen = 0
				for _, chip in gui():GetDescendants() do
					if chip:IsA("TextLabel") and chip.Text == "+20% coins" then
						error("ShopTrue: the Golden Sponge's tag still says +20% coins")
					elseif chip:IsA("TextLabel") and chip.Text == "+200% coins" then
						seen += 1
					end
				end
				if seen == 0 then
					error("ShopTrue: no tag says +200% coins")
				end
			end,
		},
		{
			"ShopTrueInfo",
			function()
				passes()
				h.UI.showShopInfo("AllPasses")
				h.UIShim.advance(0.1)
				local info = gui():FindFirstChild("InfoCard", true)
				local dim = info and info:FindFirstChild("Backdrop")
				local windowDim = info and info.Parent.Parent:FindFirstChild("Backdrop")
				if dim == nil or windowDim == nil then
					error("ShopTrue: no info card or no dim")
				end
				-- one and a half times the window's layer: past every edge of the screen. The window's own dim was that
				-- big until giftsNoFlash made it larger (issue 4890)
				local layer = windowDim.Parent
				local a, aEnd = dim.AbsolutePosition, dim.AbsolutePosition + dim.AbsoluteSize
				local middle = layer.AbsolutePosition + layer.AbsoluteSize / 2
				local b, bEnd =
					middle - layer.AbsoluteSize * 0.75, middle + layer.AbsoluteSize * 0.75
				if a.X > b.X or a.Y > b.Y or aEnd.X < bEnd.X or aEnd.Y < bEnd.Y then
					error(
						"ShopTrue: the info card's dim leaves a lighter band at the screen's edge"
					)
				end
				local card = info:FindFirstChild("Card")
				local first = nil -- the top of the first sentence
				for _, line in card:GetChildren() do
					if
						line.Name == "Line" and (first == nil or line.AbsolutePosition.Y < first)
					then
						first = line.AbsolutePosition.Y
					end
				end
				for _, label in card:GetDescendants() do
					if label.Name == "Label" and label:IsA("TextLabel") then
						local foot = label.AbsolutePosition.Y + label.TextBounds.Y * 1.15
						if first and foot + 2 > first then
							error(`ShopTrue: "{label.Text}" touches the sentence under it`)
						end
					end
				end
			end,
		},
	},
	close = function()
		if shown then
			shown = false
			h.UI.showShopInfo("")
			h.flag("shopTrue", false)
			h.flag("spongeBig", false)
			h.flag("passInfo", false)
			h.flag("allPasses", false)
			h.storeTabsState(false)
		end
	end,
}
