--!strict
-- WashView: one place that holds the close-up wash view (Effects/WashCamera, framed on the tub) with the player's
-- own avatar hidden and walking paused, so two parts of the game that each want it cannot end it for the other. Each
-- caller holds it under its own reason, like ControlHold: the opening while Suds is set down and washed
-- (OpeningController, "opening"), and every cat in the tub with the switch washView on (ScrubController, "scrub").
-- The view eases in when the first reason holds and back out when none does, RELEASE_GRACE seconds later.
-- Why: Derek's dev test ("cleaning doesn't enter the minigame screen yet and your character gets in way"), and
-- Sync-Agent's run on 1a38eeb, where the second cat had no close-up view: the avatar stood behind the tub and the tool
-- tray covered the cat's lower half, so the wash could not be finished.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local BowTableRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BowTableRules"))
local ClawSnipRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ClawSnipRules"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local SpaLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SpaLayout"))
local WashNearRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WashNearRules"))
local WashScreenRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WashScreenRules"))

local Client = script.Parent.Parent
local CalmCamera = require(Client:WaitForChild("Effects"):WaitForChild("CalmCamera"))
local ControlHold = require(script.Parent:WaitForChild("ControlHold"))
local SteadyView = require(Client:WaitForChild("Effects"):WaitForChild("SteadyView"))
local WashCamera = require(Client:WaitForChild("Effects"):WaitForChild("WashCamera"))
local WashGlide = require(Client:WaitForChild("Effects"):WaitForChild("WashGlide"))

local HIDE_BIND = "CleanACat_WashHide"
local HOLD_REASON = "washView"
-- Seconds the view waits after its last reason lets go before it eases out. A reason that takes it again in that time
-- keeps the view up with no cut: Suds's "Open the spa!" lets go and the first customer's cat sits in the tub a moment
-- later (Sync-Agent's run on 507cdce: the avatar showed for one frame and the next cat's view cut in 20 ms later).
local RELEASE_GRACE = 0.4

local WashView = {}

WashView.RELEASE_GRACE = RELEASE_GRACE

local player = Players.LocalPlayer
local held: { [string]: boolean } = {}
local wash: WashCamera.Handle? = nil
local spot: CFrame? = nil -- what the shot frames (WashView.frame): nil is the tub
local framed: Model? = nil -- the cat the shot fits (WashView.frame); nil frames the spot alone
local hiddenParts: { BasePart } = {}
local hiddenDecals: { Decal } = {}
local hideConnection: RBXScriptConnection? = nil
local releaseTurn = 0 -- bumped whenever a waiting release is called off or replaced
local listeners: { () -> () } = {} -- WashView.onChanged: the view came up, went down or was framed elsewhere

-- WashView.setTransition: while set (the wash screen, switch washScreen), the view comes up and goes down under a
-- cover that this function plays; it calls swap once, while the screen is covered, and the camera cuts there.
-- (switch washGlide, issue 3147) With `glideAt` the cover is Effects/WashGlide's veil, full `glideAt` seconds from
-- now: the camera glides in before it and out after it instead of cutting.
type Cover = (swap: () -> (), glideAt: number?) -> ()
local transition: Cover? = nil
local entering = false -- a way in is waiting for its cover
-- (ownerSpectateWash, issue 4754) while the view is lent to another player's wash (WashView.lend): what this player's
-- own wash asked to have framed meanwhile, and where the camera was, both put back at the end
local lent: { spot: CFrame?, cat: Model?, home: CFrame? }? = nil
local gliding: WashCamera.Handle? = nil -- (washGlide) the way in's camera, easing before the room's swap
local homeLook: Vector3? = nil -- (washGlide) where the player's camera looked when the view came up
local homeFrame: CFrame? = nil -- (calmCamera) the player's camera when the view came up: where the way out ends

-- (switch openLook, issue 4483) turns the player's camera frame for the next way out (WashView.turnHome), or nil
local turnHome: ((CFrame) -> CFrame?)? = nil

local function glideOn(): boolean
	return LiveFlags.isOn(WashGlide.FLAG)
end

