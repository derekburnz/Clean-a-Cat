--!strict
-- EventBoothWindow: the Event Booth's window for Winter Bells (BellViewRules.WINDOW, switch christmasEvent, issue
-- 2051, Design-Agent's christmas-bells spec). Opened only by a tap on the HUD's bell pill (HUD/BellPill), the event
-- chip; nothing opens it by itself. Pictures first, from top to bottom:
--   the day row:  the daily gift (a gift and "+50" with a bell; a tick once taken), the player's bells, and a
--                 calendar with "Ends Jan 3" (no countdown, no hurry words)
--   the present:  while a day 7, 14 or 21 present waits, the three items it may be; a tap on one's gift takes it
--   the shop:     every item as a picture with its buff (a picture and "+2%") and its price in bells. A first tap on
--                 the price turns it into a green tick, a second buys (a child never buys by one stray tap); an owned
--                 item shows a tick and no button. Bells only: nothing here costs Robux and nothing is random.
--
--   EventBoothWindow.build(root)     makes the window once and returns its layer
--   EventBoothWindow.set(state)      the State below
--   EventBoothWindow.onGift(fn)      fn() on the gift
--   EventBoothWindow.onBuy(fn)       fn(id) on a confirmed buy
--   EventBoothWindow.onPresent(fn)   fn(id) on a present's pick
--   EventBoothWindow.arm(id)         shows a price as tapped once (the UI gate's scene)
--   EventBoothWindow.setAdvent(shown, ready)  (switch advent, issue 2178) the advent calendar's button in the day row,
--                                    with a glowing rim while today's door waits; onAdvent(fn) gets fn() on a tap
--   EventBoothWindow.setGacha(on)    (eventGacha, issue 2194) the Snow Globe button takes the shop's place
--   EventBoothWindow.onGlobe(fn)     fn() on the Snow Globe button
--   (snowCrate, issue 2674) the Snow Crate row above the shop: the crate, "Epic+ 12%", the crates bought this event
--   as crate pictures (bought ones ticked), the round odds button and the price. The price takes two taps like an
--   item's; the odds button opens the crate window on the Snow Crate with every pet's chance. Shown with the
--   switch on and the snow globes too (the shop or the globe button follows it).
--   EventBoothWindow.onSnowBuy(fn)   fn() on a confirmed Snow Crate buy
--   EventBoothWindow.onSnowOdds(fn)  fn() on its odds button
--   (eventClear, issue 3587) clearRefresh: the end date top left and the bells top right, then one titled card per
--   offer (Snow Globe first with an Open button, the daily gift, the Snow Crate with Odds and Buy), worded buttons.
--   (boothKeep, issue 3897) with the clear layout the cards are built while the window is shut and the event runs, kept
--   between opens, and only a card whose contents changed is built again (part); its pictures stay ready to draw.
--   (topScrolls, issue 4591) on a phone the top line is the list's first row and scrolls away (UI/TopScroll).
-- UI never fires remotes: BellController does.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellViewRules = require(Shared:WaitForChild("BellViewRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))

local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local DeviceWords = require(script.Parent:WaitForChild("DeviceWords"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local RoomFill = require(script.Parent:WaitForChild("RoomFill"))
local ShortLook = require(script.Parent:WaitForChild("ShortLook"))
local SureButton = require(script.Parent:WaitForChild("SureButton"))
local TextRoom = require(script.Parent:WaitForChild("TextRoom"))
local TopScroll = require(script.Parent:WaitForChild("TopScroll"))
local Window = require(script.Parent:WaitForChild("Window"))

local EventBoothWindow = {}

EventBoothWindow.WINDOW = BellViewRules.WINDOW

export type State = {
	bells: string, -- "1,240"
	gift: boolean, -- today's gift waits
	rows: { BellViewRules.Row },
	presents: { BellViewRules.Row },
	snow: BellViewRules.SnowRow?, -- (snowCrate) nil hides the row
}

local GLOBE_GIFT_FLAG = "globeGift" -- (issue 3752) the red "!" on the Snow Globe's Open while a free roll waits
local ALERT_RED = Color3.fromHex("E83A3A") -- the tabs' red "!" (WindowTabs)
local CLEAR_FLAG = "eventClear" -- (issue 3587) the clear layout: clearRefresh below
local REWARDS_ONE = "rewardsOne" -- (issue 3529) the advent calendar is a Rewards tab: no second way in here
local KEEP_FLAG = "boothKeep" -- (issue 3897) the cards built before the open and kept: keepOn, part
local SNOW_ID = "SnowCrate" -- the row's armed id, apart from every item id
local CREAM_TOP, CREAM_BOTTOM = Color3.fromHex("FFFDF6"), Color3.fromHex("FFF0C9")
local SNOW_FILL = Color3.fromHex("EEF8FF")
local HOLDER_GAP = 10 -- design px between the top line and the list
local TOP_EDGE = 4 -- design px over the top line inside the list, for the bells chip's outline
local SNOW_EDGE = 6 -- design px kept clear round the Snow Crate card inside the scroll

local SCREEN_MARGIN = 64
local MIN_TAP = 48 -- real px: the 44 px floor and a little for a window that has to shrink
local ARM_SECONDS = 4 -- a price tapped once stays a tick this long
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("8BE38F"), Color3.fromHex("43B54A")
local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFE38A"), Color3.fromHex("FFC94D")
local GREY_TOP, GREY_BOTTOM = Color3.fromHex("E6E1EA"), Color3.fromHex("C9C2D0")
local RED_TOP, RED_BOTTOM = Color3.fromHex("FF8A7A"), Color3.fromHex("E8463A")
local TILE_FILL = Color3.fromHex("FFFFFF")
local PET_FILL = Color3.fromHex("F3E3FF") -- Jingle is an Epic pet: a lilac tile
local PRESENT_FILL = Color3.fromHex("FFF1C2")

local SIZES = {
	full = {
		width = 760,
		band = 72,
		title = 34,
		badge = 96,
		pad = 16,
		day = 76, -- the day row's height
		text = 26,
		small = 22,
		icon = 40,
		tile = Vector2.new(160, 214),
		pic = 104,
		button = 52,
		shop = 400, -- the shop's scroll height
		gap = 12,
	},
	short = {
		width = 700,
		band = 56,
		title = 28,
		badge = 80,
		pad = 8,
		day = 60,
		text = 22,
		small = 19,
		icon = 28,
		tile = Vector2.new(128, 176),
		pic = 64,
		button = 48,
		shop = 184, -- one row of tiles, the rest a scroll away
		gap = 8,
	},
}
type Sizes = typeof(SIZES.full)

local window: Window.Window? = nil
local content: Frame? = nil
local state: State = { bells = "0", gift = false, rows = {}, presents = {} }
local armed: string? = nil
local armedAt = 0
local giftListeners: { () -> () } = {}
local buyListeners: { (id: string) -> () } = {}
local presentListeners: { (id: string) -> () } = {}
local adventListeners: { () -> () } = {}
local advent = { shown = false, ready = false }
local gachaOn = false
local globeFree = 0 -- (globeGift, issue 3752) free Snow Globe rolls waiting
local globeListeners: { () -> () } = {}
local snowBuyListeners: { () -> () } = {}
local snowOddsListeners: { () -> () } = {}

-- (boothKeep) what is drawn now: the whole drawing's key, and each kept piece with the key of all it shows
local drawnKey: string? = nil
local parts: { [string]: { key: string, gui: GuiObject? } } = {}
local shutDraw = false -- a draw of the shut window waits for the end of this step
local warmLayer: ScreenGui? = nil
local warmKey = ""

local function fire(list: { any }, ...: any)
	for _, fn in list do
		task.spawn(fn, ...)
	end
end

local function box(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function row(
	parent: Instance,
	horizontal: boolean,
	gap: number,
	centre: boolean?
): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = if horizontal
		then Enum.FillDirection.Horizontal
		else Enum.FillDirection.Vertical
	layout.HorizontalAlignment = if centre
		then Enum.HorizontalAlignment.Center
		else Enum.HorizontalAlignment.Left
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

-- A chunky button holding a picture and a few words or a number, `height` tall and as wide as its contents.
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
	b.Size = UDim2.fromOffset(s.button, s.button) -- never narrower than tall, so a picture alone is a full tap
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 12)
	pad.Parent = b
	row(b, true, 6, true)
	icon(pic, s.button - 14, b, 1)
	if text ~= "" then
		words(text, s.text, b, 2)
	end
	return b
end

-- (giftGreen, issue 3750) The daily gift button's face: green for a free gift, red with the switch off ("don't show
-- the take 50 as daily gift from winter event as red it looks bad green if its smth good", Derek 2026-12-21).
local function giftTop(): Color3
	return if LiveFlags.isOn("giftGreen") then GREEN_TOP else RED_TOP
end
local function giftBottom(): Color3
	return if LiveFlags.isOn("giftGreen") then GREEN_BOTTOM else RED_BOTTOM
end

-- (shortRed, issue 3372) The face of a price the player cannot afford yet: this window's grey, or the clear red.
local function shortTop(): Color3
	return (ShortLook.face(GREY_TOP, GREY_BOTTOM))
end
local function shortBottom(): Color3
	return (select(2, ShortLook.face(GREY_TOP, GREY_BOTTOM)))
end

-- The button a price turns into after its first tap. Switch sureClean (issue 3283): a white tick badge and one
-- short word in place of the green tick picture on the green button (UI/SureButton).
local function sureButton(
	kind: "buy" | "roll",
	s: Sizes,
	parent: Instance,
	room: number?
): TextButton
	local b = picButton(
		"Sure",
		BellViewRules.OWNED_ICON,
		SureButton.word(kind),
		s,
		parent,
		GREEN_TOP,
		GREEN_BOTTOM
	)
	if SureButton.isOn() then
		SureButton.dress(b, room)
	end
	return b
end

local function card(name: string, parent: Instance, fill: Color3, order: number): Frame
	local f = box(name, parent)
	f.LayoutOrder = order
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = fill
	Kit.corner(f, UDim.new(0, 18))
	Kit.stroke(f, 3)
	return f
end

local function buffChip(r: BellViewRules.Row, s: Sizes, parent: Instance, order: number)
	local chip = box("Buff", parent)
	chip.LayoutOrder = order
	chip.AutomaticSize = Enum.AutomaticSize.X
	chip.Size = UDim2.fromOffset(0, s.icon)
	row(chip, true, 4, true)
	local buffIcon, buffText = r.buffIcon, r.buffText
	if buffIcon and buffText then
		icon(buffIcon, s.icon, chip, 1)
		local label = words(buffText, s.small, chip, 2)
		label.TextColor3 = Kit.GAIN_STRONG
		local room = Instance.new("UIPadding") -- the words' outline and side bearings stay inside the chip
		room.PaddingLeft, room.PaddingRight = UDim.new(0, 3), UDim.new(0, 4)
		room.Parent = label
		label.TextStrokeTransparency = 1
		local edge = label:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if edge then
			edge.Color = Kit.WHITE
		end
	else
		-- Jingle: its perk is an Epic crate pet's, so the tile shows the pet's star instead of a number
		icon("Star", s.icon, chip, 1)
	end
	chip:SetAttribute("Says", if r.buffText then `{r.buffText} {r.say}` else r.say)
end

-- One shop or present tile: the picture, the buff, then the price button, a tick when owned, or the present's gift.
local function tile(
	r: BellViewRules.Row,
	s: Sizes,
	parent: Instance,
	order: number,
	present: boolean
)
	local fill = if present then PRESENT_FILL elseif r.pet then PET_FILL else TILE_FILL
	local t = card(`Item_{r.id}`, parent, fill, order)
	t.Size = UDim2.fromOffset(s.tile.X, s.tile.Y)
	t:SetAttribute("Says", r.say)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = t
	local list = row(t, false, 4, true)
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	icon(r.icon, s.pic, t, 1)
	buffChip(r, s, t, 2)
	if r.owned then
		icon(BellViewRules.OWNED_ICON, s.button - 8, t, 3)
		return
	end
	if present then
		local b = picButton("Take", BellViewRules.PRESENT_ICON, "", s, t, GREEN_TOP, GREEN_BOTTOM)
		b.LayoutOrder = 3
		b:SetAttribute("Says", `Take {r.say}`)
		b.Activated:Connect(function()
			if BuyGuard.take(`bellPresent:{r.id}`) then
				fire(presentListeners, r.id)
			end
		end)
		return
	end
	local sure = armed == r.id and os.clock() - armedAt < ARM_SECONDS
	local b: TextButton
	if sure then
		b = sureButton("buy", s, t, s.tile.X)
		b:SetAttribute("Says", `Buy {r.say} for {r.priceText} bells`)
	else
		b = picButton(
			"Price",
			BellViewRules.BELL_ICON,
			r.priceText,
			s,
			t,
			if r.afford then GOLD_TOP else shortTop(),
			if r.afford then GOLD_BOTTOM else shortBottom()
		)
		b:SetAttribute("Says", `{r.priceText} bells`)
	end
	b.LayoutOrder = 3
	b.Activated:Connect(function()
		if not r.afford then
			return -- grey: not enough bells yet; the price stays as it is
		end
		if armed == r.id and os.clock() - armedAt < ARM_SECONDS then
			armed = nil
			if BuyGuard.take(`bellBuy:{r.id}`) then
				fire(buyListeners, r.id)
			end
		else
			armed, armedAt = r.id, os.clock()
			local mine = r.id
			task.delay(ARM_SECONDS, function()
				if armed == mine then
					armed = nil
					EventBoothWindow.refresh()
				end
			end)
		end
		EventBoothWindow.refresh()
	end)
end

-- The day row: the gift, the bells and the end date.
local function dayRow(s: Sizes, parent: Instance)
	local r = box("Day", parent)
	r.LayoutOrder = 1
	r.Size = UDim2.new(1, 0, 0, s.day)
	row(r, true, s.gap * 2, true)
	local gift: TextButton
	if state.gift then
		gift = picButton(
			"Gift",
			BellViewRules.GIFT_ICON,
			`+{ChristmasRules.GIFT}`,
			s,
			r,
			giftTop(),
			giftBottom()
		)
		icon(BellViewRules.BELL_ICON, s.button - 18, gift, 3)
		gift:SetAttribute("Says", `Take today's gift of {ChristmasRules.GIFT} bells`)
		gift.Activated:Connect(function()
			if state.gift and BuyGuard.take("bellGift") then
				fire(giftListeners)
			end
		end)
	else
		-- taken today: a gift with a tick, not a button; tomorrow brings the next
		gift = picButton("GiftTaken", BellViewRules.GIFT_ICON, "", s, r, GREY_TOP, GREY_BOTTOM)
		gift.Active = false
		gift.AutoButtonColor = false
		icon(BellViewRules.OWNED_ICON, s.button - 18, gift, 3)
		gift:SetAttribute("Says", "Today's gift is taken")
	end
	gift.LayoutOrder = 1
	local have = card("Have", r, Kit.WHITE, 2)
	have.AutomaticSize = Enum.AutomaticSize.X
	have.Size = UDim2.fromOffset(0, s.button)
	local havePad = Instance.new("UIPadding")
	havePad.PaddingLeft, havePad.PaddingRight = UDim.new(0, 10), UDim.new(0, 14)
	havePad.Parent = have
	row(have, true, 6, true)
	icon(BellViewRules.BELL_ICON, s.button - 12, have, 1)
	words(state.bells, s.text, have, 2)
	have:SetAttribute("Says", `{state.bells} bells`)
	local ends = box("Ends", r)
	ends.LayoutOrder = 3
	ends.AutomaticSize = Enum.AutomaticSize.X
	ends.Size = UDim2.fromOffset(0, s.button)
	row(ends, true, 6, true)
	icon(BellViewRules.CALENDAR_ICON, s.icon, ends, 1)
	words(ChristmasRules.FINISH_TEXT, s.small, ends, 2).TextColor3 = Kit.WHITE
	if advent.shown then
		-- (advent) the advent calendar: a calendar button, with a glowing rim while today's door waits
		local b = picButton("Advent", BellViewRules.CALENDAR_ICON, "", s, r, RED_TOP, RED_BOTTOM)
		b.LayoutOrder = 4
		b:SetAttribute(
			"Says",
			if advent.ready then "Advent calendar: today's door waits" else "Advent calendar"
		)
		if advent.ready then
			local glow = b:FindFirstChildOfClass("UIStroke") :: UIStroke?
			if glow then
				glow.Color = GOLD_TOP
				glow.Thickness = 6
			end
		end
		b.Activated:Connect(function()
			fire(adventListeners)
		end)
	end
end

-- (snowCrate) The Snow Crate row: picture and its Epic chance, the crates bought this event, the odds and the price.
local function snowRow(r: BellViewRules.SnowRow, s: Sizes, parent: Instance, order: number)
	local mark = math.max(s.icon - 4, 24)
	-- a holder with room round the card, so the scroll's edge never cuts the card's outline (the gate's strokeclip)
	local holder = box("SnowCrateRow", parent)
	holder.LayoutOrder = order
	holder.Size = UDim2.new(1, 0, 0, s.pic + 16 + 2 * SNOW_EDGE)
	local f = card("SnowCrate", holder, SNOW_FILL, 1)
	f.Position = UDim2.fromOffset(SNOW_EDGE, SNOW_EDGE)
	f.Size = UDim2.new(1, -2 * SNOW_EDGE, 0, s.pic + 16)
	f:SetAttribute("Says", r.say)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = f
	row(f, true, s.gap, true)
	icon(r.icon, s.pic, f, 1)
	-- the Epic chance and the crates bought, one under the other
	local mid = box("Mid", f)
	mid.LayoutOrder = 2
	mid.AutomaticSize = Enum.AutomaticSize.X
	mid.Size = UDim2.fromOffset(0, s.pic)
	row(mid, false, 4, true)
	local rare = box("Rare", mid)
	rare.LayoutOrder = 1
	rare.AutomaticSize = Enum.AutomaticSize.X
	rare.Size = UDim2.fromOffset(0, s.icon)
	row(rare, true, 4, true)
	icon("Sparkle", s.icon, rare, 1)
	local chance = words(r.rare, s.small, rare, 2)
	local room = Instance.new("UIPadding") -- the words' outline stays inside the row
	room.PaddingLeft, room.PaddingRight = UDim.new(0, 3), UDim.new(0, 6)
	room.Parent = chance
	local marks = box("Bought", mid)
	marks.LayoutOrder = 2
	marks.AutomaticSize = Enum.AutomaticSize.X
	marks.Size = UDim2.fromOffset(0, mark)
	row(marks, true, 4, true)
	marks:SetAttribute("Says", `{r.bought} of {r.max}`)
	marks.Visible = r.capped -- (snowNoCap, issue 3751) no count with no cap
	for index = 1, if r.capped then r.max else 0 do
		local m = box(`Mark{index}`, marks)
		m.LayoutOrder = index
		m.Size = UDim2.fromOffset(mark, mark)
		local bought = index <= r.bought
		Icons.draw(r.icon, m, not bought)
		if bought then
			local tick = box("Tick", m)
			tick.AnchorPoint = Vector2.new(1, 1)
			tick.Position = UDim2.fromScale(1.1, 1.1)
			tick.Size = UDim2.fromScale(0.55, 0.55)
			tick.ZIndex = 3
			Icons.draw(BellViewRules.OWNED_ICON, tick)
		end
	end
	-- the round odds button: every pet's chance before any buy
	local odds = Window.button("Odds", "", f, CREAM_TOP, CREAM_BOTTOM)
	odds.LayoutOrder = 3
	odds.Size = UDim2.fromOffset(s.button, s.button)
	Kit.corner(odds, UDim.new(0.5, 0))
	odds:SetAttribute("Says", "Snow Crate chances")
	local oddsPic = box("Pic", odds)
	oddsPic.AnchorPoint = Vector2.new(0.5, 0.5)
	oddsPic.Position = UDim2.fromScale(0.5, 0.5)
	oddsPic.Size = UDim2.fromScale(0.7, 0.7)
	Icons.draw(Icons.oddsIcon(), oddsPic)
	odds.Activated:Connect(function()
		fire(snowOddsListeners)
	end)
	if r.full then
		icon(BellViewRules.OWNED_ICON, s.button - 8, f, 4)
		return
	end
	local sure = armed == SNOW_ID and os.clock() - armedAt < ARM_SECONDS
	local b: TextButton
	if sure then
		b = sureButton("buy", s, f)
		b:SetAttribute("Says", `Buy a Snow Crate for {r.priceText} bells`)
	else
		b = picButton(
			"Price",
			BellViewRules.BELL_ICON,
			r.priceText,
			s,
			f,
			if r.afford then GOLD_TOP else shortTop(),
			if r.afford then GOLD_BOTTOM else shortBottom()
		)
		b:SetAttribute("Says", `{r.priceText} bells`)
	end
	b.LayoutOrder = 4
	b.Activated:Connect(function()
		if not r.afford then
			return
		end
		if armed == SNOW_ID and os.clock() - armedAt < ARM_SECONDS then
			armed = nil
			if BuyGuard.take("snowCrate") then
				fire(snowBuyListeners)
			end
		else
			armed, armedAt = SNOW_ID, os.clock()
			task.delay(ARM_SECONDS, function()
				if armed == SNOW_ID then
					armed = nil
					EventBoothWindow.refresh()
				end
			end)
		end
		EventBoothWindow.refresh()
	end)
end

local function grid(name: string, s: Sizes, parent: Instance, order: number): Frame
	local g = box(name, parent)
	g.LayoutOrder = order
	g.AutomaticSize = Enum.AutomaticSize.Y
	g.Size = UDim2.fromScale(1, 0)
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(s.tile.X, s.tile.Y)
	layout.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = g
	return g
end

-- (eventClear, issue 3587; Derek 2026-12-19: "its not clear what epic / the crate even is, your current balance should
-- be in corner top right not sure what +50 or the calendar buttons are for, ends date is not well placed either, and
-- most importantly the gacha globe isnt even clear your supposed to click into that") Every piece says what it is:
-- the end date at the top left and the bells at the top right, then one titled card per thing on offer (the Snow
-- Globe, the Snow Crate, the daily gift), each with its picture on the left, its name and one plain line, and worded
-- buttons on the right.
local CLEAR = {
	full = { offer = 112, line = 22 },
	short = { offer = 78, line = 19 },
}

-- Dark words on a light card: easier to read than outlined white on a pale fill.
local function ink(text: string, size: number, parent: Instance, order: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Ink"
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.Size = UDim2.fromOffset(0, 0)
	label.LayoutOrder = order
	label.Text = text
	label.TextSize = size
	Kit.minText(label)
	label.Parent = parent
	return label
end

-- A button of words alone ("Odds", "Open"), at least as wide as it is tall.
local function wordButton(
	name: string,
	text: string,
	s: Sizes,
	parent: Instance,
	top: Color3,
	bottom: Color3,
	order: number
): TextButton
	local b = Window.button(name, "", parent, top, bottom)
	b.AutomaticSize = Enum.AutomaticSize.X
	b.Size = UDim2.fromOffset(s.button, s.button)
	b.LayoutOrder = order
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	pad.Parent = b
	row(b, true, 6, true)
	words(text, s.text, b, 1)
	return b
end

-- One offer card: the picture, the name and its lines, and a right-hand box for the buttons, which it returns.
local function offerCard(
	name: string,
	s: Sizes,
	height: number,
	parent: Instance,
	order: number,
	fill: Color3,
	pic: string,
	title: string,
	lines: { string },
	lineSize: number,
	titleSize: number?
): Frame
	-- a holder with room round the card, so the scroll's edge never cuts its outline (the gate's strokeclip)
	local holder = box(`{name}Row`, parent)
	holder.LayoutOrder = order
	holder.Size = UDim2.new(1, 0, 0, height + 2 * SNOW_EDGE)
	local f = card(name, holder, fill, 1)
	f.Position = UDim2.fromOffset(SNOW_EDGE, SNOW_EDGE)
	f.Size = UDim2.new(1, -2 * SNOW_EDGE, 0, height)
	f:SetAttribute("Says", `{title}. {table.concat(lines, ". ")}`)
	local picSize = height - 16
	local p = box("Pic", f)
	p.AnchorPoint = Vector2.new(0, 0.5)
	p.Position = UDim2.new(0, 12, 0.5, 0)
	p.Size = UDim2.fromOffset(picSize, picSize)
	Icons.draw(pic, p)
	local text = box("Text", f)
	text.AnchorPoint = Vector2.new(0, 0.5)
	text.Position = UDim2.new(0, 24 + picSize, 0.5, 0)
	text.AutomaticSize = Enum.AutomaticSize.XY
	text.Size = UDim2.fromOffset(0, 0)
	local list = row(text, false, 2, false)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	local head = words(title, titleSize or s.text, text, 1)
	local room = Instance.new("UIPadding") -- the title's outline stays inside its box
	room.PaddingLeft, room.PaddingRight = UDim.new(0, 3), UDim.new(0, 3)
	room.Parent = head
	for index, line in lines do
		ink(line, lineSize, text, index + 1)
	end
	local actions = box("Actions", f)
	actions.AnchorPoint = Vector2.new(1, 0.5)
	actions.Position = UDim2.new(1, -12, 0.5, 0)
	actions.AutomaticSize = Enum.AutomaticSize.X
	actions.Size = UDim2.fromOffset(0, s.button)
	local buttons = row(actions, true, s.gap, false)
	buttons.HorizontalAlignment = Enum.HorizontalAlignment.Right
	return actions
end

-- A tick and a few dark words where a button was ("Taken", "All bought").
local function doneMark(text: string, s: Sizes, parent: Instance, size: number)
	icon(BellViewRules.OWNED_ICON, s.button - 12, parent, 1)
	ink(text, size, parent, 2)
end

-- The top strip: the end date on the left, the bells in the top right corner.
local function clearTop(s: Sizes, parent: Instance)
	local strip = box("Top", parent)
	strip.LayoutOrder = 1
	strip.Size = UDim2.new(1, 0, 0, s.button)
	local ends = box("Ends", strip)
	ends.AnchorPoint = Vector2.new(0, 0.5)
	ends.Position = UDim2.new(0, 4, 0.5, 0)
	ends.AutomaticSize = Enum.AutomaticSize.X
	ends.Size = UDim2.fromOffset(0, s.button)
	row(ends, true, 6, false)
	icon(BellViewRules.CALENDAR_ICON, s.icon, ends, 1)
	-- "Ends Jan 3" reads "Event ends Jan 3"
	local finish = ChristmasRules.FINISH_TEXT
	local endsText = `Event {string.lower(string.sub(finish, 1, 1))}{string.sub(finish, 2)}`
	words(endsText, s.small, ends, 2)
	ends:SetAttribute("Says", endsText)
	local have = card("Have", strip, Kit.WHITE, 2)
	have.AnchorPoint = Vector2.new(1, 0.5)
	have.Position = UDim2.new(1, -4, 0.5, 0)
	have.AutomaticSize = Enum.AutomaticSize.X
	have.Size = UDim2.fromOffset(0, s.button - 4)
	local havePad = Instance.new("UIPadding")
	havePad.PaddingLeft, havePad.PaddingRight = UDim.new(0, 10), UDim.new(0, 14)
	havePad.Parent = have
	row(have, true, 6, true)
	icon(BellViewRules.BELL_ICON, s.button - 16, have, 1)
	words(state.bells, s.text, have, 2)
	have:SetAttribute("Says", `You have {state.bells} bells`)
end

local function clearGlobe(s: Sizes, c: typeof(CLEAR.full), parent: Instance, order: number)
	-- the event's main door: the tallest card, first in the list, with the biggest button
	local actions = offerCard(
		"SnowGlobe",
		s,
		math.floor(c.offer * 1.25),
		parent,
		order,
		PRESENT_FILL,
		"GachaGlobe",
		"Snow Globe",
		{
			"Roll for winter items",
			-- (padGaps, issue 3707) Press Open on a controller, Click Open with a mouse (deviceWords)
			if LiveFlags.isOn("padGaps")
				then DeviceWords.say("Tap Open to see them all")
				else "Tap Open to see them all",
		},
		c.line,
		s.text + 6
	)
	-- (globeGift, issue 3752) the button sits in a spot of its own, so a red "!" can hang in its corner while a free
	-- roll waits ("with a red exclamation mark (until free one is opened) on the open", Derek 2026-12-21)
	local gift = LiveFlags.isOn(GLOBE_GIFT_FLAG)
	local spot: Instance = actions
	if gift then
		local f = box("OpenSpot", actions)
		f.LayoutOrder = 1
		f.AutomaticSize = Enum.AutomaticSize.X
		f.Size = UDim2.fromOffset(0, s.button + 8)
		spot = f
	end
	local open = wordButton("Open", "Open", s, spot, GREEN_TOP, GREEN_BOTTOM, 1)
	open.Size = UDim2.fromOffset(s.button + 40, s.button + 8)
	if gift and globeFree > 0 then
		local side = math.max(20, math.floor(s.button * 0.42))
		local dot = Instance.new("TextLabel")
		dot.Name = "Alert"
		dot.AnchorPoint = Vector2.new(1, 0)
		dot.Position = UDim2.new(1, -3, 0, 3)
		dot.Size = UDim2.fromOffset(side, side)
		dot.BackgroundColor3 = ALERT_RED
		dot.Font = Kit.FONT
		dot.Text = "!"
		dot.TextColor3 = Kit.WHITE
		dot.TextSize = math.max(14, side - 4)
		dot.ZIndex = open.ZIndex + 3
		Kit.corner(dot, UDim.new(0.5, 0))
		Kit.stroke(dot, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		dot.Parent = spot
	end
	open:SetAttribute(
		"Says",
		if gift and globeFree > 0
			then "Open the Snow Globe rolls: a free roll waits"
			else "Open the Snow Globe rolls"
	)
	open.Activated:Connect(function()
		fire(globeListeners)
	end)
end

local function clearCrate(
	r: BellViewRules.SnowRow,
	s: Sizes,
	c: typeof(CLEAR.full),
	short: boolean,
	parent: Instance,
	order: number
)
	local chance = string.match(r.rare, "%d+%.?%d*%%") or r.rare
	-- (bigTextSpots, issue 4473) "All bought" is wider than the price: with larger text the chance ran under Odds, so
	-- there it takes a short screen's words, a little smaller
	local tight = r.full and Comfort.textScale() > 1 and LiveFlags.isOn("bigTextSpots")
	local brief = short or tight
	-- (snowNoCap, issue 3751) with no cap there is no count to show
	local lines = if not r.capped
		then { if brief then `{chance} Epic or better` else `A pet! {chance} Epic or better` }
		elseif short then { `{chance} Epic or better`, `{r.bought} of {r.max} bought` }
		elseif brief then {
			`{chance} Epic or better`,
			`{r.bought} of {r.max} bought this event`,
		}
		else { `A pet! {chance} Epic or better`, `{r.bought} of {r.max} bought this event` }
	local actions = offerCard(
		"SnowCrate",
		s,
		c.offer,
		parent,
		order,
		SNOW_FILL,
		r.icon,
		"Snow Crate",
		lines,
		if tight then c.line * 0.9 else c.line
	)
	TextRoom.hold(actions.Parent :: Instance) -- (bigTextTrue, issue 4512) grown, the chance ran under Odds on a phone
	local odds = wordButton("Odds", "Odds", s, actions, CREAM_TOP, CREAM_BOTTOM, 1)
	odds:SetAttribute("Says", "Snow Crate chances")
	odds.Activated:Connect(function()
		fire(snowOddsListeners)
	end)
	if r.full then
		local done = box("Done", actions)
		done.LayoutOrder = 2
		done.AutomaticSize = Enum.AutomaticSize.X
		done.Size = UDim2.fromOffset(0, s.button)
		row(done, true, 4, true)
		doneMark("All bought", s, done, c.line)
		return
	end
	local b: TextButton
	if armed == SNOW_ID and os.clock() - armedAt < ARM_SECONDS then
		b = sureButton("buy", s, actions)
		b:SetAttribute("Says", `Buy a Snow Crate for {r.priceText} bells`)
	else
		b = picButton(
			"Price",
			BellViewRules.BELL_ICON,
			r.priceText,
			s,
			actions,
			if r.afford then GOLD_TOP else shortTop(),
			if r.afford then GOLD_BOTTOM else shortBottom()
		)
		b:SetAttribute("Says", `Buy a Snow Crate for {r.priceText} bells`)
	end
	b.LayoutOrder = 2
	b.Activated:Connect(function()
		if not r.afford then
			return
		end
		if armed == SNOW_ID and os.clock() - armedAt < ARM_SECONDS then
			armed = nil
			if BuyGuard.take("snowCrate") then
				fire(snowBuyListeners)
			end
		else
			armed, armedAt = SNOW_ID, os.clock()
			task.delay(ARM_SECONDS, function()
				if armed == SNOW_ID then
					armed = nil
					EventBoothWindow.refresh()
				end
			end)
		end
		EventBoothWindow.refresh()
	end)
end

local function clearGift(s: Sizes, c: typeof(CLEAR.full), parent: Instance, order: number)
	local ready = state.gift
	local actions = offerCard(
		"DailyGift",
		s,
		c.offer,
		parent,
		order,
		if ready then Kit.WHITE else Kit.CREAM,
		BellViewRules.GIFT_ICON,
		"Daily gift",
		{ if ready then `{ChristmasRules.GIFT} free bells, every day` else "Come back tomorrow" },
		c.line
	)
	-- (one way into each screen) with rewardsOne the advent calendar is a tab of the Rewards window, so the booth
	-- shows no second way in; without it, the button says what it is
	if advent.shown and not LiveFlags.isOn(REWARDS_ONE) then
		local b = picButton(
			"Advent",
			BellViewRules.CALENDAR_ICON,
			"Advent",
			s,
			actions,
			RED_TOP,
			RED_BOTTOM
		)
		b.LayoutOrder = 2
		b:SetAttribute(
			"Says",
			if advent.ready then "Advent calendar: today's door waits" else "Advent calendar"
		)
		if advent.ready then
			local glow = b:FindFirstChildOfClass("UIStroke") :: UIStroke?
			if glow then
				glow.Color = GOLD_TOP
				glow.Thickness = 6
			end
		end
		b.Activated:Connect(function()
			fire(adventListeners)
		end)
	end
	if not ready then
		local done = box("Done", actions)
		done.LayoutOrder = 1
		done.AutomaticSize = Enum.AutomaticSize.X
		done.Size = UDim2.fromOffset(0, s.button)
		row(done, true, 4, true)
		doneMark("Taken", s, done, c.line)
		return
	end
	local take = picButton(
		"Gift",
		BellViewRules.BELL_ICON,
		`Take {ChristmasRules.GIFT}`,
		s,
		actions,
		giftTop(),
		giftBottom()
	)
	take.LayoutOrder = 1
	take:SetAttribute("Says", `Take today's gift of {ChristmasRules.GIFT} bells`)
	take.Activated:Connect(function()
		if state.gift and BuyGuard.take("bellGift") then
			fire(giftListeners)
		end
	end)
end

-- (boothKeep) Everything in `value` as one string, a table's fields in a fixed order: a kept piece's key.
local function keyOf(value: any): string
	if type(value) ~= "table" then
		return tostring(value)
	end
	local out: { string } = {}
	for name, each in value do
		table.insert(out, `{name}={keyOf(each)}`)
	end
	table.sort(out)
	return `\{{table.concat(out, ";")}}`
end

local function keepOn(): boolean
	return LiveFlags.isOn(KEEP_FLAG) and LiveFlags.isOn(CLEAR_FLAG)
end

local function armedNow(): string
	return if armed ~= nil and os.clock() - armedAt < ARM_SECONDS then armed else ""
end

-- (boothKeep) Draws the piece `name` of `parent` with `draw` unless the one on screen was drawn for the same `key`.
-- A nil key takes the piece away.
local function part(name: string, key: string?, parent: Instance, draw: () -> ())
	local was = parts[name]
	if was and key == was.key then
		return
	end
	if was and was.gui then
		was.gui:Destroy()
	end
	parts[name] = nil
	if key ~= nil then
		draw()
		parts[name] = { key = key, gui = parent:FindFirstChild(name) :: GuiObject? }
	end
end

-- (eventClear) The whole window: the top strip, then the offers in one list: a waiting present, the Snow Globe, the
-- daily gift while it waits, the Snow Crate, and the taken gift last.
local function clearRefresh(s: Sizes, short: boolean, holder: Frame)
	local c = if short then CLEAR.short else CLEAR.full
	local topIn = TopScroll.on(short)
	if not topIn then
		part("Top", state.bells, holder, function()
			clearTop(s, holder)
		end)
	end
	local scroll = holder:FindFirstChild("Shop") :: ScrollingFrame?
	if scroll == nil then
		local made = Instance.new("ScrollingFrame")
		made.Name = "Shop"
		made.LayoutOrder = 2
		made.BackgroundTransparency = 1
		made.BorderSizePixel = 0
		made.ScrollBarThickness = 6
		made.ScrollingDirection = Enum.ScrollingDirection.Y
		made.AutomaticCanvasSize = Enum.AutomaticSize.Y
		made.CanvasSize = UDim2.new()
		-- the strip is shorter than the old day row: the list takes the difference
		-- (topScrolls) with the strip as its first row it takes the strip's room too
		local topRoom = if topIn then s.button + HOLDER_GAP else 0
		made.Size = UDim2.new(1, 0, 0, s.shop + s.day - s.button + topRoom)
		made.Parent = holder
		local rows = box("Inside", made)
		rows.AutomaticSize = Enum.AutomaticSize.Y
		rows.Size = UDim2.new(1, -10, 0, 0)
		local rowsList = row(rows, false, 2, true)
		rowsList.VerticalAlignment = Enum.VerticalAlignment.Top
		local edge = Instance.new("UIPadding")
		edge.PaddingTop = UDim.new(0, if topIn then TOP_EDGE else 0)
		edge.PaddingBottom = UDim.new(0, SNOW_EDGE)
		edge.Parent = rows
		scroll = made
	end
	local list = scroll :: ScrollingFrame
	local inside = list:FindFirstChild("Inside") :: Frame
	if topIn then
		part("Top", state.bells, inside, function()
			clearTop(s, inside)
		end)
	end
	part("DailyGiftRow", keyOf({ state.gift, advent.shown, advent.ready }), inside, function()
		clearGift(s, c, inside, if state.gift then 5 else 9)
	end)
	local waiting = #state.presents > 0
	part("PresentHead", if waiting then "" else nil, inside, function()
		local head = box("PresentHead", inside)
		head.LayoutOrder = 2
		head.AutomaticSize = Enum.AutomaticSize.X
		head.Size = UDim2.fromOffset(0, s.icon + 8)
		row(head, true, 8, true)
		icon(BellViewRules.PRESENT_ICON, s.icon + 8, head, 1)
		words("Free present: pick one!", s.text, head, 2)
	end)
	part("Presents", if waiting then keyOf(state.presents) else nil, inside, function()
		local presents = grid("Presents", s, inside, 3)
		for index, r in state.presents do
			tile(r, s, presents, index, true)
		end
	end)
	part("SnowGlobeRow", if gachaOn then tostring(globeFree) else nil, inside, function()
		clearGlobe(s, c, inside, 4) -- first after any waiting present: Derek's "most importantly"
	end)
	local snow = state.snow
	part("SnowCrateRow", if snow then keyOf(snow) .. armedNow() else nil, inside, function()
		if snow then
			clearCrate(snow, s, c, short, inside, 6)
		end
	end)
	part("Items", if gachaOn then nil else keyOf(state.rows) .. armedNow(), inside, function()
		local shop = grid("Items", s, inside, 7)
		for index, r in state.rows do
			tile(r, s, shop, index, false)
		end
	end)
	-- (roomFill, issue 3646) a short offer list spreads over the list's room, no blank band under the last card
	RoomFill.spread(list, inside)
end

-- (boothKeep) The event runs, so the window may be opened (UI.setBells).
local function offered(): boolean
	local w = window
	return w ~= nil and w.layer:GetAttribute("Offered") == true
end

-- (boothKeep) Keeps the window's pictures ready to draw while the event runs: each drawn at 1 px, all but see-through,
-- in a layer under everything (UI/CrateShelf's way), so the first open never waits for Roblox to decode one.
local function warm()
	local w = window
	local ids: { string } = {}
	if w ~= nil and keepOn() and offered() then
		local seen: { [string]: boolean } = {}
		for _, piece in w.card:GetDescendants() do
			if piece:IsA("ImageLabel") and piece.Image ~= "" and not seen[piece.Image] then
				seen[piece.Image] = true
				table.insert(ids, piece.Image)
			end
		end
	end
	table.sort(ids)
	local key = table.concat(ids, " ")
	if key == warmKey then
		return
	end
	local old = warmLayer
	if old then
		old:Destroy()
	end
	warmLayer, warmKey = nil, key
	local player = Players.LocalPlayer
	local playerGui = if player then player:FindFirstChildOfClass("PlayerGui") else nil
	if playerGui == nil or #ids == 0 then
		return
	end
	local layer = Instance.new("ScreenGui")
	layer.Name = "EventBoothWarm"
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = true
	layer.DisplayOrder = -1000
	local labels: { Instance } = {}
	for _, id in ids do
		local label = Instance.new("ImageLabel")
		label.Name = "Warm"
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		label.Size = UDim2.fromOffset(1, 1)
		label.ImageTransparency = 0.99
		label.Active = false
		label.Image = id
		label.Parent = layer
		table.insert(labels, label)
	end
	layer.Parent = playerGui
	warmLayer = layer
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(labels)
		end)
	end)
end

-- (boothKeep) Draws the shut window once this step's changes are all in: a gain sets several values one by one.
local function drawShut()
	if shutDraw then
		return
	end
	shutDraw = true
	task.defer(function()
		shutDraw = false
		local w = window
		if w and not w.layer.Visible then
			if offered() then
				EventBoothWindow.draw()
			end
			warm()
		end
	end)
end

function EventBoothWindow.refresh()
	local w = window
	if w == nil then
		return
	end
	if w.layer.Visible then
		EventBoothWindow.draw()
	elseif keepOn() or warmLayer ~= nil then
		drawShut()
	end
end

-- Draws the window as it should look now; `refresh` says when.
function EventBoothWindow.draw()
	local w, holder = window, content
	if w == nil or holder == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = table.clone(if short then SIZES.short else SIZES.full)
	-- every button at least MIN_TAP real px tall, and the rows and tiles grown to hold it
	local tap = math.max(s.button, math.ceil(MIN_TAP / scale))
	s.button = tap
	s.day = tap + (if short then 0 else 8)
	s.tile = Vector2.new(s.tile.X, 28 + s.pic + s.icon + tap)
	if w.layer.Visible then -- a shut window is placed as it opens
		local camera = Workspace.CurrentCamera
		local screen = (if camera then camera.ViewportSize.X else 1280) / scale
		local width = math.min(Window.wide(s.width, w), screen - SCREEN_MARGIN)
		Window.fit(w, width, s.band, s.title, s.badge)
	end
	-- (boothKeep) what every piece reads: the screen, the looks behind a switch and the device's words
	local key: string? = nil
	if keepOn() then
		local reads: { any } = {
			short,
			scale,
			tap,
			tostring(giftTop()),
			tostring(shortTop()),
			SureButton.isOn(),
			TopScroll.on(short),
			LiveFlags.isOn(GLOBE_GIFT_FLAG),
			LiveFlags.isOn(REWARDS_ONE),
			if LiveFlags.isOn("padGaps") then DeviceWords.say("Tap") else "",
		}
		key = keyOf(reads)
		if key == drawnKey then
			clearRefresh(s, short, holder)
			return
		end
	end
	drawnKey = key
	parts = {}
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local pad = holder:FindFirstChildOfClass("UIPadding") :: UIPadding?
	if pad then
		pad.PaddingTop = UDim.new(0, s.pad)
		pad.PaddingBottom = UDim.new(0, s.pad)
		pad.PaddingLeft = UDim.new(0, s.pad)
		pad.PaddingRight = UDim.new(0, s.pad)
	end
	if LiveFlags.isOn(CLEAR_FLAG) then
		clearRefresh(s, short, holder)
		return
	end
	dayRow(s, holder)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Shop"
	scroll.LayoutOrder = 2
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Size = UDim2.new(1, 0, 0, s.shop)
	scroll.Parent = holder
	local inside = box("Inside", scroll)
	inside.AutomaticSize = Enum.AutomaticSize.Y
	inside.Size = UDim2.new(1, -10, 0, 0)
	local insideList = row(inside, false, s.gap, true)
	insideList.VerticalAlignment = Enum.VerticalAlignment.Top
	if #state.presents > 0 then
		-- the present first: it is free, and waits until picked
		local head = box("PresentHead", inside)
		head.LayoutOrder = 1
		head.AutomaticSize = Enum.AutomaticSize.X
		head.Size = UDim2.fromOffset(0, s.icon + 8)
		row(head, true, 8, true)
		icon(BellViewRules.PRESENT_ICON, s.icon + 8, head, 1)
		words("Free!", s.text, head, 2)
		local presents = grid("Presents", s, inside, 2)
		for index, r in state.presents do
			tile(r, s, presents, index, true)
		end
	end
	local snow = state.snow
	if snow then
		-- (issue 2703) the Snow Crate card can be the list's first row: its 3 px outline needs room inside the
		-- scrolling list's top and left edges, which clip it
		local edge = Instance.new("UIPadding")
		edge.PaddingTop, edge.PaddingLeft = UDim.new(0, 4), UDim.new(0, 4)
		-- (issue 3253) and at the bottom: once the list has grown to hold every row (windowBig), its last row, the
		-- Snow Globe button or the last tiles, ends at the list's bottom edge
		edge.PaddingBottom = UDim.new(0, SNOW_EDGE)
		edge.Parent = inside
		snowRow(snow, s, inside, 3)
	end
	if gachaOn then
		-- (eventGacha, issue 2194) the items come from the snow globe rolls: one big button opens them
		local globe = picButton("SnowGlobe", "GachaGlobe", "", s, inside, GOLD_TOP, GOLD_BOTTOM)
		globe.LayoutOrder = 4
		-- (issue 3253) a little smaller on a short screen, so the crate row, the button and their outlines all fit
		-- the list with nothing left to scroll (667 x 375 was 3 design px short)
		local globeSize = s.pic + (if short then 16 else 24)
		globe.Size = UDim2.fromOffset(globeSize, globeSize)
		globe:SetAttribute("Says", "Snow globe rolls")
		globe.Activated:Connect(function()
			fire(globeListeners)
		end)
		return
	end
	local shop = grid("Items", s, inside, 4)
	for index, r in state.rows do
		tile(r, s, shop, index, false)
	end
end

-- `free`: (globeGift, issue 3752) the free rolls waiting, for the red "!" on the Snow Globe's Open
function EventBoothWindow.setGacha(on: boolean, free: number?)
	local n = if type(free) == "number" then free else 0
	if on ~= gachaOn or n ~= globeFree then
		gachaOn = on
		globeFree = n
		EventBoothWindow.refresh()
	end
end

function EventBoothWindow.onSnowBuy(fn: () -> ())
	table.insert(snowBuyListeners, fn)
end

function EventBoothWindow.onSnowOdds(fn: () -> ())
	table.insert(snowOddsListeners, fn)
end

function EventBoothWindow.onGlobe(fn: () -> ())
	table.insert(globeListeners, fn)
end

function EventBoothWindow.set(new: State)
	state = new
	EventBoothWindow.refresh()
end

-- Shows item `id`'s price as tapped once (its tick), as a first tap does: for the UI gate's scene.
function EventBoothWindow.arm(id: string)
	armed, armedAt = id, os.clock()
	EventBoothWindow.refresh()
end

-- (advent) Shows the advent calendar's button, and its glow while today's door waits.
function EventBoothWindow.setAdvent(shown: boolean, ready: boolean)
	if advent.shown == shown and advent.ready == ready then
		return
	end
	advent = { shown = shown, ready = ready }
	EventBoothWindow.refresh()
end

function EventBoothWindow.onAdvent(fn: () -> ())
	table.insert(adventListeners, fn)
end

function EventBoothWindow.onGift(fn: () -> ())
	table.insert(giftListeners, fn)
end

function EventBoothWindow.onBuy(fn: (id: string) -> ())
	table.insert(buyListeners, fn)
end

function EventBoothWindow.onPresent(fn: (id: string) -> ())
	table.insert(presentListeners, fn)
end

function EventBoothWindow.build(root: Instance): Frame
	local w = Window.new(BellViewRules.WINDOW, BellViewRules.TITLE, BellViewRules.BELL_ICON, root)
	window = w
	w.close.Activated:Connect(function()
		w.layer.Visible = false
	end)
	w.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		armed = nil
		if w.layer.Visible and drawnKey ~= nil then
			-- (boothKeep) a kept list opens at its top, as a fresh one does
			local scroll = w.body:FindFirstChild("Shop", true) :: ScrollingFrame?
			if scroll then
				scroll.CanvasPosition = Vector2.zero
			end
		end
		EventBoothWindow.refresh()
	end)
	local holder = box("Booth", w.body)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.Parent = holder
	row(holder, false, HOLDER_GAP, true)
	content = holder
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(EventBoothWindow.refresh)
	end
	-- (boothKeep) built as soon as the event is on offer and the switches are read, and let go when it ends
	w.layer:GetAttributeChangedSignal("Offered"):Connect(EventBoothWindow.refresh)
	for _, flag in { KEEP_FLAG, CLEAR_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(EventBoothWindow.refresh)
	end
	return w.layer
end

return EventBoothWindow
