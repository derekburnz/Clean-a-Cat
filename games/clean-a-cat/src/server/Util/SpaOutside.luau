--!strict
-- SpaOutside (switch outsideLooks, issue 2798): dresses a spa's outside in the worn wall look's colours
-- (ThemeOutsideRules). PassWearService calls `dress` right after it stands a theme in a plot and `undress` before the
-- theme comes out. The skins go in the theme's own model (ThemeOutsideRules.SKINS), so they leave with it; the trim
-- and outside bands are recoloured in place and get their own colours back on `undress`. Reads the plot's models by
-- name ending: `_Wall` (the shell), `_Trim` and `_Bands`, so a rebuilt plot model (issue 2797) needs no change here.
-- Server only: what the plot shows is the server's, and the pick it shows came through RequestPassWear.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local ThemeOutsideRules = require(Shared:WaitForChild("ThemeOutsideRules"))

local SpaOutside = {}

type Recolour = { part: BasePart, color: Color3 }

local KEY = "PassThemeOutsideKey" -- on the theme model: the pieces it was dressed for (issue 2824)

local recoloured: { [Model]: { Recolour } } = {} -- per theme model: the plot parts it recoloured, with their colours
local annexOf: { [Model]: Model? } = {} -- (hotelLooks) per theme model: the hotel it dressed, so a new one is dressed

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

-- (hotelLooks, issue 3619) The Cat Hotel annex standing in `plot`'s stations folder, or nil (none built, the switch
-- off, or an older hotel model with no `_Wall` of its own).
local function annexIn(plot: Model): Model?
	if not LiveFlags.isOn(ThemeOutsideRules.ANNEX_FLAG) then
		return nil
	end
	local folder = plot:FindFirstChild(SpaLayout.STATIONS_FOLDER)
	local hotel = if folder then folder:FindFirstChild(HotelRules.AREA_NAME) else nil
	if hotel == nil or not hotel:IsA("Model") or #partsOf(hotel :: Model, "_Wall") == 0 then
		return nil
	end
	return hotel :: Model
end

-- A skin part of colour `colour` for the box `skin` in the frame `pivot`, as transparent as its wall.
local function skinPart(
	pivot: CFrame,
	skin: ThemeOutsideRules.Box,
	colour: Color3,
	see: number
): Part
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
	piece.Color = colour
	piece.Size = skin.max - skin.min
	piece.CFrame = pivot * CFrame.new((skin.min + skin.max) / 2)
	piece.Transparency = see
	return piece
end

-- (hotelLooks) Dresses the hotel annex `hotel` as the plot's outside: skins on its outer walls (into `skins`), its
-- outside bands painted (ThemeOutsideRules.paint), and with `roofToo` its roof slab the roof colour. Every recoloured
-- part goes in `list`. Its walls themselves are never painted: their inner faces are the hotel's inside.
local function dressAnnex(
	hotel: Model,
	palette: ThemeOutsideRules.Palette,
	skins: Model,
	list: { Recolour },
	roofToo: boolean?
)
	local pivot = hotel:GetPivot()
	local walls = partsOf(hotel, "_Wall")
	local boxes: { ThemeOutsideRules.Box } = {}
	for _, part in walls do
		table.insert(boxes, boxOf(pivot, part))
	end
	local shell = ThemeOutsideRules.shell(boxes)
	if shell == nil then
		return
	end
	for index, part in walls do
		local skin = if part.Transparency < 1
			then ThemeOutsideRules.skin(boxes[index], shell)
			else nil
		if skin then
			skinPart(pivot, skin, palette.front, part.Transparency).Parent = skins
		end
	end
	for _, part in partsOf(hotel, "_Bands") do
		local colour = ThemeOutsideRules.paint(boxOf(pivot, part), shell, palette)
		if colour then
			table.insert(list, { part = part, color = part.Color })
			part.Color = colour
		end
	end
	if roofToo then
		local roof = ThemeOutsideRules.roof(palette)
		for _, part in partsOf(hotel, "_Roof") do
			table.insert(list, { part = part, color = part.Color })
			part.Color = roof
		end
	end
end

