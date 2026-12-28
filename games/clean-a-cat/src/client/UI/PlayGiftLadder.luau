--!strict
-- PlayGiftLadder: the playtime gift ladder's HUD button and card (issue 2060, switch playGifts, PlayGiftRules).
--
--   PlayGiftLadder.build(root)              makes the button and the card once, both hidden; returns the card's layer
--                                           (UI registers it as "PlayGifts", so UI.open and UI.closeAll work)
--   PlayGiftLadder.onOpen(fn)               fn() when the button is pressed (PlayGiftController calls UI.open)
--   PlayGiftLadder.set(seconds, got)        today's seconds played and gifts taken: the ring, the dot and the card
--   PlayGiftLadder.setShown(on)             whether the button may show (PlayGiftController decides)
--   PlayGiftLadder.onClaim(fn)              fn() when the card's Claim is pressed
--   PlayGiftLadder.onClaimAll(fn)           (claimAll, issue 2549) fn() when Claim all is pressed (two or more wait)
--   PlayGiftLadder.claimButton()            (giftLead) the open card's button that takes a waiting gift, or nil
--   PlayGiftLadder.close()                  hides the card
--
-- The button is a round present just under the side buttons, with a ring round it that fills toward the next gift
-- and a red dot once a gift waits. A tap opens the card: five gift pictures in a row, each with its minutes under
-- it; a taken gift is faded with a tick, a waiting one has a gold edge and the dot, the next one a lilac edge and its
-- countdown. Claim takes the next waiting gift (the server checks); the card stays open so the tick is seen. Pictures
-- carry the meaning, so it works without reading. Nothing here opens by itself, and the UI never fires a remote.
--
-- (giftBoard, issue 2710) The card's body as a strip over a grid of gift cards (UI/PlayGiftBoard), ahead of the
-- giftLook band and the tiles: drawn once, then only its properties change each second.
--
-- The card is one of UI's windows (registered in UI/init as "PlayGifts"): the button asks the controller to open it,
-- UI.open closes the others, and its X closes it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlayGiftBoardRules = require(Shared:WaitForChild("PlayGiftBoardRules"))
local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))
local PlayGiftViewRules = require(Shared:WaitForChild("PlayGiftViewRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local PlayGiftBoard = require(script.Parent:WaitForChild("PlayGiftBoard"))
local PlayGiftCard = require(script.Parent:WaitForChild("PlayGiftCard"))
local SideButtons = require(script.Parent:WaitForChild("HUD"):WaitForChild("SideButtons"))
local Window = require(script.Parent:WaitForChild("Window"))

local PlayGiftLadder = {}

PlayGiftLadder.WINDOW = "PlayGifts"

local BUTTON = 68 -- design px, the present's round face
local RING = 7 -- design px, the ring's width
local GAP = 10 -- design px between the side buttons and the present
local DOT = 22 -- design px
local MIN_TAP = 44 -- real px
local SCREEN_MARGIN = 64 -- design px kept clear beside the card

local FACE_TOP, FACE_BOTTOM = Color3.fromHex("FFF1C2"), Color3.fromHex("FFD97A")
local RING_FILL, RING_TRACK = Color3.fromHex("4FCF93"), Color3.fromHex("E9E4DC")
local DOT_RED = Color3.fromHex("E83A3A")
local GREEN_TOP, GREEN_BOTTOM = Color3.fromHex("7BE85A"), Color3.fromHex("3DBF3F")
local READY_EDGE, READY_FILL = Color3.fromHex("E8A21A"), Color3.fromHex("FFE98F")
local NEXT_EDGE, NEXT_FILL = Color3.fromHex("9B6BE0"), Color3.fromHex("EADDFB")
local GOT_FILL = Color3.fromHex("E9E4DC")

local SIZES = {
	full = {
		width = 760,
		band = 72,
		title = 38,
		badge = 96,
		pad = 20,
		gap = 12,
		tileH = 170,
		icon = 72,
		n = 22,
		foot = 60,
		claimW = 260,
		claimText = 26,
		note = 19,
	},
	short = {
		width = 680,
		band = 56,
		title = 32,
		badge = 80,
		pad = 12,
		gap = 8,
		tileH = 140,
		icon = 54,
		n = 19,
		foot = 56,
		claimW = 230,
		claimText = 24,
		note = 19,
	},
}
type Sizes = typeof(SIZES.full)

type Ring = { right: UIGradient, left: UIGradient }

type Parts = {
	root: GuiObject,
	button: ImageButton,
	scale: UIScale,
	ring: Ring,
	dot: Frame,
	window: Window.Window,
	pad: UIPadding,
	tiles: Frame,
	row: UIListLayout,
	foot: Frame,
	note: TextLabel,
	claim: TextButton,
	look: PlayGiftCard.Card, -- (giftLook, issue 2317) the gift card look's band and track
	board: PlayGiftBoard.Board, -- (giftBoard, issue 2710) the strip and the grid of gift cards
}

local parts: Parts? = nil
local seconds = 0
local got = 0
local allowed = false
local claimListeners: { () -> () } = {}
local claimAllListeners: { () -> () } = {}
local claimingAll = false -- (claimAll) the foot's Claim says Claim all and asks for every waiting gift
local openListeners: { () -> () } = {}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function words(name: string, parent: Instance, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = size
	Kit.minText(label)
	label.Parent = parent
	return label
end

local function round(parent: GuiObject)
	Kit.corner(parent, UDim.new(0.5, 0))
end

-- A ring that fills clockwise from the top: each half of a stroked circle is clipped to its own side, and a hard
-- edged gradient on the stroke turns to show the filled part (setRing).
local function ring(parent: GuiObject, color: Color3, width: number): Ring
	local gradients = {}
	for _, side in { "Right", "Left" } do
		local clip = frame(`Ring{side}`, parent)
		clip.ClipsDescendants = true
		clip.Size = UDim2.fromScale(0.5, 1)
		clip.Position = UDim2.fromScale(if side == "Right" then 0.5 else 0, 0)
		clip.ZIndex = parent.ZIndex + 1
		local circle = frame("Circle", clip)
		circle.Size = UDim2.new(2, -width, 1, -width)
		circle.Position = UDim2.new(if side == "Right" then -1 else 0, width / 2, 0, width / 2)
		round(circle)
		local stroke = Kit.stroke(circle, width)
		stroke.Color = color
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.501, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = stroke
		gradients[side] = gradient
	end
	return { right = gradients.Right, left = gradients.Left }
end

-- The ring shows `fill` (0 to 1) of its way round. The gradient's opaque half turns with Rotation: on the right
-- side 0 shows none and 180 all of it; on the left 180 shows none and 360 all of it.
local function setRing(r: Ring, fill: number)
	local f = math.clamp(fill, 0, 1)
	r.right.Rotation = 360 * math.min(f, 0.5)
	r.left.Rotation = 180 + 360 * math.max(f - 0.5, 0)
end

local function screenWidth(scale: number): number
	local camera = Workspace.CurrentCamera
	return (if camera then camera.ViewportSize.X else 1280) / scale
end

local function tapSize(size: number): number
	local scale = Kit.screenScale()
	return math.max(size, math.ceil(MIN_TAP / scale))
end

-- Under the side buttons, at their left edge; at the screen's left middle when they are not there. The build
-- tracker's pills (switch buildTrack, when buildPin is off) hang under the grid too: the present goes below them, or
-- beside them when there is no room left under.
local function place(p: Parts)
	local scale = Kit.screenScale()
	p.scale.Scale = scale
	local side = p.root:FindFirstChild("SideButtons")
	local origin = p.root.AbsolutePosition
	if side and side:IsA("GuiObject") and side.Visible then
		p.button.AnchorPoint = Vector2.new(0, 0)
		local x = side.AbsolutePosition.X - origin.X
		local y = side.AbsolutePosition.Y + side.AbsoluteSize.Y + GAP * scale - origin.Y
		local pills = p.root:FindFirstChild("BuildTracker")
		if pills and pills:IsA("GuiObject") and pills.Visible and pills.AbsoluteSize.Y > 0 then
			local size = p.button.AbsoluteSize
			local left = pills.AbsolutePosition.X - origin.X
			local right = left + pills.AbsoluteSize.X
			local top = pills.AbsolutePosition.Y - origin.Y
			local bottom = top + pills.AbsoluteSize.Y
			local across = x < right + GAP * scale and x + size.X > left - GAP * scale
			if across and y < bottom + GAP * scale and y + size.Y > top then
				local below = bottom + GAP * scale
				if below + size.Y <= p.root.AbsoluteSize.Y then
					y = below
				else
					x = right + GAP * scale
					y = top
				end
			end
		end
		p.button.Position = UDim2.fromOffset(x, y)
	else
		p.button.AnchorPoint = Vector2.new(0, 0.5)
		p.button.Position = UDim2.new(0, 12, 0.5, 0)
	end
end

local function drawTile(index: number, state: string, s: Sizes, width: number, parent: Instance)
	local step = PlayGiftRules.steps()[index]
	local tile = frame(`Gift{index}`, parent)
	tile.LayoutOrder = index
	tile.Size = UDim2.fromOffset(width, s.tileH)
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = if state == "ready"
		then READY_FILL
		elseif state == "next" then NEXT_FILL
		elseif state == "got" then GOT_FILL
		else Kit.WHITE
	Kit.corner(tile, UDim.new(0, 16))
	local edge = Kit.stroke(tile, if state == "ready" or state == "next" then 4 else 2)
	edge.Color = if state == "ready"
		then READY_EDGE
		elseif state == "next" then NEXT_EDGE
		else Kit.line()

	local pic = frame("Pic", tile)
	pic.AnchorPoint = Vector2.new(0.5, 0)
	pic.Position = UDim2.new(0.5, 0, 0, 12)
	pic.Size = UDim2.fromOffset(s.icon, s.icon)
	Icons.draw(CheckinViewRules.icon(step.reward), pic, state == "got")

	local under = words("Minutes", tile, s.n)
	under.AnchorPoint = Vector2.new(0.5, 1)
	under.Position = UDim2.new(0.5, 0, 1, -8)
	under.Size = UDim2.new(1, -8, 0, s.n + 6)
	if state == "next" then
		under.Text = PlayGiftRules.clock(step.at - seconds)
	else
		under.Text = PlayGiftRules.minutesText(index)
	end
	under.TextColor3 = if state == "got" then Kit.INK_SOFT else Kit.INK
	-- (playGiftSteps, issue 2550) what the gift gives, between its picture and its minutes
	if LiveFlags.isOn(PlayGiftRules.STEPS_FLAG) then
		local what = words("What", tile, s.n)
		what.AnchorPoint = Vector2.new(0.5, 1)
		what.Position = UDim2.new(0.5, 0, 1, -(s.n + 14))
		what.Size = UDim2.new(1, -6, 0, s.n + 4)
		what.Text = PlayGiftViewRules.what(index)
		what.TextColor3 = under.TextColor3
		Kit.shrinkToFit(what, s.n)
	end

	if state == "got" then
		local tick = frame("Tick", tile)
		tick.AnchorPoint = Vector2.new(1, 0)
		tick.Position = UDim2.new(1, -6, 0, 6)
		tick.Size = UDim2.fromOffset(30, 30)
		Icons.draw("Check", tick)
	elseif state == "ready" then
		local dot = frame("Dot", tile)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(1, -8, 0, 8)
		dot.Size = UDim2.fromOffset(DOT, DOT)
		dot.BackgroundTransparency = 0
		dot.BackgroundColor3 = DOT_RED
		round(dot)
		Kit.stroke(dot, 2).Color = Kit.WHITE
	end
end

local function drawCard(p: Parts)
	if not p.window.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s: Sizes = if short then SIZES.short else SIZES.full
	-- (phoneFill, issue 3239) the room's whole width on a phone
	local width = Window.phoneWidth(p.window, math.min(s.width, screenWidth(scale) - SCREEN_MARGIN))
	Window.fit(p.window, width, s.band, s.title, s.badge)
	local pad = UDim.new(0, s.pad)
	p.pad.PaddingLeft, p.pad.PaddingRight, p.pad.PaddingTop, p.pad.PaddingBottom =
		pad, pad, pad, pad

	-- (giftBoard, issue 2710) the strip and the grid of gift cards, ahead of the other looks
	local board = LiveFlags.isOn(PlayGiftBoardRules.FLAG)
	-- (giftLook, issue 2317) the Cat Cafe gift card look in place of the tiles and the foot
	local look = not board and LiveFlags.isOn(PlayGiftViewRules.FLAG)
	p.tiles.Visible = not look and not board
	p.foot.Visible = not look and not board
	if board then
		PlayGiftCard.hide(p.look)
		local boardW = width
		local fill = 0
		if LiveFlags.isOn(Window.FILL_FLAG) then
			-- (tabFill, issue 3595) the board takes the card's whole width (its tab group's, tabRowWide: wider than
			-- this window asks for on a PC, where blank room showed at its right) and the room its frame leaves
			boardW = math.max(width, p.window.card.Size.X.Offset)
			fill = Window.fillSpare(p.window)
		end
		Window.filled(
			p.window,
			PlayGiftBoard.draw(p.board, seconds, got, short, boardW - 2 * s.pad, fill)
		)
		Window.holds(
			p.window,
			if LiveFlags.isOn(Window.NO_FLASH_FLAG)
				then p.window.band.Size.Y.Offset + 2 * s.pad + p.board.root.Size.Y.Offset
				else nil
		)
		return
	end
	Window.holds(p.window, nil)
	Window.filled(p.window, 0)
	PlayGiftBoard.hide(p.board)
	if look then
		PlayGiftCard.draw(p.look, seconds, got, short, width - 2 * s.pad)
		return
	end
	PlayGiftCard.hide(p.look)
	for _, child in p.tiles:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local count = #PlayGiftRules.steps()
	local inner = width - 2 * s.pad
	local tileW = math.floor((inner - (count - 1) * s.gap) / count)
	p.row.Padding = UDim.new(0, s.gap)
	for index, state in PlayGiftRules.tiles(seconds, got) do
		drawTile(index, state, s, tileW, p.tiles)
	end
	p.tiles.Size = UDim2.new(1, 0, 0, s.tileH)

	local waitCount = PlayGiftRules.waiting(seconds, got)
	local waiting = waitCount > 0
	claimingAll = ClaimAllRules.offer(waitCount, LiveFlags.isOn)
	p.claim.Text = if claimingAll then `{ClaimAllRules.LABEL} ({waitCount})` else "Claim"
	local claimH = tapSize(s.foot)
	p.foot.Size = UDim2.new(1, 0, 0, claimH)
	p.claim.Visible = waiting
	p.claim.TextSize = s.claimText
	p.claim.Size = UDim2.fromOffset(s.claimW, claimH)
	p.note.TextSize = s.note
	p.note.Size = UDim2.new(1, if waiting then -(s.claimW + 16) else 0, 1, 0)
	local nextStep = PlayGiftRules.steps()[got + 1]
	p.note.Text = if nextStep == nil
		then "All done today. More tomorrow!"
		elseif waiting then ""
		else `Next gift in {PlayGiftRules.clock(nextStep.at - seconds)}`
end

-- (giftsNoFlash, issue 4741) The card drawn for this open before the window is placed, then once more with the room its
-- frame leaves: read from the card as it stood before its first draw (empty), that room was the whole frame, and the
-- board was drawn taller than the screen for a moment.
local function drawOpen(p: Parts)
	if not LiveFlags.isOn(Window.NO_FLASH_FLAG) then
		return
	end
	local before = Window.fillSpare(p.window)
	Window.holds(p.window, math.huge) -- nothing is read from the card until it is drawn
	drawCard(p)
	Window.placeNow(p.window)
	if Window.fillSpare(p.window) ~= before then
		drawCard(p)
	end
end

local alerted = false -- (hudQuick) the red "!" last put on the quick menu's Claim

local function drawButton(p: Parts)
	setRing(p.ring, PlayGiftRules.ringFill(seconds, got))
	local waiting = PlayGiftRules.waiting(seconds, got) > 0
	p.dot.Visible = waiting
	-- (hudQuick, issue 2193) the quick menu's Claim opens this card: the round present gives way to it, and its
	-- red "!" says a gift waits
	local quick = SideButtons.quick()
	if alerted ~= (waiting and quick) then
		alerted = waiting and quick
		SideButtons.setAlert(PlayGiftLadder.WINDOW, alerted)
	end
	p.button.Visible = allowed and not quick
	if allowed then
		place(p)
	end
end

function PlayGiftLadder.set(newSeconds: number, newGot: number)
	local p = parts
	if p == nil then
		return
	end
	-- the card's countdown moves each whole second; redraw it only then or when a gift changes
	local changed = got ~= newGot or math.floor(seconds) ~= math.floor(newSeconds)
	seconds, got = newSeconds, newGot
	drawButton(p)
	if changed then
		drawCard(p)
	end
end

function PlayGiftLadder.setShown(on: boolean)
	allowed = on
	local p = parts
	if p == nil then
		return
	end
	drawButton(p)
	if not on then
		p.window.layer.Visible = false
	end
end

function PlayGiftLadder.onClaim(fn: () -> ())
	table.insert(claimListeners, fn)
end

function PlayGiftLadder.onClaimAll(fn: () -> ())
	table.insert(claimAllListeners, fn)
end

function PlayGiftLadder.onOpen(fn: () -> ())
	table.insert(openListeners, fn)
end

function PlayGiftLadder.isOpen(): boolean
	local p = parts
	return p ~= nil and p.window.layer.Visible
end

-- (switch giftLead, issue 4726) The open card's button that takes a waiting gift, for the guide's arrow; nil with none.
function PlayGiftLadder.claimButton(): GuiObject?
	local p = parts
	if p == nil or not p.window.layer.Visible then
		return nil
	end
	if p.board.root.Visible then
		return PlayGiftBoard.claimButton(p.board)
	end
	return if p.foot.Visible and p.claim.Visible then p.claim else nil
end

function PlayGiftLadder.close()
	local p = parts
	if p then
		p.window.layer.Visible = false
	end
end

function PlayGiftLadder.build(root: GuiObject): Frame
	local built = parts
	if built ~= nil then
		return built.window.layer
	end
	local button = Instance.new("ImageButton")
	button.Name = "PlayGiftButton"
	button.BackgroundColor3 = Kit.WHITE
	button.AutoButtonColor = true
	button.Size = UDim2.fromOffset(BUTTON + 2 * RING, BUTTON + 2 * RING)
	button.Visible = false
	button.ZIndex = 2
	round(button)
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = button
	local face = frame("Face", button)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.fromOffset(BUTTON - 4, BUTTON - 4)
	face.BackgroundTransparency = 0
	face.BackgroundColor3 = Kit.WHITE
	face.ZIndex = 2
	round(face)
	local faceGradient = Instance.new("UIGradient")
	faceGradient.Color = ColorSequence.new(FACE_TOP, FACE_BOTTOM)
	faceGradient.Rotation = 90
	faceGradient.Parent = face
	local pic = frame("Pic", face)
	pic.AnchorPoint = Vector2.new(0.5, 0.5)
	pic.Position = UDim2.fromScale(0.5, 0.5)
	pic.Size = UDim2.fromScale(0.72, 0.72)
	pic.ZIndex = 3
	Icons.draw("Gift", pic)
	-- the ring's track, then the ring itself over it
	local track = frame("Track", button)
	track.Size = UDim2.new(1, -RING, 1, -RING)
	track.Position = UDim2.fromOffset(RING / 2, RING / 2)
	track.ZIndex = 2
	round(track)
	Kit.stroke(track, RING).Color = RING_TRACK
	local holder = frame("Ring", button)
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 3
	local r = ring(holder, RING_FILL, RING)
	local dot = frame("Dot", button)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(1, -8, 0, 8)
	dot.Size = UDim2.fromOffset(DOT, DOT)
	dot.BackgroundTransparency = 0
	dot.BackgroundColor3 = DOT_RED
	dot.ZIndex = 5
	dot.Visible = false
	round(dot)
	Kit.stroke(dot, 2).Color = Kit.WHITE
	button.Parent = root

	local window = Window.new(PlayGiftLadder.WINDOW, "Play gifts", "Gift", root)
	window.close.Activated:Connect(function()
		window.layer.Visible = false
	end)
	local pad = Instance.new("UIPadding")
	pad.Name = "Pad"
	pad.Parent = window.body
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 12)
	stack.Parent = window.body
	local tiles = frame("Tiles", window.body)
	tiles.LayoutOrder = 1
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.Parent = tiles
	local foot = frame("Foot", window.body)
	foot.LayoutOrder = 2
	local note = words("Note", foot, 19)
	note.FontFace = Kit.BODY_FACE
	note.TextColor3 = Kit.INK_SOFT
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.TextWrapped = true
	local claim = Window.button("Claim", "Claim", foot, GREEN_TOP, GREEN_BOTTOM)
	claim.AnchorPoint = Vector2.new(1, 0)
	claim.Position = UDim2.fromScale(1, 0)
	local function fire(listeners: { () -> () })
		for _, listener in listeners do
			task.spawn(listener)
		end
	end
	claim.Activated:Connect(function()
		fire(if claimingAll then claimAllListeners else claimListeners)
	end)

	local look = PlayGiftCard.build(window.body, function()
		fire(claimListeners)
	end, function()
		fire(claimAllListeners)
	end)
	local board = PlayGiftBoard.build(window.body, function()
		fire(claimListeners)
	end, function()
		fire(claimAllListeners)
	end)

	local p: Parts = {
		root = root,
		button = button,
		scale = scale,
		ring = r,
		dot = dot,
		window = window,
		pad = pad,
		tiles = tiles,
		row = row,
		foot = foot,
		note = note,
		claim = claim,
		look = look,
		board = board,
	}
	parts = p
	button.Activated:Connect(function()
		for _, listener in openListeners do
			task.spawn(listener)
		end
	end)
	Window.beforeOpen(window, function()
		drawOpen(p)
	end)
	-- the card draws itself whenever UI.open shows it (giftsNoFlash: drawOpen has, before the window was placed)
	window.layer:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.layer.Visible and not LiveFlags.isOn(Window.NO_FLASH_FLAG) then
			drawCard(p)
		end
	end)
	Window.onFill(window, function()
		if window.layer.Visible then
			drawCard(p)
		end
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			drawButton(p)
			drawCard(p)
		end)
	end
	drawButton(p)
	return window.layer
end

return PlayGiftLadder
