--!strict
-- SpectateBar: the owner's small bar while he spectates (issue 3386, switch ownerSpectate): who is watched, Prev,
-- Next and Exit, at the bottom middle. UI only: the buttons call the functions SpectateController gives, and the bar
-- shows only to the owner while watching. Buttons are 64 design px tall, 48 real px at the smallest scale.
local Players = game:GetService("Players")

local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local SpectateBar = {}

local BAR_W, BAR_H = 560, 64
local GAP = 8

local gui: ScreenGui? = nil
local nameLabel: TextLabel? = nil
local scale: UIScale? = nil
local handlers: { prev: () -> (), next: () -> (), exit: () -> () }? = nil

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
	button("Prev", 1, 110, Color3.fromHex("FFFFFF"), Color3.fromHex("F3E9DF"), "prev").TextColor3 =
		Kit.INK
	local label = Instance.new("TextLabel")
	label.Name = "Who"
	label.LayoutOrder = 2
	label.Size = UDim2.fromOffset(200, BAR_H)
	label.BackgroundColor3 = Kit.WHITE
	label.Font = Kit.FONT
	label.TextColor3 = Kit.INK
	label.TextSize = 22
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = ""
	Kit.corner(label, UDim.new(0, 16))
	Kit.stroke(label, 4)
	Kit.minText(label)
	label.Parent = bar
	nameLabel = label
	button("Next", 3, 110, Color3.fromHex("FFFFFF"), Color3.fromHex("F3E9DF"), "next").TextColor3 =
		Kit.INK
	button("Exit", 4, 110, Color3.fromHex("FF7062"), Color3.fromHex("E83A3A"), "exit")
	return screen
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

function SpectateBar.setHandlers(prev: () -> (), next: () -> (), exit: () -> ())
	handlers = { prev = prev, next = next, exit = exit }
end

return SpectateBar
