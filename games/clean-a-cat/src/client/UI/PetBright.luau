--!strict
-- PetBright: the Pets window in the Daily page's bright look, behind the switch petBright (issue 5170, Derek
-- 2026-12-29: "I really like the theme of this daily rewards page with the coloring on the outside having good
-- contrast into the middle, make the pets menu like that also instead of all just light coloring").
--
--   PetBright.on()                               whether the switch is on
--   PetBright.tile(tile, rarity, canFuse)        a pet's card in its rarity's colour: light rays behind the pet, its
--                                                name in white with a dark outline, its bonuses on one white plate
--   PetBright.aim(tile)                          the rays start at the pet again, once its picture moved or grew
--   PetBright.slot(card, locked, picked)         the bar of who has a pet: teal, its words as on a card,
--                                                a gold rim on the picked one
--   PetBright.box(edge)                          the rim of the picked pet box on a bar
--   PetBright.empty(card, edge)                  a free place in the list: a soft pink, darker than the window
--   PetBright.words(label, on, ink)              white words with a dark outline, or `ink` words again when off
--   PetBright.crates(card, line, on)             the row of crates to open: orange, or white again when off
--
-- Only colours: PetsWindow draws and places every piece as before, then hands it here. Nothing moves.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Kit = require(script.Parent:WaitForChild("Kit"))

local PetBright = {}

PetBright.FLAG = "petBright"

type Look = { top: Color3, bottom: Color3, rim: Color3 }
local function look(top: string, bottom: string, rim: string): Look
	return {
		top = Color3.fromHex(top),
		bottom = Color3.fromHex(bottom),
		rim = Color3.fromHex(rim),
	}
end

-- A rarity keeps its own hue (Kit.RARITY), deeper to the foot. Epic is Kit's own purple and a tint of it, the two the
-- warm theme leaves alone.
local LOOKS: { [string]: Look } = {
	Common = look("BCC6DC", "7F8BAA", "566180"),
	Uncommon = look("8FEBAF", "35B56A", "1C7A44"),
	Rare = look("6FC8FF", "2E8BF0", "1A5FB4"),
	Epic = look("DFBDFF", "C07CFF", "662E37"),
	Legendary = look("FFE066", "FFB52E", "C97F0A"),
}
local BAR = look("6FE3EA", "1BA9BC", "0E7C8C")
local BAR_LOCKED = look("DCE6E8", "BFCDD0", "8FA3A8")
local CRATES = look("FFB36B", "F9742B", "B84A10")
local PICKED = Color3.fromHex("FFD23F")
local FUSE_RIM = Color3.fromHex("FFD23F")
local PILL = ColorSequence.new(Color3.fromHex("FFFDF6"), Color3.fromHex("FFF0C9")) -- Fuse on a gold card
local EMPTY_FILL, EMPTY_EDGE = Color3.fromHex("F7CFDC"), Color3.fromHex("DE94AE")

local CLIP = 5 -- the rays stop this far inside the edge, where the round corners cannot show them
local BARS = 6 -- each crosses the whole card, so twice as many rays
local REACH = 1200 -- longer than any card is from corner to corner, twice
local RAY = 26
local INK_LINE = 3

function PetBright.on(): boolean
	return LiveFlags.isOn(PetBright.FLAG)
end

local function shade(piece: GuiObject, colours: Look)
	piece.BackgroundTransparency = 0
	piece.BackgroundColor3 = Kit.WHITE
	local tint = (piece:FindFirstChild("Bright") or Instance.new("UIGradient")) :: UIGradient
	tint.Name = "Bright"
	tint.Rotation = 90
	tint.Color = ColorSequence.new(colours.top, colours.bottom)
	tint.Parent = piece
end

function PetBright.words(label: TextLabel, on: boolean, ink: Color3)
	local line = label:FindFirstChild("BrightLine") :: UIStroke?
	if on then
		label.TextColor3 = Kit.WHITE
		if line == nil then
			Kit.stroke(label, INK_LINE).Name = "BrightLine"
		end
	elseif line then
		line:Destroy()
		label.TextColor3 = ink
	end
end

local function rays(tile: Frame)
	local clip = Instance.new("Frame")
	clip.Name = "Rays"
	clip.BackgroundTransparency = 1
	clip.Position = UDim2.fromOffset(CLIP, CLIP)
	clip.Size = UDim2.new(1, -2 * CLIP, 1, -2 * CLIP)
	clip.ClipsDescendants = true
	clip.ZIndex = 0
	for index = 1, BARS do
		local bar = Instance.new("Frame")
		bar.Name = "Ray"
		bar.BorderSizePixel = 0
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size = UDim2.fromOffset(REACH, RAY)
		bar.Rotation = (index - 1) * 180 / BARS + 10
		bar.BackgroundTransparency = 0.78
		bar.BackgroundColor3 = Kit.WHITE
		bar.Parent = clip
	end
	clip.Parent = tile