-- (switch washGlideAll, issue 3167) a turn over WashGlide.MAX_TURN swings round the cat instead of cutting, so the
-- first wash of a session glides as the later ones do. Reduced Motion still cuts.
local function swingOn(): boolean
	return glideOn() and LiveFlags.isOn(WashGlide.ALL_FLAG) and WashCamera.glides()
end

-- (switch calmCamera, issue 3181) glides take as long as their turn asks, a shot framed again on the same spot is
-- steered to instead of cut to, and the claw close-up stands a little higher with the claws in the middle of the
-- screen (Effects/CalmCamera).
local function calmOn(): boolean
	return LiveFlags.isOn(CalmCamera.FLAG)
end

-- (calmCamera) Seconds for a glide that turns the view `turn` degrees; nil with the switch off (the glide's own).
local function calmSeconds(turn: number): number?
	return if calmOn() then CalmCamera.secondsFor(turn) else nil
end

-- (calmCamera) Seconds for a swing round `around` from `from` to `to`, whose ends' views are `turn` degrees apart:
-- timed on how far the view turns along the swing itself. With the switch off, the swing's own (washGlideAll).
local function swingSeconds(from: CFrame, to: CFrame, around: Vector3, turn: number): number
	if not calmOn() then
		return WashGlide.secondsFor(turn)
	end
	-- the swing's own aims (Effects/WashCamera's orbit): each end looks as far ahead as it stands from the cat
	local fromAim = from.Position + from.LookVector * (from.Position - around).Magnitude
	local toAim = to.Position + to.LookVector * (to.Position - around).Magnitude
	local travel = CalmCamera.travel(function(k: number): Vector3
		return WashCamera.orbitAim(fromAim, toAim, k)
			- WashCamera.orbitPoint(from.Position, to.Position, around, k)
	end)
	return CalmCamera.secondsFor(math.max(travel, turn))
end

-- The height of `cat`'s eyes: the middle of the parts in his Eye1 and Eye2 Models (Model-Agent's names), or nil.
local function eyeHeight(cat: Model): number?
	local sum, count = 0, 0
	for _, item in cat:GetDescendants() do
		local name = item.Name
		if
			item:IsA("Model") and (string.sub(name, -4) == "Eye1" or string.sub(name, -4) == "Eye2")
		then
			for _, part in item:GetDescendants() do
				if part:IsA("BasePart") then
					sum += (part :: BasePart).Position.Y
					count += 1
				end
			end
		end
	end
	return if count > 0 then sum / count else nil
end

-- The way the cat faced when the shot first framed him on `where`. The shot keeps it while he turns in the tub (switch
-- washSides, issue 899: he turns half way through a step to show another side), so a step that frames him mid-turn
-- never swings the camera round. A new cat or another spot takes his facing afresh.
local faced: { cat: Model, at: Vector3, look: Vector3 }? = nil
local function facingOf(cat: Model, where: CFrame): Vector3
	local was = faced
	if was and was.cat == cat and (was.at - where.Position).Magnitude < 0.5 then
		return was.look
	end
	local look = cat:GetPivot().LookVector
	faced = { cat = cat, at = where.Position, look = look }
	return look
end

-- (switch viewSteady, issue 4011; Derek 2026-12-22: "sometimes camera slightly moved to side when clicked") The wide
-- shot last measured on a cat: that cat, the spot he sat on and the screen it was measured for. The shot is measured
-- once for a cat on a spot and kept for his whole wash (measured again each time it was asked for, with foam on him
-- or half turned, it came out a little off, so the way back from the claw close-up rested somewhere new). A spot
-- with no cat on it keeps the last cat's shot: the way in glides to where the next cat will be framed, not to the
-- empty tub's shot 1.5 to 3.5 studs nearer, and the end of a wash does not steer there before the glide out.
local seen: { cat: Model, at: Vector3, screen: Vector2, shot: CFrame }? = nil
-- (viewSteady) the shot the camera was last sent to, while the view is up or on its way in
local aimed: CFrame? = nil

local function steadyOn(): boolean
	return LiveFlags.isOn(SteadyView.FLAG)
end

