--!strict
-- CatPassBright (switch passBright, issue 5182): the CatPass window in the Daily rewards colours (Derek, 2026-12-29:
-- "it kinda is just all light and hard to see"). The free row is cool and the paid row warm, so the two read apart
-- from their colours alone; the level 30 cards are the dark one with the gold rim.
--
--   CatPassBright.on()                                 the switch
--   CatPassBright.face(card, edge, paid, level, got)   a reward card's colours; `edge` keeps its own when nil
--   CatPassBright.glow(card, pic)                      the pale round behind the card's picture
--   CatPassBright.badge(mark)                          a white round behind a tick or a lock
--   CatPassBright.tint(parent, face)                   a top to bottom gradient on a white fill
--   CatPassBright.buildUnlock(parent, buy)             the gold button at the head of the locked Paid row
--   CatPassBright.applyUnlock(button, width, height, price, says)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CatPassRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CatPassRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local SmallFit = require(script.Parent:WaitForChild("SmallFit"))
local Window = require(script.Parent:WaitForChild("Window"))

local CatPassBright = {}

CatPassBright.FLAG = "passBright"

export type Face = { top: Color3, bottom: Color3, rim: Color3 }

local function face(top: string, bottom: string, rim: string): Face
	return {
		top = Color3.fromHex(top),
		bottom = Color3.fromHex(bottom),
		rim = Color3.fromHex(rim),
	}
end

-- The Daily cards' colours. No green: the Claim button never sits on its own colour.
local FREE = {
	face("6FC8FF", "2E8BF0", "1A5FB4"), -- blue
	face("7FEBF0", "1FB4C6", "0E7C8C"), -- teal
}
local PAID = {
	face("FFE066", "FFB52E", "C97F0A"), -- yellow
	face("FFB36B", "F9742B", "B84A10"), -- orange
	face("FF9CC6", "F0508F", "AE2A60"), -- pink
}
CatPassBright.NIGHT = face("2B3044", "10131F", "FFC94D")
CatPassBright.FREE_LABEL = FREE[1].top
CatPassBright.TRACK = Color3.fromHex("33141D") -- behind the points bar, and a level not reached yet
local GOT = Color3.fromHex("D9D2CC") -- a claimed card goes this far to grey
local GOT_SHARE = 0.55
local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFE24A"), Color3.fromHex("FFAE1A")

function CatPassBright.on(): boolean
	return LiveFlags.isOn(CatPassBright.FLAG)
end

function CatPassBright.tint(parent: GuiObject, look: Face)
	parent.BackgroundColor3 = Kit.WHITE
	local found = parent:FindFirstChildOfClass("UIGradient") :: UIGradient?
	local gradient: UIGradient = found or Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(look.top, look.bottom)
	gradient.Parent = parent
end

function CatPassBright.face(
	card: GuiObject,
	edge: UIStroke?,
	paid: boolean,
	level: number,
	got: boolean
)
	local set = if paid then PAID else FREE
	local look = if level >= CatPassRules.LEVELS
		then CatPassBright.NIGHT
		else set[(level - 1) % #set + 1]
	local fade = if got then GOT_SHARE else 0
	CatPassBright.tint(card, {
		top = look.top:Lerp(GOT, fade),
		bottom = look.bottom:Lerp(GOT, fade),
		rim = look.rim,
	})
	if edge then
		edge.Color = look.rim:Lerp(GOT, fade)
	end
end

local function round(parent: Instance, name: string): Frame
	local disc = Instance.new("Frame")
	disc.Name = name
	disc.BorderSizePixel = 0
	disc.BackgroundColor3 = Kit.WHITE
	disc.ZIndex = 0
	Kit.corner(disc, UDim.new(0.5, 0))
	disc.Parent = parent
	return disc
end

function CatPassBright.glow(card: GuiObject, pic: GuiObject)
	local disc = round(card, "Glow")
	disc.AnchorPoint = pic.AnchorPoint
	disc.Position = pic.Position
	disc.Size = pic.Size
	disc.BackgroundTransparency = 0.55
end

function CatPassBright.badge(mark: GuiObject)
	round(mark, "Badge").Size = UDim2.fromScale(1, 1)
end

function CatPassBright.buildUnlock(parent: Instance, buy: () -> ()): TextButton
	local button = Window.button("UnlockRow", "", parent, GOLD_TOP, GOLD_BOTTOM)
	button.Visible = false
	button:SetAttribute("RobuxBuy", true) -- (gamepadSafeBuy, issue 3006) never the gamepad's first pick
	button.Activated:Connect(function()
		buy()
	end)
	local crown = Instance.new("Frame")
	crown.Name = "Crown"
	crown.BackgroundTransparency = 1
	crown.AnchorPoint = Vector2.new(0.5, 0)
	crown.Parent = button
	Icons.draw("Crown", crown)
	for _, name in { "Word", "Price" } do
		Kit.outlined(name, button).AutomaticSize = Enum.AutomaticSize.None
	end
	return button
end

local WORD = 19 -- design px: the text size of its two lines, smaller when the price is long
local LINE = 24 -- design px each line takes

function CatPassBright.applyUnlock(
	button: TextButton,
	width: number,
	height: number,
	price: string,
	says: string
)
	button.Size = UDim2.fromOffset(width, height)
	button:SetAttribute("Says", says)
	local side = math.min(height - 2 * LINE - 10, 60)
	local top = math.floor((height - side - 2 * LINE) / 2)
	local crown = button:FindFirstChild("Crown") :: Frame
	crown.Position = UDim2.new(0.5, 0, 0, top)
	crown.Size = UDim2.fromOffset(side, side)
	for index, text in { "Unlock", price } do
		local label = button:FindFirstChild(if index == 1 then "Word" else "Price") :: TextLabel
		label.Position = UDim2.fromOffset(4, top + side + (index - 1) * LINE)
		label.Size = UDim2.fromOffset(width - 8, LINE)
		-- real phones draw words about 15% wider than measured (ui CONTEXT, issue 2483)
		local wide = SmallFit.measure(text, WORD) * 1.2
		SmallFit.hold(label, math.floor(math.min(WORD, WORD * (width - 12) / wide)))
		label.Text = text
	end
end

return table.freeze(CatPassBright)
