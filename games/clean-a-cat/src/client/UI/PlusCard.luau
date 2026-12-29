--!strict
-- PlusCard: the Roblox Plus perks card (switch plusPerks, issue 2531; PlusRules), opened only from the small round
-- "+" in the top bar (HUD/SideButtons). One row per perk, picture first so it reads without words, then a gold
-- "Get Roblox Plus" button; a member sees "You have Plus!" in its place. Nothing here opens by itself, counts down or
-- nags, and the X closes it.
--
--   PlusCard.build(root)   makes the window once and returns its layer (UI registers it as windows.Plus)
--   PlusCard.onGet(fn)     fn() when Get Roblox Plus is pressed; the controller asks the server, which opens Roblox's
--                          own Plus prompt (the player's real confirm)
--
-- Membership is the Player attribute PlusRules.ATTRIBUTE, which only the server sets (PlusService).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlusRules = require(Shared:WaitForChild("PlusRules"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Window = require(script.Parent:WaitForChild("Window"))

local PlusCard = {}

-- Design px: full, then a short phone screen.
local SIZES = {
	full = {
		width = 520,
		band = 72,
		title = 34,
		badge = 96,
		pad = 18,
		row = 76,
		pic = 56,
		big = 30,
		say = 22,
		lead = 22,
		button = 64,
		buttonText = 30,
	},
	short = {
		width = 470,
		band = 56,
		title = 30,
		badge = 80,
		pad = 10,
		row = 58,
		pic = 44,
		big = 24,
		say = 18,
		lead = 18,
		button = 60, -- 45 real px at the small phone's 0.75: over the 44 px tap
		buttonText = 24,
	},
}
local SCREEN_MARGIN = 48
local ROW_FILL = Color3.fromHex("FFFDF8")
local ROW_EDGE = Color3.fromHex("F2B01E")
local GOLD_TOP, GOLD_BOTTOM = Color3.fromHex("FFD86B"), Color3.fromHex("F2A516")

type Row = { frame: Frame, pic: Frame, big: TextLabel, say: TextLabel }

local window: Window.Window? = nil
local lead: TextLabel? = nil
local bodyPad: UIPadding? = nil
local bodyStack: UIListLayout? = nil
local rows: { Row } = {}
local getButton: TextButton? = nil
local haveLabel: TextLabel? = nil
local getListeners: { () -> () } = {}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function member(): boolean
	return Players.LocalPlayer:GetAttribute(PlusRules.ATTRIBUTE) == true
end

local function redraw()
	local w = window
	if w == nil or not w.layer.Visible then
		return
	end
	local scale, short = Kit.screenScale()
	local s = if short then SIZES.short else SIZES.full
	local camera = Workspace.CurrentCamera
	local screen = (if camera then camera.ViewportSize.X else 1280) / scale
	-- (phoneFill, issue 3239) wider on a phone, where the window is then drawn larger too
	local width = Window.phoneWidth(w, math.min(s.width, screen - SCREEN_MARGIN))
	Window.fit(w, width, s.band, s.title, s.badge)
	local pad = bodyPad
	if pad then
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, s.pad), UDim.new(0, s.pad)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, s.pad), UDim.new(0, s.pad + 4)
	end
	local stack = bodyStack
	if stack then
		stack.Padding = UDim.new(0, math.floor(s.pad * 0.6))
	end
	local l = lead
	if l then
		l.TextSize = s.lead
		l.Size = UDim2.new(1, 0, 0, s.lead + 6)
	end
	for _, row in rows do
		row.frame.Size = UDim2.new(1, 0, 0, s.row)
		row.pic.Size = UDim2.fromOffset(s.pic, s.pic)
		local left = 10 + s.pic + 12
		row.big.Position = UDim2.new(0, left, 0.5, 0)
		row.big.TextSize = s.big
		local bigWidth = math.ceil(
			TextService:GetTextSize(row.big.Text, s.big, Kit.FONT, Vector2.new(1000, 200)).X
		) + 6 -- the ink outline, each side
		row.say.Position = UDim2.new(0, left + bigWidth + 10, 0.5, 0)
		row.say.Size = UDim2.new(1, -(left + bigWidth + 20), 1, -8)
		row.say.TextSize = s.say
	end
	local has = member()
	local b, have = getButton, haveLabel
	if b then
		b.Visible = not has
		b.Size = UDim2.new(0.8, 0, 0, s.button)
		b.TextSize = s.buttonText
	end
	if have then
		have.Visible = has
		have.Size = UDim2.new(1, 0, 0, s.button)
		have.TextSize = s.buttonText
	end
end

local function perkRow(perk: PlusRules.Perk, parent: Instance, order: number): Row
	local row = frame(`Perk_{perk.key}`, parent)
	row.LayoutOrder = order
	row.BackgroundTransparency = 0
	row.BackgroundColor3 = ROW_FILL
	row:SetAttribute("Hint", `{perk.big} {perk.say}`)
	Kit.corner(row, UDim.new(0, 16))
	local edge = Kit.stroke(row, 3)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = ROW_EDGE
	local pic = frame("Pic", row)
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.new(0, 10, 0.5, 0)
	Icons.draw(perk.icon, pic)
	local big = Kit.outlined("Big", row)
	big.AnchorPoint = Vector2.new(0, 0.5)
	big.AutomaticSize = Enum.AutomaticSize.X
	big.Size = UDim2.new(0, 0, 1, -8)
	big.TextXAlignment = Enum.TextXAlignment.Left
	big.TextColor3 = Kit.GOLD
	big.Text = perk.big
	local say = Instance.new("TextLabel")
	say.Name = "Say"
	say.AnchorPoint = Vector2.new(0, 0.5)
	say.BackgroundTransparency = 1
	say.FontFace = Kit.BODY_FACE
	say.TextColor3 = Kit.INK
	say.TextXAlignment = Enum.TextXAlignment.Left
	say.TextWrapped = true
	say.Text = perk.say
	say.Parent = row
	return { frame = row, pic = pic, big = big, say = say }
end

function PlusCard.onGet(fn: () -> ())
	table.insert(getListeners, fn)
end

function PlusCard.build(root: Instance): Frame
	local w = Window.new(PlusRules.WINDOW, PlusRules.TITLE, "PlusMark", root)
	window = w
	w.close.Activated:Connect(function()
		w.layer.Visible = false
	end)
	local pad = Instance.new("UIPadding")
	pad.Parent = w.body
	bodyPad = pad
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stack.Parent = w.body
	bodyStack = stack

	local leadLabel = Instance.new("TextLabel")
	leadLabel.Name = "Lead"
	leadLabel.LayoutOrder = 1
	leadLabel.BackgroundTransparency = 1
	leadLabel.FontFace = Kit.BODY_FACE
	leadLabel.TextColor3 = Kit.INK_SOFT
	leadLabel.TextXAlignment = Enum.TextXAlignment.Left
	leadLabel.Text = PlusRules.LEAD
	leadLabel.Parent = w.body
	lead = leadLabel

	for index, perk in PlusRules.PERKS do
		table.insert(rows, perkRow(perk, w.body, index + 1))
	end

	local foot = frame("Foot", w.body)
	foot.LayoutOrder = #PlusRules.PERKS + 2
	foot.AutomaticSize = Enum.AutomaticSize.Y
	foot.Size = UDim2.fromScale(1, 0)
	local footPad = Instance.new("UIPadding")
	footPad.PaddingTop = UDim.new(0, 8)
	footPad.Parent = foot
	local footList = Instance.new("UIListLayout")
	footList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	footList.Parent = foot
	local get = Window.button("Get", PlusRules.GET, foot, GOLD_TOP, GOLD_BOTTOM)
	-- (gamepadSafeBuy) a subscription costs real money too: never the gamepad's first pick (its words name no Robux)
	get:SetAttribute("RobuxBuy", true)
	get.Activated:Connect(function()
		if member() then
			return
		end
		for _, listener in getListeners do
			task.spawn(listener)
		end
	end)
	getButton = get
	local have = Kit.outlined("Have", foot)
	have.TextColor3 = Kit.GOLD -- light letters in the ink outline, as the perk numbers
	have.Text = PlusRules.HAVE
	have.Visible = false
	haveLabel = have

	w.layer:GetPropertyChangedSignal("Visible"):Connect(redraw)
	Players.LocalPlayer:GetAttributeChangedSignal(PlusRules.ATTRIBUTE):Connect(redraw)
	Window.onTextSize(w.layer, redraw)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw)
	end
	return w.layer
end

return PlusCard
