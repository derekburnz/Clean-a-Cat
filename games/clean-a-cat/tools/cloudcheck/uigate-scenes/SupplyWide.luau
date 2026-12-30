--!nocheck
-- SupplyWide (issue 4283, Derek 2026-12-24: "white space on right side menu of supplies"): opened from the Build tab
-- group, which can make the card wider than Supplies asks for, the four rows run across the whole card and stand apart.
-- The scene fails (a script error, which the gate counts) when a row stops short of the card's right edge, stands off
-- centre, or when two rows' outlines touch. SupplyWideReady has the first row in use, whose outline is the thickest.
local h = ...

local SIDE_MOST = 40 -- screen px at most between a row and the card's edge
local CLEAR_LEAST = 1 -- screen px at least between two rows' outlines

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

-- screen px per design px in `piece`: every UIScale on it and above it
local function scaleOf(piece)
	local by, at = 1, piece
	while at do
		local scale = at:FindFirstChildOfClass("UIScale")
		by *= if scale then scale.Scale else 1
		at = at.Parent
	end
	return by
end

-- A phone without dev's switches: four rows of full size taps fill its height and share their outlines, as gapTidy
-- leaves phones as they were. With dev's switches the phone's rows stand apart and are checked like the rest.
local function sharesOutlines()
	local _, short =
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit").screenScale()
	return short
		and not h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").isOn("tabFrameFirst")
end

local function outline(row)
	local stroke = row:FindFirstChildOfClass("UIStroke")
	return if stroke then stroke.Thickness * scaleOf(row) else 0
end

local function check(layer)
	local card, body = find("Card", layer), find("Body", layer)
	local rows = {}
	for _, piece in body:GetChildren() do
		if piece:IsA("Frame") and piece.Visible then
			table.insert(rows, piece)
		end
	end
	if #rows ~= 4 then
		error("SupplyWide: " .. #rows .. " rows, want 4")
	end
	table.sort(rows, function(a, b)
		return a.AbsolutePosition.Y < b.AbsolutePosition.Y
	end)
	local cardL, cardR = card.AbsolutePosition.X, card.AbsolutePosition.X + card.AbsoluteSize.X
	for index, row in rows do
		local left = row.AbsolutePosition.X - cardL
		local right = cardR - (row.AbsolutePosition.X + row.AbsoluteSize.X)
		if right > SIDE_MOST or right < 0 or math.abs(left - right) > 4 then
			error(
				string.format(
					"SupplyWide: %s leaves %d px at its left, %d px at its right",
					row.Name,
					left,
					right
				)
			)
		end
		local under = rows[index + 1]
		if under and not sharesOutlines() then
			local clear = under.AbsolutePosition.Y
				- (row.AbsolutePosition.Y + row.AbsoluteSize.Y)
				- outline(row)
				- outline(under)
			if clear < CLEAR_LEAST then
				error(
					string.format(
						"SupplyWide: %s touches %s (%.1f px)",
						row.Name,
						under.Name,
						clear
					)
				)
			end
		end
	end
end

local function open(ready)
	h.hud(true)
	for _, key in
		{
			"gapTidy",
			"roomFill",
			"spaSupplies",
			"supplyCountByUse",
			"supplyRow",
			"supplyShop",
			"supplyUsing",
			"tabFill",
			"tabFrame",
			"tabRowStill",
			"tabRowWide",
			"windowBig",
			"windowCentre",
			"windowFit",
			"windowRoom",
		}
	do
		h.flag(key, true)
	end
	h.UI.setCoins(419)
	h.UI.setSupplies(
		{ BubbleShampoo = 27, SpeedySoap = 27, SilkRibbon = 0, CatnipBomb = 0 },
		ready,
		{
			{ rarity = "Rare", percent = 58 },
			{ rarity = "Epic", percent = 28.8 },
			{ rarity = "Legendary", percent = 13.2 },
		},
		419
	)
	h.UI.closeAll()
	h.UI.open("Build")
	h.UIShim.advance(0.6)
	local tab = find("Supplies", root():FindFirstChild("Build") or root())
	if tab and tab:IsA("GuiButton") then
		h.UIShim.fire(h.UIShim.eventOf(tab, "Activated"))
	else
		h.UI.closeAll()
		h.UI.open("Supplies")
	end
	h.UIShim.advance(0.8)
	local layer = root():FindFirstChild("Supplies")
	if not (layer and layer.Visible) then
		error("SupplyWide: Supplies did not open")
	end
	check(layer)
end

return {
	scenes = {
		{
			"SupplyWide",
			function()
				open({})
			end,
		},
		{
			"SupplyWideReady",
			function()
				open({ "BubbleShampoo" })
			end,
		},
	},
}
