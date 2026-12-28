--!strict
-- BeatCircles: the perfume step's circles on the screen (switch perfumeBeat, issue 4730; PerfumeBeatRules). A pink
-- circle with the perfume's picture sits on the cat and a ring closes onto it: white while it is too soon, gold when a
-- press is Good, green when it is Perfect. A pressed circle pops away under its word. With Reduced Motion the ring
-- stands still and only its colour changes. On a controller the circle shows the button to press.
-- It only draws. Nothing here takes a press: Spa/PerfumeBeat reads the presses and says what to draw.
--
--   BeatCircles.open() -> boolean      makes the layer; false when there is no PlayerGui to put it in
--   BeatCircles.close()                takes it away with every circle on it
--   BeatCircles.area() -> (min, max)   the screen's safe area, in the space of InputObject.Position
--   BeatCircles.zones() -> { Zone }    what the circles keep off, in the same space: the task list, the wash bar, the
--                                      tools, every HUD button and the touch controls that show
--   BeatCircles.side() -> number       a circle's size now, px
--   BeatCircles.draw(index, at, look)  circle `index` with its middle at `at`; a nil `look` takes it away
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PerfumeBeatRules = require(Shared:WaitForChild("PerfumeBeatRules"))

local UI = script.Parent.Parent
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(UI:WaitForChild("Kit"))
local PadKey = require(UI:WaitForChild("PadKey"))

local BeatCircles = {}

BeatCircles.NAME = "CleanACat_BeatCircles"

local PINK = Color3.fromHex("FF9ECF") -- the perfume's bar (WashMeter)
local GREY = Color3.fromHex("C9C3CE")
local GOLD = Color3.fromHex("FFC94D")
local GREEN = Color3.fromHex("5FD94A")
local RING: { [string]: Color3 } = { wait = Kit.WHITE, good = GOLD, perfect = GREEN }
local MARKED: { [string]: Color3 } = { perfect = GREEN, good = GOLD, miss = GREY }
local RING_THICK = 6 -- design px
local OUTLINE = 3 -- px: the circle's own dark edge
local EDGE = 6 -- real px kept to the safe area's edges
local SHRINK = 0.22 -- seconds a settled circle takes to go under its word
local WORD = 30 -- design px: the word's text
local PIECES = { "StepList", "WashMeter", "ToolTray", "ToolRow", "TipLine", "Steps" }
local TOUCH = { "JumpButton", "ThumbstickFrame", "DynamicThumbstickFrame" }

-- `off` seconds from the circle's moment while it waits; once settled its `mark` and the seconds since. `still`:
-- Reduced Motion. `pad`: the player holds a controller.
export type Look = {
	off: number,
	mark: PerfumeBeatRules.Mark?,
	since: number,
	still: boolean,
	pad: boolean,
}

type Circle = {
	holder: Frame,
	face: Frame,
	ring: Frame,
	line: UIStroke,
	word: TextLabel,
	icon: Frame,
	key: Frame?,
}

local layer: ScreenGui? = nil
local full: Frame? = nil -- fills the layer: its corner and size are the safe area's
local circles: { [number]: Circle } = {}

