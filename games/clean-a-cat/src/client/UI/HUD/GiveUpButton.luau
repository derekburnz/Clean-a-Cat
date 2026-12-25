--!strict
-- GiveUpButton: the small Give up button of a wash (switch giveUp, issue 3363). Derek, 2026-12-16: "should have a small
-- give up button in bottom left corner of the screen when washing incase a player wants to stop their cat wash or is
-- stuck and it will just make the cat go back to owner in waiting area". One small cream pill in the bottom left: a
-- left pointing arrow (the cat goes back) and the word "Give up". The first tap turns it gold and asks "Sure?" for
-- GiveUpRules.CONFIRM_SECONDS; a second tap in that time gives up, and it goes back to cream by itself if none comes.
-- On a touch screen it stands just right of the thumbstick's zone, so a thumb on the stick never presses it; (switch
-- washTidy, issue 3893) in the wash's close-up view walking is paused, so there it has the corner itself. It is a
-- quiet pill, 44 design px tall (never under 44 real px), with the same thin edge as the Drop button.
--
--   GiveUpButton.build(playerGui, press)   makes it once, hidden; press() runs on the confirming tap
--   GiveUpButton.set(shown, still)         shows or hides it (ScrubController.giveUpChanged, via HudController);
--                                          `still`: walking is paused (the close-up view)
--
-- (switch padGiveUp, issue 4418) On a controller nothing said how to reach it: the select button (UI/PadMenu) rings it,
-- and it starts with that button's picture, then A's once ringed (UI/PadKey). The ring goes with the button.
--
--   GiveUpButton.padTap() -> GuiButton?    the button while the select button should ring it, else nil
--   GiveUpButton.onChanged(fn)             fn() as it shows or hides
--
-- UI never fires remotes: press() is ScrubController.giveUp, which asks the server.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local GiveUpRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GiveUpRules"))

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent.Parent:WaitForChild("Motion"))
local PadKey = require(script.Parent.Parent:WaitForChild("PadKey"))

local GiveUpButton = {}

GiveUpButton.SAYS = "Give up this wash and send the cat back to its owner"

GiveUpButton.PAD_FLAG = "padGiveUp"

local PAD_KEY = 28 -- design px: the controller button's picture
local BOTTOM = 14 -- design px above the safe area's bottom edge
local TEXT = 20 -- design px
local GOLD_TOP = Color3.fromHex("FFE9A8") -- the Take button's warm gold
local GOLD_BOTTOM = Color3.fromHex("FFC94D")

local button: TextButton? = nil
local label: TextLabel? = nil
local gradient: UIGradient? = nil
local shown = false
local still = false
local surePressedAt: number? = nil
local onPress: (() -> ())? = nil
local turn = 0 -- bumped on each tap, so an old "Sure?" timeout does nothing

local listeners: { () -> () } = {}
local keyDrawn: string? = nil -- the button picture on the pill and its size

function GiveUpButton.padTap(): GuiButton?
	return if shown and LiveFlags.isOn(GiveUpButton.PAD_FLAG) then button else nil
end

function GiveUpButton.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

-- (padGiveUp) the select button's picture before the arrow, A's while the ring is on the pill, none without a gamepad
local function drawKey(b: TextButton, scale: number)
	local key: Enum.KeyCode? = nil
	if GiveUpButton.padTap() ~= nil and Comfort.input() == Enum.PreferredInput.Gamepad then
		key = if GuiService.SelectedObject == b
			then Enum.KeyCode.ButtonA
			else Enum.KeyCode.ButtonSelect
	end
	local size = math.floor(PAD_KEY * scale + 0.5)
	local want = if key then `{key.Name}{size}` else nil
	if want == keyDrawn then
		return
	end
	keyDrawn = want
	local old = b:FindFirstChild("PadKey")
	if old then
		old:Destroy()
	end
	if key then
		local picture = PadKey.new(key, size, "PadKey")
		picture.LayoutOrder = 0
		picture.Parent = b
	end
end

