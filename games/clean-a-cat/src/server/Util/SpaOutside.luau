--!strict
-- SpaOutside (switch outsideLooks, issue 2798): dresses a spa's outside in the worn wall look's colours
-- (ThemeOutsideRules). PassWearService calls `dress` right after it stands a theme in a plot and `undress` before the
-- theme comes out. The skins go in the theme's own model (ThemeOutsideRules.SKINS), so they leave with it; the trim
-- and outside bands are recoloured in place and get their own colours back on `undress`. Reads the plot's models by
-- name ending: `_Wall` (the shell), `_Trim` and `_Bands`, so a rebuilt plot model (issue 2797) needs no change here.
-- Server only: what the plot shows is the server's, and the pick it shows came through RequestPassWear.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ThemeOutsideRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ThemeOutsideRules"))

local SpaOutside = {}

type Recolour = { part: BasePart, color: Color3 }

local recoloured: { [Model]: { Recolour } } = {} -- per theme model: the plot parts it recoloured, with their colours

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

-- Gives back the colours `theme` took from its plot. Safe to call for a theme that took none.
function SpaOutside.undress(theme: Model)
	local list = recoloured[theme]
	recoloured[theme] = nil
	if list == nil then
		return
	end
	for _, entry in list do
		if entry.part.Parent ~= nil then
			entry.part.Color = entry.color
		end
	end
end

-- Dresses `plot`'s outside in the colours of the worn look `item`, adding the skins to `theme` (already standing in
-- the plot). Nothing for a look with no palette or a plot with no shell walls.
function SpaOutside.dress(plot: Model, theme: Model, item: string?)
	SpaOutside.undress(theme)
	local palette = ThemeOutsideRules.palette(item)
	if palette == nil then
		return
	end
	local pivot = plot:GetPivot()
	local walls = partsOf(plot, "_Wall")
	local boxes: { ThemeOutsideRules.Box } = {}
	for _, part in walls do
		table.insert(boxes, boxOf(pivot, part))
	end
	local shell = ThemeOutsideRules.shell(boxes)
	if shell == nil then
		return
	end
	local skins = Instance.new("Model")
	skins.Name = ThemeOutsideRules.SKINS
	for index, part in walls do
		local skin = if part.Transparency < 1
			then ThemeOutsideRules.skin(boxes[index], shell)
			else nil
		if skin then
			local piece = Instance.new("Part")
			piece.Name = "CleanACat_Theme_Outside"
			piece.Anchored = true
			piece.CanCollide = false
			piece.CanTouch = false
			piece.CanQuery = false
			piece.CastShadow = false
			piece.Material = Enum.Material.SmoothPlastic
			piece.TopSurface = Enum.SurfaceType.Smooth
			piece.BottomSurface = Enum.SurfaceType.Smooth
			piece.Color = if skin.front then palette.front else palette.sides
			piece.Size = skin.max - skin.min
			piece.CFrame = pivot * CFrame.new((skin.min + skin.max) / 2)
			piece.Transparency = part.Transparency
			piece.Parent = skins
		end
	end
	skins.Parent = theme
	local list: { Recolour } = {}
	for _, tail in { "_Trim", "_Bands" } do
		for _, part in partsOf(plot, tail) do
			if
				part.Transparency < 1
				and ThemeOutsideRules.outside(pivot:PointToObjectSpace(part.Position), shell)
			then
				table.insert(list, { part = part, color = part.Color })
				part.Color = palette.accent
			end
		end
	end
	recoloured[theme] = list
end

return SpaOutside
