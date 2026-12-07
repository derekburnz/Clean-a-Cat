--!strict
-- DropButton: puts the cat in the player's arms back on the counter (switch dropButton, issue 1981). Derek,
-- 2026-12-07: "the q to put back thing is really buggy and should just be a like 'drop' button on the bottom of
-- screen (don't have it for tutorial steps)". One button at the bottom middle of the screen while a cat is carried:
-- the pet carrier with a down arrow and the word "Drop". It takes the place of the "Put back" pill in the world
-- (CarryController), which showed only beside the counter place, hid near the tub and needed the Q key.
--
--   DropButton.build(playerGui, press)   makes it once, hidden; press() runs when it is pressed
--   DropButton.set(shown)                shows or hides it (CarryController, via UI.setDrop)
--
-- 64 design px tall, never under 48 real px, above the screen's bottom edge inside the safe area. The Q key and
-- gamepad ButtonY press it too. UI never fires remotes: press() is CarryController's ask.
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent.Parent:WaitForChild("Motion"))

local DropButton = {}

DropButton.LABEL = "Drop"
DropButton.SAYS = "Put the cat back on the counter"
DropButton.ICON = "Crate" -- the pet carrier (Model-Agent's cat with a down arrow takes its place when it is uploaded)

local HEIGHT = 64 -- design px
local MIN_HEIGHT = 48 -- real px: a thumb's reach
local BOTTOM = 18 -- design px above the safe area's bottom edge
local TEXT = 28 -- design px

local button: TextButton? = nil
local label: TextLabel? = nil
local shown = false
local onPress: (() -> ())? = nil

-- A chevron pointing down, from two short bars, so the arrow needs no image upload.
local function arrow(parent: Instance): Frame
	local box = Instance.new("Frame")
	box.Name = "Arrow"
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(0.6, 0.6)
	box.SizeConstraint = Enum.SizeConstraint.RelativeYY
	box.LayoutOrder = 2
	box.Parent = parent
	for _, turn in { 40, -40 } do
		local bar = Instance.new("Frame")
		bar.Name = "Bar"
		bar.BackgroundColor3 = Kit.INK
		bar.BorderSizePixel = 0
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size = UDim2.fromScale(0.62, 0.2)
		-- the two bars meet at the point of the chevron, low in the box
		bar.Position = UDim2.fromScale(0.5 + (if turn > 0 then -0.2 else 0.2), 0.52)
		bar.Rotation = turn
		Kit.corner(bar, UDim.new(1, 0))
		bar.Parent = box
	end
	return box
end

local function redraw()
	local b, l = button, label
	if b == nil or l == nil then
		return
	end
	b.Visible = shown
	if not shown then
		return
	end
	local scale = Kit.screenScale()
	local height = math.max(MIN_HEIGHT, math.floor(HEIGHT * scale + 0.5))
	b.Size = UDim2.fromOffset(0, height)
	b.Position = UDim2.new(0.5, 0, 1, -math.floor(BOTTOM * scale + 0.5))
	l.TextSize = math.floor(TEXT * scale + 0.5)
end

local function press()
	local fn = onPress
	if shown and fn then
		fn()
	end
end

function DropButton.set(on: boolean)
	if shown ~= on then
		shown = on
		redraw()
	end
end

function DropButton.build(playerGui: Instance, pressed: () -> ())
	onPress = pressed
	local gui = Instance.new("ScreenGui")
	gui.Name = "DropBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local b = Instance.new("TextButton")
	b.Name = "Drop"
	b.Text = ""
	b.AutoButtonColor = true
	b.BackgroundColor3 = Kit.WHITE
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.AutomaticSize = Enum.AutomaticSize.X
	b.Selectable = true
	b.Visible = false
	b:SetAttribute("Says", DropButton.SAYS)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Kit.WHITE, Kit.CREAM)
	g.Parent = b
	Kit.corner(b, UDim.new(0, 22))
	local edge = Kit.stroke(b, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 18)
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = b
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = b
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.Size = UDim2.fromScale(1, 1) -- square: both sides follow the button's height
	pic.SizeConstraint = Enum.SizeConstraint.RelativeYY
	pic.LayoutOrder = 1
	pic.Parent = b
	Icons.draw(DropButton.ICON, pic)
	arrow(b)
	local l = Instance.new("TextLabel")
	l.Name = "Label"
	l.LayoutOrder = 3
	l.BackgroundTransparency = 1
	l.Font = Kit.FONT
	l.Text = DropButton.LABEL
	l.TextColor3 = Kit.INK
	l.AutomaticSize = Enum.AutomaticSize.X
	l.Size = UDim2.fromScale(0, 1)
	l.Parent = b
	b.Parent = gui
	Motion.press(b)
	b.Activated:Connect(press)
	gui.Parent = playerGui
	button, label = b, l

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.ButtonY or input.KeyCode == Enum.KeyCode.Q then
			press()
		end
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	redraw()
end

return DropButton