local function redraw()
	local b, l, g = button, label, gradient
	if b == nil or l == nil or g == nil then
		return
	end
	b.Visible = shown
	if not shown then
		return
	end
	local scale = Kit.screenScale()
	b.Size = UDim2.fromOffset(0, GiveUpRules.height(scale))
	local touch = UserInputService.TouchEnabled
	b.Position =
		UDim2.new(0, GiveUpRules.left(touch, scale, still), 1, -math.floor(BOTTOM * scale + 0.5))
	l.TextSize = math.floor(TEXT * scale + 0.5)
	drawKey(b, scale)
	local asking = surePressedAt ~= nil
	l.Text = GiveUpRules.word(asking)
	g.Color = if asking
		then ColorSequence.new(GOLD_TOP, GOLD_BOTTOM)
		else ColorSequence.new(Kit.WHITE, Kit.CREAM)
end

local function reset()
	turn += 1
	surePressedAt = nil
	redraw()
end

local function press()
	if not shown then
		return
	end
	local confirmed, at = GiveUpRules.tap(surePressedAt, os.clock())
	if confirmed then
		reset()
		local fn = onPress
		if fn then
			fn()
		end
		return
	end
	turn += 1
	local mine = turn
	surePressedAt = at
	redraw()
	task.delay(GiveUpRules.CONFIRM_SECONDS, function()
		if turn == mine then
			reset()
		end
	end)
end

function GiveUpButton.set(on: boolean, walkPaused: boolean?)
	local paused = walkPaused == true
	if shown ~= on or still ~= paused then
		shown, still = on, paused
		reset()
		if not on and button and GuiService.SelectedObject == button then
			GuiService.SelectedObject = nil -- (padGiveUp) a ring left on a hidden button holds the stick
		end
		for _, fn in listeners do
			fn()
		end
	end
end

-- A left pointing arrow from two short bars (the cat goes back), so the picture needs no image upload.
local function arrow(parent: Instance)
	local box = Instance.new("Frame")
	box.Name = "Arrow"
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(1, 1) -- square: both sides follow the button's height
	box.SizeConstraint = Enum.SizeConstraint.RelativeYY
	box.LayoutOrder = 1
	box.Active = false
	box.Parent = parent
	for _, turnBy in { -40, 40 } do
		local bar = Instance.new("Frame")
		bar.Name = "Bar"
		bar.BackgroundColor3 = Kit.INK
		bar.BorderSizePixel = 0
		bar.AnchorPoint = Vector2.new(0, 0.5)
		bar.Size = UDim2.fromScale(0.42, 0.11)
		bar.Position = UDim2.fromScale(0.3, 0.5 + (if turnBy < 0 then -0.13 else 0.13))
		bar.Rotation = turnBy
		bar.Active = false
		Kit.corner(bar, UDim.new(1, 0))
		bar.Parent = box
	end
end

function GiveUpButton.build(playerGui: Instance, pressed: () -> ())
	onPress = pressed
	local gui = Instance.new("ScreenGui")
	gui.Name = "GiveUpBar"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5 -- with the Drop and Take buttons: over the HUD, under every window
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local b = Instance.new("TextButton")
	b.Name = "GiveUp"
	b.Text = ""
	b.AutoButtonColor = true
	b.BackgroundColor3 = Kit.WHITE
	b.AnchorPoint = Vector2.new(0, 1)
	b.AutomaticSize = Enum.AutomaticSize.X
	b.Selectable = true -- a controller reaches it with its select ring
	b.Visible = false
	b:SetAttribute("Says", GiveUpButton.SAYS)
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
	arrow(b)
	local l = Instance.new("TextLabel")
	l.Name = "Label"
	l.LayoutOrder = 2
	l.BackgroundTransparency = 1
	l.Font = Kit.FONT
	l.Text = GiveUpRules.ASK
	l.TextColor3 = Kit.INK
	l.AutomaticSize = Enum.AutomaticSize.X
	l.Size = UDim2.fromScale(0, 1)
	l.Active = false
	l.Parent = b
	b.Parent = gui
	Motion.press(b)
	b.Activated:Connect(press)
	gui.Parent = playerGui
	button, label, gradient = b, l, g

	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	-- (padGiveUp) the picture follows the ring and the player's last input
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(redraw)
	Comfort.onInputChanged(redraw)
	redraw()
end

return GiveUpButton
