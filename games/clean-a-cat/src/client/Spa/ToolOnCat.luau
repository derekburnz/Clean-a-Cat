--!strict
-- ToolOnCat: the wash step's real tool (the 3D sponge, brush or clipper) on the cat's fur where the player rubs,
-- behind the live switch toolOnCat, off by default. The owner's dev test (2026-11-24): no picture of the tool on
-- the screen ("they can see it being used"), so the tool icon under the finger (toolCursor) went off, and this
-- puts the tool itself on the cat so the player still sees what is working. Client only and cosmetic: the copy is
-- anchored and never collides, casts a shadow, catches a ray or touches anything, so the scrub's rays go through it.
--
--   ToolOnCat.show(name, at, normal, faint)  puts tool model `name` (in ReplicatedStorage.Assets) on the fur at
--       `at`, its bottom on the surface with normal `normal` and its working part (Handle) over `at`; another name
--       swaps the tool. `faint` (the touch is on the kitten's head) shows it see-through so his face stays in view
--       (Review-QA's rule from the tool icon: never cover the face)
--   ToolOnCat.hide()                  takes it away (the finger lifted or slid off the cat, the step ended)
--   ToolOnCat.modelFor(stage, step, owns)  which tool model a wash step shows (nil for a step with no tool)
--   ToolOnCat.float(name, origin, direction, centre, mouse)  (switch washTool, issue 2106) the pointer is beside the
--       cat: tool `name` floats where the pointer's ray (`origin`, `direction`) meets the cat's depth, tilted toward
--       his middle `centre` (WashToolRules); with `mouse` the plain cursor hides while it shows (switch faintCursor,
--       issue 2590: a half see-through arrow stays at the pointer instead, FaintCursor)
--   ToolOnCat.at(name, ray, result, centre, head, kind, pressed)  the pointer's tool: show on the cat, float beside
--       him (washTool) or hide
--   ToolOnCat.nozzle()                the shown tool's nozzle (its Attachment "Nozzle") in the world, +Y the way it
--       sprays, or nil: with switch showerAim the rinse's shower head is held off the fur, above and in front of the
--       touch, its nozzle aimed at it (issue 899), and the spray can come out of it toward the cat
--
-- The tool lies on the fur with its front (-Z, the brush's head) pointing up the screen, so its grip points down
-- toward the player's thumb. It glides to each new touch point instead of jumping between the cat's parts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ClipStayRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ClipStayRules"))
local FaintCursor = require(script.Parent:WaitForChild("FaintCursor"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local PerfumeNearRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PerfumeNearRules"))
local ShampooOnRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShampooOnRules"))
local WashScreenRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WashScreenRules"))
local WashToolRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WashToolRules"))

local ToolOnCat = {}

ToolOnCat.FLAG = "toolOnCat"
ToolOnCat.WASH_FLAG = WashToolRules.FLAG -- (issue 2106) the tool at the pointer, beside the cat too

local SCALE = 1.1 -- the tools are drawn about twice real size for a hand; this reads on the 1.5 scale cat
local LIFT = 0.04 -- studs the tool's bottom floats off the fur, so it never sinks into a curve of the coat
local GLIDE = 30 -- per second; how fast the tool catches up with the touch point
local FAINT = 0.6 -- see-through on the kitten's head
-- (switch washScreen, issue 904) Derek on dev, 2026-11-26: "make the transparent models of stuff for cleaning a little
-- less transparent but much smaller": about half the size, so the sponge no longer covers his head, and a lighter fade
local SMALL_SCALE = 0.55
local SMALL_FAINT = 0.35
local SMALL_FLAG = "washScreen"

local function small(): boolean
	return LiveFlags.isOn(SMALL_FLAG)
end

-- (switch showerAim, issue 899) Derek on dev, 2026-11-26: "make the risning actually show water better and point the
-- right direction". A tool with a Nozzle attachment (the showers) is held this far from the touch point, tilted this
-- far up the screen from the fur's normal, its nozzle aimed at the point, so the water crosses the screen into the fur.
local AIM_FLAG = "showerAim"
local SNIP_FLAG = "clawSnip" -- (issue 1262) the clipper is held by its Tip on the claw
local NOZZLE = "Nozzle"
local STANDOFF = 1.2 -- studs from the touch point to the nozzle
local TILT = math.rad(40)
-- (switch rinseSlow, issue 1273; Derek 2026-11-29: "actually turn the rinser the proper way up") the shower's grip
-- runs down the screen toward the player's thumb, its head up top spraying down into the fur, not hanging upside down.
local UPRIGHT_FLAG = "rinseSlow"

-- The tool each wash step shows. A later step (step) wins over the stage it runs in, as in ScrubController.
-- Owned upgrades show their own model (Bubble Soap's sponge, the Pro Brush's fluffy brush).
function ToolOnCat.modelFor(stage: string?, step: string?, owns: (string) -> boolean): string?
	-- one list for every place a step's tool shows (WashToolRules, with a spec)
	return WashToolRules.stepTool(stage, step, owns, LiveFlags.isOn, function(name: string): boolean
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		return assets ~= nil and assets:FindFirstChild(name) ~= nil
	end, ShampooOnRules.wears(Players.LocalPlayer))
end

type Copy = {
	model: Model,
	offset: CFrame,
	parts: { BasePart },
	faint: boolean,
	aimed: boolean,
	tipped: boolean, -- (clawSnip) held by its Tip: the clipper
	perfume: boolean, -- the perfume can (its name ends in Perfume)
}

-- (issue 2599) Derek on dev, 2026-12-09: "the clippers change direction downward and phase into the
-- spa bottom when doing the clipping minigame just always have it sideways and not covering the toe nails so player
-- can see". The clipper lay on the fur's normal, so on a paw's front or underside it turned down into the tub. So
-- it always lies flat to the screen, its grip out to the side away from the middle of the screen, and its
-- jaw CLIP_AWAY studs along that side from the claw, so the claw it works on stays in sight.
local CLIP_AWAY = 0.3
-- (switch perfumeAim, issue 2599) Derek, same day: "make the perfume minigame hold the can further back and angle it
-- properly". The can stood like the shower, 1.2 studs off the fur and tipped up the screen. With the switch it stands
-- upright PERFUME_BACK studs from the spot, out toward the camera and to the screen's right, its nozzle turned level
-- at the cat, like a perfume bottle is held.
-- (switch showerGlide, issue 2599) Derek, same day: "the water gun that shoots for the minigame moves a little too
-- weird/agressively fast when moving it around to clean cats". The shower caught up at GLIDE a second and turned with
-- every bump of the fur's normal. With the switch it glides at SHOWER_GLIDE and is aimed off a normal leaned
-- SHOWER_STEADY of the way toward the camera, so it slides round the cat instead of snapping.
local SHOWER_FLAG = "showerGlide"
local SHOWER_GLIDE = 12
local SHOWER_STEADY = 0.65
local PERFUME_FLAG = "perfumeAim"
local PERFUME_BACK = 2.2
local PERFUME_OUT = Vector3.new(0.7, 0.25, 0.6) -- screen right, up, toward the camera (made a unit)

local copies: { [string]: Copy } = {} -- one copy per tool, made on first use and kept, parented only while shown
local missing: { [string]: boolean } = {}
local shown: Copy? = nil
local target: CFrame? = nil
local current: CFrame? = nil
local resting = false -- (sprayFirst, issue 3905) the tool shown is the bottle waiting by itself (ToolOnCat.rest)
local follow: RBXScriptConnection? = nil

-- A client-only copy of tool `name`, scaled, with nothing that collides, shadows or catches a ray. `offset` takes
-- the surface frame (Y along the fur's normal) to the model's pivot, so the bottom of its box sits on the fur and
-- its Handle is over the touch point.
local function copyOf(name: string): Copy?
	local scale = if small() then SMALL_SCALE else SCALE
	local aim = LiveFlags.isOn(AIM_FLAG)
	local snip = LiveFlags.isOn(SNIP_FLAG)
	local key = `{name}@{scale}@{aim}@{snip}` -- a copy per size and hold, so a switch changing mid-session makes a new one
	local have = copies[key]
	if have then
		return have
	end
	if missing[name] then
		return nil
	end
	-- never waits: this runs inside a touch (Review-QA's nit on #404); the assets are in long before the first wash
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(name) else nil
	if not (asset and asset:IsA("Model")) then
		missing[name] = true
		warn(`ToolOnCat: ReplicatedStorage.Assets.{name} is missing`)
		return nil
	end
	local model = asset:Clone() :: Model
	model:ScaleTo(scale)
	local parts: { BasePart } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			table.insert(parts, part)
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Massless = true
		elseif item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy() -- our own models ship none; a copy never runs code
		end
	end
	model:PivotTo(CFrame.identity)
	-- (washToolSeen, issue 2814) the wash screen's own: never hidden as a loose part or a figure's
	model:SetAttribute(WashScreenRules.OWN_ATTRIBUTE, true)
	local box, size = model:GetBoundingBox()
	-- over the touch point: the working part (Handle: the sponge, the brush's head), else the middle of the box
	local handle = model:FindFirstChild("Handle", true)
	local over = if handle and handle:IsA("BasePart")
		then (handle :: BasePart).Position
		else box.Position
	local bottom = Vector3.new(over.X, box.Position.Y - size.Y / 2, over.Z)
	-- (showerAim) a tool with a nozzle is placed by its nozzle: the frame is the nozzle's, +Y the way it sprays
	local nozzle = if aim then model:FindFirstChild(NOZZLE, true) else nil
	local aimed = nozzle ~= nil and nozzle:IsA("Attachment")
	-- (clawSnip) the clipper is placed by its Tip (the middle of the jaw ring), right on the claw (Model-Agent, #1283)
	local tip = if snip then model:FindFirstChild("Tip", true) else nil
	local tipped = tip ~= nil and tip:IsA("Attachment")
	local copy = {
		model = model,
		offset = if aimed
			then (nozzle :: Attachment).WorldCFrame:Inverse()
			elseif tipped then CFrame.new(-(tip :: Attachment).WorldPosition)
			else CFrame.new(-bottom + Vector3.new(0, LIFT, 0)),
		parts = parts,
		faint = false,
		aimed = aimed,
		tipped = tipped,
		perfume = string.sub(name, -7) == "Perfume",
	}
	copies[key] = copy
	return copy
end

-- The frame on the fur at `at`: Y along `normal`, -Z up the screen (the camera's up laid flat on the fur).
local function surfaceFrame(at: Vector3, normal: Vector3): CFrame
	local up = if normal.Magnitude > 1e-4 then normal.Unit else Vector3.yAxis
	local camera = Workspace.CurrentCamera
	local screenUp = if camera then camera.CFrame.UpVector else Vector3.yAxis
	local forward = screenUp - up * screenUp:Dot(up)
	if forward.Magnitude < 1e-3 then
		local look = if camera then camera.CFrame.LookVector else -Vector3.zAxis
		forward = look - up * look:Dot(up)
	end
	if forward.Magnitude < 1e-3 then
		forward = up:Cross(Vector3.xAxis)
	end
	local back = -forward.Unit
	return CFrame.fromMatrix(at, up:Cross(back), up, back)
end

-- (showerAim) The nozzle's frame for a touch at `at` on fur with normal `normal`: STANDOFF studs out, TILT up the
-- screen from the normal, +Y (the spray) at the point, and -Z (about where the grip runs) leaning up the screen.
local function aimFrame(at: Vector3, normal: Vector3): CFrame
	local out = if normal.Magnitude > 1e-4 then normal.Unit else Vector3.yAxis
	local camera = Workspace.CurrentCamera
	local screenUp = if camera then camera.CFrame.UpVector else Vector3.yAxis
	local up = screenUp - out * screenUp:Dot(out)
	if up.Magnitude < 1e-3 then
		up = out:Cross(Vector3.xAxis)
	end
	up = up.Unit
	local from = at + (out * math.cos(TILT) + up * math.sin(TILT)) * STANDOFF
	local spray = (at - from).Unit
	local grip = (up - spray * up:Dot(spray)).Unit
	local back = if LiveFlags.isOn(UPRIGHT_FLAG) then grip else -grip
	return CFrame.fromMatrix(from, spray:Cross(back), spray, back)
end

-- The clipper's frame for a claw at `at`: flat to the screen (+Y at the camera), its grip (+Z) out to the
-- screen's side away from the middle, the Tip CLIP_AWAY along it from the claw.
local function clipFrame(at: Vector3): CFrame
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return CFrame.new(at)
	end
	local view = camera.CFrame
	local toCamera = -view.LookVector
	local right = view.RightVector
	local point = camera:WorldToViewportPoint(at)
	local side = if point.X < camera.ViewportSize.X / 2 then -right else right
	local x = toCamera:Cross(side)
	return CFrame.fromMatrix(at + side * CLIP_AWAY, x, toCamera, side)
end

-- (showerGlide) The fur's normal leaned SHOWER_STEADY of the way toward the camera, for the shower only.
local function steadyNormal(copy: Copy, normal: Vector3): Vector3
	local camera = Workspace.CurrentCamera
	if
		copy.perfume
		or camera == nil
		or not LiveFlags.isOn(SHOWER_FLAG)
		or normal.Magnitude < 1e-4
	then
		return normal
	end
	local toCamera = -camera.CFrame.LookVector
	local mixed = normal.Unit * (1 - SHOWER_STEADY) + toCamera * SHOWER_STEADY
	return if mixed.Magnitude > 1e-3 then mixed.Unit else normal
end

-- (perfumeAim) The nozzle's frame for a spray at `at`: PERFUME_BACK studs out toward the camera and the screen's
-- right, +Y (the spray) at the point, the can's own up (the nozzle's -X) as near world up as the aim allows.
local function perfumeFrame(at: Vector3): CFrame
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return CFrame.new(at)
	end
	local view = camera.CFrame
	local back = Vector3.new(-view.LookVector.X, 0, -view.LookVector.Z)
	back = if back.Magnitude > 1e-3 then back.Unit else Vector3.zAxis
	local right = back:Cross(Vector3.yAxis) * -1 -- the camera's right, flat
	local out = (right * PERFUME_OUT.X + Vector3.yAxis * PERFUME_OUT.Y + back * PERFUME_OUT.Z).Unit
	local from = at + out * PERFUME_BACK
	local spray = (at - from).Unit
	local up = Vector3.yAxis - spray * spray.Y
	up = if up.Magnitude > 1e-3 then up.Unit else back
	local x = -up
	return CFrame.fromMatrix(from, x, spray, x:Cross(spray))
end

local function stopFollow()
	local connection = follow
	follow = nil
	if connection then
		connection:Disconnect()
	end
end

-- (switch washTool) the plain mouse cursor is hidden while the tool stands in for it; this module only gives back
-- what it took, so the cursor always returns when the tool goes. With switch faintCursor (issue 2590) a faint arrow
-- (FaintCursor) stands in for it while it is hidden.
local cursorTaken = false
local function takeCursor(take: boolean)
	if take and not cursorTaken then
		cursorTaken = true
		UserInputService.MouseIconEnabled = false
		FaintCursor.show(LiveFlags.isOn(FaintCursor.FLAG))
	elseif not take and cursorTaken then
		cursorTaken = false
		UserInputService.MouseIconEnabled = true
		FaintCursor.show(false)
	end
end

function ToolOnCat.hide()
	resting = false
	stopFollow()
	takeCursor(false)
	local copy = shown
	shown = nil
	target = nil
	current = nil
	if copy then
		copy.model.Parent = nil
	end
end

local function setFaint(copy: Copy, faint: boolean)
	if copy.faint == faint then
		return
	end
	copy.faint = faint
	for _, part in copy.parts do
		part.LocalTransparencyModifier = if faint
			then (if small() then SMALL_FAINT else FAINT)
			else 0
	end
end

-- The tool shows with either switch: toolOnCat (on the fur only) or washTool (at the pointer, on or beside him)
local function allowed(): boolean
	return LiveFlags.isOn(ToolOnCat.FLAG) or LiveFlags.isOn(WashToolRules.FLAG)
end

local function place(copy: Copy, frame: CFrame, mouse: boolean?)
	resting = false -- a pointer has it now; ToolOnCat.rest says otherwise after
	local was = shown
	if was ~= copy then
		if was then
			was.model.Parent = nil
		end
		shown = copy
		current = frame -- a new tool starts where the finger is, with no glide from the last one
		copy.model:PivotTo(frame * copy.offset)
		copy.model.Parent = Workspace
	end
	target = frame
	if mouse ~= nil then -- nil (a snip's clipper on the claw) leaves the cursor as the pointer last set it
		takeCursor(
			WashToolRules.hidesCursor(if mouse then "mouse" else "touch", true, LiveFlags.isOn)
		)
	end
	if follow == nil then
		follow = RunService.RenderStepped:Connect(function(dt: number)
			local goal = target
			local now = current
			local on = shown
			if goal == nil or now == nil or on == nil then
				return
			end
			local rate = if on.aimed
					and not on.perfume
					and LiveFlags.isOn(SHOWER_FLAG)
				then SHOWER_GLIDE
				else GLIDE
			local step = now:Lerp(goal, 1 - math.exp(-rate * dt))
			current = step
			on.model:PivotTo(step * on.offset)
		end)
	end
end

function ToolOnCat.show(
	name: string?,
	at: Vector3,
	normal: Vector3,
	faint: boolean?,
	mouse: boolean?
)
	if name == nil or not allowed() then
		ToolOnCat.hide()
		return
	end
	local copy = copyOf(name)
	if copy == nil then
		ToolOnCat.hide()
		return
	end
	setFaint(copy, faint == true)
	local frame = if copy.tipped
		then clipFrame(at)
		elseif copy.aimed and copy.perfume and LiveFlags.isOn(PERFUME_FLAG) then perfumeFrame(
			at
		)
		elseif copy.aimed then aimFrame(at, steadyNormal(copy, normal))
		else surfaceFrame(at, normal)
	place(copy, frame, mouse)
end

-- (switch clipStay, issue 3325) The clipper for the claw at `at`: flat to the screen, grip down the screen, its jaw
-- on the claw while `biting` and just under it otherwise (ClipStayRules.pose). It glides there from where it was and
-- stays until ToolOnCat.hide; the pointer's cursor is left as it is. False when it could not show.
function ToolOnCat.clip(name: string?, at: Vector3, biting: boolean): boolean
	local camera = Workspace.CurrentCamera
	local copy = if name ~= nil and camera ~= nil and allowed() then copyOf(name) else nil
	if copy == nil or camera == nil or not copy.tipped then
		return false
	end
	setFaint(copy, false)
	local pose = ClipStayRules.pose(at, camera.CFrame.LookVector, camera.CFrame.UpVector, biting)
	place(copy, CFrame.fromMatrix(pose.at, pose.x, pose.y, pose.z), nil)
	return true
end

local perfumeSide = 1 -- (toolSides) 1 on the screen's right of the spot, -1 on its left
local perfumeLed: number? = nil -- (ownerSpectateWash, issue 4754) the side a watched player holds it on
local PERFUME_HALF = 1 -- (toolSides) studs: the dead band is a share of this round his middle

-- (switch perfumeNear, issue 3328) The perfume bottle for the pointer's ray: upright beside the spot the pointer is
-- on (on the cat's fur at `hit`, else at his depth), its nozzle at that spot, in one pose all over the screen
-- (PerfumeNearRules.pose). False when `name` is not the perfume or it could not show; the caller then carries on.
function ToolOnCat.perfume(
	name: string?,
	ray: Ray?,
	hit: Vector3?,
	centre: Vector3,
	mouse: boolean?
): boolean
	local camera = Workspace.CurrentCamera
	if
		name == nil
		or ray == nil
		or camera == nil
		or string.sub(name, -7) ~= "Perfume"
		or not LiveFlags.isOn(PerfumeNearRules.FLAG)
		or not allowed()
	then
		return false
	end
	local look = camera.CFrame.LookVector
	local spot = hit or WashToolRules.depth(ray.Origin, ray.Direction, centre, look)
	local copy = if spot then copyOf(name) else nil
	if spot == nil or copy == nil or not copy.aimed then
		return false
	end
	setFaint(copy, false)
	local right = camera.CFrame.RightVector
	-- (switch toolSides, issue 3736) the bottle is held on the side of him the spot is on, its nozzle at the spot
	local sides = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ToolSideRules"))
	if LiveFlags.isOn(sides.FLAG) then
		perfumeSide = perfumeLed
			or sides.side((spot - centre):Dot(right), PERFUME_HALF, perfumeSide)
		right = sides.right(right, perfumeSide)
	end
	local pose = PerfumeNearRules.pose(spot, look, right)
	place(copy, CFrame.fromMatrix(pose.at, pose.x, pose.y, pose.z), mouse)
	return true
end

-- The side the bottle is held on, as HandDryer.side.
function ToolOnCat.side(): number
	return perfumeSide
end

-- (ownerSpectateWash, issue 4754) Held on `side` whatever the spot says, until it is told nil: the owner's copy of a
-- bottle that a watched player holds.
function ToolOnCat.hold(side: number?)
	perfumeLed = side
end

-- (switch sprayFirst, issue 3905) The bottle floating by itself at `frame` (+Y the spray, +Z up), while no pointer holds
-- a tool; called each frame, it follows. False when it can not show or a pointer has it.
function ToolOnCat.rest(name: string?, frame: CFrame): boolean
	if name == nil or (shown ~= nil and not resting) or not allowed() then
		return false
	end
	local copy = copyOf(name)
	if copy == nil or not copy.aimed then
		return false
	end
	setFaint(copy, false)
	place(copy, frame)
	resting = true
	return true
end

-- (sprayFirst) Takes the waiting bottle away; a tool a pointer holds stays.
function ToolOnCat.unrest()
	if resting then
		ToolOnCat.hide()
	end
end

function ToolOnCat.float(
	name: string?,
	origin: Vector3,
	direction: Vector3,
	centre: Vector3,
	mouse: boolean?
)
	local camera = Workspace.CurrentCamera
	if name == nil or camera == nil or not LiveFlags.isOn(WashToolRules.FLAG) then
		ToolOnCat.hide()
		return
	end
	local look = camera.CFrame.LookVector
	local at = WashToolRules.depth(origin, direction, centre, look)
	local copy = if at then copyOf(name) else nil
	if at == nil or copy == nil then
		ToolOnCat.hide()
		return
	end
	setFaint(copy, false)
	local up = WashToolRules.tilt(at, centre, look)
	-- a shower is held by its nozzle STANDOFF out from the point it sprays: here the nozzle is at the pointer and
	-- sprays in toward him
	local frame = if copy.aimed then aimFrame(at - up * STANDOFF, up) else surfaceFrame(at, up)
	place(copy, frame, mouse)
end

-- The tool for a pointer during a hand step: on the fur where `result` hit the cat (see-through on his head, any
-- part under `head`), else (switch washTool) floating beside him at the pointer, else away. `kind` is "mouse",
-- "touch" or "pad"; `pressed` whether the press is down (WashToolRules.follows).
function ToolOnCat.at(
	name: string?,
	ray: Ray?,
	result: RaycastResult?,
	centre: Vector3,
	head: Instance?,
	kind: string,
	pressed: boolean
)
	local mouse = kind == "mouse"
	-- (perfumeNear) the bottle keeps one pose on the cat and beside him: with a mouse always, a finger while down
	if
		(result ~= nil or kind == "mouse" or (kind == "touch" and pressed))
		and ToolOnCat.perfume(name, ray, if result then result.Position else nil, centre, mouse)
	then
		return
	end
	if result then
		local faint = head ~= nil and result.Instance:IsDescendantOf(head)
		ToolOnCat.show(name, result.Position, result.Normal, faint, mouse)
	elseif ray and WashToolRules.follows(kind, pressed, LiveFlags.isOn) then
		ToolOnCat.float(name, ray.Origin, ray.Direction, centre, mouse)
	else
		ToolOnCat.hide()
	end
end

-- (switch clawSnip, issue 1262) The shown clipper snips: Model-Agent's CleanACat_Tool_Clipper has two jaw Models
-- (names ending _JawTop and _JawBottom) pivoted on the rivet; each turns JAW_DEGREES about its own pivot to close,
-- and opens again JAW_OPEN seconds later. A tool with no jaws does nothing.
local JAW_DEGREES = 7
local JAW_OPEN = 0.12
local jawRest: { [Model]: { model: Model, rest: CFrame, sign: number } } = {}
local snipTurn = 0

function ToolOnCat.snip(closed: number?)
	local copy = shown
	if copy == nil then
		return
	end
	local root = copy.model
	local base = root:GetPivot()
	local jaws: { { model: Model, rest: CFrame, sign: number } } = {}
	for _, item in root:GetDescendants() do
		if item:IsA("Model") then
			local sign = if string.sub(item.Name, -7) == "_JawTop"
				then -1
				elseif string.sub(item.Name, -10) == "_JawBottom" then 1
				else 0
			if sign ~= 0 then
				local jaw = item :: Model
				local known = jawRest[jaw]
				if known == nil then
					known = { model = jaw, rest = base:ToObjectSpace(jaw:GetPivot()), sign = sign }
					jawRest[jaw] = known
				end
				table.insert(jaws, known)
			end
		end
	end
	if #jaws == 0 then
		return
	end
	snipTurn += 1
	local my = snipTurn
	for _, jaw in jaws do
		jaw.model:PivotTo(base * jaw.rest * CFrame.Angles(0, math.rad(JAW_DEGREES * jaw.sign), 0))
	end
	task.delay(
		closed or JAW_OPEN,
		function() -- (clipStay) closed a little longer, so the snip is seen
			if my ~= snipTurn then
				return
			end
			local now = root:GetPivot()
			for _, jaw in jaws do
				if jaw.model.Parent then
					jaw.model:PivotTo(now * jaw.rest)
				end
			end
		end
	)
end

function ToolOnCat.nozzle(): CFrame?
	local on = shown
	if on == nil or not on.aimed or on.model.Parent == nil then
		return nil
	end
	local nozzle = on.model:FindFirstChild(NOZZLE, true)
	return if nozzle and nozzle:IsA("Attachment") then (nozzle :: Attachment).WorldCFrame else nil
end

-- the switch going off mid-drag takes the tool away at once (and gives the cursor back)
local function switched()
	if not allowed() then
		ToolOnCat.hide()
	elseif not LiveFlags.isOn(WashToolRules.FLAG) then
		takeCursor(false)
	end
end
ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ToolOnCat.FLAG)
	:Connect(switched)
ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WashToolRules.FLAG)
	:Connect(switched)
ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FaintCursor.FLAG)
	:Connect(function()
		FaintCursor.show(cursorTaken and LiveFlags.isOn(FaintCursor.FLAG))
	end)

-- (issue 2590, a bug fix with switch washTool) Derek on dev, 2026-12-09: "if people click off screen it fully bugs
-- out and can't see cursor on screen or equipment". Tabbing out puts the tool away and hands the plain cursor back
-- whatever this module thinks it holds; coming back shows the cursor again (ScrubController then puts the tool back
-- at the pointer). And every frame: the cursor is never left hidden with no tool shown in its place.
local function focusLost()
	if not LiveFlags.isOn(WashToolRules.FLAG) then
		return
	end
	ToolOnCat.hide()
	cursorTaken = false
	UserInputService.MouseIconEnabled = true
	FaintCursor.show(false)
end
local function focusBack()
	if LiveFlags.isOn(WashToolRules.FLAG) and not cursorTaken then
		UserInputService.MouseIconEnabled = true
		FaintCursor.show(false)
	end
end
UserInputService.WindowFocusReleased:Connect(focusLost)
UserInputService.WindowFocused:Connect(focusBack)
-- this module is the only place the game hides the cursor, so a hidden cursor it does not hold is always a bug
RunService.Heartbeat:Connect(function()
	if not LiveFlags.isOn(WashToolRules.FLAG) then
		return
	end
	local on = shown
	if cursorTaken and (on == nil or on.model.Parent == nil) then
		takeCursor(false)
	elseif not cursorTaken and not UserInputService.MouseIconEnabled then
		UserInputService.MouseIconEnabled = true
		FaintCursor.show(false)
	end
end)

return ToolOnCat
