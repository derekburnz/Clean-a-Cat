--!strict
-- StandRing: the glowing ring on the ground in front of a town stand (WalkUpRules, WalkUpController; issue 2320; the
-- advent board's ring of issue 2376 moved here so every stand draws the same one). A rim of neon pieces in the
-- stand's colour, a faint floor and the stand's picture lying in the middle, its top toward the stand so it reads for
-- a player walking up. Made on this device only and never collides or is hit by clicks.
--
--   StandRing.place(model, radius, anchors)  the ring's middle (flat, on the stand's ground) in front of the first of
--                                            `anchors` the model has, touching it, plus the studs from the model's
--                                            pivot to that front; nil when the model has none of them
--   StandRing.draw(model, middle, radius, colour, icon)   draws it once, again when the size or place changed
--   StandRing.clear(model)                   takes it away
--   StandRing.hideOwn(model, hide)           hides (or shows again) a ring the model was built with (the Codes stand's
--                                            and the mailbox's small circles), so one ring shows
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))

local StandRing = {}

StandRing.NAME = "WalkUpRing"
local SEGMENTS = 28 -- the rim's pieces
local RIM_STUDS = 0.45 -- the rim's width
local ICON_SHARE = 0.42 -- the picture's width, of the ring's
local KEY_ATTRIBUTE = "RingKey"
local HIDDEN_ATTRIBUTE = "WalkUpHidden" -- on a model's own ring part: its transparency before it was hidden
-- name endings of the ring parts Model-Agent built into some stands (codes_stand.py, feedback_stand.py)
local OWN_RING_ENDINGS = { "_CodesCircle", "_WalkCircle", "_Ring_Glow", "_RingIcon_Decor" }

local function flatFront(model: Model): Vector3
	local look = model:GetPivot().LookVector
	local front = Vector3.new(look.X, 0, look.Z)
	return if front.Magnitude > 1e-3 then front.Unit else Vector3.new(0, 0, -1)
end

function StandRing.place(model: Model, radius: number, anchors: { string }): (Vector3?, number)
	local pivot = model:GetPivot()
	for _, name in anchors do
		local anchor = model:FindFirstChild(name, true)
		if anchor and anchor:IsA("Attachment") then
			local at = (anchor :: Attachment).WorldPosition
			local front = flatFront(model)
			local near = Vector3.new(at.X, pivot.Position.Y, at.Z)
			local offset = Vector3.new(at.X - pivot.Position.X, 0, at.Z - pivot.Position.Z)
				:Dot(front)
			return near + front * radius, math.max(offset, 0)
		end
	end
	return nil, 0
end

local function localPart(name: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

function StandRing.draw(model: Model, middle: Vector3, radius: number, colour: Color3, icon: string)
	local key = string.format("%.2f:%.2f:%.2f:%.2f:%s", middle.X, middle.Y, middle.Z, radius, icon)
	local old = model:FindFirstChild(StandRing.NAME)
	if old and old:GetAttribute(KEY_ATTRIBUTE) == key then
		return
	end
	if old then
		old:Destroy()
	end
	local ring = Instance.new("Model")
	ring.Name = StandRing.NAME
	ring:SetAttribute(KEY_ATTRIBUTE, key)
	local floor = localPart("Floor", ring)
	floor.Shape = Enum.PartType.Cylinder
	floor.Material = Enum.Material.SmoothPlastic
	floor.Color = colour
	floor.Transparency = 0.75
	floor.Size = Vector3.new(0.06, radius * 2, radius * 2)
	floor.CFrame = CFrame.new(middle + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	local chord = 2 * math.pi * radius / SEGMENTS + 0.1
	for k = 1, SEGMENTS do
		local angle = (k - 0.5) * 2 * math.pi / SEGMENTS
		local rim = localPart("Rim", ring)
		rim.Material = Enum.Material.Neon
		rim.Color = colour
		rim.Size = Vector3.new(RIM_STUDS, 0.12, chord)
		rim.CFrame = CFrame.new(middle + Vector3.new(0, 0.07, 0))
			* CFrame.Angles(0, angle, 0)
			* CFrame.new(radius - RIM_STUDS / 2, 0, 0)
	end
	local side = radius * 2 * ICON_SHARE
	local plate = localPart("Picture", ring)
	plate.Transparency = 1
	plate.Size = Vector3.new(side, 0.05, side)
	-- (ui CONTEXT, SurfaceGui axes) on a Top face the canvas's up is the part's -X, so a quarter turn puts it toward
	-- the stand
	plate.CFrame = CFrame.new(middle + Vector3.new(0, 0.1, 0))
		* model:GetPivot().Rotation
		* CFrame.Angles(0, math.pi / 2, 0)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.CanvasSize = Vector2.new(256, 256)
	gui.LightInfluence = 0
	gui.Parent = plate
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = gui
	Icons.draw(icon, holder)
	ring.Parent = model
end

function StandRing.clear(model: Model?)
	local ring = if model then model:FindFirstChild(StandRing.NAME) else nil
	if ring then
		ring:Destroy()
	end
end

local function ownRingPart(item: Instance): boolean
	if not item:IsA("BasePart") then
		return false
	end
	for _, ending in OWN_RING_ENDINGS do
		if string.sub(item.Name, -#ending) == ending then
			return true
		end
	end
	return false
end

function StandRing.hideOwn(model: Model, hide: boolean)
	for _, item in model:GetDescendants() do
		if not ownRingPart(item) then
			continue
		end
		local part = item :: BasePart
		local was = part:GetAttribute(HIDDEN_ATTRIBUTE)
		if hide and was == nil then
			part:SetAttribute(HIDDEN_ATTRIBUTE, part.Transparency)
			part.Transparency = 1
		elseif not hide and type(was) == "number" then
			part.Transparency = was
			part:SetAttribute(HIDDEN_ATTRIBUTE, nil)
		end
	end
end

return StandRing
