--!strict
-- TomorrowCard: the come back tomorrow card (switch returnGift, issue 2055; ReturnGiftRules has the rule). Catch a
-- Cat Cafe's lesson: players liked the session and did not come back, so one calm card says what waits tomorrow.
--
-- A white card with a pink title band and an ink edge (issue 2618) slides up at the bottom middle with a calendar and "Tomorrow", then up to three pictures, each with a
-- short word under it: the free crate, tomorrow's Check in reward and the coins the spa earns while away. It works
-- from the pictures alone. No countdown, no "don't leave", no button: a tap anywhere on it closes it, and it hides
-- by itself after ReturnGiftRules.CARD_SECONDS (TomorrowController keeps that time). With Reduced Motion it shows and
-- hides without the slide. It has its own ScreenGui, so it never touches the HUD's modules.
--
--   TomorrowCard.show(parent, pics, tapped)   builds it once under `parent` (PlayerGui) and slides it up
--   TomorrowCard.showBig(parent, pic, tapped) (tomorrowSoon, issue 5298) one big picture on a bright card, above the
--                                             Drop button's place
--   TomorrowCard.hide()                       slides it away (nothing when it is not up)
--   TomorrowCard.isShown()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReturnGiftRules = require(Shared:WaitForChild("ReturnGiftRules"))

