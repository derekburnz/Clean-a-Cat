--!strict
-- HireSpot (switch hireSpot, issues 4708 and 4709): the look of the lit Helpers button. The screen dims slightly except
-- round one HUD button and its caption, in a gold ring that pulses; the guide's yellow arrow (UI/GuideArrow) stands
-- beside it as always. When it shows is HireSpotController's.
--
--   HireSpot.show(button, ringOnly)   lights `button`; again with the same button does nothing. `ringOnly`: no dim,
--                           only the ring (questLead)
--   HireSpot.hide()
--   HireSpot.isShown()
--   HireSpot.expect(button), HireSpot.expected()   (questLead) the button that is lit in calm moments, now or soon
--   HireSpot.dark()         how see-through its dim is now, or was if it went a moment ago; 1 with none (UI/WindowDim)
--
-- Not UI/Spotlight (tutorialDim): that one counts as busy (UI.busy), brings its own arrow and words, and lies under the
-- HUD's own top layers, so it would hold up walk-up windows and show a second arrow.
-- It takes no touch and holds nothing up (UI.busy does not know it), so every button and the world under the dim still
-- work. Its layer is built the first time it shows. It follows the button, and is out of sight while the button is.
-- The other buttons' captions stay whole (issue 4982): where one is close, that side of the light, the ring and its pulse
-- moves in toward the button until the caption lies in the dim, but never onto the button's own words.
-- Reduced Motion: no pulse and no fade.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArrowClearRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ArrowClearRules"))

