--!strict
-- BuildTracker: the running builds on the left of the HUD (issue 1511, switch buildTrack, off by default). One pill per
-- running build under the side button grid: the build's picture on a sky blue tile, its name and the time left
-- (BuildTrackRules). When the time is up the pill turns deep green with a tick and "Tap to finish". A tap calls
-- `tapped(key, ready)` (key: the slot of a running build, the item id of a ready one); BuildWindowController decides what that does (collect a ready build, or open the Build window).
-- Nothing finishes or opens by itself.
--
-- Where it sits: on a tall screen under the grid; on a short screen (a phone held sideways) beside the grid, since
-- under it is the movement stick's corner. On a very short screen the pills fold into one ("2 builds"). It hides with
-- the side buttons (a wash, a hidden HUD) and while the More tray is open, which opens in the same place.
--
--   BuildTracker.build(root, tapped)       makes it once, hidden
--   BuildTracker.set(builds, offset, ready)  the running builds (BuildRules.cleanBuilds), server time minus os.time()
--                                          and the item ids waiting for a tap
--   BuildTracker.holder()                  the frame (gate scenes and the tutorial pointer)
--   BuildTracker.pinTo(host, changed)      (buildPin) the Build window's strip the pills go in instead
--   BuildTracker.pinFit(width)             (buildPin) the strip's width in design px; returns its height (0: none)
--   BuildTracker.useFinish(offerOf, pressed)  (finishPill) offerOf(slot, secondsLeft) gives a running build's Finish
--                                          now offer or nil; pressed(slot) when its button is pressed
--   BuildTracker.useBell(slotOf, pressed)  (pillBell) slotOf() is the slot whose pill wears the bell or nil;
--                                          pressed(slot) when the bell is pressed
--
-- Switch buildPin (issue 1591, Derek 2026-12-03: "remove the ongoing timer of builds on the side and just pin that
-- build showing time left to top of build menu and change how the building image looks when something is ongoing"):
-- no pills at the side; the same pills sit in one row at the top of the Build window (a ready one is still tapped
-- there to finish), and the HUD's Build button wears a badge: a tools picture while something builds, a green tick
-- once one is ready. Pictures only, no words.
--
-- Switch finishPill (issue 1755, FinishPillRules): in that strip a running build with a Finish now offer has one
-- button beside its pill: a picture, "Finish now" and Roblox's price, or "Use saved" for a saved finish (spent on a
-- second press). A pill and its button stay together; what does not fit in the row goes to a second row. The UI
-- fires no remote: BuildWindowController asks the server.
--
-- Switch pillBell (issue 1837, BellPillRules): in that strip the long build that finishes last has a small bell
-- button after its pill (and its Finish now button), placed the same way. A picture, no words; the UI opens no
-- prompt: BuildWindowController does on the press.
--
-- Switch buildProgress (issue 2609, Derek 2026-12-09: "have a progress bar for builds in the build menu of how much
-- they are done so people can see it progressing"): a running build's pill has a thin pink bar under its time that
-- fills as it builds (BuildTrackRules.done), gliding on each second. A picture of progress, no new words.
--
-- Switch buildNow (issue 4023, Derek 2026-12-22: "make the in progress builds more obvious"; BuildNowRules): in that
-- strip a running build is a wide card that is itself a thick progress bar (UI/BuildNow.card): its picture with a
-- hammer badge, its name and the time left in big digits. The running cards share the row's spare width, a ready
-- build keeps its green pill, and Finish now and the bell keep their places. A tick moves the bars in place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellPillRules = require(Shared:WaitForChild("BellPillRules"))
local BuildNowRules = require(Shared:WaitForChild("BuildNowRules"))
local BuildOneRules = require(Shared:WaitForChild("BuildOneRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local BuildTrackRules = require(Shared:WaitForChild("BuildTrackRules"))
local FinishPillRules = require(Shared:WaitForChild("FinishPillRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BuildNow = require(script.Parent.Parent:WaitForChild("BuildNow"))
local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local DeviceWords = require(script.Parent.Parent:WaitForChild("DeviceWords"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local SideButtons = require(script.Parent:WaitForChild("SideButtons"))

local BuildTracker = {}

export type FinishOffer = FinishPillRules.Offer

local PILL_H = 56 -- design px
local MIN_TAP = 44 -- real px
local PILL_W = 240 -- design px
local MIN_W = 156 -- real px: "✓ Tap to finish" at the 14 px text floor
local GAP = 8 -- real px between pills and from the grid
local NAME_TEXT = 20 -- design px
local SAY_TEXT = 18 -- design px
local TILE = Color3.fromHex("8CC8F0") -- the Build window's picture tile (buildRead)
local READY_FILL = Kit.TICK_STRONG -- 1E7A45: white words read at 5.4 to 1
local READY_EDGE = Color3.fromHex("14532D")
local FINISH_W = 170 -- design px: the Finish now button beside a pill (finishPill)
local FINISH_MIN = 132 -- real px: its picture and "Finish now" at the 14 px text floor
local FINISH_TOP, FINISH_BOTTOM = Color3.fromHex("8FD8FF"), Color3.fromHex("4FB3F0") -- the crate window's Robux blue

local PIN_FLAG = "buildPin"
local PROGRESS_FLAG = "buildProgress"
local BAR_H = 8 -- design px: the progress bar under the time (buildProgress)
local BAR_TRACK = Color3.fromHex("FFE3EE") -- blush, the white and pink look
local BAR_FILL = Color3.fromHex("F0679C") -- pink
local BAR_EDGE = Color3.fromHex("E3A1BD")
-- (buildNudge, issue 1744, Derek 2026-12-04: "point them towards pressing complete on it") a finished build pinned in
-- the Build window wears a gold edge and a paw that bobs toward it: one gentle pointer, a picture and no words, there
-- only while the player has the Build window open to start something else. Nothing is pressed for them.
local NUDGE_FLAG = "buildNudge"
local NUDGE_GOLD = Color3.fromHex("FFD84D") -- the tutorial ring's gold (Spotlight)
local ARROW_FLAG = "rowFinish" -- (issue 3355) BuildViewRules.FINISH_FLAG: the arrow and tick pictures
local NUDGE_BOB = 6 -- design px the paw moves toward the words
local NUDGE_ROOM = 56 -- design px wider a pinned pill is for the paw
local rootFrame: GuiObject? = nil
local frame: Frame? = nil
local pinHost: Frame? = nil -- (buildPin) the Build window's strip
local pinChanged: (() -> ())? = nil
local pinWidth = 0 -- design px
local pinDrawn = ""
local pinCount = -1
local onTap: ((key: string, ready: boolean) -> ())? = nil
local builds: { [string]: BuildRules.Build } = {}
local waiting: { string } = {}
local offset = 0
local ticking = false
local drawn = "" -- what the pills last drew, so a tick that changes nothing redraws nothing
local pinRows = 1 -- (finishPill) rows the strip's pills take
local pinShape = "" -- (finishPill) what the strip drew but for the countdowns, so a tick only changes their words
local pinSays: { [string]: GuiObject } = {} -- (finishPill) the drawn pills by key
local rockNext = false -- (buildNow) the next running card drawn rocks its hammer: one loop for the strip
local offerOf: ((slot: string, left: number) -> FinishPillRules.Offer?)? = nil
local onFinish: ((slot: string) -> ())? = nil
local bellOf: (() -> string?)? = nil -- (pillBell) the slot whose pill wears the bell
local onBell: ((slot: string) -> ())? = nil
local confirmSlot: string? = nil -- a saved finish pressed once
local confirmAt = 0
local redraw: () -> ()

local function now(): number
	return os.time() + offset
end

local function pinned(): boolean
	return LiveFlags.isOn(PIN_FLAG)
end

local function isOn(): boolean
	return LiveFlags.isOn(BuildTrackRules.FLAG) or pinned()
end

local function grid(): GuiObject?
	local root = rootFrame
	local found = if root then root:FindFirstChild("SideButtons") else nil
	if found and found:IsA("GuiObject") then
		return found :: GuiObject
	end
	return nil
end

local function words(name: string, parent: Instance, size: number, order: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.TextColor3 = Kit.INK
	label.TextSize = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.LayoutOrder = order
	label.Size = UDim2.new(1, 0, 0, size + 2)
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function progressOn(): boolean
	return LiveFlags.isOn(PROGRESS_FLAG)
end

-- (buildProgress) Sets the bar's fill to the pill's share done, then glides it to where it will be a second on, so
-- the once-a-second redraw reads as one smooth fill.
local function fillBar(fill: Frame, pill: BuildTrackRules.Pill)
	fill.Size = UDim2.fromScale(pill.done, 1)
	local total = pill.total
	if total == nil or Comfort.reducedMotion() then
		return
	end
	local after = math.min(1, pill.done + 1 / total)
	TweenService
		:Create(
			fill,
			TweenInfo.new(1, Enum.EasingStyle.Linear),
			{ Size = UDim2.fromScale(after, 1) }
		)
		:Play()
end

-- (buildProgress) The bar under a running build's time, as the third line of the pill's words.
local function drawBar(pill: BuildTrackRules.Pill, parent: Frame, scale: number)
	local track = Instance.new("Frame")
	track.Name = "Bar"
	track.LayoutOrder = 3
	track.BackgroundColor3 = BAR_TRACK
	track.Size = UDim2.new(1, 0, 0, math.max(6, math.floor(BAR_H * scale + 0.5)))
	Kit.corner(track, UDim.new(1, 0))
	Kit.stroke(track, 1).Color = BAR_EDGE
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = BAR_FILL
	fill.BorderSizePixel = 0
	Kit.corner(fill, UDim.new(1, 0))
	fill.Parent = track
	fillBar(fill, pill)
	track.Parent = parent
end

local function drawPill(
	pill: BuildTrackRules.Pill,
	order: number,
	height: number,
	width: number,
	scale: number,
	into: Frame?
): GuiObject?
	local holder = into or frame
	if holder == nil then
		return nil
	end
	if into ~= nil and not pill.ready and BuildNow.on() then
		-- (buildNow, issue 4023) a running build in the Build window's strip: the wide card that is its own bar
		local rocks = rockNext
		rockNext = false
		return BuildNow.card(pill, order, height, width, into, rocks)
	end
	if into ~= nil and pill.ready and BuildNow.one() then
		-- (buildOne, issue 4141; Derek 2026-12-23: "make the finish bar the full thing (like how the building in
		-- progress bar shows)") a finished build in the strip: a bar laid out as a running card is, and still the
		-- one button that finishes it
		local lit = LiveFlags.isOn(NUDGE_FLAG)
		local bar = BuildNow.ready(pill, order, height, width, into, {
			fill = READY_FILL,
			edge = if lit then NUDGE_GOLD else READY_EDGE,
			rim = 3,
			arrow = if not lit then nil elseif LiveFlags.isOn(ARROW_FLAG) then "Pointer" else "Hand",
			turn = if LiveFlags.isOn(ARROW_FLAG) then 0 else -90,
			bob = NUDGE_BOB,
		})
		local barKey = pill.key
		bar.Activated:Connect(function()
			local fn = onTap
			if fn then
				fn(barKey, true)
			end
		end)
		return bar
	end
	local button = Instance.new("TextButton")
	button.Name = `Pill_{pill.slot}`
	button.Text = ""
	button.AutoButtonColor = true
	button.LayoutOrder = order
	button.Size = UDim2.fromOffset(width, height)
	button.BackgroundColor3 = if pill.ready then READY_FILL else Kit.WHITE
	button:SetAttribute("Says", `{pill.name}, {pill.say}`)
	Kit.corner(button, UDim.new(0, math.floor(height / 2)))
	local edge = Kit.stroke(button, 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = if pill.ready then READY_EDGE else Kit.INK
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 5)
	pad.PaddingRight = UDim.new(0, math.floor(12 * scale + 0.5))
	pad.Parent = button

	local nudge = into ~= nil and pill.ready and LiveFlags.isOn(NUDGE_FLAG)
	if nudge then
		edge.Color = NUDGE_GOLD
		edge.Thickness = 3
	end

	local tileSize = height - 10
	local pawSize = if nudge then tileSize - 6 else 0
	local tile = Instance.new("Frame")
	tile.Name = "Tile"
	tile.AnchorPoint = Vector2.new(0, 0.5)
	tile.Position = UDim2.fromScale(0, 0.5)
	tile.Size = UDim2.fromOffset(tileSize, tileSize)
	tile.BackgroundColor3 = if pill.ready then Kit.WHITE else TILE
	Kit.corner(tile, UDim.new(1, 0))
	Kit.stroke(tile, 2).Color = if pill.ready then READY_EDGE else Kit.INK
	tile.Parent = button
	local art = Instance.new("Frame")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.8, 0.8)
	art.Parent = tile
	Icons.draw(pill.icon, art)
	if pill.count then
		local count = words("Count", tile, math.floor(16 * scale + 0.5), 0)
		count.AnchorPoint = Vector2.new(1, 1)
		count.Position = UDim2.new(1, 4, 1, 4)
		count.Size = UDim2.fromOffset(tileSize // 2, tileSize // 2)
		count.TextXAlignment = Enum.TextXAlignment.Center
		count.Font = Kit.FONT
		count.BackgroundTransparency = 0
		count.BackgroundColor3 = Kit.INK
		count.TextColor3 = Kit.WHITE
		count.Text = tostring(pill.count)
		Kit.corner(count, UDim.new(1, 0))
	end

	local text = Instance.new("Frame")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromOffset(tileSize + 8, 0)
	text.Size = UDim2.new(1, -(tileSize + 8) - (if nudge then pawSize + NUDGE_BOB + 4 else 0), 1, 0)
	text.Parent = button
	if nudge then
		-- the paw at the pill's right end, pointing back at "Tap to finish"
		local paw = Instance.new("Frame")
		paw.Name = "Nudge"
		paw.BackgroundTransparency = 1
		paw.AnchorPoint = Vector2.new(1, 0.5)
		paw.Position = UDim2.fromScale(1, 0.5)
		paw.Size = UDim2.fromOffset(pawSize, pawSize)
		paw.Rotation = -90 -- the picture points up; turned, it points left at the words
		paw.Parent = button
		if LiveFlags.isOn(ARROW_FLAG) then
			-- (rowFinish, issue 3355; Derek 2026-12-16: "using an actual arrow") the yellow arrow; it points left as drawn
			paw.Rotation = 0
			Icons.draw("Pointer", paw)
		else
			Icons.draw("Hand", paw)
		end
		if not Comfort.reducedMotion() then
			local bob = TweenService:Create(
				paw,
				TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Position = UDim2.new(1, -NUDGE_BOB, 0.5, 0) }
			)
			bob:Play()
			-- (issue 4031) the strip is drawn again on every change: an endless tween goes with its paw
			paw.Destroying:Connect(function()
				bob:Cancel()
			end)
		end
	end
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Parent = text
	local nameSize = math.max(14, math.floor(NAME_TEXT * scale + 0.5))
	local saySize = math.max(14, math.floor(SAY_TEXT * scale + 0.5))
	local name = words("Name", text, nameSize, 1)
	name.Font = Kit.FONT
	name.TextColor3 = if pill.ready then Kit.WHITE else Kit.INK
	name.TextTruncate = Enum.TextTruncate.AtEnd
	Kit.shrinkToFit(name, nameSize)
	name.Text = pill.name
	local say = words("Say", text, saySize, 2)
	say.FontFace = Kit.BODY_FACE
	say.TextColor3 = if pill.ready then Kit.WHITE else Kit.INK_SOFT
	Kit.shrinkToFit(say, saySize)
	say.Text = if pill.ready then `✓ {pill.say}` else pill.say
	if pill.ready and LiveFlags.isOn(ARROW_FLAG) then
		-- (rowFinish) a tick picture before the words in place of the text tick
		say.Text = pill.say
		local room = Instance.new("UIPadding")
		room.PaddingLeft = UDim.new(0, saySize + 4)
		room.Parent = say
		local tick = Instance.new("Frame")
		tick.Name = "Tick"
		tick.BackgroundTransparency = 1
		tick.AnchorPoint = Vector2.new(0, 0.5)
		tick.Position = UDim2.new(0, -(saySize + 4), 0.5, 0)
		tick.Size = UDim2.fromOffset(saySize + 2, saySize + 2)
		tick.Parent = say
		Icons.draw("Check", tick)
	end
	if not pill.ready and pill.total ~= nil and progressOn() then
		drawBar(pill, text, scale)
	end

	local key, ready = pill.key, pill.ready
	button.Activated:Connect(function()
		local fn = onTap
		if fn then
			fn(key, ready)
		end
	end)
	button.Parent = holder
	return button
end

-- (finishPill, issue 1755) The one button beside a running build's pill: a picture, "Finish now" and the price (or
-- "Use saved"). A press on a Robux offer goes straight on (Roblox's prompt is its confirm); a saved finish asks for
-- a second press within FinishPillRules.CONFIRM_SECONDS.
local function drawFinish(
	offer: FinishPillRules.Offer,
	name: string,
	height: number,
	width: number,
	holder: Frame
): TextButton
	local confirming = confirmSlot == offer.slot
		and os.clock() - confirmAt <= FinishPillRules.CONFIRM_SECONDS
	local top, bottom = FinishPillRules.words(offer, confirming)
	top, bottom = DeviceWords.say(top), DeviceWords.say(bottom) -- (deviceWords) "Tap again"
	local button = Instance.new("TextButton")
	button.Name = `Finish_{offer.slot}`
	button.Text = ""
	button.AutoButtonColor = true
	button.Size = UDim2.fromOffset(width, height)
	button.BackgroundColor3 = Kit.WHITE
	button:SetAttribute("Says", DeviceWords.say(FinishPillRules.says(offer, name, confirming)))
	Kit.corner(button, UDim.new(0, math.floor(height / 2)))
	local edge = Kit.stroke(button, 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.INK
	local face = Instance.new("UIGradient")
	face.Rotation = 90
	face.Color = ColorSequence.new(FINISH_TOP, FINISH_BOTTOM)
	face.Parent = button
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = button

	local artSize = height - 22
	local art = Instance.new("Frame")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.AnchorPoint = Vector2.new(0, 0.5)
	art.Position = UDim2.fromScale(0, 0.5)
	art.Size = UDim2.fromOffset(artSize, artSize)
	art.Parent = button
	Icons.draw(FinishPillRules.ICON, art)

	local text = Instance.new("Frame")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromOffset(artSize + 6, 0)
	text.Size = UDim2.new(1, -(artSize + 6), 1, 0)
	text.Parent = button
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Parent = text
	local first = words("Top", text, SAY_TEXT, 1)
	first.Font = Kit.FONT
	Kit.shrinkToFit(first, SAY_TEXT)
	first.Text = top
	local second = words("Price", text, SAY_TEXT, 2)
	second.FontFace = Kit.BODY_FACE
	Kit.shrinkToFit(second, SAY_TEXT)
	second.Text = bottom

	local slot = offer.slot
	button.Activated:Connect(function()
		local at = os.clock()
		local firstAt = if confirmSlot == slot then confirmAt else nil
		-- (finishOneTap, issue 3808, Derek 2026-12-21: "top finish button ... doesn't always work right away") a
		-- saved finish spends on its first press too: the "Tap again" step read as a button that did nothing
		if LiveFlags.isOn("finishOneTap") or FinishPillRules.spends(offer, firstAt, at) then
			confirmSlot = nil
			local fn = onFinish
			if fn then
				fn(slot)
			end
			return
		end
		-- a saved finish: this press only asks, and the ask goes by itself
		confirmSlot, confirmAt = slot, at
		pinDrawn = ""
		redraw()
		task.delay(FinishPillRules.CONFIRM_SECONDS + 0.1, function()
			if confirmSlot == slot and confirmAt == at then
				confirmSlot = nil
				pinDrawn = ""
				redraw()
			end
		end)
	end)
	button.Parent = holder
	return button
end

-- (pillBell, issue 1837) The bell beside a long build's pill: a round picture button as tall as the pill.
local function drawBell(slot: string, size: number, holder: Frame): TextButton
	local button = Instance.new("TextButton")
	button.Name = `Bell_{slot}`
	button.Text = ""
	button.AutoButtonColor = true
	button.Size = UDim2.fromOffset(size, size)
	button.BackgroundColor3 = Kit.WHITE
	button:SetAttribute("Says", BellPillRules.SAYS)
	Kit.corner(button, UDim.new(0.5, 0))
	local edge = Kit.stroke(button, 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Kit.INK
	local art = Instance.new("Frame")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromOffset(size - 20, size - 20)
	art.Parent = button
	Icons.draw(BellPillRules.ICON, art)
	button.Activated:Connect(function()
		local fn = onBell
		if fn then
			fn(slot)
		end
	end)
	button.Parent = holder
	return button
end

-- (buildPin) the pills in one row in the Build window's strip, at the window's own design px; the HUD's badge.
local function redrawPin(pills: { BuildTrackRules.Pill })
	local any, ready = #pills > 0, false
	for _, pill in pills do
		ready = ready or pill.ready
	end
	SideButtons.setBadge("Build", if ready then "Check" elseif any then "Tools" else nil, ready)
	local host = pinHost
	if host == nil then
		return
	end
	local scale = Kit.screenScale()
	local height = math.max(PILL_H, math.ceil(MIN_TAP / scale))
	-- (buildNudge) room for the paw at the pill's end, so "Tap to finish" still fits
	local width = if ready and LiveFlags.isOn(NUDGE_FLAG) then PILL_W + NUDGE_ROOM else PILL_W
	local room = math.max(1, (pinWidth + GAP) // (width + GAP))
	local shownPills = BuildTrackRules.fold(pills, room)
	-- (finishPill) each running build's offer by its slot, and where the pills go once any has a button
	local offers: { [string]: FinishPillRules.Offer } = {}
	local spots: { { row: number, x: number } }? = nil
	local rows = 1
	local finishWidth = math.max(FINISH_W, math.ceil(FINISH_MIN / scale))
	local ask = if FinishPillRules.active(LiveFlags.isOn) then offerOf else nil
	-- (pillBell) the slot whose pill wears the bell, and that pill's key once it is found
	local askBell = bellOf
	local bellSlot: string? = if askBell then askBell() else nil
	local bellKey: string? = nil
	if ask or bellSlot then
		local widths: { number } = {}
		for _, pill in pills do
			local offer = if pill.ready or ask == nil
				then nil
				else ask(pill.slot, pill.endsAt - now())
			if offer then
				offers[pill.key] = offer
			end
			local rings = not pill.ready and pill.slot == bellSlot
			if rings then
				bellKey = pill.key
			end
			table.insert(
				widths,
				width
					+ (if offer then GAP + finishWidth else 0)
					+ (if rings then GAP + height else 0)
			)
		end
		if next(offers) ~= nil or bellKey ~= nil then
			local placed, count = FinishPillRules.place(widths, pinWidth, GAP)
			if count <= FinishPillRules.MAX_ROWS then
				spots, rows, shownPills = placed, count, pills
			else
				-- too many for two rows: folded into one pill as before, no button
				table.clear(offers)
				bellKey = nil
			end
		end
	end
	-- (buildNow, issue 4023) the running builds' cards take their row's spare width. They are placed by hand even with
	-- no Finish now button, so a tick only moves their bars (below) and never draws the strip again.
	local nowOn = BuildNow.on()
	local extra: { number }? = nil
	local lefts: { number }? = nil
	if nowOn then
		local pieces: { BuildNowRules.Piece } = {}
		local anyRunning = false
		local one = BuildNow.one() -- (buildOne, issue 4141) a finished build's bar takes the spare width too
		for _, pill in shownPills do
			local offer = if pill.ready then nil else offers[pill.key]
			local grows = BuildOneRules.grows(pill.ready, one)
			anyRunning = anyRunning or grows
			table.insert(pieces, {
				width = width
					+ (if offer then GAP + finishWidth else 0)
					+ (if pill.key == bellKey then GAP + height else 0),
				grows = grows,
			})
		end
		if anyRunning then
			local placed: { BuildNowRules.Spot }
			local given = spots
			if given then
				placed = given
			else
				local widths: { number } = table.create(#shownPills, width)
				placed, rows = FinishPillRules.place(widths, pinWidth, GAP)
				spots = placed
			end
			extra, lefts = BuildNowRules.stretch(pieces, placed, pinWidth, GAP)
		end
	end
	local key =
		`{height}:{width}:{room}:{rows}:{finishWidth}:{LiveFlags.isOn(NUDGE_FLAG)}:{progressOn()}:{LiveFlags.isOn(
			ARROW_FLAG
		)}:{if nowOn then pinWidth else 0}:{BuildNow.one()}`
	local shape = key
	for _, pill in shownPills do
		key ..= `|{pill.slot}:{pill.name}:{pill.say}:{pill.ready}`
		if progressOn() then
			key ..= `:{math.floor(pill.done * 200)}` -- (buildProgress) a long build's bar still moves between its minutes
		end
		shape ..= `|{pill.slot}:{pill.name}:{pill.ready}`
		if pill.ready then
			-- a finished build has no countdown: its line only changes with the device in use (deviceWords), and the
			-- words-only path below leaves finished builds alone, so the strip is drawn again
			shape ..= `:{pill.say}`
		end
		local offer = if pill.ready then nil else offers[pill.key]
		if offer then
			local more = `:{offer.credit}:{offer.price}:{confirmSlot == offer.slot}`
			key ..= more
			shape ..= more
		end
		if pill.key == bellKey then
			key ..= ":bell"
			shape ..= ":bell"
		end
	end
	if #shownPills ~= pinCount or rows ~= pinRows then
		pinCount, pinRows = #shownPills, rows
		local fn = pinChanged
		if fn then
			task.defer(fn)
		end
	end
	if key == pinDrawn then
		return
	end
	if spots ~= nil and pinDrawn ~= "" and shape == pinShape then
		-- (finishPill) only a countdown moved on: its words change and every button stays, so a press that is
		-- under way on Finish now is never lost to a redraw
		pinDrawn = key
		for _, pill in shownPills do
			local button = pinSays[pill.key]
			if button and nowOn then
				-- (buildNow) BuildNow.tick moved the card's bar and time already
				button:SetAttribute("Says", `{BuildNowRules.WORD}: {pill.name}, {pill.say}`)
				continue
			end
			local text = if button then button:FindFirstChild("Text") else nil
			local say = if text then text:FindFirstChild("Say") else nil
			if button and say and say:IsA("TextLabel") then
				(say :: TextLabel).Text = pill.say
				button:SetAttribute("Says", `{pill.name}, {pill.say}`)
			end
			local bar = if text then text:FindFirstChild("Bar") else nil
			local fill = if bar then bar:FindFirstChild("Fill") else nil
			if fill and fill:IsA("Frame") then
				fillBar(fill :: Frame, pill)
			end
		end
		return
	end
	pinDrawn = key
	pinShape = if spots then shape else ""
	table.clear(pinSays)
	for _, child in host:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if spots == nil then
		for index, pill in shownPills do
			drawPill(pill, index, height, width, 1, host)
		end
		return
	end
	-- (finishPill) placed by hand, so a pill and its button stay together and a second row sits under the first
	local rowsFrame = Instance.new("Frame")
	rowsFrame.Name = "Rows"
	rowsFrame.BackgroundTransparency = 1
	rowsFrame.Size = UDim2.fromOffset(pinWidth, rows * height + (rows - 1) * GAP)
	rowsFrame.Parent = host
	-- (buildNow) one hammer rocks, on the first running card, and none while a finished build's arrow bobs here
	rockNext = nowOn and not (ready and LiveFlags.isOn(NUDGE_FLAG)) and not Comfort.reducedMotion()
	for index, pill in shownPills do
		local spot = spots[index]
		local top = (spot.row - 1) * (height + GAP)
		local wide = width + (if extra then extra[index] else 0)
		local x = if lefts then lefts[index] else spot.x
		local button = drawPill(pill, index, height, wide, 1, rowsFrame)
		if button then
			button.Position = UDim2.fromOffset(x, top)
			if not pill.ready then
				pinSays[pill.key] = button
			end
		end
		local offer = if pill.ready then nil else offers[pill.key]
		local after = x + wide + GAP
		if offer then
			local finish = drawFinish(offer, pill.name, height, finishWidth, rowsFrame)
			finish.Position = UDim2.fromOffset(after, top)
			after += finishWidth + GAP
		end
		if pill.key == bellKey then
			drawBell(pill.slot, height, rowsFrame).Position = UDim2.fromOffset(after, top)
		end
	end
end

function redraw()
	local holder, side = frame, grid()
	if holder == nil then
		return
	end
	local pills: { BuildTrackRules.Pill } = if isOn()
		then BuildTrackRules.pills(builds, now(), LiveFlags.isOn, waiting)
		else {}
	-- (deviceWords, issue 3265) "Tap to finish" reads Press on a controller and Click with a mouse
	for index, pill in pills do
		local say = DeviceWords.say(pill.say)
		if say ~= pill.say then
			local named = table.clone(pill)
			named.say = say
			pills[index] = named
		end
	end
	if BuildNow.on() then
		BuildNow.tick(pills) -- (buildNow, issue 4023) every card and bar of a running build moves on in place
	end
	if pinned() then
		holder.Visible = false
		drawn = ""
		redrawPin(pills)
		return
	end
	if pinDrawn ~= "" or pinCount > 0 then
		SideButtons.setBadge("Build", nil, false)
		pinDrawn, pinCount, pinRows = "", 0, 1
		local host = pinHost
		if host then
			for _, child in host:GetChildren() do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
		end
		local fn = pinChanged
		if fn then
			task.defer(fn)
		end
	end
	local shown = #pills > 0
		and side ~= nil
		and side.Visible
		and not SideButtons.isAside()
		and not SideButtons.trayOpen()
	holder.Visible = shown
	if not shown or side == nil then
		drawn = ""
		return
	end
	local scale, short = Kit.screenScale()
	local height = math.max(MIN_TAP, math.floor(PILL_H * scale + 0.5))
	local width = math.max(MIN_W, math.floor(PILL_W * scale + 0.5))
	-- beside the grid, as many pills as the grid is tall; under it, two
	local room = if short then math.max(1, (side.AbsoluteSize.Y + GAP) // (height + GAP)) else 2
	pills = BuildTrackRules.fold(pills, room)
	local root = rootFrame :: GuiObject
	local origin = root.AbsolutePosition
	if short then
		holder.Position = UDim2.fromOffset(
			side.AbsolutePosition.X + side.AbsoluteSize.X + GAP - origin.X,
			side.AbsolutePosition.Y - origin.Y
		)
	else
		holder.Position = UDim2.fromOffset(
			side.AbsolutePosition.X - origin.X,
			side.AbsolutePosition.Y + side.AbsoluteSize.Y + GAP - origin.Y
		)
	end
	local key = `{height}:{width}:{progressOn()}:{LiveFlags.isOn(ARROW_FLAG)}`
	for _, pill in pills do
		key ..= `|{pill.slot}:{pill.name}:{pill.say}:{pill.ready}`
		if progressOn() then
			key ..= `:{math.floor(pill.done * 200)}`
		end
	end
	if key == drawn then
		return
	end
	drawn = key
	for _, child in holder:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for index, pill in pills do
		drawPill(pill, index, height, width, scale)
	end
end

-- While a build runs, redraw each second for its countdown and the turn to ready.
local function tick()
	if ticking then
		return
	end
	ticking = true
	task.spawn(function()
		while next(builds) ~= nil and isOn() and not BuildRules.allNow(LiveFlags.isOn) do
			redraw()
			task.wait(1)
		end
		ticking = false
		redraw()
	end)
end

function BuildTracker.set(
	newBuilds: { [string]: BuildRules.Build },
	newOffset: number,
	newReady: { string }?
)
	builds = newBuilds
	waiting = newReady or {}
	offset = newOffset
	redraw()
	tick()
end

function BuildTracker.holder(): Frame?
	return frame
end

function BuildTracker.pinTo(host: Frame, changed: () -> ())
	pinHost, pinChanged = host, changed
	pinDrawn = ""
	redraw()
end

-- The strip's height in design px for a strip `width` design px wide: one row of pills, or 0 with none (or off).
function BuildTracker.pinFit(width: number): number
	if pinWidth ~= width then
		pinWidth = width
		pinDrawn = ""
		redraw()
	end
	if not pinned() or pinCount <= 0 then
		return 0
	end
	local scale = Kit.screenScale()
	local height = math.max(PILL_H, math.ceil(MIN_TAP / scale))
	return pinRows * height + (pinRows - 1) * GAP -- (finishPill) a second row when a pill's button needs one
end

-- (finishPill, issue 1755) `offer(slot, left)`: the Finish now offer of the running build in `slot` with `left`
-- seconds to go, or nil; `pressed(slot)` when its button is pressed (a saved finish: on its second press).
function BuildTracker.useFinish(
	offer: (slot: string, left: number) -> FinishPillRules.Offer?,
	pressed: (slot: string) -> ()
)
	offerOf, onFinish = offer, pressed
	pinDrawn = ""
	redraw()
end

-- (pillBell, issue 1837) `slotOf()`: the slot whose pill wears the bell (BellPillRules.slot) or nil; `pressed(slot)`
-- when the bell is pressed.
function BuildTracker.useBell(slotOf: () -> string?, pressed: (slot: string) -> ())
	bellOf, onBell = slotOf, pressed
	pinDrawn = ""
	redraw()
end

-- (finishPill) Draws the strip again, after a price or a saved finish changed.
function BuildTracker.refreshFinish()
	pinDrawn = ""
	redraw()
end

function BuildTracker.build(root: GuiObject, tapped: (key: string, ready: boolean) -> ())
	rootFrame = root
	onTap = tapped
	local holder = Instance.new("Frame")
	holder.Name = "BuildTracker"
	holder.BackgroundTransparency = 1
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Visible = false
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, GAP)
	list.Parent = holder
	holder.Parent = root
	frame = holder
	SideButtons.onChanged(redraw)
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(redraw)
	local side = grid()
	if side then
		side:GetPropertyChangedSignal("Visible"):Connect(redraw)
		side:GetPropertyChangedSignal("AbsoluteSize"):Connect(redraw)
	end
	-- the More tray opens where the pills sit on a short screen
	local tray = root:FindFirstChild("MoreTray")
	if tray and tray:IsA("GuiObject") then
		tray:GetPropertyChangedSignal("Visible"):Connect(redraw)
	end
	DeviceWords.onChanged(redraw) -- (deviceWords) the pills name the device in use
	for _, flag in
		{
			BuildTrackRules.FLAG,
			PIN_FLAG,
			NUDGE_FLAG,
			PROGRESS_FLAG,
			FinishPillRules.FLAG,
			"finishNow",
			FinishPillRules.WINDOW_FLAG,
			BellPillRules.FLAG,
			BellPillRules.OFFER_FLAG,
			BuildNowRules.FLAG,
			BuildRules.ALL_NOW_FLAG, -- (buildInstant, issue 4734) every pill, bar and badge goes or comes back
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				redraw()
				tick()
			end)
	end
	redraw()
end

return BuildTracker
