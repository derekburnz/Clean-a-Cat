--!nocheck
--[[
	mapcheck: can a player walk the spa? (issue 1803 item 16, run by mapcheck.mjs in the world shim)
	Returns (checks, failures joined by newlines, notes joined by newlines).

	Each spa plot model is placed at the origin with its street under it. A 1 stud grid over its box is walked from SpotSpawn: a cell
	is open when a ray down from head height finds a solid top and a body (a column 0.9 studs round, from a step above
	that top to 5 studs) touches no solid part; two side by side open cells join when their tops differ by at most
	STEP. Then:
	  - each STAND spot in the model has a solid top within 0.6 studs under it and room for a body,
	  - each STAND spot's cell is reached from the spawn,
	  - each WALLED spot is solid wall, with no room for a body,
	  - each USE spot (stations, stands, boards) has a reached cell within REACH studs, so its prompt can be used.
	Solid means CanCollide; a see-through collider still blocks, as it does in the game.

	Called with `selftest` (mapcheck.mjs --selftest), a solid block is put over each plot's SpotQueue1 first, so the
	check must fail there: proof that it can.
]]

local selftest = ...

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

-- each plot with the street the game lays under it; the street's pivot is slot 1's pivot (SpaLayout)
local PLOTS = {
	{ "CleanACat_Area_SpaPlot", "CleanACat_Area_Street" },
	{ "CleanACat_Area_SpaPlotBig", "CleanACat_Area_StreetBig" },
	{ "CleanACat_Area_SpaPlotInside", "CleanACat_Area_StreetWideDeep" },
}
local MARGIN = 12 -- studs of street walked around the plot's box: the pavement in front, where the line and the opening are
-- where people stand: the player's spawn, the line's mats, the counter places, the lobby seats' fronts, the pick up,
-- the opening and the back door
local STAND = {
	"SpotSpawn",
	"SpotDoorWay",
	"SpotQueue1",
	"SpotQueue2",
	"SpotQueue3",
	"SpotCounter1",
	"SpotCounter2",
	"SpotCounter3",
	"SpotCounter4",
	"SpotCounter5",
	"SpotCounter6",
	"SpotPickup",
	"SpotOpening",
	"SpotBox",
	"SpotGardenDoor",
}
-- markers of the old VIP Room doorway: solid back wall since issue 3962 (one back door, the Cat Hotel's), so a body
-- must NOT fit there; room for one means the second hole is back
local WALLED = {
	"SpotVipDoor",
	"SpotGardenSide",
}
-- what the player walks up to and taps: each needs a reached cell within REACH
local USE = {
	"SpotTub",
	"SpotStation2",
	"SpotStation3",
	"SpotStation4",
	"SpotStation5",
	"SpotWorkerJo",
	"SpotWorkerSam",
	"SpotWorkerLou",
	"SpotGift",
	"SpotBuilder",
	"SpotCrateCorner",
	"SpotFeedback",
	"TreatsBoardSpot",
}
local STEP = 2 -- studs a character steps up without a jump
local REACH = 7 -- studs from a use spot to a cell the player can stand on (the prompts reach 8 to 10)
local BODY_RADIUS = 0.9
local BODY_TOP = 5
local HEAD = 6 -- studs above the spawn the floor rays start, under any ceiling
local BUCKET = 4

local checks = 0
local failures = {}
local notes = {}

local function check(ok, line)
	checks += 1
	if not ok then
		table.insert(failures, line)
	end
end

local function key(x, z)
	return `{x},{z}`
end

-- The solid parts of `model` in BUCKET stud squares of the ground plan, by the box each covers.
local function buckets(model)
	local out = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide then
			local size = part.Size
			local corner = Vector3.new(size.X / 2, size.Y / 2, size.Z / 2)
			local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = part.CFrame:PointToWorldSpace(Vector3.new(sx * corner.X, sy * corner.Y, sz * corner.Z))
						minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
						minZ, maxZ = math.min(minZ, p.Z), math.max(maxZ, p.Z)
					end
				end
			end
			for bx = math.floor(minX / BUCKET), math.floor(maxX / BUCKET) do
				for bz = math.floor(minZ / BUCKET), math.floor(maxZ / BUCKET) do
					local k = key(bx, bz)
					out[k] = out[k] or {}
					table.insert(out[k], part)
				end
			end
		end
	end
	return out
end

local function near(parts, x, z)
	return parts[key(math.floor(x / BUCKET), math.floor(z / BUCKET))] or {}
end

local function inside(part, point)
	local p = part.CFrame:PointToObjectSpace(point)
	local s = part.Size
	return math.abs(p.X) < s.X / 2 and math.abs(p.Y) < s.Y / 2 and math.abs(p.Z) < s.Z / 2
end

-- The solid top under (x, z) from `fromY` down, or nil.
local function topAt(parts, x, z, fromY)
	local list = near(parts, x, z)
	if #list == 0 then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = list
	local hit = Workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -(HEAD + 6), 0), params)
	return if hit then hit.Position.Y else nil
end

-- Room for a body standing on `top` at (x, z)?
local function roomy(parts, x, z, top)
	for _, offset in { { 0, 0 }, { BODY_RADIUS, 0 }, { -BODY_RADIUS, 0 }, { 0, BODY_RADIUS }, { 0, -BODY_RADIUS } } do
		local px, pz = x + offset[1], z + offset[2]
		local list = near(parts, px, pz)
		for _, height in { STEP + 0.1, (STEP + BODY_TOP) / 2, BODY_TOP } do
			local point = Vector3.new(px, top + height, pz)
			for _, part in list do
				if inside(part, point) then
					return false, part
				end
			end
		end
	end
	return true, nil
