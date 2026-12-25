--!strict
-- BoostSpot (switch boostBeside, issue 4298; Derek 2026-12-24: "honestly move this pass on screen to be next to the
-- money up here"): the coin boost button's place just left of the coin pill, on every screen. HUD/SideButtons owns the
-- button, its look and its tap; this module only holds and places it (BoostBesideRules). It shows only while the coin
-- pill does: on the wash screen, or where an open window's X needs the corner, both step away together. Nothing here
-- opens anything or fires a remote.
--   BoostSpot.build(root)              the holder, in the HUD root
--   BoostSpot.holder()                 the frame the button is parented to
--   BoostSpot.layout(scale, wanted)    the HUD's screen scale, and whether the button is offered now
--   BoostSpot.box()                    left, top, right and bottom of the drawn button in real px while it shows, or nil
local Workspace = game:GetService("Workspace")

local BoostBesideRules = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BoostBesideRules")
)

local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))

local BoostSpot = {}

local PILL_RIM = 4 -- design px: the coin pill's outline, drawn outside it (HUD/init)
local TAG_RIM = 2 -- design px: the price tag's rim (SideButtons PRICE.rim)

local root: GuiObject? = nil
local frame: Frame? = nil
local frameScale: UIScale? = nil
local wanted = false
local held: number? = nil -- BoostBesideRules.inset's last answer
local heldFor: { scale: number, reach: number } = { scale = 0, reach = 0 } -- what it was worked out for
local watched: GuiObject? = nil
local listeners: { () -> () } = {}

-- The coin pill, watched from the first time it is there.
local function coinPill(): GuiObject?
	local r = root
	local found = if r then r:FindFirstChild("Coins") else nil
	if found == nil or not found:IsA("GuiObject") then
		return nil
	end
	local pill = found :: GuiObject
	if watched ~= pill then
		watched = pill
		for _, name in { "AbsoluteSize", "AbsolutePosition", "Visible" } do
			pill:GetPropertyChangedSignal(name):Connect(BoostSpot.place)
		end
	end
	return pill
end

-- The drawn button's left and right edges: its square, or its price tag where that is wider.
local function edges(f: Frame, rim: number): (number, number)
	local left, right = f.AbsolutePosition.X, f.AbsolutePosition.X + f.AbsoluteSize.X
	for _, piece in f:GetDescendants() do
		if piece:IsA("TextLabel") and piece.Visible and piece.Text ~= "" then
			left = math.min(left, piece.AbsolutePosition.X - rim)
			right = math.max(right, piece.AbsolutePosition.X + piece.AbsoluteSize.X + rim)
		end
	end
	return left, right
end

function BoostSpot.place()
	local r, f, s = root, frame, frameScale
	if r == nil or f == nil or s == nil then
		return
	end
	local pill = if wanted then coinPill() else nil
	local show = pill ~= nil and pill.Visible
	if f.Visible ~= show then
		f.Visible = show
	end
	if pill == nil or not show then
		return
	end
	local scale = s.Scale
	-- the pill bumps about its right end as coins land (its own scale): its width at rest, so the button stays still
	local pillScale = pill:FindFirstChildOfClass("UIScale") :: UIScale?
	local bump = if pillScale and scale > 0 then math.max(pillScale.Scale / scale, 0.01) else 1
	local pillRight = pill.AbsolutePosition.X + pill.AbsoluteSize.X
	local width = pill.AbsoluteSize.X / bump + PILL_RIM * scale
	-- the friend chip, where a switch still puts it beside the pill
	local friends = r:FindFirstChild("Friends")
	if
		friends
		and friends:IsA("GuiObject")
		and friends.Visible
		and friends.AbsolutePosition.Y < pill.AbsolutePosition.Y + pill.AbsoluteSize.Y - 1
	then
		width = math.max(width, pillRight - friends.AbsolutePosition.X)
	end
	local _, drawnRight = edges(f, TAG_RIM * scale)
	local reach = math.floor(drawnRight - (f.AbsolutePosition.X + f.AbsoluteSize.X) + 0.5)
	if heldFor.scale ~= scale or heldFor.reach ~= reach then
		heldFor = { scale = scale, reach = reach }
		held = nil
	end
	local inset = BoostBesideRules.inset(width, held)
	held = inset
	-- a child's Position starts inside the root's UIPadding (96 px sides on a TV, issue 3830)
	local at = Vector2.new(pillRight - inset - reach, pill.AbsolutePosition.Y - PILL_RIM * scale)
		- r.AbsolutePosition
	local pad = r:FindFirstChildOfClass("UIPadding")
	if pad then
		local size = r.AbsoluteSize
		at -= Vector2.new(
			pad.PaddingLeft.Offset + pad.PaddingLeft.Scale * size.X,
			pad.PaddingTop.Offset + pad.PaddingTop.Scale * size.Y
		)
	end
	local want = UDim2.fromOffset(math.floor(at.X + 0.5), math.floor(at.Y + 0.5))
	if f.Position ~= want then
		f.Position = want
	end
	for _, fn in listeners do
		fn()
	end
end

function BoostSpot.box(): (number?, number, number, number)
	local f, s = frame, frameScale
	if f == nil or s == nil or not f.Visible then
		return nil, 0, 0, 0
	end
	local rim = TAG_RIM * s.Scale
	local left, right = edges(f, rim)
	local bottom = f.AbsolutePosition.Y + f.AbsoluteSize.Y
	for _, piece in f:GetDescendants() do
		if piece:IsA("TextLabel") and piece.Visible and piece.Text ~= "" then
			bottom = math.max(bottom, piece.AbsolutePosition.Y + piece.AbsoluteSize.Y + rim)
		end
	end
	return left, f.AbsolutePosition.Y, right, bottom
end

-- fn() each time the button is placed.
function BoostSpot.onPlaced(fn: () -> ())
	table.insert(listeners, fn)
end

function BoostSpot.holder(): Frame?
	return frame
end

function BoostSpot.layout(scale: number, offered: boolean)
	local s = frameScale
	if s == nil then
		return
	end
	s.Scale = scale
	wanted = offered
	BoostSpot.place()
end

function BoostSpot.build(parent: GuiObject)
	root = parent
	local holder = Instance.new("Frame")
	holder.Name = "BoostSpot"
	TextRoom.hold(holder, true) -- (bigTextTrue) the price hid the "x2" on the picture
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = holder
	holder.Parent = parent
	frame, frameScale = holder, scale
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(BoostSpot.place)
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(BoostSpot.place)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(BoostSpot.place)
	end
end

return BoostSpot
