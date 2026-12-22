--!strict
-- StallCard: the Travelling Stall's card (TownStallRules.WINDOW, switch townStall, issue 2050, town-map spec). Opened
-- only by the stall's hand prompt (TownStallController); nothing opens it by itself. Pictures first:
--   the top:    a clock and "Next 15:00", the next restock in the player's own clock (never a countdown, no hurry)
--   the slots:  three tiles, each the picture of exactly what it sells (the pet's portrait in its rarity frame, the
--               supply bundle's supply, the decor's build picture), "1 left" and the price with a coin. A first tap
--               on the price turns it into a green tick, a second buys (a child never buys by one stray tap); a grey
--               price is not enough coins. A slot bought this window, or a decor piece already in the spa, shows a
--               tick and no button. Coins only: nothing here costs Robux and nothing is random.
--
--   StallCard.build(root)   makes the window once and returns its layer
--   StallCard.set(state)    the State below
--   StallCard.onBuy(fn)     fn(slot) on a confirmed buy
-- (switch stallStock, issue 3576) With State.grid the card is the stock stall's: "New stock 4:05" counting down at the
-- top, then six shop cards in a grid of three (scrolling on a short screen, with the "more below" mark), each with a big
-- picture, an "x3" count badge on its corner, the item's name, one line on what it is for, the crate's chances (a
-- rarity chip strip) or the Decor Crate's pieces each with its chance, and the price button. A card bought up or not
-- the player's to buy shows the tick. StallCard.setNext(text) changes only the top line, so the countdown never
-- rebuilds the cards under a finger.
-- (switch stallTrim, issue 3757, Derek 2026-12-21: "way 2 much text and 2 big of text in traveling stall items and
-- odds don't need to be shown") With State.trim each card is only its picture, its name, one short line (Tile.short)
-- and the price, in smaller words. A random item (a pet crate, the Decor Crate) carries an "Odds" button on its
-- picture's top left corner: one tap shows the odds list over the grid, a row per prize with its picture, name and
-- chance in dark words on white (rule 9: the odds stay one tap away, before any buy), and "Back" returns to the cards.
-- A supply kit that costs less than its items at the Shop's prices shows its true saving ("29% off!") in that corner.
-- UI never fires remotes: TownStallController does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))

