--!strict
-- GlobeOpen: the Snow Globe's opening pop-up (switch globeOpen, issue 3588; timings and words in GlobeOpenRules).
-- Derek, 2026-12-19: "add a gacha opening animation and make it much more clear as to whats obtained".
--   * Open: the snow globe shakes harder and harder on a glow in the best rarity's colour, snow swirling inside it,
--     then bursts in a white flash and sparkles. A tap hurries the shake.
--   * Items: one item at a time, big: its picture on a glow and a ring in its rarity's colour, five stars, its name,
--     what kind of thing it is (picture and words), its rarity pill and "New!" or "+10 shards". "3 of 10" in the band.
--     Next (or a tap) first finishes popping the pieces in, then moves on; it also moves on by itself after a look.
--   * Summary (rolls of more than one): every item in a grid with its rarity rim and "New!" or "+N", then the new
--     count and all the shards got, and the OK button.
-- Skip (bottom right) jumps to the summary. Its own ScreenGui over the Snow Globe window, so it never touches the window's
-- files; GachaController plays it when a roll's results come back. Nothing here buys or rolls. Reduced Motion: no
-- shake and no swirl, each piece drawn at once.
--
--   GlobeOpen.play(items)          plays now (a showing one is replaced: the newest roll wins)
--   GlobeOpen.pose(items, moment)  / GlobeOpen.clear()   the UI gate's still moments ("globe", "item", "summary")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EquipNowRules = require(Shared:WaitForChild("EquipNowRules"))
local GiftRevealRules = require(Shared:WaitForChild("GiftRevealRules"))
local GlobeOpenRules = require(Shared:WaitForChild("GlobeOpenRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PawLess = require(Shared:WaitForChild("PawLess"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local EquipNow = require(script.Parent:WaitForChild("EquipNow"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local GlobeOpen = {}

export type Pose = "globe" | "item" | "summary"

-- design px
local CARD_W, CARD_H = 620, 440
local BAND_H = 66
local STAGE_Y, STAGE_H = BAND_H, 300 -- the area under the band where the globe, an item or the grid shows
local ROW_Y = STAGE_Y + STAGE_H + 6 -- the bottom row's top: the main button
local TOP_ROOM = 62 -- px over the card for Roblox's top bar
local EDGE = 4
local SIDE_ROOM = 16 -- real px kept clear at each side
local SHORT_SCALE = 0.6 -- the smallest the card goes on a short screen
local BUTTON = 60 -- design px: the buttons stay 44 real px at the smallest scale
local GLOBE = 210
local PRIZE = 170 -- the item's white card
local PRIZE_PIC = 140
local PRIZE_X = 175 -- the item's middle across the stage
local TEXT_X = 330 -- the words column's left
local TEXT_W = CARD_W - TEXT_X - 22
local STAR, STAR_GAP = 28, 4
local TILE_W, TILE_H, TILE_GAP = 104, 128, 10
local FLAKES = 14
local SPARKS = 24
local DIM = 0.5
local DISPLAY_ORDER = 48 -- over the windows (the Snow Globe) and the town gift pop-up
-- (equipNow, issue 4186) the Equip now button, right of the main button on the last screen
local EQUIP_W, EQUIP_GAP = 184, 8
local EQUIP_TEXT = 24

local CREAM = Color3.fromHex("FFF8F3")
local PINK = Color3.fromHex("FF8FB8")
local PINK_DEEP = Color3.fromHex("F2628F")
local BERRY = Color3.fromHex("5A2B36") -- the warm dark outline in place of purple
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("8BE38F"), Color3.fromHex("43B54A")
local ICE = Color3.fromHex("D9F1FF") -- the shards' pill
local ICE_INK = Color3.fromHex("1E5F8C")

local current: ScreenGui? = nil

-- (globeChime, issue 3630) One of the opening's sounds through client/Audio, while that switch is on. Audio is
-- required here, on the first sound, so the pop-up costs nothing more with the switch off.
local function chime(cue: string, pitch: number?)
	if not LiveFlags.isOn(GlobeOpenRules.CHIME_FLAG) then
		return
	end
	local client = (script.Parent :: Instance).Parent
	local audio = if client then client:FindFirstChild("Audio") else nil
	if audio == nil or not audio:IsA("ModuleScript") then
		return
	end
	local ok, Audio = pcall(require, audio)
	if ok and type(Audio) == "table" and type((Audio :: any).play) == "function" then
		(Audio :: any).play(cue, if pitch then { pitch = pitch } else nil)
	end
end
local stopCurrent: (() -> ())? = nil

local function frame(
	name: string,
	parent: Instance,
	size: UDim2,
	position: UDim2,
	color: Color3?
): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = position
	f.BorderSizePixel = 0
	if color then
		f.BackgroundColor3 = color
	else
		f.BackgroundTransparency = 1
	end
	f.Parent = parent
	return f
end

local function words(
	name: string,
	parent: Instance,
	text: string,
	size: number,
	color: Color3
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.Text = text
	label.TextColor3 = color
	label.TextSize = size
	label.Parent = parent
	return label
end

-- White words with a berry outline (on a coloured button or band).
local function inked(name: string, parent: Instance, text: string, size: number): TextLabel
	local label = Kit.outlined(name, parent)
	label.Text = text
	label.TextSize = size
	local outline = label:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if outline then
		outline.Color = BERRY
	end
	return label
end

local function round(
	name: string,
	parent: Instance,
	side: number,
	color: Color3,
	y: number,
	x: number?
): Frame
	local disc = frame(
		name,
		parent,
		UDim2.fromOffset(side, side),
		UDim2.fromOffset(x or CARD_W / 2, y),
		color
	)
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	Kit.corner(disc, UDim.new(1, 0))
	return disc
end

local function tween(
	object: Instance,
	seconds: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?
)
	local t = TweenService:Create(
		object,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		goal
	)
	t:Play()
	return t
end

-- A button with a green gradient, a picture and white words; at least `side` tall.
local function greenButton(
	name: string,
	parent: Instance,
	text: string,
	icon: string,
	side: number,
	wide: number
): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = true
	b.BackgroundColor3 = Kit.WHITE
	b.Size = UDim2.fromOffset(wide, side)
	b.Parent = parent
	Kit.corner(b, UDim.new(0, 18))
	local rim = Kit.stroke(b, 3)
	rim.Color = BERRY
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local fill = Instance.new("UIGradient")
	fill.Color = ColorSequence.new(GREEN_TOP, GREEN_BOTTOM)
	fill.Rotation = 90
	fill.Parent = b
	local row = frame("Row", b, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	local pic = frame("Pic", row, UDim2.fromOffset(34, 34), UDim2.new())
	pic.LayoutOrder = 1
	Icons.draw(icon, pic)
	-- the words on a child label, so the button's gradient never tints them (ui CONTEXT trap)
	local label = inked("Words", row, text, 28)
	label.LayoutOrder = 2
	b:SetAttribute("Says", text)
	return b
end

-- Sparkles fly out from (x, y) of `holder` and fade.
local function sparkle(holder: Frame, color: Color3, x: number, y: number)
	if Comfort.lessSparkle() then
		return
	end
	local random = Random.new()
	for index = 1, SPARKS do
		local spark =
			frame(`Spark{index}`, holder, UDim2.fromOffset(12, 12), UDim2.fromOffset(x, y))
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.BackgroundTransparency = 0
		spark.BackgroundColor3 = if index % 3 == 0
			then Kit.WHITE
			elseif index % 3 == 1 then PINK
			else color
		spark.Rotation = 45
		spark.ZIndex = 12
		local angle = (index / SPARKS) * math.pi * 2 + random:NextNumber() * 0.3
		local reach = 140 + random:NextNumber() * 100
		local side = 6 + random:NextNumber() * 10
		spark.Size = UDim2.fromOffset(side, side)
		tween(spark, 0.7 + random:NextNumber() * 0.3, {
			Position = UDim2.fromOffset(x + math.cos(angle) * reach, y + math.sin(angle) * reach),
			BackgroundTransparency = 1,
			Rotation = 45 + random:NextNumber() * 180,
		})
		task.delay(1.1, function()
			spark:Destroy()
		end)
	end
end

local function rarityColor(rarity: string): Color3
	return Kit.RARITY[rarity] or Kit.RARITY.Rare
end

-- "New!" on green or "+10 shards" on ice, with its picture. `size` the words' size.
local function statusPill(
	parent: Instance,
	item: GlobeOpenRules.Item,
	size: number,
	order: number
): Frame
	local pill = frame(
		"Status",
		parent,
		UDim2.fromOffset(0, size + 16),
		UDim2.new(),
		if item.new then GREEN_BOTTOM else ICE
	)
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.LayoutOrder = order
	Kit.corner(pill, UDim.new(0.5, 0))
	local rim = Kit.stroke(pill, 2)
	rim.Color = if item.new then BERRY else ICE_INK
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = pill
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = pill
	local pic = frame("Pic", pill, UDim2.fromOffset(size + 6, size + 6), UDim2.new())
	pic.LayoutOrder = 1
	Icons.draw(if item.new then "Sparkle" else "GachaShard", pic)
	local text = GlobeOpenRules.status(item)
	local label = if item.new
		then inked("Words", pill, text, size)
		else words("Words", pill, text, size, ICE_INK)
	Kit.keepSmall(label, size) -- (bigTextTrue, issue 4512) the pill's height is set
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.LayoutOrder = 2
	return pill
end

type Piece = { at: number, gui: GuiObject, scale: UIScale }

-- One item drawn big in `stage`. Returns its draw function: draw(t) shows it `t` seconds after it began (math.huge:
-- settled), and the time it is settled at.
local function itemView(
	stage: Frame,
	item: GlobeOpenRules.Item,
	still: boolean
): ((number) -> (), number)
	local holder = frame("Item", stage, UDim2.fromScale(1, 1), UDim2.new())
	local color = rarityColor(item.rarity)
	local middle = STAGE_H / 2
	local halo = round("Halo", holder, 250, color, middle, PRIZE_X)
	local glow = round("Glow", holder, 214, color:Lerp(Kit.WHITE, 0.35), middle, PRIZE_X)
	local hoop = round("Ring", holder, PRIZE, color, middle, PRIZE_X)
	hoop.BackgroundTransparency = 1
	local line = Instance.new("UIStroke")
	line.Color = color
	line.Thickness = 6
	line.Parent = hoop
	local prize = frame(
		"Prize",
		holder,
		UDim2.fromOffset(PRIZE, PRIZE),
		UDim2.fromOffset(PRIZE_X, middle),
		Kit.WHITE
	)
	prize.AnchorPoint = Vector2.new(0.5, 0.5)
	prize.ZIndex = 5
	Kit.corner(prize, UDim.new(0, 26))
	local edge = Kit.stroke(prize, 5)
	edge.Color = color
	local tint = Instance.new("UIGradient")
	tint.Color = ColorSequence.new(Kit.WHITE, color:Lerp(Kit.WHITE, 0.65))
	tint.Rotation = 90
	tint.Parent = prize
	local pic =
		frame("Pic", prize, UDim2.fromOffset(PRIZE_PIC, PRIZE_PIC), UDim2.fromScale(0.5, 0.5))
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.ZIndex = 6
	Icons.draw(item.icon, pic)
	local prizeScale = Instance.new("UIScale")
	prizeScale.Parent = prize

	local pieces: { Piece } = {}
	local function piece(gui: GuiObject, at: number)
		local own = Instance.new("UIScale")
		own.Name = "Pop"
		own.Parent = gui
		table.insert(pieces, { at = at, gui = gui, scale = own })
	end

	-- the words column: stars, name, kind, rarity pill and new or shards
	local column =
		frame("Words", holder, UDim2.fromOffset(TEXT_W, STAGE_H), UDim2.fromOffset(TEXT_X, 0))
	local lit = GlobeOpenRules.stars(item.rarity)
	local slots = GiftRevealRules.STAR_SLOTS
	local starRow = frame(
		"Stars",
		column,
		UDim2.fromOffset(slots * STAR + (slots - 1) * STAR_GAP, STAR),
		UDim2.fromOffset(0, 60)
	)
	for index = 1, slots do
		local slot = frame(
			`Slot{index}`,
			starRow,
			UDim2.fromOffset(STAR, STAR),
			UDim2.fromOffset((index - 1) * (STAR + STAR_GAP), 0)
		)
		local on = index <= lit
		local star = frame(
			if on then "Lit" else "Dim",
			slot,
			UDim2.fromScale(1, 1),
			UDim2.fromScale(0.5, 0.5)
		)
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		Icons.draw("Star", star, not on)
		if on then
			piece(star, GiftRevealRules.starAt(index))
		end
	end
	local name = words("Name", column, GlobeOpenRules.name(item), 38, BERRY)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Size = UDim2.fromOffset(TEXT_W, 46)
	name.Position = UDim2.fromOffset(0, 100)
	Kit.shrinkToFit(name, 38)
	piece(name, GiftRevealRules.nameAt(item.rarity))
	local kind = GlobeOpenRules.kind(item.id)
	local kindRow = frame("Kind", column, UDim2.fromOffset(TEXT_W, 36), UDim2.fromOffset(0, 152))
	if kind then
		local kindPic = frame("Pic", kindRow, UDim2.fromOffset(34, 34), UDim2.fromOffset(0, 1))
		Icons.draw(PawLess.swap(kind.icon, "outfit"), kindPic) -- (pawLess)
		local kindWords = words("Words", kindRow, kind.text, 26, BERRY)
		kindWords.TextXAlignment = Enum.TextXAlignment.Left
		kindWords.Size = UDim2.fromOffset(TEXT_W - 42, 36)
		kindWords.Position = UDim2.fromOffset(42, 0)
		Kit.shrinkToFit(kindWords, 26)
	end
	piece(kindRow, GiftRevealRules.nameAt(item.rarity) + 0.08)
	local pills = frame("Pills", column, UDim2.fromOffset(TEXT_W, 40), UDim2.fromOffset(0, 206))
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = pills
	local chip = Kit.rarityChip(pills, item.rarity, 32, 1)
	-- this card draws small, so "Legendary" met the rim: a wider pill
	if Comfort.textAdded() > 0 then
		chip.Size += UDim2.fromOffset(10, 0) -- (bigTextTrue, issue 4512)
	elseif LiveFlags.isOn(Kit.FLOOR_FLAG) then
		chip.Size += UDim2.fromOffset(6, 0) -- (textFloorTrue, issue 4517)
	end
	piece(chip, GiftRevealRules.chipAt(item.rarity))
	local status = statusPill(pills, item, 22, 2)
	piece(status, GiftRevealRules.okAt(item.rarity))
	local settledAt = GiftRevealRules.okAt(item.rarity) + GiftRevealRules.PIECE_POP

	local function draw(t: number)
		local settled = t - GiftRevealRules.POP_SECONDS
		prizeScale.Scale = if settled > 0 and not still
			then GiftRevealRules.breath(settled)
			else GiftRevealRules.prizeScale(t)
		local open = math.clamp(t / 0.35, 0, 1)
		halo.BackgroundTransparency = 1 - 0.25 * open
		glow.BackgroundTransparency = 1 - 0.5 * open
		local size, fade = GiftRevealRules.ring(t)
		local side = PRIZE + 160 * size
		hoop.Size = UDim2.fromOffset(side, side)
		line.Transparency = fade
		hoop.Visible = fade < 1
		for _, part in pieces do
			local own = t - part.at
			part.gui.Visible = own >= 0
			part.scale.Scale = GiftRevealRules.piece(own)
		end
	end
	holder:SetAttribute(
		"Says",
		`{GlobeOpenRules.name(item)}, {item.rarity}, {if kind then kind.text .. ", " else ""}{GlobeOpenRules.status(
			item
		)}`
	)
	return draw, settledAt
end

-- Every item at once in a grid in `stage`.
local function summaryView(stage: Frame, items: { GlobeOpenRules.Item }): Frame
	local columns, rows = GlobeOpenRules.grid(#items)
	local wide = columns * TILE_W + (columns - 1) * TILE_GAP
	local tall = rows * TILE_H + (rows - 1) * TILE_GAP
	local grid = frame(
		"Summary",
		stage,
		UDim2.fromOffset(wide, tall),
		UDim2.fromOffset(CARD_W / 2, STAGE_H / 2)
	)
	grid.AnchorPoint = Vector2.new(0.5, 0.5)
	for index, item in items do
		local col = (index - 1) % columns
		local row = (index - 1) // columns
		local color = rarityColor(item.rarity)
		local tile = frame(
			`Got{index}`,
			grid,
			UDim2.fromOffset(TILE_W, TILE_H),
			UDim2.fromOffset(col * (TILE_W + TILE_GAP), row * (TILE_H + TILE_GAP)),
			Kit.WHITE
		)
		Kit.corner(tile, UDim.new(0, 16))
		local edge = Kit.stroke(tile, 4)
		edge.Color = color
		local tint = Instance.new("UIGradient")
		tint.Color = ColorSequence.new(Kit.WHITE, color:Lerp(Kit.WHITE, 0.6))
		tint.Rotation = 90
		tint.Parent = tile
		local pic = frame("Pic", tile, UDim2.fromOffset(76, 76), UDim2.new(0.5, -38, 0, 8))
		Icons.draw(item.icon, pic)
		local under = frame("Under", tile, UDim2.new(1, -8, 0, 32), UDim2.new(0, 4, 1, -38))
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.Padding = UDim.new(0, 2)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = under
		if item.new then
			local badge =
				frame("New", under, UDim2.fromOffset(TILE_W - 18, 28), UDim2.new(), GREEN_BOTTOM)
			Kit.corner(badge, UDim.new(0.5, 0))
			local rim = Kit.stroke(badge, 2)
			rim.Color = BERRY
			local label = inked("Words", badge, "New!", 20)
			Kit.keepSmall(label, 20) -- (bigTextTrue, issue 4512) the badge's height is set
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.Position = UDim2.fromScale(0.5, 0.5)
		else
			local shard = frame("Shard", under, UDim2.fromOffset(28, 28), UDim2.new())
			shard.LayoutOrder = 1
			Icons.draw("GachaShard", shard)
			local plus =
				words("Plus", under, `+{math.max(0, math.floor(item.shards))}`, 22, ICE_INK)
			Kit.keepSmall(plus, 22) -- (bigTextTrue, issue 4512) beside the shard, inside the tile
			if LiveFlags.isOn("menuTidy") then
				-- (menuTidy, issue 4372) a new label starts 100 px wide and only grows: the shards hung off the tile
				plus.Size = UDim2.new()
			end
			plus.AutomaticSize = Enum.AutomaticSize.XY
			plus.LayoutOrder = 2
		end
		tile:SetAttribute(
			"Says",
			`{GlobeOpenRules.name(item)}, {item.rarity}, {GlobeOpenRules.status(item)}`
		)
	end
	return grid
end

-- `pose` (the UI gate only) draws that moment held still: the globe mid shake, the first item settled, or the summary.
local function play(given: { GlobeOpenRules.Item }, pose: Pose?)
	local items = GlobeOpenRules.clean(given)
	if #items == 0 then
		return
	end
	local still = pose ~= nil or Comfort.reducedMotion()
	local count = #items
	local best = GlobeOpenRules.best(items)
	local bestColor = rarityColor(best)

	local screen = Instance.new("ScreenGui")
	screen.Name = "CleanACat_GlobeOpen"
	screen.DisplayOrder = DISPLAY_ORDER
	screen.IgnoreGuiInset = true
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.ResetOnSpawn = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	current = screen

	local dim = Instance.new("TextButton")
	dim.Name = "Dim"
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = if pose then DIM else 1
	dim.Parent = screen
	if not pose then
		tween(dim, 0.2, { BackgroundTransparency = DIM })
	end

	-- the card is a button too, so a tap on it hurries or moves on like a tap outside
	local card = Instance.new("TextButton")
	card.Name = "Card"
	card.Text = ""
	card.AutoButtonColor = false
	card.Size = UDim2.fromOffset(CARD_W, CARD_H)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.BackgroundColor3 = CREAM
	card.Parent = screen
	Kit.corner(card, UDim.new(0, 24))
	local rim = Kit.stroke(card, 4)
	rim.Color = BERRY
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local scale = Instance.new("UIScale")
	scale.Parent = card
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local fitScale = Kit.screenScale()
	-- the room under Roblox's top bar and between the sides, never under SHORT_SCALE
	fitScale = math.max(
		math.min(fitScale, (view.Y - TOP_ROOM - EDGE) / CARD_H, (view.X - 2 * SIDE_ROOM) / CARD_W),
		math.min(fitScale, SHORT_SCALE)
	)
	local side = math.max(BUTTON, math.ceil(44 / fitScale))
	-- a button grown for a small scale gets its room under the stage
	local cardH = math.max(CARD_H, ROW_Y + side + 8)
	if cardH > CARD_H then
		-- the taller card still fits under the top bar: shrink to it, and grow the buttons to keep them 44 real px
		fitScale = math.min(fitScale, math.max((view.Y - TOP_ROOM - EDGE) / cardH, SHORT_SCALE))
		side = math.max(BUTTON, math.ceil(44 / fitScale))
		cardH = math.max(CARD_H, ROW_Y + side + 8)
	end
	card.Size = UDim2.fromOffset(CARD_W, cardH)
	scale.Scale = if pose then fitScale else fitScale * 0.6
	card.Position = UDim2.new(0.5, 0, 0, math.max(view.Y / 2, TOP_ROOM + cardH * fitScale / 2))
	if not pose then
		tween(scale, 0.25, { Scale = fitScale }, Enum.EasingStyle.Back)
	end

	-- the band: the globe, the title, "3 of 10" and Skip
	local band = frame("Band", card, UDim2.new(1, 0, 0, BAND_H), UDim2.fromOffset(0, 0), PINK)
	Kit.corner(band, UDim.new(0, 24))
	local shine = Instance.new("UIGradient")
	shine.Color = ColorSequence.new(PINK, PINK_DEEP)
	shine.Rotation = 90
	shine.Parent = band
	local bandPic = frame("Globe", band, UDim2.fromOffset(50, 50), UDim2.fromOffset(16, 8))
	Icons.draw("GachaGlobe", bandPic)
	local title = inked("Title", band, "Snow Globe", 32)
	title.AnchorPoint = Vector2.new(0, 0.5)
	title.Position = UDim2.new(0, 76, 0.5, 0)
	local counter = inked("Counter", band, "", 28)
	counter.AnchorPoint = Vector2.new(1, 0.5)
	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.Text = ""
	skip.AutoButtonColor = true
	skip.BackgroundColor3 = Kit.WHITE
	-- in the bottom row at the right, as tall as the main button, so it stays 44 real px on the smallest phone
	skip.Size = UDim2.fromOffset(130, side)
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.new(1, -18, 0, 0)
	skip.Visible = count > 1
	skip:SetAttribute("Says", "Skip to all items")
	Kit.corner(skip, UDim.new(0.5, 0))
	local skipRim = Kit.stroke(skip, 3)
	skipRim.Color = BERRY
	skipRim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local skipWords = words("Words", skip, "Skip", 26, BERRY)
	skipWords.Size = UDim2.fromScale(1, 1)
	counter.Position = UDim2.new(1, -20, 0.5, 0)

	local stage =
		frame("Stage", card, UDim2.fromOffset(CARD_W, STAGE_H), UDim2.fromOffset(0, STAGE_Y))
	local row = frame("Bottom", card, UDim2.fromOffset(CARD_W, side), UDim2.fromOffset(0, ROW_Y))
	skip.Parent = row
	local main = greenButton("Next", row, "Next", "Check", side, 220)
	main.AnchorPoint = Vector2.new(0.5, 0)
	main.Position = UDim2.fromOffset(CARD_W / 2, 0)
	main.Visible = false

	-- the globe: a glow in the best rarity's colour behind it and snow inside it
	local globeArea = frame("Open", stage, UDim2.fromScale(1, 1), UDim2.new())
	local middle = STAGE_H / 2
	local globeGlow = round("Glow", globeArea, 280, bestColor, middle)
	globeGlow.BackgroundTransparency = 1
	local globe = frame(
		"Globe",
		globeArea,
		UDim2.fromOffset(GLOBE, GLOBE),
		UDim2.fromOffset(CARD_W / 2, middle)
	)
	globe.AnchorPoint = Vector2.new(0.5, 0.5)
	globe.ZIndex = 4
	Icons.draw("GachaGlobe", globe)
	local globeScale = Instance.new("UIScale")
	globeScale.Parent = globe
	local flakes: { Frame } = {}
	if not still and not Comfort.lessSparkle() then
		for index = 1, FLAKES do
			local flake = round(`Flake{index}`, globe, 6 + (index % 3) * 2, Kit.WHITE, 0, 0)
			flake.ZIndex = 5
			table.insert(flakes, flake)
		end
	end
	local flash = round("Flash", stage, 320, Kit.WHITE, middle)
	flash.BackgroundTransparency = 1
	flash.ZIndex = 10

	-- the state
	local closed = false
	local equipLooks: { EquipNowRules.Look }? = nil -- (equipNow) the looks the Equip now button holds
	local stepping: RBXScriptConnection? = nil
	local phase: "open" | "burst" | "item" | "summary" = "open"
	local began = os.clock()
	local index = 0
	local drawItem: ((number) -> ())? = nil
	local itemView_: Frame? = nil
	local settledAt = 0
	local itemBegan = 0
	local summaryAt = 0

	local function close()
		if closed then
			return
		end
		closed = true
		-- (equipNow) closed with OK: the looks stay off and are not offered again
		local unworn = equipLooks
		if unworn then
			equipLooks = nil
			EquipNow.drop(unworn)
		end
		if stepping then
			stepping:Disconnect()
			stepping = nil
		end
		if current == screen then
			current = nil
			stopCurrent = nil
		end
		tween(dim, 0.15, { BackgroundTransparency = 1 })
		tween(scale, 0.15, { Scale = fitScale * 0.85 })
		task.delay(0.16, function()
			screen:Destroy()
		end)
	end
	stopCurrent = function()
		closed = true
		if stepping then
			stepping:Disconnect()
			stepping = nil
		end
		screen:Destroy()
	end

	local function focus(button: GuiButton)
		if pose == nil and Comfort.input() == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = button
		end
	end

	-- (equipNow, issue 4186; Derek: "give an equip now button that equips it and closes the pop up") On the last
	-- screen (the one item of a single roll, or the summary) the roll's new looks that are not on get a green
	-- "Equip now" button right of OK: a tap puts them on, one per slot, and closes the pop-up. OK still only closes.
	local function addEquip()
		if equipLooks ~= nil or not EquipNow.on() then
			return
		end
		local ids: { string } = {}
		for _, item in items do
			if item.new then
				table.insert(ids, item.id)
			end
		end
		local looks = EquipNowRules.among(EquipNow.offer(EquipNowRules.ROLL_WINDOW), ids)
		if #looks == 0 then
			return
		end
		equipLooks = looks
		local button = EquipNow.button(row, looks, {
			wide = EQUIP_W,
			tall = side,
			text = EQUIP_TEXT,
			picture = math.floor(side * 0.6),
		})
		button.Position = UDim2.fromOffset(CARD_W / 2 + 110 + EQUIP_GAP, 0)
		button.Activated:Connect(function()
			if closed then
				return
			end
			equipLooks = nil
			EquipNow.wear(looks)
			close()
		end)
	end

	local function showSummary()
		phase = "summary"
		summaryAt = os.clock()
		if itemView_ then
			itemView_:Destroy()
			itemView_ = nil
		end
		globeArea.Visible = false
		flash.BackgroundTransparency = 1
		skip.Visible = false
		counter.Text = ""
		title.Text = "You got"
		summaryView(stage, items)
		if pose == nil then
			chime(GlobeOpenRules.SOUNDS.summary)
		end
		-- the bottom row: the new count and the shards got, then OK
		local info = frame("Info", row, UDim2.fromOffset(170, side), UDim2.fromOffset(18, 0))
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Vertical
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, 2)
		layout.Parent = info
		local fresh = GlobeOpenRules.newCount(items)
		local gotShards = GlobeOpenRules.shards(items)
		local function infoLine(
			name: string,
			icon: string,
			text: string,
			color: Color3,
			order: number
		)
			local line = frame(name, info, UDim2.fromOffset(170, 28), UDim2.new())
			line.LayoutOrder = order
			local p = frame("Pic", line, UDim2.fromOffset(26, 26), UDim2.fromOffset(0, 1))
			Icons.draw(icon, p)
			local w = words("Words", line, text, 22, color)
			w.TextXAlignment = Enum.TextXAlignment.Left
			w.Size = UDim2.fromOffset(140, 28)
			w.Position = UDim2.fromOffset(32, 0)
		end
		if fresh > 0 then
			infoLine("NewCount", "Sparkle", `{fresh} new`, BERRY, 1)
		end
		if gotShards > 0 then
			infoLine("Shards", "GachaShard", `+{gotShards} shards`, ICE_INK, 2)
		end
		main.Visible = true
		main.Name = "Done"
		local label = (main :: any).Row:FindFirstChild("Words") :: TextLabel?
		if label then
			label.Text = "OK"
		end
		local tick = (main :: any).Row:FindFirstChild("Pic") :: Frame?
		if tick then
			tick.Visible = true
		end
		main:SetAttribute("Says", "OK")
		main.Position = UDim2.fromOffset(CARD_W / 2, 0)
		addEquip()
		focus(main)
	end

	local function showItem(at: number)
		phase = "item"
		index = at
		if itemView_ then
			itemView_:Destroy()
		end
		globeArea.Visible = false
		flash.BackgroundTransparency = 1
		local item = items[at]
		if pose == nil then
			chime(GlobeOpenRules.itemSound(item.rarity))
		end
		local draw, settled = itemView(stage, item, still)
		itemView_ = stage:FindFirstChild("Item") :: Frame?
		drawItem = draw
		settledAt = settled
		itemBegan = os.clock()
		title.Text = "You got"
		counter.Text = GlobeOpenRules.counter(at, count)
		skip.Visible = count > 1
		main.Visible = true
		local last = at >= count
		local label = (main :: any).Row:FindFirstChild("Words") :: TextLabel?
		local text = if not last then "Next" elseif count > 1 then "See all" else "OK"
		if label then
			label.Text = text
		end
		local tick = (main :: any).Row:FindFirstChild("Pic") :: Frame?
		if tick then
			tick.Visible = text == "OK" -- the green tick only on the button that closes
		end
		main:SetAttribute("Says", text)
		draw(if still then math.huge else 0)
		if not still then
			sparkle(stage, rarityColor(item.rarity), PRIZE_X, STAGE_H / 2)
		end
		if text == "OK" then
			addEquip() -- (equipNow) a single roll's one item is its last screen
		end
		focus(main)
	end

	-- moves on from the item showing: finish its pieces first, then the next item, the summary or close
	local function advance()
		if phase == "open" then
			began =
				math.min(began, os.clock() - (GlobeOpenRules.SHAKE - GlobeOpenRules.SHAKE_HURRY))
			return
		end
		if phase == "item" then
			local age = os.clock() - itemBegan
			if age < settledAt and not still then
				itemBegan = os.clock() - settledAt -- every piece in at once; the next tap moves on
				return
			end
			if age < settledAt + 0.15 and not still then
				return -- a double tap never skips the next item
			end
			if index < count then
				showItem(index + 1)
			elseif GlobeOpenRules.hasSummary(count) then
				showSummary()
			elseif os.clock() - itemBegan >= GlobeOpenRules.CLOSE_AFTER then
				close()
			end
			return
		end
		if phase == "summary" and os.clock() - summaryAt >= GlobeOpenRules.CLOSE_AFTER then
			close()
		end
	end
	dim.Activated:Connect(advance)
	card.Activated:Connect(advance)
	main.Activated:Connect(advance)
	skip.Activated:Connect(function()
		if phase == "item" or phase == "open" or phase == "burst" then
			showSummary()
		end
	end)

	local function drawGlobe(t: number)
		globe.Rotation = if still then 0 else GlobeOpenRules.tilt(t)
		globeGlow.BackgroundTransparency = 1 - 0.55 * GlobeOpenRules.glow(t)
		local grow = 0.7 + 0.3 * GlobeOpenRules.glow(t)
		globeGlow.Size = UDim2.fromOffset(280 * grow, 280 * grow)
		for n, flake in flakes do
			local a = n / FLAKES * math.pi * 2 + t * (2 + t * 3)
			local r = 0.18 + 0.12 * ((n % 4) / 3)
			flake.Position = UDim2.fromScale(0.5 + math.cos(a) * r, 0.42 + math.sin(a) * r * 0.8)
		end
	end

	if pose == "globe" then
		drawGlobe(GlobeOpenRules.SHAKE * 0.8)
		return
	elseif pose == "item" then
		showItem(1)
		return
	elseif pose == "summary" then
		showSummary()
		return
	end
	if still then
		-- Reduced Motion: straight to the first item, drawn whole
		showItem(1)
	else
		chime(GlobeOpenRules.SOUNDS.shake)
		stepping = RunService.RenderStepped:Connect(function()
			local t = os.clock() - began
			if phase == "open" then
				if t < GlobeOpenRules.SHAKE then
					drawGlobe(t)
					return
				end
				phase = "burst"
				globe.Rotation = 0
				sparkle(stage, bestColor, CARD_W / 2, middle)
				chime(GlobeOpenRules.SOUNDS.burst)
				began = os.clock()
				return
			end
			if phase == "burst" then
				local size, k = GlobeOpenRules.burst(t)
				globeScale.Scale = size
				local icon = globe:FindFirstChild("Icon") :: ImageLabel?
				if icon then
					icon.ImageTransparency = k
				end
				flash.BackgroundTransparency = 0.2 + 0.8 * math.abs(1 - 2 * k)
				globeGlow.BackgroundTransparency = 0.45 + 0.55 * k
				for _, flake in flakes do
					flake.BackgroundTransparency = k
				end
				if k >= 1 then
					flash.BackgroundTransparency = 1
					showItem(1)
				end
				return
			end
			if phase == "item" and drawItem then
				local age = os.clock() - itemBegan
				drawItem(age)
				if count > 1 and age >= settledAt + GlobeOpenRules.look(items[index]) then
					if index < count then
						showItem(index + 1)
					else
						showSummary()
					end
				elseif count == 1 and age >= settledAt + GlobeOpenRules.AUTO_CLOSE then
					close()
				end
				return
			end
			if phase == "summary" and os.clock() - summaryAt >= GlobeOpenRules.AUTO_CLOSE then
				close()
			end
		end)
	end
end

function GlobeOpen.play(items: { GlobeOpenRules.Item })
	GlobeOpen.clear()
	play(items, nil)
end

-- (UI gate) Draws one moment held still: the globe mid shake, the first item settled, or the summary.
function GlobeOpen.pose(items: { GlobeOpenRules.Item }, moment: Pose)
	GlobeOpen.clear()
	play(items, moment)
end

-- Takes away the pop-up showing (a new roll, or the gate's close).
function GlobeOpen.clear()
	local stop = stopCurrent
	stopCurrent = nil
	if stop then
		stop()
	end
	if current then
		current:Destroy()
		current = nil
	end
end

return GlobeOpen
