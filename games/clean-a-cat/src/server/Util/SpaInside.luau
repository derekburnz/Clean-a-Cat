--!strict
-- SpaInside (switch insideLooks, issue 2816): makes the worn spa look read inside the room (ThemeInsideRules).
-- PassWearService calls `dress` right after it stands a theme in a plot (and again when the plot is drawn again, so
-- a new build or shelf is stepped round). Everything goes in one model inside the theme model
-- (ThemeInsideRules.MODEL), so it leaves with the theme; nothing in the plot is changed. Reads the plot's models by
-- name ending (`_Wall` is the shell), so a rebuilt plot model needs no change here.
-- Server only: what the plot shows is the server's, and the pick it shows came through RequestPassWear.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local ThemeInsideRules = require(Shared:WaitForChild("ThemeInsideRules"))
local ThemeOutsideRules = require(Shared:WaitForChild("ThemeOutsideRules"))
local WallPatternRules = require(Shared:WaitForChild("WallPatternRules"))

local SpaFill = require(script.Parent.SpaFill)

local SpaInside = {}

local KEY = "PassThemeInsideKey" -- on the theme model: what the pieces were built for

type Recolour = { part: BasePart, color: Color3 }
local painted: { [Model]: { Recolour } } = {} -- per theme model: the plot parts it painted, with their colours
-- (issue 2833) per theme model: its own parts hidden under the papered walls (the Bubble wallpaper build's own paper
-- and bubbles), with their transparency
local hidden: { [Model]: { [BasePart]: number } } = {}
-- (wallFill, issue 3665) per theme model: the room its pieces were built for, to paint a fill drawn anew
local rooms: { [Model]: ThemeInsideRules.Box } = {}

-- Plot models that are the room itself, not things on its walls: never in the way of a piece.
local ROOM_PARTS =
	table.freeze({ "_Wall", "_Roof", "_Ceiling_Decor", "_Glass", "_Tiles", "_Barrier" })

