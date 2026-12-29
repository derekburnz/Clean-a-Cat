--!strict
-- StuckPointer: the stuck pointer's look (switch stuckPointer, issue 2211, StuckRules). A big hand bounces over the
-- HUD button the player needs for their Next goal, pointing down at it, and a small cream card high in the middle shows
-- the goal's picture, "Next goal", its words and a gold Go. With no button on screen for the goal (a wash goal, or a
-- button in the More tray) only the card shows.
--
--   StuckPointer.build(playerGui, onGo)   makes it once, hidden, in its own layer; onGo() when the player presses Go
--   StuckPointer.show(button, line, why, cat)   shows it for `line` ({ text, picture }), the hand over `button` (nil:
--                                         none); cat() is the cat waiting to be taken, which the card keeps off
--   StuckPointer.hide()
--   StuckPointer.isShown()
--
-- It only shows and never opens anything: Go is the only thing in it that takes a press, and what Go does is the
-- caller's. The hand and the card take no touch, so the button under the hand still works. Reduced Motion: the hand
-- holds still.
--
-- (switch stuckClear, issue 4824) The hand stands on the side of the button where it covers no other button and no
-- words, as the yellow arrow does (ArrowClearRules.side), and never on a paid button: with no such place only the card
-- shows. The card keeps off the hand and the HUD's buttons and words.
--
-- (switch stuckOffCat, issue 5183, with stuckClear) The card keeps off the cat waiting to be taken as well: it stood over
-- the cat at the counter on a phone, just above Take. With no place clear of both it stays away while that is so.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowClearRules = require(Shared:WaitForChild("ArrowClearRules"))
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MainQuestRules = require(Shared:WaitForChild("MainQuestRules"))
local StuckRules = require(Shared:WaitForChild("StuckRules"))

