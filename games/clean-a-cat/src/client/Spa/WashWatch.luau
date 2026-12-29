--!strict
-- WashWatch: the owner's side of watching a player's wash (switch ownerSpectateWash, issue 4754; WashWatchRules,
-- Spa/WashShare). A wash is only on the washer's own device, so this builds the tub and the cat here from what the
-- server passes on, and shows them as the washer sees them: the wash room and the close camera (Spa/WashView, lent for
-- it), the step list and the bar, the tool, the perfume's next circle, and a hand where they point and press. Between
-- two washes the camera, the cat and the hand ease on, so ten a second look smooth.
-- Every wash stands alone, so it can start half way through one. It ends at once, with the camera given back, when the
-- player's wash does, when another player or none is watched, when the switch goes off, and when nothing has come for
-- WashWatchRules.LOST seconds. Client only: it sends nothing, and only the owner's device is ever sent a wash.
-- With the switch ownerSpectateDirt (issue 4755) Spa/WashLookDraw puts the mud, claws, foam and bow on him as they
-- are; without it his mud, tangles and claws come and go with the step.
--
--   WashWatch.start(scrub)       `scrub` is ScrubController: the owner's own step list comes back from it at the end
--   WashWatch.follow(who)        the player watched now, or nil
--   WashWatch.showing() -> boolean   their wash is on the screen: the camera is this module's
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local DryStepRules = require(Shared:WaitForChild("DryStepRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ScrubRules = require(Shared:WaitForChild("ScrubRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TubLookRules = require(Shared:WaitForChild("TubLookRules"))
local WashLookRules = require(Shared:WaitForChild("WashLookRules"))
local WashToolRules = require(Shared:WaitForChild("WashToolRules"))
local WashWatchRules = require(Shared:WaitForChild("WashWatchRules"))

local Client = script.Parent.Parent
local BeatCircles =
	require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("BeatCircles"))
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))
local HandDryer = require(script.Parent:WaitForChild("HandDryer"))
local ToolOnCat = require(script.Parent:WaitForChild("ToolOnCat"))
local UI = require(Client:WaitForChild("UI"))
local WashLookDraw = require(script.Parent:WaitForChild("WashLookDraw"))
local WashView = require(script.Parent:WaitForChild("WashView"))
local WatchHand = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("WatchHand"))

local WashWatch = {}

-- a name the wash screen counts as the wash's own (WashScreenRules.washFx), so its room never hides what is in it
WashWatch.FOLDER = "CleanACat_Fx_WatchedWash"
-- the folder's attribute: the plot whose tub stands in it, so whoever draws other players' tubs leaves that one out
WashWatch.SLOT_ATTRIBUTE = "Slot"

local PIECES: { string } = { "Mud", "Tangle", "Claw" }

type Scene = {
	folder: Folder,
	model: Model,
	head: Instance?,
	params: RaycastParams,
	pieces: { [string]: { BasePart } },
	id: number,
	cat: string,
	spot: Vector3,
	wash: WashWatchRules.Wash, -- the newest one
	heardAt: number,
	-- where each stands now, on its way to the newest
	eye: Vector3,
	view: Vector3,
	at: Vector3,
	yaw: number,
	aim: Vector2?,
	drying: boolean,
	circle: boolean,
	looks: boolean, -- (ownerSpectateDirt) Spa/WashLookDraw has the cat
}

local scrub: any = nil
local listening = false
local watched: Player? = nil
local scene: Scene? = nil
local frame: RBXScriptConnection? = nil

local function yawOf(look: Vector3): number
	return math.atan2(-look.X, -look.Z)
end

local function partsIn(root: Instance): { BasePart }
	local parts: { BasePart } = {}
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			table.insert(parts, item :: BasePart)
		end
	end
	return parts
end

