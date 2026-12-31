--!strict
-- BowTable: the bow step's bows on a little side table (switch bowTable, issue 1720, BowTableRules). Derek,
-- 2026-12-04: "add a little table on the side of minigame scene with the bow on it so they can grab off that
-- instead of it floating".
--
-- ScrubController hands each shown bow button over (BowTable.hold). The table stands beside the tub and each bow
-- sits on one of its stands at scale 1 with a wider tap box and a yellow ring pulsing behind it, so it is easy to
-- find. A bow in the player's hand (BowDrag) flies home to its stand when it is let go off the cat. A button that is
-- hidden again (the bow was put on, the visit ended) is let go by itself, and the table goes with the last one, so
-- nothing has to tell this module the step is over. Client only, cosmetic: the pick is still RequestPickBow.
--
--   BowTable.on() -> boolean
--   BowTable.hold(button, index, count, tub, place) -> boolean   `tub` is the wash tub's CFrame and
--                                                      `place(button, cframe)` ScrubController's placeBow; false
--                                                      when the table's model is not in the place
--   BowTable.release()                                lets every bow go and takes the table away
--   BowTable.stand(parent, tub) -> Model?             (pickTool, issue 1752) the wash tools sit on the same table
--                                                      before the bows do: Spa/PickTool asks for it here and gives it
--                                                      back with BowTable.leave(); the table goes once neither the
--                                                      tools nor a bow use it
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local BowEasyRules = require(Shared:WaitForChild("BowEasyRules"))
local BowTableRules = require(Shared:WaitForChild("BowTableRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local BowDrag = require(script.Parent:WaitForChild("BowDrag"))
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local TapArrow = require(script.Parent:WaitForChild("TapArrow"))
local WashView = require(script.Parent:WaitForChild("WashView"))

local BowTable = {}

BowTable.FLAG = BowTableRules.FLAG
local RING_NAME = "PH_BowTableRing"
local OUTLINE_NAME = "PH_BowTableOutline"
local ARROW_NAME = "PH_BowShowArrow"
local BowRimRules = require(Shared:WaitForChild("BowRimRules"))
local BowShowRules = require(Shared:WaitForChild("BowShowRules"))
local WashTidyRules = require(Shared:WaitForChild("WashTidyRules"))
local RIM_NAME = "PH_BowRim"
local YELLOW = Color3.fromRGB(255, 214, 51)

type Held = {
	button: BasePart,
	ring: BillboardGui?,
	outline: Highlight?, -- (bowTableSeen) the bow's own edge in yellow, in the ring's place
	size: Vector3, -- the button's tap box before it sat on the table
	look: Model?, -- the bow model that was scaled, and
	was: number?, -- its scale before
	rim: Model?, -- (bowRim) the yellow copy of the bow behind it, with no Highlight
	rimParts: { BasePart }, -- its parts, whose Transparency pulses
	rimAt: CFrame, -- where it sits from the bow's pivot, centred on the bow
	rimPush: number, -- studs it sits back from the camera
	hop: number, -- (bowEasy) how high the bow is off its stand, as last set
}

local held: { Held } = {}
local tableModel: Model? = nil
local frame: RBXScriptConnection? = nil
local began = os.clock()
local lent = false -- (pickTool) Spa/PickTool has its tools on the table
local seatedTub: CFrame? = nil -- (toolTableRight) the tub the table was last seated by, to seat it again

function BowTable.on(): boolean
	return LiveFlags.isOn(BowTable.FLAG)
end

-- (switch bowTableSeen, issue 1868) Stands the table in front of the tub where the wash camera sees it
-- (BowTableRules.front), at the height it already has. False when the wash view is not up or the camera cannot see
-- the stands there: the table keeps the spot beside the tub.
local function standInFront(model: Model, tub: CFrame): boolean
	local eye = WashView.shot()
	local camera = Workspace.CurrentCamera
	local middle = model:FindFirstChild(BowTableRules.spotName(1, 1), true)
	if eye == nil or camera == nil or middle == nil or not middle:IsA("Attachment") then
		return false
	end
	local look = eye.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		return false
	end
	local forward = flat.Unit
	local right = forward:Cross(Vector3.yAxis)
	local at = (middle :: Attachment).WorldPosition
	local ahead, side = BowTableRules.front(
		eye.Position.Y - at.Y,
		math.asin(math.clamp(-look.Y, -1, 1)),
		camera.FieldOfView,
		camera.ViewportSize,
		(tub.Position - eye.Position):Dot(forward)
	)
	if ahead == nil or side == nil then
		return false
	end
	local goal = Vector3.new(eye.Position.X, at.Y, eye.Position.Z) + forward * ahead + right * side
	-- the stands' fronts face the camera, the far end turned toward the cat
	local turn = CFrame.lookAt(Vector3.zero, -forward)
		* CFrame.Angles(0, BowTableRules.FRONT_YAW, 0)
	local offset = model:GetPivot():PointToObjectSpace(at)
	model:PivotTo(CFrame.new(goal - turn:VectorToWorldSpace(offset)) * turn)
	return true
end

-- (switch toolTableRight, issue 2599) Stands the table on the screen's right of the cat, beside the tub's front half,
-- at the height it already has (BowTableRules.RIGHT_*). False when the wash view is not up: the table keeps its spot.
local function standRight(model: Model, tub: CFrame): boolean
	local eye = WashView.shot()
	local middle = model:FindFirstChild(BowTableRules.spotName(1, 1), true)
	if eye == nil or middle == nil or not middle:IsA("Attachment") then
		return false
	end
	local look = eye.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		return false
	end
	local forward = flat.Unit
	local right = forward:Cross(Vector3.yAxis)
	local at = (middle :: Attachment).WorldPosition
	local fromEye = tub.Position - eye.Position
	local ahead = fromEye:Dot(forward) - BowTableRules.RIGHT_FORWARD
	local side = fromEye:Dot(right) + BowTableRules.RIGHT_GAP
	local goal = Vector3.new(eye.Position.X, at.Y, eye.Position.Z) + forward * ahead + right * side
	-- the stands' fronts face the camera, the far end turned back toward the cat
	local turn = CFrame.lookAt(Vector3.zero, -forward)
		* CFrame.Angles(0, BowTableRules.RIGHT_YAW, 0)
	local offset = model:GetPivot():PointToObjectSpace(at)
	model:PivotTo(CFrame.new(goal - turn:VectorToWorldSpace(offset)) * turn)
	return true
end

-- Puts the table at its spot: beside the tub, (bowTableSeen) in front of it where the camera sees it, or
-- (toolTableRight) on the cat's right as the camera sees him.
local function seat(model: Model, tub: CFrame)
	model:PivotTo(tub * CFrame.new(BowTableRules.OFFSET) * CFrame.Angles(0, BowTableRules.YAW, 0))
	if LiveFlags.isOn(BowTableRules.RIGHT_FLAG) and standRight(model, tub) then
		return
	end
	if LiveFlags.isOn(BowTableRules.SEEN_FLAG) then
		standInFront(model, tub)
	end
end

-- (switch washTidy, issue 3893) The three small stands in a berry brown, so a pale bow and its yellow edge stand out:
-- they were the same cream as the table's edge.
local function tintStands(model: Model)
	if not LiveFlags.isOn(WashTidyRules.FLAG) then
		return
	end
	local spots: { Attachment } = {}
	for _, piece in model:GetDescendants() do
		if piece:IsA("Attachment") and string.match(piece.Name, "^BowSpot%d$") then
			table.insert(spots, piece :: Attachment)
		end
	end
	for _, piece in model:GetDescendants() do
		if piece:IsA("BasePart") then
			for _, spot in spots do
				local from = spot.WorldCFrame:PointToObjectSpace((piece :: BasePart).Position)
				if WashTidyRules.isStand(from) then
					(piece :: BasePart).Color = WashTidyRules.STAND
					break
				end
			end
		end
	end
end

-- The table beside the tub, made once for the buttons' folder; nil while its model is not in the place.
local function stand(parent: Instance, tub: CFrame): Model?
	local have = tableModel
	if have and have.Parent == parent then
		return have
	end
	if have then
		have:Destroy()
		tableModel = nil
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(BowTableRules.ASSET) else nil
	if asset == nil or not asset:IsA("Model") then
		return nil
	end
	local made = (asset :: Model):Clone() :: Model
	made.Name = BowTableRules.NAME
	for _, piece in made:GetDescendants() do
		if piece:IsA("BasePart") then
			local part = piece :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false -- a press goes through the table to the bow's own tap box
			part.CanTouch = false
		elseif piece:IsA("Script") or piece:IsA("LocalScript") then
			piece:Destroy()
		end
	end
	tintStands(made)
	seat(made, tub)
	seatedTub = tub
	made.Parent = parent
	tableModel = made
	return made
end

-- (toolTableRight) The wash shot came up or was framed on another cat after the table stood: it stands again by the
-- new shot, unless a bow sits on it (the bows keep the spots they were put on).
WashView.onChanged(function()
	local model, tub = tableModel, seatedTub
	if
		model
		and model.Parent
		and tub
		and #held == 0
		and LiveFlags.isOn(BowTableRules.RIGHT_FLAG)
	then
		seat(model, tub)
	end
end)

local function makeRing(button: BasePart): BillboardGui
	local old = button:FindFirstChild(RING_NAME)
	if old then
		old:Destroy()
	end
	local across = BowTableRules.BOW_SCALE * BowTableRules.RING
	local gui = Instance.new("BillboardGui")
	gui.Name = RING_NAME
	gui.Adornee = button
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(across, across)
	gui.StudsOffset = Vector3.new(0, 0, -0.5) -- behind the bow, as the camera sees it
	gui.Active = false
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromScale(0.9, 0.9)
	ring.BackgroundColor3 = YELLOW
	ring.BackgroundTransparency = 0.8
	ring.Active = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = YELLOW
	stroke.Thickness = 3
	stroke.Parent = ring
	ring.Parent = gui
	gui.Parent = button
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Hints")).mark(gui) -- (hintsToggle) off with Hints off
	return gui
end

-- (bowTableSeen) The bow's own edge in yellow: an outline with no fill, on the bow model the button shows.
local function makeOutline(look: Model): Highlight
	local old = look:FindFirstChild(OUTLINE_NAME)
	if old then
		old:Destroy()
	end
	local light = Instance.new("Highlight")
	light.Name = OUTLINE_NAME
	light.FillTransparency = 1
	light.OutlineColor = YELLOW
	light.OutlineTransparency = 0
	light.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	light.Adornee = look
	light.Parent = look
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Hints")).mark(light) -- (hintsToggle) off with Hints off
	-- (switch bowShow, issue 3326) the bow to grab is the bold one: a soft yellow fill in its outline and an arrow
	-- bobbing over it, until it is picked up (step() draws both from BowShowRules.bow)
	local oldArrow = look:FindFirstChild(ARROW_NAME)
	if oldArrow then
		oldArrow:Destroy()
	end
	if LiveFlags.isOn(BowShowRules.FLAG) then
		light.FillColor = YELLOW
		local _, size = look:GetBoundingBox()
		-- (bowPoint, issue 3736) a bigger arrow, higher over the bow, clear of the show-how finger's ring
		local point = LiveFlags.isOn(BowRimRules.POINT_FLAG)
		local lift = size.Y / 2 + 0.15 + (if point then BowRimRules.POINT_LIFT else 0)
		local arrow = TapArrow.make(
			if point then BowRimRules.POINT_ARROW_PX else BowShowRules.ARROW_PX,
			look,
			lift,
			ArrowGateRules.during(function(): boolean
				return look.Parent ~= nil -- the bow is still there to pick up
			end)
		)
		arrow.Name = ARROW_NAME
		arrow:SetAttribute("Lift", lift)
		arrow.Parent = look
		require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Hints")).mark(arrow)
	end
	return light
end

-- (switch bowRim, issue 3499) The bow's rim with no Highlight: a plain yellow copy of the bow's own shape,
-- BowRimRules.SCALE times its size and centred on it; step() keeps it just behind the bow from the camera, so only its
-- edge shows round the bow. Nothing in it can be touched, hit by a tap or cast a shadow.
local function makeRim(item: Held, look: Model)
	local wasArchivable = look.Archivable
	look.Archivable = true
	local rim = look:Clone() :: Model
	look.Archivable = wasArchivable
	rim.Name = RIM_NAME
	local parts: { BasePart } = {}
	local extra: { Instance } = {}
	for _, piece in rim:GetDescendants() do
		if piece:IsA("BasePart") then
			local part = piece :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Massless = true
			part.Material = Enum.Material.SmoothPlastic
			part.Color = BowRimRules.COLOR
			part.Transparency = BowRimRules.SOLID
			if part:IsA("MeshPart") then
				(part :: MeshPart).TextureID = ""
			end
			table.insert(parts, part)
		elseif piece:IsA("SpecialMesh") then
			local mesh = piece :: SpecialMesh
			mesh.TextureId = ""
			mesh.VertexColor = Vector3.one
		elseif not (piece:IsA("DataModelMesh") or piece:IsA("Model") or piece:IsA("Folder")) then
			table.insert(extra, piece) -- the bow's outline, arrow, welds, attachments, decals and anything else
		end
	end
	-- destroyed after the walk; Models and Folders stay, so a Golden bow's gem or a Royal bow's fan keeps its parts
	for _, piece in extra do
		if piece.Parent then
			piece:Destroy()
		end
	end
	if #parts == 0 then
		rim:Destroy()
		return
	end
	rim:ScaleTo(look:GetScale() * BowRimRules.SCALE)
	local box, size = look:GetBoundingBox()
	rim:PivotTo(look:GetPivot())
	local rimBox = rim:GetBoundingBox()
	rim:PivotTo(rim:GetPivot() + (box.Position - rimBox.Position))
	item.rimAt = look:GetPivot():ToObjectSpace(rim:GetPivot())
	item.rimPush = BowRimRules.push(math.max(size.X, size.Y, size.Z))
	item.rimParts = parts
	item.rim = rim
	rim.Parent = Workspace
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Hints")).mark(rim) -- (hintsToggle) off with Hints off
end

-- (bowRim) Keeps the rim on its bow, pushed back from the camera, and pulses it; gone while a bow is in the hand.
local function rimStep(item: Held, t: number, still: boolean)
	local rim = item.rim
	local look = item.look
	if rim == nil or look == nil or look.Parent == nil then
		return
	end
	local held = BowDrag.active()
	local clear = BowRimRules.look(t, held, still)
	for _, part in item.rimParts do
		part.Transparency = clear
	end
	if held then
		return
	end
	local at = look:GetPivot() * item.rimAt
	local camera = Workspace.CurrentCamera
	if camera then
		local away = at.Position - camera.CFrame.Position
		if away.Magnitude > 0.01 then
			at += away.Unit * item.rimPush
		end
	end
	rim:PivotTo(at)
end

local function drop(item: Held)
	local rim = item.rim
	if rim and rim.Parent then
		rim:Destroy()
	end
	item.rim = nil
	local ring = item.ring
	if ring and ring.Parent then
		ring:Destroy()
	end
	local outline = item.outline
	if outline and outline.Parent then
		outline:Destroy()
	end
	if item.button.Parent then
		item.button.Size = item.size
	end
	local look = item.look
	-- (switch tapArrow, issue 3918) the arrow hangs on the bow, not on its outline, so it stayed over the tub when the
	-- step ended with no drag
	local arrow = if look then look:FindFirstChild(ARROW_NAME) else nil
	if arrow and LiveFlags.isOn(TapArrow.FLAG) then
		arrow:Destroy()
	end
	if look and look.Parent and item.was then
		look:ScaleTo(item.was :: number)
	end
end

local function clear()
	if frame then
		frame:Disconnect()
		frame = nil
	end
	if lent then
		return -- (pickTool) the tools still stand on it
	end
	local model = tableModel
	tableModel = nil
	if model then
		model:Destroy()
	end
end

local function step()
	for at = #held, 1, -1 do
		local item = held[at]
		-- hidden again (ScrubController's show sets CanQuery), or gone: the step is over for this bow
		if item.button.Parent == nil or not item.button.CanQuery or not BowTable.on() then
			drop(item)
			table.remove(held, at)
		end
	end
	if #held == 0 then
		clear()
		return
	end
	local still = Comfort.reducedMotion()
	local size = BowTableRules.pulse(os.clock() - began, still)
	local dim = BowTableRules.outline(os.clock() - began, still)
	local hop = if LiveFlags.isOn(BowEasyRules.FLAG)
		then BowEasyRules.hop(os.clock() - began, still) * BowEasyRules.BOW_HOP
		else 0
	for _, item in held do
		local bow = item.look
		if bow and bow.Parent and not BowDrag.active() and hop ~= item.hop then
			-- (bowEasy, issue 5397) only the bow hops: its tap box and the way home stay on the stand
			item.hop = hop
			bow:PivotTo(item.button.CFrame + Vector3.new(0, hop, 0))
		end
		rimStep(item, os.clock() - began, still)
		local gui = item.ring
		if gui then
			gui.Enabled = not BowDrag.active() -- a bow is in the player's hand: nothing pulses under it
			local ring = gui:FindFirstChild("Ring")
			if ring and ring:IsA("Frame") then
				(ring :: Frame).Size = UDim2.fromScale(size, size)
			end
		end
		local outline = item.outline
		if outline then
			outline.Enabled = not BowDrag.active() and item.rim == nil -- (bowRim) the rim stands in for it
			outline.OutlineTransparency = dim
			local found = if outline.Parent then outline.Parent:FindFirstChild(ARROW_NAME) else nil
			local arrow: BillboardGui? = if found and found:IsA("BillboardGui")
				then found :: BillboardGui
				else nil
			if LiveFlags.isOn(BowShowRules.FLAG) then
				-- (bowShow) bold until the bow is in the hand, then the spot on the cat takes over (Spa/BowGuide)
				local wave = BowShowRules.wave(os.clock() - began, still)
				local look = BowShowRules.bow(BowDrag.active(), wave)
				-- (washTidy) a light glow: at bowShow's strength it washed a mint or pink bow out to pale yellow
				outline.FillTransparency = if LiveFlags.isOn(WashTidyRules.FLAG)
					then WashTidyRules.glow(look.fill)
					else look.fill
				outline.OutlineTransparency = look.edge
				if arrow then
					local lift = arrow:GetAttribute("Lift")
					arrow.Enabled = look.mark and TapArrow.mayShow(arrow)
					arrow.StudsOffsetWorldSpace = Vector3.new(
						0,
						(if type(lift) == "number" then lift else 0.5)
							+ BowShowRules.ARROW_BOB * wave,
						0
					)
				end
			elseif arrow then
				arrow.Enabled = false -- switched off mid-step
			end
		end
	end
end

function BowTable.hold(
	button: BasePart,
	index: number,
	count: number,
	tub: CFrame,
	place: (BasePart, CFrame) -> ()
): boolean
	for at = #held, 1, -1 do
		if held[at].button == button then
			drop(held[at])
			table.remove(held, at)
		end
	end
	local parent = button.Parent
	local model = if parent then stand(parent, tub) else nil
	local spot = if model
		then model:FindFirstChild(BowTableRules.spotName(index, count), true)
		else nil
	if spot == nil or not spot:IsA("Attachment") then
		return false -- no table in the place: the bow stays where ScrubController put it
	end
	if model and #held == 0 and not lent then
		seat(model, tub) -- the bows arrive: the table stands where the camera rests now
		seatedTub = tub
	end
	local item: Held = {
		button = button,
		ring = nil,
		outline = nil,
		size = button.Size,
		look = nil,
		was = nil,
		rim = nil,
		rimParts = {},
		rimAt = CFrame.identity,
		rimPush = 0,
		hop = 0,
	}
	local look = button:FindFirstChild(BowDrag.LOOK_NAME)
	local wide = BowTableRules.TAP_WIDTH
	local calm = LiveFlags.isOn("calmTips") -- (calmTips, issue 5341) no rim, outline, arrow or ring
	if look and look:IsA("Model") then
		local bow = look :: Model
		item.look = bow
		item.was = bow:GetScale()
		bow:ScaleTo(BowTableRules.BOW_SCALE)
		if LiveFlags.isOn(WashTidyRules.FLAG) then
			local _, size = bow:GetBoundingBox()
			local scale = WashTidyRules.bowScale(count, size.X) -- (washTidy) easy to see with room beside it
			bow:ScaleTo(BowTableRules.BOW_SCALE * scale)
			wide = math.max(wide, size.X * scale)
		end
		-- (bowPoint, issue 3736) no rim: it showed as a blob beside the bow; the bow's own Highlight shows instead
		if
			not calm
			and LiveFlags.isOn(BowRimRules.FLAG)
			and not LiveFlags.isOn(BowRimRules.POINT_FLAG)
		then
			makeRim(item, bow) -- (bowRim) before the outline and arrow are added, so the copy carries neither
		end
		if not calm and LiveFlags.isOn(BowTableRules.SEEN_FLAG) then
			item.outline = makeOutline(bow) -- (bowTableSeen) the bow's edge, not a filled ring
		end
	end
	if item.outline == nil and not calm then
		item.ring = makeRing(button)
	end
	button.Size = Vector3.new(wide, BowTableRules.TAP_HEIGHT, button.Size.Z)
	local at = (spot :: Attachment).WorldCFrame
	place(button, at)
	local bow = item.look
	if bow and LiveFlags.isOn(BowTableRules.SEAT_FLAG) then
		-- (bowSeat) the bow rests on its stand, not with its middle on the spot
		local box, size = bow:GetBoundingBox()
		local bottom = at.Position.Y - (box.Position.Y - size.Y / 2)
		place(button, at * CFrame.new(0, -BowTableRules.seatDrop(bottom), 0))
	end
	table.insert(held, item)
	if frame == nil then
		frame = RunService.RenderStepped:Connect(step)
	end
	return true
end

function BowTable.release()
	for _, item in held do
		drop(item)
	end
	held = {}
	clear()
end

-- (pickTool) The table beside the tub under `parent`, for the wash tools; nil while its model is not in the place.
function BowTable.stand(parent: Instance, tub: CFrame): Model?
	local model = stand(parent, tub)
	lent = model ~= nil
	return model
end

-- (pickTool) The tools are off the table: it goes unless a bow sits on it.
function BowTable.leave()
	lent = false
	if #held == 0 then
		clear()
	end
end

return BowTable