local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local CrateOddsStrip = require(script.Parent:WaitForChild("CrateOddsStrip"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MoreBelow = require(script.Parent:WaitForChild("MoreBelow"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local ShortLook = require(script.Parent:WaitForChild("ShortLook"))
local SureButton = require(script.Parent:WaitForChild("SureButton"))
local Window = require(script.Parent:WaitForChild("Window"))

local StallCard = {}

StallCard.WINDOW = TownStallRules.WINDOW
StallCard.TITLE = "Market" -- (issue 3942, Derek 2026-12-22) its sign says the same: TownPropRules.TITLES

export type Odd = { icon: string, text: string, say: string }
-- (stallTrim) one row of a random item's odds list: a pet's portrait or an Icons picture, the prize's name, its chance
export type OddRow = { pet: string?, rarity: string?, icon: string?, name: string, chance: string }

export type Tile = {
	slot: string,
	pet: string?, -- a pet's kind: its portrait is the picture
	rarity: string?,
	icon: string?, -- else the picture's Icons name
	priceText: string, -- "2,000"
	say: string, -- what the tile is read as
	done: boolean, -- bought this window, or a decor piece already built: a tick, no button
	afford: boolean,
	-- (stallStock) the stock stall's card
	name: string?, -- "Bubble Crate"
	does: string?, -- what it is for, one short line
	extra: string?, -- a kit's contents
	left: number?, -- how many this player may still buy this window
	crate: string?, -- a pet crate's kind: its chances strip
	pool: { Odd }?, -- the Decor Crate's outcomes, each a picture over its chance (DecorCrateRules.stallOdds)
	corner: string?, -- a small picture on the big picture's corner (the Decor Crate's decor)
	-- (stallTrim) the trimmed card
	short: string?, -- its one short line: "+20% tips", "Random pet"
	off: string?, -- a kit's true saving: "29% off!"
	odds: { OddRow }?, -- a random item's odds list, behind its Odds button
}
export type State = { next: string, tiles: { Tile }, grid: boolean?, trim: boolean? }

local CLOCK_ICON = "Clock"
local COIN_ICON = "Coins"
local TICK_ICON = "Check"
local SCREEN_MARGIN = 64
local MIN_TAP = 48 -- real px
local ARM_SECONDS = 4 -- a price tapped once stays a tick this long
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("8BE38F"), Color3.fromHex("43B54A")
local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFE38A"), Color3.fromHex("FFC94D")
local GREY_TOP, GREY_BOTTOM = Color3.fromHex("E6E1EA"), Color3.fromHex("C9C2D0")

local SIZES = {
	full = {
		width = 640,
		band = 72,
		title = 34,
		badge = 96,
		pad = 16,
		top = 56,
		text = 26,
		small = 22,
		icon = 40,
		tileWidth = 180,
		pic = 120,
		button = 52,
		gap = 14,
		gridPic = 110,
		name = 26,
		odds = 26,
		doesLines = 2,
		trimName = 22, -- (stallTrim) the name and the short line, smaller than the stock card's
		trimLine = 17,
		oddsRow = 52, -- (stallTrim) one row of the odds list
	},
	short = {
		width = 560,
		band = 56,
		title = 28,
		badge = 80,
		pad = 8,
		top = 44,
		text = 22,
		small = 19,
		icon = 30,
		tileWidth = 150,
		pic = 80,
		button = 48,
		gap = 10,
		gridPic = 48,
		name = 22,
		odds = 22,
		doesLines = 1, -- a phone: one line on what it is for, so a row of cards fits under the coin pill
		trimName = 18,
		trimLine = 15,
		oddsRow = 44,
	},
}
local GRID_COLUMNS = 3
local GRID_ROOM = 150 -- design px of the screen's height kept for the top bar, the band and the margins
local GRID_ROOM_SHORT = 270 -- the same on a short screen (a phone), where the window sits lower under the top bar
local GRID_SIDE = 12 -- design px beside the grid: the scroll bar's 8 and a little room
local GRID_SPARE = 6 -- design px a row of cards leaves free in the grid
local PEEK = 0.35 -- of a card's height shown of the next row, so a child sees the list goes on
type Sizes = typeof(SIZES.full)

local window: Window.Window? = nil
local content: Frame? = nil
local nextLabel: TextLabel? = nil
local state: State = { next = "", tiles = {} }
local armed: string? = nil
local armedAt = 0
local oddsFor: string? = nil -- (stallTrim) the slot whose odds list shows over the grid
local buyListeners: { (slot: string) -> () } = {}

local function box(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function row(parent: Instance, horizontal: boolean, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

local function icon(name: string, size: number, parent: Instance, order: number): Frame
	local f = box(`Pic_{name}`, parent)
	f.LayoutOrder = order
	f.Size = UDim2.fromOffset(size, size)
	Icons.draw(name, f)
	return f
end

local function words(text: string, size: number, parent: Instance, order: number): TextLabel
	local label = Kit.outlined("Words", parent)
	label.LayoutOrder = order
	label.Text = text
	label.TextSize = size
	return label
end

-- A chunky button holding a picture and a few words, `s.button` tall and as wide as its contents.
local function picButton(
	name: string,
	pic: string,
	text: string,
	s: Sizes,
	parent: Instance,
	top: Color3,
	bottom: Color3
): TextButton
	local b = Window.button(name, "", parent, top, bottom)
	b.AutomaticSize = Enum.AutomaticSize.X
	b.Size = UDim2.fromOffset(s.button, s.button)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 12)
	pad.Parent = b
	row(b, true, 6)
	icon(pic, s.button - 14, b, 1)
	if text ~= "" then
		words(text, s.text, b, 2)
	end
	return b
end

-- The button a price turns into after its first tap. Switch sureClean (issue 3283): a white tick badge and one
-- short word in place of the green tick picture on the green button (UI/SureButton).
local function sureButton(
	kind: "buy" | "roll",
	s: Sizes,
	parent: Instance,
	room: number?
): TextButton
	local b =
		picButton("Sure", TICK_ICON, SureButton.word(kind), s, parent, GREEN_TOP, GREEN_BOTTOM)
	if SureButton.isOn() then
		SureButton.dress(b, room)
	end
	return b
end

local function tile(t: Tile, s: Sizes, parent: Instance, order: number)
	local card = box(`Slot_{t.slot}`, parent)
	card.LayoutOrder = order
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	card.Size = UDim2.fromOffset(s.tileWidth, s.pic + s.small + s.button + 36)
	card:SetAttribute("Says", t.say)
	Kit.corner(card, UDim.new(0, 18))
	Kit.stroke(card, 3)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = card
	local list = row(card, false, 4)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	local pic = box("Picture", card)
	pic.LayoutOrder = 1
	pic.Size = UDim2.fromOffset(s.pic, s.pic)
	local pet = t.pet
	if pet then
		Portraits.draw(pet, t.rarity or "Common", pic)
	elseif t.icon then
		Icons.draw(t.icon, pic)
	end
	if t.done then
		icon(TICK_ICON, s.button, card, 3)
		return
	end
	local left = words("1 left", s.small, card, 2)
	left.Size = UDim2.new(1, 0, 0, s.small + 4)
	local sure = armed == t.slot and os.clock() - armedAt < ARM_SECONDS
	local b: TextButton
	if sure then
		b = sureButton("buy", s, card, s.tileWidth)
		b:SetAttribute("Says", `Buy {t.say} for {t.priceText} coins`)
	else
		local shortTop, shortBottom = ShortLook.face(GREY_TOP, GREY_BOTTOM) -- (shortRed) can't afford yet
		b = picButton(
			"Price",
			COIN_ICON,
			t.priceText,
			s,
			card,
			if t.afford then GOLD_TOP else shortTop,
			if t.afford then GOLD_BOTTOM else shortBottom
		)
		b:SetAttribute("Says", `{t.priceText} coins`)
	end
	b.LayoutOrder = 3
	b.Activated:Connect(function()
		if not t.afford then
			return -- grey: not enough coins yet
		end
		if armed == t.slot and os.clock() - armedAt < ARM_SECONDS then
			armed = nil
			if BuyGuard.take(`stallBuy:{t.slot}`) then
				for _, fn in buyListeners do
					task.spawn(fn, t.slot)
				end
			end
		else
			armed, armedAt = t.slot, os.clock()
			local mine = t.slot
			task.delay(ARM_SECONDS, function()
				if armed == mine then
					armed = nil
					StallCard.refresh()
				end
			end)
		end
		StallCard.refresh()
	end)
end

-- (stallStock) The price button, the sure button after a first tap, or the tick: the stall's two tap buy.
local function buyButton(t: Tile, s: Sizes, card: Instance, order: number)
	if t.done then
		local tick = icon(TICK_ICON, s.button, card, order)
		tick:SetAttribute(
			"Says",
			if (t.left or 1) <= 0 then "All bought, new stock soon" else "Yours already"
		)
		return
	end
	local sure = armed == t.slot and os.clock() - armedAt < ARM_SECONDS
	local b: TextButton
	if sure then
		b = sureButton("buy", s, card, s.tileWidth)
		b:SetAttribute("Says", `Buy {t.say} for {t.priceText} coins`)
	else
		local shortTop, shortBottom = ShortLook.face(GREY_TOP, GREY_BOTTOM) -- (shortRed) can't afford yet
		b = picButton(
			"Price",
			COIN_ICON,
			t.priceText,
			s,
			card,
			if t.afford then GOLD_TOP else shortTop,
			if t.afford then GOLD_BOTTOM else shortBottom
		)
		b:SetAttribute("Says", `{t.priceText} coins`)
	end
	b.LayoutOrder = order
	b.Activated:Connect(function()
		if not t.afford then
			return -- grey: not enough coins yet
		end
		if armed == t.slot and os.clock() - armedAt < ARM_SECONDS then
			armed = nil
			if BuyGuard.take(`stallBuy:{t.slot}`) then
				for _, fn in buyListeners do
					task.spawn(fn, t.slot)
				end
			end
		else
			armed, armedAt = t.slot, os.clock()
			local mine = t.slot
			task.delay(ARM_SECONDS, function()
				if armed == mine then
					armed = nil
					StallCard.refresh()
				end
			end)
		end
		StallCard.refresh()
	end)
end

local function smallWords(
	text: string,
	size: number,
	lines: number,
	parent: Instance,
	order: number,
	name: string
)
	local label = Kit.outlined(name, parent)
	label.LayoutOrder = order
	label.Text = text
	label.TextWrapped = true
	label.Size = UDim2.new(1, -8, 0, lines * (size + 2))
	Kit.shrinkToFit(label, size)
	return label
end

-- The Decor Crate's outcomes, each a small picture over its chance, in one row as wide as the card (issue 3708: the
-- coins an open pays when every piece is built show here too, so the card never goes without odds).
local function poolRow(
	pool: { Odd },
	width: number,
	height: number,
	size: number,
	parent: Instance,
	order: number
)
	local strip = box("Odds", parent)
	strip.LayoutOrder = order
	strip.Size = UDim2.fromOffset(width, height)
	row(strip, true, 2)
	local n = math.max(1, #pool)
	local each = math.floor((width - (n - 1) * 2) / n)
	local says: { string } = {}
	for index, odd in pool do
		local piece = box(`Piece{index}`, strip)
		piece.LayoutOrder = index
		piece.Size = UDim2.fromOffset(each, height)
		local pic = box("Pic", piece)
		local side = math.min(each, height - size)
		pic.Size = UDim2.fromOffset(side, side)
		pic.AnchorPoint = Vector2.new(0.5, 0)
		pic.Position = UDim2.fromScale(0.5, 0)
		Icons.draw(odd.icon, pic)
		local label = Instance.new("TextLabel")
		label.Name = "Percent"
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = UDim2.fromScale(0.5, 1)
		label.Size = UDim2.new(1, 0, 0, size)
		label.Font = Kit.FONT
		label.TextColor3 = Kit.INK
		label.Text = odd.text
		label.Parent = piece
		Kit.shrinkToFit(label, size)
		table.insert(says, odd.say)
	end
	strip:SetAttribute("Says", `Chances: {table.concat(says, ", ")}`)
	return strip
end

-- (stallTrim) A small pill on the picture's top left corner. With `tap` it is a button (the tap area kept at MIN_TAP
-- real px round the pill), else a label.
local function cornerPill(
	pic: Frame,
	name: string,
	text: string,
	iconName: string?,
	size: number,
	fill: Color3,
	leftRoom: number,
	tap: (() -> ())?
): GuiObject
	local scale = Kit.screenScale()
	local height = size + 10
	local pill = box("Pill", pic)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = fill
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.Size = UDim2.fromOffset(0, height)
	Kit.corner(pill, UDim.new(0.5, 0))
	Kit.stroke(pill, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding")
	-- room for the words' outline each side, which the label's own width leaves out (UI gate pillfit)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 14)
	pad.Parent = pill
	row(pill, true, 3)
	if iconName then
		icon(iconName, height - 6, pill, 1)
	end
	local label = Kit.outlined("Words", pill)
	label.LayoutOrder = 2
	label.Text = text
	label.TextSize = size
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, height)
	local holder: GuiObject = pill
	if tap then
		local reach = math.ceil(MIN_TAP / scale)
		local hit = Instance.new("TextButton")
		hit.Name = name
		hit.Text = ""
		hit.AutoButtonColor = false
		hit.BackgroundTransparency = 1
		hit.AutomaticSize = Enum.AutomaticSize.X
		hit.Size = UDim2.fromOffset(reach, reach)
		hit.Parent = pic
		local centre = row(hit, true, 0)
		centre.VerticalAlignment = Enum.VerticalAlignment.Center
		pill.Parent = hit
		local press: () -> () = tap
		hit.Activated:Connect(function()
			press()
		end)
		holder = hit
	else
		pill.Name = name
	end
	holder.AnchorPoint = Vector2.new(0, 0)
	-- from the card's own left edge (the picture sits centred, `leftRoom` design px in), clear of the count badge
	holder.Position = UDim2.fromOffset(-math.max(0, leftRoom - 4), -8)
	holder.ZIndex = pic.ZIndex + 3
	for _, child in holder:GetDescendants() do
		if child:IsA("GuiObject") then
			(child :: GuiObject).ZIndex = holder.ZIndex + 1
		end
	end
	return holder
end

-- (stallTrim) The trimmed card: picture (its count, and its Odds button or "% off!"), name, one short line, price.
local function trimTile(t: Tile, s: Sizes, parent: Instance, order: number, height: number)
	local card = box(`Slot_{t.slot}`, parent)
	card.LayoutOrder = order
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	card.Size = UDim2.fromOffset(s.tileWidth, height)
	card:SetAttribute("Says", `{t.say}. {t.short or ""}`)
	Kit.corner(card, UDim.new(0, 18))
	Kit.stroke(card, 3)
	Kit.rim(card, t.rarity, Kit.INK)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = card
	local list = row(card, false, 4)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	local pic = box("Picture", card)
	pic.LayoutOrder = 1
	pic.Size = UDim2.fromOffset(s.gridPic, s.gridPic)
	local pet = t.pet
	if pet then
		Portraits.draw(pet, t.rarity or "Common", pic)
	elseif t.icon then
		Icons.draw(t.icon, pic)
	end
	local left = t.left
	if left and left > 0 and not t.done then
		local badge = box("Left", pic)
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = Kit.INK
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, 10, 0, -4)
		badge.Size = UDim2.fromOffset(s.trimLine * 2 + 8, s.trimLine + 8)
		badge.ZIndex = pic.ZIndex + 3
		Kit.corner(badge, UDim.new(0.5, 0))
		Kit.stroke(badge, 2).Color = Kit.WHITE
		local label = Instance.new("TextLabel")
		label.Name = "Count"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Kit.FONT
		label.TextColor3 = Kit.WHITE
		label.Text = `x{left}`
		label.ZIndex = badge.ZIndex + 1
		label.Parent = badge
		Kit.shrinkToFit(label, s.trimLine)
		badge:SetAttribute("Says", `{left} left`)
	end
	local odds = t.odds
	local off = t.off
	local leftRoom = math.floor((s.tileWidth - s.gridPic) / 2)
	if odds and #odds > 0 then
		local slot = t.slot
		local button = cornerPill(
			pic,
			"OddsButton",
			"Odds",
			Icons.oddsIcon(),
			s.trimLine,
			Kit.CREAM,
			leftRoom,
			function()
				oddsFor = slot
				StallCard.refresh()
			end
		)
		button:SetAttribute("Says", `{t.name or t.say}: see the odds`)
		local words = button:FindFirstChild("Words", true)
		if words and words:IsA("TextLabel") then
			-- dark words on the cream pill, no white outline
			local label = words :: TextLabel
			label.TextColor3 = Kit.INK
			local edge = label:FindFirstChildOfClass("UIStroke") :: UIStroke?
			if edge then
				edge.Enabled = false
			end
		end
	elseif off then
		local chip = cornerPill(pic, "Off", off, nil, s.trimLine, Kit.GAIN_STRONG, leftRoom, nil)
		chip:SetAttribute("Says", `{off} against the Shop`)
	end
	smallWords(t.name or t.say, s.trimName, 1, card, 2, "Name")
	smallWords(t.short or "", s.trimLine, 1, card, 3, "Does")
	buyButton(t, s, card, 4)
end

-- (stallTrim) The odds list over the grid: a title with Back, then a row per prize, dark words on white.
local function oddsSheet(t: Tile, s: Sizes, holder: Instance, height: number)
	local sheet = box("OddsSheet", holder)
	sheet.LayoutOrder = 2
	sheet.Size = UDim2.new(1, 0, 0, height)
	local head = box("Head", sheet)
	head.Size = UDim2.new(1, 0, 0, s.button)
	local back = Window.button("Back", "Back", head, Kit.WHITE, Kit.CREAM)
	back.TextColor3 = Kit.INK
	back.TextStrokeTransparency = 1
	back.TextSize = s.trimName
	back.Size = UDim2.fromOffset(math.max(s.button * 2, 96), s.button)
	back:SetAttribute("Says", "Back to the Market")
	back.Activated:Connect(function()
		oddsFor = nil
		StallCard.refresh()
	end)
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Font = Kit.FONT
	title.TextColor3 = Kit.INK
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = `{t.name or t.say} odds`
	title.Position = UDim2.fromOffset(math.max(s.button * 2, 96) + 12, 0)
	title.Size = UDim2.new(1, -(math.max(s.button * 2, 96) + 12), 1, 0)
	title.Parent = head
	Kit.shrinkToFit(title, s.trimName + 4)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Rows"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	scroll.ScrollBarImageColor3 = Kit.INK_SOFT
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	local listHolder, more = MoreBelow.wrap(scroll, "List", sheet, 12)
	listHolder.Position = UDim2.fromOffset(0, s.button + 8)
	listHolder.Size = UDim2.new(1, 0, 0, height - s.button - 8)
	local inside = box("Inside", scroll)
	inside.AutomaticSize = Enum.AutomaticSize.Y
	inside.Size = UDim2.new(1, -12, 0, 0)
	local edge = Instance.new("UIPadding")
	-- room for each row's rim inside the list's clip (UI gate strokeclip)
	edge.PaddingLeft, edge.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)
	edge.PaddingTop, edge.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	edge.Parent = inside
	local layout = row(inside, false, 6)
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	local says: { string } = {}
	local rows: { OddRow } = t.odds or {}
	for index, odd in rows do
		local line = box(`Row{index}`, inside)
		line.LayoutOrder = index
		line.BackgroundTransparency = 0
		line.BackgroundColor3 = Kit.WHITE
		line.Size = UDim2.new(1, 0, 0, s.oddsRow)
		Kit.corner(line, UDim.new(0, 12))
		local rim: Color3? = if odd.rarity then Kit.RARITY[odd.rarity] else nil
		Kit.stroke(line, 2).Color = rim or Kit.LINE_STRONG
		local pic = box("Pic", line)
		pic.Position = UDim2.fromOffset(6, 4)
		pic.Size = UDim2.fromOffset(s.oddsRow - 8, s.oddsRow - 8)
		local pet = odd.pet
		if pet then
			Portraits.draw(pet, odd.rarity or "Common", pic)
		elseif odd.icon then
			Icons.draw(odd.icon, pic)
		end
		local name = Instance.new("TextLabel")
		name.Name = "Prize"
		name.BackgroundTransparency = 1
		name.Font = Kit.FONT
		name.TextColor3 = Kit.INK
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Text = odd.name
		name.Position = UDim2.fromOffset(s.oddsRow + 6, 0)
		name.Size = UDim2.new(1, -(s.oddsRow + 6) - 90, 1, 0)
		name.Parent = line
		Kit.shrinkToFit(name, s.trimName)
		local chance = Instance.new("TextLabel")
		chance.Name = "Chance"
		chance.BackgroundTransparency = 1
		chance.Font = Kit.FONT
		chance.TextColor3 = Kit.INK
		chance.TextXAlignment = Enum.TextXAlignment.Right
		chance.Text = odd.chance
		chance.AnchorPoint = Vector2.new(1, 0)
		chance.Position = UDim2.new(1, -10, 0, 0)
		chance.Size = UDim2.new(0, 80, 1, 0)
		chance.Parent = line
		Kit.shrinkToFit(chance, s.trimName + 2)
		table.insert(says, `{odd.name} {odd.chance}`)
	end
	sheet:SetAttribute("Says", `Odds: {table.concat(says, ", ")}`)
	task.defer(more)
