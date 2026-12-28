--!strict
-- FoamStick: soap that sits on the cat (switch foamStick, issue 1245). Derek, 2026-11-29: "make the soap actually apply
-- to the cat and not just kinda hover on the screen in front of cat". The scrub's foam trail was particles at the
-- pointer, drifting in the air between the camera and the fur. With the switch on, each scrub move instead leaves
-- small foam blobs on the fur itself: at the ray's hit point, a hair out along the surface, welded to the nearest
-- body part so they turn and bob with the cat. Each blob grows in, stays while the player scrubs, then shrinks away
-- LIFE seconds later; at most MAX on a cat at once (the oldest goes first). Client only and cosmetic: the blobs never
-- collide, catch a ray or touch, so the scrub's own rays never hit them. They live in one folder in the Workspace,
-- not inside the cat, so the cat's box and its joint list never change as foam comes and goes (Review-QA on 1326),
-- and they are welded to body parts only, never to a mud, tangle or fluff piece that fades away.
--
--   FoamStick.on() -> boolean
--   FoamStick.add(cat, point, normal)     a blob at `point` when the scrub has moved SPACING studs since the last
--   FoamStick.clear(cat, now?)            every blob on `cat` shrinks away; with `now` they go this frame (the photo)
--   FoamStick.each(cat, fn)               (ownerSpectateDirt, issue 4755) fn(blob, part, at, size) for every blob on
--                                         `cat`: the part it is on, its place in that part's space and its full size
--   FoamStick.due(lastAt, point) -> boolean   pure: whether `point` is far enough from the last blob for a new one
--   FoamStick.snapped(gap) -> boolean         pure: whether a hit `gap` studs off the fur is put onto the fur
--
-- On the fur, not in the air (issue 1605, Sync's Studio run 2026-12-03: blobs stacked in a column over the cat's face,
-- 0.45 to 0.97 studs toward the camera). The scrub's ray can stop short of the fur, on a see-through part in front of
-- the cat, and every blob of a stroke then hung in the air along the line of sight. A hit further than SNAP from the
-- nearest body part is now put on that part's surface, facing out from it, and the spacing rule runs on where the blob
-- lands, so a stroke that stays on one spot leaves one blob there instead of a stack.
--
-- Lather that builds up (switch foamBuild, issue 1726; the rules are in FoamBuild): a hit near a blob grows that blob
-- into a clump instead of adding a ball beside it, blobs stay until the shake or the photo, and each sits mostly in
-- the fur so only a low dome shows. The cat's body parts are listed once a second, not on every hit (Review-QA's note
-- on 1625: nearestPart walked the whole cat on every scrub move before the spacing check).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local FoamBuild = require(script.Parent:WaitForChild("FoamBuild"))

local FoamStick = {}

FoamStick.FLAG = "foamStick"
FoamStick.SPACING = 0.35 -- studs between blobs along a stroke
FoamStick.MAX = 40 -- blobs on one cat at once
FoamStick.LIFE = 4 -- seconds a blob stays before it shrinks away
FoamStick.SIZE = table.freeze({ 0.32, 0.5 }) -- studs across, smallest and biggest
FoamStick.SNAP = 0.08 -- studs: a hit further than this from the nearest body part is put on its surface
FoamStick.LIFT = 0.04 -- studs out from the fur, so a blob reads as on it, never inside it
local NAME = "CleanACat_Fx_FoamBlob" -- the CleanACat_Fx prefix: the wash screen counts it as a wash effect
local WHITE = Color3.fromRGB(255, 255, 255)
local BLUE = Color3.fromRGB(228, 242, 255)
local GROW = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SHRINK = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local FOLDER = "CleanACat_Fx_Foam"
local KINDS = table.freeze({ "Mud", "Tangle", "Fluff" }) -- the wash pieces (ScrubRules.pieceNumber names)

local PARTS_EVERY = 1 -- seconds a cat's body part list is kept before it is listed again

