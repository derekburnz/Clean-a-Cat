--!strict
-- AwayTop: the join's "+1,240 while away" line as its own small pill at the top middle of the screen (switch awayTop,
-- issue 3490). Derek, 2026-12-17: "the "helpers earned #$ when away" don't put it on top of the money just put it top
-- middle of screen when rejoining". Before it, the line took over the chip by the coin pill (awayCoins, issue 1568).
-- One white pill with the HUD's ink edge: the helpers' picture when they earned part of it (helperAway, issue 2785),
-- the coin, then the green words. It shows nothing that can be pressed. HudController still decides when it shows and
-- fades (AwayRules.SHOW_SECONDS, a tap); HUD.redraw passes the line here and says how far down it starts, under the
-- wash step line or the tutorial's tip when one is up at the top centre.
--
--   AwayTop.FLAG
--   AwayTop.set(root, state)   state = nil hides it; built on first use, so with the switch off nothing is made
--   AwayTop.shown()            the pill while it shows, else nil (gate scenes)

local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))

local AwayTop = {}

AwayTop.FLAG = "awayTop"

local TEXT = 20 -- design px, a touch above the chip's 19: the one thing on the screen just then
local HIGH = TEXT + 16 -- design px, the pill's height
local PIC = TEXT + 8 -- design px, each picture

export type State = {
	text: string,
	fade: number, -- 0 shown to 1 gone
	helpers: boolean, -- the helpers' picture leads
	top: number, -- screen px from the root's top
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
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 14)
	pad.Parent = pill
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 6)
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
	made.holder.Position = UDim2.new(0.5, 0, 0, math.floor(state.top + 0.5))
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