end

local function gridTile(t: Tile, s: Sizes, parent: Instance, order: number, height: number)
	local card = box(`Slot_{t.slot}`, parent)
	card.LayoutOrder = order
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	card.Size = UDim2.fromOffset(s.tileWidth, height)
	card:SetAttribute("Says", `{t.say}. {t.does or ""}`)
	Kit.corner(card, UDim.new(0, 18))
	Kit.stroke(card, 3)
	Kit.rim(card, t.rarity, Kit.INK)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = card
	local list = row(card, false, 4)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	local pic = box("Picture", card)
	pic.LayoutOrder = 1
	pic.Size = UDim2.fromOffset(s.gridPic, s.gridPic)
	local pet = t.pet
	if pet then
		Portraits.draw(pet, t.rarity or "Common", pic)
	elseif t.icon then
		Icons.draw(t.icon, pic)
	end
	local corner = t.corner
	if corner then
		local small = box("Corner", pic)
		small.AnchorPoint = Vector2.new(1, 1)
		small.Position = UDim2.fromScale(1, 1)
		small.Size = UDim2.fromScale(0.5, 0.5)
		small.ZIndex = pic.ZIndex + 2
		Icons.draw(corner, small)
	end
	local left = t.left
	if left and left > 0 and not t.done then
		-- the count on the picture's top right corner: "x3"
		local badge = box("Left", pic)
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = Kit.INK
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, 10, 0, -4)
		badge.Size = UDim2.fromOffset(s.small * 2 + 8, s.small + 8)
		badge.ZIndex = pic.ZIndex + 3
		Kit.corner(badge, UDim.new(0.5, 0))
		Kit.stroke(badge, 2).Color = Kit.WHITE
		local label = Instance.new("TextLabel")
		label.Name = "Count"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Kit.FONT
		label.TextColor3 = Kit.WHITE
		label.Text = `x{left}`
		label.ZIndex = badge.ZIndex + 1
		label.Parent = badge
		Kit.shrinkToFit(label, s.small)
		badge:SetAttribute("Says", `{left} left`)
	end
	smallWords(t.name or t.say, s.name, 1, card, 2, "Name")
	smallWords(t.does or "", s.small, s.doesLines, card, 3, "Does")
	local inner = s.tileWidth - 16
	local crate = t.crate
	local pool = t.pool
	local used: number
	if crate then
		CrateOddsStrip.draw(card, inner, s.odds, s.small, crate).LayoutOrder = 4
		used = s.odds
	elseif pool and #pool > 0 then
		poolRow(pool, inner, s.odds + s.small, s.small, card, 4)
		used = s.odds + s.small
	else
		smallWords(t.extra or "", s.small - 2, 1, card, 4, "Extra")
		used = s.small
	end
	-- (issue 3757, Derek 2026-12-21: "certain money bubbles not in line fix that") the row above the price is as tall
	-- on every card, so every price button sits on one line
	local spacer = box("Spacer", card)
	spacer.LayoutOrder = 5
	spacer.Size = UDim2.fromOffset(1, math.max(0, s.odds + s.small - used))
	buyButton(t, s, card, 6)