end

local function spotOf(model, name)
	local found = model:FindFirstChild(name, true)
	return if found and found:IsA("Attachment") then found.WorldPosition else nil
end

local function checkPlot(pair)
	local assetName, streetName = pair[1], pair[2]
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(assetName) else nil
	local streetAsset = if assets then assets:FindFirstChild(streetName) else nil
	check(asset ~= nil and streetAsset ~= nil, `{assetName}: it or {streetName} is not in Assets`)
	if asset == nil or streetAsset == nil then
		return
	end
	local model = asset:Clone()
	model:PivotTo(CFrame.new())
	model.Parent = Workspace
	local street = streetAsset:Clone()
	street:PivotTo(CFrame.new())
	street.Parent = model
	local door = if selftest then model:FindFirstChild("SpotQueue1", true) else nil
	if door then
		local block = Instance.new("Part")
		block.Name = "SelfTestBlock"
		block.Anchored = true
		block.Size = Vector3.new(6, 8, 6)
		block.CFrame = CFrame.new(door.WorldPosition + Vector3.new(0, 4, 0))
		block.Parent = model
	end
	local parts = buckets(model)
	local spawn = spotOf(model, "SpotSpawn")
	check(spawn ~= nil, `{assetName}: no SpotSpawn`)
	if spawn == nil then
		model:Destroy()
		return
	end
	local fromY = spawn.Y + HEAD
	-- the plot's own box (the street is parented in later) and MARGIN round it
	street.Parent = nil
	local box, size = model:GetBoundingBox()
	street.Parent = model
	parts = buckets(model)
	local x0, x1 = math.floor(box.Position.X - size.X / 2) - MARGIN, math.ceil(box.Position.X + size.X / 2) + MARGIN
	local z0, z1 = math.floor(box.Position.Z - size.Z / 2) - MARGIN, math.ceil(box.Position.Z + size.Z / 2) + MARGIN

	-- every open cell's top, then a walk from the spawn's cell
	local tops = {}
	for x = x0, x1 do
		for z = z0, z1 do
			local cx, cz = x + 0.5, z + 0.5
			local top = topAt(parts, cx, cz, fromY)
			if top and roomy(parts, cx, cz, top) then
				tops[key(x, z)] = top
			end
		end
	end
	local reached = {}
	local start = key(math.floor(spawn.X), math.floor(spawn.Z))
	local queue = {}
	if tops[start] then
		reached[start] = true
		table.insert(queue, { math.floor(spawn.X), math.floor(spawn.Z) })
	end
	local head = 1
	while head <= #queue do
		local cell = queue[head]
		head += 1
		local top = tops[key(cell[1], cell[2])]
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nx, nz = cell[1] + d[1], cell[2] + d[2]
			local k = key(nx, nz)
			local other = tops[k]
			if other and not reached[k] and math.abs(other - top) <= STEP then
				reached[k] = true
				table.insert(queue, { nx, nz })
			end
		end
	end
	table.insert(notes, `{assetName}: {#queue} cells reached of {(x1 - x0 + 1) * (z1 - z0 + 1)}`)
	check(#queue > 0, `{assetName}: the spawn has no floor or no room to stand`)

	for _, name in STAND do
		local spot = spotOf(model, name)
		if spot then
			local top = topAt(parts, spot.X, spot.Z, fromY)
			local onFloor = top ~= nil and math.abs(top - spot.Y) <= 0.6
			check(onFloor, `{assetName}: {name} has no floor under it (top {top or "none"}, spot {spot.Y})`)
			if top then
				local ok, blocker = roomy(parts, spot.X, spot.Z, top)
				check(ok, `{assetName}: {name} has no room to stand, {blocker and blocker:GetFullName() or ""} in the way`)
			end
			check(
				reached[key(math.floor(spot.X), math.floor(spot.Z))] == true,
				`{assetName}: {name} cannot be walked to from the spawn`
			)
		end
	end
	for _, name in WALLED do
		local spot = spotOf(model, name)
		if spot then
			check(
				not roomy(parts, spot.X, spot.Z, spot.Y),
				`{assetName}: {name} is open, a second doorway in the back wall (issue 3962: only the hotel's)`
			)
		end
	end
	for _, name in USE do
		local spot = spotOf(model, name)
		if spot then
			local found = false
			local r = math.ceil(REACH)
			for x = math.floor(spot.X) - r, math.floor(spot.X) + r do
				for z = math.floor(spot.Z) - r, math.floor(spot.Z) + r do
					if reached[key(x, z)] then
						local dx, dz = x + 0.5 - spot.X, z + 0.5 - spot.Z
						if dx * dx + dz * dz <= REACH * REACH then
							found = true
						end
					end
				end
			end
			check(found, `{assetName}: nowhere to stand within {REACH} studs of {name}`)
		end
	end
	model:Destroy()
end

for _, pair in PLOTS do
	local ok, err = pcall(checkPlot, pair)
	check(ok, `{pair[1]}: the check stopped: {err}`)
end

return checks, table.concat(failures, "\n"), table.concat(notes, "\n")
