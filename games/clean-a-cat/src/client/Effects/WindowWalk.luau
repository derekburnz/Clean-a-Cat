--!strict
-- WindowWalk: a washed stray walks to its window cushion (issue 1190, switch windowWalk, off by default). Sync's run
-- on 89c0497: the welcome stray, the first cat after Suds, popped onto the window cushion on the payout frame with no
-- hop or walk from the tub. The design: a little walk to its cushion.
--
--   hold    from the photo (Moments.PhotoTaken on a Stray), the window's new cat of that kind (WindowController's
--           resident, drawn when the server's list comes) stays hidden on this device, also through a redraw
--   walk    on Moments.CatToWindow the tub cat trots (CatWalkOut, its standing model with catWalkStand) to the floor
--           in front of that cushion, then the copy goes and the window cat shows with a happy hop (Hop)
--   safety  whatever happens, the window cat shows again HOLD_SECONDS after the photo
--   comfort Reduced Motion: the tub cat fades where it is and the window cat shows, no hop
--
-- Client only and cosmetic: it never moves the window cat and only sets LocalTransparencyModifier.
--
--   WindowWalk.photo(cat)      the photo of `cat` was taken (holds its window cat when it is a stray)
--   WindowWalk.go(cat) -> bool  the stray goes to the window: true when the walk plays (false: nothing held)
--   WindowWalk.front(seat, toward, out) -> Vector3   pure: the floor spot `out` studs in front of the cushion
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CatWalkOut = require(script.Parent:WaitForChild("CatWalkOut"))
local Effects = require(script.Parent)
local Hop = require(script.Parent:WaitForChild("Hop"))
local SpaLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SpaLayout")) :: any

local WindowWalk = {}

WindowWalk.HOLD_SECONDS = 9 -- the photo to CatToWindow is LEAVE_SECONDS (1.2) and the walk at most 4.5
WindowWalk.OUT = 1.6 -- studs in front of the cushion, toward the tub, where the walk ends
WindowWalk.FLOOR_RAYS = table.freeze({ 1.6, 2.4, 3.2, 4 }) :: { number } -- studs out, where the floor is looked for
WindowWalk.WINDOW = "PH_Window" -- WindowController's folder (its Cats folder holds the window cats)

type Hold = { kind: string, untilAt: number, walking: boolean }

local hold: Hold? = nil
local hidden: { [Model]: boolean } = {}
local loop: RBXScriptConnection? = nil

-- The floor spot `out` studs from the cushion's `seat` toward `toward`, level with `toward` (the floor), in world space.
function WindowWalk.front(seat: Vector3, toward: Vector3, out: number): Vector3
	local flat = Vector3.new(toward.X - seat.X, 0, toward.Z - seat.Z)
	local dir = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zero
	local spot = seat + dir * math.min(out, flat.Magnitude)
	return Vector3.new(spot.X, toward.Y, spot.Z)
end

local function windowCats(): { Model }
	local out: { Model } = {}
	local window = Workspace:FindFirstChild(WindowWalk.WINDOW)
	local cats = if window then window:FindFirstChild("Cats") else nil
	if cats then
		for _, child in cats:GetChildren() do
			if child:IsA("Model") then
				table.insert(out, child :: Model)
			end
		end
	end
	return out
end

local function setSeen(model: Model, seen: number)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = seen
		end
	end
end

-- The window cat the held stray becomes: the last one of its kind (a new resident is added at the end).
local function residentOf(kind: string): Model?
	local found: Model? = nil
	for _, model in windowCats() do
		if model:GetAttribute("Cat") == kind then
			found = model
		end
	end
	return found
end

local function showAll()
	for model in hidden do
		if model.Parent then
			setSeen(model, 0)
		end
	end
	table.clear(hidden)
end

local function stop()
	hold = nil
	showAll()
	if loop then
		loop:Disconnect()
		loop = nil
	end
end

local function step()
	local h = hold
	if h == nil then
		return
	end
	if os.clock() >= h.untilAt then
		stop()
		return
	end
	-- the window redraws every cat on each new list: hide this kind's newest one again
	local model = residentOf(h.kind)
	if model and not hidden[model] then
		for old in hidden do
			if old.Parent == nil then
				hidden[old] = nil
			end
		end
		hidden[model] = true
		setSeen(model, 1)
	end
end

function WindowWalk.photo(cat: Model)
	if cat:GetAttribute("Stray") ~= true then
		return
	end
	local kind = cat:GetAttribute("Cat")
	if type(kind) ~= "string" then
		return
	end
	stop()
	hold = { kind = kind, untilAt = os.clock() + WindowWalk.HOLD_SECONDS, walking = false }
	step()
	loop = RunService.Heartbeat:Connect(step)
end

function WindowWalk.go(cat: Model): boolean
	local h = hold
	if
		h == nil
		or h.walking
		or cat:GetAttribute("Cat") ~= h.kind
		or not cat:IsDescendantOf(Workspace)
	then
		return false
	end
	h.walking = true
	local resident = residentOf(h.kind)
	local catAt = cat:GetPivot().Position
	local _, size = cat:GetBoundingBox()
	local floor = catAt - Vector3.new(0, size.Y / 2, 0)
	local target: Vector3
	if resident then
		local seat = resident:GetPivot().Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local skip: { Instance } = { cat }
		local window = Workspace:FindFirstChild(WindowWalk.WINDOW)
		if window then
			table.insert(skip, window)
		end
		params.FilterDescendantsInstances = skip
		local spot = WindowWalk.front(seat, catAt, WindowWalk.OUT)
		-- the floor: the lowest of a few rays from the spot out toward the tub. At the spot alone the ray met the
		-- window seat, and the cat walked 2.5 studs up in the air the whole way (Sync's run on 2765ee4).
		local floorY: number? = nil
		for _, out in WindowWalk.FLOOR_RAYS do
			local at = WindowWalk.front(seat, catAt, out)
			local hit = Workspace:Raycast(
				Vector3.new(at.X, seat.Y + 1, at.Z),
				Vector3.new(0, -12, 0),
				params
			)
			if hit and (floorY == nil or hit.Position.Y < (floorY :: number)) then
				floorY = hit.Position.Y
			end
		end
		-- the plot's floor where the line starts (SpaLayout's SpotQueue1, where every walk-out ends) wins over the rays
		local ok, queue = pcall(SpaLayout.spot, "SpotQueue1", Players.LocalPlayer)
		if ok and typeof(queue) == "CFrame" then
			floorY = (queue :: CFrame).Position.Y
		end
		target = Vector3.new(spot.X, if floorY then floorY :: number else floor.Y, spot.Z)
	else
		target = floor
	end
	local still = Effects.reducedMotion()
	CatWalkOut.play(cat, CFrame.new(target), function()
		local model = residentOf(h.kind)
		if hold == h then
			stop()
		end
		if model and model.Parent and not still then
			Hop.hop(model)
		end
	end)
	return true
end

return table.freeze(WindowWalk)
