--!strict
-- LeaveLines: two big friendly lines above and below Roblox's own leave screen ("Are you sure you want to leave the
-- game?") while its menu is open (issue 726, Derek's ask of 2026-11-26), behind the switch leaveLines, off by
-- default. Roblox's prompt sits in the middle of the screen, so the lines go in the strips it leaves clear: one along
-- the top edge and one along the bottom. LeaveLineRules picks the words: each is true for this player right now, or
-- left out.
--
--   LeaveLines.build(playerGui, hud)  makes its own ScreenGui once, hidden; `hud` (the game's own ScreenGui) steps
--                                 aside while the lines show, so the top line never sits over the coin counter
--   LeaveLines.set(top, bottom)   the two lines (nil leaves one out)
--   LeaveLines.setShown(on)       shows them while Roblox's menu is open
--
--   LeaveLines.setScreen(on, visit, away)  (leaveScreen, issue 1569) the clean screen instead of the two lines: a
--                                 soft backdrop, this visit's coins big on the left ("+820") and what keeps going
--                                 while away on the right; each side left out when nil, the whole screen when both are
--
-- It only shows; nothing here is pressable, and it never opens anything by itself.
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local LeaveLines = {}

local BAND = 0.11 -- of the screen's height for each line
local WIDTH = 0.94 -- of the screen's width
local MAX_TEXT = 72 -- real px
local EDGE = 0.01 -- of the screen's height kept clear above the top line and below the bottom one
-- Bubble Pastel, left to right: pink, lilac, sky, mint, sunny (style guide)
local COLOURS = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("FF8FC2")),
	ColorSequenceKeypoint.new(0.25, Color3.fromHex("C39BFF")),
	ColorSequenceKeypoint.new(0.5, Color3.fromHex("7FD0FF")),
	ColorSequenceKeypoint.new(0.75, Color3.fromHex("6FE3B0")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("FFD45C")),
})

type Parts = {
	gui: ScreenGui,
	top: TextLabel,
	bottom: TextLabel,
	hud: ScreenGui?,
	screen: Frame,
	visitSide: Frame,
	visitNumber: TextLabel,
	awaySide: Frame,
	awayText: TextLabel,
}

local parts: Parts? = nil
local shown = false
local topText: string? = nil
local bottomText: string? = nil
local screenOn = false -- (leaveScreen)
local visitText: string? = nil
local awayText: string? = nil
local BACKDROP_TOP, BACKDROP_BOTTOM = Color3.fromHex("FFE3F1"), Color3.fromHex("DCEBFF") -- soft pink to sky
local SIDE_W = 0.3 -- of the screen's width for each side; Roblox's leave prompt keeps the middle

local function line(name: string, parent: Instance, anchorY: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, anchorY)
	label.Position = UDim2.fromScale(0.5, if anchorY > 0 then 1 - EDGE else EDGE)
	label.Size = UDim2.fromScale(WIDTH, BAND)
	label.Font = Kit.FONT
	label.TextColor3 = Kit.WHITE
	label.TextScaled = true -- turns TextWrapped on: turning that off would stop the shrinking (issue 4861)
	label.Text = ""
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 14
	limit.MaxTextSize = MAX_TEXT
	limit.Parent = label
	local tint = Instance.new("UIGradient")
	tint.Color = COLOURS
	tint.Parent = label
	local edge = Instance.new("UIStroke")
	edge.Color = Kit.INK
	edge.Thickness = 4
	edge.LineJoinMode = Enum.LineJoinMode.Round
	edge.Parent = label
	label.Parent = parent
	return label
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	local screen = screenOn and (visitText ~= nil or awayText ~= nil)
	p.screen.Visible = screen
	p.visitSide.Visible = visitText ~= nil
	p.visitNumber.Text = visitText or ""
	p.awaySide.Visible = awayText ~= nil
	p.awayText.Text = awayText or ""
	p.top.Text = topText or ""
	p.top.Visible = topText ~= nil and not screen
	p.bottom.Text = bottomText or ""
	p.bottom.Visible = bottomText ~= nil and not screen
	local on = shown and (screen or topText ~= nil or bottomText ~= nil)
	p.gui.Enabled = on
	local hud = p.hud
	if hud then
		hud.Enabled = not on
	end
