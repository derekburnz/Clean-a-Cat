--!strict
-- SpectateBar: the owner's small bar while he spectates (issue 3386, switch ownerSpectate): who is watched, Prev,
-- Next and Exit, at the bottom middle. UI only: the buttons call the functions SpectateController gives, and the bar
-- shows only to the owner while watching. Buttons are 64 design px tall, 48 real px at the smallest scale.
-- (ownerSpectateTime, issue 4714) A plate above it says how long the watched player has played (SpectateBar.time).
local Players = game:GetService("Players")

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local SpectateBar = {}

local BAR_W, BAR_H = 620, 64
local GAP = 8
local TIME_W, TIME_H, TIME_TEXT = 440, 40, 20

local gui: ScreenGui? = nil
local nameLabel: TextLabel? = nil
local scale: UIScale? = nil
local timePlate: Frame? = nil
local visitLabel: TextLabel? = nil
local totalLabel: TextLabel? = nil
local handlers: { [string]: () -> () }? = nil

local function build(): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = "SpectateBar"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 40
	screen.Enabled = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local ui = Instance.new("UIScale")
	ui.Parent = screen
	scale = ui
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -12)
	bar.Size = UDim2.fromOffset(BAR_W, BAR_H)
	bar.BackgroundTransparency = 1
	bar.Parent = screen
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, GAP)
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = bar
	local function button(
		text: string,
		order: number,
		width: number,
		top: Color3,
		bottom: Color3,
		key: string
	)
		local b = Window.button(text, text, bar, top, bottom)
		b.LayoutOrder = order
		b.Size = UDim2.fromOffset(width, BAR_H)
		b.TextSize = 24
		b.Activated:Connect(function()
			local h = handlers
			if h then
				h[key]()
			end
		end)
		return b
	end
	-- dark words on a white button wear no edge: Window.button's dark one is for white words (issue 4912)
	local function dark(b: TextButton)
		b.TextColor3 = Kit.INK
		b.TextStrokeTransparency = 1
	end
	dark(button("Prev", 1, 110, Color3.fromHex("FFFFFF"), Color3.fromHex("F3E9DF"), "prev"))
	-- the white plate carries the outline, the label sits inside it: a UIStroke on a label would outline its letters
	local plate = Instance.new("Frame")
	plate.Name = "Who"
	plate.LayoutOrder = 2
	plate.Size = UDim2.fromOffset(260, BAR_H)
	plate.BackgroundColor3 = Kit.WHITE
	Kit.corner(plate, UDim.new(0, 16))
	Kit.stroke(plate, 4)
	plate.Parent = bar
	local label = Instance.new("TextLabel")
	label.Name = "Name"
	label.Size = UDim2.new(1, -16, 1, 0)
	label.Position = UDim2.fromOffset(8, 0)
	label.BackgroundTransparency = 1
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = 22
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = ""
	Kit.minText(label)
	label.Parent = plate
	nameLabel = label
	dark(button("Next", 3, 110, Color3.fromHex("FFFFFF"), Color3.fromHex("F3E9DF"), "next"))
	button("Exit", 4, 110, Color3.fromHex("FF7062"), Color3.fromHex("E83A3A"), "exit")
	return screen
end

-- The play time plate: a clock, this visit and the total, each word in a place of its own so nothing moves as it counts.
local function buildTime(screen: ScreenGui): Frame
	local plate = Instance.new("Frame")
	plate.Name = "Time"
	plate.AnchorPoint = Vector2.new(0.5, 1)
	plate.Position = UDim2.new(0.5, 0, 1, -12 - BAR_H - GAP)
	plate.Size = UDim2.fromOffset(TIME_W, TIME_H)
	plate.BackgroundColor3 = Kit.WHITE
	plate.Visible = false
	Kit.corner(plate, UDim.new(0, 14))
	Kit.stroke(plate, 3)
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, 10, 0.5, 0)
	pic.Size = UDim2.fromOffset(28, 28)
	pic.BackgroundTransparency = 1
	pic.Parent = plate
	Icons.draw("Clock", pic)
	local function words(name: string, x: number, width: number): TextLabel
		local label = Instance.new("TextLabel")
		label.Name = name
		label.Position = UDim2.fromOffset(x, 0)
		label.Size = UDim2.new(0, width, 1, 0)
		label.BackgroundTransparency = 1
		label.Font = Kit.FONT
		label.TextColor3 = Kit.INK
		label.TextSize = TIME_TEXT
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = ""
		label.Parent = plate
		return label
	end
	visitLabel = words("Visit", 48, 184)
	totalLabel = words("Total", 236, 194)
	plate.Parent = screen
	return plate
end

local function fit()
	local ui = scale
	if ui then
		local s = Kit.screenScale()
		-- a phone's width holds the bar: it never grows past the screen
		local camera = workspace.CurrentCamera
		local width = if camera then camera.ViewportSize.X else 1280
		ui.Scale = math.min(s, (width - 16) / BAR_W)
	end
end

-- Shows the bar for `who` (a display name), or hides it with nil.
function SpectateBar.show(who: string?)
	local screen = gui
	if screen == nil then
		if who == nil then
			return
		end
		screen = build()
		gui = screen
	end
	local s = screen :: ScreenGui
	s.Enabled = who ~= nil
	local label = nameLabel
	if label and who then
		label.Text = who
	end
	fit()
end

-- (ownerSpectateTime) The two play time lines above the bar (OwnerModeRules.timeWords), or none with nil.
function SpectateBar.time(visit: string?, total: string?)
	local screen = gui
	if screen == nil then
		return
	end
	local plate = timePlate
	if plate == nil then
		if visit == nil then
			return
		end
		plate = buildTime(screen)
		timePlate = plate
	end
	(plate :: Frame).Visible = visit ~= nil
	for label, text in
		{ [visitLabel :: TextLabel] = visit or "", [totalLabel :: TextLabel] = total or "" }
	do
		if label.Text ~= text then
			label.Text = text
			Kit.keepSmall(label, TIME_TEXT)
		end
	end
end

function SpectateBar.setHandlers(prev: () -> (), next: () -> (), exit: () -> ())
	handlers = { prev = prev, next = next, exit = exit }
end

return SpectateBar
