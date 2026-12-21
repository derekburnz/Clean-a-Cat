--!strict
-- ToolRow: (switch pickTool, issue 1752) the wash tools as a row at the bottom of the screen, where the step tray
-- sits, for when the side table's tools are off the screen, behind something or too small to tap (Design-Agent's spec,
-- point 8). Spa/PickTool decides when the row stands in for the table and what it holds (PickToolRules.Row); this
-- only draws it and hands a tap on a tile back. The same cues as on the table, pictures only: the step's tool on gold,
-- brighter after a wrong tap, the others dimmer, a paw over the right one when the player waits, a wrong tile
-- wiggles, and the taken one grows for a moment.
--
--   ToolRow.build(root, changed) -> UIScale   builds it hidden; changed() runs when it shows or hides, so the HUD
--                                             takes the step tray away while it is up
--   ToolRow.set(row)                          draws the row; nil hides it
--   ToolRow.wiggle(index)                     the wrong tile shakes its head (still with Reduced Motion)
--   ToolRow.onPress(fn)                       fn(index) when a tile is tapped
--   ToolRow.shown() -> boolean
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PawLess = require(Shared:WaitForChild("PawLess"))
local PickToolRules = require(Shared:WaitForChild("PickToolRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))

local ToolRow = {}

local EDGE = 12 -- design px from the screen's bottom, as the step tray
local TILE = 72 -- design px; never under PickToolRules.MIN_TAP real px (redraw)
local GAP = 14
local ICON_SHARE = 0.72 -- of the tile
local PAW = 40 -- design px, the pointing paw over the right tile
local GOLD = Color3.fromHex("FFC94D") -- the step tray's own gold for the current step
local GOLD_BRIGHT = Color3.fromHex("FFB01F") -- after a wrong tap
local DIM = 0.45 -- how see-through the other tiles are

type Tile = {
	button: TextButton,
	face: Frame, -- the drawn tile; it moves inside the button for the wiggle, so the tap area stays put
	edge: UIStroke,
	box: Frame,
	pop: UIScale,
	icon: string?,
	faded: boolean?,
}

local holder: Frame? = nil
local paw: Frame? = nil
local tiles: { Tile } = {}
local row: PickToolRules.Row? = nil
local pressed: ((index: number) -> ())? = nil
local onChanged: (() -> ())? = nil

function ToolRow.shown(): boolean
	return row ~= nil
end

local function redraw()
	local frame = holder
	if frame == nil then
		return
	end
	local now = row
	frame.Visible = now ~= nil
	if now == nil then
		return
	end
	local scale = Kit.screenScale()
	-- a real MIN_TAP px tap however small the HUD is drawn
	local size = math.max(TILE, math.ceil(PickToolRules.MIN_TAP / scale))
	local pointer = paw
	if pointer then
		pointer.Visible = false
	end
	for index, tile in tiles do
		local icon = now.icons[index]
		tile.button.Visible = icon ~= nil
		if icon == nil then
			continue
		end
		local right = index == now.right
		tile.button.Size = UDim2.fromOffset(size, size)
		tile.button:SetAttribute("Says", icon)
		tile.face.BackgroundColor3 = if right
			then (if now.bright then GOLD_BRIGHT else GOLD)
			else Kit.WHITE
		tile.face.BackgroundTransparency = if right then 0 else DIM
		tile.edge.Thickness = if right then 5 else 3
		tile.edge.Transparency = if right then 0 else DIM
		tile.pop.Scale = if now.taken == index then PickToolRules.POP_SCALE else 1
		local inner = math.floor(size * ICON_SHARE)
		tile.box.Size = UDim2.fromOffset(inner, inner)
		local faded = not right
		if tile.icon ~= icon or tile.faded ~= faded then
			tile.icon, tile.faded = icon, faded
			tile.box:ClearAllChildren()
			Icons.draw(icon, tile.box, faded)
		end
		if right and now.paw and pointer then
			pointer.Visible = true
			pointer.Parent = tile.button
		end
	end
end

function ToolRow.set(next: PickToolRules.Row?)
	local was = row ~= nil
	row = next
	redraw()
	local changed = onChanged
	if changed and was ~= (next ~= nil) then
		changed()
	end
end

function ToolRow.wiggle(index: number)
	local tile = tiles[index]
	if tile == nil or row == nil or Comfort.reducedMotion() then
		return
	end
	-- side to side and back to rest, as the tool on the table does (PickToolRules.WIGGLE_*)
	local half = PickToolRules.WIGGLE_SECONDS / (PickToolRules.WIGGLE_TURNS * 2)
	local reach = PickToolRules.WIGGLE_PX
	local tween = TweenService:Create(
		tile.face,
		TweenInfo.new(
			half,
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut,
			PickToolRules.WIGGLE_TURNS - 1,
			true
		),
		{ Position = UDim2.new(0.5, reach, 0.5, 0) }
	)
	tile.face.Position = UDim2.new(0.5, -reach, 0.5, 0)
	tween.Completed:Connect(function()
		tile.face.Position = UDim2.fromScale(0.5, 0.5)
	end)
	tween:Play()
end

function ToolRow.onPress(fn: (index: number) -> ())
	pressed = fn
end

function ToolRow.build(root: Frame, changed: () -> ()): UIScale
	onChanged = changed
	local frame = Instance.new("Frame")
	frame.Name = "ToolRow"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Position = UDim2.new(0.5, 0, 1, -EDGE)
	frame.AutomaticSize = Enum.AutomaticSize.XY
	frame.Size = UDim2.fromOffset(0, 0)
	frame.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, GAP)
	layout.Parent = frame
	tiles = {}
	for index = 1, PickToolRules.SPOTS do
		local button = Instance.new("TextButton")
		button.Name = `Tool{index}`
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundTransparency = 1
		button.LayoutOrder = index
		button.Size = UDim2.fromOffset(TILE, TILE)
		button.Visible = false
		local face = Instance.new("Frame")
		face.Name = "Face"
		face.AnchorPoint = Vector2.new(0.5, 0.5)
		face.Position = UDim2.fromScale(0.5, 0.5)
		face.Size = UDim2.fromScale(1, 1)
		face.BackgroundColor3 = Kit.WHITE
		Kit.corner(face, UDim.new(0, 18))
		local edge = Kit.stroke(face, 3)
		local pop = Instance.new("UIScale")
		pop.Name = "Pop"
		pop.Parent = face
		local box = Instance.new("Frame")
		box.Name = "IconBox"
		box.BackgroundTransparency = 1
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		box.Position = UDim2.fromScale(0.5, 0.5)
		box.Parent = face
		face.Parent = button
		button.Activated:Connect(function()
			local fn = pressed
			if fn and row ~= nil then
				fn(index)
			end
		end)
		button.Parent = frame
		tiles[index] = { button = button, face = face, edge = edge, box = box, pop = pop }
	end
	-- the paw that points at the right tile after a wait: over the tile's top, never a button itself
	local pointer = Instance.new("Frame")
	pointer.Name = "Paw"
	pointer.BackgroundTransparency = 1
	pointer.Active = false
	pointer.AnchorPoint = Vector2.new(0.5, 1)
	pointer.Position = UDim2.new(0.5, 0, 0, 6)
	pointer.Size = UDim2.fromOffset(PAW, PAW)
	pointer.ZIndex = 3
	pointer.Visible = false
	Icons.draw(PawLess.icon("point"), pointer) -- (pawLess) the show-how finger
	paw = pointer
	frame.Parent = root
	holder = frame
	redraw()
	return scale
end

return ToolRow
