--!strict
-- DropButton: puts the cat in the player's arms back on the counter (switch dropButton, issue 1981). Derek,
-- 2026-12-07: "the q to put back thing is really buggy and should just be a like 'drop' button on the bottom of
-- screen (don't have it for tutorial steps)". One small pill at the bottom middle of the screen while a cat is
-- carried: the drop picture (an arrow down onto a pad) and the word "Drop". It takes the place of the "Put back" pill
-- in the world (CarryController), which showed only beside the counter place, hid near the tub and needed the Q key.
--
-- Issue 2494 (Derek, 2026-12-09: "drop button looks buggy and its a crate for some reason make it a random drop
-- button like in catch a cat cafe repo and make it smaller so people don't think they are supposed to click it"):
-- the crate and the drawn chevron are gone; the pill shows the Drop picture (hud_icons.py, the arrow onto a pad
-- of his Catch a Cat Cafe drop picture in our colours) and is about two thirds of its old height, with a thin edge,
-- so it reads as a quiet option and not the next thing to press.
--
--   DropButton.build(playerGui, press, windowOpen)   makes it once, hidden; press() runs when it is pressed;
--                                        windowOpen(): a menu window shows now
--   DropButton.set(shown)                shows or hides it (CarryController, via UI.setDrop)
--   DropButton.setCovered(on)            a card stands on its place: the pill steps away, its keys still work (issue 5194)
--
-- 44 design px tall, never under 44 real px (a thumb's tap), above the screen's bottom edge inside the safe area.
-- The Q key and gamepad ButtonY press it too. UI never fires remotes: press() is CarryController's ask.
-- (switch padLetGo, issue 4421) not while a menu is open: the pill is behind it, and the press meant the menu.
-- (switch padGuides, issue 3295) on a gamepad the pill starts with Y's picture (UI/PadKey), the button that drops.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent.Parent:WaitForChild("Motion"))
local PadKey = require(script.Parent.Parent:WaitForChild("PadKey"))

local DropButton = {}

DropButton.LABEL = "Drop"
DropButton.SAYS = "Put the cat back on the counter"
DropButton.ICON = "Drop" -- an arrow down onto a pad (issue 2494; its stand-in until the upload lands: ⬇️)

local HEIGHT = 44 -- design px (64 before issue 2494)
local MIN_HEIGHT = 44 -- real px: the smallest tap a thumb hits
local BOTTOM = 14 -- design px above the safe area's bottom edge
local TEXT = 20 -- design px
DropButton.PAD_FLAG = "padGuides"
DropButton.MENU_FLAG = "padLetGo"

local button: TextButton? = nil
local label: TextLabel? = nil
local padKey: Frame? = nil
local shown = false
local covered = false
local onPress: (() -> ())? = nil

local function redraw()
	local b, l = button, label
	if b == nil or l == nil then
		return
	end
	b.Visible = shown and not covered
	if not b.Visible then
		return
	end
	local scale = Kit.screenScale()
	local height = math.max(MIN_HEIGHT, math.floor(HEIGHT * scale + 0.5))
	b.Size = UDim2.fromOffset(0, height)
	b.Position = UDim2.new(0.5, 0, 1, -math.floor(BOTTOM * scale + 0.5))
	l.TextSize = math.floor(TEXT * scale + 0.5)
	local key = padKey
	if key then
		-- padGuides: Y's picture only while a gamepad is the player's input
		key.Visible = LiveFlags.isOn(DropButton.PAD_FLAG)
			and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		local side = height - 8 -- the pill's 4 px padding top and bottom
		key.Size = UDim2.fromOffset(side, side)
	end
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

function DropButton.setCovered(on: boolean)
	if covered ~= on then
		covered = on
		redraw()
	end
end

function DropButton.build(playerGui: Instance, pressed: () -> (), windowOpen: (() -> boolean)?)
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
	Kit.corner(b, UDim.new(1, 0))
	local edge = Kit.stroke(b, 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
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
	local key = PadKey.new(Enum.KeyCode.ButtonY, HEIGHT - 8, "PadKey")
	key.LayoutOrder = 0
	key.Visible = false
	key.Parent = b
	padKey = key
	local l = Instance.new("TextLabel")
	l.Name = "Label"
	l.LayoutOrder = 2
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
			if windowOpen and windowOpen() and LiveFlags.isOn(DropButton.MENU_FLAG) then
				return
			end
			press()
		end
	end)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(redraw)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. DropButton.PAD_FLAG)
		:Connect(redraw)
	redraw()
end

return DropButton
