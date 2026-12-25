--!strict
-- WashCamera: the close-up wash view (Derek 2026-11-24: "after you place him in the tub it should switch to the
-- minigame view ... thats how we introduce the cleaning mechanics"). The camera eases from the player's view into a
-- framed shot of the tub over SECONDS, holds there while the wash is taught, then eases back to the player's view
-- and hands the camera back. Reduced Motion (or Less screen shake) cuts instead of easing.
--
-- Client only. When to go in and out is Gameplay's (after the kitten is in the tub, and on "Open the spa!"); this
-- module only moves the camera. ScrubController holds the camera still while a finger is on the cat; it saves and
-- restores the camera type, so that keeps working inside this shot.
--
-- API
--   WashCamera.shot(tub) -> CFrame        the framed shot for a tub spot (in front of it, above, looking down at it)
--   WashCamera.enter(shot, onDone?, cut?, glide?, around?) -> Handle
--       eases into `shot` (a camera CFrame, usually WashCamera.shot(SpaLayout.tubSpot())); onDone when it is there;
--       with `cut` every move of the handle cuts instead (the wash screen, under its wipe); with `glide` (seconds,
--       switch washGlide, issue 3147) the way in and the way out ease over that time even on a cut handle, while a
--       station move still cuts (Reduced Motion cuts them all); with `around` (a point, switch washGlideAll, issue
--       3167) the way in swings round that point (orbitPoint) instead of moving straight
--   WashCamera.glides() -> boolean        may a move ease now (false under Reduced Motion)
--   handle.exit(onDone?, around?, seconds?)   eases back to where the player's camera was and gives it back; onDone
--                          when it is back. (washGlideAll) With `around` it swings round that point over `seconds`
--                          (eased even on a cut handle; Reduced Motion still cuts)
--   WashCamera.orbitPoint(from, to, around, k) -> Vector3   (washGlideAll) the camera's place `k` (0 to 1, eased) of
--                          the way round `around` from `from` to `to`: its bearing turns evenly, its distance closes in
--                          early and its height moves evenly; pure
--   WashCamera.orbitAim(fromAim, toAim, k) -> Vector3   where the swinging camera looks: the two ends' aims blended;
--                          pure
--   handle.moveTo(shot, glide)    eases from where the camera is now to another shot (a later step's station), the same
--                          ease as the way in; the exit still goes back to the player's own camera. Nothing while
--                          leaving: the exit always wins. With glide it eases even on a cut handle (Reduced Motion
--                          still cuts)
--   handle.steer(shot, seconds) -> boolean   (switch calmCamera, issue 3181) eases the end of the move under way over
--                          to `shot` in `seconds` while the camera keeps going, or eases there from rest once it has
--                          arrived, also on a cut handle: for a shot framed again on the same spot, in place of the
--                          cut moveTo makes there. False (and nothing done) while leaving, under Reduced Motion, or
--                          when `shot` is not near the move's end (CalmCamera.steers): the caller uses moveTo
--   WashCamera.retarget(move, from, shot, now) -> Move?   the move moveTo starts, or nil while leaving; pure, for
--                          the specs
--   handle.destroy()       gives the camera back at once
--   WashCamera.shot(tub, cat?) -> CFrame  as above; with washScene on, the scene's shot, framed on `cat` when given
--   WashCamera.sceneShot(tub) -> CFrame   the wash scene's tighter shot (switch `washScene`); shot() uses it when on
--   WashCamera.sceneShotOn(spot, cat) -> CFrame  the scene's shot framed on the cat's bounding box, from in front of
--                          `spot` (its LookVector: the side the cat's face is on)
--   WashCamera.sceneDistanceFor(boxHeight) -> number  the scene's camera distance for a cat whose bounding box is
--                          `boxHeight` tall; pure, for the specs
--   WashCamera.sceneDistance() -> number  how far the scene's camera sits from where it looks; pure, for the specs
--   WashCamera.sceneFill(height, distance) -> number  the share of the screen's height a `height` stud cat fills at
--                          `distance` with the scene's field of view; pure, for the specs
--
-- The wash scene (Derek's dev test 2026-11-24: "it stays zoomed out at your normal character view it should be a
-- seperate view like my pet salon"), behind `washScene`: the camera comes in close and a little high, the field of
-- view narrows from the player's to SCENE.fov so the cat fills about SCENE.fill of the screen's height, and a soft
-- depth of field blurs the room behind the tub (lighter on the low tier, which is every phone; Roblox itself drops
-- the effect at low graphics quality). Both ease with the camera and go back on the exit. Given the cat, shot()
-- frames his own bounding box, so a station that seats him higher or lower than the tub frames him the same; station
-- steps reach it through moveTo with shot(), so they match. The switch
-- counts only once LiveFlags lists it as off by default: until then a missing key would read as on.
--   Each onDone fires exactly once, deferred, also when exit is called twice or the handle is destroyed first.
--
-- The fill light (issue 2063): every cat looked darker and greyer in the tub than on his card (Peaches grey instead of
-- peach, Jellybean navy instead of lavender; Sync-Agent's takes on 77bec4d). The cause is the light, not the models:
-- the shot looks at the cat's face from the side the sun does not reach, so the faces the camera sees get only the
-- sky's lilac ambient (Effects/Sky) under its lower exposure, which turns a pale warm coat into a dull grey (Peaches'
-- face measured 155, 139, 139 against his 237, 187, 161). The card pictures are lit from the front. So while the view
-- is up a soft warm light sits at the camera, with no shadows, and reaches just past the cat: it lights what the
-- camera sees the way the card's front light does, for every cat and every station, and fades with each ease. The
-- room behind the cat is past its range, so the scene keeps its look. FILL holds its numbers. Behind the switch
-- `tubFill` (FILL_FLAG), off by default, like `washScene` listed in LiveFlags before it counts.
--   WashCamera.fillBrightness(k) -> number  the fill light's brightness `k` (0 to 1) of the way into the view; pure
--
-- Sharp wash room (issue 2478, Derek on dev 2026-12-09: "the spa/tub area to glow to bright during minigame"). The
-- blur and the fill were tuned before the wash screen (switch washScreen) put a small clean room around the shot.
-- Inside that room the blur had nothing busy left to hide: it softened the whole room, walls 4 to 13 studs behind
-- the cat, and its focus sat at the 3.5 stud scene distance, not the cat's own, so pale edges haloed. The fill at
-- 1.6 and 13 studs reached the tool table, the tub's front and the floor as well as the cat, and pushed a cream
-- coat toward white. Behind `washSharp` (SHARP_FLAG), off by default: while washScreen is on there is no blur, and
-- the fill uses FILL_SHARP (softer, shorter: the cat and his rim only). Without washScreen (the cat over the busy
-- spa) the blur stays as it was.
--   WashCamera.blurFor(scene, sharpRoom, tier) -> number  the blur's far intensity for the view; pure
--   WashCamera.fillFor(sharp) -> {brightness, range, color}  the fill light's numbers; pure
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CalmCamera = require(script.Parent:WaitForChild("CalmCamera"))
local Effects = require(script.Parent)

local WashCamera = {}

WashCamera.SECONDS = 0.6 -- each ease, in and out (Derek's ask, about 0.6 s)
-- The shot, in the tub spot's space: in front of the tub (its LookVector), above it, looking at a point a little
-- above its seat so the whole cat and the tub's rim are in frame on a phone.
WashCamera.SHOT = table.freeze({ ahead = 6.5, up = 5, lookUp = 1.2 })

-- The wash scene. `height` is a cat in the tub: the 2 stud tall models at the tub's CAT_SCALE 1.5 (ScrubController),
-- ears included. The camera looks at `lookUp` over the tub spot (a little under the cat's middle, so the tub's rim
-- shows), from `pitch` degrees above level, at the distance that makes the cat `fill` of the screen's height with
-- `fov` (vertical degrees; the player's camera is 70). The narrower view keeps him big without the camera inside the
-- tub's rim, and flattens the room behind him.
WashCamera.SCENE = table.freeze({
	-- Sync-Agent on 542efbc (iPhone 12 frame): at height 3 the cat filled 0.645 against the 0.55 aim, so on screen he
	-- reads as 3.5 studs; the step pips sat over his ears and the Pawdicure's station hid his claws. 3.5 sets the fill
	-- right (the camera about 17 percent further out), a higher look point drops him under the pips, and a steeper
	-- pitch sees over a station's rim to his paws.
	height = 3.5,
	-- 0.55 framed on his box read 0.57 to 0.63 (Sync-Agent, 5781142: suds and fluff widen him at the Bubble Bath),
	-- so the aim sits a little lower and lands inside 0.5 to 0.6 at every station
	fill = 0.52,
	fov = 50,
	pitch = 38,
	lookUp = 2.9,
	blur = 0.5, -- the depth of field's far intensity, everything past the tub
	blurLow = 0.3, -- the same on the low tier (phones): lighter, so it costs less (Sync-Agent: phones had none)
	-- On screen a cat in the tub reads as this much taller than his bounding box (his ears and the view's slant:
	-- Sync-Agent measured 0.645 for a 3 stud box framed as 3), so a shot framed on a box scales by it.
	boxToScreen = 3.5 / 3,
	-- framed on his box, the camera looks this far over its middle, so he sits a little lower on screen, clear of
	-- the step dots (they touched his ears at the Bubble Bath and were 4 to 6 px clear elsewhere)
	boxLookAbove = 0.3,
	focusRadius = 3, -- studs around the cat kept sharp
})
WashCamera.FLAG = "washScene"
WashCamera.FILL_FLAG = "tubFill" -- the fill light below (issue 2063); off by default
WashCamera.SHARP_FLAG = "washSharp" -- no blur in the wash screen's room, a softer fill (issue 2478); off by default
WashCamera.SCREEN_FLAG = "washScreen" -- the wash screen's own clean room (WashScreenRules.FLAG)

-- The fill light (issue 2063): a PointLight at the camera. The shots sit 6.5 to 9 studs from the cat (the scene's
-- distance for a 3 to 3.5 stud box, the old close-up 7.5), so `range` reaches the whole cat and his tub and stops
-- before the room's back wall. `color` is the sun's own warm tint (Sky's ColorShift_Top), so a coat keeps its hue.
WashCamera.FILL = table.freeze({
	brightness = 1.6,
	range = 13,
	color = Color3.fromRGB(255, 236, 214),
})

-- The fill under washSharp (issue 2478): half the brightness, so a cream coat stays cream instead of clipping, and a
-- range that stops just past the far side of a cat 6.5 to 9 studs out (2 studs of room), well short of the walls.
WashCamera.FILL_SHARP = table.freeze({
	brightness = 0.8,
	range = 11,
	color = Color3.fromRGB(255, 236, 214),
})

function WashCamera.fillFor(sharp: boolean): typeof(WashCamera.FILL)
	return if sharp then WashCamera.FILL_SHARP else WashCamera.FILL
end

-- The depth of field's far intensity: none without the scene; none in the wash screen's clean room under washSharp
-- (`sharpRoom`); else the tier's.
function WashCamera.blurFor(scene: boolean, sharpRoom: boolean, tier: string): number
	if not scene or sharpRoom then
		return 0
	end
	return if tier == "low" then WashCamera.SCENE.blurLow else WashCamera.SCENE.blur
end

local BIND_NAME = "CleanACat_WashCamera"
local BLUR_NAME = "CleanACat_WashSceneBlur"
local FILL_NAME = "CleanACat_WashFill"

local function flagOn(key: string): boolean
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local module = shared and shared:FindFirstChild("LiveFlags")
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(function(): boolean
			local flags = require(module) :: any
			-- a key LiveFlags doesn't list as off by default reads as on, so it must be listed first
			return flags.OFF_BY_DEFAULT[key] == true and flags.isOn(key) == true
		end)
		return ok and result == true
	end
	return false
end

local function sceneOn(): boolean
	return flagOn(WashCamera.FLAG)
end

function WashCamera.sceneFill(height: number, distance: number): number
	return height / (2 * distance * math.tan(math.rad(WashCamera.SCENE.fov) / 2))
end

function WashCamera.sceneDistance(): number
	local s = WashCamera.SCENE
	return s.height / (s.fill * 2 * math.tan(math.rad(s.fov) / 2))
end

function WashCamera.sceneDistanceFor(boxHeight: number): number
	local s = WashCamera.SCENE
	return boxHeight * s.boxToScreen / (s.fill * 2 * math.tan(math.rad(s.fov) / 2))
end

-- Framed on the cat: his bounding box's middle, at the distance that makes him `fill` of the screen, from in front
-- of `spot` and `pitch` up, looking `boxLookAbove` over the middle.
function WashCamera.sceneShotOn(spot: CFrame, cat: Model): CFrame
	local s = WashCamera.SCENE
	local box, size = cat:GetBoundingBox()
	local d = WashCamera.sceneDistanceFor(size.Y)
	local look = box.Position + Vector3.yAxis * s.boxLookAbove
	local flat = Vector3.new(spot.LookVector.X, 0, spot.LookVector.Z)
	local ahead = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	local pitch = math.rad(s.pitch)
	return CFrame.lookAt(
		look + ahead * (d * math.cos(pitch)) + Vector3.yAxis * (d * math.sin(pitch)),
		look
	)
end

function WashCamera.sceneShot(tub: CFrame): CFrame
	local s = WashCamera.SCENE
	local d = WashCamera.sceneDistance()
	local look = tub.Position + Vector3.yAxis * s.lookUp
	local pitch = math.rad(s.pitch)
	local from = look
		+ tub.LookVector * (d * math.cos(pitch))
		+ Vector3.yAxis * (d * math.sin(pitch))
	return CFrame.lookAt(from, look)
end

export type Handle = {
	exit: (onDone: (() -> ())?, around: Vector3?, seconds: number?, turned: CFrame?) -> (),
	destroy: () -> (),
	moveTo: (shot: CFrame, glide: boolean?) -> (),
	steer: (shot: CFrame, seconds: number) -> boolean,
}

-- One ease: from, to, when it started, and whether it hands the camera back at its end.
-- (washGlideAll) `around`: the move swings round that point (orbitPoint) instead of going straight.
export type Move = { from: CFrame, to: CFrame, start: number, leaving: boolean, around: Vector3? }

-- The move to `shot` from where the camera is (`from`) at `now`, or nil while `move` is leaving: the exit wins.
function WashCamera.retarget(move: Move, from: CFrame, shot: CFrame, now: number): Move?
	if move.leaving then
		return nil
	end
	return { from = from, to = shot, start = now, leaving = false }
end

function WashCamera.fillBrightness(k: number, sharp: boolean?): number
	return WashCamera.fillFor(sharp == true).brightness * math.clamp(k, 0, 1)
end

-- Ease in and out (a sine curve), so the move starts and ends softly. 0 to 1.
function WashCamera.ease(u: number): number
	local k = math.clamp(u, 0, 1)
	return (1 - math.cos(math.pi * k)) / 2
end

-- How far along an ease of `seconds` (SECONDS when nil) is `elapsed` seconds in: a cut (1 at once) under Reduced
-- Motion.
function WashCamera.progress(elapsed: number, reduced: boolean, seconds: number?): number
	if reduced then
		return 1
	end
	local length = seconds or WashCamera.SECONDS
	return WashCamera.ease(elapsed / math.max(length, 1e-3))
end

function WashCamera.orbitPoint(from: Vector3, to: Vector3, around: Vector3, k: number): Vector3
	local share = math.clamp(k, 0, 1)
	local a, b = from - around, to - around
	local fromBearing, toBearing = math.atan2(a.X, a.Z), math.atan2(b.X, b.Z)
	-- the short way round
	local swing = (toBearing - fromBearing + math.pi) % (2 * math.pi) - math.pi
	local fromReach = Vector3.new(a.X, 0, a.Z).Magnitude
	local toReach = Vector3.new(b.X, 0, b.Z).Magnitude
	-- in close early, so the swing round is a small circle about the cat and not a wide one through the room
	local close = 1 - (1 - share) * (1 - share)
	local bearing = fromBearing + swing * share
	local reach = fromReach + (toReach - fromReach) * close
	local height = a.Y + (b.Y - a.Y) * share
	return around + Vector3.new(math.sin(bearing) * reach, height, math.cos(bearing) * reach)
end

function WashCamera.orbitAim(fromAim: Vector3, toAim: Vector3, k: number): Vector3
	return fromAim:Lerp(toAim, math.clamp(k, 0, 1))
end

-- (washGlideAll) The camera's frame `k` of the way through a swing round `around`. The ends are exact.
local function orbitFrame(from: CFrame, to: CFrame, around: Vector3, k: number): CFrame
	if k <= 0 then
		return from
	end
	if k >= 1 then
		return to
	end
	local at = WashCamera.orbitPoint(from.Position, to.Position, around, k)
	-- each end looks at a point as far ahead as it stands from the cat, so the blend between them stays on him
	local fromAim = from.Position + from.LookVector * (from.Position - around).Magnitude
	local toAim = to.Position + to.LookVector * (to.Position - around).Magnitude
	local aim = WashCamera.orbitAim(fromAim, toAim, k)
	if (aim - at).Magnitude < 1e-3 then
		return from:Lerp(to, k)
	end
	return CFrame.lookAt(at, aim)
end

function WashCamera.glides(): boolean
	return not Effects.reducedMotion()
end

function WashCamera.shot(tub: CFrame, cat: Model?): CFrame
	if sceneOn() then
		if cat and cat.Parent then
			return WashCamera.sceneShotOn(tub, cat)
		end
		return WashCamera.sceneShot(tub)
	end
	local s = WashCamera.SHOT
	local look = tub.Position + Vector3.yAxis * s.lookUp
	local from = tub.Position + tub.LookVector * s.ahead + Vector3.yAxis * s.up
	return CFrame.lookAt(from, look)
end

local count = 0

function WashCamera.enter(
	shot: CFrame,
	onDone: (() -> ())?,
	cut: boolean?,
	glideSeconds: number?,
	around: Vector3?
): Handle
	local camera = Workspace.CurrentCamera
	-- `cut`: every move of this handle cuts, as under Reduced Motion (the wash screen swaps under the bubble wipe's
	-- cover, switch washScreen, issue 856: Motion-FX asked for a cut, not an ease the bubbles clear over)
	local reduced = Effects.reducedMotion() or cut == true
	local done = false
	local pending: (() -> ())? = onDone
	local function answer()
		local fn = pending
		pending = nil
		if fn then
			task.defer(fn)
		end
	end

	if camera == nil then
		answer()
		return {
			exit = function(
				exitDone: (() -> ())?,
				_around: Vector3?,
				_seconds: number?,
				_turned: CFrame?
			)
				if exitDone then
					task.defer(exitDone)
				end
			end,
			destroy = function() end,
			moveTo = function(_shot: CFrame, _glide: boolean?) end,
			steer = function(_shot: CFrame, _seconds: number): boolean
				return false
			end,
		}
	end
	local cam = camera :: Camera
	count += 1
	local name = `{BIND_NAME}_{count}`
	local savedType = cam.CameraType
	local home = cam.CFrame
	cam.CameraType = Enum.CameraType.Scriptable

	-- the current move: from, to, when it started, and what to do at its end
	local move: Move =
		{ from = home, to = shot, start = os.clock(), leaving = false, around = around }
	-- does the current move cut: `reduced` for every move, except one asked with glide (moveTo), which cuts only
	-- under Reduced Motion (the claw step's paw close-up, switch clawSnip, Sync on #1319)
	local moveCut = reduced
	-- (washGlide) the way in and the way out ease over `glideSeconds`, even on a cut handle
	local moveSeconds = WashCamera.SECONDS
	if glideSeconds then
		moveCut = Effects.reducedMotion()
		moveSeconds = glideSeconds
	end
	local bound = true
	-- (calmCamera) a steer: the move's end eases from `steerWas` to move.to over steerSeconds
	local steerWas: CFrame? = nil
	local steerStart, steerSeconds = 0, 0
	-- where the move ends this frame: move.to, or on its way there from steerWas
	local function ending(): CFrame
		local was = steerWas
		if was == nil then
			return move.to
		end
		local share = WashCamera.ease((os.clock() - steerStart) / math.max(steerSeconds, 1e-3))
		if share >= 1 then
			steerWas = nil
			return move.to
		end
		return was:Lerp(move.to, share)
	end

	-- the wash scene's field of view and blur, eased with each move (nothing when the switch is off)
	local scene = sceneOn()
	local homeFov = cam.FieldOfView
	local fovFrom, fovTo = homeFov, if scene then WashCamera.SCENE.fov else homeFov
	local blur: DepthOfFieldEffect? = nil
	local blurFrom, blurTo = 0, 0
	-- washSharp (issue 2478): no blur inside the wash screen's own clean room, and the softer fill
	local sharp = flagOn(WashCamera.SHARP_FLAG)
	local sharpRoom = sharp and flagOn(WashCamera.SCREEN_FLAG)
	local fillLook = WashCamera.fillFor(sharp)
	if scene and not sharpRoom then
		local made = Instance.new("DepthOfFieldEffect")
		made.Name = BLUR_NAME
		made.FarIntensity = 0
		made.NearIntensity = 0
		made.FocusDistance = WashCamera.sceneDistance()
		made.InFocusRadius = WashCamera.SCENE.focusRadius
		made.Parent = Lighting
		blur = made
		blurTo = WashCamera.blurFor(scene, sharpRoom, Effects.tier())
	end
	local function aim(toFov: number, toBlur: number)
		fovFrom, fovTo = cam.FieldOfView, toFov
		local b = blur
		blurFrom, blurTo = if b then b.FarIntensity else 0, toBlur
	end

	-- the fill light (issue 2063): at the camera, made on this device only, brightening with the way in and dimming
	-- with the way out; a move between stations keeps it full
	local fillHolder: Attachment? = nil
	local fill: PointLight? = nil
	if flagOn(WashCamera.FILL_FLAG) then
		local at = Instance.new("Attachment")
		at.Name = FILL_NAME
		at.WorldPosition = cam.CFrame.Position
		local light = Instance.new("PointLight")
		light.Brightness = 0
		light.Range = fillLook.range
		light.Color = fillLook.color
		light.Shadows = false
		light.Parent = at
		at.Parent = Workspace.Terrain
		fillHolder, fill = at, light
	end
	local fillFrom, fillTo = 0, 1
	-- the fill's share (0 to 1) now, so a new move eases on from it
	local function fillShare(): number
		local light = fill
		return if light then light.Brightness / fillLook.brightness else 0
	end

	local function unbind()
		if bound then
			bound = false
			RunService:UnbindFromRenderStep(name)
		end
	end

	local function giveBack()
		unbind()
		if cam.CameraType == Enum.CameraType.Scriptable then
			cam.CameraType = savedType
		end
		if scene then
			cam.FieldOfView = homeFov
		end
		local b = blur
		blur = nil
		if b then
			b:Destroy()
		end
		local f = fillHolder
		fillHolder = nil
		fill = nil
		if f then
			f:Destroy()
		end
	end

	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local k = WashCamera.progress(os.clock() - move.start, moveCut, moveSeconds)
		local swing = move.around
		local to = ending()
		cam.CFrame = if swing then orbitFrame(move.from, to, swing, k) else move.from:Lerp(to, k)
		local at, light = fillHolder, fill
		if at and light then
			at.WorldPosition = cam.CFrame.Position
			light.Brightness = WashCamera.fillBrightness(fillFrom + (fillTo - fillFrom) * k, sharp)
		end
		if scene then
			cam.FieldOfView = fovFrom + (fovTo - fovFrom) * k
			local b = blur
			if b then
				b.FarIntensity = blurFrom + (blurTo - blurFrom) * k
			end
		end
		if k >= 1 then
			if move.leaving then
				giveBack()
				done = true
			end
			answer()
		end
	end)

	return {
		exit = function(
			exitDone: (() -> ())?,
			exitAround: Vector3?,
			exitSeconds: number?,
			exitTurned: CFrame?
		)
			if done or move.leaving then
				if exitDone then
					task.defer(exitDone)
				end
				return
			end
			answer() -- still easing in: the enter's onDone hears back now
			pending = exitDone
			steerWas = nil
			move = {
				from = cam.CFrame,
				to = exitTurned or home, -- (openLook) the player's camera, turned to face the counter
				start = os.clock(),
				leaving = true,
				around = exitAround,
			}
			moveCut = if glideSeconds or exitSeconds then Effects.reducedMotion() else reduced
			moveSeconds = exitSeconds or glideSeconds or WashCamera.SECONDS
			aim(homeFov, 0)
			fillFrom, fillTo = fillShare(), 0
		end,
		destroy = function()
			if done then
				return
			end
			done = true
			giveBack()
			answer()
		end,
		moveTo = function(newShot: CFrame, glide: boolean?)
			if done then
				return
			end
			local onward = WashCamera.retarget(move, cam.CFrame, newShot, os.clock())
			if onward then
				steerWas = nil
				move = onward
				moveCut = if glide == true then Effects.reducedMotion() else reduced
				moveSeconds = WashCamera.SECONDS
				aim(fovTo, blurTo)
				fillFrom, fillTo = fillShare(), 1
			end
		end,
		steer = function(newShot: CFrame, seconds: number): boolean
			if done or move.leaving or Effects.reducedMotion() then
				return false
			end
			local was = ending()
			if
				not CalmCamera.steers(
					was.Position,
					was.LookVector,
					newShot.Position,
					newShot.LookVector
				)
			then
				return false
			end
			steerWas = was
			steerStart = os.clock()
			steerSeconds = seconds
			move.to = newShot
			return true
		end,
	}
end

return WashCamera
