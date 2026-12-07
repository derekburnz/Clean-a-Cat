--!strict
-- HotelRing: the ring over each hotel room fills as the stay runs (switch hotelRing, issue 1860; cat-hotel-2.md:
-- "Over each room: a sign with the cat's face and a ring that fills as the stay runs. A full ring glows and bobs").
-- Model-Agent's bigger hotel (CleanACat_Area_HotelBig, placed by Gameplay as the plot's "Hotel" station with
-- hotelBig on) has a ring sign over each room at the attachment SpotHotelSign<n>: a disc in the room's colour with a
-- cream face set into it. Over the coloured rim this lays SEGMENTS small glowing pieces, lit clockwise from the top
-- as the stay runs, so the ring reads as a clock. When the stay is done the whole ring is lit, glows (a soft light)
-- and bobs gently until the cat is collected. A free room shows no ring. Reduced Motion: no bob.
-- The stays come from the Hotel event (HotelRules.STATE_EVENT), the same state the hotel window reads.
-- Client only and cosmetic.
--
--   HotelRing.done(endsAt, minutes, now) -> number   pure: 0 at check in to 1 when the stay is done
--   HotelRing.lit(done, segments) -> number          pure: how many pieces are lit
--   HotelRing.around(i, segments, radius) -> Vector3 pure: piece i's place in the sign's frame (x right, y up)
--   HotelRing.bob(t) -> number                       pure: a full ring's lift in studs at t seconds
--   HotelRing.start(isOn)                             binds once
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local HotelViewRules = require(Shared:WaitForChild("HotelViewRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local HotelRing = {}

HotelRing.FLAG = "hotelRing"
HotelRing.STATION = "Hotel" -- the plot's stations folder names the hotel this, big or small
HotelRing.SIGN_PREFIX = "SpotHotelSign"
HotelRing.FOLDER = "CleanACat_Fx_HotelRing"
HotelRing.SEGMENTS = 24
HotelRing.RADIUS = 0.89 -- studs: the middle of the coloured rim (the disc is 1.0, the face 0.78)
HotelRing.WIDTH = 0.17 -- studs across the rim
HotelRing.OUT = 0.16 -- studs in front of the sign's face
HotelRing.FILL = Color3.fromRGB(255, 214, 92) -- butter gold, bright on every room colour
HotelRing.FULL = Color3.fromRGB(255, 236, 150)
HotelRing.BOB = 0.12 -- studs
HotelRing.BOB_HZ = 0.8
HotelRing.TICK = 0.25 -- seconds between fills
HotelRing.RANGE = 120 -- studs from the camera

function HotelRing.done(endsAt: number, minutes: number, now: number): number
	local length = minutes * 60
	if length <= 0 then
		return 1
	end
	return math.clamp(1 - (endsAt - now) / length, 0, 1)
end

function HotelRing.lit(done: number, segments: number): number
	return math.clamp(math.floor(done * segments + 1e-6), 0, segments)
end

-- Clockwise from twelve o'clock as seen by someone in front of the sign. The sign looks out along its -Z, so that
-- viewer faces +Z and their right is the sign's -X.
function HotelRing.around(i: number, segments: number, radius: number): Vector3
	local angle = (i - 0.5) / segments * 2 * math.pi
	return Vector3.new(-math.sin(angle) * radius, math.cos(angle) * radius, 0)
end

function HotelRing.bob(t: number): number
	return HotelRing.BOB * math.sin(2 * math.pi * HotelRing.BOB_HZ * t)
end

type Ring = {
	folder: Folder,
	pieces: { BasePart },
	light: PointLight,
	sign: Attachment,
	full: boolean,
}

local bound = false

function HotelRing.start(isOn: () -> boolean)
	if bound then
		return
	end
	bound = true
	local Effects = require(script.Parent) :: any

	local state: HotelViewRules.State = HotelViewRules.EMPTY
	local skew = 0
	Remotes.event(HotelRules.STATE_EVENT).OnClientEvent:Connect(function(raw: unknown)
		state = HotelViewRules.clean(raw)
		if state.now > 0 then
			skew = state.now - os.time()
		end
	end)

	local rings: { [number]: Ring } = {}
	local holder: Folder? = nil

	local function folder(): Folder
		local f = holder
		if f and f.Parent then
			return f
		end
		local made = Instance.new("Folder")
		made.Name = HotelRing.FOLDER
		made.Parent = Workspace
		holder = made
		return made
	end

	local function drop(room: number)
		local ring = rings[room]
		if ring then
			ring.folder:Destroy()
			rings[room] = nil
		end
	end

	local function make(room: number, sign: Attachment): Ring
		local f = Instance.new("Folder")
		f.Name = `Room{room}`
		local pieces: { BasePart } = {}
		local arc = 2 * math.pi * HotelRing.RADIUS / HotelRing.SEGMENTS
		for i = 1, HotelRing.SEGMENTS do
			local piece = Instance.new("Part")
			piece.Name = `Piece{i}`
			piece.Anchored = true
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			piece.CastShadow = false
			piece.Material = Enum.Material.Neon
			piece.Color = HotelRing.FILL
			piece.Size = Vector3.new(arc * 0.82, HotelRing.WIDTH, 0.05)
			piece.Transparency = 1
			piece.Parent = f
			table.insert(pieces, piece)
		end
		local glow = Instance.new("Part")
		glow.Name = "Glow"
		glow.Anchored = true
		glow.CanCollide = false
		glow.CanQuery = false
		glow.CanTouch = false
		glow.Transparency = 1
		glow.Size = Vector3.new(0.2, 0.2, 0.2)
		glow.Parent = f
		local light = Instance.new("PointLight")
		light.Color = HotelRing.FULL
		light.Range = 7
		light.Brightness = 1.6
		light.Enabled = false
		light.Parent = glow
		f.Parent = folder()
		return { folder = f, pieces = pieces, light = light, sign = sign, full = false }
	end

	local function place(ring: Ring, lift: number)
		local base = ring.sign.WorldCFrame * CFrame.new(0, lift, -HotelRing.OUT)
		local frames: { CFrame } = {}
		for i, _ in ring.pieces do
			local at = HotelRing.around(i, HotelRing.SEGMENTS, HotelRing.RADIUS)
			local angle = (i - 0.5) / HotelRing.SEGMENTS * 2 * math.pi
			-- each piece lies along the rim: turned about the sign's normal so its long side is the tangent
			table.insert(frames, base * CFrame.new(at) * CFrame.Angles(0, 0, angle))
		end
		Workspace:BulkMoveTo(ring.pieces, frames, Enum.BulkMoveMode.FireCFrameChanged)
		local glowPart = ring.light.Parent :: BasePart
		glowPart.CFrame = base * CFrame.new(0, 0, -0.6)
	end

	local function signOf(hotel: Model, room: number): Attachment?
		local found = hotel:FindFirstChild(HotelRing.SIGN_PREFIX .. room, true)
		return if found and found:IsA("Attachment") then found :: Attachment else nil
	end

	local function fill()
		local hotel = if isOn() then SpaLayout.station(HotelRing.STATION) else nil
		local now = os.time() + skew
		local seen: { [number]: boolean } = {}
		if hotel then
			for key, stay in state.stays do
				local room = tonumber(key)
				local sign = if room then signOf(hotel, room) else nil
				if room == nil or sign == nil then
					continue
				end
				seen[room] = true
				local ring = rings[room]
				if ring == nil or ring.sign ~= sign or ring.folder.Parent == nil then
					drop(room)
					ring = make(room, sign)
					rings[room] = ring
				end
				local r = ring :: Ring
				local done = HotelRing.done(stay.endsAt, HotelRules.minutesOf(stay), now)
				local count = HotelRing.lit(done, HotelRing.SEGMENTS)
				r.full = count >= HotelRing.SEGMENTS
				for i, piece in r.pieces do
					piece.Transparency = if i <= count then 0 else 1
					piece.Color = if r.full then HotelRing.FULL else HotelRing.FILL
				end
				r.light.Enabled = r.full
				place(r, 0)
			end
		end
		for room, _ in rings do
			if not seen[room] then
				drop(room)
			end
		end
	end

	task.spawn(function()
		while true do
			local ok, err = pcall(fill)
			if not ok then
				warn("HotelRing:", err)
			end
			task.wait(HotelRing.TICK)
		end
	end)

	RunService.PreRender:Connect(function()
		if next(rings) == nil or Effects.reducedMotion() then
			return
		end
		local camera = Workspace.CurrentCamera
		local t = os.clock()
		for _, ring in rings do
			if not ring.full or ring.sign.Parent == nil then
				continue
			end
			if
				camera
				and (camera.CFrame.Position - ring.sign.WorldPosition).Magnitude
					> HotelRing.RANGE
			then
				continue
			end
			place(ring, HotelRing.bob(t))
		end
	end)
end

return HotelRing
