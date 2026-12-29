--!strict
-- BrightRow: the strong colours of a menu's list rows (issue 5179; Derek, 2026-12-29: "make most of the menus have the
-- proper colring contrast like helpers menu is also bad with it all being light coloring"). The Daily page's card
-- colours (UI/BrightCard) for a row that is already drawn: a menu keeps its places and sizes and only changes colour.
--
--   BrightRow.paint(row, face)       gives a row its face and rim; again with another face when its state changes
--   BrightRow.plate(name, parent)    a white plate for the small words, which stay dark (or green) on it
--   BrightRow.of(colour)             the face of any colour: lighter at the top, a darker rim (a rarity's)
--   BrightRow.track(name, parent)    a progress bar: a dark track with a bright "Fill" for UI/RoundFill
--   BrightRow.words(parent)          the words that stand straight on a strong face: white with a dark outline
--   BrightRow.plateUnder(gui)        white under a piece with dark words of its own (the coin pass offer), nil is fine
--   BrightRow.plain(row)             takes the strong look off again: a menu that keeps its rows, its switch now off
--   BrightRow.PLATE_SIDE             the plate's room at each end, in design px
local Kit = require(script.Parent:WaitForChild("Kit"))
local TextInkPlugs = require(script.Parent:WaitForChild("TextInkPlugs"))

local BrightRow = {}

export type Face = { top: Color3, bottom: Color3, rim: Color3 }

local function face(top: string, bottom: string, rim: string): Face
	return { top = Color3.fromHex(top), bottom = Color3.fromHex(bottom), rim = Color3.fromHex(rim) }
end

-- No green, so a green button never sits on its own colour, and no purple (issue 2543).
BrightRow.TEAL = face("6FE3EA", "1BA9BC", "0E7C8C") -- a helper, as in the Pets menu (issue 5170)
BrightRow.ORANGE = face("FFB36B", "F9742B", "B84A10") -- something to get now
BrightRow.YELLOW = face("FFE066", "FFB52E", "C97F0A") -- the one that is picked
BrightRow.BLUE = face("6FC8FF", "2E8BF0", "1A5FB4") -- one to pick
BrightRow.GREY = face("DCE6E8", "BFCDD0", "7F9296") -- not yet

-- A bar's empty part and its fill, as the quest cards': 8 to 1 apart.
BrightRow.TRACK = Color3.fromHex("33141D")
BrightRow.FILL = Color3.fromHex("5FDD8C")

BrightRow.PLATE_SIDE = 8

local INK = "BrightInk" -- the outline's name on a word `words` made white
local UNDER = 4 -- design px of white around a piece on its own plate
local RIM, OLD_RIM = "Rim", "OldRim" -- on the gradient: the rim it gave the row, and the row's own before it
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
		local stroke = edge :: UIStroke
		local last = tint:GetAttribute(RIM)
		if typeof(last) ~= "Color3" or stroke.Color:ToHex() ~= last:ToHex() then
			tint:SetAttribute(OLD_RIM, stroke.Color)
		end
		tint:SetAttribute(RIM, look.rim)
		stroke.Color = look.rim
	end
end

-- The colour itself is the foot, so UI/WarmTheme, which keeps the rarity colours, keeps a rarity's face too.
function BrightRow.of(colour: Color3): Face
	return {
		top = colour:Lerp(Kit.WHITE, 0.35),
		bottom = colour,
		rim = colour:Lerp(Color3.new(0, 0, 0), 0.4),
	}
end

-- Words on a button, a tile, a plate or a bar's track keep their own colour: anything with a fill of its own is left.
function BrightRow.words(parent: Instance)
	for _, child in parent:GetChildren() do
		if TextInkPlugs.owns(child) then
			continue -- the ink in a word's letter holes, drawn by UI/TextInk: never made white
		elseif child:IsA("TextLabel") and child.BackgroundTransparency >= 1 then
			(child :: TextLabel).TextColor3 = Kit.WHITE
			if child:FindFirstChildOfClass("UIStroke") == nil then
				Kit.stroke(child, if child.TextSize < 24 then 2 else 3).Name = INK
			end
			BrightRow.words(child) -- a line of pictures and digits stands in a label of its own
		elseif child:IsA("Frame") and child.BackgroundTransparency >= 1 then
			BrightRow.words(child)
		end
	end
end

function BrightRow.plateUnder(gui: Instance?)
	if gui == nil or not gui:IsA("GuiObject") or gui:FindFirstChild(INK) then
		return
	end
	local piece = gui :: GuiObject
	piece.BackgroundTransparency = 0
	piece.BackgroundColor3 = Kit.WHITE
	Kit.corner(piece, UDim.new(0, 8))
	local around = Kit.stroke(piece, UNDER)
	around.Name = INK
	around.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	around.Color = Kit.WHITE
end

function BrightRow.plain(row: GuiObject)
	local tint = row:FindFirstChild(TINT)
	if tint == nil then
		return
	end
	local edge = row:FindFirstChildOfClass("UIStroke")
	local rim, old = tint:GetAttribute(RIM), tint:GetAttribute(OLD_RIM)
	if edge and typeof(rim) == "Color3" and typeof(old) == "Color3" then
		local stroke = edge :: UIStroke
		if stroke.Color:ToHex() == rim:ToHex() then
			stroke.Color = old -- a menu that has set its own rim since keeps that one
		end
	end
	tint:Destroy()
	for _, item in row:GetDescendants() do
		if item.Name == INK then
			local word = item.Parent
			if word and word:IsA("TextLabel") then
				(word :: TextLabel).TextColor3 = Kit.INK
			elseif word and word:IsA("GuiObject") then
				(word :: GuiObject).BackgroundTransparency = 1 -- plateUnder's
			end
			item:Destroy()
		end
	end
end

function BrightRow.track(name: string, parent: Instance): Frame
	local track = Instance.new("Frame")
	track.Name = name
	track.BorderSizePixel = 0
	track.BackgroundColor3 = BrightRow.TRACK
	Kit.corner(track, UDim.new(0.5, 0))
	Kit.stroke(track, 2) -- a full bar still has its dark edge on a green row
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = BrightRow.FILL
	Kit.corner(fill, UDim.new(0.5, 0))
	fill.Parent = track
	track.Parent = parent
	return track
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
