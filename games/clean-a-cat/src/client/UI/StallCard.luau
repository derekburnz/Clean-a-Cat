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
-- UI never fires remotes: TownStallController does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TownStallRules = require(Shared:WaitForChild("TownStallRules"))

local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Portraits = require(script.Parent:WaitForChild("Portraits"))
local ShortLook = require(script.Parent:WaitForChild("ShortLook"))
local SureButton = require(script.Parent:WaitForChild("SureButton"))
local Window = require(script.Parent:WaitForChild("Window"))

local StallCard = {}

StallCard.WINDOW = TownStallRules.WINDOW
StallCard.TITLE = "Travelling Stall"

export type Tile = {
	slot: string,
	pet: string?, -- a pet's kind: its portrait is the picture
	rarity: string?,
	icon: string?, -- else the picture's Icons name
	priceText: string, -- "2,000"
	say: string, -- what the tile is read as
	done: boolean, -- bought this window, or a decor piece already built: a tick, no button
	afford: boolean,
}
export type State = { next: string, tiles: { Tile } }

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
	},
}
type Sizes = typeof(SIZES.full)

local window: Window.Window? = nil
local content: Frame? = nil
local state: State = { next = "", tiles = {} }
local armed: string? = nil
local armedAt = 0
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

function StallCard.refresh()
	local w, holder = window, content
	if w == nil or holder == nil or not w.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = table.clone(if short then SIZES.short else SIZES.full)
	s.button = math.max(s.button, math.ceil(MIN_TAP / scale))
	local camera = Workspace.CurrentCamera
	local screen = (if camera then camera.ViewportSize.X else 1280) / scale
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

function StallCard.onBuy(fn: (slot: string) -> ())
	table.insert(buyListeners, fn)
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