type Blobs = {
	list: { BasePart },
	last: Vector3?,
	gone: RBXScriptConnection?,
	away: RBXScriptConnection?, -- the cat left the Workspace without being destroyed
	parts: { BasePart },
	partsAt: number,
}
-- Strong keys (issue 1788 fix, Sync's Studio run on dev 2026-12-05: foamBuild clumps stayed through claws, bow and
-- photo and lay on the tub rim minutes after Next cat). This was a weak-keyed table: a cat's entry could be collected
-- while the cat still stood, so the shake and the photo found nothing to clear. Blobs that last 4 s hid it; clumps that
-- stay until the shake did not. Entries now go only through clear(), which the cat's Destroying and leaving the
-- Workspace also call, and a sweep removes any blob no cat holds.
local onCat: { [Model]: Blobs } = {}
local SWEEP_EVERY = 2 -- seconds between sweeps for blobs no cat holds
local sweeping = false

function FoamStick.on(): boolean
	return LiveFlags.isOn(FoamStick.FLAG)
end

function FoamStick.due(lastAt: Vector3?, point: Vector3): boolean
	return lastAt == nil or (point - lastAt).Magnitude >= FoamStick.SPACING
end

function FoamStick.snapped(gap: number): boolean
	return gap > FoamStick.SNAP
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

local function folder(): Folder
	local found = workspace:FindFirstChild(FOLDER)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER
	made.Parent = workspace
	return made
end

-- Whether `part` sits inside a wash piece (a Model named like Cat_Mud3) of `cat`.
local function inPiece(cat: Model, part: BasePart): boolean
	local at: Instance? = part.Parent
	while at and at ~= (cat :: Instance) do
		if at:IsA("Model") then
			for _, kind in KINDS do
				if string.match(at.Name, "_" .. kind .. "%d+$") then
					return true
				end
			end
		end
		at = at.Parent
	end
	return false
end

-- The body part nearest `point` (the blob is welded to it, so it moves with that part), the nearest point on it and
-- how far off `point` is.
-- The cat's body parts a blob may weld to: listed again once PARTS_EVERY has passed.
local function bodyParts(cat: Model, own: Blobs): { BasePart }
	local now = os.clock()
	if now - own.partsAt < PARTS_EVERY and #own.parts > 0 then
		return own.parts
	end
	local list: { BasePart } = {}
	for _, piece in cat:GetDescendants() do
		if piece:IsA("BasePart") and not inPiece(cat, piece :: BasePart) then
			table.insert(list, piece :: BasePart)
		end
	end
	own.parts = list
	own.partsAt = now
	return list
end

local function nearestPart(parts: { BasePart }, point: Vector3): (BasePart?, Vector3, number)
	local best: BasePart? = nil
	local bestAt = point
	local bestGap = math.huge
	for _, part in parts do
		if part.Parent ~= nil and part.Transparency < 1 then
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
				bestAt = part.CFrame:PointToWorldSpace(clamped)
			end
		end
	end
	return best, bestAt, bestGap
end

local function sweep()
	local holder = workspace:FindFirstChild(FOLDER)
	if holder == nil then
		sweeping = false
		return
	end
	local held: { [Instance]: boolean } = {}
	for _, own in onCat do
		for _, blob in own.list do
			held[blob] = true
		end
	end
	for _, blob in holder:GetChildren() do
		if blob:IsA("BasePart") and not blob:GetAttribute("Going") then
			local weld = blob:FindFirstChildOfClass("WeldConstraint")
			local to = if weld then weld.Part0 else nil
			if FoamBuild.stray(held[blob] == true, to ~= nil and to:IsDescendantOf(workspace)) then
				blob:Destroy()
			end
		end
	end
	if #holder:GetChildren() == 0 and next(onCat) == nil then
		sweeping = false
		return
	end
	task.delay(SWEEP_EVERY, sweep)
end

