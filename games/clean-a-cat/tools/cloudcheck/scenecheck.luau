--!nocheck
--[[
	scenecheck.luau (issue 3944), run by scenecheck.mjs after the UI gate's setup with dev's switches.
	Derek, 2026-12-22: "finishing builds still puts your camera in walls do a qa check for every build and level and
	make sure this is perfect this is supposed to be the satisfying payoff after a long wait".

	The street and the player's plot are placed by the server's own PlotService and StationService, and the catalogue
	builds stand where CatalogueService stands them (the same CatalogueRules.placements call). Then, for every build
	the game offers, in two spas (only what the build needs is built; everything else is built too), from DIRECTIONS
	camera sides and on SCREENS screens, the game's own camera code picks its shot:
	  - a build with a ghost: BuildScene.shotOf, the function BuildScene.playBuild frames its scene with
	  - a build with no ghost but a model of its own (a room): BuildMoment.shotOf, what BuildMoment.play uses
	  - a Spa Level up: BuildScene.levelShot, what BuildScene.playLevel uses
	  - the Main Quest's final scene (QuestFinale, issue 4761): QuestFinale.shots, what QuestFinale.play uses
	and the check judges it with its own eyes (its own ray and box maths over every part a player sees, also the
	scenery the game's rays skip):
	  buried   the camera is inside something
	  wall     something near fills more than NEAR_COVER of the screen (the camera is pressed against it)
	  hidden   less than SEEN_MIN of the build's box can be seen, or its middle cannot
	  builder  the builder's first work spot cannot be seen (build scenes only)
	  cut      the place the camera eases in from is buried
	Prints "CHECK <key>" for every shot judged and "FAIL <key> <what>", key = <build>:<spa>:<screen>:<side>.
]]
local h, UIShim, opts = ...
opts = opts or {}
opts.log = opts.log or function() end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local need = function(path: string): any
	return UIShim.require(path)
end
local SpaLayout = need("ReplicatedStorage.Shared.SpaLayout")
local LiveFlags = need("ReplicatedStorage.Shared.LiveFlags")
local BuildRules = need("ReplicatedStorage.Shared.BuildRules")
local BuildLineRules = need("ReplicatedStorage.Shared.BuildLineRules")
local CatalogueRules = need("ReplicatedStorage.Shared.CatalogueRules")
local SpaTierRules = need("ReplicatedStorage.Shared.SpaTierRules")
local VipRules = need("ReplicatedStorage.Shared.VipRules")
local GardenRules = need("ReplicatedStorage.Shared.GardenRules")
local EFFECTS = "StarterPlayer.StarterPlayerScripts.Client.Effects."
local BuildScene = need(EFFECTS .. "BuildScene")
local BuildMoment = need(EFFECTS .. "BuildMoment")

local DIRECTIONS = tonumber(opts.sides) or 12 -- camera sides tried round each build, evenly
local SCREENS = {
	{ name = "phone", size = Vector2.new(844, 390) },
	{ name = "desktop", size = Vector2.new(1920, 1080) },
	{ name = "tablet", size = Vector2.new(1024, 768) },
}
local FOV = 70
local SEE = 0.5 -- a part this see-through or more does not hide what is behind it (glass)
local GONE = 0.98 -- a part this see-through or more is not there at all
local NEAR_SHARE = 0.4 -- "near" is this share of the way from the camera to what it looks at
local NEAR_COVER = 0.2 -- at most this share of the screen may be filled by something near
local SEEN_MIN = 0.6 -- at least this share of the build's box points must be in plain sight
local PLAIN_MIN = 0.25 -- of a build something stands on (the tub's mat): this share with nothing at all in front
local REACH = 100 -- studs round the plot's middle that are kept and judged
local CAMERA_REACH = 70 -- no camera may stand further from the plot's middle than this (so REACH holds all it can meet)

local lines: { string } = {}
local function out(s: string)
	table.insert(lines, s)
	OUT = table.concat(lines, "\n") -- so a run that stops part way still shows how far it got
end

local isOn = function(key: string): boolean
	return LiveFlags.isOn(key)
end

-- the street and the plots, placed by the server's own code
ReplicatedStorage:SetAttribute(LiveFlags.READ_ATTRIBUTE, true)
local SERVICES = "ServerScriptService.Server.Services."
local services: { [string]: any } = {}
for _, name in { "PlotService", "AssetStashService", "StationService" } do
	services[name] = need(SERVICES .. name)
end
for _, name in { "PlotService", "AssetStashService", "StationService" } do
	local service = services[name]
	if service.Init then
		service.Init(services)
	end
end
for _, name in { "PlotService", "AssetStashService", "StationService" } do
	local service = services[name]
	if service.Start then
		task.spawn(function()
			local ok, why = pcall(service.Start)
			if not ok then
				out(`NOTE {name}.Start: {why}`)
			end
		end)
	end
end
UIShim.advance(2)
assert(
	ReplicatedStorage:GetAttribute(SpaLayout.PLACED_ATTRIBUTE) == true,
	"PlotService placed no street"
)
local slot = SpaLayout.slotOf(player)
assert(slot, "the player has no plot slot")
local plot = SpaLayout.plotModel(slot)
assert(plot, "the player's plot is not in Workspace")
player:SetAttribute(BuildMoment.TUTORIAL_DONE, true)
-- only what a camera near this plot can meet is kept: the other plots and the far side of the town are out of every
-- shot's reach, and every ray of the fake Roblox walks the whole Workspace
do
	local middle = plot:GetPivot().Position
	local folder = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local dropped = 0
	for _, child in folder:GetChildren() do
		if child ~= plot and child:IsA("Model") and string.match(child.Name, "^Plot%d+$") then
			child:Destroy()
			dropped += 1
		end
	end
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") and not d:IsDescendantOf(plot) then
			if (d.Position - middle).Magnitude - d.Size.Magnitude / 2 > REACH then
				d:Destroy()
				dropped += 1
			end
		end
	end
	local left = 0
	for _, d in Workspace:GetDescendants() do
		if d:IsA("BasePart") then
			left += 1
		end
	end
	out(`NOTE kept {left} parts within {REACH} studs of the plot`)
end
out(
	`NOTE plot {plot.Name} inside={SpaLayout.inside()} big={SpaLayout.big()} ring={SpaLayout.ring()} wallCounter={SpaLayout.counterWall()}`
)

local ownTub: Model
-- The player's own wash tub. The game builds it on the device (ScrubController.buildTub), so no server service
-- draws it here: without it every shot near the tub was judged in a room emptier than the real one, and the scenes
-- that play on the tub itself (sceneReal, issue 3979) had nothing to look at.
do
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = assets and assets:FindFirstChild(BuildScene.TUB_NAME)
	if asset == nil then
		asset = services.AssetStashService.find(BuildScene.TUB_NAME)
	end
	assert(asset and asset:IsA("Model"), "the wash tub's model is not in the assets")
	local visit = Instance.new("Folder")
	visit.Name = BuildScene.VISIT_FOLDER
	local tub = asset:Clone()
	tub.Name = BuildScene.TUB_NAME
	tub:PivotTo(SpaLayout.slotTubSpot(slot))
	for _, d in tub:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		elseif
			d:IsA("Model") and (string.match(d.Name, "_Water$") or string.match(d.Name, "_Foam$"))
		then
			-- as ScrubController.buildTub: water and foam never catch a ray
			for _, part in d:GetDescendants() do
				if part:IsA("BasePart") then
					part.CanQuery = false
				end
			end
		end
	end
	tub.Parent = visit
	visit.Parent = Workspace
	ownTub = tub
	local _, size = tub:GetBoundingBox()
	out(
		`NOTE the player's own tub stands: {math.floor(size.X + 0.5)}x{math.floor(size.Y + 0.5)}x{math.floor(
			size.Z + 0.5
		)}`
	)
end

------------------------------------------------------------------------------------------------------------------
-- the spa at a point of the game: stations by the server's StationService, catalogue pieces as CatalogueService

local AssetStashService = services.AssetStashService
local StationService = services.StationService
local WaitWindowRules = need("ReplicatedStorage.Shared.WaitWindowRules")

local function drawSpa(stations: { [string]: boolean })
	StationService.drawSlot(slot, stations, {})
	local old = plot:FindFirstChild(CatalogueRules.FOLDER)
	if old then
		old:Destroy()
	end
	if not isOn(CatalogueRules.FLAG) then
		return
	end
	local tidy = isOn(SpaLayout.TIDY_FLAG)
	local park = isOn(BuildLineRules.PARK_FLAG)
	local plain = isOn(CatalogueRules.PLAIN_FLAG) or isOn(CatalogueRules.LOOKS_FLAG)
	local want = CatalogueRules.placements(stations, function(id: string): boolean
		return BuildRules.shown(id, isOn)
	end, function(station: string): boolean
		return not SpaLayout.tidyHides(station, tidy)
	end, function(id: string): boolean
		return BuildLineRules.hidden(id, park) or CatalogueRules.plainHides(id, plain)
	end, SpaLayout.counterWall())
	if
		WaitWindowRules.on(SpaLayout.inside(), isOn)
		and isOn(WaitWindowRules.SEATS_FLAG)
		and BuildRules.shown(`{WaitWindowRules.SEATS_PREFIX}1`, isOn)
	then
		want = WaitWindowRules.withSeats(want, 0)
	end
	local folder = Instance.new("Folder")
	folder.Name = CatalogueRules.FOLDER
	for _, entry in want do
		local spot = plot:FindFirstChild(entry.spot, true)
		local at: CFrame? = nil
		if spot ~= nil and spot:IsA("Attachment") then
			at = if not entry.tub
				then spot.WorldCFrame
				elseif entry.spot == "SpotTub" then SpaLayout.slotTubSpot(slot)
				else SpaLayout.slotSpot(entry.spot, slot)
		elseif SpaLayout.plotSpot(entry.spot) ~= nil then
			at = SpaLayout.slotSpot(entry.spot, slot)
		end
		local asset =
			AssetStashService.find(CatalogueRules.modelFor(entry.model, SpaLayout.inside()))
		if at and asset and asset:IsA("Model") then
			local model = asset:Clone()
			model.Name = entry.key
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored = true
					part.CanCollide = false
					part.CanTouch = false
					part.CanQuery = false
				end
			end
			model:PivotTo(at)
			model.Parent = folder
		end
	end
	folder.Parent = plot
end

-- (wallpaperOn, issue 3994) A built wall look on the walls, as PassWearService.drawTheme stands it when the build
-- finishes on plain walls: the build's own model at the theme spot, dressed by the server's own Util modules.
local PassWearRules = need("ReplicatedStorage.Shared.PassWearRules")
local ThemeInsideRules = need("ReplicatedStorage.Shared.ThemeInsideRules")
local ThemeOutsideRules = need("ReplicatedStorage.Shared.ThemeOutsideRules")
local RoofLookRules = need("ReplicatedStorage.Shared.RoofLookRules")
local SpaInside = need("ServerScriptService.Server.Util.SpaInside")
local SpaOutside = need("ServerScriptService.Server.Util.SpaOutside")
local wornLook: Model? = nil
local function clearLook()
	if wornLook then
		pcall(SpaInside.undress, wornLook)
		wornLook:Destroy()
		wornLook = nil
	end
end
local function wearLook(id: string)
	clearLook()
	local name = PassWearRules.asset(PassWearRules.THEME, id)
	local asset = if name
		then AssetStashService.find(CatalogueRules.modelFor(name, SpaLayout.inside()))
		else nil
	local spot = plot:FindFirstChild(PassWearRules.THEME_SPOT, true)
	local at: CFrame? = if spot and spot:IsA("Attachment")
		then spot.WorldCFrame
		elseif SpaLayout.plotSpot(PassWearRules.THEME_SPOT) ~= nil then SpaLayout.slotSpot(
			PassWearRules.THEME_SPOT,
			slot
		)
		else nil
	if asset == nil or not asset:IsA("Model") or at == nil then
		out(`NOTE wall look {id}: its model or the theme spot is missing`)
		return
	end
	local clone = asset:Clone()
	clone.Name = PassWearRules.THEME_MODEL
	clone:SetAttribute("PassThemeId", id)
	for _, part in clone:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
		end
	end
	clone:PivotTo(at)
	clone.Parent = plot
	wornLook = clone
	local inside = isOn(ThemeInsideRules.FLAG)
	local split = isOn(PassWearRules.SLOT_FLAG) and isOn(RoofLookRules.FLAG)
	if isOn(ThemeOutsideRules.FLAG) then
		SpaOutside.dress(plot, clone, id, inside, isOn(ThemeOutsideRules.ROOF_FLAG))
	end
	if inside then
		SpaInside.dress(plot, clone, id, split)
	end
end

-- The models of build `id` standing in the plot now: the station, the room, or its catalogue pieces.
local function modelsOf(id: string): { Model }
	local found: { Model } = {}
	local folder = plot:FindFirstChild(SpaLayout.STATIONS_FOLDER)
	local name = if id == SpaLayout.VIP_ID
		then VipRules.AREA_NAME
		elseif id == GardenRules.ID then GardenRules.AREA_NAME
		else id
	local station = if folder then folder:FindFirstChild(name) else nil
	if station and station:IsA("Model") and station:GetAttribute("Built") ~= false then
		table.insert(found, station)
		return found
	end
	local pieces = plot:FindFirstChild(CatalogueRules.FOLDER)
	local prefix = `{id}_`
	if pieces then
		for _, child in pieces:GetChildren() do
			if child:IsA("Model") and string.sub(child.Name, 1, #prefix) == prefix then
				table.insert(found, child)
			end
		end
	end
	return found
end

------------------------------------------------------------------------------------------------------------------
-- the judge: its own ray and box maths over every part a player sees near the plot

-- Plain numbers only below: the fake Roblox's Vector3 and CFrame are tables, and a shot is judged with some sixty
-- rays over every part near the plot.
type Seen = {
	part: BasePart,
	see: number,
	cx: number, -- the part's middle
	cy: number,
	cz: number,
	r2: number, -- the square of the ball round it
	hx: number, -- half its size
	hy: number,
	hz: number,
	m: { number }, -- its turn, row by row (world to its own frame is the transpose)
}

local function seenParts(skip: { [Instance]: boolean }): { Seen }
	local list: { Seen } = {}
	local middle = plot:GetPivot().Position
	for _, d in Workspace:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < GONE and not skip[d] then
			local hidden = false
			local node = d.Parent
			while node and node ~= Workspace do
				if skip[node] then
					hidden = true
					break
				end
				node = node.Parent
			end
			local size = d.Size
			local radius = size.Magnitude / 2
			if not hidden and (d.Position - middle).Magnitude - radius < REACH then
				local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 =
					d.CFrame:GetComponents()
				table.insert(list, {
					part = d,
					see = d.Transparency,
					cx = x,
					cy = y,
					cz = z,
					r2 = radius * radius,
					hx = size.X / 2,
					hy = size.Y / 2,
					hz = size.Z / 2,
					m = { r00, r01, r02, r10, r11, r12, r20, r21, r22 },
				})
			end
		end
	end
	return list
end

-- One axis of a ray against a slab: the new (tmin, tmax), or nil when the ray misses.
local function slab(o: number, d: number, h: number, tmin: number, tmax: number): (number?, number?)
	if math.abs(d) < 1e-9 then
		if o < -h or o > h then
			return nil, nil
		end
		return tmin, tmax
	end
	local t1, t2 = (-h - o) / d, (h - o) / d
	if t1 > t2 then
		t1, t2 = t2, t1
	end
	if t1 > tmin then
		tmin = t1
	end
	if t2 < tmax then
		tmax = t2
	end
	if tmin > tmax then
		return nil, nil
	end
	return tmin, tmax
end

-- How far along from `from` by `way` (0 to 1) the first part of `list` less than `maxSee` see-through is met, and it.
local function firstHit(
	list: { Seen },
	from: Vector3,
	way: Vector3,
	maxSee: number
): (number, BasePart?)
	local best, bestPart = 1, nil
	local fx, fy, fz = from.X, from.Y, from.Z
	local wx, wy, wz = way.X, way.Y, way.Z
	local length2 = wx * wx + wy * wy + wz * wz
	if length2 < 1e-12 then
		return 1, nil
	end
	for _, seen in list do
		if seen.see < maxSee then
			local px, py, pz = seen.cx - fx, seen.cy - fy, seen.cz - fz
			local along = math.clamp((px * wx + py * wy + pz * wz) / length2, 0, best)
			local ex, ey, ez = px - wx * along, py - wy * along, pz - wz * along
			if ex * ex + ey * ey + ez * ez <= seen.r2 then
				-- into the part's own frame: its turn's transpose
				local m = seen.m
				local ox = -(m[1] * px + m[4] * py + m[7] * pz)
				local oy = -(m[2] * px + m[5] * py + m[8] * pz)
				local oz = -(m[3] * px + m[6] * py + m[9] * pz)
				local dx = m[1] * wx + m[4] * wy + m[7] * wz
				local dy = m[2] * wx + m[5] * wy + m[8] * wz
				local dz = m[3] * wx + m[6] * wy + m[9] * wz
				local tmin: number?, tmax: number? = 0, best
				tmin, tmax = slab(ox, dx, seen.hx, tmin :: number, tmax :: number)
				if tmin then
					tmin, tmax = slab(oy, dy, seen.hy, tmin, tmax :: number)
				end
				if tmin then
					tmin, tmax = slab(oz, dz, seen.hz, tmin, tmax :: number)
				end
				if tmin and tmin < best then
					best, bestPart = tmin, seen.part
				end
			end
		end
	end
	return best, bestPart
end

-- Where along from `from` by `way` (0 to 1) the ray enters the box `box` of `size`: 0 when it starts inside, 1 when
-- it never gets there.
local function boxEnter(box: CFrame, size: Vector3, from: Vector3, way: Vector3): number
	local o = box:PointToObjectSpace(from)
	local d = box:VectorToObjectSpace(way)
	local tmin: number?, tmax: number? = 0, 1
	tmin, tmax = slab(o.X, d.X, size.X / 2, tmin :: number, tmax :: number)
	if tmin then
		tmin, tmax = slab(o.Y, d.Y, size.Y / 2, tmin, tmax :: number)
	end
	if tmin then
		tmin, tmax = slab(o.Z, d.Z, size.Z / 2, tmin, tmax :: number)
	end
	return tmin or 1
end

-- The part of `list` (less than SEE see-through) that `point` is inside, if any.
local function insideOf(list: { Seen }, point: Vector3): BasePart?
	for _, seen in list do
		if seen.see < SEE then
			local px, py, pz = point.X - seen.cx, point.Y - seen.cy, point.Z - seen.cz
			if px * px + py * py + pz * pz < seen.r2 then
				local m = seen.m
				if
					math.abs(m[1] * px + m[4] * py + m[7] * pz) < seen.hx
					and math.abs(m[2] * px + m[5] * py + m[8] * pz) < seen.hy
					and math.abs(m[3] * px + m[6] * py + m[9] * pz) < seen.hz
				then
					return seen.part
				end
			end
		end
	end
	return nil
end

local function nameOf(part: BasePart?): string
	if part == nil then
		return "?"
	end
	local names = { part.Name }
	local node = part.Parent
	while node and node ~= plot and node ~= Workspace and #names < 3 do
		table.insert(names, 1, node.Name)
		node = node.Parent
	end
	return table.concat(names, "/")
end

-- The points of a box judged for sight: its middle, its face middles and its corners, pulled in a little.
local function boxPoints(box: CFrame, size: Vector3): { Vector3 }
	local points: { Vector3 } = { box.Position }
	local half = size / 2 * 0.8
	for _, x in { -1, 0, 1 } do
		for _, y in { -1, 0, 1 } do
			for _, z in { -1, 0, 1 } do
				local zeros = (if x == 0 then 1 else 0)
					+ (if y == 0 then 1 else 0)
					+ (if z == 0 then 1 else 0)
				if zeros == 0 or zeros == 2 then
					table.insert(points, box * Vector3.new(half.X * x, half.Y * y, half.Z * z))
				end
			end
		end
	end
	return points
end

local checks, fails = 0, 0
local function judge(
	key: string,
	list: { Seen },
	shot: CFrame,
	cutFrom: CFrame?,
	focus: Vector3,
	box: CFrame,
	size: Vector3,
	screen: Vector2,
	builderAt: Vector3?,
	past: { Seen }?
): string?
	checks += 1
	out(`CHECK {key}`)
	local problems: { string } = {}
	local eye = shot.Position
	local away = (eye - plot:GetPivot().Position).Magnitude
	if away > CAMERA_REACH then
		table.insert(
			problems,
			`the camera stands {math.floor(away)} studs from the plot, further than this check judges`
		)
	end
	local buried = insideOf(list, eye)
	if buried then
		table.insert(problems, `buried in {nameOf(buried)}`)
	end
	if cutFrom then
		local cutIn = insideOf(list, cutFrom.Position)
		if cutIn and cutIn ~= buried then
			table.insert(problems, `cut starts inside {nameOf(cutIn)}`)
		end
	end
	-- wall: rays through a grid over the screen, each only NEAR_SHARE of the way to the focus
	local toFocus = (focus - eye).Magnitude
	local tanV = math.tan(math.rad(FOV) / 2)
	local tanH = tanV * screen.X / screen.Y
	local near, total = 0, 0
	local nearest: { [string]: number } = {}
	for gx = -4, 4 do
		for gy = -2, 2 do
			total += 1
			local dir =
				shot:VectorToWorldSpace(Vector3.new(gx / 4 * 0.92 * tanH, gy / 2 * 0.92 * tanV, -1))
			local t, part = firstHit(list, eye, dir * (toFocus * NEAR_SHARE), SEE)
			if t < 1 then
				near += 1
				local n = nameOf(part)
				nearest[n] = (nearest[n] or 0) + 1
			end
		end
	end
	if near / total > NEAR_COVER then
		local worst, most = "?", 0
		for n, count in nearest do
			if count > most then
				worst, most = n, count
			end
		end
		table.insert(
			problems,
			`{math.floor(near / total * 100 + 0.5)}% of the screen is {worst} up close`
		)
	end
	-- hidden: the build's own box points
	local points = boxPoints(box, size)
	local seen = 0
	local middleSeen = false
	local under = 0
	local blockers: { [string]: number } = {}
	for i, point in points do
		-- seen when the ray reaches the build's own box (grown a little) before it meets anything: a cover over a
		-- counter or a sign on a wall has that thing in its box
		local way = point - eye
		local enter = boxEnter(box, size + Vector3.new(0.6, 0.6, 0.6), eye, way)
		local t, part = firstHit(list, eye, way * enter, SEE)
		if t >= 1 - 1e-6 then
			seen += 1
			if i == 1 then
				middleSeen = true
			end
		elseif past and select(1, firstHit(past, eye, way * enter, SEE)) >= 1 - 1e-6 then
			-- `past`: the parts without the thing that stands on this build (the wash tub on its mat). A point only
			-- that thing covers is part of the picture, but some of the build must still be in plain sight
			seen += 1
			under += 1
			if i == 1 then
				middleSeen = true
			end
		else
			local n = nameOf(part)
			blockers[n] = (blockers[n] or 0) + 1
		end
	end
	if under > 0 and (seen - under) / #points < PLAIN_MIN then
		table.insert(
			problems,
			`only {seen - under} of {#points} points of the build in plain sight, the rest under what stands on it`
		)
	end
	if seen / #points < SEEN_MIN or not middleSeen then
		local worst, most = "?", 0
		for n, count in blockers do
			if count > most then
				worst, most = n, count
			end
		end
		table.insert(
			problems,
			`only {seen} of {#points} points of the build in sight, behind {worst}`
		)
	end
	if builderAt then
		local waist = builderAt + Vector3.new(0, 2, 0)
		local t, part = firstHit(list, eye, waist - eye, SEE)
		if t < 1 - 1e-6 then
			table.insert(problems, `builder behind {nameOf(part)}`)
		end
	end
	if #problems > 0 then
		fails += 1
		local why = table.concat(problems, "; ")
		out(`FAIL {key} {why}`)
		return why
	end
	return nil
end

-- A shot the game's code would not play at all: counted and failed (a finish with no scene is no payoff).
local function refuse(key: string, why: string): string
	checks += 1
	fails += 1
	out(`CHECK {key}`)
	out(`FAIL {key} {why}`)
	return why
end

-- where the scene's own copy stands while it is judged (the game keeps it in a folder its rays look past)
local sceneFolder = Instance.new("Folder")
sceneFolder.Name = "SceneCheck_Copy"
sceneFolder.Parent = Workspace

------------------------------------------------------------------------------------------------------------------
-- the builds, in the order a player meets them

local function needsOf(id: string, into: { [string]: boolean })
	local item = BuildRules.item(id, isOn) or BuildRules.ITEMS[id]
	if item == nil then
		return
	end
	local function add(other: string?)
		if other and not into[other] and BuildRules.shown(other, isOn) then
			into[other] = true
			needsOf(other, into)
		end
	end
	add(item.requires)
	for _, other in item.needs or {} do
		add(other)
	end
	if isOn(BuildLineRules.FLAG) then
		for _, line in BuildLineRules.LINES do
			local at = table.find(line.ids, id)
			if at then
				for i = 1, at - 1 do
					add(line.ids[i])
				end
				add(line.opens)
			end
		end
	end
end

local offered = BuildRules.offered(isOn)
local only: { [string]: boolean }? = nil
if opts.only and opts.only ~= "" then
	only = {}
	for id in string.gmatch(opts.only, "[^,]+") do
		only[id] = true
	end
end

if opts.screens and opts.screens ~= "" then
	local kept = {}
	for _, screen in SCREENS do
		if string.find(`,{opts.screens},`, `,{screen.name},`, 1, true) then
			table.insert(kept, screen)
		end
	end
	SCREENS = kept
end

local summary: { string } = {}

-- Why a build with no model plays no finish scene, for the few that need none.
local function noSceneWhy(id: string): string?
	if BuildRules.instant(id, isOn) and not BuildRules.allNow(isOn) then
		return "built at once on purchase, the new tub's own reveal is Effects/LaunchFx"
	end
	if
		CatalogueRules.LOOK_ONLY[id]
		and (isOn(CatalogueRules.LOOKS_FLAG) or isOn(CatalogueRules.PLAIN_FLAG))
		and not BuildScene.arrivesLate(id)
	then
		return "a wall look the player picks in Looks, nothing in the spa changes when it finishes"
	end
	return nil
end
local function sideOf(i: number): Vector3
	local a = (i - 1) / DIRECTIONS * math.pi * 2
	return Vector3.new(math.sin(a), 0, math.cos(a))
end

-- (buildScene) BuildService brings a running or ready catalogue build's pieces out of the stash (needPiece)
local function needPiece(id: string)
	for _, places in { CatalogueRules.PLACES, CatalogueRules.WALL_PLACES } do
		local place = places[id]
		if place then
			AssetStashService.need(place.model)
			AssetStashService.need(CatalogueRules.modelFor(place.model, true))
		end
	end
end

for _, id in offered do
	if only and not only[id] then
		continue
	end
	local tierUp = SpaTierRules.up(id)
	needPiece(id)
	for _, spa in { "start", "full" } do
		-- built before this build finishes: what it needs, and in the full spa everything that does not need it
		local before: { [string]: boolean } = {}
		needsOf(id, before)
		if spa == "full" then
			for _, other in offered do
				local theirs: { [string]: boolean } = {}
				needsOf(other, theirs)
				if other ~= id and not theirs[id] and SpaTierRules.up(other) == nil then
					before[other] = true
				end
			end
		end
		local after = table.clone(before)
		after[id] = true
		local bad, count = 0, 0
		local firstWhy: string? = nil
		local function tally(key: string, why: string?)
			count += 1
			if why then
				bad += 1
				firstWhy = firstWhy or `{key} {why}`
			end
		end
		if tierUp then
			-- the Spa Level scene: the spa as it stands when the level is reached, shot from the street
			if not isOn(BuildScene.LEVEL_FLAG) then
				out(`NOTE {id} {spa}: the Spa Level scene is off (no camera scene)`)
				continue
			end
			drawSpa(after)
			UIShim.advance(0.2)
			local list = seenParts({})
			local middle = plot:GetPivot().Position
			for _, screen in SCREENS do
				-- where the player's camera was only decides the cut back, not the shot: two sides are enough
				for i = 1, DIRECTIONS, math.max(1, DIRECTIONS // 2) do
					local from = CFrame.new(middle + sideOf(i) * 30 + Vector3.new(0, 12, 0))
					local key = `{id}:{spa}:{screen.name}:{i}`
					local view = BuildScene.levelShot(plot, slot, from, screen.size, FOV, {})
					if view == nil then
						tally(
							key,
							refuse(
								key,
								"no camera scene: no spot on the street has a clear view of the front"
							)
						)
						continue
					end
					-- the opening shot, the pushed in end and where the cut starts
					local start = CFrame.lookAt(view.eye, view.look)
					local pulled = start * CFrame.new(0, 0, view.pull)
					local why = judge(
						key,
						list,
						start,
						pulled,
						view.look,
						view.box,
						view.size,
						screen.size,
						nil
					)
					local ended = CFrame.lookAt(
						view.look + (view.eye - view.look) * (1 - view.push),
						view.look
					)
					local endWhy = judge(
						`{key}:end`,
						list,
						ended,
						nil,
						view.look,
						view.box,
						view.size,
						screen.size,
						nil
					)
					tally(key, why)
					tally(`{key}:end`, endWhy)
				end
			end
			opts.log(`{id} {spa}: {bad} of {count} bad`)
			table.insert(
				summary,
				`SUMMARY {id} {spa} level scene ({#list} parts): {bad} of {count} bad{if firstWhy
					then "; first: " .. firstWhy
					else ""}`
			)
			continue
		end
		-- the scene plays on its own copy, made while the build is ready (not built yet)
		drawSpa(before)
		UIShim.advance(0.2)
		local solid = if isOn(BuildScene.FLAG) then BuildScene.solidOf(id, before) else nil
		-- the server's own model stands by the time the older moment plays
		drawSpa(after)
		clearLook()
		if BuildScene.arrivesLate(id) then
			wearLook(id)
		end
		UIShim.advance(0.2)
		local models = modelsOf(id)
		local kind = "scene"
		local box, size
		-- (sceneReal) a build the spa draws nothing for is finished at a real thing: no copy, the thing stays seen
		local subject = if solid == nil and isOn(BuildScene.FLAG)
			then BuildScene.subjectOf(id)
			else nil
		local skip: { [Instance]: boolean } = {}
		local skipList: { Instance } = {}
		for _, model in models do
			skip[model] = true -- the scene hides the real build while it plays; the moment shows it
			table.insert(skipList, model)
		end
		if solid then
			solid.Parent = sceneFolder
			skip[sceneFolder] = true
			table.insert(skipList, sceneFolder)
			box, size = solid:GetBoundingBox()
		elseif subject then
			kind = "scene on the real thing"
			box, size = subject.box, subject.size
			if subject.model == nil and not subject.place then
				tally(
					`{id}:{spa}`,
					refuse(`{id}:{spa}`, "the real thing this build is finished at does not stand")
				)
			end
		elseif #models > 0 and isOn(BuildMoment.FLAG) then
			kind = if isOn(BuildMoment.DROP_FLAG) then "drop moment" else "moment"
			box, size = models[1]:GetBoundingBox() -- CelebrateController fires the moment on one model
		else
			-- a build left with no scene is no payoff (sceneEach, issue 3980): it fails, unless it is one that needs
			-- none, with its reason
			local why = noSceneWhy(id)
			if why or not isOn(BuildScene.EACH_FLAG) then
				out(`NOTE {id} {spa}: no camera scene ({why or "no model of its own"})`)
			else
				tally(
					`{id}:{spa}`,
					refuse(
						`{id}:{spa}`,
						"no finish scene: the build has no model and no real thing to play it on"
					)
				)
				table.insert(summary, `SUMMARY {id} {spa} no scene: 1 of 1 bad`)
			end
			continue
		end
		local list = seenParts(skip)
		-- the thing that stands on this build: the player's own tub on its mat (the check's own maths)
		local tubBox, tubSize = ownTub:GetBoundingBox()
		local pastList: { Seen }? = nil
		local function pastFor(seeBox: CFrame, seeSize: Vector3): { Seen }?
			local o = seeBox:PointToObjectSpace(tubBox.Position)
			local top = seeBox.Position.Y + seeSize.Y / 2
			local base = tubBox.Position.Y - tubSize.Y / 2
			if
				math.abs(o.X) > seeSize.X / 2
				or math.abs(o.Z) > seeSize.Z / 2
				or base < top - 0.5
				or base > top + 1
			then
				return nil
			end
			if pastList == nil then
				local made: { Seen } = {}
				for _, entry in list do
					if not entry.part:IsDescendantOf(ownTub) then
						table.insert(made, entry)
					end
				end
				pastList = made
			end
			return pastList
		end
		local framedNear = 0
		for _, screen in SCREENS do
			for i = 1, DIRECTIONS do
				local from = CFrame.new(box.Position + sideOf(i) * 30 + Vector3.new(0, 12, 0))
				local key = `{id}:{spa}:{screen.name}:{i}`
				local shot, cutFrom, focus
				local seeBox, seeSize = box, size
				if solid or subject then
					local view = if solid
						then BuildScene.viewOf(solid, from, screen.size, FOV, skipList, plot)
						else BuildScene.subjectShot(
							subject,
							from,
							screen.size,
							FOV,
							skipList,
							plot
						)
					if view == nil then
						tally(
							key,
							refuse(key, "no camera scene: no spot has a clear view of the build")
						)
						continue
					end
					shot, cutFrom, focus = view.shot, view.cutFrom, view.focus
					seeBox, seeSize = view.box, view.size
					-- what it frames must be the build: the whole of it, or one of its copies
					local stretch = false -- (wallpaperOn) one of the stretches a wide thing may be framed at
					for _, part in
						(if subject and subject.parts then subject.parts else {}) :: { any }
					do
						if
							(seeBox.Position - part.box.Position).Magnitude < 0.5
							and (seeSize - part.size).Magnitude < 0.5
						then
							stretch = true
						end
					end
					if stretch then
						framedNear += if (seeBox.Position - box.Position).Magnitude > 0.5
							then 1
							else 0
					elseif
						(seeBox.Position - box.Position).Magnitude > 0.5
						or (seeSize - size).Magnitude > 0.5
					then
						framedNear += 1
						local o = box:PointToObjectSpace(seeBox.Position)
						if
							math.abs(o.X) > size.X / 2 + 1
							or math.abs(o.Y) > size.Y / 2 + 1
							or math.abs(o.Z) > size.Z / 2 + 1
						then
							tally(
								key,
								refuse(key, "the shot frames something that is not this build")
							)
							continue
						end
					end
				else
					shot, focus = BuildMoment.shotOf(
						box,
						size,
						from,
						screen.size,
						FOV,
						kind == "drop moment",
						skipList,
						plot
					)
					if shot == nil then
						tally(
							key,
							refuse(key, "no camera moment: no spot has a clear view of the build")
						)
						continue
					end
				end
				if opts.detail then
					-- where the camera went: studs out from what it looks at, degrees up, degrees round from the player's side
					local away = shot.Position - focus
					local flat = Vector3.new(away.X, 0, away.Z)
					local side = sideOf(i)
					local round = math.deg(
						math.atan2(
							flat.X * side.Z - flat.Z * side.X,
							flat.X * side.X + flat.Z * side.Z
						)
					)
					opts.log(
						`{key} camera {math.floor(away.Magnitude + 0.5)} studs out, {math.floor(
							math.deg(math.atan2(away.Y, flat.Magnitude)) + 0.5
						)} up, turned {math.floor(round + 0.5)}, at {math.floor(
							shot.Position.X
						)},{math.floor(shot.Position.Y)},{math.floor(shot.Position.Z)}, frames {math.floor(
							seeSize.X + 0.5
						)}x{math.floor(seeSize.Y + 0.5)}x{math.floor(seeSize.Z + 0.5)}`
					)
				end
				tally(
					key,
					judge(
						key,
						list,
						shot,
						cutFrom,
						focus,
						seeBox,
						seeSize,
						screen.size,
						nil,
						pastFor(seeBox, seeSize)
					)
				)
			end
		end
		if solid then
			solid:Destroy()
		end
		opts.log(`{id} {spa}: {bad} of {count} bad`)
		table.insert(
			summary,
			`SUMMARY {id} {spa} {kind} box {math.floor(size.X + 0.5)}x{math.floor(size.Y + 0.5)}x{math.floor(
				size.Z + 0.5
			)} at {math.floor(box.Position.X)},{math.floor(box.Position.Y)},{math.floor(
				box.Position.Z
			)} ({#list} parts{if framedNear > 0
				then `, {framedNear} shots of the copy nearest the player`
				else ""}): {bad} of {count} bad{if firstWhy then "; first: " .. firstWhy else ""}`
		)
	end
end
-- (questFinale, issue 4761) The Main Quest's final scene: the street's swing and the room's, each judged at seven spots
-- along it (the scene itself tests five), at every Spa Level, in a spa with only what the tenth quest needs and in one
-- with everything built, with plain walls and with a built wall look on.
local FINALE = "QuestFinale"
if only == nil or only[FINALE] then
	local QuestFinale = need(EFFECTS .. "QuestFinale")
	local tiers: { string } = {}
	for _, id in offered do
		if SpaTierRules.up(id) then
			table.insert(tiers, id)
		end
	end
	local spas: { { name: string, built: { [string]: boolean } } } = {}
	local first: { [string]: boolean } = { CatHotel = true }
	needsOf("CatHotel", first)
	table.insert(spas, { name = "start", built = first })
	for last = 1, #tiers do
		local built: { [string]: boolean } = {}
		for _, id in offered do
			if SpaTierRules.up(id) == nil then
				built[id] = true
			end
		end
		for i = 1, last do
			built[tiers[i]] = true
		end
		table.insert(spas, { name = `full{tiers[last]}`, built = built })
	end
	for id in spas[#spas].built do
		needPiece(id)
	end
	local LINE = 0.42
	local people: { [string]: Vector3 } = {
		tub = SpaLayout.slotTubSpot(slot).Position,
		Jo = SpaLayout.slotSpot("SpotWorkerJo", slot).Position,
		Sam = SpaLayout.slotSpot("SpotWorkerSam", slot).Position,
	}
	local walls: { string } = { "plain" }
	for _, id in offered do
		if BuildScene.arrivesLate(id) then
			table.insert(walls, id)
		end
	end
	for _, spa in spas do
		for _, wall in walls do
			drawSpa(spa.built)
			clearLook()
			if wall ~= "plain" then
				wearLook(wall)
			end
			UIShim.advance(0.2)
			local list = seenParts({})
			local middle = plot:GetPivot().Position
			local bad, count = 0, 0
			local firstWhy: string? = nil
			local spread = ""
			for _, screen in SCREENS do
				local from = CFrame.new(middle + Vector3.new(0, 12, 0))
				local front, room = QuestFinale.shots(from, screen.size, FOV, {})
				for name, swing in { front = front or false, room = room or false } do
					local key = `{FINALE}:{spa.name}:{wall}:{screen.name}:{name}`
					if not swing then
						count += 1
						bad += 1
						firstWhy = firstWhy
							or refuse(key, "no swing: no clear way for the camera")
						continue
					end
					spread ..= ` {screen.name} {name} {swing.spread} at {swing.turn}, {swing.step.out} out, {swing.step.up} up;`
					for i = 0, 6 do
						local why = judge(
							`{key}:{i}`,
							list,
							QuestFinale.poseOf(swing, i / 6),
							nil,
							swing.focus,
							swing.box,
							swing.size,
							screen.size,
							nil
						)
						-- (seen in Studio) the tub and the first two helpers stand in the picture, under the words and
						-- the crate's line (LINE of the screen from the top; UI/QuestFinaleCard)
						if why == nil and name == "room" then
							local pose = QuestFinale.poseOf(swing, i / 6)
							for who, spot in people do
								local at = pose:PointToObjectSpace(spot + Vector3.new(0, 3, 0))
								local tall = math.tan(math.rad(FOV) / 2) * -at.Z
								local x = at.X / (tall * screen.size.X / screen.size.Y)
								local y = 0.5 - at.Y / tall / 2
								opts.log(string.format("%s:%d %s at %.2f, %.2f", key, i, who, 0.5 + x / 2, y))
								if at.Z > -1 or math.abs(x) > 0.96 or y > 0.96 then
									why = refuse(`{key}:{i}`, `{who} is out of the picture`)
								elseif y < LINE then
									why = refuse(`{key}:{i}`, `{who} stands behind the words`)
								end
							end
						end
						count += 1
						if why then
							bad += 1
							firstWhy = firstWhy or `{key}:{i} {why}`
						end
					end
				end
			end
			opts.log(`{FINALE} {spa.name} {wall}:{spread}`)
			table.insert(
				summary,
				`SUMMARY {FINALE} {spa.name} {wall} walls ({#list} parts): {bad} of {count} bad{if firstWhy
					then "; first: " .. firstWhy
					else ""}`
			)
		end
	end
	clearLook()
end
for _, line in summary do
	out(line)
end
out(`TOTAL {checks} {fails}`)
return OUT
