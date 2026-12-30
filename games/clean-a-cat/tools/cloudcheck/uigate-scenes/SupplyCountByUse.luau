--!nocheck
-- SupplyCountByUse (issue 4203, switch supplyCountByUse; Derek 2026-12-23: "put the amount of supplys beside use"):
-- the Supplies window with small, two digit and full counts. The scene fails (a script error, which the gate counts)
-- when a row's count is not right beside its Use button, level with it, or lies on Use or on the item's picture.
-- Without the switch the count stands after the item's name, a picture's width away from Use, and the scene fails.
local h = ...

local NEAR = 14 -- screen px at most between Use and its count

local function root()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui").HUD.Root
end

local function find(name, parent)
	for _, piece in parent:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			return piece
		end
	end
	return nil
end

local function span(piece)
	local from, size = piece.AbsolutePosition, piece.AbsoluteSize
	return from.X, from.X + size.X, from.Y, from.Y + size.Y
end

local function check(layer, held)
	local Supply = h.UIShim.require("ReplicatedStorage.Shared.SupplyRules")
	local seen = 0
	local column = nil
	for _, item in Supply.ITEMS do
		local row = find(item, layer)
		if row == nil then
			continue
		end
		local use, count, pic = find("Use", row), find("Count", row), find("Pic", row)
		if not (use and count and pic) then
			error(`SupplyCountByUse: {item} has no Use, count or picture`)
		end
		if count.Text ~= `x{held[item] or 0}` then
			error(`SupplyCountByUse: {item} says {count.Text}`)
		end
		local useL, useR, useT, useB = span(use)
		local countL, countR, countT, countB = span(count)
		local picL, picR = span(pic)
		local gap = if countL >= useR then countL - useR else useL - countR
		if gap < 0 or gap > NEAR then
			error(string.format("SupplyCountByUse: %s count is %d px from Use", item, gap))
		end
		local middle = (countT + countB) / 2
		if middle < useT or middle > useB or math.abs(middle - (useT + useB) / 2) > 3 then
			error(`SupplyCountByUse: {item} count is not level with Use`)
		end
		if countR > picL + 0.5 and countL < picR - 0.5 then
			error(`SupplyCountByUse: {item} count lies on its picture`)
		end
		-- the same place on every row
		column = column or countL
		if math.abs(countL - column) > 1 then
			error(`SupplyCountByUse: {item} count is not in the other rows' column`)
		end
		seen += 1
	end
	if seen < 3 then
		error("SupplyCountByUse: " .. seen .. " rows were checked")
	end
end

local function open(held, ready)
	h.hud(true)
	for _, key in
		{
			"supplyCountByUse",
			"spaSupplies",
			"supplyRow",
			"supplyShop",
			"supplyUsing",
			"warmTheme",
			"windowFit",
		}
	do
		h.flag(key, true)
	end
	h.UI.setCoins(254613)
	h.UI.setSupplies(held, ready, {
		{ rarity = "Rare", percent = 53.8 },
		{ rarity = "Epic", percent = 31 },
		{ rarity = "Legendary", percent = 15.2 },
	}, 254613)
	h.UI.closeAll()
	h.UI.open("Supplies")
	h.UIShim.advance(0.8)
	local layer = root():FindFirstChild("Supplies")
	if not (layer and layer.Visible) then
		error("SupplyCountByUse: Supplies did not open")
	end
	check(layer, held)
end

return {
	scenes = {
		{
			"SupplyCountByUse",
			function()
				open(
					{ BubbleShampoo = 7, SpeedySoap = 12, SilkRibbon = 0, CatnipBomb = 3 },
					{ "BubbleShampoo" }
				)
			end,
		},
		{
			"SupplyCountByUseFull",
			function()
				open({ BubbleShampoo = 99, SpeedySoap = 99, SilkRibbon = 99, CatnipBomb = 99 }, {})
			end,
		},
	},
}
