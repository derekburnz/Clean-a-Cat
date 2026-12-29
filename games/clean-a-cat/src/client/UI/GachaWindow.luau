--!strict
-- GachaWindow: the snow globe rolls (GachaViewRules.WINDOW, switch eventGacha, issue 2194, event-gacha spec). Opened
-- only by a tap on the Snow Globe button in the Event Booth window; nothing opens it by itself. Pictures first:
--   the chances:  a chip per rarity with its chance ("Rare 75%") and the odds button, always on the card
--   the rolls:    x1, x5 and x10, each with its globes, its bell price (a first tap turns it into a green tick, a
--                 second rolls) and, where Robux rolls are allowed, its Robux price (Roblox's own prompt confirms);
--                 while the Christmas Pass's free rolls wait, x1's bell price is a green "Free x2" (issue 2243)
--                 (rollNow, issue 3898) one tap on a bell price or a free roll rolls, with no second tap
--   the pity:     "Legendary pity in N"
--   the shards:   the shards held and the featured items they buy (the same two taps)
--   the results:  after a roll, each item with a sparkle when new or "+N" shards when a duplicate
-- The odds page lists every item with its own chance under its rarity, and the notes. No timers, no hurry words.
-- (eventClear, issue 3587) the bells in the top right corner, the chances as coloured words with a worded Odds
-- button, the pity as a labelled bar card, the shard shop as a titled card of item tiles, and an odds page of white
-- cards in dark ink, one per rarity (clearTop and the pieces after it).
-- (globeKeep, issue 4287) the drawing is kept between opens, and new data builds again only the pieces that show it.
-- (topScrolls, issue 4591) on a phone the top line is the list's first row and scrolls away (UI/TopScroll).
--
--   GachaWindow.build(root)       makes the window once and returns its layer
--   GachaWindow.set(state)        the State below
--   GachaWindow.onRoll(fn)        fn(size) on a bells or free roll
--   GachaWindow.onRobux(fn)       fn(size) on a Robux price
--   GachaWindow.onShardBuy(fn)    fn(id) on a confirmed shard buy
--   GachaWindow.showOdds(on)      the odds page or the card (the UI gate's scene)
-- UI never fires remotes: GachaController does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuyGuardRules = require(Shared:WaitForChild("BuyGuardRules"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local EventGachaRules = require(Shared:WaitForChild("EventGachaRules"))
local GachaViewRules = require(Shared:WaitForChild("GachaViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))

local BuyGuard = require(script.Parent:WaitForChild("BuyGuard"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local ShortLook = require(script.Parent:WaitForChild("ShortLook"))
local SureButton = require(script.Parent:WaitForChild("SureButton"))
local TopScroll = require(script.Parent:WaitForChild("TopScroll"))
local Window = require(script.Parent:WaitForChild("Window"))

local GachaWindow = {}

GachaWindow.WINDOW = GachaViewRules.WINDOW

export type State = {
	bells: string, -- "1,240"
	sure: string, -- "Legendary pity in 7"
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
local PAGE_GAP = 10 -- design px between a page's top strip and its list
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

local CLEAR_FLAG = "eventClear" -- (issue 3587) the clear layout: see clearTop and the pieces after it
local KEEP_FLAG = "globeKeep" -- (issue 4287) the drawing kept between opens: keepOn, part

-- (globeKeep) what is drawn now: the whole drawing's key, and each kept piece with the key of all it shows
local drawnKey: string? = nil
local parts: { [string]: { key: string, gui: GuiObject? } } = {}

-- (globeTidy, issue 3753) no result tile row; the shard shop sits above the pity bar on the roll cards' beige
local function tidyOn(): boolean
	return LiveFlags.isOn("globeTidy")
end

-- (shardFit, issue 3852) A shard tile's "Buy?" confirm drops its word when a larger text size would push it past
-- the tile; at the normal size the word stays.
local function shardFitOn(): boolean
	return LiveFlags.isOn("shardFit")
end

local function isClear(): boolean
	return LiveFlags.isOn(CLEAR_FLAG)
end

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
	room: number?,
	snug: boolean?
): TextButton
	local b = picButton("Sure", "Check", SureButton.word(kind), s, parent, GREEN_TOP, GREEN_BOTTOM)
	if SureButton.isOn() then
		SureButton.dress(b, room, snug)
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

-- (rollNow, issue 3898; Derek 2026-12-22: "dont give a confirm for roll in snowglobe gacha just do it") One tap rolls.
-- A second tap within BuyGuardRules.GUARD, on any roll button, is a double tap and rolls nothing more.
local rolledAt: number? = nil
local function oneTap(b: TextButton, afford: boolean, go: () -> ())
	b.Activated:Connect(function()
		local now = os.clock()
		if not afford or not BuyGuardRules.allow(rolledAt, now) then
			return
		end
		rolledAt = now
		go()
	end)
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

local function anyRobux(): boolean
	for _, roll in state.rolls do
		if roll.robux then
			return true
		end
	end
	return false
end

local function rollCard(roll: GachaViewRules.Roll, s: Sizes, parent: Instance, order: number)
	local c = card(`Roll_{roll.size}`, parent, CARD_FILL, order)
	-- (eventClear) room for a Robux button only when some roll has one: no empty space under the price
	local buttons = if isClear() and not anyRobux() then 1 else 2
	c.Size = UDim2.fromOffset(
		math.floor((s.width - s.pad * 2 - s.gap * 4 - 16) / 3),
		s.big + s.pic + s.button * buttons + (if buttons == 1 then 36 else 48)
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
	local function go()
		fire(rollListeners, roll.size)
	end
	if LiveFlags.isOn("rollNow") then
		oneTap(b, roll.afford, go)
	else
		twoTaps(b, key, roll.afford, go)
	end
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

-- (eventClear, issue 3587; Derek 2026-12-19: "the bottom of the snow globe menu is poorly designed and the odds button
-- icon looks a little weird and inside the odds menu is also not designed easy to read/see", and "no need for the
-- bottom part of the menu to be so unclear also for gacha") The bells in the top right corner, the chances as
-- coloured words with a worded Odds button, the pity as a labelled bar card, the shard shop as a titled card of item
-- tiles, and an odds page of white cards in dark ink, one per rarity.
local CLEAR = {
	full = { tile = 172, line = 20, pity = 64 },
	short = { tile = 140, line = 17, pity = 52 },
}
local ROW_FILL = Color3.fromHex("FBF4FF")

-- Dark words on a light card.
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

-- A button of words alone ("Odds", "Back").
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
	list(b, true, 6)
	words(text, s.text, b, 1)
	return b
end

-- Something placed at the left or right of a strip, as wide as its contents.
local function side(
	name: string,
	parent: Instance,
	right: boolean,
	height: number,
	gap: number
): Frame
	local f = box(name, parent)
	f.AnchorPoint = Vector2.new(if right then 1 else 0, 0.5)
	f.Position = UDim2.new(if right then 1 else 0, if right then -4 else 4, 0.5, 0)
	f.AutomaticSize = Enum.AutomaticSize.X
	f.Size = UDim2.fromOffset(0, height)
	list(f, true, gap).HorizontalAlignment = if right
		then Enum.HorizontalAlignment.Right
		else Enum.HorizontalAlignment.Left
	return f
end

-- A white chip holding a picture and a count: the bells in the corner, the shards in the shop's head.
local function haveChip(
	name: string,
	pic: string,
	text: string,
	say: string,
	s: Sizes,
	parent: Instance,
	order: number
)
	local have = card(name, parent, Kit.WHITE, order)
	have.AutomaticSize = Enum.AutomaticSize.X
	have.Size = UDim2.fromOffset(0, s.button - 4)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 14)
	pad.Parent = have
	list(have, true, 6)
	icon(pic, s.button - 16, have, 1)
	words(text, s.text, have, 2)
	have:SetAttribute("Says", say)
end

-- The top strip: the chances and the Odds button on the left, the bells in the top right corner.
local function clearTop(s: Sizes, parent: Instance)
	local strip = box("Top", parent, 1)
	strip.Size = UDim2.new(1, 0, 0, s.button)
	local left = side("Chances", strip, false, s.button, s.gap + 4)
	-- (bigTextRows, issue 4459) Roblox's bigger text pushed Odds under the bells in the corner: the chances and Odds
	-- draw at the size they have for everyone else, so Odds stays in reach
	if LiveFlags.isOn("bigTextRows") then
		s = table.clone(s)
		s.small, s.text = Kit.keepText(s.small + 2) - 2, Kit.keepText(s.text)
	end
	for index, chip in GachaViewRules.chips() do
		local label = words(chip.text, s.small + 2, left, index)
		label.TextColor3 = Color3.fromHex(chip.colour)
		label:SetAttribute("Says", chip.text)
	end
	local odds = wordButton("Odds", "Odds", s, left, Kit.WHITE, Kit.CREAM, 10)
	odds:SetAttribute("Says", "Every item's chance")
	odds.Activated:Connect(function()
		GachaWindow.showOdds(true)
	end)
	local right = side("Corner", strip, true, s.button, 6)
	haveChip(
		"Have",
		GachaViewRules.BELL_ICON,
		state.bells,
		`You have {state.bells} bells`,
		s,
		right,
		1
	)
end

-- The pity: "Legendary pity in 7 rolls" beside a bar that fills as rolls go by without one.
local function clearPity(c: typeof(CLEAR.full), parent: Instance, order: number)
	local holder = box("SureRow", parent, order)
	holder.Size = UDim2.new(1, 0, 0, c.pity + 6)
	local f = card("Sure", holder, Kit.WHITE, 1)
	f.Position = UDim2.fromOffset(3, 3)
	f.Size = UDim2.new(1, -6, 0, c.pity)
	f:SetAttribute("Says", state.sure)
	local left = side("Words", f, false, c.pity, 8)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.Parent = left
	icon(GachaViewRules.LEGENDARY_ICON, c.pity - 16, left, 1)
	local n = tonumber(string.match(state.sure, "%d+")) or EventGachaRules.PITY
	ink(`{state.sure} {if n == 1 then "roll" else "rolls"}`, c.line + 2, left, 2)
	-- the bar: gold fills as the sure Legendary comes closer
	local done = math.clamp(EventGachaRules.PITY - n, 0, EventGachaRules.PITY)
	local bar = box("Bar", f)
	bar.AnchorPoint = Vector2.new(1, 0.5)
	bar.Position = UDim2.new(1, -14, 0.5, 0)
	bar.Size = UDim2.new(0.32, 0, 0, math.floor(c.pity * 0.45))
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = Kit.CREAM
	bar.ClipsDescendants = true
	Kit.corner(bar, UDim.new(0.5, 0))
	Kit.stroke(bar, 2)
	local fill = box("Fill", bar)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = Color3.fromHex(GachaViewRules.COLOUR.Legendary)
	RoundFill.set(fill, done / EventGachaRules.PITY) -- (barRound) inside the round ends
	Kit.corner(fill, UDim.new(0.5, 0))
	local count = ink(`{done}/{EventGachaRules.PITY}`, c.line, bar, 1)
	count.AnchorPoint = Vector2.new(0.5, 0.5)
	count.Position = UDim2.fromScale(0.5, 0.5)
	count.ZIndex = 3
end

-- One shard shop item: the picture, its name, then the price or a tick.
local function shardTile(
	f: GachaViewRules.Featured,
	s: Sizes,
	c: typeof(CLEAR.full),
	parent: Instance,
	order: number
)
	-- (globeTidy) white tiles on the beige shop card, so each item still stands out
	local t = card(`Featured_{f.id}`, parent, if tidyOn() then Kit.WHITE else Kit.CREAM, order)
	t:SetAttribute("Says", f.say)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = t
	list(t, false, 4).VerticalAlignment = Enum.VerticalAlignment.Top
	icon(f.icon, s.pic, t, 1)
	-- the name on up to two lines inside the tile ("Gingerbread counter" is wider than a phone tile)
	local name = ink(f.say, c.line - 2, t, 2)
	name.TextXAlignment = Enum.TextXAlignment.Center
	name.TextWrapped = true
	name.AutomaticSize = Enum.AutomaticSize.None
	name.Size = UDim2.new(1, -10, 0, math.ceil((c.line - 2) * 2.4))
	if f.owned then
		local mark = strip("Owned", t, 3, s.button, 4)
		icon("Check", s.button - 16, mark, 1)
		ink("Owned", c.line, mark, 2)
		return
	end
	local key = `shard{f.id}`
	local b = if isArmed(key)
		then (if shardFitOn()
			then sureButton("buy", s, t, c.tile, true)
			else sureButton("buy", s, t))
		else picButton(
			"Price",
			GachaViewRules.SHARD_ICON,
			tostring(f.shards),
			s,
			t,
			if f.afford then GOLD_TOP else shortTop(),
			if f.afford then GOLD_BOTTOM else shortBottom()
		)
	b.LayoutOrder = 3
	b:SetAttribute("Says", `{f.say} for {f.shards} shards`)
	twoTaps(b, key, f.afford, function()
		fire(shardListeners, f.id)
	end)
end

-- The shard shop: its name and the shards held on top, one plain line, then the items as tiles.
local function clearShards(s: Sizes, c: typeof(CLEAR.full), parent: Instance, order: number)
	local holder = box("ShardsRow", parent, order)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local room = Instance.new("UIPadding") -- the card's outline stays inside the scroll
	room.PaddingLeft, room.PaddingRight = UDim.new(0, 3), UDim.new(0, 3)
	room.PaddingTop, room.PaddingBottom = UDim.new(0, 3), UDim.new(0, 3)
	room.Parent = holder
	-- (globeTidy) the roll cards' beige, so the shop reads apart from the white pity bar
	local f = card("Shards", holder, if tidyOn() then CARD_FILL else Kit.WHITE, 1)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 10)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.Parent = f
	list(f, false, 6).VerticalAlignment = Enum.VerticalAlignment.Top
	local head = box("Head", f, 1)
	head.Size = UDim2.new(1, 0, 0, s.button)
	local title = side("Title", head, false, s.button, 6)
	icon(GachaViewRules.SHARD_ICON, s.button - 12, title, 1)
	words("Shard shop", s.text, title, 2)
	local right = side("Have", head, true, s.button, 6)
	ink("You have", c.line, right, 1)
	haveChip("Count", GachaViewRules.SHARD_ICON, state.shards, `{state.shards} shards`, s, right, 2)
	local help = ink("An item you already have turns into shards. Shards buy these:", c.line, f, 2)
	help.TextWrapped = true
	help.AutomaticSize = Enum.AutomaticSize.Y
	help.Size = UDim2.fromScale(1, 0)
	local g = box("Items", f, 3)
	g.AutomaticSize = Enum.AutomaticSize.Y
	g.Size = UDim2.fromScale(1, 0)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize =
		UDim2.fromOffset(c.tile, 12 + s.pic + 4 + math.ceil((c.line - 2) * 2.4) + 4 + s.button)
	grid.CellPadding = UDim2.fromOffset(s.gap + 4, s.gap)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = g
	for index, item in state.featured do
		shardTile(item, s, c, g, index)
	end
end

-- The odds page: a Back button and the heading, then one white card per rarity in dark ink, and the notes.
local function clearOdds(s: Sizes, c: typeof(CLEAR.full), parent: Instance)
	local top = box("Top", parent, 1)
	top.Size = UDim2.new(1, 0, 0, s.button)
	local left = side("Back", top, false, s.button, s.gap)
	local back = wordButton("Back", "Back", s, left, GREEN_TOP, GREEN_BOTTOM, 1)
	back:SetAttribute("Says", "Back to the rolls")
	back.Activated:Connect(function()
		GachaWindow.showOdds(false)
	end)
	words(GachaViewRules.oddsHead(), s.text, left, 2)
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
	list(inside, false, s.gap + 2).VerticalAlignment = Enum.VerticalAlignment.Top
	local room = Instance.new("UIPadding")
	room.PaddingLeft, room.PaddingRight = UDim.new(0, 3), UDim.new(0, 3)
	room.PaddingTop, room.PaddingBottom = UDim.new(0, 3), UDim.new(0, 3)
	room.Parent = inside
	local rowH = s.icon + 10
	for order, chip in GachaViewRules.chips() do
		local colour = Color3.fromHex(chip.colour)
		local f = card(`Rarity_{chip.rarity}`, inside, Kit.WHITE, order, colour)
		f.AutomaticSize = Enum.AutomaticSize.Y
		f.Size = UDim2.fromScale(1, 0)
		list(f, false, 0).VerticalAlignment = Enum.VerticalAlignment.Top
		-- the head: the rarity's colour, its name and its total chance
		-- inset pieces with their own round corners: a square fill would poke out of the card's round corners
		local inset = Instance.new("UIPadding")
		inset.PaddingTop, inset.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
		inset.PaddingLeft, inset.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)
		inset.Parent = f
		local head = box("Head", f, 0)
		head.BackgroundTransparency = 0
		head.BackgroundColor3 = colour
		head.Size = UDim2.new(1, 0, 0, s.icon + 12)
		Kit.corner(head, UDim.new(0, 12))
		local name = words(chip.text, s.text, head, 1)
		name.AnchorPoint = Vector2.new(0, 0.5)
		name.Position = UDim2.new(0, 14, 0.5, 0)
		head:SetAttribute("Says", chip.text)
		local n = 0
		for _, r in GachaViewRules.odds() do
			if r.rarity == chip.rarity then
				n += 1
				local line = box(`Item_{r.id}`, f, n)
				line.Size = UDim2.new(1, 0, 0, rowH)
				line.BackgroundTransparency = if n % 2 == 0 then 0 else 1
				line.BackgroundColor3 = ROW_FILL
				Kit.corner(line, UDim.new(0, 10))
				line:SetAttribute("Says", `{r.say} {r.text}`)
				local pic = box("Pic", line)
				pic.AnchorPoint = Vector2.new(0, 0.5)
				pic.Position = UDim2.new(0, 14, 0.5, 0)
				pic.Size = UDim2.fromOffset(s.icon, s.icon)
				Icons.draw(r.icon, pic)
				local label = ink(r.say, c.line + 2, line, 1)
				label.AnchorPoint = Vector2.new(0, 0.5)
				label.Position = UDim2.new(0, 26 + s.icon, 0.5, 0)
				local chance = ink(r.text, c.line + 2, line, 2)
				chance.AnchorPoint = Vector2.new(1, 0.5)
				chance.Position = UDim2.new(1, -16, 0.5, 0)
				chance.TextXAlignment = Enum.TextXAlignment.Right
				local bearing = Instance.new("UIPadding") -- the first digit's side bearing stays inside the row
				bearing.PaddingLeft = UDim.new(0, 3)
				bearing.Parent = chance
			end
		end
	end
	local notes = card("Notes", inside, Kit.CREAM, 10)
	notes.AutomaticSize = Enum.AutomaticSize.Y
	notes.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	pad.Parent = notes
	list(notes, false, 6).HorizontalAlignment = Enum.HorizontalAlignment.Left
	for index, note in GachaViewRules.NOTES do
		local label = ink(note, c.line, notes, index)
		label.TextWrapped = true
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.Size = UDim2.fromScale(1, 0)
	end
end

-- (globeKeep) Everything a value holds, as one string: equal strings draw the same piece.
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

-- (globeKeep) Only the clear layout is kept; the old one is drawn whole each time, as before.
local function keepOn(): boolean
	return LiveFlags.isOn(KEEP_FLAG) and isClear()
end

-- (globeKeep) Draws the piece `name` into `parent` unless it already stands there with the same `key`. A nil key
-- takes the piece away.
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

-- (globeKeep) What every piece reads beside the state: the screen, the player's text size and the looks behind a
-- switch. When one changes, the whole window is drawn again.
local function screenKey(s: Sizes, short: boolean, scale: number): string
	return keyOf({
		short,
		scale,
		s.button,
		Kit.drawnSize(100),
		Comfort.textAdded(),
		tostring(shortTop()),
		tostring(shortBottom()),
		SureButton.isOn(),
		tidyOn(),
		shardFitOn(),
		LiveFlags.isOn("rollNow"),
		LiveFlags.isOn("barRound"),
		TopScroll.on(short),
		GachaViewRules.oddsHead(),
	} :: { any })
end

-- (globeKeep) The page `name` of the kept window, made the first time; the other page is hidden, not destroyed.
local function page(name: string, holder: Frame, gap: number): Frame
	for _, each in { "RollsPage", "OddsPage" } do
		local other = holder:FindFirstChild(each) :: Frame?
		if other then
			other.Visible = each == name
		end
	end
	local found = holder:FindFirstChild(name) :: Frame?
	if found then
		return found
	end
	local f = box(name, holder)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.Size = UDim2.fromScale(1, 0)
	list(f, false, gap)
	return f
end

-- The scroll the rolls, pity, shards and results stand in, under the chances, so the window stays on a phone's
-- screen. Returns the frame its rows go into. `topIn`: (topScrolls) the top line is a row of it, so the list takes
-- that line's room as well.
local function bodyList(s: Sizes, parent: Instance, topIn: boolean): Frame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Body"
	scroll.LayoutOrder = 2
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Size = UDim2.new(1, 0, 0, s.body + (if topIn then s.button + PAGE_GAP else 0))
	scroll.Parent = parent
	local body = box("Inside", scroll)
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.Size = UDim2.new(1, -10, 0, 0)
	list(body, false, s.gap).VerticalAlignment = Enum.VerticalAlignment.Top
	-- (issue 3253) the roll cards are the list's first row and, before any roll, its last rows end at the list's
	-- bottom: a 3 px outline needs room inside the scrolling list's edges, which clip it
	local edge = Instance.new("UIPadding")
	edge.PaddingTop, edge.PaddingBottom = UDim.new(0, LIST_EDGE), UDim.new(0, LIST_EDGE)
	edge.Parent = body
	return body
end

local function rollsStrip(s: Sizes, body: Instance): Frame
	local rolls = strip("Rolls", body, 2, 0, s.gap)
	rolls.AutomaticSize = Enum.AutomaticSize.XY
	return rolls
end

-- (globeKeep) The clear layout, each piece drawn again only when what it shows changed.
local function keptRefresh(s: Sizes, c: typeof(CLEAR.full), holder: Frame, topIn: boolean)
	if oddsOpen then
		local odds = page("OddsPage", holder, PAGE_GAP)
		if odds:FindFirstChild("Odds") == nil then
			clearOdds(s, c, odds) -- the same for everyone: drawn once
		end
		return
	end
	local rollsPage = page("RollsPage", holder, PAGE_GAP)
	if not topIn then
		part("Top", state.bells, rollsPage, function()
			clearTop(s, rollsPage)
		end)
	end
	local scroll = rollsPage:FindFirstChild("Body")
	local body: Frame = if scroll
		then scroll:FindFirstChild("Inside") :: Frame
		else bodyList(s, rollsPage, topIn)
	if topIn then
		part("Top", state.bells, body, function()
			clearTop(s, body)
		end)
	end
	local rolls = (body:FindFirstChild("Rolls") :: Frame?) or rollsStrip(s, body)
	local robux = anyRobux()
	for index, roll in state.rolls do
		local key = keyOf({ roll, index, robux, s.width, isArmed(`roll{roll.size}`) } :: { any })
		part(`Roll_{roll.size}`, key, rolls, function()
			rollCard(roll, s, rolls, index)
		end)
	end
	local tidy = tidyOn()
	local shardArmed: { boolean } = {}
	for index, item in state.featured do
		shardArmed[index] = isArmed(`shard{item.id}`)
	end
	local shop = keyOf({ state.shards, state.featured, shardArmed } :: { any })
	part("ShardsRow", shop, body, function()
		clearShards(s, c, body, if tidy then 3 else 6)
	end)
	part("SureRow", state.sure, body, function()
		clearPity(c, body, if tidy then 4 else 3)
	end)
	local got = if tidy or #state.results == 0 then nil else keyOf(state.results)
	part("Results", got, body, function()
		resultsRow(s, body)
	end)
end

-- (globeKeep) A page comes up scrolled to its top, as a page drawn fresh does.
local function toTop()
	local holder = content
	if holder == nil or not keepOn() then
		return
	end
	for _, piece in holder:GetDescendants() do
		if piece:IsA("ScrollingFrame") then
			(piece :: ScrollingFrame).CanvasPosition = Vector2.zero
		end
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
	local clear = isClear()
	local c = if short then CLEAR.short else CLEAR.full
	local topIn = clear and TopScroll.on(short)
	local key = if keepOn() then screenKey(s, short, scale) else nil
	if key ~= nil and key == drawnKey then
		keptRefresh(s, c, holder, topIn)
		return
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
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, s.pad), UDim.new(0, s.pad)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, s.pad), UDim.new(0, s.pad)
	end
	if key ~= nil then
		keptRefresh(s, c, holder, topIn)
		return
	end
	if oddsOpen then
		if clear then
			clearOdds(s, c, holder)
		else
			oddsPage(s, holder)
		end
		return
	end
	if not clear then
		chipsRow(s, holder)
	elseif not topIn then
		clearTop(s, holder)
	end
	local body = bodyList(s, holder, topIn)
	if topIn then
		clearTop(s, body)
	end
	local rolls = rollsStrip(s, body)
	for index, roll in state.rolls do
		rollCard(roll, s, rolls, index)
	end
	if clear then
		if tidyOn() then
			-- (globeTidy) the shard shop right under the rolls, the pity after it, no result row
			clearShards(s, c, body, 3)
			clearPity(c, body, 4)
			return
		end
		clearPity(c, body, 3)
		resultsRow(s, body)
		clearShards(s, c, body, 6)
		return
	end
	local sure = strip("Sure", body, 3, s.icon, 6)
	icon(GachaViewRules.LEGENDARY_ICON, s.icon, sure, 1)
	words(state.sure, s.small, sure, 2).TextColor3 = Kit.WHITE
	sure:SetAttribute("Says", state.sure)
	shardsRow(s, body)
	if not tidyOn() then
		resultsRow(s, body)
	end
end

function GachaWindow.set(new: State)
	state = new
	GachaWindow.refresh()
end

function GachaWindow.showOdds(on: boolean)
	oddsOpen = on
	GachaWindow.refresh()
	toTop()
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
		toTop()
	end)
	local holder = box("Globe", w.body)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.Size = UDim2.fromScale(1, 0)
	local pad = Instance.new("UIPadding")
	pad.Parent = holder
	list(holder, false, PAGE_GAP)
	content = holder
	Window.onTextSize(w.layer, GachaWindow.refresh)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(GachaWindow.refresh)
	end
	return w.layer
end

return GachaWindow
