--!strict
-- DryPatches (switch dryPatches, issue 5186; Shared.DryPatchRules has the rules and Derek's words): the damp patches on
-- the cat during the player's own blow dry. Thin squares of damp fur with water drops lie on his coat blocks and fade
-- where the dryer blows. Client only and cosmetic: nothing is sent or saved. The patches lie in a folder of their own,
-- welded to his blocks (as Effects/FoamStick's foam), so his box, his
-- joints and the wash's rays never change.
--
--   DryPatches.begin(cat, coat) -> boolean   damp all over; false when nothing on him can take a patch
--   DryPatches.on() -> boolean               a cat is damp now
--   DryPatches.blow(spot, eye, front, dt) -> (number, boolean)   the air at `spot` for `dt` seconds, the camera at
--                                            `eye`: how full the bar is, and whether a side became dry
--   DryPatches.turnTo(front) -> number?      the yaw that shows the side to dry next, or nil when he stands right
--   DryPatches.spot(eye, front) -> Vector3?  a damp place in view, for the dot and the show-how finger
-- `front` is the way his seat faces, the camera's side of the tub: the side of him that points there is the one in hand.
--   DryPatches.stop()                        every patch goes now
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DryPatchRules = require(Shared:WaitForChild("DryPatchRules"))
local Effects = require(script.Parent.Parent:WaitForChild("Effects")) :: any
local FaceFrontRules = require(Shared:WaitForChild("FaceFrontRules"))

local DryPatches = {}

local FOLDER = "CleanACat_Fx_Damp" -- the CleanACat_Fx prefix: the wash screen keeps it as a wash effect
local FADE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

type Patch = {
	side: number,
	wet: number,
	tile: BasePart?,
	drop: BasePart?,
	block: BasePart, -- the coat block it lies on
	at: Vector3, -- its middle and the way it faces, in the block's own frame
	out: Vector3,
}
type Damp = {
	cat: Model,
	patches: { Patch },
	folder: Folder,
	aim: Patch?, -- the patch the dot is on
	gone: RBXScriptConnection?,
}

local damp: Damp? = nil

function DryPatches.stop()
	local was = damp
	damp = nil
	if was == nil then
		return
	end
	if was.gone then
		was.gone:Disconnect()
	end
	was.folder:Destroy()
end

function DryPatches.on(): boolean
	return damp ~= nil
end

local function inside(part: BasePart, point: Vector3): boolean
	local own = part.CFrame:PointToObjectSpace(point)
	local half = part.Size / 2
	return math.abs(own.X) < half.X and math.abs(own.Y) < half.Y and math.abs(own.Z) < half.Z
end

-- How many of these points of a block's face lie under another block, or nil when the first, its middle, does.
local function covered(others: { BasePart }, block: BasePart, points: { Vector3 }): number?
	local count = 0
	for index, point in points do
		for _, part in others do
			if part ~= block and inside(part, point) then
				if index == 1 then
					return nil
				end
				count += 1
				break
			end
		end
	end
	return count
end

local FACES = table.freeze({
	{ Vector3.xAxis, Vector3.yAxis, Vector3.zAxis },
	{ -Vector3.xAxis, Vector3.yAxis, Vector3.zAxis },
	{ Vector3.yAxis, Vector3.xAxis, Vector3.zAxis },
	{ -Vector3.yAxis, Vector3.xAxis, Vector3.zAxis },
	{ Vector3.zAxis, Vector3.xAxis, Vector3.yAxis },
	{ -Vector3.zAxis, Vector3.xAxis, Vector3.yAxis },
})

-- A small part held on `block` at `at` of its own frame.
local function piece(block: BasePart, at: Vector3): Part
	local part = Instance.new("Part")
	part.Name = "Damp"
	part.Material = Enum.Material.SmoothPlastic
	part.CFrame = block.CFrame * CFrame.new(at)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.Anchored = false
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = block
	weld.Part1 = part
	weld.Parent = part
	return part
end

function DryPatches.begin(cat: Model, coat: { [BasePart]: Color3 }): boolean
	DryPatches.stop()
	local shown: { BasePart } = {}
	for _, item in cat:GetDescendants() do
		if item:IsA("BasePart") and (item :: BasePart).Transparency < 0.5 then
			table.insert(shown, item :: BasePart)
		end
	end
	local blocks: { BasePart } = {}
	for _, part in shown do
		if
			coat[part]
			and part:IsA("Part")
			and (part :: Part).Shape == Enum.PartType.Block
			and part:FindFirstChildOfClass("SpecialMesh") == nil
		then
			table.insert(blocks, part)
		end
	end
	local function bulk(part: BasePart): number
		return part.Size.X * part.Size.Y * part.Size.Z
	end
	table.sort(blocks, function(a: BasePart, b: BasePart): boolean
		return bulk(a) > bulk(b)
	end)
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	local pivot = cat:GetPivot()
	local middle = pivot:PointToObjectSpace((cat:GetBoundingBox()).Position)
	local every = DryPatchRules.DROP_EVERY * (if Effects.tier() == "low" then 2 else 1)
	local patches: { Patch } = {}
	for _, block in blocks do
		for _, face in FACES do
			local out, across, up = face[1], face[2], face[3]
			local facing = pivot:VectorToObjectSpace(block.CFrame:VectorToWorldSpace(out))
			local wide, tall = math.abs(block.Size:Dot(across)), math.abs(block.Size:Dot(up))
			if facing.Y < -0.5 or math.min(wide, tall) < DryPatchRules.SMALLEST then
				continue -- his underside, or a face too thin to see a patch on
			end
			local columns = math.ceil(wide / DryPatchRules.CELL)
			local rows = math.ceil(tall / DryPatchRules.CELL)
			local cellWide, cellTall = wide / columns, tall / rows
			local lift = math.abs(block.Size:Dot(out)) / 2 + DryPatchRules.THICK / 2
			for column = 1, columns do
				for row = 1, rows do
					if #patches >= DryPatchRules.MOST then
						continue
					end
					local at = out * lift
						+ across * ((column - 0.5) * cellWide - wide / 2)
						+ up * ((row - 0.5) * cellTall - tall / 2)
					local points: { Vector3 } = { block.CFrame:PointToWorldSpace(at) }
					for _, x in { -0.25, 0.25 } do
						for _, y in { -0.25, 0.25 } do
							local corner = at + across * (x * cellWide) + up * (y * cellTall)
							points[#points + 1] = (block.CFrame:PointToWorldSpace(corner))
						end
					end
					local under = covered(shown, block, points)
					if under == nil or under > 2 then
						continue
					end
					local number = #patches
					local tile: BasePart = piece(block, at)
					-- each a shade of its own, so a wet side is not one flat color
					local wet = DryPatchRules.damp(coat[block])
					local shade = 0.94 + 0.12 * ((number * 7) % 5) / 4
					tile.Color = Color3.new(
						math.min(wet.R * shade, 1),
						math.min(wet.G * shade, 1),
						math.min(wet.B * shade, 1)
					)
					tile.Transparency = DryPatchRules.CLEAR
					tile.Size = Vector3.one * DryPatchRules.THICK
						+ across * (cellWide - DryPatchRules.THICK)
						+ up * (cellTall - DryPatchRules.THICK)
					tile.Parent = folder
					local drop: BasePart? = nil
					if number % every == 0 and under == 0 then
						local x = (((number * 3) % 5) / 4 - 0.5) * 0.6
						local y = (((number * 2) % 5) / 4 - 0.5) * 0.6
						local ball =
							piece(block, at + across * (x * cellWide) + up * (y * cellTall))
						ball.Shape = Enum.PartType.Ball
						ball.Size = Vector3.one * DryPatchRules.DROP
						ball.Color = DryPatchRules.DROP_COLOR
						ball.Transparency = 0.2
						ball.Parent = folder
						drop = ball
					end
					-- a square on top of him goes with the side it is nearest to
					local toward = if facing.Y > 0.5
						then pivot:PointToObjectSpace(points[1]) - middle
						else facing
					table.insert(patches, {
						side = DryPatchRules.sideOf(toward),
						wet = 1,
						tile = tile,
						drop = drop,
						block = block,
						at = at,
						out = out,
					})
				end
			end
		end
	end
	if #patches == 0 then
		folder:Destroy()
		return false
	end
	folder.Parent = Workspace
	local now: Damp = { cat = cat, patches = patches, folder = folder, aim = nil, gone = nil }
	damp = now
	now.gone = cat.Destroying:Connect(function()
		if damp == now then
			DryPatches.stop()
		end
	end)
	return true
end

local function place(patch: Patch): (Vector3, Vector3)
	local frame = patch.block.CFrame
	return (frame:PointToWorldSpace(patch.at)), (frame:VectorToWorldSpace(patch.out))
end

local function inView(now: Damp, front: Vector3): number
	return DryPatchRules.sideOf(now.cat:GetPivot():VectorToObjectSpace(front))
end

function DryPatches.blow(spot: Vector3, eye: Vector3, front: Vector3, dt: number): (number, boolean)
	local now = damp
	if now == nil then
		return 1, false
	end
	local gaps: { number } = {}
	for index, patch in now.patches do
		local at, out = place(patch)
		gaps[index] = if out:Dot(eye - at) > 0 then (at - spot).Magnitude else math.huge
	end
	local before: { number } = {}
	for index, patch in now.patches do
		before[index] = patch.wet
	end
	-- the side in hand, also while he still turns to it, so the bar never stands while the dryer blows
	local view = inView(now, front)
	local side = DryPatchRules.next(now.patches :: any, view) or view
	local done = DryPatchRules.blow(now.patches :: any, gaps, side, dt)
	for index, patch in now.patches do
		local tile = patch.tile
		if tile == nil or patch.wet == before[index] then
			continue
		end
		local drop = patch.drop
		if drop and patch.wet <= DryPatchRules.DROP_GONE then
			patch.drop = nil
			drop:Destroy()
		end
		if patch.wet > 0 then
			tile.Transparency = 1 - (1 - DryPatchRules.CLEAR) * patch.wet
			continue
		end
		patch.tile = nil
		local fade = TweenService:Create(tile, FADE, { Transparency = 1 })
		fade.Completed:Connect(function()
			tile:Destroy()
		end)
		fade:Play()
	end
	return DryPatchRules.fill(now.patches :: any), done
end

function DryPatches.turnTo(front: Vector3): number?
	local now = damp
	if now == nil then
		return nil
	end
	local view = inView(now, front)
	local side = DryPatchRules.next(now.patches :: any, view)
	if side == nil then
		return nil
	end
	local facing = now.cat:GetPivot():VectorToWorldSpace(DryPatchRules.facing(side))
	local yaw = FaceFrontRules.yawTo(facing, front)
	return if yaw == 0 then nil else yaw
end

-- The dot keeps its place until that patch is nearly dry, then goes to the dampest one in view, so it does not jump.
function DryPatches.spot(eye: Vector3, front: Vector3): Vector3?
	local now = damp
	if now == nil then
		return nil
	end
	local view = inView(now, front)
	local aim = now.aim
	if aim == nil or aim.wet < 0.3 or aim.side ~= view then
		aim = nil
		local most = 0
		for _, patch in now.patches do
			local at, out = place(patch)
			-- square on to the camera counts more, so the dot is not on his edge
			local score = patch.wet * math.max(out:Dot((eye - at).Unit), 0)
			if patch.side == view and score > most + 1e-3 then
				aim, most = patch, score
			end
		end
		now.aim = aim
	end
	return if aim then (place(aim)) else nil
end

return DryPatches
