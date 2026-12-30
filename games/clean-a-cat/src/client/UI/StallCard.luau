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
-- (switch marketRoom, issue 3887, Derek 2026-12-22: "the red money/money buttons are just a little too big in market
-- that make it collide with sides") The trimmed card's price button is smaller, with clear room over and under it, and
-- its count sits in the card's corner. On a phone the window takes the screen's width and each card lies on its side,
-- two across (wideTile): the picture, the words with the Odds button or "% off!" under them, the price at the right.
-- The odds list is two across there and takes the countdown's line too, and its chances keep clear of the "more
-- below" mark everywhere.
-- (switch marketKeep, issue 4288) The cards stay between opens and redraws: an open with nothing new builds nothing,
-- and new coins, a first tap on a price, a buy or new stock draws again only the cards it changed.
-- (switch marketInfo, issue 5216, Derek 2026-12-29: "no need to show odds part") No card has an Odds button. While a
-- random item is in stock the countdown's line has one small "Crate info" button at its right end, which opens the
-- same odds list, with a tab for each crate when there are two. It keeps the word "info": Roblox's paid random items
-- page takes a pop-up for the odds only behind a button with such a word, in view before the buy.
-- UI never fires remotes: TownStallController does.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))

local BrightRow = require(script.Parent:WaitForChild("BrightRow"))
local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local CrateOddsStrip = require(script.Parent:WaitForChild("CrateOddsStrip"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MoreBelow = require(script.Parent:WaitForChild("MoreBelow"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local ShortLook = require(script.Parent:WaitForChild("ShortLook"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local SureButton = require(script.Parent:WaitForChild("SureButton"))
local TextRoom = require(script.Parent:WaitForChild("TextRoom"))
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
	free: boolean?, -- (marketFree, issue 4172) the free first item: a gift on a green FREE button, taken by one tap
}
export type State = { next: string, tiles: { Tile }, grid: boolean?, trim: boolean? }

local CLOCK_ICON = "Clock"
local COIN_ICON = "Coins"
local TICK_ICON = "Check"
local GIFT_ICON = "Gift"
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
local LIST_GAP = 10 -- design px between the top line and the cards
local GRID_ROOM = 150 -- design px of the screen's height kept for the top bar, the band and the margins
local GRID_ROOM_SHORT = 270 -- the same on a short screen (a phone), where the window sits lower under the top bar
local GRID_SIDE = 12 -- design px beside the grid: the scroll bar's 8 and a little room
local GRID_SPARE = 6 -- design px a row of cards leaves free in the grid
local PEEK = 0.35 -- of a card's height shown of the next row, so a child sees the list goes on
type Sizes = typeof(SIZES.full)

-- (marketRoom) design px, but the taps, which are real px
local ROOM_FLAG = "marketRoom"
local ROOM_TAP = 44 -- real px: the least height of the smaller price button
local ROOM_BUTTON = 42
local ROOM_TEXT = 22
local ROOM_WORDS = 76 -- the most a price's words take across
local ROOM_COIN = 30 -- the coin on the smaller price button
local ROOM_OVER, ROOM_UNDER = 4, 14 -- over the price button (with the list's gaps) and under it
local WIDE_TILE = 340 -- the least width of a phone's card on its side
local WIDE_COLUMNS = 2
local WIDE_PAD = 10
local SIDE_TEXT = 19 -- the least size words draw at on a phone (Kit.minText)
local SIDE_SLACK = 1.15 -- a real phone draws words a little wider than they measure
local WIDE_PRICE = 140 -- kept at the right for the price button
local WIDE_WINDOW_ROOM = 26 -- of a phone's height: the X's overhang and the room under the window
local ODDS_ROW_MOST = 64 -- the tallest a prize's row grows to fill the list
local MARK_ROOM = 44 -- beside the odds rows of a list that scrolls, for the "more below" mark

local KEEP_FLAG = "marketKeep"
local INFO_FLAG = "marketInfo"
local INFO_WORDS = "Crate info"
local INFO_ICON = "Crate"

local function roomy(): boolean
	return LiveFlags.isOn(ROOM_FLAG)
end

-- The sizes the price button is drawn at.
local function priceSizes(s: Sizes): Sizes
	if not roomy() then
		return s
	end
	local small = table.clone(s)
	small.button = math.max(ROOM_BUTTON, math.ceil(ROOM_TAP / Kit.screenScale()))
	small.text = math.min(s.text, ROOM_TEXT)
	return small
end

local window: Window.Window? = nil
local content: Frame? = nil
local nextLabel: TextLabel? = nil
local state: State = { next = "", tiles = {} }
local armed: string? = nil
local armedAt = 0
local oddsFor: string? = nil -- (stallTrim) the slot whose odds list shows over the grid
local buyListeners: { (slot: string) -> () } = {}
-- (marketKeep) the grid as it was last drawn: nil after the odds list, the three tiles or a shut switch drew instead
type Kept = {
	base: string, -- what every card was drawn for (gridKey)
	top: Frame,
	label: TextLabel, -- the countdown
	scroll: ScrollingFrame,
	inside: Frame, -- holds the cards
	more: () -> (), -- checks the "more below" mark again
	cards: { [string]: { key: string, card: Instance } }, -- by slot
}
local kept: Kept? = nil

-- (marketInfo) Whether the odds sit behind the top line's one button, not on each card.
local function infoOn(): boolean
	return LiveFlags.isOn(INFO_FLAG)
end

-- The tiles with an odds list: the crates in stock.
local function randomTiles(): { Tile }
	local out: { Tile } = {}
	for _, t in state.tiles do
		if t.odds and #t.odds > 0 then
			table.insert(out, t)
		end
	end
	return out
end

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
	icon(pic, if roomy() then math.min(ROOM_COIN, s.button - 14) else s.button - 14, b, 1)
	if text ~= "" then
		-- (marketRoom) the player's larger text grows a price only as far as its place on the card holds
		words(text, if roomy() then Kit.fitWide(text, s.text, ROOM_WORDS) else s.text, b, 2)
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
	if t.free then
		-- (marketFree) nothing is paid, so one tap takes it; a gift and FREE on the green of every claim
		local gift = picButton("Free", GIFT_ICON, t.priceText, s, card, GREEN_TOP, GREEN_BOTTOM)
		gift.LayoutOrder = order
		gift:SetAttribute("Says", `Take {t.say}, free`)
		gift.Activated:Connect(function()
			if BuyGuard.take(`stallBuy:{t.slot}`) then
				for _, fn in buyListeners do
					task.spawn(fn, t.slot)
				end
			end
		end)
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
	label.Size = UDim2.new(1, -8, 0, lines * (size + 2))
	Kit.shrinkToFit(label, size)
	SmallFit.keep(label, size) -- a long line goes under the text floor rather than lose its last words (issue 4861)
	label.Text = text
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
	if select(2, Kit.screenScale()) then
		Kit.keepSmall(label, math.max(size, Kit.MIN_TEXT)) -- (bigTextTrue, issue 4512) on the picture's corner
	end
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, height)
	local holder: GuiObject = pill
	if tap then
		-- (marketRoom) a phone's card gives it no more than the least tap, so its words keep off the card's edge
		local least = if roomy() and select(2, Kit.screenScale()) then ROOM_TAP else MIN_TAP
		local reach = math.ceil(least / scale)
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

-- (stallTrim) A trimmed card's empty white card.
local function trimCard(
	t: Tile,
	parent: Instance,
	order: number,
	width: number,
	height: number
): Frame
	local card = box(`Slot_{t.slot}`, parent)
	card.LayoutOrder = order
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.WHITE
	card.Size = UDim2.fromOffset(width, height)
	card:SetAttribute("Says", `{t.say}. {t.short or ""}`)
	Kit.corner(card, UDim.new(0, 18))
	Kit.stroke(card, 3)
	Kit.rim(card, t.rarity, Kit.INK)
	return card
end

-- (stallTrim) Its picture with the count badge, `badgeRight` design px past the picture's right edge.
local function trimPicture(t: Tile, s: Sizes, card: Frame, badgeRight: number): Frame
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
		badge.Position = UDim2.new(1, badgeRight, 0, -4)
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
	return pic
end

-- (stallTrim) Dark words on a cream pill, no white outline.
local function darkWords(pill: GuiObject)
	local words = pill:FindFirstChild("Words", true)
	if words and words:IsA("TextLabel") then
		local label = words :: TextLabel
		label.TextColor3 = Kit.INK
		local edge = label:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if edge then
			edge.Enabled = false
		end
	end
end

-- (stallTrim) A random item's Odds button (none with marketInfo), or a kit's "% off!", in `parent`'s top left corner;
-- nil for neither.
local function trimPill(t: Tile, s: Sizes, parent: Frame, leftRoom: number): GuiObject?
	local odds = t.odds
	local off = t.off
	if odds and #odds > 0 then
		if infoOn() then
			return nil
		end
		local slot = t.slot
		local button = cornerPill(
			parent,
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
		darkWords(button)
		return button
	elseif off then
		local chip = cornerPill(parent, "Off", off, nil, s.trimLine, Kit.GAIN_STRONG, leftRoom, nil)
		chip:SetAttribute("Says", `{off} against the Shop`)
		return chip
	end
	return nil
end

-- (stallTrim) The trimmed card: picture (its count, and its Odds button or "% off!"), name, one short line, price.
local function trimTile(t: Tile, s: Sizes, parent: Instance, order: number, height: number)
	local room = roomy()
	local card = trimCard(t, parent, order, s.tileWidth, height)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, if room then ROOM_UNDER else 8)
	pad.Parent = card
	local list = row(card, false, 4)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	local leftRoom = math.floor((s.tileWidth - s.gridPic) / 2)
	local pic = trimPicture(t, s, card, if room then math.max(10, leftRoom - 8) else 10)
	trimPill(t, s, pic, leftRoom)
	smallWords(t.name or t.say, s.trimName, 1, card, 2, "Name")
	smallWords(t.short or "", s.trimLine, 1, card, 3, "Does")
	if room then
		local over = box("Over", card)
		over.LayoutOrder = 4
		over.Size = UDim2.fromOffset(1, ROOM_OVER)
	end
	buyButton(t, priceSizes(s), card, 5)
end

-- (marketRoom) A line's height on a phone's card: Roblox draws no word under the text floor.
local function sideLine(size: number): number
	return math.max(size, SIDE_TEXT) + 2
end

-- (marketRoom) Words at the left of a phone's card, `width` wide and never wider (they would reach the price): a line
-- too long for it takes a second when `wrap`, else shrinks.
local function sideWords(
	text: string,
	size: number,
	width: number,
	wrap: boolean,
	parent: Instance,
	order: number,
	name: string
)
	local label = smallWords(text, size, 1, parent, order, name)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextXAlignment = Enum.TextXAlignment.Left
	local drawn = math.max(size, SIDE_TEXT)
	local wide = TextService:GetTextSize(text, drawn, Kit.FONT, Vector2.new(10000, 1000)).X
	local two = wrap and wide * SIDE_SLACK > width
	label.Size = UDim2.fromOffset(width, sideLine(size) * (if two then 2 else 1))
end

-- (marketRoom) A phone's card, on its side: the picture, then the words with the Odds button or "% off!" under them,
-- then the price at the right.
local function wideTile(t: Tile, s: Sizes, parent: Instance, order: number, height: number)
	local card = trimCard(t, parent, order, s.tileWidth, height)
	local pic = trimPicture(t, s, card, 6)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, WIDE_PAD, 0.5, 0)
	local textAt = WIDE_PAD + s.gridPic + 12
	local wordsWide = s.tileWidth - textAt - WIDE_PRICE - WIDE_PAD
	local column = box("Text", card)
	column.Position = UDim2.fromOffset(textAt, 0)
	column.Size = UDim2.new(0, wordsWide, 1, 0)
	local list = row(column, false, 2)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	sideWords(t.name or t.say, s.trimName, wordsWide, false, column, 1, "Name")
	local odds = t.odds
	local oneLine = odds ~= nil and #odds > 0 and not infoOn() -- the Odds button's tap area takes the second line's room
	sideWords(t.short or "", s.trimLine, wordsWide, not oneLine, column, 2, "Does")
	local pill = trimPill(t, s, column, 0)
	if pill then
		pill.LayoutOrder = 3
	end
	local price = box("PriceRoom", card)
	price.AnchorPoint = Vector2.new(1, 0)
	price.Position = UDim2.new(1, -WIDE_PAD, 0, 0)
	price.Size = UDim2.new(0, WIDE_PRICE, 1, 0)
	row(price, true, 0).HorizontalAlignment = Enum.HorizontalAlignment.Right
	buyButton(t, priceSizes(s), price, 1)
end

-- (marketInfo) The odds list's tabs, one for each crate in stock: its picture and name, the one shown in gold.
local function crateTabs(crates: { Tile }, shown: Tile, s: Sizes, head: Frame, left: number)
	local gap = 10
	local share = 1 / #crates
	for index, t in crates do
		local on = t.slot == shown.slot
		local tab = Window.button(
			`Tab_{t.slot}`,
			"",
			head,
			if on then GOLD_TOP else Kit.WHITE,
			if on then GOLD_BOTTOM else Kit.CREAM
		)
		-- the room right of Back in equal parts, a gap before each
		tab.Position =
			UDim2.new(share * (index - 1), left - math.floor(left * share * (index - 1)), 0, 0)
		tab.Size = UDim2.new(share, -math.ceil(left * share) - gap, 0, s.button)
		tab:SetAttribute("Says", `{t.name or t.say}: prizes and chances`)
		local side = s.button - 14
		local pic = box("Pic", tab)
		pic.Position = UDim2.new(0, 8, 0.5, -math.floor(side / 2))
		pic.Size = UDim2.fromOffset(side, side)
		if t.icon then
			Icons.draw(t.icon, pic)
		end
		local label = Instance.new("TextLabel")
		label.Name = "Words"
		label.BackgroundTransparency = 1
		label.Font = Kit.FONT
		label.TextColor3 = Kit.INK
		label.Text = t.name or t.say
		label.Position = UDim2.fromOffset(side + 12, 0)
		label.Size = UDim2.new(1, -(side + 20), 1, 0)
		label.Parent = tab
		Kit.shrinkToFit(label, s.trimName)
		tab.Activated:Connect(function()
			oddsFor = t.slot
			StallCard.refresh()
		end)
	end
end

-- (stallTrim) The odds list over the grid: a title with Back, then a row per prize, dark words on white.
-- `columns` across; `rowHeight` tall each.
local function oddsSheet(
	t: Tile,
	s: Sizes,
	holder: Instance,
	height: number,
	columns: number,
	rowHeight: number
)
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
	local crates = if infoOn() then randomTiles() else {}
	if #crates > 1 then
		crateTabs(crates, t, s, head, math.max(s.button * 2, 96) + 12)
	else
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
	end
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
	local rows: { OddRow } = t.odds or {}
	local lines = math.ceil(#rows / columns)
	local scrolls = lines * (rowHeight + 6) + 2 > height - s.button - 8
	local inside = box("Inside", scroll)
	inside.AutomaticSize = Enum.AutomaticSize.Y
	inside.Size = UDim2.new(1, if scrolls and roomy() then -MARK_ROOM else -12, 0, 0)
	local edge = Instance.new("UIPadding")
	-- room for each row's rim inside the list's clip (UI gate strokeclip)
	edge.PaddingLeft, edge.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)
	edge.PaddingTop, edge.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	edge.Parent = inside
	if columns > 1 then
		local grid = Instance.new("UIGridLayout")
		grid.CellPadding = UDim2.fromOffset(10, 6)
		grid.CellSize =
			UDim2.new(1 / columns, -math.ceil(10 * (columns - 1) / columns), 0, rowHeight)
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = inside
	else
		row(inside, false, 6).VerticalAlignment = Enum.VerticalAlignment.Top
	end
	local says: { string } = {}
	for index, odd in rows do
		local line = box(`Row{index}`, inside)
		line.LayoutOrder = index
		line.BackgroundTransparency = 0
		line.BackgroundColor3 = Kit.WHITE
		line.Size = UDim2.new(1, 0, 0, rowHeight)
		Kit.corner(line, UDim.new(0, 12))
		local rim: Color3? = if odd.rarity then Kit.RARITY[odd.rarity] else nil
		Kit.stroke(line, 2).Color = rim or Kit.LINE_STRONG
		local pic = box("Pic", line)
		pic.Position = UDim2.fromOffset(6, 4)
		pic.Size = UDim2.fromOffset(rowHeight - 8, rowHeight - 8)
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
		name.Position = UDim2.fromOffset(rowHeight + 6, 0)
		name.Size = UDim2.new(1, -(rowHeight + 6) - 90, 1, 0)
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
	if roomy() then
		return 8
			+ s.gridPic
			+ (s.trimName + 2)
			+ (s.trimLine + 2)
			+ ROOM_OVER
			+ priceSizes(s).button
			+ 4 * 4
			+ ROOM_UNDER
	end
	return 16 + s.gridPic + (s.trimName + 2) + (s.trimLine + 2) + s.button + 3 * 4
end

-- (marketRoom) A phone's card: the words over the Odds button's tap area.
local function wideHeightOf(s: Sizes): number
	-- (marketInfo) no card holds a button there: only a kit's "% off!" pill
	local tap = if infoOn() then s.trimLine + 10 else math.ceil(ROOM_TAP / Kit.screenScale())
	return math.max(
		s.gridPic + 2 * WIDE_PAD,
		sideLine(s.trimName) + sideLine(s.trimLine) + 2 * 2 + tap + 6
	)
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

-- (marketRoom) The top bar's height in design px.
local function topBar(): number
	return math.ceil(GuiService:GetGuiInset().Y / Kit.screenScale())
end

-- (marketKeep) Whether slot `t`'s price stands as its sure button now.
local function armedNow(t: Tile): boolean
	return armed == t.slot and os.clock() - armedAt < ARM_SECONDS
end

-- (marketBright, issue 5204; Derek 2026-12-29: "change the coloring of market menu so its better contrast also
-- instead of all light coloring") a card's strong colour says what it is: a pet its rarity, a random crate orange, a
-- kit blue, the rest teal.
local BRIGHT_FLAG = "marketBright"
local function brighten(t: Tile, card: Instance?)
	if card == nil or not card:IsA("Frame") then
		return
	end
	local rarity: Color3? = if t.rarity then Kit.RARITY[t.rarity] else nil
	local face = BrightRow.TEAL
	if rarity then
		face = BrightRow.of(rarity)
	elseif (t.odds and #t.odds > 0) or t.crate or t.pool then
		face = BrightRow.ORANGE
	elseif t.off then
		face = BrightRow.BLUE
	end
	BrightRow.paint(card :: Frame, face)
	BrightRow.words(card)
end

-- (marketKeep) Everything one card shows: two tiles with one key draw the same card. It reads every field of the tile,
-- so a field added later cannot be missed.
local function tileKey(t: Tile): string
	local parts: { string } = { `sure={armedNow(t)}` }
	for field, value in t :: any do
		if field == "afford" and (t.done or t.free) then
			continue -- no price on the card: coins change nothing
		elseif field == "odds" then
			table.insert(parts, `odds={#value > 0}`) -- the card carries only the button; the list is drawn on its tap
		elseif type(value) == "table" then
			for index, odd in value :: { Odd } do
				table.insert(parts, `{field}{index}={odd.icon},{odd.text},{odd.say}`)
			end
		else
			table.insert(parts, `{field}={value}`)
		end
	end
	table.sort(parts)
	return table.concat(parts, "|")
end

-- (marketKeep) Everything all the cards share: the kind of card, the sizes, the player's text size and the switches
-- the drawing reads.
local function gridKey(s: Sizes, kind: string, cardHeight: number, height: number): string
	local parts: { string } = {
		kind,
		tostring(cardHeight),
		tostring(height),
		tostring((Kit.screenScale())),
		tostring(Comfort.textScale()),
		tostring(roomy()),
		tostring(SureButton.isOn()),
		tostring(LiveFlags.isOn(BRIGHT_FLAG)),
		tostring(infoOn() and #randomTiles() > 0),
		tostring((ShortLook.face(GREY_TOP, GREY_BOTTOM))),
	}
	local sizes: { string } = {}
	for name, size in s :: any do
		table.insert(sizes, `{name}={size}`)
	end
	table.sort(sizes)
	table.insert(parts, table.concat(sizes, ","))
	return table.concat(parts, "|")
end

-- (marketKeep) Draws the cards that are new or changed, takes away the ones no longer sold and leaves the rest.
local function keepCards(k: Kept, draw: (t: Tile, index: number) -> ())
	local now: { [string]: boolean } = {}
	for index, t in state.tiles do
		now[t.slot] = true
		local key = tileKey(t)
		local had = k.cards[t.slot]
		if had and had.key == key and had.card.Parent == k.inside then
			local card = had.card :: GuiObject
			if card.LayoutOrder ~= index then
				card.LayoutOrder = index
			end
			continue
		end
		if had then
			had.card:Destroy()
		end
		draw(t, index)
		local card = k.inside:FindFirstChild(`Slot_{t.slot}`)
		if card then
			k.cards[t.slot] = { key = key, card = card }
		end
	end
	for slot, had in k.cards do
		if not now[slot] then
			had.card:Destroy()
			k.cards[slot] = nil
		end
	end
end

-- Takes the last drawing away, before a whole new one.
local function clearHolder(holder: Frame, s: Sizes)
	kept = nil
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
end

local function refreshGrid(
	holder: Frame,
	s: Sizes,
	width: number,
	screenHeight: number,
	short: boolean
)
	local trim = state.trim == true
	local crates = if trim and infoOn() then randomTiles() else {}
	if #crates > 0 then
		-- (marketInfo) the button's tap area is taller than a phone's line: with the window's edge room it fits
		s.top = math.max(s.top, Kit.tapSize(0) - 2 * s.pad)
	end
	local shown: Tile? = nil
	if trim and oddsFor then
		for _, t in state.tiles do
			if t.slot == oddsFor and t.odds and #t.odds > 0 then
				shown = t
			end
		end
	end
	local wide = trim and short and roomy()
	local columns = if wide
		then math.clamp(
			math.floor((gridInner(s, width) + s.gap) / (WIDE_TILE + s.gap)),
			1,
			WIDE_COLUMNS
		)
		else columnsIn(s, width)
	s.tileWidth = math.floor((gridInner(s, width) - (columns - 1) * s.gap) / columns)
	if not wide then
		s.tileWidth = math.max(leastTile(), s.tileWidth)
	end
	s.gridPic = if wide then 84 else math.min(s.gridPic, s.tileWidth - 24)
	local cardHeight = if wide
		then wideHeightOf(s)
		elseif trim then trimHeightOf(s)
		else gridHeightOf(s)
	local rows = math.max(1, math.ceil(#state.tiles / columns))
	local whole = rows * cardHeight + (rows - 1) * s.gap + 12
	local room = screenHeight
		- (if wide
			then topBar() + WIDE_WINDOW_ROOM + LIST_GAP
			elseif short then GRID_ROOM_SHORT
			else GRID_ROOM)
		- s.band
		- s.top
		- 2 * s.pad
	local height = whole
	if whole > room then
		-- as much as the screen holds, one row at least: the rest scrolls, with the "more below" mark
		local one = cardHeight + 12
		height = if room >= one + math.floor(cardHeight * PEEK) then room else one
	end
	local keep = LiveFlags.isOn(KEEP_FLAG)
	local base = ""
	local function drawCard(t: Tile, index: number, parent: Instance)
		if wide then
			wideTile(t, s, parent, index, cardHeight)
		elseif trim then
			trimTile(t, s, parent, index, cardHeight)
		else
			gridTile(t, s, parent, index, cardHeight)
		end
		if LiveFlags.isOn(BRIGHT_FLAG) then
			brighten(t, parent:FindFirstChild(`Slot_{t.slot}`))
		end
	end
	if keep and shown == nil then
		local kind = if wide then "wide" elseif trim then "trim" else "grid"
		base = gridKey(s, kind, cardHeight, height)
		local k = kept
		if
			k
			and k.base == base
			and k.top:IsDescendantOf(holder)
			and k.inside.Parent == k.scroll
		then
			oddsFor = nil
			nextLabel = k.label
			if k.label.Text ~= state.next then
				k.label.Text = state.next
				k.top:SetAttribute("Says", state.next)
			end
			keepCards(k, function(t: Tile, index: number)
				drawCard(t, index, k.inside)
			end)
			task.defer(k.more)
			return
		end
	end
	clearHolder(holder, s)
	local line = box("TopLine", holder)
	TextRoom.hold(line) -- (bigTextTrue, issue 4512) the shop's own line over the cards: the cards need the room
	line.LayoutOrder = 1
	line.Size = UDim2.new(1, 0, 0, s.top)
	local top = box("Next", line)
	top.Size = UDim2.fromScale(1, 1)
	row(top, true, 8)
	icon(CLOCK_ICON, s.icon, top, 1)
	local nextWords = words(state.next, s.text, top, 2)
	nextWords.AutomaticSize = Enum.AutomaticSize.X
	nextWords.Size = UDim2.fromScale(0, 1)
	nextLabel = nextWords
	if #crates > 0 and shown == nil then
		local first = crates[1].slot
		local info = cornerPill(
			line,
			"InfoButton",
			INFO_WORDS,
			INFO_ICON,
			s.trimLine,
			Kit.CREAM,
			0,
			function()
				oddsFor = first
				StallCard.refresh()
			end
		)
		darkWords(info)
		info.AnchorPoint = Vector2.new(1, 0.5)
		-- on a phone its tap area reaches up beside the window's X, so it stands left of it
		local aside = if short then Kit.tapSize(0) else 0
		info.Position = UDim2.new(1, -(GRID_SIDE + aside), 0.5, 0)
		info:SetAttribute("Says", `{INFO_WORDS}: every prize and its chance`)
	end
	top:SetAttribute("Says", state.next)
	if shown and wide then
		-- a phone: two prizes across over the whole card, the countdown's line too; the rows grow into the room
		line:Destroy()
		nextLabel = nil
		local lines = math.ceil(#(shown.odds or {}) / columns)
		local most = height + s.top + LIST_GAP
		local each = math.floor((most - s.button - 8 - 10) / lines) - 6
		local rowHeight = math.clamp(each, s.oddsRow, ODDS_ROW_MOST)
		local need = s.button + 8 + lines * (rowHeight + 6) + 10
		oddsSheet(shown, s, holder, math.min(need, most), columns, rowHeight)
		return
	end
	if shown then
		-- as tall as its rows need (no empty band under a short list), at most the screen's room: the rest scrolls
		local prizes = #(shown.odds or {})
		local need = s.button + 8 + prizes * (s.oddsRow + 6) + 10
		local tall = math.max(math.min(need, room), s.button + 8 + s.oddsRow + 12)
		oddsSheet(shown, s, holder, tall, 1, s.oddsRow)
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
	if keep then
		local k: Kept = {
			base = base,
			top = top,
			label = nextWords,
			scroll = scroll,
			inside = inside,
			more = more,
			cards = {},
		}
		kept = k
		keepCards(k, function(t: Tile, index: number)
			drawCard(t, index, inside)
		end)
	else
		for index, t in state.tiles do
			drawCard(t, index, inside)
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
		local wanted = Window.wide(if short then s.width else s.width + 80, w)
		local width: number
		if short and state.trim and roomy() then
			width = Window.phoneWidth(w, math.min(wanted, screen - SCREEN_MARGIN)) -- the phone's whole width
			if tiny then
				s.band = math.min(s.band, Window.TINY_BAND)
			end
		else
			width = gridWidth(s, wanted, screen - SCREEN_MARGIN, short)
		end
		Window.fit(w, width, s.band, s.title, s.badge)
		refreshGrid(holder, s, width, screenHeight, short)
		return
	end
	local width = math.min(Window.wide(s.width, w), screen - SCREEN_MARGIN)
	-- three tiles always fit across: narrower tiles on a narrow screen
	s.tileWidth = math.min(s.tileWidth, math.floor((width - 2 * s.pad - 2 * s.gap) / 3))
	s.pic = math.min(s.pic, s.tileWidth - 16)
	Window.fit(w, width, s.band, s.title, s.badge)
	clearHolder(holder, s)
	local top = box("Next", holder)
	TextRoom.hold(top) -- (bigTextTrue, issue 4512) the shop's own line over the cards: the cards need the room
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
		local k = kept
		if k and w.layer.Visible then
			k.scroll.CanvasPosition = Vector2.zero -- (marketKeep) every open starts at the first card
		end
		StallCard.refresh()
	end)
	local holder = box("Stall", w.body)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.Parent = holder
	row(holder, false, LIST_GAP)
	content = holder
	Window.onTextSize(w.layer, StallCard.refresh)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(StallCard.refresh)
	end
	return w.layer
end

return StallCard
