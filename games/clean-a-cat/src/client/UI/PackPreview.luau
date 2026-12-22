--!strict
-- PackPreview (issue 3899, switch packPreview): the pictures under a row of looks packs in the Shop's Packs tab, so
-- the page shows what each pack looks like in the game and not a blank band. Two pictures stand under each card, as
-- wide as the card, each with a few words on it where it is tall enough. Pictures only, nothing to press: the card above has the price and the
-- "i". What is drawn and how tall: shared/PackPreviewRules. Drawn by UI/ShopLook (cardGrid).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PackPreviewRules = require(Shared:WaitForChild("PackPreviewRules"))

local PackPreview = {}

local GAP = 8 -- design px between a pack's two pictures
local INSET = 4 -- the pictures stand this far inside the card's edges, clear of the next pack's
local EDGE = Color3.fromHex("F2B630") -- the cards' gold
local CHIP = Color3.fromHex("FFF1C4")
local BACK = Color3.fromHex("FFE9B0") -- behind a picture while it loads

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function picture(
	one: PackPreviewRules.Pic,
	parent: Instance,
	width: number,
	size: number,
	says: boolean
)
	local tile = frame(one.icon, parent)
	tile.Size = UDim2.new(0, width, 1, 0)
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = BACK
	Kit.corner(tile, UDim.new(0, 14))
	local edge = Kit.stroke(tile, 3)
	edge.Color = EDGE
	local drawn: Instance = Icons.draw(one.icon, tile)
	if drawn:IsA("ImageLabel") then
		(drawn :: ImageLabel).ScaleType = Enum.ScaleType.Crop -- fills the tile at any shape
		Kit.corner(drawn :: ImageLabel, UDim.new(0, 14))
	end
	if not says then
		return
	end
	local chip = frame("Chip", tile)
	chip.AnchorPoint = Vector2.new(0.5, 1)
	chip.Position = UDim2.new(0.5, 0, 1, -6)
	chip.Size = UDim2.new(1, -12, 0, size + 8)
	chip.BackgroundTransparency = 0
	chip.BackgroundColor3 = CHIP
	chip.ZIndex = 3
	Kit.corner(chip, UDim.new(0, 8))
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = size
	label.Size = UDim2.new(1, -8, 1, 0)
	label.Position = UDim2.fromOffset(4, 0)
	label.ZIndex = 4
	label.Text = one.label
	Kit.minText(label)
	label.Parent = chip
	Kit.shrinkToFit(label, size)
end

export type Look = {
	cardW: number, -- a card's width in this row, design px
	gap: number, -- between two cards
	used: number, -- the page's height taken by all but these pictures, design px
	pageW: number, -- the page's own width and height as drawn, design px
	pageH: number,
	rows: number, -- rows of packs on the page
	textSize: number,
	order: number,
}

-- Draws the pictures of the packs `keys` (one row's, left to right) into `page`, under that row. With one row they
-- fill the page, and follow it when it changes height (a page kept at a taller tab's height). Nothing when the page
-- has too little room for them.
function PackPreview.draw(page: GuiObject, keys: { string }, look: Look): Frame?
	local tileW = (look.cardW - 2 * INSET - GAP) // 2
	local high = PackPreviewRules.height(look.pageH, look.used, tileW, look.rows)
	if high == 0 then
		return nil
	end
	local row = frame(`Preview{look.order}`, page)
	row.LayoutOrder = look.order
	row.Size = UDim2.new(1, 0, 0, high)
	for index, key in keys do
		local cell = frame(key, row)
		cell.Position = UDim2.fromOffset((index - 1) * (look.cardW + look.gap) + INSET, 0)
		cell.Size = UDim2.new(0, look.cardW - 2 * INSET, 1, 0)
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, GAP)
		layout.Parent = cell
		for _, one in PackPreviewRules.picsOf(key) do
			picture(one, cell, tileW, look.textSize, high >= PackPreviewRules.WORDS)
		end
	end
	if look.rows == 1 then
		page:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			local per = page.AbsoluteSize.X / look.pageW
			if per <= 0 then
				return
			end
			local now =
				PackPreviewRules.height(page.AbsoluteSize.Y / per, look.used, tileW, look.rows)
			-- a px or two is the window's scale rounding, never a redraw
			if now > 0 and math.abs(now - row.Size.Y.Offset) > 2 then
				row.Size = UDim2.new(1, 0, 0, now)
			end
		end)
	end
	return row
end

return PackPreview
