--!strict
-- OfferStack (switch phoneMenu, issue 3834; Derek 2026-12-21: "rework how menu appears on mobile and move 2x money
-- (and change image) and how starter pack shows"): on a phone the 2x money button and the Starter Pack button stand
-- here, side by side at the right edge straight under the goal card (or under the coin pill when no goal card
-- shows), out of the left quick menu. Where they would come down beside Roblox's jump button they step left of it.
-- HUD/SideButtons owns the buttons, their looks and taps (PhoneMenuRules.offer says which go here); this module only
-- holds and places them. With the switch offerBeside (issue 4579) they stand left of the 2x money button at the top
-- right instead (OfferBesideRules), on a tablet too, away while the coin pill is. Nothing here opens anything or fires a remote.
--   OfferStack.build(root)                 the holder, in the HUD root beside SideButtons' frame
--   OfferStack.holder()                    the frame the offer buttons are parented to
--   OfferStack.guest(on, who)              (groupAsk, issue 4507) a card of its own stands in it (HUD/GroupTile's, or
--                                          HUD/StarterStack's as `who`): it shows for that too
--   OfferStack.stand(root, card, own, high, stacked)   puts such a card in it, or at the right edge under the goal card
--   OfferStack.left()                      (offerBeside) the drawn left edge while they stand beside the 2x money, or nil
--   OfferStack.box()                       (offerBeside) left, top, right and bottom then, or nil
--   OfferStack.onMoved(fn)                 fn(rested) when left() changes, and with true once the words have their last size
--   OfferStack.layout(scale, gap, shown)   its scale (SideButtons' row scale), the gap between tiles, and whether it shows
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OfferBesideRules = require(Shared:WaitForChild("OfferBesideRules"))
local PhoneMenuRules = require(Shared:WaitForChild("PhoneMenuRules"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))

local BoostSpot = require(script.Parent:WaitForChild("BoostSpot"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local QuestTracker = require(script.Parent:WaitForChild("QuestTracker"))
local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))

local OfferStack = {}

local EDGE = 14 -- design px from the root's right edge when no goal card shows, as the compact goal card
local SCREEN_CLEAR = 4 -- real px kept between the words and the screen's right edge
local CAPTION_HANG = 14 -- design px the words under the tiles hang below them
local SETTLE = 0.6 -- seconds: (offerBeside) a second look once the words have their last size
local WORD_RIM = 3 -- design px: the words' outline
-- a card that stands at the right edge instead, design px: the pack's ad's own place (StarterAd), and what is kept clear
-- above the bottom edge, with the jump button and without
local CARD_EDGE, CARD_TOP = 22, 108
local CARD_BOTTOM_TOUCH, CARD_BOTTOM = 120, 16

local root: GuiObject? = nil
local frame: Frame? = nil
local frameScale: UIScale? = nil
local list: UIListLayout? = nil
local watched: GuiObject? = nil -- the goal card whose moves re-place the tiles
local watching: { RBXScriptConnection } = {}
local tiles, visitor = false, false -- whether the offer tiles show, and a card of another module (a guest)
local guests: { [string]: boolean } = {} -- who stands in it: "group" and (starterStack) "starter", never both
local drawnLeft: number? = nil -- (offerBeside) OfferStack.left()
local looking = false -- a second look is on its way
local movedListeners: { (rested: boolean) -> () } = {}

-- The bottom and right edge of what the tiles stand under: the goal card, else the coin pill, else the root's corner.
local function anchor(r: GuiObject, scale: number): (number, number)
	local card = QuestTracker.box()
	if card and card.Visible and card.AbsoluteSize.Y > 0 then
		return card.AbsolutePosition.Y + card.AbsoluteSize.Y,
			card.AbsolutePosition.X + card.AbsoluteSize.X
	end
	local right = r.AbsolutePosition.X + r.AbsoluteSize.X - EDGE * scale
	local bottom = r.AbsolutePosition.Y
	local coins = r:FindFirstChild("Coins")
	if coins then
		for _, item in coins:GetDescendants() do
			if item:IsA("GuiObject") and item.Visible and item.AbsoluteSize.Y > 0 then
				bottom = math.max(bottom, item.AbsolutePosition.Y + item.AbsoluteSize.Y)
			end
		end
	end
	return bottom, right
end

-- Roblox's jump button's top and left edge in the HUD's space (the screen under the top bar), as PlayerModule places
-- it (ShowHowRules.touchZones, the box the UI gate checks), or nil without a touch screen.
local function jump(): (number?, number?)
	local camera = Workspace.CurrentCamera
	if camera == nil or not UserInputService.TouchEnabled then
		return nil, nil
	end
	local area = camera.ViewportSize - Vector2.new(0, GuiService:GetGuiInset().Y)
	local zone = ShowHowRules.touchZones(area)[2]
	return zone.min.Y, zone.min.X
end

local function watchCard()
	local card = QuestTracker.box()
	if card == watched then
		return
	end
	for _, connection in watching do
		connection:Disconnect()
	end
	table.clear(watching)
	watched = card
	if card then
		local function moved()
			OfferStack.place()
		end
		table.insert(watching, card:GetPropertyChangedSignal("AbsoluteSize"):Connect(moved))
		table.insert(watching, card:GetPropertyChangedSignal("AbsolutePosition"):Connect(moved))
		table.insert(watching, card:GetPropertyChangedSignal("Visible"):Connect(moved))
	end
end

-- A frame's drawn box with its words': left, top, right, bottom. Pieces inside a hidden one do not count: the group tile
-- and the Starter Pack button wait hidden in the same holder.
local function drawnBox(f: GuiObject, rim: number): (number, number, number, number)
	local x0, y0 = f.AbsolutePosition.X, f.AbsolutePosition.Y
	local x1, y1 = x0 + f.AbsoluteSize.X, y0 + f.AbsoluteSize.Y
	local function look(parent: GuiObject)
		for _, piece in parent:GetChildren() do
			if piece:IsA("GuiObject") and piece.Visible then
				if piece:IsA("TextLabel") and piece.Text ~= "" then
					local at, size = piece.AbsolutePosition, piece.AbsoluteSize
					x0, x1 = math.min(x0, at.X - rim), math.max(x1, at.X + size.X + rim)
					y1 = math.max(y1, at.Y + size.Y + rim)
				end
				look(piece :: GuiObject)
			end
		end
	end
	look(f)
	return x0, y0, x1, y1
end

local function setLeft(new: number?)
	local old = drawnLeft
	if old == new or (old and new and math.abs(old - new) < 1) then
		return
	end
	drawnLeft = new
	for _, fn in movedListeners do
		fn(false)
	end
end

-- Where a child's Position starts: inside the root's UIPadding (96 px sides on a TV, issue 3830; without it the offers
-- stood on the 2x money button there, issue 4747).
local function origin(r: GuiObject): Vector2
	local pad = r:FindFirstChildOfClass("UIPadding")
	if pad == nil then
		return r.AbsolutePosition
	end
	local size = r.AbsoluteSize
	return r.AbsolutePosition
		+ Vector2.new(
			pad.PaddingLeft.Offset + pad.PaddingLeft.Scale * size.X,
			pad.PaddingTop.Offset + pad.PaddingTop.Scale * size.Y
		)
end

-- (offerBeside) Left of the 2x money button, its top level with it; away while the coin pill is.
local function placeBeside(r: GuiObject, f: Frame, scale: number)
	local edge, top = BoostSpot.edge()
	local show = edge ~= nil and (tiles or visitor)
	if f.Visible ~= show then
		f.Visible = show
	end
	if edge == nil or not show then
		setLeft(nil)
		return
	end
	watchCard()
	local rim = WORD_RIM * scale
	local x0, y0, x1, y1 = drawnBox(f, rim)
	local hang = x1 - (f.AbsolutePosition.X + f.AbsoluteSize.X)
	local menuRight: number?, menuBottom: number? = nil, nil
	local menu = r:FindFirstChild("SideButtons")
	if menu and menu:IsA("GuiObject") and menu.Visible then
		for _, button in menu:GetDescendants() do
			local line = button.Parent
			if
				button:IsA("GuiButton")
				and button.Visible
				and line ~= nil
				and line:IsA("GuiObject")
				and line.Visible
			then
				local _, _, right, bottom = drawnBox(button :: GuiObject, rim)
				menuRight = math.max(menuRight or right, right)
				menuBottom = math.max(menuBottom or bottom, bottom)
			end
		end
	end
	local card = QuestTracker.box()
	local cardLeft = if card and card.Visible then card.AbsolutePosition.X else nil
	if card and cardLeft and top + y1 - y0 > card.AbsolutePosition.Y then
		edge = math.min(edge, cardLeft) -- beside the coin pill itself they would come down onto the goal card
	end
	local right, y = OfferBesideRules.spot(edge, top, x1 - x0, menuRight, menuBottom, cardLeft)
	local from = origin(r)
	local want =
		UDim2.fromOffset(math.floor(right - hang - from.X + 0.5), math.floor(y - from.Y + 0.5))
	if f.Position ~= want then
		f.Position = want
		if not looking then
			-- words change size a moment after they are drawn (a larger Roblox text size, a font that loads)
			looking = true
			task.delay(SETTLE, function()
				OfferStack.place()
				for _, fn in movedListeners do
					fn(true) -- the menu's line, by its names' last widths
				end
				looking = false
				OfferStack.place()
			end)
		end
	end
	setLeft(edge - OfferBesideRules.GAP - (x1 - x0))
end

local function besideOn(): boolean
	local _, short = Kit.screenScale()
	return OfferBesideRules.on(LiveFlags.isOn, short, UserInputService.TouchEnabled)
end

-- Puts the holder under the goal card, clear of the jump button.
function OfferStack.place()
	local r, f, s = root, frame, frameScale
	if r == nil or f == nil or s == nil then
		return
	end
	if besideOn() then
		placeBeside(r, f, s.Scale)
		return
	end
	setLeft(nil)
	if not f.Visible then
		return
	end
	watchCard()
	local scale = s.Scale
	local under, right = anchor(r, scale)
	local height = f.AbsoluteSize.Y + CAPTION_HANG * scale
	local jumpTop, jumpLeft = jump()
	-- a word under the corner tile may be wider than its tile (the largest text size): keep it on the screen
	local holderRight = f.AbsolutePosition.X + f.AbsoluteSize.X
	local reach = holderRight
	for _, piece in f:GetDescendants() do
		if piece:IsA("TextLabel") and piece.Visible and piece.Text ~= "" then
			reach = math.max(reach, piece.AbsolutePosition.X + piece.AbsoluteSize.X)
		end
	end
	right = math.min(
		right,
		r.AbsolutePosition.X + r.AbsoluteSize.X - SCREEN_CLEAR - (reach - holderRight)
	)
	local x, y =
		PhoneMenuRules.spot(under, right, PhoneMenuRules.GAP * scale, height, jumpTop, jumpLeft)
	local from = origin(r)
	f.Position = UDim2.fromOffset(math.floor(x - from.X + 0.5), math.floor(y - from.Y + 0.5))
end

function OfferStack.left(): number?
	return drawnLeft
end

function OfferStack.box(): (number?, number, number, number)
	local f, s = frame, frameScale
	if f == nil or s == nil or drawnLeft == nil or not f.Visible then
		return nil, 0, 0, 0
	end
	return drawnBox(f, WORD_RIM * s.Scale)
end

function OfferStack.onMoved(fn: (rested: boolean) -> ())
	table.insert(movedListeners, fn)
end

function OfferStack.holder(): Frame?
	return frame
end

function OfferStack.layout(scale: number, gap: number, shown: boolean)
	local f, s, l = frame, frameScale, list
	if f == nil or s == nil or l == nil then
		return
	end
	s.Scale = scale
	l.Padding = UDim.new(0, gap)
	tiles = shown
	f.Visible = tiles or visitor
	OfferStack.place()
end

function OfferStack.guest(on: boolean, who: string?)
	guests[who or "group"] = on
	visitor = false
	for _, here in guests do
		visitor = visitor or here
	end
	local f, s = frame, frameScale
	if f and s and f.Visible ~= (tiles or visitor) then
		s.Scale = Kit.screenScale()
		f.Visible = tiles or visitor
		OfferStack.place()
	end
end

-- Puts `card` in its place: with the offer tiles, or at the right edge under the goal card. `own` is the card's scale
-- and `high` its height in design px.
function OfferStack.stand(r: GuiObject, card: Frame, own: UIScale, high: number, stacked: boolean)
	local scale = Kit.screenScale()
	if stacked and frame then
		own.Scale = 1 -- the holder carries the screen's scale
		card.Parent = frame
		OfferStack.place()
		return
	end
	own.Scale = scale
	card.Parent = r
	local top, right = CARD_TOP + QuestTracker.reserved(), CARD_EDGE
	local clear = if UserInputService.TouchEnabled then CARD_BOTTOM_TOUCH else CARD_BOTTOM
	if (top + high + clear) * scale > r.AbsoluteSize.Y then
		top, right = CARD_TOP, CARD_EDGE + QuestTracker.span() -- no room under the goal card: beside it, as the ad
	end
	card.Position = UDim2.new(1, -right * scale, 0, top * scale)
end

function OfferStack.build(parent: GuiObject)
	root = parent
	local holder = Instance.new("Frame")
	holder.Name = "Offers"
	TextRoom.hold(holder, true) -- (bigTextTrue) the price hid the "x2" on the picture
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = holder
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.VerticalAlignment = Enum.VerticalAlignment.Top
	row.Parent = holder
	holder.Parent = parent
	frame, frameScale, list = holder, scale, row
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(OfferStack.place)
	QuestTracker.onChanged(OfferStack.place)
	-- (offerBeside) the 2x money button moves with the coin pill, and both step away together
	local function besideMoved()
		if besideOn() then
			OfferStack.place()
		end
	end
	BoostSpot.onPlaced(besideMoved)
	local spot = BoostSpot.holder()
	if spot then
		spot:GetPropertyChangedSignal("Visible"):Connect(besideMoved)
	end
	local menu = parent:FindFirstChild("SideButtons")
	if menu then
		for _, name in { "AbsoluteSize", "Visible" } do
			menu:GetPropertyChangedSignal(name):Connect(besideMoved)
		end
	end
	local function watchPill(pill: Instance)
		if pill.Name == "Coins" and pill:IsA("GuiObject") then
			for _, name in { "AbsoluteSize", "Visible" } do
				pill:GetPropertyChangedSignal(name):Connect(besideMoved)
			end
		end
	end
	local coins = parent:FindFirstChild("Coins")
	if coins then
		watchPill(coins)
	else
		parent.ChildAdded:Connect(watchPill)
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(OfferStack.place)
	end
end

return OfferStack