local ArrowRoom = require(script.Parent:WaitForChild("ArrowRoom"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local HireSpot = {}

local ORDER = 6 -- over the HUD and its Take and Drop buttons (5), under the finger (20) and the yellow arrow (30)
local DIM = Color3.fromHex("2A2320") -- warm charcoal
local DIM_SHOW = 0.62 -- how see-through the dim is: slight, the spa stays easy to see
local FADE = 0.35 -- seconds it takes to come
local PAD = 3 -- design px of light round the button and its caption
local STROKE = 5 -- design px: the gold ring
local CORNER = 10 -- design px: a small round, clear of the caption and with little of the square light past it
local GOLD = Color3.fromHex("FFD84D") -- the gold of the goal card's Go
local PULSE = 9 -- design px the outer ring grows as it fades
local PULSE_SECONDS = 1.1 -- in step with the yellow arrow's nudge
local OVER = 200 -- px the dim runs past the screen's edges
local JUST_GONE = 0.05 -- seconds: a window that opens now takes the dim's place

type Parts = {
	layer: ScreenGui,
	dims: { Frame },
	ring: Frame,
	ringLine: UIStroke,
	pulse: Frame,
	pulseLine: UIStroke,
	corners: { UICorner },
}
type Box = { min: Vector2, max: Vector2 }
-- How far the light stands out past the button's own box, and how far the pulse may grow past the light
type Reach = {
	before: Vector2,
	after: Vector2,
	growBefore: Vector2,
	growAfter: Vector2,
	readAt: number,
}

local parts: Parts? = nil
local target: GuiObject? = nil
local reach: Reach? = nil -- read again every ArrowRoom.EVERY seconds
local coming: GuiObject? = nil
local bare = false -- only the ring, no dim
local shownAt = 0
local stepping: RBXScriptConnection? = nil
local goneAt, goneAs = -math.huge, 1 -- when the dim last went out of sight, and how see-through it was

local function outline(name: string, parent: Instance): (Frame, UIStroke, UICorner)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Active = false
	f.ZIndex = 2
	f.Parent = parent
	local corner = Instance.new("UICorner")
	corner.Parent = f
	local line = Kit.stroke(f, STROKE)
	line.Color = GOLD
	return f, line, corner
end

local function build(): Parts?
	if parts then
		return parts
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local layer = Instance.new("ScreenGui")
	layer.Name = "CleanACat_HireSpot"
	layer.ResetOnSpawn = false
	layer.ScreenInsets = Enum.ScreenInsets.None -- the dim leaves no bar beside a notch
	layer.DisplayOrder = ORDER
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	layer.Enabled = false
	local dims: { Frame } = {}
	for index = 1, 4 do
		local dim = Instance.new("Frame")
		dim.Name = `Dim{index}`
		dim.BackgroundColor3 = DIM
		dim.BorderSizePixel = 0
		dim.Active = false
		dim.Parent = layer
		dims[index] = dim
	end
	local ring, ringLine, ringCorner = outline("Ring", layer)
	local pulse, pulseLine, pulseCorner = outline("Pulse", layer)
	layer.Parent = playerGui
	local made: Parts = {
		layer = layer,
		dims = dims,
		ring = ring,
		ringLine = ringLine,
		pulse = pulse,
		pulseLine = pulseLine,
		corners = { ringCorner, pulseCorner },
	}
	parts = made
	return made
end

local function onScreen(gui: GuiObject): boolean
	if gui.AbsoluteSize.X <= 0 then
		return false
	end
	local at: Instance? = gui
	while at do
		if at:IsA("GuiObject") and not (at :: GuiObject).Visible then
			return false
		elseif at:IsA("ScreenGui") then
			return (at :: ScreenGui).Enabled
		end
		at = at.Parent
	end
	return false
end

local function put(piece: Frame, min: Vector2, max: Vector2)
	piece.Position = UDim2.fromOffset(min.X, min.Y)
	piece.Size = UDim2.fromOffset(math.max(0, max.X - min.X), math.max(0, max.Y - min.Y))
end

-- Adds the box of every caption shown under `node`, its ink outline counted in, to `out`, less `origin`; nothing in
-- `skip`. Words on a box of their own (a red "!", a chip) are no captions.
local function captions(node: Instance, skip: GuiObject?, origin: Vector2, out: { Box })
	for _, child in node:GetChildren() do
		if child == skip or (child:IsA("GuiObject") and not child.Visible) then
			continue
		end
		if
			child:IsA("TextLabel")
			and child.Text ~= ""
			and child.BackgroundTransparency >= 1
			and child.AbsoluteSize.X > 0
		then
			local ink = child:FindFirstChildOfClass("UIStroke")
			local rim = Vector2.one * (if ink then ink.Thickness * Comfort.scaleOf(child) else 0)
			local min = child.AbsolutePosition - origin
			table.insert(out, { min = min - rim, max = min + child.AbsoluteSize + rim })
		end
		captions(child, skip, origin, out)
	end
end

-- The box min to max with the sides that come within `line` of a caption moved in until they do not, each the shortest
-- way and never past `own`, the button's own words.
local function keepOff(
	min: Vector2,
	max: Vector2,
	line: number,
	others: { Box },
	own: Box
): (Vector2, Vector2)
	for _, word in others do
		local left = word.max.X + line - min.X
		local right = max.X + line - word.min.X
		local top = word.max.Y + line - min.Y
		local bottom = max.Y + line - word.min.Y
		local least = math.min(left, right, top, bottom)
		if least <= 0 then
			continue
		elseif least == top then
			min = Vector2.new(min.X, math.max(min.Y, math.min(math.ceil(min.Y + top), own.min.Y)))
		elseif least == bottom then
			max =
				Vector2.new(max.X, math.min(max.Y, math.max(math.floor(max.Y - bottom), own.max.Y)))
		elseif least == left then
			min = Vector2.new(math.max(min.X, math.min(math.ceil(min.X + left), own.min.X)), min.Y)
		else
			max =
				Vector2.new(math.min(max.X, math.max(math.floor(max.X - right), own.max.X)), max.Y)
		end
	end
	return min, max
end

local function readReach(lit: GuiObject, origin: Vector2, scale: number): Reach
	local _, all = ArrowRoom.around(lit)
	local pad = Vector2.one * PAD * scale
	-- whole pixels, rounded outward, so no lighter seam runs between the four panels
	local min, max = all.min - origin - pad, all.max - origin + pad
	min = Vector2.new(math.floor(min.X), math.floor(min.Y))
	max = Vector2.new(math.ceil(max.X), math.ceil(max.Y))
	local mine: { Box }, others: { Box } = {}, {}
	local layer = lit:FindFirstAncestorOfClass("ScreenGui")
	captions(lit, nil, origin, mine)
	if layer then
		captions(layer, lit, origin, others)
	end
	local middle = (min + max) / 2
	local own: Box = { min = middle, max = middle }
	for _, word in mine do
		own.min = ArrowClearRules.low(own.min, word.min)
		own.max = ArrowClearRules.high(own.max, word.max)
	end
	local line = STROKE * scale
	local grow = Vector2.one * PULSE * scale
	local farMin, farMax = keepOff(min - grow, max + grow, line, others, own)
	min, max = keepOff(min, max, line, others, own)
	local at = lit.AbsolutePosition - origin
	return {
		before = at - min,
		after = max - (at + lit.AbsoluteSize),
		growBefore = ArrowClearRules.high(min - farMin, Vector2.zero),
		growAfter = ArrowClearRules.high(farMax - max, Vector2.zero),
		readAt = os.clock(),
	}
end

local function putOut(p: Parts)
	if p.layer.Enabled then
		goneAt, goneAs = os.clock(), p.dims[1].BackgroundTransparency
		p.layer.Enabled = false
	end
end

local function place()
	local p, lit = parts, target
	if p == nil or lit == nil then
		return
	end
	if not onScreen(lit) then
		putOut(p)
		return
	end
	p.layer.Enabled = true
	local now = os.clock()
	local at, size = lit.AbsolutePosition, lit.AbsoluteSize
	local scale = Kit.screenScale()
	local still = Comfort.reducedMotion()
	local origin = ArrowRoom.origin(p.layer)
	local screen = p.layer.AbsoluteSize
	local kept = reach
	if kept == nil or now - kept.readAt >= ArrowRoom.EVERY then
		kept = readReach(lit, origin, scale)
		reach = kept
	end
	local far = kept :: Reach
	local min = at - origin - far.before
	local max = at - origin + size + far.after
	min = Vector2.new(math.round(min.X), math.round(min.Y))
	max = Vector2.new(math.round(max.X), math.round(max.Y))
	local low, high = -Vector2.one * OVER, screen + Vector2.one * OVER
	put(p.dims[1], low, Vector2.new(high.X, min.Y))
	put(p.dims[2], Vector2.new(low.X, max.Y), high)
	put(p.dims[3], Vector2.new(low.X, min.Y), Vector2.new(min.X, max.Y))
	put(p.dims[4], Vector2.new(max.X, min.Y), Vector2.new(high.X, max.Y))
	local come = if still then 1 else math.clamp((now - shownAt) / FADE, 0, 1)
	for _, dim in p.dims do
		dim.BackgroundTransparency = if bare then 1 else 1 - (1 - DIM_SHOW) * come
	end
	-- the ring keeps inside the screen where the button stands at its edge
	local line = STROKE * scale
	local edge = Vector2.one * line
	local ringMin = ArrowClearRules.high(min, edge)
	local ringMax = ArrowClearRules.low(max, screen - edge)
	put(p.ring, ringMin, ringMax)
	p.ringLine.Thickness = line
	for _, corner in p.corners do
		corner.CornerRadius = UDim.new(0, CORNER * scale)
	end
	p.ringLine.Transparency = 1 - come
	p.pulse.Visible = not still
	if not still then
		local wave = (now - shownAt) / PULSE_SECONDS % 1
		put(p.pulse, ringMin - far.growBefore * wave, ringMax + far.growAfter * wave)
		p.pulseLine.Thickness = line
		p.pulseLine.Transparency = 1 - come * (1 - wave) * 0.7
	end
end

function HireSpot.expect(button: GuiObject?)
	coming = button
end

function HireSpot.expected(): GuiObject?
	return coming
end

function HireSpot.isShown(): boolean
	return target ~= nil
end

function HireSpot.hide()
	target, reach = nil, nil
	local connection = stepping
	if connection then
		connection:Disconnect()
		stepping = nil
	end
	if parts then
		putOut(parts)
	end
end

function HireSpot.dark(): number
	local p = parts
	if p and p.layer.Enabled then
		return p.dims[1].BackgroundTransparency
	end
	return if os.clock() - goneAt < JUST_GONE then goneAs else 1
end

function HireSpot.show(button: GuiObject, ringOnly: boolean?)
	if (target == button and bare == (ringOnly == true)) or build() == nil then
		return
	end
	HireSpot.hide()
	target = button
	bare = ringOnly == true
	shownAt = os.clock()
	place()
	stepping = RunService.RenderStepped:Connect(place)
end

return HireSpot
