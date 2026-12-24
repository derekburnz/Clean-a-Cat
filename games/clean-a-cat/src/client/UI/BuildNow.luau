--!strict
-- BuildNow: the pieces that make a build in progress plain to see in the Build window (switch buildNow, issue 4023;
-- Derek 2026-12-22: "make the in progress builds more obvious"). The rules, the words and the layout maths are in
-- shared/BuildNowRules. Three pieces, all pictures first: a wide card that is itself a thick progress bar (the strip
-- at the window's top), a thick bar with the time inside (the build's own row and the Spa Level card), and the
-- hammer badge that marks whatever is being built. Nothing here is pressed: a running build only shows.
--
--   BuildNow.on()                                    whether the switch is on
--   BuildNow.shows(item)                             whether the build of `item` is running and drawn this way
--   BuildNow.mark(tile, side)                        a piece being built: its tile blush, the hammer on its corner
--   BuildNow.card(pill, order, height, width, holder, rocks)   the strip's card for one running build
--   BuildNow.bar(parent, item, width, height, text)  a bar with the time inside for the build of item `item`
--   BuildNow.column(card, item, width, height, word, text)   a running row's right end: the hammer, "Building", the bar
--   BuildNow.badge(parent, side)                     the hammer badge, `side` design px across
--   BuildNow.rowSay(say), BuildNow.nextSay(line, icon)   the row's and the Spa Level card's words (BuildNowRules)
--   BuildNow.tick(pills)                             HUD/BuildTracker's pills, on each of its redraws: every card and
--                                                    bar drawn here moves on in place, nothing is drawn again
--   BuildNow.building(icon)                          whether a running build's picture is `icon`
--   BuildNow.onChanged(fn)                           fn() when the running builds change (the rows draw again)
--   BuildNow.one()                                   (buildOne, issue 4141) whether the strip alone carries a
--                                                    build's bar and its finish tap
--   BuildNow.state(card, ready, width, height, word) (buildOne) a row's right end with no bar and no button: the
--                                                    hammer and "Building", or the tick and "Ready"
--   BuildNow.ready(pill, order, height, width, holder, look)   (buildOne) the strip's bar for a ready build: a
--                                                    button laid out as a running card is
--
-- With the switch off nothing here runs: the callers ask BuildNow.on() or BuildNow.shows() first. The running
-- builds come from HUD/BuildTracker's pills (BuildNow.tick), so a row or piece shows this way only once its build is
-- among them, and a bar is never drawn without its time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildNowRules = require(Shared:WaitForChild("BuildNowRules"))
local BuildOneRules = require(Shared:WaitForChild("BuildOneRules"))
local BuildTrackRules = require(Shared:WaitForChild("BuildTrackRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local BuildNow = {}

local TRACK = Color3.fromHex("FFE3EE") -- blush: the part still to build
local FILL = Color3.fromHex("F0679C") -- pink: the part built (the old thin bar's pink)
local TILE = Color3.fromHex("8CC8F0") -- the Build window's picture tile
local NAME_TEXT = 22 -- design px
local TIME_TEXT = 26 -- design px: the time is the card's biggest word
local STACK_TEXT = 20 -- design px: a ready bar's name over its words, when one line has no room (buildOne)
local OUTLINE = 3 -- Kit.outlined's ink outline, each side
local WORD_SLACK = 1.2 -- a phone draws words about 15% wider than TextService measures (issue 2483)
local TILE_INSET = 5 -- design px between the card's rim and its picture
local WORDS_GAP = 8 -- design px from the picture to the name, and between the name and the time
local END_ROOM = 0.32 -- of the card's height: the time keeps clear of the card's round end
local BADGE_SHARE = 0.56 -- the hammer badge, of the picture it marks
local ROCK = 14 -- degrees the hammer rocks each way
local ROCK_TIME = 0.45

type Pill = BuildTrackRules.Pill
type Live = {
	item: string,
	fill: Frame,
	time: TextLabel,
	ratio: number, -- the bar's height over its width
	name: TextLabel?, -- a card's name, which gives way to a longer time
	room: number?, -- a card's words room in design px
}

local live: { Live } = {} -- every card and bar drawn and not destroyed yet
local latest: { [string]: Pill } = {} -- the running builds by item, as of the last tick
local icons: { [string]: boolean } = {} -- their pictures
local running = "" -- their items in order: a change draws the rows again
local listeners: { () -> () } = {}

function BuildNow.on(): boolean
	return LiveFlags.isOn(BuildNowRules.FLAG)
end

-- Whether the build of `item` is running and known here, so its row draws the hammer and the bar.
function BuildNow.shows(item: string): boolean
	return latest[item] ~= nil and BuildNow.on()
end

-- (buildOne, issue 4141; Derek 2026-12-23: "just onl;y use the top one") whether the strip at the window's top is
-- the one place a build's bar and its finish tap live.
function BuildNow.one(): boolean
	return BuildOneRules.on(LiveFlags.isOn)
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function measure(text: string, size: number): number
	return TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(2000, 200)).X * WORD_SLACK
		+ OUTLINE * 2
		+ 2
end

-- Sets a fill to the pill's share done, then glides it to where it will be a second on, so the once-a-second tick
-- reads as one smooth fill. Under reduced motion it steps.
local function move(fill: Frame, ratio: number, pill: Pill)
	fill.Size = UDim2.fromScale(BuildNowRules.fill(pill.done, ratio), 1)
	local total = pill.total
	if total == nil or Comfort.reducedMotion() then
		return
	end
	local after = math.min(1, pill.done + 1 / total)
	TweenService:Create(
		fill,
		TweenInfo.new(1, Enum.EasingStyle.Linear),
		{ Size = UDim2.fromScale(BuildNowRules.fill(after, ratio), 1) }
	):Play()
end

-- One card or bar as its build stands now: the fill, the time, and on a card the room the name and the time share.
local function show(entry: Live, pill: Pill)
	-- the bar as it is laid out now: a caller may size it by its parent's width
	local track = entry.fill.Parent
	if track and track:IsA("GuiObject") then
		local size = (track :: GuiObject).AbsoluteSize
		if size.X > 0 and size.Y > 0 then
			entry.ratio = size.Y / size.X
		end
	end
	move(entry.fill, entry.ratio, pill)
	entry.fill.Visible = true
	local time = entry.time
	if time.Text ~= pill.say then
		time.Text = pill.say
	end
	local name, room = entry.name, entry.room
	if name and room then
		local nameWide, timeWide = BuildNowRules.split(
			room,
			measure(name.Text, NAME_TEXT) + WORDS_GAP,
			measure(pill.say, TIME_TEXT)
		)
		time.Size = UDim2.new(0, timeWide, 1, 0)
		name.Size = UDim2.new(0, math.max(0, nameWide - WORDS_GAP), 1, 0)
	end
end

-- White outlined words in a box of their own: they shrink to fit it and never spill.
local function outlined(name: string, parent: Instance, size: number): TextLabel
	local label = Kit.outlined(name, parent)
	label.AutomaticSize = Enum.AutomaticSize.None
	label.TextSize = size
	Kit.shrinkToFit(label, size)
	return label
end

-- The hammer badge: a white disc with an ink edge and the Build button's hammer, `side` design px across. The mark
-- for "being built", the same on the card, the row and the Spa Level piece. Returns the disc.
function BuildNow.badge(parent: Instance, side: number, tick: boolean?): Frame
	local disc = frame(if tick then "Tick" else "Hammer", parent)
	disc.Size = UDim2.fromOffset(side, side)
	disc.BackgroundTransparency = 0
	disc.BackgroundColor3 = Kit.WHITE
	Kit.corner(disc, UDim.new(0.5, 0))
	Kit.stroke(disc, 2)
	local art = frame("Art", disc)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.78, 0.78)
	-- (buildOne) the same disc with a tick: a build whose time is up
	Icons.draw(if tick then BuildOneRules.READY_ICON else BuildNowRules.ICON, art)
	return disc
end

-- Marks a small picture tile `side` design px across as being built: the tile in the bar's blush and the hammer
-- badge on its lower corner, where a built piece wears its tick.
function BuildNow.mark(tile: GuiObject, side: number)
	tile.BackgroundColor3 = TRACK
	local badge = BuildNow.badge(tile, math.floor(side * 0.6))
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(1, 1)
	badge.ZIndex = tile.ZIndex + 3
end

-- Rocks a badge's hammer, a picture and no words, until the badge goes. One loop for the strip, on the first card,
-- and none while a finished build's arrow bobs there or under reduced motion (the caller decides).
local function rock(disc: Frame)
	local art = disc:FindFirstChild("Art")
	if art == nil or not art:IsA("GuiObject") then
		return
	end
	local picture = art :: GuiObject
	picture.Rotation = -ROCK
	local tween = TweenService:Create(
		picture,
		TweenInfo.new(ROCK_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Rotation = ROCK }
	)
	tween:Play()
	disc.Destroying:Connect(function()
		tween:Cancel()
	end)
end

-- The strip's card for a running build: the whole card is the bar. Its picture on the sky tile with the hammer badge,
-- its name, the time left at the far end, all over a pink fill that grows from the picture. `width` and `height` in
-- design px; `rocks` rocks the hammer. Not a button: nothing happens on a tap, so nothing looks pressable.
function BuildNow.card(
	pill: Pill,
	order: number,
	height: number,
	width: number,
	holder: Instance,
	rocks: boolean
): Frame
	local card = frame(`Pill_{pill.slot}`, holder)
	card.LayoutOrder = order
	card.Size = UDim2.fromOffset(width, height)
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = TRACK
	card:SetAttribute("Says", `{BuildNowRules.WORD}: {pill.name}, {pill.say}`)
	Kit.corner(card, UDim.new(0, math.floor(height / 2)))
	local edge = Kit.stroke(card, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local fill = frame("Fill", card)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = FILL
	Kit.corner(fill, UDim.new(0, math.floor(height / 2)))

	local tileSide = height - TILE_INSET * 2
	local tile = frame("Tile", card)
	tile.AnchorPoint = Vector2.new(0, 0.5)
	tile.Position = UDim2.new(0, TILE_INSET, 0.5, 0)
	tile.Size = UDim2.fromOffset(tileSide, tileSide)
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = TILE
	tile.ZIndex = 2
	Kit.corner(tile, UDim.new(1, 0))
	Kit.stroke(tile, 2)
	local art = frame("Art", tile)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.8, 0.8)
	art.ZIndex = 2
	Icons.draw(pill.icon, art)
	local count = pill.count
	if count then
		-- a folded card stands for several builds: how many, on the picture's top corner
		local number = Instance.new("TextLabel")
		number.Name = "Count"
		number.AnchorPoint = Vector2.new(0, 0)
		number.Position = UDim2.fromOffset(-4, -4)
		number.Size = UDim2.fromOffset(tileSide // 2, tileSide // 2)
		number.BackgroundColor3 = Kit.INK
		number.TextColor3 = Kit.WHITE
		number.Font = Kit.FONT
		number.TextSize = 16
		number.Text = tostring(count)
		number.ZIndex = 3
		Kit.minText(number)
		Kit.corner(number, UDim.new(1, 0))
		number.Parent = tile
	end
	-- the hammer on the picture's lower corner, inside the card's rim
	local badgeSide = math.floor(tileSide * BADGE_SHARE)
	local badge = BuildNow.badge(tile, badgeSide)
	badge.AnchorPoint = Vector2.new(1, 1)
	badge.Position = UDim2.new(1, 6, 1, TILE_INSET - 1)
	badge.ZIndex = 3
	if rocks then
		rock(badge)
	end

	local left = TILE_INSET + tileSide + WORDS_GAP
	local endRoom = math.ceil(height * END_ROOM)
	local room = math.max(0, width - left - endRoom)
	local name = outlined("Name", card, NAME_TEXT)
	name.AnchorPoint = Vector2.new(0, 0.5)
	name.Position = UDim2.new(0, left, 0.5, 0)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.ZIndex = 2
	name.Text = pill.name
	local time = outlined("Time", card, TIME_TEXT)
	time.AnchorPoint = Vector2.new(1, 0.5)
	time.Position = UDim2.new(1, -endRoom, 0.5, 0)
	time.TextXAlignment = Enum.TextXAlignment.Right
	time.ZIndex = 2

	local entry: Live = {
		item = pill.item,
		fill = fill,
		time = time,
		ratio = if width > 0 then height / width else 1,
		name = name,
		room = room,
	}
	table.insert(live, entry)
	show(entry, pill)
	return card
end

-- A thick bar with the time left inside it, for the build of `item`: where a row's button was, and on the Spa Level
-- card while the level itself is built. `width` and `height` in design px, `text` the time's size. It fills at once
-- when the build is known and stays an empty bar until the next tick when it is not.
function BuildNow.bar(
	parent: Instance,
	item: string,
	width: number,
	height: number,
	text: number
): Frame
	local track = frame("NowBar", parent)
	track.Size = UDim2.fromOffset(width, height)
	track.BackgroundTransparency = 0
	track.BackgroundColor3 = TRACK
	Kit.corner(track, UDim.new(0.5, 0))
	Kit.stroke(track, 2)
	local fill = frame("Fill", track)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = FILL
	fill.Visible = false
	Kit.corner(fill, UDim.new(0.5, 0))
	local time = outlined("Time", track, text)
	time.AnchorPoint = Vector2.new(0.5, 0.5)
	time.Position = UDim2.fromScale(0.5, 0.5)
	time.Size = UDim2.new(1, -height, 1, 0) -- clear of both round ends
	time.TextXAlignment = Enum.TextXAlignment.Center
	time.ZIndex = fill.ZIndex + 1
	time.Text = ""
	local entry: Live = {
		item = item,
		fill = fill,
		time = time,
		ratio = if width > 0 then height / width else 1,
	}
	table.insert(live, entry)
	local pill = latest[item]
	if pill then
		show(entry, pill)
	end
	return track
end

-- A running build's row, where its button was: the hammer and "Building" over the bar with the time. `width` and
-- `height` in design px (the button's own room), `word` and `text` the sizes of the word and of the time. Returns the
-- room it takes at the row's right end.
function BuildNow.column(
	card: Instance,
	item: string,
	width: number,
	height: number,
	word: number,
	text: number
): number
	local column = frame("Now", card)
	column.AnchorPoint = Vector2.new(1, 0.5)
	column.Position = UDim2.fromScale(1, 0.5)
	column.Size = UDim2.fromOffset(width, height)
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stack.VerticalAlignment = Enum.VerticalAlignment.Center
	stack.Padding = UDim.new(0, 4)
	stack.Parent = column
	-- both lines fit the row: on a low row the word and the time step down together
	local fit = math.max(8, (height - 4 - 18) // 2)
	local wordSize: number = math.min(word, fit)
	local timeSize: number = math.min(text, fit)
	local badgeSide = wordSize + 8
	local wordWide =
		math.min(math.ceil(measure(BuildNowRules.WORD, wordSize)), width - badgeSide - 4)
	local line = frame("Line", column)
	line.LayoutOrder = 1
	line.Size = UDim2.fromOffset(badgeSide + 4 + wordWide, badgeSide)
	local badge = BuildNow.badge(line, badgeSide)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.fromScale(0, 0.5)
	local label = Instance.new("TextLabel")
	label.Name = "Word"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(1, 0.5)
	label.Position = UDim2.fromScale(1, 0.5)
	label.Size = UDim2.fromOffset(wordWide, badgeSide)
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = BuildNowRules.WORD
	Kit.minText(label)
	Kit.shrinkToFit(label, wordSize)
	label.Parent = line
	local bar = BuildNow.bar(column, item, width, timeSize + 10, timeSize)
	bar.LayoutOrder = 2
	return width + 8
end

-- (buildOne, issue 4141) A build's row with nothing of its own to watch or press, where its button was: the hammer
-- and "Building" while it is built, the tick and "Ready" once its time is up. The bar, the time and the finish tap
-- are the strip's alone. A picture and a word, nothing pressable. `width` and `height` in design px (the button's
-- own room), `word` the word's size. Returns the room it takes at the row's right end.
function BuildNow.state(
	card: Instance,
	ready: boolean,
	width: number,
	height: number,
	word: number
): number
	local says = if ready then BuildOneRules.READY_WORD else BuildNowRules.WORD
	local wordSize: number = math.min(word, math.max(8, height - 26))
	local badgeSide = math.min(wordSize + 14, height)
	local wordWide = math.min(math.ceil(measure(says, wordSize)), width - badgeSide - 6)
	local line = frame("State", card)
	line.AnchorPoint = Vector2.new(1, 0.5)
	line.Position = UDim2.fromScale(1, 0.5)
	line.Size = UDim2.fromOffset(badgeSide + 6 + wordWide, badgeSide)
	line:SetAttribute("Says", says)
	local badge = BuildNow.badge(line, badgeSide, ready)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.fromScale(0, 0.5)
	local label = Instance.new("TextLabel")
	label.Name = "Word"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(1, 0.5)
	label.Position = UDim2.fromScale(1, 0.5)
	label.Size = UDim2.fromOffset(wordWide, badgeSide)
	label.Font = Kit.FONT
	label.TextColor3 = if ready then Kit.TICK_STRONG else Kit.INK
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = says
	Kit.minText(label)
	Kit.shrinkToFit(label, wordSize)
	label.Parent = line
	return badgeSide + 6 + wordWide + 8
end

export type ReadyLook = {
	fill: Color3, -- the bar's green
	edge: Color3, -- its rim, and the picture's
	rim: number, -- the rim's thickness
	arrow: string?, -- HUD/Icons: the picture that bobs at the far end, pointing back at the words; nil for none
	turn: number, -- the arrow picture's rotation so that it points left
	bob: number, -- design px it moves toward the words
}

-- (buildOne, issue 4141; Derek 2026-12-23: "make the finish bar the full thing (like how the building in progress bar
-- shows)") The strip's bar for a build whose time is up, laid out as a running build's card is: its picture with a
-- tick on the corner, its name, and at the far end the tick and "Tap to finish" in the card's big words, then the
-- arrow that bobs toward them. Unlike the card it is a button: the one tap that finishes the build (the caller
-- connects it). `width` and `height` in design px; the colours and the arrow are the caller's (HUD/BuildTracker's
-- ready pill wears the same).
function BuildNow.ready(
	pill: Pill,
	order: number,
	height: number,
	width: number,
	holder: Instance,
	look: ReadyLook
): TextButton
	local button = Instance.new("TextButton")
	button.Name = `Pill_{pill.slot}`
	button.Text = ""
	button.AutoButtonColor = true
	button.LayoutOrder = order
	button.Size = UDim2.fromOffset(width, height)
	button.BackgroundColor3 = look.fill
	button.BorderSizePixel = 0
	button:SetAttribute("Says", `{pill.name}, {pill.say}`)
	Kit.corner(button, UDim.new(0, math.floor(height / 2)))
	local edge = Kit.stroke(button, look.rim)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = look.edge

	local tileSide = height - TILE_INSET * 2
	local tile = frame("Tile", button)
	tile.AnchorPoint = Vector2.new(0, 0.5)
	tile.Position = UDim2.new(0, TILE_INSET, 0.5, 0)
	tile.Size = UDim2.fromOffset(tileSide, tileSide)
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = Kit.WHITE
	Kit.corner(tile, UDim.new(1, 0))
	Kit.stroke(tile, 2)
	local art = frame("Art", tile)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.8, 0.8)
	Icons.draw(pill.icon, art)
	local count = pill.count
	if count then
		local number = Instance.new("TextLabel")
		number.Name = "Count"
		number.Position = UDim2.fromOffset(-4, -4)
		number.Size = UDim2.fromOffset(tileSide // 2, tileSide // 2)
		number.BackgroundColor3 = Kit.INK
		number.TextColor3 = Kit.WHITE
		number.Font = Kit.FONT
		number.TextSize = 16
		number.Text = tostring(count)
		number.ZIndex = 3
		Kit.minText(number)
		Kit.corner(number, UDim.new(1, 0))
		number.Parent = tile
	end
	-- the tick on the picture's lower corner, where a running card wears its hammer
	local badge = BuildNow.badge(tile, math.floor(tileSide * BADGE_SHARE), true)
	badge.AnchorPoint = Vector2.new(1, 1)
	badge.Position = UDim2.new(1, 6, 1, TILE_INSET - 1)
	badge.ZIndex = 3

	local left = TILE_INSET + tileSide + WORDS_GAP
	local endRoom = math.ceil(height * END_ROOM)
	local picture = look.arrow
	local arrowSide = if picture then tileSide - 6 else 0
	local arrowRoom = if picture then arrowSide + look.bob + WORDS_GAP else 0
	local room = math.max(0, width - left - endRoom - arrowRoom)
	local nameNeeds = measure(pill.name, NAME_TEXT) + WORDS_GAP
	local sayNeeds = measure(pill.say, TIME_TEXT)
	local stacked = not BuildOneRules.oneLine(room, nameNeeds, sayNeeds)
	if
		stacked
		and picture
		and math.max(measure(pill.name, STACK_TEXT), measure(pill.say, STACK_TEXT)) > room
	then
		-- a narrow bar with a long name: the words come first, so the arrow gives them its room (the gold rim and
		-- the tick still mark the bar)
		picture = nil
		arrowRoom = 0
		room = math.max(0, width - left - endRoom)
	end
	local name = outlined("Name", button, NAME_TEXT)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = pill.name
	local say = outlined("Say", button, TIME_TEXT)
	say.Text = pill.say
	if not stacked then
		local nameWide, sayWide = BuildNowRules.split(room, nameNeeds, sayNeeds)
		name.AnchorPoint = Vector2.new(0, 0.5)
		name.Position = UDim2.new(0, left, 0.5, 0)
		name.Size = UDim2.new(0, math.max(0, nameWide - WORDS_GAP), 1, 0)
		say.AnchorPoint = Vector2.new(1, 0.5)
		say.Position = UDim2.new(1, -(endRoom + arrowRoom), 0.5, 0)
		say.Size = UDim2.new(0, sayWide, 1, 0)
		say.TextXAlignment = Enum.TextXAlignment.Right
	else
		-- no room for both on one line (a ready bar beside a running card, a phone): the name over the words, as
		-- the pill it replaces had them, so neither is cut short
		local half = (height - 8) // 2
		name.Position = UDim2.fromOffset(left, 4)
		name.Size = UDim2.fromOffset(room, half)
		say.Position = UDim2.fromOffset(left, 4 + half)
		say.Size = UDim2.fromOffset(room, half)
		say.TextXAlignment = Enum.TextXAlignment.Left
		Kit.shrinkToFit(name, STACK_TEXT)
		Kit.shrinkToFit(say, STACK_TEXT)
	end
	if picture then
		local arrow = frame("Nudge", button)
		arrow.AnchorPoint = Vector2.new(1, 0.5)
		arrow.Position = UDim2.new(1, -endRoom, 0.5, 0)
		arrow.Size = UDim2.fromOffset(arrowSide, arrowSide)
		arrow.Rotation = look.turn
		Icons.draw(picture, arrow)
		if not Comfort.reducedMotion() then
			local bob = TweenService:Create(
				arrow,
				TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Position = UDim2.new(1, -endRoom - look.bob, 0.5, 0) }
			)
			bob:Play()
			-- (issue 4031) the strip is drawn again on every change: an endless tween goes with its arrow
			arrow.Destroying:Connect(function()
				bob:Cancel()
			end)
		end
	end
	button.Parent = holder
	return button
end

-- (buildOne) A ready row's small line without its finish words (BuildOneRules.readySay), and the words a card says
-- in place of a bar or a button of its own.
function BuildNow.readySay(say: string): string
	return BuildOneRules.readySay(say)
end

BuildNow.WORD = BuildNowRules.WORD
BuildNow.READY_WORD = BuildOneRules.READY_WORD

-- A running row's small line without its countdown, which the row's bar carries (BuildNowRules.rowSay).
function BuildNow.rowSay(say: string): string
	return BuildNowRules.rowSay(say)
end

-- The Spa Level card's "Next: ..." line while the piece it names, the one with the picture `icon`, is being built.
function BuildNow.nextSay(line: string, icon: string?): string
	return BuildNowRules.nextSay(line, icon ~= nil and BuildNow.building(icon))
end

-- The running builds, from HUD/BuildTracker on each of its redraws (once a second while one runs). Every card and
-- bar still standing moves on in place; the ones destroyed since are forgotten. When the set of running builds
-- changes, the listeners run once the caller is done, so the Build window draws its rows with the new set.
function BuildNow.tick(pills: { Pill })
	table.clear(latest)
	table.clear(icons)
	local key = ""
	for _, pill in pills do
		if not pill.ready then
			latest[pill.item] = pill
			icons[pill.icon] = true
			key ..= pill.item .. "|"
		end
	end
	for index = #live, 1, -1 do
		local entry = live[index]
		if entry.fill.Parent == nil then
			table.remove(live, index)
		else
			local pill = latest[entry.item]
			if pill then
				show(entry, pill)
			end
		end
	end
	if key ~= running then
		running = key
		for _, fn in listeners do
			task.defer(fn)
		end
	end
end

-- Whether a build with the picture `icon` is running: the Spa Level card marks that piece with the hammer.
function BuildNow.building(icon: string): boolean
	return icons[icon] == true and BuildNow.on()
end

function BuildNow.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

return BuildNow
