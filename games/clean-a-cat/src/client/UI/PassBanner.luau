--!strict
-- PassBanner: the CatPass's paid unlock as a banner (switch passBanner, issue 3376; Derek 2026-12-16: "a little
-- better of a button and cool ui not just a plain yellow button"). One tappable cream banner with a gold rim: the
-- CatPass ticket picture, two lines of words and the price in a gold pill, so it reads from the picture and the number
-- alone. Used by the CatPass window's foot and by the Shop's CatPass sales page (UI/PassSales). It only reports a tap;
-- the buy is the existing CatPass buy. No timer, no pulse, no pressure words.
--
--   PassBanner.on()                      the switch
--   PassBanner.build(parent, name)       makes the banner (a button) once and returns its parts
--   PassBanner.apply(parts, look)        sizes and words it for the current screen
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local PassBanner = {}

PassBanner.FLAG = "passBanner"
PassBanner.TICKET = "ShopCatPass"

local FACE_TOP, FACE_BOTTOM = Color3.fromHex("FFFBEA"), Color3.fromHex("FFE7A8")
local PILL_TOP, PILL_BOTTOM = Color3.fromHex("FFD34D"), Color3.fromHex("F5A81C")
local SLACK = 1.2 -- real phones draw words about 15% wider than measured (ui CONTEXT, issue 2483)

export type Parts = {
	button: TextButton,
	ticket: Frame,
	title: TextLabel,
	line: TextLabel,
	pill: Frame,
	price: TextLabel,
}

export type Look = {
	width: number, -- design px across
	height: number,
	title: string,
	line: string, -- "" hides it
	price: string, -- "199 Robux"
	titleSize: number,
	lineSize: number,
	priceSize: number,
	says: string,
}

function PassBanner.on(): boolean
	return LiveFlags.isOn(PassBanner.FLAG)
end

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function label(name: string, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = Kit.FONT
	l.TextColor3 = Kit.INK
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	Kit.minText(l)
	l.Parent = parent
	return l
end

local function measure(text: string, size: number): number
	return math.ceil(
		TextService:GetTextSize(text, size, Kit.FONT, Vector2.new(10000, 1000)).X * SLACK
	)
end

function PassBanner.build(parent: Instance, name: string): Parts
	local button = Window.button(name, "", parent, FACE_TOP, FACE_BOTTOM)
	button:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
	local ticket = frame("Ticket", button)
	ticket.AnchorPoint = Vector2.new(0, 0.5)
	ticket.Rotation = -5
	Icons.draw(PassBanner.TICKET, ticket)
	local title = label("Title", button)
	local line = label("Line", button)
	line.FontFace = Kit.BODY_FACE
	line.TextColor3 = Kit.INK_SOFT
	local pill = frame("Pill", button)
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.BackgroundTransparency = 0
	pill.BackgroundColor3 = Kit.WHITE
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(PILL_TOP, PILL_BOTTOM)
	gradient.Parent = pill
	Kit.corner(pill, UDim.new(0.5, 0))
	Kit.stroke(pill, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local price = Kit.outlined("Price", pill)
	price.AnchorPoint = Vector2.new(0.5, 0.5)
	price.Position = UDim2.fromScale(0.5, 0.5)
	return {
		button = button,
		ticket = ticket,
		title = title,
		line = line,
		pill = pill,
		price = price,
	}
end

function PassBanner.apply(p: Parts, look: Look)
	local h = look.height
	p.button.Size = UDim2.fromOffset(look.width, h)
	p.button:SetAttribute("Says", look.says)
	local tick = h - 14
	p.ticket.Size = UDim2.fromOffset(tick, tick)
	p.ticket.Position = UDim2.fromOffset(10 + tick // 8, h / 2)
	p.price.Text = look.price
	p.price.TextSize = look.priceSize
	local _, short = Kit.screenScale()
	if short then
		Kit.keepSmall(p.price, look.priceSize) -- (bigTextTrue, issue 4512) grown it ran over the pill onto the ticket
	end
	local pillH = math.min(h - 18, math.floor(look.priceSize * 1.9))
	local pillW = math.max(measure(look.price, look.priceSize) + 34, 120)
	p.pill.Size = UDim2.fromOffset(pillW, pillH)
	p.pill.Position = UDim2.new(1, -12, 0.5, 0)
	local left = 10 + tick + 14
	local room = math.max(look.width - left - pillW - 24, 60)
	local hasLine = look.line ~= "" and room >= 120
	p.title.Visible = room >= 70 -- a short screen's head row: the ticket and the price say it
	p.title.Text = look.title
	p.title.TextSize = Kit.fitWide(look.title, look.titleSize, room)
	p.title.Size = UDim2.fromOffset(room, math.ceil(look.titleSize * 1.25))
	p.line.Visible = hasLine
	p.line.Text = look.line
	p.line.TextSize = look.lineSize
	p.line.Size = UDim2.fromOffset(room, math.ceil(look.lineSize * 1.3))
	local block = p.title.Size.Y.Offset + (if hasLine then p.line.Size.Y.Offset else 0)
	local top = math.floor((h - block) / 2)
	p.title.Position = UDim2.fromOffset(left, top)
	p.line.Position = UDim2.fromOffset(left, top + p.title.Size.Y.Offset)
end

return PassBanner
