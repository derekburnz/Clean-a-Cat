--!strict
-- HiddenMarkController (switch hiddenMarks, issue 3094): once the cat's mud is scrubbed off, the server says whether
-- this wash hid the cat's mark (the player attribute HiddenMarkRules.ATTRIBUTE, set only after the scrub, cleared for
-- the next cat). This draws the mark where the mud was, with a small pop and "Hidden mark!". It only shows: the
-- server rolled the mark and stamps it in the Cat Index when the wash is paid, and nothing here fires a remote.
-- (issue 3103) The mark is one of the model area's coat decals (CleanACat_Decal_HiddenMark_<Mark>, DECALS below) on a
-- see-through plate laid on the fur where the mud was, in the body piece's own Model so it turns with the cat and its
-- head. The plate stands PROUD studs off the fur, so the decal never shares a plane with the coat (no flicker), and it
-- is sized and slid to stay inside the face it lies on (no corner hanging in the air). Until a decal has its id, or
-- when no fur is found under the spot, the mark is the HUD icon on a billboard as before.
-- (switch markPop, issue 3390; Derek, 2026-12-16: "random text showing up behind the tub that I can see slip in") The
-- words were on that billboard, in the world on the cat and not on top, so the tub and the foam hid most of them.
-- With the switch the billboard keeps no words (and is not made at all when the decal lies on the coat); the words
-- pop once on the screen over the cat (Effects/WashPops.cheer), after the step's own done word.
-- (switch heartGone, issue 3675; Derek on dev, 2026-12-20: "random heart on cats faces when washing") The mark lay
-- where the first mud patch was, often the face. With the switch it lies on the cat's flank toward the camera (flank
-- below), a hit on the head or a hat does not count, and no floating icon is drawn when it cannot lie on the body.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HiddenMarkRules = require(Shared:WaitForChild("HiddenMarkRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local HiddenMarkController = {}

local GUI_NAME = "CleanACat_HiddenMark"
local PLATE_NAME = "CleanACat_HiddenMarkDecal"
local SIZE = 1.6 -- studs across the mark
local POP = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- The coat decals (group owned uploads of assets/clean-a-cat/ui/decals, issue 3103). An empty id keeps the icon.
local DECALS: { [string]: string } = {
	Heart = "rbxassetid://71227641615193",
	Star = "rbxassetid://70769796535225",
	Paw = "rbxassetid://136787663266632",
	Leaf = "rbxassetid://81373784880007",
}
local PROUD = 0.04 -- studs between the fur and the decal's face
local THIN = 0.02 -- the plate's thickness
local FILL = 0.7 -- the mark's share of the face's short side
local REACH = 4 -- studs out from the spot the ray starts

local scrub: any = nil
local shown: BillboardGui? = nil
local plate: BasePart? = nil

-- The part of `model` nearest `spot`, so the mark rides on the cat.
local function nearestPart(model: Model, spot: Vector3): BasePart?
	local best: BasePart? = nil
	local bestDistance = math.huge
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			local distance = (part.Position - spot).Magnitude
			if part.Transparency < 1 and distance < bestDistance then
				best, bestDistance = part, distance
			end
		end
	end
	return best
end

local function clear()
	local old = shown
	shown = nil
	if old then
		old:Destroy()
	end
	local oldPlate = plate
	plate = nil
	if oldPlate then
		oldPlate:Destroy()
	end
end

-- The face of `part` whose outward normal is nearest `normal`, as its two side lengths (along the part's own axes)
-- and those axes in world space.
local function faceOf(part: BasePart, normal: Vector3): (Vector3, Vector3, number, number)
	local cf = part.CFrame
	local axes = { cf.RightVector, cf.UpVector, cf.LookVector }
	local sizes = { part.Size.X, part.Size.Y, part.Size.Z }
	local best, bestDot = 1, -1
	for i, axis in axes do
		local d = math.abs(axis:Dot(normal))
		if d > bestDot then
			best, bestDot = i, d
		end
	end
	local a = if best == 1 then 2 else 1
	local b = if best == 3 then 2 else 3
	return axes[a], axes[b], sizes[a], sizes[b]
end

-- (heartGone) Whether `part` is on the cat's head or a hat: a Model named like "<Cat>_Head" or "<Cat>_Prop" above it.
local function onHeadOrHat(part: BasePart, model: Model): boolean
	local at: Instance? = part.Parent
	while at ~= nil and at ~= (model :: Instance) do
		if
			at:IsA("Model")
			and (string.match(at.Name, "_Head$") or string.match(at.Name, "_Prop%d*$"))
		then
			return true
		end
		at = at.Parent
	end
	return false
end

-- (heartGone) A spot on the side of the cat's biggest body block that faces the camera, and the way out of the fur
-- there; nil when the cat has no body block.
local function flank(model: Model): (Vector3?, Vector3?)
	local body: BasePart? = nil
	local most = 0
	for _, item in model:GetChildren() do
		if item:IsA("BasePart") and string.match(item.Name, "_Body$") then
			local part = item :: BasePart
			local volume = part.Size.X * part.Size.Y * part.Size.Z
			if volume > most then
				body, most = part, volume
			end
		end
	end
	if body == nil then
		return nil, nil
	end
	local side = model:GetPivot().RightVector
	local camera = workspace.CurrentCamera
	if camera ~= nil and side:Dot(camera.CFrame.Position - body.Position) < 0 then
		side = -side
	end
	local cf = body.CFrame
	local half = (
		math.abs(cf.RightVector:Dot(side)) * body.Size.X
		+ math.abs(cf.UpVector:Dot(side)) * body.Size.Y
		+ math.abs(cf.LookVector:Dot(side)) * body.Size.Z
	) / 2
	return body.Position + side * half, side
end

-- Lays decal `id` on the fur of `model` nearest `spot`: a ray from outside the cat, through the spot, toward his
-- middle finds the fur (mud and other hidden pieces do not catch rays). Returns false when no fur is found.
-- `way` (heartGone) is the way out of the fur at the spot; a hit on the head or a hat then does not count.
local function lay(model: Model, spot: Vector3, id: string, way: Vector3?): boolean
	local centre = model:GetBoundingBox().Position
	local out = if way ~= nil then way else spot - centre
	out = if out.Magnitude > 1e-3 then out.Unit else Vector3.yAxis
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	local hit = workspace:Raycast(spot + out * REACH, -out * (REACH * 2), params)
	if hit == nil or not hit.Instance:IsA("BasePart") then
		return false
	end
	local part = hit.Instance :: BasePart
	local holder = part:FindFirstAncestorWhichIsA("Model") :: Model?
	if holder == nil or not (holder == model or holder:IsDescendantOf(model)) then
		return false
	end
	if way ~= nil and onHeadOrHat(part, model) then
		return false
	end
	local normal = hit.Normal
	local u, v, su, sv = faceOf(part, normal)
	local size = math.min(SIZE, math.min(su, sv) * FILL)
	-- slide the middle so the whole mark lies on this face
	local local0 = hit.Position - part.Position
	local du = math.clamp(local0:Dot(u), -(su - size) / 2, (su - size) / 2)
	local dv = math.clamp(local0:Dot(v), -(sv - size) / 2, (sv - size) / 2)
	local onFace = part.Position + u * du + v * dv + normal * (local0:Dot(normal))
	local up = if math.abs(normal.Y) > 0.9 then model:GetPivot().LookVector else Vector3.yAxis
	local at = onFace + normal * (PROUD - THIN / 2)
	local p = Instance.new("Part")
	p.Name = PLATE_NAME
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Transparency = 1
	p.Size = Vector3.new(size, size, THIN)
	p.CFrame = CFrame.lookAt(at, at + normal, up) -- the Front face looks out of the fur
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Front
	decal.Texture = id
	decal.Parent = p
	p.Parent = holder -- turns with the body piece (the head Model for a mark on the face)
	plate = p
	-- the pop: the plate grows from small about its middle
	local full = p.Size
	local cf = p.CFrame
	p.Size = Vector3.new(full.X * 0.2, full.Y * 0.2, THIN)
	p.CFrame = cf
	TweenService:Create(p, POP, { Size = full }):Play()
	return true
end

local function draw(mark: string)
	clear()
	if scrub == nil then
		return
	end
	local model, spot = scrub.markSpot()
	if model == nil or spot == nil then
		return
	end
	local part = nearestPart(model, spot)
	if part == nil then
		return
	end
	local laid = false
	-- (heartGone) the mark goes on the flank, never the face
	local gone = LiveFlags.isOn(HiddenMarkRules.GONE_FLAG)
	-- (issue 3437) the mark's name is HeartFilled (HiddenMarkRules.MARKS); the decal table is keyed by its words (Heart), so the heart never found its decal
	local id = DECALS[HiddenMarkRules.words(mark)]
	if id ~= nil and id ~= "" then
		-- measured with the cat as built, as BowFit puts on a bow: a part added to a posed joint keeps that pose
		local BowFit = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BowFit"))
		local mud: Vector3 = spot
		BowFit.atRest(model, function()
			local at: Vector3 = mud
			local way: Vector3? = nil
			if gone then
				local side, out = flank(model)
				if side ~= nil and out ~= nil then
					at, way = side, out
				end
			end
			local ok, result = pcall(lay, model, at, id, way)
			laid = ok and result == true
		end)
	end
	local pop = LiveFlags.isOn(HiddenMarkRules.SAY_FLAG)
	if pop then
		local cat: Model = model
		-- (markPop) the words on the screen, over the cat, once the step's done word has gone
		task.delay(HiddenMarkRules.SAY_DELAY, function()
			local now = Players.LocalPlayer:GetAttribute(HiddenMarkRules.ATTRIBUTE)
			if not HiddenMarkRules.popDue(true, mark, now) or not cat:IsDescendantOf(workspace) then
				return
			end
			local WashPops = require(
				script.Parent.Parent:WaitForChild("Effects"):WaitForChild("WashPops")
			) :: any
			local box, size = cat:GetBoundingBox()
			WashPops.cheer(
				HiddenMarkRules.SAY,
				box.Position + Vector3.new(0, size.Y * 0.5, 0),
				"done"
			)
		end)
		if laid then
			return -- the mark is on the coat and the words are on the screen: nothing hangs in the world
		end
	end
	if gone and not laid then
		return -- (heartGone) no floating icon over the cat: the mark shows on the coat or not at all
	end
	local Icons =
		require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
	local gui = Instance.new("BillboardGui")
	gui.Name = GUI_NAME
	gui.Adornee = part
	gui.Size = UDim2.fromScale(SIZE, SIZE * 1.4)
	gui.StudsOffsetWorldSpace = spot - part.Position
	gui.LightInfluence = 0
	gui.MaxDistance = 60
	gui.ResetOnSpawn = false
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = gui
	local iconBox = Instance.new("Frame")
	iconBox.Name = "Mark"
	iconBox.BackgroundTransparency = 1
	iconBox.Size = UDim2.fromScale(1, 1 / 1.4)
	iconBox.Parent = gui
	if laid then
		-- the mark is on the coat: the billboard keeps only the words, a little over the spot
		gui.StudsOffsetWorldSpace += Vector3.new(0, SIZE * 0.6, 0)
		iconBox.Visible = false
	else
		Icons.draw(mark, iconBox)
	end
	if not HiddenMarkRules.worldWords(pop) then
		gui.Parent = model -- goes with the cat when it leaves the tub
		shown = gui
		TweenService:Create(scale, POP, { Scale = 1 }):Play()
		return
	end
	local say = Instance.new("TextLabel")
	say.Name = "Say"
	say.BackgroundTransparency = 1
	say.AnchorPoint = Vector2.new(0.5, 1)
	say.Position = UDim2.fromScale(0.5, 1)
	say.Size = UDim2.fromScale(2.4, 0.4 / 1.4)
	say.Font = Enum.Font.FredokaOne
	say.TextScaled = true
	say.TextColor3 = Color3.new(1, 1, 1)
	local ink = Instance.new("UIStroke") -- the outline on the words, so no letter holes
	ink.Color = Color3.fromHex("45226B")
	ink.Thickness = 2
	ink.Parent = say
	say.Text = HiddenMarkRules.SAY
	say.Parent = gui
	gui.Parent = model -- goes with the cat when it leaves the tub
	shown = gui
	TweenService:Create(scale, POP, { Scale = 1 }):Play()
	-- the words fade after a moment; the mark stays on the cat for the rest of the wash
	task.delay(2.5, function()
		if say.Parent then
			TweenService:Create(say, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			TweenService:Create(ink, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		end
	end)
end

local function update()
	local value = Players.LocalPlayer:GetAttribute(HiddenMarkRules.ATTRIBUTE)
	if
		type(value) == "string"
		and table.find(HiddenMarkRules.MARKS, value) ~= nil
		and LiveFlags.isOn(HiddenMarkRules.FLAG)
	then
		draw(value)
	else
		clear()
	end
end

function HiddenMarkController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
end

function HiddenMarkController.Start()
	Players.LocalPlayer:GetAttributeChangedSignal(HiddenMarkRules.ATTRIBUTE):Connect(update)
	update()
end

return HiddenMarkController