end

function LeaveLines.set(top: string?, bottom: string?)
	topText, bottomText = top, bottom
	redraw()
end

function LeaveLines.setScreen(on: boolean, visit: string?, away: string?)
	screenOn, visitText, awayText = on, visit, away
	redraw()
end

-- One side of the clean screen: a white card with a picture, a small heading and its words.
local function side(
	name: string,
	parent: Instance,
	x: number,
	icon: string,
	heading: string
): (Frame, TextLabel)
	local card = Instance.new("Frame")
	card.Name = name
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(x, 0.5)
	card.Size = UDim2.fromScale(SIDE_W - 0.04, 0.5)
	card.BackgroundColor3 = Kit.WHITE
	Kit.corner(card, UDim.new(0, 24))
	Kit.stroke(card, 4)
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0.03, 0)
	list.Parent = card
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.LayoutOrder = 1
	pic.BackgroundTransparency = 1
	pic.Size = UDim2.fromScale(0.3, 0.3)
	local square = Instance.new("UIAspectRatioConstraint")
	square.Parent = pic
	pic.Parent = card
	Icons.draw(icon, pic)
	local head = Instance.new("TextLabel")
	head.Name = "Heading"
	head.LayoutOrder = 2
	head.BackgroundTransparency = 1
	head.Size = UDim2.fromScale(0.9, 0.12)
	head.Font = Kit.FONT
	head.TextColor3 = Kit.INK
	head.TextScaled = true
	head.Text = heading
	local headLimit = Instance.new("UITextSizeConstraint")
	headLimit.MinTextSize = 14
	headLimit.MaxTextSize = 34
	headLimit.Parent = head
	head.Parent = card
	local body = Instance.new("TextLabel")
	body.Name = "Words"
	body.LayoutOrder = 3
	body.BackgroundTransparency = 1
	body.Size = UDim2.fromScale(0.9, 0.3)
	body.Font = Kit.FONT
	body.TextColor3 = Kit.INK
	body.TextScaled = true
	body.TextWrapped = true
	local bodyLimit = Instance.new("UITextSizeConstraint")
	bodyLimit.MinTextSize = 14
	bodyLimit.MaxTextSize = 72
	bodyLimit.Parent = body
	body.Parent = card
	card.Parent = parent
	return card, body
end

function LeaveLines.setShown(on: boolean)
	shown = on
	redraw()
end

function LeaveLines.build(playerGui: Instance, hud: ScreenGui?)
	local gui = Instance.new("ScreenGui")
	gui.Name = "LeaveLines"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false -- under Roblox's top bar, whose menu buttons stay pressable
	gui.DisplayOrder = 50 -- over everything of ours
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	local top = line("Top", gui, 0)
	local bottom = line("Bottom", gui, 1)
	-- (leaveScreen) the clean backdrop and its two sides
	local screen = Instance.new("Frame")
	screen.Name = "Screen"
	screen.Size = UDim2.fromScale(1, 1)
	screen.BackgroundColor3 = Kit.WHITE
	screen.Visible = false
	local wash = Instance.new("UIGradient")
	wash.Rotation = 90
	wash.Color = ColorSequence.new(BACKDROP_TOP, BACKDROP_BOTTOM)
	wash.Parent = screen
	screen.Parent = gui
	local visitSide, visitNumber = side("Visit", screen, SIDE_W / 2 + 0.02, "Coins", "This visit")
	local awaySide, away =
		side("Away", screen, 1 - SIDE_W / 2 - 0.02, "Helper", "While you're away")
	visitNumber.TextColor3 = Kit.TICK_STRONG
	gui.Parent = playerGui
	parts = {
		gui = gui,
		top = top,
		bottom = bottom,
		hud = hud,
		screen = screen,
		visitSide = visitSide,
		visitNumber = visitNumber,
		awaySide = awaySide,
		awayText = away,
	}
	redraw()
end

return LeaveLines