end

-- The grid card's height: picture, name, two lines, the chances row and the button.
local function gridHeightOf(s: Sizes): number
	return 16
		+ s.gridPic
		+ (s.name + 2)
		+ s.doesLines * (s.small + 2)
		+ (s.odds + s.small)
		+ s.button
		+ 6 * 4
end

-- (stallTrim) The trimmed card's height: picture, name, one short line and the button.
local function trimHeightOf(s: Sizes): number
	return 16 + s.gridPic + (s.trimName + 2) + (s.trimLine + 2) + s.button + 3 * 4
end

-- (stallStock) The least card width: the crate's chance strip with every chip at its readable width.
local function leastTile(): number
	return CrateOddsStrip.need() + 16
end

-- How many cards a row holds in `width` (design px), three at most.
local function gridInner(s: Sizes, width: number): number
	return width - 2 * s.pad - GRID_SIDE - GRID_SPARE
end

local function columnsIn(s: Sizes, width: number): number
	local room = gridInner(s, width)
	return math.clamp(math.floor((room + s.gap) / (leastTile() + s.gap)), 1, GRID_COLUMNS)
end

-- The window's width for the grid: three readable cards across where the screen has room.
local function gridWidth(s: Sizes, wanted: number, screen: number, short: boolean): number
	if short then
		-- a phone: two readable cards a row and no wider, so the window's X stays clear of the coin pill
		local two = 2 * leastTile() + s.gap + 2 * s.pad + GRID_SIDE + GRID_SPARE
		return math.min(wanted, two, screen)
	end
	local three = GRID_COLUMNS * leastTile()
		+ (GRID_COLUMNS - 1) * s.gap
		+ 2 * s.pad
		+ GRID_SIDE
		+ GRID_SPARE
	return math.min(math.max(wanted, three), screen)
