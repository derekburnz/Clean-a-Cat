--!strict
-- AwayTop: the join's "+1,240 while away" line as its own small pill at the top middle of the screen (switch awayTop,
-- issue 3490). Derek, 2026-12-17: "the "helpers earned #$ when away" don't put it on top of the money just put it top
-- middle of screen when rejoining". Before it, the line took over the chip by the coin pill (awayCoins, issue 1568).
-- One white pill with the HUD's ink edge: the helpers' picture when they earned part of it (helperAway, issue 2785),
-- the coin, then the green words. It shows nothing that can be pressed. HudController still decides when it shows and
-- fades (AwayRules.SHOW_SECONDS, a tap). It stands in Roblox's top bar row, centred, between Roblox's own buttons at
-- the left and the HUD's round pictures at the right (the room PhoneSteps leaves the step line there): under that row a
-- phone has the quick menu's buttons across the top. When the row is taken (the step line stands in it) or too narrow,
-- it sits where HUD.redraw says, under the wash step line or the tutorial's tip.
--
--   AwayTop.FLAG
--   AwayTop.set(root, state)   state = nil hides it; built on first use, so with the switch off nothing is made
--   AwayTop.shown()            the pill while it shows, else nil (gate scenes)

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))

local AwayTop = {}

AwayTop.FLAG = "awayTop"

local TEXT = 20 -- design px, a touch above the chip's 19: the one thing on the screen just then
local HIGH = TEXT + 16 -- design px, the pill's height
local PIC = TEXT + 8 -- design px, each picture
local PAD_LEFT, PAD_RIGHT, GAP = 12, 14, 6 -- design px
local BAR_MIN = 44 -- real px: a top bar row shorter than this (or none) keeps the pill under it
local LEFT_GAP = 8 -- real px clear of Roblox's own buttons at the bar's left
local RIGHT_ROOM = 240 -- design px at the right of the bar row kept for the HUD's round pictures (PhoneSteps' room)
local SLACK = 1.2 -- measured words run wider on a device than in the gate (ui CONTEXT trap)

export type State = {
	text: string,
	fade: number, -- 0 shown to 1 gone
	helpers: boolean, -- the helpers' picture leads
	top: number, -- screen px from the root's top, when the top bar row cannot hold it
	barFree: boolean, -- nothing else stands in the top bar row's middle
	scale: number, -- the HUD's screen scale
}

type Pieces = {
	holder: Frame,
	scale: UIScale,
	pill: Frame,
	edge: UIStroke,
	helpers: Frame,
	coin: Frame,
	words: TextLabel,
}

local pieces: Pieces? = nil

local function picture(name: string, order: number, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(PIC, PIC)
	frame.LayoutOrder = order
	frame.Parent = parent
	Icons.draw(name, frame)
	return frame
end

local function build(root: Instance): Pieces
	local holder = Instance.new("Frame")
	holder.Name = "AwayTop"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.Size = UDim2.fromOffset(0, 0)
	holder.ZIndex = 5
	holder.Visible = false
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = holder

	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.Size = UDim2.fromOffset(0, HIGH)
	pill.BackgroundColor3 = Kit.WHITE
	pill.Parent = holder
	Kit.corner(pill, UDim.new(0.5, 0))
	local edge = Kit.stroke(pill, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, PAD_LEFT), UDim.new(0, PAD_RIGHT)
	pad.Parent = pill
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, GAP)
	row.Parent = pill

	local helpers = picture("Helpers", 1, pill)
	local coin = picture("Coins", 2, pill)
	local words = Instance.new("TextLabel")
	words.Name = "Text"
	words.BackgroundTransparency = 1
	words.AutomaticSize = Enum.AutomaticSize.X
	words.Size = UDim2.fromScale(0, 1)
	words.Font = Kit.FONT
	words.TextSize = TEXT
	words.TextColor3 = Kit.GAIN_STRONG
	words.LayoutOrder = 3
	Kit.minText(words)
	words.Parent = pill

	holder.Parent = root
	return {
		holder = holder,
		scale = scale,
		pill = pill,
		edge = edge,
		helpers = helpers,
		coin = coin,
		words = words,
	}
end

-- The pill's place in the top bar row (px from the root's top, so negative) with words of TextSize `size`, or nil when
-- the row cannot hold it.
local function barRow(root: Instance, state: State, size: number): number?
	if not state.barFree or not root:IsA("GuiObject") then
		return nil
	end
	local inset = GuiService:GetGuiInset()
	local high = inset.Y
	local pillHigh = HIGH * state.scale
	if high < BAR_MIN or pillHigh > high then
		return nil
	end
	local words = TextService:GetTextSize(state.text, size, Kit.FONT, Vector2.new(10000, 1000)).X
		* SLACK
	local pics = PIC + GAP + (if state.helpers then PIC + GAP else 0)
	local wide = (PAD_LEFT + pics + words + PAD_RIGHT) * state.scale
	local middle = root.AbsolutePosition.X + root.AbsoluteSize.X / 2
	local leftmost = GuiService.TopbarInset.Min.X + LEFT_GAP - inset.X
	local rightmost = root.AbsolutePosition.X + root.AbsoluteSize.X - RIGHT_ROOM * state.scale
	if middle - wide / 2 < leftmost or middle + wide / 2 > rightmost then
		return nil
	end
	return -high + (high - pillHigh) / 2
end

function AwayTop.set(root: Instance?, state: State?)
	local p = pieces
	if state == nil or root == nil then
		if p then
			p.holder.Visible = false
		end
		return
	end
	local made: Pieces = if p ~= nil then p else build(root)
	pieces = made
	local fade = math.clamp(state.fade, 0, 1)
	local size = TEXT
	local bar = barRow(root, state, size)
	if bar == nil and LiveFlags.isOn("bigTextSpots") then
		-- (bigTextSpots, issue 4473) too wide with the player's larger text: at its normal size it may still have the row
		local normal = Kit.keepText(TEXT)
		bar = barRow(root, state, normal)
		if bar ~= nil then
			size = normal
		end
	end
	local top = bar or state.top
	made.words.TextSize = size
	made.holder.Position = UDim2.new(0.5, 0, 0, math.floor(top + 0.5))
	made.scale.Scale = state.scale
	made.words.Text = state.text
	made.words.TextTransparency = fade
	made.pill.BackgroundTransparency = fade
	made.edge.Transparency = fade
	-- the pictures go halfway through the words' fade, as the chip's did
	made.coin.Visible = fade < 0.5
	made.helpers.Visible = state.helpers and fade < 0.5
	made.holder.Visible = true
end

function AwayTop.shown(): Frame?
	local p = pieces
	return if p and p.holder.Visible then p.holder else nil
end

return table.freeze(AwayTop)