-- Gives back the colours `theme` took from its plot. Safe to call for a theme that took none.
function SpaOutside.undress(theme: Model)
	local list = recoloured[theme]
	recoloured[theme] = nil
	annexOf[theme] = nil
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
-- (issue 2824) Called again when the plot is drawn again: it is dressed anew only when the pieces it paints changed
-- (a tier's show pieces came back into the plot), so a pick or a build costs nothing here.
-- `wallsToo` (insideLooks on, so the inner faces are skinned as well) paints the shell walls themselves too.
-- `roofToo` (roofLooks, issue 2998) paints the roof: its panels, ridge and ceiling slab the look's roof colour
-- (ThemeOutsideRules.roof), its gable ends (the wedges) the walls' colour.
function SpaOutside.dress(
	plot: Model,
	theme: Model,
	item: string?,
	wallsToo: boolean,
	roofToo: boolean?
)
	local palette = ThemeOutsideRules.palette(item)
	if palette == nil then
		SpaOutside.undress(theme)
		theme:SetAttribute(KEY, nil)
		return
	end
	-- (frontLooks, issue 3033) the awning stripes and pots too, while the switch is on
	local stripe = if LiveFlags.isOn(ThemeOutsideRules.FRONT_FLAG)
		then ThemeOutsideRules.stripe(item)
		else nil
	local key = `{item}|{wallsToo}|{roofToo == true}|{stripe ~= nil}|{#partsOf(plot, "_Trim")}`
	for _, tail in ThemeOutsideRules.PAINTED do
		key ..= `|{#partsOf(plot, tail)}`
	end
	-- (hotelLooks) the hotel annex: a hotel drawn anew (a build, a bigger hotel) is a new model, dressed again
	local annex = annexIn(plot)
	key ..= `|{annex ~= nil}`
	if theme:GetAttribute(KEY) == key and recoloured[theme] ~= nil and annexOf[theme] == annex then
		return -- the same pieces are already dressed
	end
	SpaOutside.undress(theme)
	local old = theme:FindFirstChild(ThemeOutsideRules.SKINS)
	if old then
		old:Destroy()
	end
	theme:SetAttribute(KEY, key)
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
			-- (issue 2824) every wall the look's colour: the soft side tint read as walls left white
			skinPart(pivot, skin, palette.front, part.Transparency).Parent = skins
		end
	end
	skins.Parent = theme
	local list: { Recolour } = {}
	-- (issue 2824) the shell walls themselves too, under their skins: a door or window opening shows a wall's edge,
	-- which kept the old colour (the front's pink beside the door). Only with the inside skinned as well, or the room
	-- would take the outside colour.
	for index, part in walls do
		if
			wallsToo
			and part.Transparency < 1
			and ThemeOutsideRules.skin(boxes[index], shell) ~= nil
		then
			table.insert(list, { part = part, color = part.Color })
			part.Color = palette.front
		end
	end
	for _, part in partsOf(plot, "_Trim") do
		if
			part.Transparency < 1
			and ThemeOutsideRules.outside(pivot:PointToObjectSpace(part.Position), shell)
		then
			table.insert(list, { part = part, color = part.Color })
			part.Color = palette.accent
		end
	end
	-- (issue 2824) the bands, corner posts and parapet: panels the wall's colour, strips the accent; hidden ones too,
	-- so a piece that shows later (a tier's) is already painted
	for _, tail in ThemeOutsideRules.PAINTED do
		for _, part in partsOf(plot, tail) do
			local colour = ThemeOutsideRules.paint(boxOf(pivot, part), shell, palette)
			if colour then
				table.insert(list, { part = part, color = part.Color })
				part.Color = colour
			end
		end
	end
	if roofToo then
		local roof = ThemeOutsideRules.roof(palette)
		for _, part in partsOf(plot, "_Roof") do
			table.insert(list, { part = part, color = part.Color })
			part.Color = if part:IsA("WedgePart") then palette.front else roof
		end
	end
	if stripe then
		for _, child in plot:GetChildren() do
			if child:IsA("Model") then
				for _, part in child:GetDescendants() do
					if
						part:IsA("BasePart")
						and ThemeOutsideRules.isFrontPiece(child.Name, (part :: BasePart).Color)
					then
						local base = part :: BasePart
						table.insert(list, { part = base, color = base.Color })
						base.Color = stripe
					end
				end
			end
		end
	end
	if annex then
		dressAnnex(annex, palette, skins, list, roofToo)
	end
	recoloured[theme] = list
	annexOf[theme] = annex
end

return SpaOutside
