--!strict
-- OfferStack (switch phoneMenu, issue 3834; Derek 2026-12-21: "rework how menu appears on mobile and move 2x money
-- (and change image) and how starter pack shows"): on a phone the 2x money button and the Starter Pack button stand
-- here, side by side at the right edge straight under the goal card (or under the coin pill when no goal card
-- shows), out of the left quick menu. Where they would come down beside Roblox's jump button they step left of it.
-- HUD/SideButtons owns the buttons, their looks and taps (PhoneMenuRules.offer says which go here); this module only
-- holds and places them. Nothing here opens anything or fires a remote.
--   OfferStack.build(root)                 the holder, in the HUD root beside SideButtons' frame
--   OfferStack.holder()                    the frame the offer buttons are parented to
--   OfferStack.guest(on)                   (groupAsk, issue 4507) HUD/GroupTile's card stands in it: it shows for that too
--   OfferStack.layout(scale, gap, shown)   its scale (SideButtons' row scale), the gap between tiles, and whether it shows
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PhoneMenuRules = require(Shared:WaitForChild("PhoneMenuRules"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))

local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local QuestTracker = require(script.Parent:WaitForChild("QuestTracker"))
local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))

local OfferStack = {}

local EDGE = 14 -- design px from the root's right edge when no goal card shows, as the compact goal card
local SCREEN_CLEAR = 4 -- real px kept between the words and the screen's right edge
local CAPTION_HANG = 14 -- design px the words under the tiles hang below them

local root: GuiObject? = nil
local frame: Frame? = nil
local frameScale: UIScale? = nil
local list: UIListLayout? = nil
local watched: GuiObject? = nil -- the goal card whose moves re-place the tiles
local watching: { RBXScriptConnection } = {}
local tiles, visitor = false, false -- whether the offer tiles show, and the group tile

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

-- Puts the holder under the goal card, clear of the jump button.
function OfferStack.place()
	local r, f, s = root, frame, frameScale
	if r == nil or f == nil or s == nil or not f.Visible then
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
	f.Position = UDim2.fromOffset(
		math.floor(x - r.AbsolutePosition.X + 0.5),
		math.floor(y - r.AbsolutePosition.Y + 0.5)
	)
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

function OfferStack.guest(on: boolean)
	visitor = on
	local f, s = frame, frameScale
	if f and s and f.Visible ~= (tiles or visitor) then
		s.Scale = Kit.screenScale()
		f.Visible = tiles or visitor
		OfferStack.place()
	end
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
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(OfferStack.place)
	end
end

return OfferStack