-- (viewSteady) Is `shot` the same view as the one the camera was last sent to (Effects/SteadyView.same)? Asking for
-- it again then moves nothing: no ease starts over for a shot a hair off the one held.
local function restsOn(shot: CFrame): boolean
	local was = aimed
	return was ~= nil
		and steadyOn()
		and SteadyView.same(was.Position, was.LookVector, shot.Position, shot.LookVector)
end

-- (switch washNear, issue 4629) Is this a phone whose wash frames the cat larger? Only with the tool table on the
-- screen's right and the photo camera on its left (toolTableRight): the room beside him is worked out for those.
function WashView.near(): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil
		and LiveFlags.isOn(WashNearRules.FLAG)
		and LiveFlags.isOn(BowTableRules.RIGHT_FLAG)
		and WashNearRules.phone(UserInputService.TouchEnabled, camera.ViewportSize)
end

-- The shot for `where` and its cat: with the wash screen (switch washScreen) a front view at his eye level
-- (WashScreenRules.frontFrom), else Effects/WashCamera's.
local function shotFor(where: CFrame, cat: Model?): CFrame
	if not WashScreenRules.on(LiveFlags.isOn) then
		return WashCamera.shot(where, cat)
	end
	-- (viewSteady) the shot kept for this spot on this screen, if any
	local steady = steadyOn()
	local screen = Workspace.CurrentCamera
	local kept = if steady then seen else nil
	if
		kept
		and (
			screen == nil
			or kept.screen ~= screen.ViewportSize
			or (kept.at - where.Position).Magnitude >= 0.5
		)
	then
		kept = nil
	end
	if cat and cat.Parent then
		if kept and kept.cat == cat then
			return kept.shot
		end
		local box, size = cat:GetBoundingBox()
		-- (issue 924) framed smaller and a little lower than the old shot, clear of the step dots and the tool tray
		local fov = WashCamera.SCENE.fov
		-- (switch washNear, issue 4629) larger on a phone, as close as the tool table and the photo camera allow
		local fill = if screen and WashView.near()
			then WashNearRules.fill(size.Y, fov, screen.ViewportSize)
			else nil
		local drop = if fill then WashNearRules.drop(fill) else nil
		local distance = WashScreenRules.frontDistance(size.Y, fov, fill)
		local look = box.Position + Vector3.yAxis * WashScreenRules.frontLookUp(distance, fov, drop)
		local from = WashScreenRules.frontFrom(look, facingOf(cat, where), distance, eyeHeight(cat))
		-- (switch toolTableRight, issue 2599) the tool table stands on the cat's right: on a narrow screen the shot
		-- slides right just enough that its far end stays on the screen (BowTableRules.rightPan; none on 16:9)
		local camera = Workspace.CurrentCamera
		if camera and LiveFlags.isOn(BowTableRules.RIGHT_FLAG) then
			local flat = Vector3.new(look.X - from.X, 0, look.Z - from.Z)
			if flat.Magnitude > 0.01 then
				local pan = if fill
					then WashNearRules.pan(flat.Magnitude, fov, camera.ViewportSize)
					else BowTableRules.rightPan(flat.Magnitude, fov, camera.ViewportSize)
				local right = flat.Unit:Cross(Vector3.yAxis) * pan
				from += right
				look += right
			end
		end
		local shot = CFrame.lookAt(from, look)
		if steady and screen then
			-- (viewSteady) a cat framed like the last one on this spot keeps that shot, so the camera does not move
			-- when he sits down
			if
				kept
				and SteadyView.same(
					kept.shot.Position,
					kept.shot.LookVector,
					shot.Position,
					shot.LookVector
				)
			then
				shot = kept.shot
			end
			seen = { cat = cat, at = where.Position, screen = screen.ViewportSize, shot = shot }
		end
		return shot
	end
	if kept then
		return kept.shot -- (viewSteady) no cat on the spot: the last cat's shot
	end
	local look = where.Position + Vector3.yAxis * WashCamera.SCENE.lookUp
	return CFrame.lookAt(
		WashScreenRules.frontFrom(look, where.LookVector, WashCamera.sceneDistance(), nil),
		look
	)
end

-- (switch clawSnip, issue 1262) a close-up on one paw (WashView.closeUp), or nil for the shot as framed
local close: Vector3? = nil
-- (stepsFinish, issue 3163) the close-up's own shot, framed by the caller on every paw still to do, or nil
local closeShot: CFrame? = nil