local BrightCard = require(script.Parent:WaitForChild("BrightCard"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local TomorrowCard = {}

TomorrowCard.NAME = "TomorrowCard"

-- design px unless said (the card's UIScale takes them to the screen)
local TILE = 104 -- one picture's column
local TILE_GAP = 8
local PIC = 58
local WORDS_H = 26
local WORD_TEXT = 19 -- the screens' floor
local HEAD_H = 40
local HEAD_PIC = 34
local TITLE_TEXT = 26
local PAD = 12
local EDGE = 4 -- the ink edge: the card stands apart from the world behind it
local BAND = Color3.fromHex("FFD6EA") -- the pink title band (issue 2618: white and pink, apart from the floor)
local RADIUS = 16
local BOTTOM = 20 -- real px above the safe area's bottom
local DISPLAY_ORDER = 5 -- over the HUD, under Roblox's own menus
local SLIDE = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local SLIDE_AWAY = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

-- (tomorrowSoon) the big card, design px
local BIG = Vector2.new(360, 116)
local BIG_PIC = 100
local BIG_TITLE, BIG_WORDS = 28, 34
local BIG_LOOK = 5 -- BrightCard's pink, the leaving screen's colour for tomorrow
local DROP_ROOM = 66 -- design px, and real px at the least: the Drop button's place under it (HUD/DropButton)

local gui: ScreenGui? = nil
local card: TextButton? = nil
local row: Frame? = nil
local scaler: UIScale? = nil
local shown = false
local tween: Tween? = nil
local onTap: (() -> ())? = nil
local bottom = BOTTOM

local function label(name: string, parent: Instance, size: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Font = Kit.FONT
	text.TextColor3 = Kit.INK
	text.TextSize = size
	text.Parent = parent
	return text
end

-- The empty card in a layer of its own, in place of the one before.
local function shell(parent: Instance): TextButton
	local old = gui
	if old then
		old:Destroy()
	end
	row = nil
	local screen = Instance.new("ScreenGui")
	screen.Name = TomorrowCard.NAME
	screen.ResetOnSpawn = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.DisplayOrder = DISPLAY_ORDER
	screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	screen.Enabled = false
	screen.Parent = parent
	gui = screen

	local box = Instance.new("TextButton")
	box.Name = "Card"
	box.Text = ""
	box.AutoButtonColor = false
	box.Selectable = false -- it never takes a controller's focus; it hides by itself
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Parent = screen
	local scale = Instance.new("UIScale")
	scale.Parent = box
	scaler = scale
	box.Activated:Connect(function()
		local tapped = onTap
		if tapped then
			tapped()
		end
	end)
	card = box
	return box
end

local function build(parent: Instance): TextButton
	local box = shell(parent)
	box.BackgroundColor3 = Kit.WHITE
	Kit.corner(box, UDim.new(0, RADIUS))
	-- On a TextButton a stroke goes on the text unless told otherwise, and this text is empty, so without Border the
	-- card had no edge at all and blended into the floor (issue 2618).
	Kit.stroke(box, EDGE).ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	-- the pink band behind the calendar and "Tomorrow", rounded at the top like the card
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.BorderSizePixel = 0
	band.BackgroundColor3 = BAND
	band.Size = UDim2.new(1, 0, 0, PAD + HEAD_H + 2)
	Kit.corner(band, UDim.new(0, RADIUS))
	band.Parent = box
	local square = Instance.new("Frame") -- squares off the band's bottom corners
	square.Name = "Square"
	square.BorderSizePixel = 0
	square.BackgroundColor3 = BAND
	square.AnchorPoint = Vector2.new(0, 1)
	square.Position = UDim2.fromScale(0, 1)
	square.Size = UDim2.new(1, 0, 0, RADIUS)
	square.Parent = band

	local head = Instance.new("Frame")
	head.Name = "Head"
	head.BackgroundTransparency = 1
	head.AnchorPoint = Vector2.new(0.5, 0)
	head.Position = UDim2.new(0.5, 0, 0, PAD)
	head.Size = UDim2.fromOffset(0, HEAD_H)
	head.AutomaticSize = Enum.AutomaticSize.X
	head.Parent = box
	local headList = Instance.new("UIListLayout")
	headList.FillDirection = Enum.FillDirection.Horizontal
	headList.VerticalAlignment = Enum.VerticalAlignment.Center
	headList.Padding = UDim.new(0, 8)
	headList.SortOrder = Enum.SortOrder.LayoutOrder
	headList.Parent = head
	local headPic = Instance.new("Frame")
	headPic.Name = "Pic"
	headPic.BackgroundTransparency = 1
	headPic.Size = UDim2.fromOffset(HEAD_PIC, HEAD_PIC)
	headPic.LayoutOrder = 1
	headPic.Parent = head
	Icons.draw(ReturnGiftRules.CARD_ICON, headPic)
	local title = label("Title", head, TITLE_TEXT)
	title.Text = ReturnGiftRules.CARD_TITLE
	title.AutomaticSize = Enum.AutomaticSize.X
	title.Size = UDim2.fromOffset(0, HEAD_H)
	title.LayoutOrder = 2
	Kit.minText(title)

	local pics = Instance.new("Frame")
	pics.Name = "Pics"
	pics.BackgroundTransparency = 1
	pics.AnchorPoint = Vector2.new(0.5, 0)
	pics.Position = UDim2.new(0.5, 0, 0, PAD + HEAD_H + 6)
	pics.Parent = box
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, TILE_GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = pics
	row = pics
	return box
end

local function tile(index: number, pic: ReturnGiftRules.Pic, parent: Instance)
	local column = Instance.new("Frame")
	column.Name = `Tile{index}`
	column.BackgroundTransparency = 1
	column.Size = UDim2.fromOffset(TILE, PIC + 4 + WORDS_H)
	column.LayoutOrder = index
	column.Parent = parent
	local picture = Instance.new("Frame")
	picture.Name = "Pic"
	picture.BackgroundTransparency = 1
	picture.AnchorPoint = Vector2.new(0.5, 0)
	picture.Position = UDim2.fromScale(0.5, 0)
	picture.Size = UDim2.fromOffset(PIC, PIC)
	picture.Parent = column
	Icons.draw(pic.icon, picture)
	local words = label("Words", column, WORD_TEXT)
	words.Text = pic.words
	words.Position = UDim2.fromOffset(0, PIC + 4)
	words.Size = UDim2.fromOffset(TILE, WORDS_H)
	Kit.shrinkToFit(words, WORD_TEXT)
end

-- The card's size in design px for `count` pictures.
local function sizeFor(count: number): Vector2
	local n = math.max(count, 1)
	return Vector2.new(
		PAD * 2 + n * TILE + (n - 1) * TILE_GAP,
		PAD * 2 + HEAD_H + 6 + PIC + 4 + WORDS_H
	)
end

local function placed(box: TextButton, up: boolean): UDim2
	local scale = if scaler then scaler.Scale else 1
	local away = box.Size.Y.Offset * scale + EDGE * 2 + bottom + 8
	return UDim2.new(0.5, 0, 1, if up then -bottom else away)
end

local function fit(box: TextButton, size: Vector2)
	local scale = Kit.screenScale()
	local camera = Workspace.CurrentCamera
	-- a small phone keeps the card inside the screen's width
	if camera and size.X * scale > camera.ViewportSize.X - 2 * BOTTOM then
		scale = math.max((camera.ViewportSize.X - 2 * BOTTOM) / size.X, 0.5)
	end
	local s = scaler
	if s then
		s.Scale = scale
	end
	box.Size = UDim2.fromOffset(size.X, size.Y)
	local pics = row
	if pics then
		pics.Size = UDim2.fromOffset(size.X - PAD * 2, PIC + 4 + WORDS_H)
	end
end

local function play(box: TextButton, to: UDim2, info: TweenInfo, done: (() -> ())?)
	local old = tween
	if old then
		old:Cancel()
	end
	tween = nil
	if Comfort.reducedMotion() then
		box.Position = to
		if done then
			done()
		end
		return
	end
	local t = TweenService:Create(box, info, { Position = to })
	tween = t
	if done then
		t.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then
				done()
			end
		end)
	end
	t:Play()
end

local function slideUp(box: TextButton, tapped: () -> ())
	onTap = tapped
	shown = true
	local screen = gui :: ScreenGui
	screen.Enabled = true
	box.Position = placed(box, false)
	play(box, placed(box, true), SLIDE)
end

function TomorrowCard.show(parent: Instance, pics: { ReturnGiftRules.Pic }, tapped: () -> ())
	local box = if card and row then card else build(parent)
	local pics0 = row :: Frame
	for _, child in pics0:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for index, pic in pics do
		if index > 3 then
			break
		end
		tile(index, pic, pics0)
	end
	bottom = BOTTOM
	fit(box, sizeFor(math.min(#pics, 3)))
	slideUp(box, tapped)
end

function TomorrowCard.showBig(parent: Instance, pic: ReturnGiftRules.Pic, tapped: () -> ())
	local box = shell(parent)
	local middle = PAD + BIG_PIC / 2
	BrightCard.paint(box, BrightCard.look(BIG_LOOK, false, 0), {
		width = BIG.X,
		tall = BIG.Y,
		x = middle,
		y = BIG.Y / 2,
		rim = EDGE,
		grid = false,
		faint = false,
	})
	local picture = BrightCard.frame("Pic", box)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.new(0, middle, 0.5, 0)
	picture.Size = UDim2.fromOffset(BIG_PIC, BIG_PIC)
	picture.ZIndex = 3
	BrightCard.glow(picture, false, false)
	Icons.draw(pic.icon, picture)
	local from = PAD + BIG_PIC + 8
	local room = BIG.X - from - PAD
	local function line(name: string, text: string, size: number, y: number, tall: number)
		local words = BrightCard.outlined(name, box)
		words.Position = UDim2.fromOffset(from, y)
		words.Size = UDim2.fromOffset(room, tall)
		BrightCard.put(words, text, size, room)
	end
	line("Title", string.upper(ReturnGiftRules.CARD_TITLE), BIG_TITLE, 16, 38)
	line("Words", pic.words, BIG_WORDS, 54, 46)
	fit(box, BIG)
	local scale = if scaler then scaler.Scale else 1
	bottom = math.max(DROP_ROOM * scale, DROP_ROOM)
	slideUp(box, tapped)
end

function TomorrowCard.hide()
	local box = card
	if not shown or box == nil then
		return
	end
	shown = false
	onTap = nil
	play(box, placed(box, false), SLIDE_AWAY, function()
		local screen = gui
		if screen and not shown then
			screen.Enabled = false
		end
	end)
end

function TomorrowCard.isShown(): boolean
	return shown
end

return TomorrowCard
