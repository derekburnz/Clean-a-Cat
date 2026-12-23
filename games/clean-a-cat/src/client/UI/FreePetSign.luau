--!strict
-- FreePetSign (issue 4054, switch freePetSign; Derek 2026-12-22: "make the free pet for joining group obvious ... as
-- it pulls lots of group joins"): the face of the free pet sign's board in town, drawn on the stand's Screen part
-- (5.8 x 2.8 studs at 100 px a stud) from FreePetSignRules.view:
--   left    one big tile: the pet popping out of the crate now in its rarity's colour, with a rarity pill, its name
--           and its chance; or the crate; a tick once taken
--   right   "Join the group" and "Get a free pet" (or the playtime bar), and under them what the card's button says
--           now, drawn as that button with its picture on a white badge: Join in blue with the group's picture,
--           Claim in green with the gift's; a wait or "Yours!" is a flat pale pill with the clock or the tick,
--           since only something to press looks like a button
-- The whole board is one button: a tap opens the free pet card (FreePetSignController), where the real Join and
-- Claim are. Built once; a draw changes only what changed, so the pictures never flash as the pets take turns.
-- A world board has fixed room, so its words scale to their boxes, as the booth sign's and the station names do.
--
--   FreePetSign.SIZE                    the canvas in px, stretched over the model's Screen part (2.07 wide to 1 tall)
--   FreePetSign.draw(paper, view)       draws the view on `paper`, a Frame the size of the canvas
--   FreePetSign.onTap(paper, fn)        calls `fn` on a tap anywhere on a drawn board
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FreePetSignRules = require(Shared:WaitForChild("FreePetSignRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))

local FreePetSign = {}

FreePetSign.SIZE = Vector2.new(580, 280)

local INK = Color3.fromHex("662E37") -- the warm theme's berry brown: a world board is not under the theme's eye
local PAPER = Color3.fromHex("FFF6EC")
local TILE = Color3.fromHex("BFE3FF") -- a solid sky tone, so the pet's circle and the paper both stand off it
local TILE_DONE = Color3.fromHex("C9EFD6")
local PLATE = Color3.fromHex("FFFFFF")
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local BLUE_TOP, BLUE_BOTTOM = Color3.fromHex("8FD8FF"), Color3.fromHex("4FB3F0")
local WAIT_FILL = Color3.fromHex("F4E2D2")
local DONE_FILL = Color3.fromHex("C9EFD6")
local BAR_BACK = Color3.fromHex("F4E2D2")
local BAR_FILL = Color3.fromHex("FF8FB8")
local DRAWN = "Drawn" -- attribute: what a piece shows now

local PAD = 12
local TILE_W = 252
local RIGHT_X = PAD + TILE_W + PAD
local RIGHT_W = FreePetSign.SIZE.X - RIGHT_X - PAD
local TITLE_Y, TITLE_H = 8, 52
local LINE_Y, LINE_H = 62, 46
local BUTTON_Y, BUTTON_H = 120, 148
local BUTTON_PAD, BUTTON_GAP = 16, 10 -- inside the button: at each end, and between its picture and its words
local BADGE, BADGE_FLAT = 92, 68 -- the button's picture; smaller on a flat pill, whose words are longer

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function edge(parent: Instance, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = INK
	s.Thickness = thickness
	s.Parent = parent
	return s
end

-- Words that fill their box up to `size` px: dark ink on the paper, or white with an ink outline on a colour.
local function words(name: string, parent: Instance, size: number, outlined: boolean?): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.Text = ""
	label.TextColor3 = if outlined then Kit.WHITE else INK
	label.TextScaled = true
	label.TextWrapped = true
	local cap = Instance.new("UITextSizeConstraint")
	cap.MinTextSize = 12
	cap.MaxTextSize = size
	cap.Parent = label
	if outlined then
		local ink = Instance.new("UIStroke")
		ink.Color = INK
		ink.Thickness = 3
		ink.Parent = label
	end
	label.Parent = parent
	return label
end

local function build(paper: Frame)
	paper.BackgroundColor3 = PAPER
	paper.BackgroundTransparency = 0
	paper.BorderSizePixel = 0
	paper.ClipsDescendants = true

	local tile = frame("Tile", paper)
	tile.Position = UDim2.fromOffset(PAD, PAD)
	tile.Size = UDim2.fromOffset(TILE_W, FreePetSign.SIZE.Y - 2 * PAD)
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = TILE
	Kit.corner(tile, UDim.new(0, 22))
	edge(tile, 4)
	local pic = frame("Pic", tile)
	pic.AnchorPoint = Vector2.new(0.5, 0)
	pic.Position = UDim2.new(0.5, 0, 0, 40)
	pic.Size = UDim2.fromOffset(164, 164)
	local chip = frame("Chip", tile)
	chip.AnchorPoint = Vector2.new(0.5, 0)
	chip.Position = UDim2.new(0.5, 0, 0, 8)
	chip.Size = UDim2.fromOffset(164, 40)
	chip.BackgroundTransparency = 0
	chip.ZIndex = 3
	Kit.corner(chip, UDim.new(0.5, 0))
	edge(chip, 3)
	local chipText = words("Text", chip, 26, true)
	chipText.AnchorPoint = Vector2.new(0.5, 0.5)
	chipText.Position = UDim2.fromScale(0.5, 0.5)
	chipText.Size = UDim2.new(1, -24, 1, -10)
	chipText.ZIndex = 3
	local foot = frame("Foot", tile)
	foot.AnchorPoint = Vector2.new(0.5, 1)
	foot.Position = UDim2.new(0.5, 0, 1, -8)
	foot.Size = UDim2.new(1, -16, 0, 40)
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.Padding = UDim.new(0, 8)
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Parent = foot
	local name = words("Name", foot, 30)
	name.LayoutOrder = 1
	name.Size = UDim2.fromOffset(150, 38)
	local chance = frame("Chance", foot)
	chance.LayoutOrder = 2
	chance.Size = UDim2.fromOffset(70, 36)
	chance.BackgroundTransparency = 0
	chance.BackgroundColor3 = PLATE
	Kit.corner(chance, UDim.new(0.5, 0))
	edge(chance, 3)
	local chanceText = words("Text", chance, 24)
	chanceText.AnchorPoint = Vector2.new(0.5, 0.5)
	chanceText.Position = UDim2.fromScale(0.5, 0.5)
	chanceText.Size = UDim2.new(1, -12, 1, -6)
	local tick = frame("Tick", tile)
	tick.AnchorPoint = Vector2.new(1, 0)
	tick.Position = UDim2.new(1, -6, 0, 6)
	tick.Size = UDim2.fromOffset(64, 64)
	tick.ZIndex = 4

	-- the ask in two lines of their own, each the column's width so neither needs to wrap
	local title = words("Title", paper, 42)
	title.Position = UDim2.fromOffset(RIGHT_X, TITLE_Y)
	title.Size = UDim2.fromOffset(RIGHT_W, TITLE_H)
	title.TextWrapped = false
	local line = words("Line", paper, 36)
	line.Position = UDim2.fromOffset(RIGHT_X, LINE_Y)
	line.Size = UDim2.fromOffset(RIGHT_W, LINE_H)
	line.TextWrapped = false
	local bar = frame("Bar", paper)
	bar.Position = UDim2.fromOffset(RIGHT_X + 2, LINE_Y + 2)
	bar.Size = UDim2.fromOffset(RIGHT_W - 4, LINE_H - 4)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = BAR_BACK
	Kit.corner(bar, UDim.new(0.5, 0))
	edge(bar, 3)
	local fill = frame("Fill", bar)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = BAR_FILL
	Kit.corner(fill, UDim.new(0.5, 0))
	local count = words("Count", bar, 26, true)
	count.AnchorPoint = Vector2.new(0.5, 0.5)
	count.Position = UDim2.fromScale(0.5, 0.5)
	count.Size = UDim2.new(1, -20, 1, -10)
	count.TextWrapped = false
	count.ZIndex = 2

	-- the button: a picture on a white badge and the words, side by side
	local button = frame("Button", paper)
	button.Position = UDim2.fromOffset(RIGHT_X, BUTTON_Y)
	button.Size = UDim2.fromOffset(RIGHT_W, BUTTON_H)
	button.BackgroundTransparency = 0
	button.BackgroundColor3 = Kit.WHITE
	Kit.corner(button, UDim.new(0, 30))
	edge(button, 4)
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Parent = button
	local row2 = Instance.new("UIListLayout")
	row2.FillDirection = Enum.FillDirection.Horizontal
	row2.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row2.VerticalAlignment = Enum.VerticalAlignment.Center
	row2.Padding = UDim.new(0, BUTTON_GAP)
	row2.SortOrder = Enum.SortOrder.LayoutOrder
	row2.Parent = button
	local badge = frame("Badge", button)
	badge.LayoutOrder = 1
	badge.BackgroundColor3 = PLATE
	Kit.corner(badge, UDim.new(0.5, 0))
	edge(badge, 3)
	local badgePic = frame("Pic", badge)
	badgePic.AnchorPoint = Vector2.new(0.5, 0.5)
	badgePic.Position = UDim2.fromScale(0.5, 0.5)
	-- the letters on labels of their own: a gradient on a label tints its words as well. White with an ink
	-- outline on a button, dark ink on a flat pill
	local big = words("Words", button, 64, true)
	big.LayoutOrder = 2
	big.TextWrapped = false
	local note = words("Note", button, 40)
	note.LayoutOrder = 2
	note.TextWrapped = false

	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.BackgroundTransparency = 1
	tap.AutoButtonColor = false
	tap.Text = ""
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 10
	tap.Parent = paper
end

-- Draws `what` in `holder` with `make` only when it differs from what is there.
local function once(holder: Instance, what: string, make: () -> ())
	if holder:GetAttribute(DRAWN) == what then
		return
	end
	holder:SetAttribute(DRAWN, what)
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if what ~= "" then
		make()
	end
end

function FreePetSign.draw(paper: Frame, view: FreePetSignRules.View)
	if paper:FindFirstChild("Tile") == nil then
		build(paper)
	end
	local tile = paper:FindFirstChild("Tile") :: Frame
	local pic = tile:FindFirstChild("Pic") :: Frame
	local chip = tile:FindFirstChild("Chip") :: Frame
	local foot = tile:FindFirstChild("Foot") :: Frame
	local tick = tile:FindFirstChild("Tick") :: Frame
	local shown = view.tile
	local pet, rarity = shown.pet, shown.rarity or "Common"
	tile.BackgroundColor3 = if shown.done then TILE_DONE else TILE
	once(pic, if pet then `pet:{pet}:{rarity}` else `icon:{shown.icon or ""}`, function()
		if pet then
			local round = Portraits.drawPet(pet, rarity, pic)
			edge(round, 4)
		elseif shown.icon then
			Icons.draw(shown.icon, pic)
		end
	end)
	chip.Visible = pet ~= nil
	chip.BackgroundColor3 = Kit.RARITY[rarity] or Kit.RARITY.Common
	Kit.rim(chip, rarity, INK)
	local chipText = chip:FindFirstChild("Text") :: TextLabel
	chipText.Text = rarity
	local name = foot:FindFirstChild("Name") :: TextLabel
	local chance = foot:FindFirstChild("Chance") :: Frame
	local chanceText = chance:FindFirstChild("Text") :: TextLabel
	name.Text = shown.name
	name.Size = UDim2.fromOffset(if shown.chance then 150 else TILE_W - 24, 38)
	chance.Visible = shown.chance ~= nil
	chanceText.Text = shown.chance or ""
	once(tick, if shown.done then FreePetSignRules.DONE_ICON else "", function()
		Icons.draw(FreePetSignRules.DONE_ICON, tick)
	end)

	local title = paper:FindFirstChild("Title") :: TextLabel
	title.Text = view.title
	local line = paper:FindFirstChild("Line") :: TextLabel
	local bar = paper:FindFirstChild("Bar") :: Frame
	local progress = view.bar
	line.Visible = progress == nil
	line.Text = view.line
	bar.Visible = progress ~= nil
	if progress then
		local fill = bar:FindFirstChild("Fill") :: Frame
		local count = bar:FindFirstChild("Count") :: TextLabel
		fill.Visible = progress.fill > 0
		fill.Size = UDim2.fromScale(math.clamp(progress.fill, 0.12, 1), 1)
		count.Text = progress.text
	end

	local button = paper:FindFirstChild("Button") :: Frame
	local tint = button:FindFirstChildOfClass("UIGradient") :: UIGradient
	local rim = button:FindFirstChildOfClass("UIStroke") :: UIStroke
	local badge = button:FindFirstChild("Badge") :: Frame
	local badgeRim = badge:FindFirstChildOfClass("UIStroke") :: UIStroke
	local badgePic = badge:FindFirstChild("Pic") :: Frame
	local big = button:FindFirstChild("Words") :: TextLabel
	local note = button:FindFirstChild("Note") :: TextLabel
	local style = view.button.style
	local pressable = style == "join" or style == "claim"
	local glyph = view.button.icon or ""
	local side = if glyph == "" then 0 elseif pressable then BADGE else BADGE_FLAT
	local room = RIGHT_W - 2 * BUTTON_PAD - (if side > 0 then side + BUTTON_GAP else 0)
	rim.Thickness = if pressable then 4 else 3
	if style == "claim" then
		tint.Color = ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
	elseif style == "join" then
		tint.Color = ColorSequence.new(BLUE_TOP, BLUE_BOTTOM)
	else
		local flat = if style == "done" then DONE_FILL else WAIT_FILL
		tint.Color = ColorSequence.new(flat, flat)
	end
	-- on a button the picture stands on a white badge (a pink crate never sits bare on green); a flat pill's
	-- clock and tick are round pictures of their own
	badge.Visible = side > 0
	badge.Size = UDim2.fromOffset(side, side)
	badge.BackgroundTransparency = if pressable then 0 else 1
	badgeRim.Enabled = pressable
	badgePic.Size = if pressable then UDim2.fromScale(0.78, 0.78) else UDim2.fromScale(1, 1)
	once(badgePic, glyph, function()
		Icons.draw(glyph, badgePic)
	end)
	big.Visible = pressable
	note.Visible = not pressable
	big.Size = UDim2.fromOffset(room, BUTTON_H - 28)
	note.Size = UDim2.fromOffset(room, BUTTON_H - 44)
	big.Text = if pressable then view.button.text else ""
	note.Text = if pressable then "" else view.button.text
end

-- Calls `fn` on a tap anywhere on the board drawn on `paper`.
function FreePetSign.onTap(paper: Frame, fn: () -> ()): RBXScriptConnection?
	local tap = paper:FindFirstChild("Tap")
	if tap and tap:IsA("TextButton") then
		return (tap :: TextButton).Activated:Connect(function()
			fn()
		end)
	end
	return nil
end

return FreePetSign