local function asset(name: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(name) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function still(root: Instance)
	for _, part in partsIn(root) do
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
	end
end

-- The washer's cat, as ScrubController builds him: only the dirt of his level, no fur puffs.
local function buildCat(
	template: Model,
	wash: WashWatchRules.Wash
): (Model, { [string]: { BasePart } })
	local model = template:Clone() :: Model
	local pieces: { [string]: { BasePart } } = { Mud = {}, Tangle = {}, Claw = {} }
	for _, item in model:GetDescendants() do
		if not item:IsA("Model") or not item:IsDescendantOf(model) then
			continue
		end
		local extra = wash.dirt > 0 and not DirtRules.keeps(DirtRules.pieceLevel(item), wash.dirt)
		if extra or ScrubRules.pieceNumber(item.Name, "Fluff") then
			item:Destroy()
			continue
		end
		for _, kind in PIECES do
			if ScrubRules.pieceNumber(item.Name, kind) then
				for _, part in partsIn(item) do
					table.insert(pieces[kind], part)
				end
			end
		end
	end
	still(model)
	return model, pieces
end

local function drop()
	local old = scene
	if old == nil then
		return
	end
	scene = nil
	local connection = frame
	frame = nil
	if connection then
		connection:Disconnect()
	end
	if old.drying then
		HandDryer.stop()
	end
	if old.circle then
		BeatCircles.close()
	end
	ToolOnCat.hide()
	ToolOnCat.hold(nil)
	WatchHand.set(nil, false)
	WashView.takeBack()
	WashLookDraw.close()
	old.folder:Destroy()
	local fill, bar = scrub.meter()
	UI.setWatchedWash(scrub.stage(), scrub.plan(), fill, bar, true)
end

local function shotOf(eye: Vector3, view: Vector3): CFrame
	return CFrame.lookAt(eye, eye + view)
end

local function spotOf(wash: WashWatchRules.Wash): CFrame
	return CFrame.lookAt(wash.spot, wash.spot + wash.facing)
end

-- The tool in the washer's hand, where their pointer is.
local function showTool(s: Scene, camera: Camera, aim: Vector2?)
	local wash = s.wash
	local middle = s.model:GetPivot().Position
	local dryer = wash.tool ~= nil and wash.tool == DryStepRules.TOOL
	if dryer ~= s.drying then
		s.drying = dryer and HandDryer.wait(s.model)
		if not dryer then
			HandDryer.stop()
		end
	end
	-- on the side the washer has it: from here a press near his middle can look like the other one
	local side = if wash.left then -1 else 1
	ToolOnCat.hold(side)
	if s.drying then
		HandDryer.hold(side)
	end
	-- the clipper stays by the next claw, wherever the pointer is
	if wash.stage == "claws" and wash.tool ~= nil and WashLookDraw.clip(wash.tool) then
		return
	end
	if aim == nil or wash.tool == nil or (dryer and not s.drying) then
		ToolOnCat.hide()
		if s.drying then
			HandDryer.blow(nil)
		end
		return
	end
	local view = camera.CFrame
	local toward: Vector3 = view:VectorToWorldSpace(WashWatchRules.toward(aim))
	local ray = Ray.new(view.Position, toward)
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 200, s.params)
	if dryer then
		ToolOnCat.hide()
		local spot: Vector3? = if hit
			then hit.Position
			else WashToolRules.depth(ray.Origin, ray.Direction, middle, view.LookVector)
		HandDryer.blow(if wash.down then spot else nil)
		return
	end
	-- "touch": the owner's own cursor stays as it is
	ToolOnCat.at(wash.tool, ray, hit, middle, s.head, "touch", true)
end

-- The perfume's next circle, closing as it does on the washer's screen.
local function showCircle(s: Scene, camera: Camera)
	local wash = s.wash
	local beat = wash.beat
	if beat == nil then
		if s.circle then
			s.circle = false
			BeatCircles.close()
		end
		return
	end
	if not BeatCircles.open() then
		return
	end
	s.circle = true
	local at = camera:WorldToScreenPoint(beat)
	BeatCircles.draw(1, if at.Z > 0 then Vector2.new(at.X, at.Y) else nil, {
		off = os.clock() - s.heardAt - wash.beatIn,
		mark = nil,
		since = 0,
		still = Comfort.reducedMotion(),
		pad = false,
	})
end

local function step(dt: number)
	local s = scene
	local camera = Workspace.CurrentCamera
	if s == nil then
		return
	end
	if
		camera == nil
		or os.clock() - s.heardAt > WashWatchRules.LOST
		or not LiveFlags.isOn(WashWatchRules.FLAG)
		or not WashView.lentNow()
	then
		drop()
		return
	end
	local wash = s.wash
	local share = WashWatchRules.follow(dt)
	if (wash.eye - s.eye).Magnitude > WashWatchRules.JUMP then
		s.eye, s.view = wash.eye, wash.view
	else
		s.eye = s.eye:Lerp(wash.eye, share)
		local view = s.view:Lerp(wash.view, share)
		s.view = if view.Magnitude > 0.1 then view.Unit else wash.view
	end
	s.at = s.at:Lerp(wash.at, share)
	local turn = (yawOf(wash.look) - s.yaw + math.pi) % (2 * math.pi) - math.pi
	s.yaw += turn * share
	s.model:PivotTo(CFrame.new(s.at) * CFrame.Angles(0, s.yaw, 0))
	local shot = shotOf(s.eye, s.view)
	WashView.lentShot(shot)

	local goal, aim = wash.aim, s.aim
	s.aim = if goal and aim
		then aim:Lerp(goal, WashWatchRules.follow(dt, WashWatchRules.AIM_EASE))
		else goal
	local now = s.aim
	WashLookDraw.step(dt)
	showTool(s, camera, now)
	showCircle(s, camera)
	if now then
		local way: Vector3 = shot:VectorToWorldSpace(WashWatchRules.toward(now))
		local at = camera:WorldToViewportPoint(shot.Position + way * 5)
		WatchHand.set(Vector2.new(at.X, at.Y), wash.down)
	else
		WatchHand.set(nil, false)
	end
end

