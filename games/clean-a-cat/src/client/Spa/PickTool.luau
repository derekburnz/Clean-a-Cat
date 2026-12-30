--!strict
-- PickTool: at each hand step of a wash the player taps that step's tool to pick it up (switch pickTool, issue 1752,
-- PickToolRules; Design-Agent's spec on the issue). Derek, 2026-12-04: "when switching between cleaning minigame
-- points its not obvious what your holding maybe with the table make them click to pickup proper equipment and then
-- do the activity that way they know what step it is".
--
-- This wash's tools (the real models, at most three) sit on the side table beside the tub, on the stands the bows
-- take later (Spa/BowTable lends the table). While a step's tool waits it glows gold and bobs once and the others are
-- dimmer; a tap on it takes it off the table into the hand, a tap on another wiggles that one and brightens the glow.
-- A paw points at it after a few seconds, never picking it. Where the table's tools are off the screen, behind
-- something or too small to tap, the same tools show as a row at the bottom of the screen instead (UI/HUD/ToolRow,
-- through rowChanged). A gamepad's trigger takes the glowing tool: its point is the middle of the screen, on the cat.
--
-- ScrubController owns the wash: it says what the wash is at (watch), asks whether a step's tool can be shown at all
-- (offers) before it holds the cat's input for it, and hands over each press while one waits (press). Client only;
-- the one thing sent is ScrubController's ReportToolPick, for the wash clock.
--
--   PickTool.watch(source, handlers)   source() is the wash now (nil: no hand step near); handlers.began(step) when a
--                                      step's tool starts to wait, handlers.picked(step) when it is picked,
--                                      handlers.sync() whenever offers() may answer differently
--   PickTool.offers(step) -> boolean   this step's tool is on show somewhere the player can take it. False when the
--                                      module could not draw it, so a fault here never holds a wash up
--   PickTool.press(input, ray)         a press while a tool waits: on the right tool picks it, on another wiggles it
--   PickTool.pressRow(index)           the same from the row's tile `index`
--   PickTool.rowWired()                the HUD listens to rowChanged: the row can stand in for the table
--   PickTool.rowChanged                fires (row?) as the row at the bottom should change; nil hides it
--   PickTool.rowWiggled                fires (index) when the row's tile `index` was the wrong one
--   PickTool.waitingChanged            fires (waiting) as a tool starts or stops waiting, for the show-how hint
--   PickTool.picked, PickTool.wrong    fire (step) on a pick and on a wrong tap, for effects and sound
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowTableRules = require(Shared:WaitForChild("BowTableRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PawLess = require(Shared:WaitForChild("PawLess"))
local PickToolRules = require(Shared:WaitForChild("PickToolRules"))
local ShampooOnRules = require(Shared:WaitForChild("ShampooOnRules"))
local Signal = require(Shared:WaitForChild("Signal"))

local BowTable = require(script.Parent:WaitForChild("BowTable"))
local CameraMode = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("CameraMode"))
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local PadCursor = require(script.Parent:WaitForChild("PadCursor"))

local PickTool = {}

-- (shampooOn, issue 5159) Bubble Shampoo is on: the lather's picture is its tub
local function shampoo(): boolean
	return ShampooOnRules.wears(Players.LocalPlayer)
end

PickTool.FLAG = PickToolRules.FLAG
-- (switch toolAuto, issue 1999; Derek, 2026-12-07: "certain things like the trimming claws should auto equip the
-- proper tool don't make them select tools from the bottom of screen also thats just adding too much friction")
-- Every hand step has one tool, so there is never a real choice: with this switch each step's tool leaves the table
-- for the hand by itself the moment its step starts. The tools still sit on the table and the step's one still pops,
-- so what is in the hand is plain; nothing waits for a tap, no paw points and no row shows at the bottom.
local AUTO_FLAG = "toolAuto"

-- The wash as ScrubController sees it. The one table is filled in again each frame, never kept.
export type State = {
	folder: Instance, -- the visit's folder: the table and the tools go under it
	tub: CFrame,
	hand: boolean, -- hand steps are under way or still to come: the tools are out (false at the bow step)
	step: string?, -- the hand step now (a PickToolRules.STEPS name)
	picked: boolean, -- its tool is in the hand
	quiet: boolean, -- the player stepped out of the wash view: nothing waits, glows or takes a press
	steps: { string }, -- this wash's hand steps in order
	models: { [string]: string }, -- each step's tool model in ReplicatedStorage.Assets
	teach: boolean, -- Suds's wash: the first tool has the paw from the start
}
export type Handlers = {
	began: (step: string) -> (),
	picked: (step: string) -> (),
	sync: () -> (),
}

PickTool.rowChanged = Signal.new() :: Signal.Signal<PickToolRules.Row?>
PickTool.rowWiggled = Signal.new() :: Signal.Signal<number>
PickTool.waitingChanged = Signal.new() :: Signal.Signal<boolean>
PickTool.picked = Signal.new() :: Signal.Signal<string>
PickTool.wrong = Signal.new() :: Signal.Signal<string>

local BOX_NAME = "PH_ToolPick"
local LOOK_NAME = "Look"
local STEP_ATTRIBUTE = "PickStep"
local GOLD = Color3.fromRGB(255, 201, 77) -- the game's gold (Kit.GOLD)
local RING = 1.5 -- the glow behind a tool, in tool sizes across
local PAW = 1.1 -- studs: the paw under the tool
local PAW_DROP = 0.95 -- studs under the tool's middle
local PAW_BOB = 0.12 -- studs it bobs
local PROBE_EVERY = 0.25 -- seconds between looks for something standing in front of a tool
local ALIVE = 0.5 -- seconds: offers() only trusts a frame this fresh
local TOP = CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi, 0) -- a lying tool's top to the camera

type Tool = {
	step: string,
	box: BasePart, -- the tap box, facing the camera
	spot: Attachment, -- its stand's spot (read each frame: toolTableRight may stand the table again)
	lift: Vector3, -- (bowSeat) from the spot to the tool's middle, so it rests on the stand
	look: Model?, -- the tool's model inside the box
	centre: Vector3, -- the model's middle from its pivot
	face: CFrame,
	parts: { [BasePart]: number }, -- each part's own transparency
	ring: BillboardGui,
	glow: Frame,
	edge: UIStroke,
	paw: BillboardGui,
	fade: number, -- how see-through it is drawn now, 0 to 1
	placed: Vector3?, -- where it was last put, and from where the camera looked
	placedEye: Vector3?,
	wiggleAt: number?,
	poppedAt: number?,
	fits: boolean,
	blocked: boolean,
}

local source: (() -> State?)? = nil
local handlers: Handlers? = nil
local wired = false
local frame: RBXScriptConnection? = nil
local failed = false -- the last frame threw: nothing is offered until one runs clean

local tools: { Tool } = {}
local toolsKey = ""
local toolsFolder: Instance? = nil
-- what the tools were last laid out from: nothing is worked out again until one of these changes
local laid: { steps: { string }?, anchor: string?, hand: boolean, table: Model? } =
	{ steps = nil, anchor = nil, hand = false, table = nil }
local tableModel: Model? = nil
local anchor: string? = nil -- the step whose tool the table was last laid out round

local waitStep: string? = nil
local waitSince = 0
local bright = false
local useRow = false -- the row at the bottom stands in for the table
local fitSince: number? = nil
local missSince: number? = nil
local probedAt = -math.huge
local offered: string? = nil
local offeredAt = -math.huge
local rowKey = ""
local taken: { icons: { string }, index: number, untilAt: number }? = nil

function PickTool.on(): boolean
	return LiveFlags.isOn(PickTool.FLAG)
end

local function sync()
	local h = handlers
	if h then
		h.sync()
	end
end

local function setOffered(step: string?)
	offeredAt = os.clock()
	if step ~= offered then
		offered = step
		sync()
	end
end

local function clearTools()
	for _, tool in tools do
		tool.box:Destroy()
	end
	tools = {}
	toolsKey = ""
	toolsFolder = nil
	laid.steps = nil
end

local function setRow(row: PickToolRules.Row?)
	local key = PickToolRules.rowKey(row)
	if key ~= rowKey then
		rowKey = key
		PickTool.rowChanged:Fire(row)
	end
end

local function endWait()
	if waitStep ~= nil then
		waitStep = nil
		bright = false
		PickTool.waitingChanged:Fire(false)
	end
end

-- Everything goes: no wash is at a hand step.
local function teardown()
	endWait()
	clearTools()
	if tableModel ~= nil then
		tableModel = nil
		BowTable.leave()
	end
	anchor = nil
	taken = nil
	useRow = false
	setRow(nil)
	setOffered(nil)
end

-- A picture on a board that always faces the camera, `across` studs wide, hung on `box`.
local function board(box: BasePart, name: string, across: number): (BillboardGui, Frame)
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Adornee = box
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(across, across)
	gui.Active = false
	gui.Enabled = false
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.Active = false
	holder.Parent = gui
	gui.Parent = box
	return gui, holder
end

-- The tool's own model inside `box`, sized for a stand, with nothing that collides, shadows or catches a ray. Nil
-- when it is not in the place: the step's picture stands in.
local function lookOf(name: string?, box: BasePart): (Model?, { [BasePart]: number })
	local parts: { [BasePart]: number } = {}
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets and name then assets:FindFirstChild(name) else nil
	if asset == nil or not asset:IsA("Model") then
		return nil, parts
	end
	local look = (asset :: Model):Clone() :: Model
	look.Name = LOOK_NAME
	for _, piece in look:GetDescendants() do
		if piece:IsA("BasePart") then
			local part = piece :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false -- a press goes through the tool to its tap box
			part.CanTouch = false
			part.CastShadow = false
			parts[part] = part.Transparency
		elseif piece:IsA("Script") or piece:IsA("LocalScript") then
			piece:Destroy()
		end
	end
	local _, size = look:GetBoundingBox()
	local longest = math.max(size.X, size.Y, size.Z)
	if longest > 1e-3 then
		look:ScaleTo(look:GetScale() * PickToolRules.TOOL_SIZE / longest)
	end
	look.Parent = box
	return look, parts
end

local function makeTool(state: State, step: string, spot: Attachment): Tool
	local box = Instance.new("Part")
	box.Name = BOX_NAME
	box.Anchored = true
	box.CanCollide = false
	box.CanTouch = false
	box.CanQuery = true
	box.CastShadow = false
	box.Transparency = 1
	box.Size = Vector3.new(PickToolRules.TAP_WIDTH, PickToolRules.TAP_HEIGHT, 0.2)
	box.CFrame = spot.WorldCFrame
	box:SetAttribute(STEP_ATTRIBUTE, step)
	box.Parent = state.folder -- in the world before its model is sized inside it

	local model = state.models[step]
	local look, parts = lookOf(model, box)
	local centre = Vector3.zero
	if look then
		local middle = look:GetBoundingBox()
		centre = look:GetPivot():PointToObjectSpace(middle.Position)
	else
		-- no model in the place: the step's picture, so there is always something to tap
		local gui, holder = board(box, "Picture", PickToolRules.TOOL_SIZE)
		Icons.draw(
			PickToolRules.icon(step, LiveFlags.isOn, shampoo()) or PawLess.icon("tool"),
			holder
		)
		gui.Enabled = true
	end

	local ring, ringHolder = board(box, "Glow", PickToolRules.TOOL_SIZE * RING)
	ring.StudsOffset = Vector3.new(0, 0, -0.5) -- behind the tool, as the camera sees it
	local glow = Instance.new("Frame")
	glow.Name = "Ring"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromScale(0.9, 0.9)
	glow.BackgroundColor3 = GOLD
	glow.BackgroundTransparency = PickToolRules.GLOW_SOFT
	glow.Active = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = glow
	local edge = Instance.new("UIStroke")
	edge.Color = GOLD
	edge.Thickness = 3
	edge.Parent = glow
	glow.Parent = ringHolder

	local paw, pawHolder = board(box, PawLess.icon("point"), PAW) -- (pawLess) the show-how finger
	paw.AlwaysOnTop = true -- the paw is the hint: the table's edge never hides it
	Icons.draw("Hand", pawHolder)

	local front = PickToolRules.face(model) == "front"
	local lift = Vector3.zero
	if look and LiveFlags.isOn(BowTableRules.SEAT_FLAG) then
		-- (bowSeat, issue 2599) the tool rests on its stand instead of hanging with its middle on the spot: a front
		-- tool stands on its own bottom, a lying one (TOP) on its back, whose depth is then its height
		local _, size = look:GetBoundingBox()
		lift = Vector3.new(0, -BowTableRules.seatDrop((if front then size.Y else size.Z) / 2), 0)
	end

	return {
		step = step,
		box = box,
		spot = spot,
		lift = lift,
		look = look,
		centre = centre,
		face = if front then CFrame.identity else TOP,
		parts = parts,
		ring = ring,
		glow = glow,
		edge = edge,
		paw = paw,
		fade = 0,
		placed = nil,
		placedEye = nil,
		wiggleAt = nil,
		poppedAt = nil,
		fits = false,
		blocked = false,
	}
end

-- The table and this wash's tools on it, laid out again whenever the wash, its steps or its tools change.
-- (issue 3078) While camera mode is on (owner-facing, for videos, never saved) the table lays out no tools, so the next
-- step's glowing tool never shows after a shake; its tool goes into the hand by itself at once, as with toolAuto, so
-- nothing waits for a tap on a hidden tool. Camera mode off: unchanged.
local camQuiet = false

local function autoPick(): boolean
	return LiveFlags.isOn(AUTO_FLAG) or camQuiet
end

local function layOut(state: State)
	local quiet = CameraMode.isOn()
	if quiet ~= camQuiet then
		camQuiet = quiet
		laid.steps = nil -- lay the table out again, with or without its tools
	end
	local model = tableModel
	if model == nil or model.Parent ~= state.folder then
		model = BowTable.stand(state.folder, state.tub)
		tableModel = model
	end
	if state.step then
		anchor = state.step
	end
	if
		laid.steps == state.steps
		and laid.anchor == anchor
		and laid.hand == state.hand
		and laid.table == model
		and toolsFolder == state.folder
	then
		return -- the same wash as last frame (ScrubController hands a new list only when one changed)
	end
	local shown: { string } = {}
	if state.hand and not camQuiet then
		shown = (PickToolRules.shown(state.steps, anchor))
	end
	local names: { string } = { if model then "table" else "none" }
	for _, step in shown do
		table.insert(names, `{step}={state.models[step] or ""}`)
	end
	local key = table.concat(names, ",")
	if key == toolsKey and toolsFolder == state.folder then
		laid.steps, laid.anchor, laid.hand, laid.table = state.steps, anchor, state.hand, model
		return
	end
	clearTools()
	toolsKey = key
	toolsFolder = state.folder
	laid.steps, laid.anchor, laid.hand, laid.table = state.steps, anchor, state.hand, model
	if model == nil then
		return -- no table in the place: the row at the bottom is the only way
	end
	for index, step in shown do
		local spot = model:FindFirstChild(BowTableRules.spotName(index, #shown), true)
		if spot and spot:IsA("Attachment") then
			table.insert(tools, makeTool(state, step, spot :: Attachment))
		end
	end
end

local function toolFor(step: string?): (Tool?, number?)
	for index, tool in tools do
		if tool.step == step then
			return tool, index
		end
	end
	return nil, nil
end

local function setFade(tool: Tool, fade: number)
	if math.abs(fade - tool.fade) < 0.01 then
		return
	end
	tool.fade = fade
	for part, own in tool.parts do
		if part.Parent then
			part.Transparency = 1 - (1 - own) * (1 - fade)
		end
	end
	local picture = tool.box:FindFirstChild("Picture")
	if picture and picture:IsA("BillboardGui") then
		(picture :: BillboardGui).Enabled = fade < 0.99
	end
end

-- Is anything solid between the camera and `tool`? Looked at a few times a second, never per frame.
local function blockedFrom(camera: Camera, tool: Tool, skip: { Instance }): boolean
	local from = camera.CFrame.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list = table.clone(skip)
	for _ = 1, 3 do
		params.FilterDescendantsInstances = list
		local hit = Workspace:Raycast(from, tool.box.Position - from, params)
		if hit == nil then
			return false
		end
		local part = hit.Instance
		if part:IsA("BasePart") and part.Transparency < 0.95 then
			return true
		end
		table.insert(list, part) -- an invisible wall hides nothing: look past it
	end
	return true
end

-- Draws every tool for this frame and says whether the table's tools are all fair targets on this screen.
local function draw(state: State, now: number, waiting: boolean): boolean
	local camera = Workspace.CurrentCamera
	if camera == nil or #tools == 0 then
		return false
	end
	local still = Comfort.reducedMotion()
	local eye = camera.CFrame.Position
	local screen = camera.ViewportSize
	local probe = waiting and now - probedAt >= PROBE_EVERY
	local skip: { Instance } = {}
	if probe then
		probedAt = now
		local character = Players.LocalPlayer.Character
		if character then
			table.insert(skip, character)
		end
		if tableModel then
			table.insert(skip, tableModel)
		end
		for _, tool in tools do
			table.insert(skip, tool.box)
		end
	end
	local all = true
	for _, tool in tools do
		local right = waiting and tool.step == waitStep
		local at = tool.spot.WorldPosition + tool.lift
		local across = (camera.CFrame.RightVector * Vector3.new(1, 0, 1))
		if right then
			at += Vector3.new(
				0,
				PickToolRules.bob(now - waitSince, still) * PickToolRules.BOB_HEIGHT,
				0
			)
		end
		local wiggleAt = tool.wiggleAt
		if wiggleAt then
			local swing = PickToolRules.wiggle(now - wiggleAt, still)
			at += across * swing * PickToolRules.WIGGLE_REACH
			if now - wiggleAt >= PickToolRules.WIGGLE_SECONDS then
				tool.wiggleAt = nil
			end
		end
		-- picked: it lifts off the stand, grown for a moment, and is gone into the hand
		local popped = tool.poppedAt
		local held = state.step == tool.step and state.picked
		local pop = if popped
			then math.clamp((now - popped) / PickToolRules.POP_SECONDS, 0, 1)
			else 1
		if popped and held and not still then
			at += Vector3.new(0, pop * 0.4, 0)
		end
		if not held then
			tool.poppedAt = nil
		end
		local facing = if (eye - at).Magnitude > 1e-3
			then CFrame.lookAt(at, eye)
			else CFrame.new(at)

		-- the tap box: at least MIN_TAP px on this screen, and wholly in view
		local point, front = camera:WorldToViewportPoint(at)
		local px = if front
			then PickToolRules.pxPerStud(point.Z, camera.FieldOfView, screen.Y)
			else 0
		local wide, high = PickToolRules.tapSize(px)
		local size = Vector3.new(
			wide or PickToolRules.TAP_WIDTH,
			high or PickToolRules.TAP_HEIGHT,
			tool.box.Size.Z
		)
		if (tool.box.Size - size).Magnitude > 0.01 then
			tool.box.Size = size
		end
		local placed, placedEye = tool.placed, tool.placedEye
		local moved = placed == nil
			or placedEye == nil
			or (placed - at).Magnitude > 1e-3
			or (placedEye - eye).Magnitude > 1e-2
		if moved then
			tool.placed, tool.placedEye = at, eye
			tool.box.CFrame = facing
		end
		tool.fits = wide ~= nil
			and high ~= nil
			and PickToolRules.inView(
				Vector2.new(point.X, point.Y),
				size.X * px,
				size.Y * px,
				screen
			)
		if probe then
			tool.blocked = blockedFrom(camera, tool, skip)
		end
		if not tool.fits or tool.blocked then
			all = false
		end

		local look = tool.look
		if look and moved then
			look:PivotTo(facing * tool.face * CFrame.new(-tool.centre))
		end
		setFade(tool, if held then pop elseif waiting and not right then PickToolRules.DIM else 0)

		-- the gold glow behind the right tool; on the pick it grows and fades with the tool
		local flash = popped ~= nil and held and pop < 1
		tool.ring.Enabled = (right or flash) and not useRow and not LiveFlags.isOn("calmTips")
		if tool.ring.Enabled then
			local share, fill = PickToolRules.glow(now - waitSince, bright, still)
			if flash then
				share = 1 + (PickToolRules.POP_SCALE - 1) * pop
				fill = fill + (1 - fill) * pop
			end
			tool.glow.Size = UDim2.fromScale(share, share)
			tool.glow.BackgroundTransparency = fill
			tool.edge.Transparency = if flash then pop else 0
			tool.edge.Thickness = if bright then 5 else 3
		end
		local paw = right
			and not useRow
			and PickToolRules.pawDue(now - waitSince, state.teach and state.steps[1] == tool.step)
		tool.paw.Enabled = paw
		if paw then
			local bob = if still then 0 else math.sin(now * 5) * PAW_BOB
			tool.paw.StudsOffset = Vector3.new(0, -PAW_DROP + bob, 0.6)
		end
	end
	return all
end

local function rowFor(state: State, now: number): PickToolRules.Row?
	local was = taken
	if was and now < was.untilAt then
		-- just picked from the row: the tile that was taken grows for a moment before the row goes
		return {
			icons = was.icons,
			right = was.index,
			bright = false,
			paw = false,
			taken = was.index,
		}
	end
	taken = nil
	local step = waitStep
	if step == nil or not useRow or not wired then
		return nil
	end
	local shown, right = PickToolRules.shown(state.steps, step)
	if right == nil then
		return nil
	end
	local icons: { string } = {}
	for _, name in shown do
		table.insert(
			icons,
			PickToolRules.icon(name, LiveFlags.isOn, shampoo()) or PawLess.icon("tool")
		)
	end
	return {
		icons = icons,
		right = right,
		bright = bright,
		paw = PickToolRules.pawDue(now - waitSince, state.teach and state.steps[1] == step),
		taken = nil,
	}
end

local choose: (step: unknown) -> ()

local function step()
	local get = source
	local state = if get and PickTool.on() then get() else nil
	if state and not state.hand and not BowTable.on() then
		state = nil -- the bow step with no bow table: the table is not kept for it
	end
	if state == nil then
		teardown()
		return
	end
	local now = os.clock()
	layOut(state)

	local want = if state.hand
			and state.step
			and not state.picked
			and not state.quiet
		then state.step
		else nil
	if want ~= waitStep then
		local was = waitStep
		waitStep = want
		waitSince = now
		bright = false
		fitSince, missSince = nil, nil
		probedAt = -math.huge
		for _, tool in tools do
			tool.blocked = false
			tool.wiggleAt = nil
		end
		local h = handlers
		if want and h then
			h.began(want)
		end
		if (want ~= nil) ~= (was ~= nil) then
			PickTool.waitingChanged:Fire(want ~= nil)
		end
		if want and autoPick() then
			-- (toolAuto, issue 1999) the step's tool goes into the hand by itself, at once: the same pick a tap on
			-- it makes (it pops off the table, the wash goes on), with nothing to tap and no row at the bottom
			useRow = false
			choose(want)
		end
	end

	local fits = draw(state, now, want ~= nil)
	if want then
		-- the row takes over when the table has not been a fair target for a moment, and goes when it is one again
		if fits then
			missSince = nil
			fitSince = fitSince or now
		else
			fitSince = nil
			missSince = missSince or now
		end
		local miss, fit = missSince, fitSince
		if not useRow and (#tools == 0 or (miss and now - miss >= PickToolRules.ROW_AFTER)) then
			useRow = true
		elseif useRow and #tools > 0 and fit and now - fit >= PickToolRules.ROW_AFTER then
			useRow = false
		end
	end
	-- (toolAuto) no row at the bottom: nothing is ever picked by hand
	setRow(if autoPick() then nil else rowFor(state, now))

	-- on show somewhere the player can take it: the row whenever the HUD draws it, a gamepad's trigger, or the table
	-- while it is a fair target
	local can = want ~= nil
		and (wired or Comfort.input() == Enum.PreferredInput.Gamepad or (not useRow and fits))
	setOffered(if can then want else nil)
end

local function onFrame()
	local ok, problem = pcall(function(): any
		step()
		return nil
	end)
	if ok then
		failed = false
		return
	end
	if not failed then
		failed = true
		warn(`PickTool: {problem}`) -- once, not every frame
	end
	-- never hold a wash up over a drawing fault: nothing is offered, so ScrubController lets the step run
	pcall(teardown)
end

function choose(step: unknown)
	local want = waitStep
	if want == nil or type(step) ~= "string" then
		return
	end
	local now = os.clock()
	local tool, index = toolFor(step)
	if step ~= want then
		bright = true
		if tool then
			tool.wiggleAt = now
		end
		if useRow and index then
			PickTool.rowWiggled:Fire(index)
		end
		PickTool.wrong:Fire(step)
		return
	end
	if tool then
		tool.poppedAt = now
	end
	if useRow then
		local get = source
		local state = if get then get() else nil
		if state then
			local shown, right = PickToolRules.shown(state.steps, want)
			if right then
				local icons: { string } = {}
				for _, name in shown do
					table.insert(
						icons,
						PickToolRules.icon(name, LiveFlags.isOn, shampoo()) or PawLess.icon("tool")
					)
				end
				taken = { icons = icons, index = right, untilAt = now + PickToolRules.POP_SECONDS }
			end
		end
	end
	local h = handlers
	if h then
		h.picked(want)
	end
	PickTool.picked:Fire(want)
end

function PickTool.offers(step: string): boolean
	return not failed and offered == step and os.clock() - offeredAt < ALIVE
end

function PickTool.press(input: InputObject, ray: Ray?)
	local want = waitStep
	if want == nil then
		return
	end
	if PadCursor.key(input) then
		-- the right trigger; (padWash) A too while the gamepad's wash hand shows
		choose(want) -- a gamepad's point is the middle of the screen, on the cat: its trigger takes the glowing tool
		return
	end
	if ray == nil or #tools == 0 then
		return
	end
	local boxes: { Instance } = {}
	for _, tool in tools do
		table.insert(boxes, tool.box)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = boxes
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 200, params)
	if hit then
		choose(hit.Instance:GetAttribute(STEP_ATTRIBUTE))
	end
end

function PickTool.pressRow(index: number)
	local get = source
	local state = if get then get() else nil
	local want = waitStep
	if state == nil or want == nil or not useRow then
		return
	end
	local shown = PickToolRules.shown(state.steps, want)
	choose(shown[index])
end

function PickTool.rowWired()
	wired = true
end

function PickTool.watch(from: () -> State?, with: Handlers)
	source = from
	handlers = with
	if frame == nil then
		frame = RunService.RenderStepped:Connect(onFrame)
	end
end

return PickTool
