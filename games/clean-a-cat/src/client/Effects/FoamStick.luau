--!strict
-- FoamStick: soap that sits on the cat (switch foamStick, issue 1245). Derek, 2026-11-29: "make the soap actually apply
-- to the cat and not just kinda hover on the screen in front of cat". The scrub's foam trail was particles at the
-- pointer, drifting in the air between the camera and the fur. With the switch on, each scrub move instead leaves
-- small foam blobs on the fur itself: at the ray's hit point, a hair out along the surface, welded to the nearest
-- body part so they turn and bob with the cat. Each blob grows in, stays while the player scrubs, then shrinks away
-- LIFE seconds later; at most MAX on a cat at once (the oldest goes first). Client only and cosmetic: the blobs never
-- collide, catch a ray or touch, so the scrub's own rays never hit them.
--
--   FoamStick.on() -> boolean
--   FoamStick.add(cat, point, normal)     a blob at `point` when the scrub has moved SPACING studs since the last
--   FoamStick.clear(cat, now?)            every blob on `cat` shrinks away; with `now` they go this frame (the photo)
--   FoamStick.due(lastAt, point) -> boolean   pure: whether `point` is far enough from the last blob for a new one
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local FoamStick = {}

FoamStick.FLAG = "foamStick"
FoamStick.SPACING = 0.35 -- studs between blobs along a stroke
FoamStick.MAX = 40 -- blobs on one cat at once
FoamStick.LIFE = 4 -- seconds a blob stays before it shrinks away
FoamStick.SIZE = table.freeze({ 0.32, 0.5 }) -- studs across, smallest and biggest
FoamStick.LIFT = 0.04 -- studs out from the fur, so a blob reads as on it, never inside it
local NAME = "CleanACat_Fx_FoamBlob" -- the CleanACat_Fx prefix: the wash screen counts it as a wash effect
local WHITE = Color3.fromRGB(255, 255, 255)
local BLUE = Color3.fromRGB(228, 242, 255)
local GROW = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SHRINK = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

type Blobs = { list: { BasePart }, last: Vector3? }
local onCat: { [Model]: Blobs } = setmetatable({}, { __mode = "k" }) :: any

function FoamStick.on(): boolean
	return LiveFlags.isOn(FoamStick.FLAG)
end

function FoamStick.due(lastAt: Vector3?, point: Vector3): boolean
	return lastAt == nil or (point - lastAt).Magnitude >= FoamStick.SPACING
end

local function shrink(blob: BasePart)
	if blob.Parent == nil or blob:GetAttribute("Going") then
		return
	end
	blob:SetAttribute("Going", true)
	local tween = TweenService:Create(
		blob,
		SHRINK,
		{ Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 1 }
	)
	tween.Completed:Connect(function()
		blob:Destroy()
	end)
	tween:Play()
end

-- The body part nearest `point`: the blob is welded to it, so it moves with that part.
local function nearestPart(cat: Model, point: Vector3): BasePart?
	local best: BasePart? = nil
	local bestGap = math.huge
	for _, piece in cat:GetDescendants() do
		if piece:IsA("BasePart") and piece.Name ~= NAME and piece.Transparency < 1 then
			local part = piece :: BasePart
			local localPoint = part.CFrame:PointToObjectSpace(point)
			local half = part.Size / 2
			local clamped = Vector3.new(
				math.clamp(localPoint.X, -half.X, half.X),
				math.clamp(localPoint.Y, -half.Y, half.Y),
				math.clamp(localPoint.Z, -half.Z, half.Z)
			)
			local gap = (localPoint - clamped).Magnitude
			if gap < bestGap then
				best, bestGap = part, gap
			end
		end
	end
	return best
end

function FoamStick.add(cat: Model, point: Vector3, normal: Vector3)
	local blobs = onCat[cat]
	if blobs == nil then
		blobs = { list = {}, last = nil } :: Blobs
		onCat[cat] = blobs
	end
	local own = blobs :: Blobs
	if not FoamStick.due(own.last, point) then
		return
	end
	own.last = point
	local anchor = nearestPart(cat, point)
	if anchor == nil then
		return
	end
	-- the oldest goes when the cat holds MAX
	while #own.list >= FoamStick.MAX do
		shrink(table.remove(own.list, 1) :: BasePart)
	end
	local size = FoamStick.SIZE[1] + math.random() * (FoamStick.SIZE[2] - FoamStick.SIZE[1])
	local blob = Instance.new("Part")
	blob.Name = NAME
	blob.Shape = Enum.PartType.Ball
	blob.Material = Enum.Material.SmoothPlastic
	blob.Color = if math.random() < 0.7 then WHITE else BLUE
	blob.Transparency = 0.05
	blob.CastShadow = false
	blob.CanCollide = false
	blob.CanQuery = false
	blob.CanTouch = false
	blob.Massless = true
	blob.Anchored = false
	blob.Size = Vector3.new(0.05, 0.05, 0.05)
	local unit = if normal.Magnitude > 1e-6 then normal.Unit else Vector3.yAxis
	-- half sunk into the fur, so it reads as lather on the coat
	blob.CFrame = CFrame.new(point + unit * (FoamStick.LIFT + size * 0.15))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	weld.Part1 = blob
	weld.Parent = blob
	blob.Parent = cat
	table.insert(own.list, blob)
	TweenService:Create(blob, GROW, { Size = Vector3.new(size, size, size) }):Play()
	task.delay(FoamStick.LIFE, function()
		local at = table.find(own.list, blob)
		if at then
			table.remove(own.list, at)
		end
		shrink(blob)
	end)
end

function FoamStick.clear(cat: Model, now: boolean?)
	local own = onCat[cat]
	onCat[cat] = nil
	if own then
		for _, blob in own.list do
			shrink(blob)
		end
	end
	if now then
		-- (the photo) every blob goes this frame, shrinking ones too
		for _, piece in cat:GetDescendants() do
			if piece.Name == NAME then
				piece:Destroy()
			end
		end
	end
end

return FoamStick