-- What changes only from step to step: the list, the bar and what is still on him.
local function dress(s: Scene, was: WashWatchRules.Wash?)
	local wash = s.wash
	UI.setWatchedWash(wash.stage, wash.plan, if wash.bar then wash.fill else nil, wash.bar)
	if s.looks then
		WashLookDraw.show(wash)
		return
	end
	if was ~= nil and was.stage == wash.stage and #was.plan == #wash.plan then
		return
	end
	for _, kind in PIECES do
		local shown = WashWatchRules.shows(kind, wash.stage, wash.plan)
		for _, part in s.pieces[kind] do
			part.Transparency = if shown then 0 else 1
			part.CanQuery = shown
		end
	end
end

local function build(who: Player, wash: WashWatchRules.Wash)
	local template = asset(wash.cat)
	if template == nil then
		return -- not in yet (a stashed cat comes back when it is needed): the next wash tries again
	end
	local folder = Instance.new("Folder")
	folder.Name = WashWatch.FOLDER
	folder:SetAttribute(WashWatch.SLOT_ATTRIBUTE, SpaLayout.slotOf(who))
	local tubName = TubLookRules.asset(
		who:GetAttribute(TubLookRules.ATTRIBUTE),
		function(name: string): boolean
			return asset(name) ~= nil
		end
	)
	local tubAsset = asset(tubName)
	local tubModel: Model? = nil
	if tubAsset then
		local tub = tubAsset:Clone() :: Model
		tubModel = tub
		tub.Name = TubLookRules.BASE_ASSET -- as ScrubController's: Effects/TubLife moves its water by this name
		still(tub)
		tub:PivotTo(SpaLayout.tubSpot(who))
		tub.Parent = folder
	end
	local model, pieces = buildCat(template, wash)
	model:ScaleTo(wash.scale)
	local yaw = yawOf(wash.look)
	model:PivotTo(CFrame.new(wash.at) * CFrame.Angles(0, yaw, 0))
	local looks = wash.looks ~= nil
	if looks then
		WashLookDraw.open(model, tubModel, folder, wash.dirt) -- before he is seen: Effects/GrimeCoat looks then
	end
	model.Parent = folder
	folder.Parent = Workspace
	if not WashView.lend(spotOf(wash), model, shotOf(wash.eye, wash.view)) then
		WashLookDraw.close()
		folder:Destroy()
		return
	end
	local head: Instance? = nil
	for _, item in model:GetDescendants() do
		if item:IsA("Model") and string.match(item.Name, "_Head$") then
			head = item
			break
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	local made: Scene = {
		folder = folder,
		model = model,
		head = head,
		params = params,
		pieces = pieces,
		id = wash.id,
		cat = wash.cat,
		spot = wash.spot,
		wash = wash,
		heardAt = os.clock(),
		eye = wash.eye,
		view = wash.view,
		at = wash.at,
		yaw = yaw,
		aim = wash.aim,
		drying = false,
		circle = false,
		looks = looks,
	}
	scene = made
	dress(made, nil)
	frame = RunService.RenderStepped:Connect(step)
end

local function onWash(id: number, raw: unknown)
	local who = watched
	if who == nil or who.UserId ~= id then
		return -- the last player's, still on its way
	end
	local wash = if LiveFlags.isOn(WashWatchRules.FLAG) then WashWatchRules.read(raw) else nil
	if wash == nil then
		drop()
		return
	end
	if not LiveFlags.isOn(WashLookRules.FLAG) then
		wash.looks = nil
	end
	WashLookDraw.heard(wash)
	local s = scene
	if s and (s.id ~= wash.id or s.cat ~= wash.cat or s.looks ~= (wash.looks ~= nil)) then
		drop() -- the next cat, or the switch
		s = nil
	end
	if s == nil then
		if not WashView.active() then
			build(who, wash)
		end
		return
	end
	local was = s.wash
	s.wash = wash
	s.heardAt = os.clock()
	if wash.scale ~= was.scale then
		s.model:ScaleTo(wash.scale)
	end
	if (wash.spot - s.spot).Magnitude > 0.05 then
		s.spot = wash.spot
		WashView.lend(spotOf(wash), s.model, shotOf(wash.eye, wash.view)) -- a later step's station: the room follows
	end
	dress(s, was)
end

-- Listens from the first player watched on, so only the owner's device ever does.
local function listen()
	if listening then
		return
	end
	listening = true
	Remotes.event(WashWatchRules.WASH_REMOTE).OnClientEvent:Connect(onWash)
	Players.PlayerRemoving:Connect(function(who: Player)
		if who == watched then
			WashWatch.follow(nil)
		end
	end)
end

function WashWatch.follow(who: Player?)
	if who == watched or scrub == nil then
		return
	end
	watched = who
	WashLookDraw.forget(who)
	drop()
	if who then
		listen()
	end
end

function WashWatch.showing(): boolean
	return scene ~= nil
end

function WashWatch.start(scrubController: any)
	scrub = scrubController
end

return WashWatch