end

local function refreshGrid(
	holder: Frame,
	s: Sizes,
	width: number,
	screenHeight: number,
	short: boolean
)
	local columns = columnsIn(s, width)
	s.tileWidth =
		math.max(leastTile(), math.floor((gridInner(s, width) - (columns - 1) * s.gap) / columns))
	s.gridPic = math.min(s.gridPic, s.tileWidth - 24)
	local top = box("Next", holder)
	top.LayoutOrder = 1
	top.Size = UDim2.new(1, 0, 0, s.top)
	row(top, true, 8)
	icon(CLOCK_ICON, s.icon, top, 1)
	local nextWords = words(state.next, s.text, top, 2)
	nextWords.AutomaticSize = Enum.AutomaticSize.X
	nextWords.Size = UDim2.fromScale(0, 1)
	nextLabel = nextWords
	top:SetAttribute("Says", state.next)
	local trim = state.trim == true
	local cardHeight = if trim then trimHeightOf(s) else gridHeightOf(s)
	local rows = math.max(1, math.ceil(#state.tiles / columns))
	local whole = rows * cardHeight + (rows - 1) * s.gap + 12
	local room = screenHeight
		- (if short then GRID_ROOM_SHORT else GRID_ROOM)
		- s.band
		- s.top
		- 2 * s.pad
	local height = whole
	if whole > room then
		-- as much as the screen holds, one row at least: the rest scrolls, with the "more below" mark
		local one = cardHeight + 12
		height = if room >= one + math.floor(cardHeight * PEEK) then room else one
	end
	local shown: Tile? = nil
	if trim and oddsFor then
		for _, t in state.tiles do
			if t.slot == oddsFor and t.odds and #t.odds > 0 then
				shown = t
			end
		end
	end
	if shown then
		-- as tall as its rows need (no empty band under a short list), at most the screen's room: the rest scrolls
		local prizes = #(shown.odds or {})
		local need = s.button + 8 + prizes * (s.oddsRow + 6) + 10
		oddsSheet(shown, s, holder, math.max(math.min(need, room), s.button + 8 + s.oddsRow + 12))
		return
	end
	oddsFor = nil
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Grid"
	scroll.LayoutOrder = 2
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	scroll.ScrollBarImageColor3 = Kit.INK_SOFT
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	local gridHolder, more = MoreBelow.wrap(scroll, "Slots", holder, 12)
	gridHolder.Size = UDim2.new(1, 0, 0, height)
	local inside = box("Inside", scroll)
	inside.AutomaticSize = Enum.AutomaticSize.Y
	inside.Size = UDim2.fromScale(1, 0) -- the canvas, already less the scroll bar
	local room2 = Instance.new("UIPadding")
	room2.PaddingTop, room2.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	room2.Parent = inside
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(s.tileWidth, cardHeight)
	grid.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = inside
	for index, t in state.tiles do
		if trim then
			trimTile(t, s, inside, index, cardHeight)
		else
			gridTile(t, s, inside, index, cardHeight)
		end
	end
	task.defer(more)
end

function StallCard.refresh()
	local w, holder = window, content
	if w == nil or holder == nil or not w.layer.Visible then
		return
	end
	local scale, short, tiny = Kit.screenScale()
	local s: Sizes = table.clone(if short then SIZES.short else SIZES.full)
	s.button = math.max(s.button, math.ceil(MIN_TAP / scale))
	local camera = Workspace.CurrentCamera
	local screen = (if camera then camera.ViewportSize.X else 1280) / scale
	local screenHeight = (if camera then camera.ViewportSize.Y else 720) / scale
	nextLabel = nil
	if state.grid then
		if tiny then
			-- a very short screen (a Galaxy A06 held sideways): a smaller picture and top line, so one row fits
			s.gridPic, s.top = 44, 36
		end
		local width = gridWidth(
			s,
			Window.wide(if short then s.width else s.width + 80, w),
			screen - SCREEN_MARGIN,
			short
		)
		Window.fit(w, width, s.band, s.title, s.badge)
		for _, child in holder:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local pad = holder:FindFirstChildOfClass("UIPadding") :: UIPadding?
		if pad then
			pad.PaddingTop, pad.PaddingBottom = UDim.new(0, s.pad), UDim.new(0, s.pad)
			pad.PaddingLeft, pad.PaddingRight = UDim.new(0, s.pad), UDim.new(0, s.pad)
		end
		refreshGrid(holder, s, width, screenHeight, short)
		return
	end
	local width = math.min(Window.wide(s.width, w), screen - SCREEN_MARGIN)
	-- three tiles always fit across: narrower tiles on a narrow screen
	s.tileWidth = math.min(s.tileWidth, math.floor((width - 2 * s.pad - 2 * s.gap) / 3))
	s.pic = math.min(s.pic, s.tileWidth - 16)
	Window.fit(w, width, s.band, s.title, s.badge)
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local pad = holder:FindFirstChildOfClass("UIPadding") :: UIPadding?
	if pad then
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, s.pad), UDim.new(0, s.pad)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, s.pad), UDim.new(0, s.pad)
	end
	local top = box("Next", holder)
	top.LayoutOrder = 1
	top.Size = UDim2.new(1, 0, 0, s.top)
	row(top, true, 8)
	icon(CLOCK_ICON, s.icon, top, 1)
	local nextWords = words(state.next, s.text, top, 2)
	nextWords.AutomaticSize = Enum.AutomaticSize.X
	nextWords.Size = UDim2.fromScale(0, 1)
	top:SetAttribute("Says", `New stock at {string.sub(state.next, 6)}`)
	local slots = box("Slots", holder)
	slots.LayoutOrder = 2
	slots.AutomaticSize = Enum.AutomaticSize.Y
	slots.Size = UDim2.fromScale(1, 0)
	row(slots, true, s.gap).VerticalAlignment = Enum.VerticalAlignment.Top
	for index, t in state.tiles do
		tile(t, s, slots, index)
	end
