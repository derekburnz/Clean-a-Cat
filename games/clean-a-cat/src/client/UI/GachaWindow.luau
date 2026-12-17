--!strict
-- GachaWindow: the snow globe rolls (GachaViewRules.WINDOW, switch eventGacha, issue 2194, event-gacha spec). Opened
-- only by a tap on the Snow Globe button in the Event Booth window; nothing opens it by itself. Pictures first:
--   the chances:  a chip per rarity with its chance ("Rare 75%") and the odds button, always on the card
--   the rolls:    x1, x5 and x10, each with its globes, its bell price (a first tap turns it into a green tick, a
--                 second rolls) and, where Robux rolls are allowed, its Robux price (Roblox's own prompt confirms);
--                 while the Christmas Pass's free rolls wait, x1's bell price is a green "Free x2" (issue 2243)
--   the pity:     "Legendary sure in N"
--   the shards:   the shards held and the featured items they buy (the same two taps)
--   the results:  after a roll, each item with a sparkle when new or "+N" shards when a duplicate
-- The odds page lists every item with its own chance under its rarity, and the notes. No timers, no hurry words.
--
--   GachaWindow.build(root)       makes the window once and returns its layer
--   GachaWindow.set(state)        the State below
--   GachaWindow.onRoll(fn)        fn(size) on a confirmed bells roll
--   GachaWindow.onRobux(fn)       fn(size) on a Robux price
--   GachaWindow.onShardBuy(fn)    fn(id) on a confirmed shard buy
--   GachaWindow.showOdds(on)      the odds page or the card (the UI gate's scene)
-- UI never fires remotes: GachaController does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GachaViewRules = require(Shared:WaitForChild("GachaViewRules"))

local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local ShortLook = require(script.Parent:WaitForChild("ShortLook"))
local SureButton = require(script.Parent:WaitForChild("SureButton"))
local Window = require(script.Parent:WaitForChild("Window"))

local GachaWindow = {}

GachaWindow.WINDOW = GachaViewRules.WINDOW

export type State = {
	bells: string, -- "1,240"
	sure: string, -- "Legendary sure in 7"
	shards: string, -- "45"
	rolls: { GachaViewRules.Roll },
	featured: { GachaViewRules.Featured },
	results: { GachaViewRules.Shown },
}

local SCREEN_MARGIN = 64
local MIN_TAP = 48 -- real px
local ARM_SECONDS = 4
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("8BE38F"), Color3.fromHex("43B54A")
local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFE38A"), Color3.fromHex("FFC94D")
local GREY_TOP, GREY_BOTTOM = Color3.fromHex("E6E1EA"), Color3.fromHex("C9C2D0")
local ROBUX_TOP, ROBUX_BOTTOM = Color3.fromHex("8FD3FF"), Color3.fromHex("3D9BE0")
local CARD_FILL = Color3.fromHex("FFF4E0")
local LIST_EDGE = 4 -- design px kept clear above and below the rows inside the scroll, for their outlines

local SIZES = {
	full = {
		width = 760,
		band = 72,
		title = 34,
		badge = 96,
		pad = 14,
		text = 26,
		small = 20,
		big = 44,
		icon = 36,
		pic = 72,
		button = 52,
		gap = 10,
		odds = 380,
		got = 56, -- a result's picture
		body = 450, -- the scroll under the chances
	},
	short = {
		width = 700,
		band = 56,
		title = 28,
		badge = 80,
		pad = 8,
		text = 22,
		small = 18,
		big = 26,
		icon = 28,
		pic = 40,
		button = 48,
		gap = 6,
		odds = 200,
		got = 34,
		body = 196,
	},
}
type Sizes = typeof(SIZES.full)

local window: Window.Window? = nil
local content: Frame? = nil
local state: State =
	{ bells = "0", sure = "", shards = "0", rolls = {}, featured = {}, results = {} }
local oddsOpen = false
local armed: string? = nil
local armedAt = 0
local rollListeners: { (size: number) -> () } = {}
local robuxListeners: { (size: number) -> () } = {}
local shardListeners: { (id: string) -> () } = {}

local function fire(list: { any }, ...: any)
	for _, fn in list do
		task.spawn(fn, ...)
	end
end

local function box(name: string, parent: Instance, order: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.LayoutOrder = order or 0
	f.Parent = parent
	return f
end

local function list(parent: Instance, horizontal: boolean, gap: number): UIListLayout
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
	local f = box(`Pic_{name}`, parent, order)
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

local function strip(
	name: string,
	parent: Instance,
	order: number,
	height: number,
	gap: number
): Frame
	local f = box(name, parent, order)
	f.AutomaticSize = Enum.AutomaticSize.X
	f.Size = UDim2.fromOffset(0, height)
	list(f, true, gap)
	return f
end

-- A chunky button holding a picture and a few words, as wide as its contents.
local function picButton(
	name: string,
	pic: string?,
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
	list(b, true, 6)
	if pic then
		icon(pic, s.button - 16, b, 1)
	end
	if text ~= "" then
		words(text, s.text, b, 2)
	end
	return b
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
	local b = picButton("Sure", "Check", SureButton.word(kind), s, parent, GREEN_TOP, GREEN_BOTTOM)
	if SureButton.isOn() then
		SureButton.dress(b, room)
	end
	return b
end

local function card(
	name: string,
	parent: Instance,
	fill: Color3,
	order: number,
	edge: Color3?
): Frame
	local f = box(name, parent, order)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = fill
	Kit.corner(f, UDim.new(0, 16))
	local stroke = Kit.stroke(f, 3)
	if edge then
		stroke.Color = edge
	end
	return f
end

-- Two taps buy: the first turns the price into a green tick for ARM_SECONDS, the second fires `go`.
local function twoTaps(b: TextButton, key: string, afford: boolean, go: () -> ())
	b.Activated:Connect(function()
		if not afford then
			return
		end
		if armed == key and os.clock() - armedAt < ARM_SECONDS then
			armed = nil
			if BuyGuard.take(`gacha:{key}`) then
				go()
			end
		else
			armed, armedAt = key, os.clock()
			task.delay(ARM_SECONDS, function()
				if armed == key then
					armed = nil
					GachaWindow.refresh()
				end
			end)
		end
		GachaWindow.refresh()
	end)
end

local function isArmed(key: string): boolean
	return armed == key and os.clock() - armedAt < ARM_SECONDS
end

local function chipsRow(s: Sizes, parent: Instance)
	local r = strip("Chances", parent, 1, s.button, s.gap)
	for index, chip in GachaViewRules.chips() do
		local c = card(`Chip_{chip.rarity}`, r, Kit.WHITE, index, Color3.fromHex(chip.colour))
		c.AutomaticSize = Enum.AutomaticSize.X
		c.Size = UDim2.fromOffset(0, s.button - 8)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
		pad.Parent = c
		list(c, true, 4)
		words(chip.text, s.small, c, 1).TextColor3 = Color3.fromHex(chip.colour)
		c:SetAttribute("Says", chip.text)
	end
	local odds = picButton("Odds", Icons.oddsIcon(), "", s, r, GREEN_TOP, GREEN_BOTTOM)
	odds.LayoutOrder = 10
	odds:SetAttribute("Says", "Every item's chance")
	odds.Activated:Connect(function()
		GachaWindow.showOdds(true)
	end)
end

local function rollCard(roll: GachaViewRules.Roll, s: Sizes, parent: Instance, order: number)
	local c = card(`Roll_{roll.size}`, parent, CARD_FILL, order)
	c.Size = UDim2.fromOffset(
		math.floor((s.width - s.pad * 2 - s.gap * 4 - 16) / 3),
		s.big + s.pic + s.button * 2 + 48
	)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = c
	list(c, false, 4).VerticalAlignment = Enum.VerticalAlignment.Top
	words(roll.label, s.big, c, 1)
	-- the globes: one picture, with the count beside it, so a child sees how many come out
	local globes = strip("Globes", c, 2, s.pic, 4)
	icon(GachaViewRules.GLOBE_ICON, s.pic, globes, 1)
	if roll.off then
		local off = words(roll.off, s.small, globes, 2)
		off.TextColor3 = Kit.GAIN_STRONG
		off.TextStrokeTransparency = 1 -- dark green words on a white edge, as the booth's buff chips
		local edge = off:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if edge then
			edge.Color = Kit.WHITE
		end
	end
	local key = `roll{roll.size}`
	local b: TextButton
	local free = roll.free
	if isArmed(key) then
		b = sureButton("roll", s, c)
		b:SetAttribute(
			"Says",
			if free then `Roll {roll.size} free` else `Roll {roll.size} for {roll.bellsText} bells`
		)
	elseif free then
		-- (issue 2243) a free roll from the Christmas Pass: the gift picture and the count, the same two taps
		local text = GachaViewRules.freeText(free)
		b = picButton("Free", "Gift", text, s, c, GREEN_TOP, GREEN_BOTTOM)
		b:SetAttribute("Says", text)
	else
		b = picButton(
			"Bells",
			GachaViewRules.BELL_ICON,
			roll.bellsText,
			s,
			c,
			if roll.afford then GOLD_TOP else shortTop(),
			if roll.afford then GOLD_BOTTOM else shortBottom()
		)
		b:SetAttribute("Says", `{roll.bellsText} bells`)
	end
	b.LayoutOrder = 3
	twoTaps(b, key, roll.afford, function()
		fire(rollListeners, roll.size)
	end)
	local robux = roll.robux
	if robux then
		local r = picButton("Robux", nil, `{robux} Robux`, s, c, ROBUX_TOP, ROBUX_BOTTOM)
		r.LayoutOrder = 4
		r:SetAttribute("Says", `Roll {roll.size} for {robux} Robux`)
		r:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
		r.Activated:Connect(function()
			if BuyGuard.take(`gachaRobux:{roll.size}`) then
				fire(robuxListeners, roll.size)
			end
		end)
	end
end

local function shardsRow(s: Sizes, parent: Instance)
	-- full width and wrapping: on a narrow window (iPad mini in dev's switch state) one line of the shard count and
	-- three featured items ran past both edges and the list cut the first one off (issue 3459, nightly full check)
	local r = box("Shards", parent, 4)
	r.AutomaticSize = Enum.AutomaticSize.Y
	r.Size = UDim2.new(1, 0, 0, s.pic + 8)
	list(r, true, s.gap).Wraps = true
	local have = card("Have", r, Kit.WHITE, 1)
	have.AutomaticSize = Enum.AutomaticSize.X
	have.Size = UDim2.fromOffset(0, s.button)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 12)
	pad.Parent = have
	list(have, true, 6)
	icon(GachaViewRules.SHARD_ICON, s.button - 12, have, 1)
	words(state.shards, s.text, have, 2)
	have:SetAttribute("Says", `{state.shards} shards`)
	for index, f in state.featured do
		local t = strip(`Featured_{f.id}`, r, index + 1, s.pic + 8, 4)
		icon(f.icon, s.pic, t, 1)
		t:SetAttribute("Says", f.say)
		if f.owned then
			icon("Check", s.button - 12, t, 2)
		else
			local key = `shard{f.id}`
			local b = if isArmed(key)
				then sureButton("buy", s, t)
				else picButton(
					"Price",
					GachaViewRules.SHARD_ICON,
					tostring(f.shards),
					s,
					t,
					if f.afford then GOLD_TOP else shortTop(),
					if f.afford then GOLD_BOTTOM else shortBottom()
				)
			b.LayoutOrder = 2
			b:SetAttribute("Says", `{f.say} for {f.shards} shards`)
			twoTaps(b, key, f.afford, function()
				fire(shardListeners, f.id)
			end)
		end
	end
end

local function resultsRow(s: Sizes, parent: Instance)
	if #state.results == 0 then
		return
	end
	local g = box("Results", parent, 5)
	g.AutomaticSize = Enum.AutomaticSize.Y
	g.Size = UDim2.fromScale(1, 0)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(s.got + 16, s.got + s.small + 12)
	grid.CellPadding = UDim2.fromOffset(s.gap, s.gap)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = g
	for index, r in state.results do
		local t = card(
			`Got_{index}`,
			g,
			Kit.WHITE,
			index,
			Color3.fromHex(GachaViewRules.COLOUR[r.rarity] or "FFFFFF")
		)
		list(t, false, 2)
		icon(r.icon, s.got, t, 1)
		if r.new then
			icon(GachaViewRules.NEW_ICON, s.small + 4, t, 2)
		else
			local line = strip("Plus", t, 2, s.small + 4, 2)
			icon(GachaViewRules.SHARD_ICON, s.small + 2, line, 1)
			words(`+{r.shards}`, s.small, line, 2)
		end
		t:SetAttribute("Says", if r.new then `{r.say}, new` else `{r.say}, {r.shards} shards`)
	end
end

local function oddsPage(s: Sizes, parent: Instance)
	local top = strip("Top", parent, 1, s.button, s.gap)
	local back = picButton("Back", GachaViewRules.GLOBE_ICON, "", s, top, GREEN_TOP, GREEN_BOTTOM)
	back.LayoutOrder = 1
	back:SetAttribute("Says", "Back to the rolls")
	back.Activated:Connect(function()
		GachaWindow.showOdds(false)
	end)
	-- (switch oddsNormalRoll, issue 2999) "on a normal roll": the sure Legendary is a roll of its own
	words(GachaViewRules.oddsHead(), s.small, top, 2).TextColor3 = Kit.WHITE
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Odds"
	scroll.LayoutOrder = 2
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Size = UDim2.new(1, 0, 0, s.odds)
	scroll.Parent = parent
	local inside = box("Inside", scroll)
	inside.AutomaticSize = Enum.AutomaticSize.Y
	inside.Size = UDim2.new(1, -10, 0, 0)
	list(inside, false, 4)
	-- (issue 3402) room for a heading card's 2 px outline: it is as wide as the list and the scroll cut its left edge
	local room = Instance.new("UIPadding")
	room.PaddingLeft, room.PaddingRight = UDim.new(0, 3), UDim.new(0, 3)
	room.PaddingTop, room.PaddingBottom = UDim.new(0, 3), UDim.new(0, 3)
	room.Parent = inside
	local order = 0
	local last: string? = nil
	for _, chip in GachaViewRules.chips() do
		for _, r in GachaViewRules.odds() do
			if r.rarity == chip.rarity then
				if last ~= chip.rarity then
					last = chip.rarity
					order += 1
					local head = card(
						`Head_{chip.rarity}`,
						inside,
						Kit.WHITE,
						order,
						Color3.fromHex(chip.colour)
					)
					head.Size = UDim2.new(1, 0, 0, s.icon + 8)
					list(head, true, 8)
					words(chip.text, s.text, head, 1).TextColor3 = Color3.fromHex(chip.colour)
				end
				order += 1
				local line = box(`Item_{r.id}`, inside, order)
				line.Size = UDim2.new(1, 0, 0, s.icon + 4)
				list(line, true, 10)
				icon(r.icon, s.icon, line, 1)
				words(`{r.say}  {r.text}`, s.text, line, 2).TextColor3 = Kit.WHITE
				line:SetAttribute("Says", `{r.say} {r.text}`)
			end
		end
	end
	for _, note in GachaViewRules.NOTES do
		order += 1
		local label = words(note, s.small, inside, order)
		label.TextColor3 = Kit.WHITE
		label.TextWrapped = true
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.Size = UDim2.fromScale(1, 0)
	end
end

function GachaWindow.refresh()
	local w, holder = window, content
	if w == nil or holder == nil or not w.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = table.clone(if short then SIZES.short else SIZES.full)
	s.button = math.max(s.button, math.ceil(MIN_TAP / scale))
	local camera = Workspace.CurrentCamera
	local screen = (if camera then camera.ViewportSize.X else 1280) / scale
	-- (phoneFill, issue 3239) the room's whole width on a phone: the roll cards share it
	s.width = Window.phoneWidth(w, math.min(s.width, screen - SCREEN_MARGIN))
	Window.fit(w, s.width, s.band, s.title, s.badge)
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
	if oddsOpen then
		oddsPage(s, holder)
		return
	end
	chipsRow(s, holder)
	-- the rolls, pity, shards and results scroll under the chances, so the window stays on a phone's screen
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Body"
	scroll.LayoutOrder = 2
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Size = UDim2.new(1, 0, 0, s.body)
	scroll.Parent = holder
	local body = box("Inside", scroll)
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Size = UDim2.new(1, -10, 0, 0)
	list(body, false, s.gap).VerticalAlignment = Enum.VerticalAlignment.Top
	-- (issue 3253) the roll cards are the list's first row and, before any roll, its last rows end at the list's
	-- bottom: a 3 px outline needs room inside the scrolling list's edges, which clip it
	local edge = Instance.new("UIPadding")
	edge.PaddingTop, edge.PaddingBottom = UDim.new(0, LIST_EDGE), UDim.new(0, LIST_EDGE)
	edge.Parent = body
	local rolls = strip("Rolls", body, 2, 0, s.gap)
	rolls.AutomaticSize = Enum.AutomaticSize.XY
	for index, roll in state.rolls do
		rollCard(roll, s, rolls, index)
	end
	local sure = strip("Sure", body, 3, s.icon, 6)
	icon(GachaViewRules.LEGENDARY_ICON, s.icon, sure, 1)
	words(state.sure, s.small, sure, 2).TextColor3 = Kit.WHITE
	sure:SetAttribute("Says", state.sure)
	shardsRow(s, body)
	resultsRow(s, body)
end

function GachaWindow.set(new: State)
	state = new
	GachaWindow.refresh()
end

function GachaWindow.showOdds(on: boolean)
	oddsOpen = on
	GachaWindow.refresh()
end

function GachaWindow.onRoll(fn: (size: number) -> ())
	table.insert(rollListeners, fn)
end

function GachaWindow.onRobux(fn: (size: number) -> ())
	table.insert(robuxListeners, fn)
end

function GachaWindow.onShardBuy(fn: (id: string) -> ())
	table.insert(shardListeners, fn)
end

-- Shows a price as tapped once, as a first tap does: `key` is "roll1", "roll5", "roll10" or "shard<id>". For the UI
-- gate's scene.
function GachaWindow.arm(key: string)
	armed, armedAt = key, os.clock()
	GachaWindow.refresh()
end

function GachaWindow.build(root: Instance): Frame
	local w =
		Window.new(GachaViewRules.WINDOW, GachaViewRules.TITLE, GachaViewRules.GLOBE_ICON, root)
	window = w
	w.close.Activated:Connect(function()
		w.layer.Visible = false
	end)
	w.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		armed = nil
		oddsOpen = false
		GachaWindow.refresh()
	end)
	local holder = box("Globe", w.body)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.Parent = holder
	list(holder, false, 10)
	content = holder
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(GachaWindow.refresh)
	end
	return w.layer
end

return GachaWindow
