--!strict
-- SpaPlain (switch solidWalls, issue 2833): paints a spa plot's walls one colour (SolidWallRules) in place, and gives
-- the plot its own colours back when the switch goes off. PassWearService calls `paint` before a worn look dresses
-- the plot (so the look keeps the solid colours to give back when it comes off) and for plots with no owner. Each
-- part is painted once and remembered with its own colour; a part that came into the plot later (a tier's show
-- pieces, SpaShowService) is painted the next time. Reads the plot's models by name ending, so a rebuilt plot model
-- needs no change here. Server only: what the plot shows is the server's.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SolidWallRules = require(Shared:WaitForChild("SolidWallRules"))
local ThemeInsideRules = require(Shared:WaitForChild("ThemeInsideRules"))
local ThemeOutsideRules = require(Shared:WaitForChild("ThemeOutsideRules"))

local SpaFill = require(script.Parent.SpaFill)

local SpaPlain = {}

local painted: { [Model]: { [BasePart]: Color3 } } = {} -- per plot: each part painted, with its own colour
-- (wallFill, issue 3665) per plot: the old VIP doorway fill's parts painted, with their own colours. Apart from
-- `painted`, as the fill is drawn anew with the plot's Stations folder and its old copies are let go here.
local fillPainted: { [Model]: { [BasePart]: Color3 } } = {}

local function endsWith(name: string, tail: string): boolean
	return string.sub(name, -#tail) == tail
end

-- `part`'s box in the frame `pivot`, as the axis-aligned box round it.
local function boxOf(pivot: CFrame, part: BasePart): ThemeOutsideRules.Box
	local at = pivot:ToObjectSpace(part.CFrame)
	local half = part.Size / 2
	local x, y, z = at.XVector, at.YVector, at.ZVector
	local reach = Vector3.new(
		math.abs(x.X) * half.X + math.abs(y.X) * half.Y + math.abs(z.X) * half.Z,
		math.abs(x.Y) * half.X + math.abs(y.Y) * half.Y + math.abs(z.Y) * half.Z,
		math.abs(x.Z) * half.X + math.abs(y.Z) * half.Y + math.abs(z.Z) * half.Z
	)
	return { min = at.Position - reach, max = at.Position + reach }
end

-- Every BasePart under the plot's direct child Models whose names end with `tail`.
local function partsOf(plot: Model, tail: string): { BasePart }
	local found: { BasePart } = {}
	for _, child in plot:GetChildren() do
		if child:IsA("Model") and endsWith(child.Name, tail) then
			for _, part in child:GetDescendants() do
				if part:IsA("BasePart") then
					table.insert(found, part :: BasePart)
				end
			end
		end
	end
	return found
end

-- (wallFill, issue 3665) The wall piece in the old VIP doorway: its wainscot, rail and grooves take the plot
-- wainscot's colours (SolidWallRules.fillPaint), so no mint patch is left on the solid back wall. Its wall is the
-- plot walls' own cream already; its hotel side and picture keep theirs. With the switch off it gets its own back.
local function paintFill(plot: Model, pivot: CFrame, room: ThemeOutsideRules.Box?)
	local kept: { [BasePart]: Color3 } = fillPainted[plot] or {}
	fillPainted[plot] = kept
	for part in kept do
		if part.Parent == nil then
			kept[part] = nil -- a fill drawn over by a new one
		end
	end
	local fill = SpaFill.of(plot)
	if fill == nil then
		for part, colour in kept do
			part.Color = colour
		end
		table.clear(kept)
		return
	end
	for _, part in fill.faces do
		local had: Color3? = kept[part]
		if had == nil then
			local colour = SolidWallRules.fillPaint(boxOf(pivot, part), room)
			if colour then
				kept[part] = part.Color
				part.Color = colour
			end
		end
	end
end

-- Whether `plot` is painted (its colours are kept to give back).
function SpaPlain.isOn(plot: Model): boolean
	return painted[plot] ~= nil
end

-- Paints `plot`'s walls one colour. Parts painted before are left as they are, so a worn look's colours on them stay.
function SpaPlain.paint(plot: Model)
	for other in painted do
		if other.Parent == nil then
			painted[other] = nil -- a plot model taken away (the layout changed)
			fillPainted[other] = nil
		end
	end
	local kept = painted[plot] or {}
	painted[plot] = kept
	local pivot = plot:GetPivot()
	local walls = partsOf(plot, SolidWallRules.WALLS)
	local boxes: { ThemeOutsideRules.Box } = {}
	for _, part in walls do
		if part.Transparency < 1 then
			table.insert(boxes, boxOf(pivot, part))
		end
	end
	local shell = ThemeOutsideRules.shell(boxes)
	if shell == nil then
		return
	end
	local inners: { ThemeInsideRules.Inner } = {}
	for _, box in boxes do
		local inner = ThemeInsideRules.inner(box, shell :: ThemeOutsideRules.Box)
		if inner then
			table.insert(inners, inner)
		end
	end
	local room = ThemeInsideRules.room(inners)
	local function each(tail: string, parts: { BasePart })
		for _, part in parts do
			if kept[part] == nil then
				local colour = SolidWallRules.paint(
					tail,
					boxOf(pivot, part),
					shell :: ThemeOutsideRules.Box,
					room
				)
				if colour then
					kept[part] = part.Color
					part.Color = colour
				end
			end
		end
	end
	each(SolidWallRules.WALLS, walls)
	for _, tail in SolidWallRules.PAINTED do
		each(tail, partsOf(plot, tail))
	end
	paintFill(plot, pivot, room)
end

-- Gives `plot` its own colours back. Safe to call for a plot that was never painted.
function SpaPlain.clear(plot: Model)
	local fill = fillPainted[plot]
	fillPainted[plot] = nil
	if fill then
		for part, colour in fill do
			part.Color = colour
		end
	end
	local kept = painted[plot]
	painted[plot] = nil
	if kept == nil then
		return
	end
	for part, colour in kept do
		part.Color = colour
	end
end

return SpaPlain