function FoamStick.add(cat: Model, point: Vector3, normal: Vector3)
	if not sweeping then
		sweeping = true
		task.delay(SWEEP_EVERY, sweep)
	end
	local blobs = onCat[cat]
	if blobs == nil then
		local fresh: Blobs = { list = {}, last = nil, gone = nil, parts = {}, partsAt = -math.huge }
		-- the cat goes home or is replaced: its foam goes with it
		fresh.gone = cat.Destroying:Connect(function()
			FoamStick.clear(cat, true)
		end)
		fresh.away = cat.AncestryChanged:Connect(function()
			if not cat:IsDescendantOf(workspace) then
				FoamStick.clear(cat, true)
			end
		end)
		blobs = fresh
		onCat[cat] = fresh
	end
	local own = blobs :: Blobs
	local anchor, onFur, gap = nearestPart(bodyParts(cat, own), point)
	if anchor == nil then
		return
	end
	if FoamStick.snapped(gap) then
		-- the ray stopped in the air in front of the cat: the blob goes on the fur, facing out the way the hit lay
		normal = point - onFur
		point = onFur
	end
	local build = LiveFlags.isOn(FoamBuild.FLAG)
	if build then
		-- (foamBuild) a hit on or near a clump feeds it; at MAX blobs any hit feeds the nearest clump
		local points: { Vector3 } = {}
		for _, b in own.list do
			table.insert(points, b.Position)
		end
		local feed = FoamBuild.mergeIndex(points, point)
		if feed == nil and #own.list >= FoamBuild.MAX then
			feed = FoamBuild.nearestIndex(points, point)
		end
		if feed then
			if FoamStick.due(own.last, point) then
				own.last = point
				local clump = own.list[feed]
				local had: number? = clump:GetAttribute("FoamSize") :: any
				local size = FoamBuild.grown(had or clump.Size.X)
				clump:SetAttribute("FoamSize", size)
				TweenService:Create(clump, GROW, { Size = Vector3.new(size, size, size) }):Play()
			end
			return
		end
	end
	if not FoamStick.due(own.last, point) then
		return
	end
	own.last = point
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
	-- half sunk into the fur, so it reads as lather on the coat; (foamBuild) its middle under the fur, a low dome
	local out = if build then FoamBuild.offset(size) else FoamStick.LIFT + size * 0.15
	blob.CFrame = CFrame.new(point + unit * out)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	weld.Part1 = blob
	weld.Parent = blob
	blob:SetAttribute("Cat", cat.Name)
	blob:SetAttribute("FoamSize", size)
	blob.Parent = folder()
	table.insert(own.list, blob)
	TweenService:Create(blob, GROW, { Size = Vector3.new(size, size, size) }):Play()
	if build then
		return -- (foamBuild) it stays until the shake or the photo clears the cat
	end
	task.delay(FoamStick.LIFE, function()
		local at = table.find(own.list, blob)
		if at then
			table.remove(own.list, at)
		end
		shrink(blob)
	end)
end

function FoamStick.each(cat: Model, fn: (any, BasePart, Vector3, number) -> ())
	local own = onCat[cat]
	if own == nil then
		return
	end
	for _, blob in own.list do
		local weld = blob:FindFirstChildOfClass("WeldConstraint")
		local to = if weld then weld.Part0 else nil
		local size: number? = blob:GetAttribute("FoamSize") :: any
		if to and size then
			fn(blob, to, to.CFrame:PointToObjectSpace(blob.Position), size)
		end
	end
end

function FoamStick.clear(cat: Model, now: boolean?)
	local own = onCat[cat]
	onCat[cat] = nil
	if own == nil then
		return
	end
	if own.gone then
		own.gone:Disconnect()
	end
	if own.away then
		own.away:Disconnect()
	end
	for _, blob in own.list do
		if now then
			blob:Destroy() -- (the photo) every blob goes this frame
		else
			shrink(blob)
		end
	end
end

return FoamStick