local function disc(name: string, parent: Instance, zindex: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Active = false
	f.ZIndex = zindex
	Kit.corner(f, UDim.new(0.5, 0))
	f.Parent = parent
	return f
end

function BeatCircles.open(): boolean
	if layer and layer.Parent then
		return true
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return false
	end
	local made = Instance.new("ScreenGui")
	made.Name = BeatCircles.NAME
	made.ResetOnSpawn = false
	made.IgnoreGuiInset = false
	made.DisplayOrder = 18 -- over the HUD, under the pointer tip and the windows
	made.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local fill = Instance.new("Frame")
	fill.Name = "Full"
	fill.BackgroundTransparency = 1
	fill.Size = UDim2.fromScale(1, 1)
	fill.Active = false
	fill.Parent = made
	made.Parent = playerGui
	layer, full = made, fill
	return true
end

function BeatCircles.close()
	if layer then
		layer:Destroy()
	end
	layer, full = nil, nil
	table.clear(circles)
end

function BeatCircles.side(): number
	return PerfumeBeatRules.side((Kit.screenScale()))
end

function BeatCircles.area(): (Vector2, Vector2)
	local fill = full
	if fill == nil then
		return Vector2.zero, Vector2.zero
	end
	local edge = Vector2.one * EDGE
	return fill.AbsolutePosition + edge, fill.AbsolutePosition + fill.AbsoluteSize - edge
end

local function shows(piece: GuiObject, top: Instance): boolean
	local up: Instance? = piece
	while up and up ~= top do
		if up:IsA("GuiObject") and not (up :: GuiObject).Visible then
			return false
		end
		up = up.Parent
	end
	return piece.AbsoluteSize.X > 0 and piece.AbsoluteSize.Y > 0
end

function BeatCircles.zones(): { PerfumeBeatRules.Zone }
	local out: { PerfumeBeatRules.Zone } = {}
	local fill, own = full, layer
	local playerGui = if own then own.Parent else nil
	if fill == nil or playerGui == nil then
		return out
	end
	local screen = fill.AbsoluteSize
	local function add(piece: GuiObject, top: Instance)
		local size = piece.AbsoluteSize
		-- a piece as big as a good part of the screen (a tap-out sink, a phone's whole stick side) is no zone
		if (size.X > screen.X * 0.4 and size.Y > screen.Y * 0.4) or not shows(piece, top) then
			return
		end
		table.insert(out, { min = piece.AbsolutePosition, max = piece.AbsolutePosition + size })
	end
	for _, name in { "HUD", "GiveUpBar", "WalkBar" } do
		local gui = playerGui:FindFirstChild(name)
		if gui and gui:IsA("ScreenGui") and gui.Enabled then
			for _, piece in gui:GetDescendants() do
				if
					piece:IsA("GuiButton")
					or (piece:IsA("GuiObject") and table.find(PIECES, piece.Name))
				then
					add(piece :: GuiObject, gui)
				end
			end
		end
	end
	local touch = playerGui:FindFirstChild("TouchGui")
	local controls = if touch
			and touch:IsA("ScreenGui")
			and touch.Enabled
		then touch:FindFirstChild("TouchControlFrame")
		else nil
	if controls then
		for _, name in TOUCH do
			local piece = controls:FindFirstChild(name)
			if piece and piece:IsA("GuiObject") then
				add(piece :: GuiObject, touch :: Instance)
			end
		end
	end
	return out
end

local function make(index: number, parent: Instance): Circle
	-- the earlier circle is the one to press first, so it lies over the next
	local holder = disc(`Circle{index}`, parent, PerfumeBeatRules.COUNT - index + 1)
	local ring = disc("Ring", holder, 1)
	local line = Kit.stroke(ring, 1)
	line.Color = Kit.WHITE
	local edge = disc("Edge", ring, 1)
	Kit.stroke(edge, 1.5)
	local face = disc("Face", holder, 2)
	face.BackgroundTransparency = 0
	face.BackgroundColor3 = PINK
	face.Size = UDim2.fromScale(1, 1)
	Kit.stroke(face, OUTLINE)
	local icon = disc("IconBox", face, 1)
	icon.Size = UDim2.fromScale(0.66, 0.66)
	Icons.draw("Perfume", icon)
	local word = Kit.outlined("Word", holder)
	word.AnchorPoint = Vector2.new(0.5, 0.5)
	word.Position = UDim2.fromScale(0.5, 0.5)
	word.ZIndex = 3
	word.Visible = false
	return {
		holder = holder,
		face = face,
		ring = ring,
		line = line,
		word = word,
		icon = icon,
		key = nil,
	}
end

function BeatCircles.draw(index: number, at: Vector2?, look: Look?)
	local fill = full
	local circle = circles[index]
	if fill == nil or at == nil or look == nil then
		if circle then
			circle.holder:Destroy()
			circles[index] = nil
		end
		return
	end
	if circle == nil then
		circle = make(index, fill)
		circles[index] = circle
	end
	local scale = Kit.screenScale()
	local side = BeatCircles.side()
	local spot = at - fill.AbsolutePosition
	circle.holder.Position = UDim2.fromOffset(spot.X, spot.Y)
	circle.holder.Size = UDim2.fromOffset(side, side)
	local mark = look.mark
	if mark == nil then
		local thick = RING_THICK * scale
		-- it closes onto the circle's outline, not under it, so the green of a Perfect is seen all round
		local ring = side * PerfumeBeatRules.ring(look.off, look.still) + OUTLINE * 2
		circle.ring.Size = UDim2.fromOffset(ring, ring)
		circle.line.Thickness = thick
		circle.line.Color = RING[PerfumeBeatRules.look(look.off)]
		local edge = circle.ring:FindFirstChild("Edge") :: Frame?
		if edge then
			edge.Size = UDim2.new(1, thick * 2, 1, thick * 2)
		end
		local key = circle.key
		if look.pad and key == nil then
			key = PadKey.new(Enum.KeyCode.ButtonA, math.floor(side * 0.6), "Key")
			local made = key :: Frame
			made.AnchorPoint = Vector2.new(0.5, 0.5)
			made.Position = UDim2.fromScale(0.5, 0.5)
			made.Parent = circle.face
			circle.key = made
		end
		if key then
			key.Visible = look.pad
		end
		circle.icon.Visible = not look.pad
		return
	end
	circle.ring.Visible = false
	circle.face.BackgroundColor3 = MARKED[mark]
	local gone = math.clamp(look.since / SHRINK, 0, 1)
	-- a hit swells a little before it goes; with Reduced Motion it only goes
	local size = if look.still
		then 1
		else (if mark == "miss" then 1 - gone else (1 + 0.6 * gone) * (1 - gone ^ 3))
	circle.face.Size = UDim2.fromScale(size, size)
	circle.face.Visible = gone < 1
	circle.word.Visible = true
	circle.word.Text = PerfumeBeatRules.WORDS[mark]
	circle.word.TextColor3 = if mark == "miss" then Kit.WHITE else MARKED[mark]
	circle.word.TextSize = math.max(16, math.floor(WORD * scale + 0.5))
end

return BeatCircles