end

function StallCard.set(new: State)
	state = new
	StallCard.refresh()
end

-- (stallStock) Only the top line's words: the countdown, once a second, with no rebuild of the cards.
function StallCard.setNext(text: string)
	state.next = text
	local label = nextLabel
	if label and label.Parent then
		label.Text = text
		local top = label.Parent
		if top then
			top:SetAttribute("Says", text)
		end
	end
end

function StallCard.onBuy(fn: (slot: string) -> ())
	table.insert(buyListeners, fn)
end

-- (stallTrim) Shows slot `slot`'s odds list, as its Odds button does: for the UI gate's scene.
function StallCard.showOdds(slot: string)
	oddsFor = slot
	StallCard.refresh()
end

-- Shows slot `slot`'s price as tapped once, as a first tap does: for the UI gate's scene.
function StallCard.arm(slot: string)
	armed, armedAt = slot, os.clock()
	StallCard.refresh()
end

function StallCard.build(root: Instance): Frame
	local w = Window.new(StallCard.WINDOW, StallCard.TITLE, COIN_ICON, root)
	window = w
	w.close.Activated:Connect(function()
		w.layer.Visible = false
	end)
	w.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		armed = nil
		oddsFor = nil
		StallCard.refresh()
	end)
	local holder = box("Stall", w.body)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.Parent = holder
	row(holder, false, 10)
	content = holder
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(StallCard.refresh)
	end
	return w.layer
end

return StallCard
