--!strict
-- BrightRow: the strong colours of a menu's list rows (issue 5179; Derek, 2026-12-29: "make most of the menus have the
-- proper colring contrast like helpers menu is also bad with it all being light coloring"). The Daily page's card
-- colours (UI/BrightCard) for a row that is already drawn: a menu keeps its places and sizes and only changes colour.
--
--   BrightRow.paint(row, face)       gives a row its face and rim; again with another face when its state changes
--   BrightRow.plate(name, parent)    a white plate for the small words, which stay dark (or green) on it
--   BrightRow.PLATE_SIDE             the plate's room at each end, in design px
local Kit = require(script.Parent:WaitForChild("Kit"))

local BrightRow = {}

export type Face = { top: Color3, bottom: Color3, rim: Color3 }

local function face(top: string, bottom: string, rim: string): Face
	return { top = Color3.fromHex(top), bottom = Color3.fromHex(bottom), rim = Color3.fromHex(rim) }
end

-- No green, so a green button never sits on its own colour, and no purple (issue 2543).
BrightRow.TEAL = face("6FE3EA", "1BA9BC", "0E7C8C") -- a helper, as in the Pets menu (issue 5170)
BrightRow.ORANGE = face("FFB36B", "F9742B", "B84A10") -- something to get now
BrightRow.GREY = face("DCE6E8", "BFCDD0", "7F9296") -- not yet

BrightRow.PLATE_SIDE = 8

local TINT = "BrightFace" -- the gradient's name, so a second paint changes it and adds none

function BrightRow.paint(row: GuiObject, look: Face)
	row.BackgroundTransparency = 0
	row.BackgroundColor3 = Kit.WHITE
	local found = row:FindFirstChild(TINT)
	local tint = if found then found :: UIGradient else Instance.new("UIGradient")
	tint.Name = TINT
	tint.Rotation = 90
	tint.Color = ColorSequence.new(look.top, look.bottom)
	tint.Parent = row
	local edge = row:FindFirstChildOfClass("UIStroke")
	if edge then
		(edge :: UIStroke).Color = look.rim
	end
end

function BrightRow.plate(name: string, parent: Instance): Frame
	local plate = Instance.new("Frame")
	plate.Name = name
	plate.BorderSizePixel = 0
	plate.BackgroundColor3 = Kit.WHITE
	Kit.corner(plate, UDim.new(0, 10))
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, BrightRow.PLATE_SIDE)
	pad.PaddingRight = UDim.new(0, BrightRow.PLATE_SIDE)
	pad.Parent = plate
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Parent = plate
	plate.Parent = parent
	return plate
end

return BrightRow
