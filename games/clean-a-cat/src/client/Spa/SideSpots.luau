--!strict
-- SideSpots (switch washThorough, issue 5160): the client half of WashThoroughRules. `find` reads the places on the
-- side of the cat in view that a press can reach, by casting the very rays a press would, and `mark` shows one small
-- pulsing dot on the spot the player keeps missing.
--
--   SideSpots.find(model, params, eye, floor, side) -> { Spot }   spots on the side facing `eye`; always at least one
--   SideSpots.mark(parent, at)                              the dot at `at` (nil: no dot; with calmTips never one)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WashThoroughRules"))

local SideSpots = {}

SideSpots.GRID = 11 -- rays across and up
SideSpots.FACING = 0.35 -- a face turned further from the camera than this is his edge, not this side
-- (spotsFoam) studs a spot keeps off the ears and what he wears, so the finger's motion does too: the first that leaves
-- him ENOUGH places
SideSpots.CLEAR = table.freeze({ 0.45, 0.25, 0.12, 0 })
SideSpots.ENOUGH = Rules.SPOTS
SideSpots.EDGE = 0.04 -- of the screen: a spot nearer its edge than this is not one to aim at
local DOT = Color3.fromHex("FFD84D") -- the claw step's dot
local DOT_PX = 22
local PULSE = TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

local function onScreen(point: Vector3): boolean
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return true
	end
	local at, visible = camera:WorldToViewportPoint(point)
	local size = camera.ViewportSize
	local x, y = at.X / math.max(size.X, 1), at.Y / math.max(size.Y, 1)
	local low, high = SideSpots.EDGE, 1 - SideSpots.EDGE
	return visible and x >= low and x <= high and y >= low and y <= high
end

function SideSpots.find(
	model: Model,
	params: RaycastParams,
	eye: Vector3,
	floor: number,
	side: number
): { Rules.Spot }
	local pivot = model:GetPivot()
	local box, size = model:GetBoundingBox()
	local way = box.Position - eye
	local view =
		CFrame.lookAlong(box.Position, if way.Magnitude > 1e-3 then way else pivot.LookVector)
	local wide = math.max(size.X, size.Z) / 2
	local tall = size.Y / 2
	local grid = SideSpots.GRID
	local hits: { [number]: RaycastResult } = {}
	for row = 1, grid do
		for column = 1, grid do
			local x = (column - 0.5) / grid * 2 - 1
			local y = (row - 0.5) / grid * 2 - 1
			local target = (view * CFrame.new(x * wide, y * tall, 0)).Position
			local hit = Workspace:Raycast(eye, (target - eye) * 2, params)
			if hit then
				hits[row * (grid + 2) + column] = hit
			end
		end
	end
	local points: { Vector3 }, outs: { Vector3 } = {}, {}
	local plain: { Vector3 }, plainOuts: { Vector3 } = {}, {}
	for key, hit in hits do
		table.insert(plain, hit.Position)
		table.insert(plainOuts, hit.Normal)
		if
			-- him on every side of it: never an ear tip or his very edge, where a finger slips off
			hits[key - 1]
			and hits[key + 1]
			and hits[key - grid - 2]
			and hits[key + grid + 2]
			and hit.Position.Y >= floor
			and hit.Normal:Dot((eye - hit.Position).Unit) >= SideSpots.FACING
			and onScreen(hit.Position)
		then
			table.insert(points, hit.Position)
			table.insert(outs, hit.Normal)
		end
	end
	local foam = LiveFlags.isOn(Rules.FOAM_FLAG)
	if foam then
		-- (spotsFoam, issue 5391) only where foam shows: a spot on his face looked clean all along. And only on what belongs
		-- to this side, as its foam does. Unless none is left
		local clearOf = require(
			script.Parent.Parent:WaitForChild("Effects"):WaitForChild("FoamCoat")
		).clearOf(model)
		local gaps: { number } = {}
		for index, point in points do
			gaps[index] = clearOf(point)
		end
		local foamy: { Vector3 }, foamyOuts: { Vector3 } = {}, {}
		for _, own in { true, false } do
			for _, clear in SideSpots.CLEAR do
				foamy, foamyOuts = {}, {}
				for index, point in points do
					local at = pivot:PointToObjectSpace(point)
					local mine = Rules.sideOf(at, pivot:VectorToObjectSpace(outs[index])) == side
					if gaps[index] > clear and (mine or not own) then
						table.insert(foamy, point)
						table.insert(foamyOuts, outs[index])
					end
				end
				if #foamy >= SideSpots.ENOUGH then
					break
				end
			end
			if #foamy > 0 then
				points, outs = foamy, foamyOuts
				break
			end
		end
	end
	if #points == 0 then
		points, outs = plain, plainOuts
	end
	if #points == 0 then
		-- not one ray found him: his middle, which WashThoroughRules' help lets him finish from anywhere
		points, outs = { box.Position }, { -view.LookVector }
	end
	local spots: { Rules.Spot } = {}
	local picked = Rules.spread(
		points,
		Rules.SPOTS,
		if foam and LiveFlags.isOn(Rules.CLEARS_FLAG) then Rules.APART else nil
	)
	local places: { Vector3 } = {}
	for _, index in picked do
		table.insert(places, points[index])
	end
	local load = if foam then Rules.loadOf(places) else nil
	for _, index in picked do
		table.insert(spots, {
			at = pivot:PointToObjectSpace(points[index]),
			out = pivot:VectorToObjectSpace(outs[index]),
			done = 0,
			load = load,
		})
	end
	return spots
end

local dot: Part? = nil

function SideSpots.mark(parent: Instance?, at: Vector3?)
	local part = dot
	if parent == nil or at == nil or LiveFlags.isOn("calmTips") then
		if part then
			dot = nil
			part:Destroy()
		end
		return
	end
	if part and part.Parent == parent then
		part.Position = at
		return
	elseif part then
		part:Destroy()
	end
	local fresh = Instance.new("Part")
	fresh.Name = "CleanACat_Fx_SideDot" -- the wash screen keeps CleanACat_Fx things in view
	fresh.Size = Vector3.one * 0.05
	fresh.Transparency = 1
	fresh.Anchored = true
	fresh.CanCollide = false
	fresh.CanQuery = false
	fresh.CanTouch = false
	fresh.CastShadow = false
	fresh.Position = at
	local gui = Instance.new("BillboardGui")
	gui.Name = "PH_SideDot"
	gui.Size = UDim2.fromOffset(DOT_PX * 2, DOT_PX * 2)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = fresh
	local face = Instance.new("Frame")
	face.Name = "Dot"
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.fromOffset(DOT_PX, DOT_PX)
	face.BackgroundColor3 = DOT
	face.BackgroundTransparency = 0.1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = face
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = 2
	stroke.Parent = face
	face.Parent = gui
	gui.Parent = fresh
	fresh.Parent = parent
	dot = fresh
	TweenService:Create(face, PULSE, { Size = UDim2.fromOffset(DOT_PX * 1.5, DOT_PX * 1.5) }):Play()
end

return SideSpots