local ArrowRoom = require(script.Parent:WaitForChild("ArrowRoom"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local StuckPointer = {}

local HAND = 84 -- design px: the hand's box, the biggest thing in the hint
local MARGIN = 10 -- design px kept to the screen's edges
local CAPTION = 18 -- design px: a HUD button's caption under its face, which the hand keeps clear of from below
local CARD_W = 300 -- design px: the card's width
-- (issue 5016) and on a short screen with larger text: at 300 the words took three lines, and a card that tall had no
-- place between the HUD's buttons and the bottom of the smallest phone
local CARD_W_BIG = 400
local PICTURE = 64 -- design px: the goal's picture
local GO_H = 46 -- design px: Go's height; never under TAP real px, however small the HUD scale draws it
local TAP = 46 -- real px: Go's least height on screen, over the 44 px tap floor
local GOLD = Color3.fromHex("FFD84D") -- the gold of the Next goal's own Go (guideGo) and the tutorial ring

type Line = { text: string, picture: string }

type Parts = {
	layer: ScreenGui,
	hand: Frame,
	handIcon: Frame,
	card: Frame,
	cardScale: UIScale,
	picture: Frame,
	title: TextLabel,
	say: TextLabel,
	go: TextButton,
}

local parts: Parts? = nil
local target: GuiObject? = nil
local stays: ((now: number) -> boolean)? = nil -- (arrowGate) whether the hand may stay on its button
local pick: ArrowRoom.Pick? = nil -- (stuckClear) the side of the button the hand stands on
local cardRead = -math.huge -- (stuckClear) when the card's place was worked out
local cardSize = Vector2.zero -- (stuckClear) and how big the card was then
local cardMiddle: Vector2? = nil -- (stuckClear) the place; (stuckOffCat) nil: none, the card is away
local waitingCat: (() -> Model?)? = nil -- (stuckOffCat) the cat waiting to be taken
local shownAt = 0
local stepping: RBXScriptConnection? = nil

local function box(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Active = false
	f.Parent = parent
	return f
end

function StuckPointer.isShown(): boolean
	return parts ~= nil and (parts :: Parts).card.Visible
end

local function rectOf(g: GuiObject): StuckRules.Rect
	return { at = g.AbsolutePosition, size = g.AbsoluteSize }
end

-- (stuckOffCat) Where the waiting cat is on the screen, in AbsolutePosition's space as ArrowRoom's zones are.
local function catOnScreen(): ArrowClearRules.Zone?
	local camera = Workspace.CurrentCamera
	local cat = if waitingCat and LiveFlags.isOn(StuckRules.CAT_FLAG) then waitingCat() else nil
	if cat == nil or camera == nil then
		return nil
	end
	local box, size = cat:GetBoundingBox()
	local corners = {}
	for _, x in { -0.5, 0.5 } do
		for _, y in { -0.5, 0.5 } do
			for _, z in { -0.5, 0.5 } do
				local at = box:PointToWorldSpace(size * Vector3.new(x, y, z))
				table.insert(corners, (camera:WorldToScreenPoint(at)))
			end
		end
	end
	return StuckRules.catZone(corners)
end

-- (stuckClear) What the card keeps off with the hand at `try`: the rest of the HUD, the button and the whole bounce.
local function withHand(
	try: ArrowRoom.Pick,
	button: GuiObject,
	origin: Vector2
): { ArrowClearRules.Zone }
	local zones = table.clone(try.zones)
	local corner = button.AbsolutePosition - origin
	table.insert(zones, {
		min = corner - try.before,
		max = corner + button.AbsoluteSize + try.after,
		paid = false,
	})
	local far, drawn = ArrowRoom.spot(try, button, origin, 0)
	local near = ArrowRoom.spot(try, button, origin, 1)
	if far and near then
		local half = Vector2.one * drawn / 2
		table.insert(zones, {
			min = ArrowClearRules.low(far, near) - half,
			max = ArrowClearRules.high(far, near) + half,
			paid = false,
		})
	end
	return zones
end

-- (stuckClear) The hand beside `button` (nil: none), clear of the rest of the HUD, `wave` (0 to 1) of its bounce nearer
-- than it rests, and the card clear of both, from its usual top left `at`. The hand is smaller where the card would
-- have no room beside it (the shortest phone with the largest text).
local function placeClear(p: Parts, button: GuiObject?, scale: number, wave: number, at: Vector2)
	local origin = ArrowRoom.origin(p.layer)
	local viewport = p.layer.AbsoluteSize
	local card = p.card.AbsoluteSize
	local gap = ArrowClearRules.GAP * scale
	local usual = at + card / 2
	if card ~= cardSize then -- its words were just laid out
		pick, cardRead, cardSize, cardMiddle = nil, -math.huge, card, nil
	end
	local cat: ArrowClearRules.Zone? = nil
	local function room(zones: { ArrowClearRules.Zone }): Vector2?
		cat = catOnScreen()
		if cat == nil then
			return StuckRules.cardClear(usual, card, viewport, MARGIN * scale, zones, gap)
		end
		local all = table.clone(zones)
		table.insert(all, { min = cat.min - origin, max = cat.max - origin, paid = false })
		return StuckRules.cardOffCat(usual, cardMiddle, card, viewport, MARGIN * scale, all, gap)
	end
	local function middle(zones: { ArrowClearRules.Zone }): Vector2?
		local spot = room(zones)
		return if spot == nil and cat == nil then usual else spot
	end
	local spot: Vector2? = nil
	if button then
		local box, tight = HAND * scale, StuckRules.TIGHT_BOUNCE * scale
		local kept = ArrowRoom.pick(
			button,
			origin,
			viewport,
			{
				{ box = box, gap = gap, nudge = StuckRules.BOUNCE * scale },
				{ box = box, gap = 0, nudge = tight },
				{ box = box / 2, gap = 0, nudge = tight },
			},
			pick,
			function(try)
				return room(withHand(try, button, origin)) ~= nil
			end
		)
		if kept ~= pick then
			pick = kept
			cardMiddle = middle(withHand(kept, button, origin))
		end
		local drawn
		spot, drawn = ArrowRoom.spot(kept, button, origin, wave)
		if spot then
			p.hand.Size = UDim2.fromOffset(drawn, drawn)
			p.hand.Position = UDim2.fromOffset(spot.X, spot.Y)
			p.handIcon.Rotation = ArrowClearRules.TURN[kept.side :: string]
		end
	elseif os.clock() - cardRead >= ArrowRoom.EVERY then
		cardRead = os.clock()
		local zones = ArrowRoom.hud()
		for _, zone in zones do
			zone.min -= origin
			zone.max -= origin
		end
		cardMiddle = middle(zones)
	end
	p.hand.Visible = spot ~= nil
	-- away is off the screen, not hidden: a hidden card's words are not laid out, so its size would not be known
	local corner = if cardMiddle then cardMiddle - card / 2 else -2 * (card + Vector2.one)
	p.card.Position = UDim2.fromOffset(corner.X, corner.Y)
	p.go.Selectable = cardMiddle ~= nil
end

-- Places the hand and the card for this frame, `t` seconds after it showed.
local function place(t: number)
	local p = parts
	if p == nil then
		return
	end
	local scale, short = Kit.screenScale()
	local viewport = p.layer.AbsoluteSize
	if target ~= nil and stays ~= nil and not stays(os.clock()) then
		target = nil -- (arrowGate) nothing to do there any more
	end
	local button = target
	local rect: StuckRules.Rect? = if button and button.AbsoluteSize.X > 0
		then rectOf(button)
		else nil
	p.cardScale.Scale = scale
	local wide = short and Comfort.textScale() > 1 and LiveFlags.isOn(StuckRules.CLEAR_FLAG)
	p.card.Size = UDim2.fromOffset(if wide then CARD_W_BIG else CARD_W, 0)
	p.go.Size = UDim2.new(1, 0, 0, math.max(GO_H, TAP / scale))
	local at = StuckRules.cardAt(p.card.AbsoluteSize, viewport, MARGIN * scale)
	local bounce = StuckRules.bounce(t, Comfort.reducedMotion())
	if LiveFlags.isOn(StuckRules.CLEAR_FLAG) then
		placeClear(p, if rect then button else nil, scale, bounce / StuckRules.BOUNCE, at)
		return
	end
	p.card.Position = UDim2.fromOffset(at.X, at.Y)
	if rect == nil then
		p.hand.Visible = false
		return
	end
	local push = bounce * scale
	local hand = HAND * scale
	local spot, facing = StuckRules.handAt(rect, hand, MARGIN * scale, CAPTION * scale)
	p.hand.Size = UDim2.fromOffset(hand, hand)
	if facing == "down" then
		p.handIcon.Rotation = -90 -- the left-pointing Pointer hand turned to point down
		p.hand.Position = UDim2.fromOffset(spot.X, spot.Y - StuckRules.BOUNCE * scale + push)
	else
		p.handIcon.Rotation = 90 -- turned to point up, under the button
		p.hand.Position = UDim2.fromOffset(spot.X, spot.Y + StuckRules.BOUNCE * scale - push)
	end
	p.hand.Visible = true
end

function StuckPointer.hide()
	target, waitingCat = nil, nil
	pick, cardRead, cardMiddle = nil, -math.huge, nil
	local connection = stepping
	if connection then
		connection:Disconnect()
		stepping = nil
	end
	local p = parts
	if p then
		p.card.Visible = false
		p.hand.Visible = false
	end
end

-- `why`: can the player do what the hand points at now, is it done (ArrowGateRules): the hand goes, the card stays.
-- `cat`: the cat waiting to be taken, nil with none (stuckOffCat).
function StuckPointer.show(
	button: GuiObject?,
	line: Line,
	why: ArrowGateRules.Why,
	cat: (() -> Model?)?
)
	local p = parts
	if p == nil then
		return
	end
	StuckPointer.hide()
	target = if ArrowGateRules.may(why, LiveFlags.isOn) then button else nil
	stays = ArrowGateRules.watch(why, LiveFlags.isOn)
	waitingCat = cat
	p.title.Text = MainQuestRules.title(LiveFlags.isOn) -- (mainQuest, issue 4175) "Main Quest", else "Next goal"
	p.say.Text = line.text
	Icons.draw(line.picture, p.picture)
	p.card.Visible = true
	shownAt = os.clock()
	place(0)
	stepping = RunService.RenderStepped:Connect(function()
		place(os.clock() - shownAt)
	end)
end

function StuckPointer.build(playerGui: Instance, onGo: () -> ())
	if parts then
		return
	end
	local layer = Instance.new("ScreenGui")
	layer.Name = "StuckPointer"
	require(script.Parent:WaitForChild("Hints")).mark(layer) -- (hintsToggle) off with Hints off
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = false -- the HUD's own space, so a button's AbsolutePosition places the hand as it is
	layer.DisplayOrder = 2 -- over the HUD; it hides whenever a window or the recap is up (StuckRules)
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local hand = box("Hand", layer)
	hand.AnchorPoint = Vector2.new(0.5, 0.5)
	hand.Visible = false
	local handIcon = box("Turn", hand)
	handIcon.Size = UDim2.fromScale(1, 1)
	Icons.draw("Pointer", handIcon)

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.BackgroundColor3 = Kit.CREAM
	card.BorderSizePixel = 0
	card.Size = UDim2.fromOffset(CARD_W, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.Visible = false
	card.Active = false
	card.Parent = layer
	Kit.corner(card, UDim.new(0, 16))
	Kit.stroke(card, 4)
	local cardScale = Instance.new("UIScale")
	cardScale.Name = "HudScale"
	cardScale.Parent = card
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = card
	local rows = Instance.new("UIListLayout")
	rows.SortOrder = Enum.SortOrder.LayoutOrder
	rows.Padding = UDim.new(0, 8)
	rows.Parent = card

	-- the top row: the goal's picture, then "Next goal" in gold over its words
	local top = box("Top", card)
	top.LayoutOrder = 1
	top.Size = UDim2.new(1, 0, 0, PICTURE)
	top.AutomaticSize = Enum.AutomaticSize.Y
	local picture = box("Picture", top)
	picture.Size = UDim2.fromOffset(PICTURE, PICTURE)
	local words = box("Words", top)
	words.Position = UDim2.fromOffset(PICTURE + 10, 0)
	words.Size = UDim2.new(1, -(PICTURE + 10), 0, 0)
	words.AutomaticSize = Enum.AutomaticSize.Y
	local wordRows = Instance.new("UIListLayout")
	wordRows.SortOrder = Enum.SortOrder.LayoutOrder
	wordRows.Padding = UDim.new(0, 2)
	wordRows.Parent = words
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.LayoutOrder = 1
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 22)
	title.Font = Kit.FONT
	title.TextSize = 18
	title.TextColor3 = Kit.INK_SOFT
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = MainQuestRules.title(LiveFlags.isOn)
	title.Parent = words
	local say = Instance.new("TextLabel")
	say.Name = "Say"
	say.LayoutOrder = 2
	say.BackgroundTransparency = 1
	say.Size = UDim2.fromScale(1, 0)
	say.AutomaticSize = Enum.AutomaticSize.Y
	say.Font = Kit.FONT
	say.TextSize = 22
	say.TextColor3 = Kit.INK
	say.TextWrapped = true
	say.TextXAlignment = Enum.TextXAlignment.Left
	say.Parent = words
	Kit.minText(say)

	-- Go: the one press in the hint
	local go = Instance.new("TextButton")
	go.Name = "Go"
	go.LayoutOrder = 2
	go.AutoButtonColor = true
	go.BackgroundColor3 = GOLD
	go.Size = UDim2.new(1, 0, 0, GO_H)
	go.Font = Kit.FONT
	go.TextSize = 26
	go.TextColor3 = Kit.INK
	go.Text = "Go"
	go.Parent = card
	Kit.corner(go, UDim.new(0, 12))
	Kit.stroke(go, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	go.Activated:Connect(function()
		StuckPointer.hide()
		onGo()
	end)

	parts = {
		layer = layer,
		hand = hand,
		handIcon = handIcon,
		card = card,
		cardScale = cardScale,
		picture = picture,
		title = title,
		say = say,
		go = go,
	}
	layer.Parent = playerGui
end

return StuckPointer