-- The shot now: as framed, or moved in on the paw the claw step works on.
local function shotNow(): CFrame
	local shot = shotFor(spot or SpaLayout.tubSpot(), framed)
	local target = close
	if target == nil then
		return shot
	end
	local own = closeShot
	if own then
		if calmOn() then
			-- (calmCamera) from a little higher, the claws in the middle of the screen
			local eye, look =
				CalmCamera.closeUp(own.Position, own.LookVector, own.UpVector, target.Y)
			if eye and look then
				return CFrame.lookAt(eye, look)
			end
		end
		return own
	end
	local aim = ClawSnipRules.closeAim(target)
	return CFrame.lookAt(ClawSnipRules.closeEye(aim, shot.Position), aim)
end

-- (washGlideAll) The point a big turn swings round: the framed cat's middle, else the spot's look point.
local function focus(): Vector3
	local cat = framed
	if cat and cat.Parent then
		local box = cat:GetBoundingBox()
		return box.Position
	end
	return (spot or SpaLayout.tubSpot()).Position + Vector3.yAxis * WashCamera.SCENE.lookUp
end

local function changed()
	for _, listener in listeners do
		task.spawn(listener)
	end
end

-- The player's own avatar is hidden on their screen while the view is up: it stands by the tub, so it would sit
-- between the camera and the cat. Only on this device; everyone else still sees it. Set every frame after the camera,
-- because Roblox's camera scripts set the same fade themselves.
local function hideCharacter(hide: boolean)
	if hideConnection then
		hideConnection:Disconnect()
		hideConnection = nil
	end
	pcall(function()
		RunService:UnbindFromRenderStep(HIDE_BIND)
	end)
	for _, part in hiddenParts do
		part.LocalTransparencyModifier = 0
	end
	for _, decal in hiddenDecals do
		decal.LocalTransparencyModifier = 0
	end
	table.clear(hiddenParts)
	table.clear(hiddenDecals)
	local character = player.Character
	if not hide or character == nil then
		return
	end
	local function add(item: Instance)
		if item:IsA("BasePart") then
			table.insert(hiddenParts, item :: BasePart)
		elseif item:IsA("Decal") then
			table.insert(hiddenDecals, item :: Decal)
		end
	end
	for _, item in character:GetDescendants() do
		add(item)
	end
	hideConnection = character.DescendantAdded:Connect(add)
	RunService:BindToRenderStep(HIDE_BIND, Enum.RenderPriority.Camera.Value + 2, function()
		for _, part in hiddenParts do
			part.LocalTransparencyModifier = 1
		end
		for _, decal in hiddenDecals do
			decal.LocalTransparencyModifier = 1
		end
	end)
end

local function release(onDone: (() -> ())?)
	local view = wash
	wash = nil
	close = nil
	closeShot = nil
	aimed = nil
	local cover = transition
	local turner, was = turnHome, homeFrame
	turnHome = nil
	if view and cover and glideOn() then
		-- (openLook) the way out ends facing the counter instead of where the player's camera looked on the way in
		local turned = if turner and was then turner(was) else nil
		if turned then
			homeFrame = turned
			homeLook = turned.LookVector
		end
		-- (washGlide) the spa comes back under the veil, then the camera glides back to the player as it falls; the
		-- controls come back once the camera is there. A big turn or Reduced Motion cuts under the veil instead.
		local camera = Workspace.CurrentCamera
		local look = homeLook
		local turn = if camera and look
			then WashGlide.turn((camera :: Camera).CFrame.LookVector, look :: Vector3)
			else 0
		local cut = not WashCamera.glides()
			or camera == nil
			or look == nil
			or turn > WashGlide.MAX_TURN
		-- (washGlideAll) a big turn swings back round the cat instead
		local swing = cut and camera ~= nil and look ~= nil and swingOn()
		local around = if swing then focus() else nil
		-- (calmCamera) the way out takes as long as its own turn asks
		local home = homeFrame
		local swingTime = if swing
				and camera
				and around
				and home
				and calmOn()
			then swingSeconds(camera.CFrame, home, around, turn)
			else WashGlide.secondsFor(turn)
		local backTime = calmSeconds(turn)
		cover(function()
			hideCharacter(false)
			changed()
			local function back()
				if wash == nil and not entering then
					ControlHold.set(HOLD_REASON, false)
				end
				if onDone then
					onDone()
				end
			end
			if swing then
				view.exit(back, around, swingTime, turned)
			elseif cut then
				view.destroy()
				if camera and turned then
					camera.CFrame = turned
				end
				task.defer(back)
			else
				view.exit(back, nil, backTime, turned)
			end
		end, WashGlide.VEIL_IN)
		return
	end
	if view and cover then
		-- the wash screen: everything comes back at once under the cover, the camera cut back with it
		cover(function()
			view.destroy()
			hideCharacter(false)
			if wash == nil and not entering then
				ControlHold.set(HOLD_REASON, false)
			end
			changed()
			if onDone then
				task.defer(onDone)
			end
		end)
		return
	end
	if view then
		view.exit(onDone)
	elseif onDone then
		task.defer(onDone)
	end
	hideCharacter(false)
	ControlHold.set(HOLD_REASON, false)
	if view then
		changed()
	end
