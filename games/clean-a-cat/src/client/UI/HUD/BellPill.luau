--!strict
-- BellPill: the Winter Bells count inside the HUD's coin pill, after the coins (switch christmasEvent, issue 2051,
-- Design-Agent's christmas-bells spec: "a bell picture with a number on the HUD next to the coins, only while the
-- event runs"). Under the number a small bar fills with today's bells to the daily cap and a moon shows when it is
-- full, with no words. A red dot on the bell while the booth's gift or a present waits. The whole piece is the event
-- chip: a tap opens the Event Booth window (UI/EventBoothWindow). Nothing opens by itself.
--
--   BellPill.build(pill, order)   makes it once inside the coin pill (a horizontal list), at LayoutOrder `order`
--   BellPill.set(state)           a BellViewRules.Pill
--   BellPill.fit(icon, scale)     the coin icon's design size and the HUD's screen scale, on every HUD redraw
--   BellPill.onPress(fn)          fn() when the player taps it
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local BellViewRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BellViewRules"))

local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local TextInk = require(script.Parent.Parent:WaitForChild("TextInk"))

local BellPill = {}

local ICON_SHARE = 0.86 -- the bell's size against the coin's
local TEXT_SHARE = 0.62 -- the number's size against the coin icon's
local GAP = 6 -- design px between the bell and its number
local LEAD = 10 -- design px between the coins' number and the bell
local BAR = Vector2.new(64, 9) -- design px: today's bar
local MOON = 20 -- design px
local DOT = 14 -- design px
local OUTLINE = 6 -- design px: the number's ink outline, both sides
local MIN_TAP = 44 -- real px
local BAR_FILL = Color3.fromHex("E8463A") -- a Christmas red on the cream
local BAR_FULL = Color3.fromHex("FFC94D") -- gold once full
local DOT_RED = Color3.fromHex("FF4D4D")

type Parts = {
	frame: Frame,
	icon: Frame,
	amount: TextLabel,
	bar: Frame,
	fill: Frame,
	moon: Frame,
	dot: Frame,
	tap: TextButton,
}

local parts: Parts? = nil
local state: BellViewRules.Pill =
	{ shown = false, text = "0", fill = 0, full = false, ready = false }
local iconSize = 48
local scale = 1
local listeners: { () -> () } = {}

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	p.frame.Visible = state.shown
	if not state.shown then
		return
	end
	local height = iconSize
	local bell = math.floor(iconSize * ICON_SHARE)
	local text = math.floor(iconSize * TEXT_SHARE)
	p.icon.Size = UDim2.fromOffset(bell, bell)
	p.icon.Position = UDim2.fromOffset(LEAD, height / 2)
	p.dot.Size = UDim2.fromOffset(DOT, DOT)
	p.dot.Visible = state.ready
	p.amount.Text = state.text
	p.amount.TextSize = text
	local left = LEAD + bell + GAP
	-- (textInk) a thicker outline reaches higher: the number sits lower by as much, clear of the pill's round end
	local edge = TextInk.edge(text, OUTLINE / 2)
	p.amount.Position = UDim2.fromOffset(left, -2 + math.max(0, edge - OUTLINE / 2))
	p.bar.Position = UDim2.fromOffset(left, height - BAR.Y - 2)
	p.bar.Size = UDim2.fromOffset(BAR.X, BAR.Y)
	p.fill.Size = UDim2.fromScale(state.fill, 1)
	p.fill.Visible = state.fill > 0
	p.fill.BackgroundColor3 = if state.full then BAR_FULL else BAR_FILL
	p.moon.Visible = state.full
	p.moon.Size = UDim2.fromOffset(MOON, MOON)
	p.moon.Position = UDim2.fromOffset(left + BAR.X + 4, height - BAR.Y / 2 - 2)
	local words = TextService:GetTextSize(state.text, text, Kit.FONT, Vector2.new(10000, 1000)).X
	-- (textInk) the number's outline grows with its size: room for it both sides
	local right = math.max(words + 2 * edge, BAR.X + (if state.full then MOON + 4 else 0))
	p.frame.Size = UDim2.fromOffset(left + right, height)
	-- a real 44 px tall tap area however small the pill is drawn
	p.tap.Size = UDim2.new(1, 8, 0, math.max(height + 8, math.ceil(MIN_TAP / math.max(scale, 0.1))))
	p.tap:SetAttribute("Says", `{state.text} bells`)
end

function BellPill.set(new: BellViewRules.Pill)
	state = new
	redraw()
end

function BellPill.fit(icon: number, screenScale: number)
	iconSize, scale = icon, screenScale
	redraw()
end

function BellPill.onPress(fn: () -> ())
	table.insert(listeners, fn)
end

function BellPill.build(pill: Frame, order: number)
	local frame = Instance.new("Frame")
	frame.Name = "Bells"
	frame.BackgroundTransparency = 1
	frame.LayoutOrder = order
	frame.Visible = false
	frame.Parent = pill

	local icon = Instance.new("Frame")
	icon.Name = "BellIcon"
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Parent = frame
	Icons.draw(BellViewRules.BELL_ICON, icon)

	local dot = Instance.new("Frame")
	dot.Name = "Ready"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.9, 0.12)
	dot.BackgroundColor3 = DOT_RED
	dot.Visible = false
	dot.ZIndex = 3
	Kit.corner(dot, UDim.new(0.5, 0))
	Kit.stroke(dot, 2)
	dot.Parent = icon

	local amount = Kit.outlined("Amount", frame)
	amount.TextXAlignment = Enum.TextXAlignment.Left

	local bar = Instance.new("Frame")
	bar.Name = "Today"
	bar.BackgroundColor3 = Kit.WHITE
	Kit.corner(bar, UDim.new(0.5, 0))
	Kit.stroke(bar, 2)
	bar.Parent = frame
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = BAR_FILL
	Kit.corner(fill, UDim.new(0.5, 0))
	fill.Parent = bar

	local moon = Instance.new("Frame")
	moon.Name = "Moon"
	moon.BackgroundTransparency = 1
	moon.AnchorPoint = Vector2.new(0, 0.5)
	moon.Visible = false
	moon.Parent = frame
	Icons.draw(BellViewRules.MOON_ICON, moon)

	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.BackgroundTransparency = 1
	tap.AnchorPoint = Vector2.new(0.5, 0.5)
	tap.Position = UDim2.fromScale(0.5, 0.5)
	tap.ZIndex = 4
	tap.Parent = frame
	tap.Activated:Connect(function()
		if state.shown then
			for _, fn in listeners do
				task.spawn(fn)
			end
		end
	end)

	parts = {
		frame = frame,
		icon = icon,
		amount = amount,
		bar = bar,
		fill = fill,
		moon = moon,
		dot = dot,
		tap = tap,
	}
	redraw()
end

return BellPill
