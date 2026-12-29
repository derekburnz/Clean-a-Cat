--!strict
-- LegendPill (issue 3513, switch legendPolish, Derek 2026-12-17: "the ui legend on the right could be slightly better
-- looks a little lower quality right now"). One button of the Index's rarity legend in the white and pink theme: a
-- white pill with a rounded strip of the rarity's colour at its left, the name in ink, and under it a thin bar of the
-- same colour filling to the share found with the count beside it (green once the block is full). The block in view
-- wears a pale pink fill and a ring of the rarity's rim; the others a soft line. IndexTabs places the buttons and
-- owns the taps; this module only draws one and marks it. Rules in shared/LegendPillRules.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local BrightRow = require(script.Parent:WaitForChild("BrightRow"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LegendPillRules = require(Shared:WaitForChild("LegendPillRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RoundFill = require(script.Parent:WaitForChild("RoundFill"))

local LegendPill = {}

LegendPill.FLAG = LegendPillRules.FLAG

local PICKED = Color3.fromHex("FFE4EE") -- the block in view: a pale pink, the theme's own
local TRACK = Color3.fromHex("F3E3EA") -- the bar's empty part
local COUNT_SIZE = 19

export type Args = {
	parent: Instance,
	name: string,
	order: number,
	label: string,
	count: string,
	share: number,
	colour: Color3,
	rim: Color3,
	width: number,
	height: number,
	nameSize: number,
	alert: boolean,
	on: boolean,
	face: BrightRow.Face?, -- (indexBright, issue 5180) the pill in the rarity's strong colour, words white on it
}

export type Pill = {
	button: TextButton,
	mark: (on: boolean) -> (),
	alertAt: LegendPillRules.Box, -- where the red "!" goes (IndexTabs draws it)
}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function label(name: string, parent: Instance, size: number, colour: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = Kit.FONT
	l.TextSize = size
	l.TextColor3 = colour
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.Parent = parent
	return l
end

-- The room across a pill's name has, in design px (the caller sizes the name to it).
function LegendPill.nameRoom(width: number): number
	return LegendPillRules.nameRoom(width)
end

function LegendPill.draw(a: Args): Pill
	local layout = LegendPillRules.layout(
		a.width,
		a.height,
		TextService:GetTextSize(a.count, COUNT_SIZE, Kit.FONT, Vector2.new(10000, 1000)).X,
		a.alert
	)
	local button = Instance.new("TextButton")
	button.Name = a.name
	button.Text = ""
	button.AutoButtonColor = false
	button.LayoutOrder = a.order
	button.BorderSizePixel = 0
	Kit.corner(button, UDim.new(0, 14))
	local edge = Kit.stroke(button, 2)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local strip = frame("Strip", button)
	strip.BackgroundTransparency = 0
	strip.BackgroundColor3 = a.colour
	strip.Position = UDim2.fromOffset(layout.strip.x, layout.strip.y)
	strip.Size = UDim2.fromOffset(layout.strip.w, layout.strip.h)
	Kit.corner(strip, UDim.new(0.5, 0))

	local name = label("Name", button, a.nameSize, Kit.INK)
	name.Position = UDim2.fromOffset(layout.name.x, layout.name.y)
	name.Size = UDim2.fromOffset(LegendPillRules.nameRoom(a.width), layout.name.h)
	name.Text = a.label
	if LiveFlags.isOn("tinyPhone") then
		-- (issue 4438) the smallest phone cut the last letter of "Uncommon"
		local wide =
			TextService:GetTextSize(a.label, a.nameSize, Kit.FONT, Vector2.new(10000, 1000)).X
		local left, room = LegendPillRules.namePlace(a.width, wide)
		name.Position = UDim2.fromOffset(left, layout.name.y)
		name.Size = UDim2.fromOffset(room, layout.name.h)
	end

	local full = a.share >= 1
	if layout.bar.w > 0 then
		local bar = frame("Bar", button)
		bar.BackgroundTransparency = 0
		bar.BackgroundColor3 = TRACK
		bar.Position = UDim2.fromOffset(layout.bar.x, layout.bar.y)
		bar.Size = UDim2.fromOffset(layout.bar.w, layout.bar.h)
		Kit.corner(bar, UDim.new(0.5, 0))
		local fill = frame("Fill", bar)
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = a.colour
		if a.face then
			bar.BackgroundColor3, fill.BackgroundColor3 = BrightRow.TRACK, BrightRow.FILL
		end
		RoundFill.set(fill, LegendPillRules.fillShare(a.share)) -- (barRound) inside the round ends
		fill.Visible = a.share > 0
		Kit.corner(fill, UDim.new(0.5, 0))
	end

	local count = label("Count", button, COUNT_SIZE, if full then Kit.tick() else Kit.INK_SOFT)
	count.TextXAlignment = Enum.TextXAlignment.Right
	count.Position = UDim2.fromOffset(layout.count.x, layout.count.y)
	count.Size = UDim2.fromOffset(layout.count.w, layout.count.h)
	count.Text = a.count

	local face = a.face
	if face then
		BrightRow.paint(button, face)
		strip.Visible = false -- the whole pill says the colour
		for _, words in { name, count } do
			words.TextColor3 = Kit.WHITE
			Kit.stroke(words, 2)
		end
	end

	local function mark(on: boolean)
		if face then
			edge.Color = if on then Kit.INK else face.rim
			edge.Thickness = if on then 4 else 2
			return
		end
		button.BackgroundColor3 = if on then PICKED else Kit.WHITE
		edge.Color = if on then a.rim else Kit.line()
		edge.Thickness = if on then 3 else 2
		strip.Size = UDim2.fromOffset(layout.strip.w + (if on then 2 else 0), layout.strip.h)
	end
	mark(a.on)
	button.Parent = a.parent
	return { button = button, mark = mark, alertAt = layout.alert }
end

return LegendPill