end

-- (washGlide) Starts the camera's glide into the shot and says when the veil must be full: once the camera is inside
-- the room's walls, so the room never shows from outside. A turn over WashGlide.MAX_TURN or Reduced Motion does not
-- glide: the camera cuts under the full veil instead (swapIn makes it there).
local function glideIn(): number
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return WashGlide.VEIL_IN
	end
	local from = camera.CFrame
	local shot = shotNow()
	aimed = shot
	homeLook = from.LookVector
	homeFrame = from
	local old = gliding
	gliding = nil
	if old then
		old.destroy()
	end
	local turn = WashGlide.turn(from.LookVector, shot.LookVector)
	local room = spot or SpaLayout.tubSpot()
	if WashCamera.glides() and turn > WashGlide.MAX_TURN and swingOn() then
		-- (washGlideAll) swings round the cat at the glide's turning speed; the veil is full once the swing is
		-- inside the room's walls for good
		local around = focus()
		local seconds = swingSeconds(from, shot, around, turn)
		gliding = WashCamera.enter(shot, nil, true, seconds, around)
		return WashGlide.swapAt(
			WashGlide.firstInsideAlong(function(k: number): Vector3
				return WashCamera.orbitPoint(from.Position, shot.Position, around, k)
			end, room.Position, room.LookVector),
			seconds
		)
	end
	if not WashCamera.glides() or turn > WashGlide.MAX_TURN then
		return WashGlide.VEIL_IN
	end
	-- (calmCamera) a bigger turn takes longer; the veil is timed on the same length
	local seconds = calmSeconds(turn) or WashGlide.SECONDS
	gliding = WashCamera.enter(shot, nil, true, seconds)
	return WashGlide.swapAt(
		WashGlide.firstInside(from.Position, shot.Position, room.Position, room.LookVector),
		seconds
	)
end

local function apply()
	if lent then
		return -- another player's wash is on the screen: this one waits for WashView.takeBack
	end
	local want = next(held) ~= nil
	releaseTurn += 1 -- any release still waiting is called off; it is set again below if it is still wanted
	if want == (wash ~= nil) then
		return
	end
	if want then
		if entering then
			return -- its cover is already on the way
		end
		ControlHold.set(HOLD_REASON, true)
		local cover = transition
		local function swapIn()
			entering = false
			local glided = gliding
			gliding = nil
			if wash ~= nil or next(held) == nil then
				if glided then
					glided.destroy()
				end
				if wash == nil then
					ControlHold.set(HOLD_REASON, false)
				end
				return
			end
			if glided then
				wash = glided
			else
				local shot = shotNow()
				aimed = shot
				wash = WashCamera.enter(shot, nil, cover ~= nil)
			end
			hideCharacter(true)
			changed()
		end
		if cover and glideOn() then
			entering = true
			cover(swapIn, glideIn())
		elseif cover then
			entering = true
			cover(swapIn)
		else
			swapIn()
		end
	else
		local turn = releaseTurn
		task.delay(RELEASE_GRACE, function()
			if turn == releaseTurn and next(held) == nil then
				release()
			end
		end)
	end