end

function PetBright.aim(tile: GuiObject)
	local clip, body = tile:FindFirstChild("Rays"), tile:FindFirstChild("Stack")
	local pic = if body then body:FindFirstChild("Pic") :: GuiObject? else nil
	local pad = if body then body:FindFirstChildOfClass("UIPadding") :: UIPadding? else nil
	if clip == nil or pic == nil or pad == nil then
		return
	end
	local y = pad.PaddingTop.Offset + pic.Size.Y.Offset / 2 - CLIP
	for _, bar in clip:GetChildren() do
		(bar :: GuiObject).Position = UDim2.new(0.5, 0, 0, y)
	end
end

-- The bonus lines stand together on one white plate, which takes the place in the list they had.
local function plate(body: Instance)
	local lines: { GuiObject } = {}
	for _, piece in body:GetChildren() do
		if piece:IsA("TextLabel") and piece.Name ~= "Name" then
			table.insert(lines, (piece :: any) :: GuiObject)
		end
	end
	if #lines == 0 then
		return
	end
	local stack = body:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	local gap = stack.Padding.Offset
	local under = Instance.new("Frame")
	under.Name = "Plate"
	under.LayoutOrder = 4
	under.BackgroundColor3 = Kit.WHITE
	under.BorderSizePixel = 0
	Kit.corner(under, UDim.new(0, 10))
	Kit.stroke(under, 2).Color = Kit.WHITE -- a little air round the lines, in the list's own gaps
	local column = Instance.new("UIListLayout")
	column.SortOrder = Enum.SortOrder.LayoutOrder
	column.HorizontalAlignment = Enum.HorizontalAlignment.Center
	column.Padding = UDim.new(0, gap)
	column.Parent = under
	local tall = gap * (#lines - 1)
	for _, line in lines do
		tall += line.Size.Y.Offset
		if line.Size.X.Scale == 1 then
			line.Size = UDim2.new(1, 0, 0, line.Size.Y.Offset) -- the plate has the 8 px off already
		end
		line.Parent = under
	end
	under.Size = UDim2.new(1, -8, 0, tall)
	under.Parent = body
end

function PetBright.tile(tile: Frame, rarity: string, canFuse: boolean)
	local colours = LOOKS[rarity] or LOOKS.Common
	shade(tile, colours)
	local gold = rarity == "Legendary"
	local edge = tile:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if edge then
		edge.Color = if canFuse and not gold then FUSE_RIM else colours.rim
	end
	rays(tile)
	PetBright.aim(tile)
	local body = tile:FindFirstChild("Stack")
	if body == nil then
		return
	end
	local name = body:FindFirstChild("Name")
	if name and name:IsA("TextLabel") then
		PetBright.words(name :: TextLabel, true, Kit.INK)
	end
	plate(body)
	local fuse = tile:FindFirstChild("Fuse", true)
	local paint = if fuse then fuse:FindFirstChildOfClass("UIGradient") :: UIGradient? else nil
	if gold and paint then
		paint.Color = PILL -- a gold button would sink into the gold card
	end
end

function PetBright.slot(card: Frame, locked: boolean, picked: boolean)
	shade(card, if locked then BAR_LOCKED else BAR)
	local edge = card:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if edge then
		edge.Color = if locked then BAR_LOCKED.rim elseif picked then PICKED else BAR.rim
	end
	local text = card:FindFirstChild("Text")
	if locked or text == nil then
		return -- a locked bar is pale: its words stay dark
	end
	local who = text:FindFirstChild("Who")
	if who then
		PetBright.words(who :: TextLabel, true, Kit.INK)
		local name = who :: TextLabel
		name.ZIndex += 1 -- its outline lies over the plate's edge
	end
	local says = text:FindFirstChild("Says") :: TextLabel?
	if says then
		-- what the pet gives stays dark, on white as on the pets' own cards (an outline on each number would be ten
		-- pieces a word)
		says.BackgroundTransparency = 0
		says.BackgroundColor3 = Kit.WHITE
		Kit.corner(says, UDim.new(0, 8))
		local air = Kit.stroke(says, 3)
		air.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		air.Color = Kit.WHITE
	end
end

function PetBright.box(edge: UIStroke)
	edge.Color = PICKED
end

function PetBright.empty(card: Frame, edge: UIStroke)
	card.BackgroundColor3 = EMPTY_FILL
	card.BackgroundTransparency = 0
	edge.Color = EMPTY_EDGE
end

function PetBright.crates(card: Frame, line: TextLabel, on: boolean)
	PetBright.words(line, on, Kit.INK)
	local tint = card:FindFirstChild("Bright")
	if on and tint == nil then
		shade(card, CRATES)
	elseif not on and tint then
		tint:Destroy()
	end
end

return table.freeze(PetBright)