local function endsWith(name: string, tail: string): boolean
	return string.sub(name, -#tail) == tail
end

local function isRoom(name: string): boolean
	for _, tail in ROOM_PARTS do
		if endsWith(name, tail) then
			return true
		end
	end
	return false
end

-- `part`'s box in the frame `pivot`, as the axis-aligned box round it.
local function boxOf(pivot: CFrame, part: BasePart): ThemeInsideRules.Box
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

local function addParts(into: { BasePart }, root: Instance, visibleOnly: boolean)
	for _, part in root:GetDescendants() do
		if part:IsA("BasePart") and (not visibleOnly or (part :: BasePart).Transparency < 1) then
			table.insert(into, part :: BasePart)
		end
	end
end

-- What stands on or near the walls: the plot model's own decor (shown or waiting for its tier), the player's
-- builds and stations. Not the room's shell, figures, workers or the theme itself.
local function blockersOf(plot: Model, pivot: CFrame, fill: SpaFill.Fill?): { ThemeInsideRules.Box }
	-- (wallFill, issue 3665) the old VIP doorway's wall piece is wall, not in the way; its picture still is
	local wall: { [BasePart]: boolean } = {}
	if fill then
		wall[fill.body] = true
		for _, part in fill.faces do
			wall[part] = true
		end
	end
	local parts: { BasePart } = {}
	for _, child in plot:GetChildren() do
		if child:IsA("Model") and child.Name ~= "PassTheme" and not isRoom(child.Name) then
			addParts(parts, child, false)
		elseif
			child:IsA("Folder")
			and (child.Name == CatalogueRules.FOLDER or child.Name == SpaLayout.STATIONS_FOLDER)
		then
			addParts(parts, child, true)
		end
	end
	local boxes: { ThemeInsideRules.Box } = {}
	for _, part in parts do
		if not wall[part] then
			table.insert(boxes, boxOf(pivot, part))
		end
	end
	return boxes
end

local function newPart(name: string, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Color = color
	return part
end

-- Copies the theme's own wreath parts (`source`, read before anything was added) to each spot, scaled up, facing
-- into the room. The wreath model faces the street (-Z of the plot), so -Z is turned onto the spot's normal.
local function hangWreaths(
	into: Model,
	pivot: CFrame,
	source: { BasePart },
	spots: { ThemeInsideRules.Spot }
)
	if #source == 0 then
		return
	end
	local boxes: { ThemeInsideRules.Box } = {}
	for _, part in source do
		table.insert(boxes, boxOf(pivot, part))
	end
	local whole = ThemeOutsideRules.shell(boxes) :: ThemeInsideRules.Box
	local scale = ThemeInsideRules.WREATH_SCALE
	local middle = (whole.min + whole.max) / 2
	-- the wreath's back (its hanger) in the middle across and up, at its +Z face
	local back = Vector3.new(middle.X, middle.Y, whole.max.Z)
	for _, spot in spots do
		local n = spot.normal
		local turn = CFrame.fromMatrix(Vector3.zero, Vector3.new(-n.Z, 0, n.X), Vector3.yAxis) -- -Z onto n
		local frame = pivot * CFrame.new(spot.at) * turn
		for _, part in source do
			local at = pivot:ToObjectSpace(part.CFrame)
			local copy = part:Clone() :: BasePart
			for _, child in copy:GetChildren() do
				if not child:IsA("DataModelMesh") then
					child:Destroy()
				end
			end
			copy.Size = part.Size * scale
			copy.CFrame = frame * CFrame.new((at.Position - back) * scale) * at.Rotation
			copy.Anchored = true
			copy.CanCollide = false
			copy.CanTouch = false
			copy.CanQuery = false
			copy.Parent = into
		end
	end
end

-- The theme's own parts, as it came from Assets: not the outside skins or the inside pieces added to it.
local function sourceOf(theme: Model): { BasePart }
	local parts: { BasePart } = {}
	for _, child in theme:GetChildren() do
		if child.Name ~= ThemeInsideRules.MODEL and child.Name ~= ThemeOutsideRules.SKINS then
			if child:IsA("BasePart") then
				table.insert(parts, child :: BasePart)
			end
			addParts(parts, child, false)
		end
	end
	return parts
end

-- (issue 2824) The plot's parts that ThemeInsideRules.PAINTED names, hidden ones too (a tier's pieces).
local function paintedOf(plot: Model): { BasePart }
	local parts: { BasePart } = {}
	for _, child in plot:GetChildren() do
		if child:IsA("Model") then
			for _, tail in ThemeInsideRules.PAINTED do
				if endsWith(child.Name, tail) then
					addParts(parts, child, false)
					break
				end
			end
		end
	end
	return parts
end

-- (ceilingLooks, issue 3032) The ceiling slab's parts and the beams and brackets under it, in `room`.
local function ceilingOf(
	plot: Model,
	pivot: CFrame,
	room: ThemeInsideRules.Box
): ({ BasePart }, { BasePart })
	local slabs: { BasePart } = {}
	local beams: { BasePart } = {}
	for _, child in plot:GetChildren() do
		if child:IsA("Model") then
			if endsWith(child.Name, ThemeInsideRules.CEILING_SLAB) then
				addParts(slabs, child, false)
			elseif endsWith(child.Name, ThemeInsideRules.CEILING_PARTS) then
				local parts: { BasePart } = {}
				addParts(parts, child, false)
				for _, part in parts do
					if ThemeInsideRules.isBeam(boxOf(pivot, part), room) then
						table.insert(beams, part)
					end
				end
			end
		end
	end
	return slabs, beams
end

-- (overheadLooks, issue 3073) A copy of the Assets model `name` (built in the walk-in plot's frame, its pivot the
-- plot's) at the plot's pivot `pivot`, in `into`. Nothing collides, is touched or is hit by a camera or tap ray.
local function hangOverhead(into: Model, pivot: CFrame, name: string)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(name) else nil
	if asset == nil or not asset:IsA("Model") then
		return
	end
	local copy = (asset :: Model):Clone()
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") then
			local base = part :: BasePart
			base.Anchored = true
			base.CanCollide = false
			base.CanTouch = false
			base.CanQuery = false
		end
	end
	copy:PivotTo(pivot)
	copy.Parent = into
end

-- (wallFill, issue 3665) Paints the old VIP doorway fill's wainscot, rail and grooves as the plot's own (the look's
-- wall and trim colours), once per part. The fill is drawn anew with the plot's Stations folder while the look's
-- pieces stay, so this runs on every dress, not only when the pieces are built.
local function paintFill(theme: Model, pivot: CFrame, item: string?, fill: SpaFill.Fill?)
	local room = rooms[theme]
	local list = painted[theme]
	if fill == nil or room == nil or list == nil then
		return
	end
	-- an old copy's entries stay until the look comes off (undress skips parts that are gone): a few parts a draw
	local seen: { [BasePart]: boolean } = {}
	for _, entry in list do
		seen[entry.part] = true
	end
	for _, part in fill.faces do
		if not seen[part] then
			local paint = ThemeInsideRules.paint(boxOf(pivot, part), room, item)
			if paint then
				table.insert(list, { part = part, color = part.Color })
				part.Color = paint
			end
		end
	end
end

-- Takes the inside pieces out of `theme` and gives the plot's painted parts their own colours back. Safe to call
-- for a theme that has none.
function SpaInside.undress(theme: Model)
	local old = theme:FindFirstChild(ThemeInsideRules.MODEL)
	if old then
		old:Destroy()
	end
	theme:SetAttribute(KEY, nil)
	rooms[theme] = nil
	local gone = hidden[theme]
	hidden[theme] = nil
	if gone then
		for part, transparency in gone do
			part.Transparency = transparency
		end
	end
	local list = painted[theme]
	painted[theme] = nil
	if list then
		for _, entry in list do
			if entry.part.Parent ~= nil then
				entry.part.Color = entry.color
			end
		end
	end
end

-- Dresses `plot`'s inside for the worn look `item`, in a model inside `theme` (already standing in the plot).
-- Nothing for a look that adds nothing inside. Called again when the plot is drawn again: the pieces are built anew
-- only when what stands near the walls changed, so an outfit pick or a switch flip costs nothing here.
-- `split` is the switch roofSplit (issue 3924): only a roof look hangs an overhead model.
function SpaInside.dress(plot: Model, theme: Model, item: string?, split: boolean?)
	local colour = ThemeInsideRules.wallColor(item)
	local decor = ThemeInsideRules.decor(item)
	-- (overheadLooks, issue 3073) the look's own overhead model, while the switch is on; built for the walk-in
	-- room's beams, so on that plot only
	local overhead = if LiveFlags.isOn(ThemeInsideRules.OVERHEAD_FLAG) and SpaLayout.inside()
		then ThemeInsideRules.overhead(item, split)
		else nil
	if colour == nil and decor == nil and overhead == nil then
		SpaInside.undress(theme)
		return
	end
	local pivot = plot:GetPivot()
	local fill = SpaFill.of(plot)
	local blockers: { ThemeInsideRules.Box } = if decor ~= nil
		then blockersOf(plot, pivot, fill)
		else {}
	local sum = 0
	for _, box in blockers do
		sum += box.min.X + 2 * box.min.Y + 3 * box.min.Z + box.max.X + box.max.Y + box.max.Z
	end
	local toPaint: { BasePart } = if colour ~= nil then paintedOf(plot) else {}
	-- (ceilingLooks, issue 3032) the ceiling and its beams too, while the switch is on
	local ceiling = if LiveFlags.isOn(ThemeInsideRules.CEILING_FLAG)
		then ThemeInsideRules.ceiling(item)
		else nil
	-- (paperBehind, issue 3745) a pattern look's pieces pass behind the wall decor
	local behind = decor == "pattern" and LiveFlags.isOn(WallPatternRules.BEHIND_FLAG)
	local key =
		`{item}|{#blockers}|{math.floor(sum * 100 + 0.5)}|{#toPaint}|{ceiling ~= nil}|{overhead ~= nil}|{fill ~= nil}|{behind}`
	if theme:GetAttribute(KEY) == key and theme:FindFirstChild(ThemeInsideRules.MODEL) then
		paintFill(theme, pivot, item, fill) -- (wallFill) a fill drawn anew since
		return -- nothing near the walls moved, nothing new to paint
	end
	SpaInside.undress(theme)
	local walls: { BasePart } = {}
	for _, child in plot:GetChildren() do
		if child:IsA("Model") and endsWith(child.Name, "_Wall") then
			addParts(walls, child, true)
		end
	end
	if fill then
		-- (wallFill, issue 3665) the old VIP doorway's wall piece is back wall: a look's skin covers its face too
		table.insert(walls, fill.body)
	end
	local boxes: { ThemeInsideRules.Box } = {}
	for _, part in walls do
		table.insert(boxes, boxOf(pivot, part))
	end
	local shell = ThemeOutsideRules.shell(boxes)
	if shell == nil then
		return
	end
	local inners: { ThemeInsideRules.Inner } = {}
	for _, box in boxes do
		local inner = ThemeInsideRules.inner(box, shell)
		if inner then
			table.insert(inners, inner)
		end
	end
	local room = ThemeInsideRules.room(inners)
	if room == nil then
		return
	end
	local model = Instance.new("Model")
	model.Name = ThemeInsideRules.MODEL
	if colour then
		-- (issue 2824) the wainscot, pilasters and corner posts take the colour too, the rails and crown the trim
		local list: { Recolour } = {}
		for _, part in toPaint do
			local paint =
				ThemeInsideRules.paint(boxOf(pivot, part), room :: ThemeInsideRules.Box, item)
			if paint then
				table.insert(list, { part = part, color = part.Color })
				part.Color = paint
			end
		end
		if ceiling then
			local slabs, beams = ceilingOf(plot, pivot, room :: ThemeInsideRules.Box)
			for _, part in slabs do
				table.insert(list, { part = part, color = part.Color })
				part.Color = ceiling.ceiling
			end
			for _, part in beams do
				table.insert(list, { part = part, color = part.Color })
				part.Color = ceiling.beam
			end
		end
		painted[theme] = list
		rooms[theme] = room :: ThemeInsideRules.Box
		paintFill(theme, pivot, item, fill)
		for _, skin in ThemeInsideRules.skins(inners, room :: ThemeInsideRules.Box) do
			local piece = newPart("CleanACat_Theme_Inside_Wall", colour)
			piece.Size = skin.max - skin.min
			piece.CFrame = pivot * CFrame.new((skin.min + skin.max) / 2)
			piece.Parent = model
		end
	end
	if decor ~= nil then
		if decor == "wreath" then
			hangWreaths(
				model,
				pivot,
				sourceOf(theme),
				ThemeInsideRules.wreathSpots(inners, room :: ThemeInsideRules.Box, blockers)
			)
		else
			local pieces: { ThemeInsideRules.Piece }
			if decor == "lights" then
				pieces = ThemeInsideRules.lights(room :: ThemeInsideRules.Box, blockers)
			elseif decor == "bubbles" then
				pieces = ThemeInsideRules.bubbles(inners, room :: ThemeInsideRules.Box, blockers)
			elseif decor == "pattern" then
				-- (patternLooks, issue 2997) the pattern looks' stripes, plaid, diamonds or paws
				pieces = WallPatternRules.pieces(
					item,
					inners,
					room :: ThemeInsideRules.Box,
					blockers,
					behind
				)
			else
				pieces = ThemeInsideRules.icicles(room :: ThemeInsideRules.Box, blockers)
			end
			if decor == "bubbles" then
				-- (issue 2833) the build's own paper covered part of three walls; the paper skins and these bubbles
				-- cover all four evenly, so its own parts hide while they show
				local gone: { [BasePart]: number } = {}
				for _, part in sourceOf(theme) do
					gone[part] = part.Transparency
					part.Transparency = 1
				end
				hidden[theme] = gone
			end
			if decor == "snow" then
				for _, flake in ThemeInsideRules.snowflakes(room :: ThemeInsideRules.Box, blockers) do
					table.insert(pieces, flake)
				end
			end
			for _, p in pieces do
				local part = newPart(p.name, p.color)
				if p.neon then
					part.Material = Enum.Material.Neon
				end
				if p.round then
					part.Shape = Enum.PartType.Cylinder
				end
				part.Size = p.size
				part.CFrame = pivot * CFrame.fromMatrix(p.at, p.right, p.up)
				part.Parent = model
			end
		end
	end
	if overhead then
		hangOverhead(model, pivot, overhead)
	end
	model.Parent = theme
	theme:SetAttribute(KEY, key)
end

return SpaInside