end

-- Holds (true) or lets go of (false) the close-up wash view for `reason`. Letting go with `onDone` eases out at once,
-- with no grace, when no other reason holds the view, and runs onDone once the camera is back with the player: what
-- comes next waits for the ease (Suds's "Open the spa!", then the first customer). onDone always runs once, deferred,
-- also when the view stays up for another reason or was not up.
function WashView.set(reason: string, on: boolean, onDone: (() -> ())?)
	if on then
		held[reason] = true
	else
		held[reason] = nil
	end
	if onDone ~= nil and not on and next(held) == nil and wash ~= nil and lent == nil then
		releaseTurn += 1
		release(onDone)
		return
	end
	apply()
	if onDone then
		task.defer(onDone)
	end
end

-- (switch openLook, issue 4483) The next way out ends at `turn(frame)`, given the player's own camera frame, instead of
-- at that frame; with a nil answer, or no glide (washGlide off), it goes back as always. For one way out only,
-- and only the one of the view up now: with none up (a reset while the naming card was open) nothing is kept, so a
-- later wash never turns.
function WashView.turnHome(turn: ((CFrame) -> CFrame?)?)
	turnHome = if wash ~= nil then turn else nil
end

-- Frames the view on `where` (a spot on the floor that faces the player, like SpaLayout.tubSpot), or back on the
-- tub with nil: a cat at a later step's station is washed there in the same close-up (Sync-Agent's run on
-- f01718c: with the view dropped, the Pawdicure's paws were 10 px behind the avatar). An open view eases over.
-- `cat` is the cat on that spot: with the wash scene (switch washScene) the shot fits his own size, so a station's
-- seat height never pushes him up under the step dots (Motion-FX, #416).
-- (switch calmCamera, issue 3181) Framed again on the spot it is on (the cat has sat down in the tub the glide was
-- already heading for), the camera is steered to the new shot, the glide on its way in too, instead of cut there.
-- (switch viewSteady, issue 4011) Framed again on the view the camera already holds or heads for (the next cat is
-- framed like the last one, or the wash ended and the spot is empty), the camera is not moved at all.
function WashView.frame(where: CFrame?, cat: Model?)
	local guest = lent
	if guest then
		guest.spot, guest.cat = where, cat
		return
	end
	local was = spot or SpaLayout.tubSpot()
	local now = where or SpaLayout.tubSpot()
	spot = where
	framed = cat
	local view = wash
	local moving = view or gliding
	if moving == nil then
		return
	end
	local shot = shotNow()
	if restsOn(shot) then
		if view then
			changed()
		end
		return
	end
	local calm = calmOn() and (was.Position - now.Position).Magnitude < 0.5
	if calm and moving.steer(shot, CalmCamera.STEER_SECONDS) then
		aimed = shot
		if view then
			changed()
		end
		return
	end
	if view then
		view.moveTo(shot)
		aimed = shot
		changed()
	end
end

-- (switch clawSnip, issue 1262) Eases the open view in on `target` (a paw, in the world), seen from the framed shot's
-- side and a little above it (ClawSnipRules.closeEye), or back to the framed shot with nil. The spot does not change,
-- so the wash screen's room stays where it is.
-- The move eases (moveTo's glide) even when the wash screen's cover made the view's other moves cuts: Sync on #1319
-- saw the close-up and the move to the next paw jump in one frame. Asking again for the shot it already holds does
-- nothing, so a step that clears a close-up that is not there never restarts the camera's ease.
-- (stepsFinish, issue 3163) With `shot`, the close-up stands there instead (Shared.StepsFinishRules.clawShot).
-- (switch viewSteady, issue 4011) A close-up taken again that is the same view as the one held (the cat moved a hair
-- and stood again) leaves the camera where it is: no ease starts over under the player's taps.
function WashView.closeUp(target: Vector3?, shot: CFrame?)
	if lent then
		return
	end
	local own = if target then shot else nil
	if target == close and own == closeShot then
		return
	end
	close = target
	closeShot = own
	local view = wash
	if view then
		local to = shotNow()
		if restsOn(to) then
			return
		end
		view.moveTo(to, ClawSnipRules.GLIDE)
		aimed = to
	end
end

-- Is the view moved in on a paw now (WashView.closeUp)?
function WashView.closedUp(): boolean
	return close ~= nil
end

-- Sets (or clears, with nil) the cover the view comes up and goes down under: cover(swap, glideAt?) plays it and calls
-- swap exactly once while the screen is covered (WashScreenController, switch washScreen: Motion-FX's bubble wipe, or
-- with washGlide and `glideAt` the glide's veil, full `glideAt` seconds from now).
function WashView.setTransition(cover: Cover?)
	transition = cover
end

-- The spot the shot frames now (a later step's station, else the tub) and the cat it fits, if any.
function WashView.framing(): (CFrame, Model?)
	return spot or SpaLayout.tubSpot(), framed
end

-- (bowTableSeen, issue 1868) The camera's place for the framed shot while the view is up, or nil: where it rests,
-- not where it is this frame, so a caller can stand something in front of it while it still eases in or is moved in
-- on a paw.
function WashView.shot(): CFrame?
	if wash == nil then
		return nil
	end
	return shotFor(spot or SpaLayout.tubSpot(), framed)
end

-- (switch ownerSpectateWash, issue 4754) Lends the view to another player's wash (Spa/WashWatch): it comes up at once,
-- with no cover and no glide, on `where` and `cat`, seen from `shot`; asked again it moves to another spot, with the
-- room. False, with nothing done, while this player's own wash holds the view or is on its way in.
function WashView.lend(where: CFrame, cat: Model, shot: CFrame): boolean
	local guest = lent
	if guest == nil and (wash ~= nil or entering or gliding ~= nil or next(held) ~= nil) then
		return false
	end
	local camera = Workspace.CurrentCamera
	lent = guest or { spot = spot, cat = framed, home = if camera then camera.CFrame else nil }
	spot, framed = where, cat
	if wash == nil then
		releaseTurn += 1
		ControlHold.set(HOLD_REASON, true)
		wash = WashCamera.enter(shot, nil, true)
		hideCharacter(true)
	end
	changed()
	return true
end

-- Puts the lent view's camera at `shot`, this frame. The caller does the smoothing.
function WashView.lentShot(shot: CFrame)
	local view = wash
	if view and lent then
		view.moveTo(shot)
	end
end

-- Is the view up for another player's wash?
function WashView.lentNow(): boolean
	return lent ~= nil
end

-- Ends the lending at once: the camera goes back to whoever has it (SpectateController), and a wash of this player's
-- own that asked for the view meanwhile gets it.
function WashView.takeBack()
	local guest = lent
	if guest == nil then
		return
	end
	lent = nil
	spot, framed = guest.spot, guest.cat
	local view = wash
	wash = nil
	aimed = nil
	if view then
		view.destroy()
		local camera = Workspace.CurrentCamera
		if camera and guest.home then
			camera.CFrame = guest.home :: CFrame
		end
		hideCharacter(false)
		ControlHold.set(HOLD_REASON, false)
		changed()
	end
	apply()
end

-- fn() runs (spawned) each time the view comes up, goes down, or is framed on another spot while up. Read
-- WashView.active() and WashView.framing() in it. WashScreenController (switch washScreen) builds its room from it.
function WashView.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

-- Is the view held for `reason`?
function WashView.holds(reason: string): boolean
	return held[reason] == true
end

-- Is the view up for any reason?
function WashView.active(): boolean
	return wash ~= nil
end

-- A new character (a reset) starts with no view: the camera goes back at once and nothing holds it.
player.CharacterAdded:Connect(function()
	releaseTurn += 1
	turnHome = nil
	entering = false
	table.clear(held)
	local guest = lent
	lent = nil
	if guest then
		spot, framed = guest.spot, guest.cat
	end
	local glided = gliding
	gliding = nil
	if glided then
		glided.destroy()
	end
	local view = wash
	wash = nil
	aimed = nil
	if view then
		view.destroy()
	end
	hideCharacter(false)
	ControlHold.set(HOLD_REASON, false)
	if view then
		changed()
	end
end)

return WashView
