--!strict
-- QuestFinale: the Main Quest's final scene (switch questFinale, issue 4761). Derek, 2026-12-27: "if they manage to
-- complete all 10 quests then can show them a final cutscene and be like "Create the best Spa!", and then rest of game
-- is whatever they want to do self guided".
--
-- With the switch finaleShow (issue 5136; Derek, 2026-12-29: "make the final cutscene better and faster ... a quick scene
-- of the spa upgrading and going to tier 3") both shots are of a dream spa on a stage of its own (Effects/FinaleStage,
-- made by the server's FinaleShowService): it goes up to Level 3 from the street, then the busy room comes with the
-- words. The player's own spa is not touched. When the dream spa does not arrive the scene plays as below. Skip fills up
-- for SKIP_AFTER seconds before it works.
--
--   front    FRONT seconds: the camera swings slowly along the street and closes in on the whole front of the spa
--   room     ROOM seconds: a cut to the inside, high over the counter; it swings over the tub, the helpers, their cats
--            and the builds. As it opens the big words pop in with confetti, a fanfare and a meow (UI/QuestFinaleCard)
--   back     a cut to the player's own camera; walking comes back
--   skip     only the Skip button at the bottom right (UI/SceneSkip, B on a controller). Skipped before the crate under
--            the words was seen, a notice says it instead, so it is always told once
--   comfort  Reduced Motion: the front as one still picture with the words, no confetti
--   walls    every spot along a swing is tested as a finish scene's is (SceneView.pick: room round the camera, a clear
--            screen, the box in sight) and so is the way between two of them. A swing with a blocked spot is tried from
--            other sides, nearer, higher and smaller, down to a camera that stands still. With no spot for the room the
--            front plays the whole scene; with none for either the words come over the player's own view
--   never    in a wash, while another scene has the camera (MainQuestPayController waits for a calm moment)
--
-- Camera, walking and the HUD always come back: at the end, on a skip, on a respawn and on an error. Client only and
-- cosmetic: the crate came with the quest's pay (GuideService).
--
--   QuestFinale.at(t, room, still, show) -> Beat       pure: the scene's state t seconds in; room: the inside has a swing
--   QuestFinale.total(still) -> number           pure: seconds it takes
--   QuestFinale.poseOf(swing, u) -> CFrame       pure: where the camera is, u (0 to 1) along
--   QuestFinale.frontSwing(...) / roomSwing(...) -> Swing?   what play uses and the scene check judges
--   QuestFinale.play() -> boolean                plays it; false when something else holds the camera
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BuildMoment = require(script.Parent:WaitForChild("BuildMoment"))
local BuildScene = require(script.Parent:WaitForChild("BuildScene"))
local Effects = require(script.Parent)
local FinaleShowRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FinaleShowRules"))
local FinaleStage = require(script.Parent:WaitForChild("FinaleStage"))
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local SceneView = require(script.Parent:WaitForChild("SceneView"))

local QuestFinale = {}

QuestFinale.HOLD = "questFinale" -- ControlHold reason
QuestFinale.FRONT = 2.4
QuestFinale.ROOM = 3.8
QuestFinale.STILL = 4.5 -- Reduced Motion: seconds the still picture stands
QuestFinale.SKIP_AFTER = 3 -- (finaleShow) seconds before Skip works: "make them wait at least 3 seconds"
QuestFinale.CHEER = "petReveal" -- Audio/Cues: the fanfare as the words come
QuestFinale.MEOW = "meow"
QuestFinale.MEOW_AT = 0.7 -- seconds after the words, with the crate
QuestFinale.SAMPLES = 5 -- spots tested along a swing
-- degrees each side of a swing's middle, widest first, and the share of the distance the camera closes in over it
QuestFinale.FRONT_SPREADS = table.freeze({ 9, 5, 0 }) :: { number }
QuestFinale.ROOM_SPREADS = table.freeze({ 14, 7, 0 }) :: { number }
QuestFinale.FRONT_CLOSER = 0.06
QuestFinale.ROOM_CLOSER = 0.12
QuestFinale.ROOM_SIZE = Vector3.new(16, 5, 10) -- the box in the middle of the wash room that must be in sight
-- studs over the tub's spot the room's camera looks at: over everybody's heads, so the words lie on the wall and the
-- ceiling, and the tub, the helpers and the player stand in the free half under them (seen in Studio on a phone)
QuestFinale.ROOM_UP = 7.5
QuestFinale.ROOM_BOX_UP = 3 -- and the middle of ROOM_SIZE
QuestFinale.ROOM_FRONT = 3 -- studs from there toward the counter
QuestFinale.ROOM_HELPER = 0.2 -- how far from the tub toward the first helper's stand it looks
QuestFinale.HELPER_SPOT = "SpotWorkerJo"
QuestFinale.ROOM_DIST = 21
QuestFinale.FRONT_TURNS = table.freeze({ 0, 12, -12, 24, -24, 36, -36 }) :: { number }
QuestFinale.ROOM_TURNS =
	table.freeze({ 0, 20, -20, 40, -40, 60, -60, 90, -90, 135, -135, 180 }) :: { number }
QuestFinale.FRONT_STEPS = table.freeze({
	table.freeze({ out = 1, up = 0.22 }),
	table.freeze({ out = 1, up = 0.35 }),
	table.freeze({ out = 0.85, up = 0.22 }),
	table.freeze({ out = 0.85, up = 0.35 }),
	table.freeze({ out = 0.7, up = 0.4 }),
}) :: { SceneView.Step }
QuestFinale.ROOM_STEPS = table.freeze({
	table.freeze({ out = 1, up = 0.12 }),
	table.freeze({ out = 1, up = 0.2 }),
	table.freeze({ out = 0.85, up = 0.16 }),
	table.freeze({ out = 0.85, up = 0.25 }),
	table.freeze({ out = 0.7, up = 0.25 }),
}) :: { SceneView.Step }

export type Beat = {
	shot: "front" | "room",
	along: number, -- 0 to 1 along that shot's swing
	words: number, -- seconds since the words came; below 0 before
	done: boolean,
}

-- A camera swing round `focus`: from `turn - spread` to `turn + spread` degrees off `toward`.
export type Swing = {
	focus: Vector3,
	toward: Vector3, -- the flat way from the focus to the camera at turn 0
	dist: number,
	turn: number,
	spread: number,
	closer: number,
	step: SceneView.Step,
	box: CFrame, -- what must be in sight all the way
	size: Vector3,
}

function QuestFinale.total(still: boolean?): number
	return if still then QuestFinale.STILL else QuestFinale.FRONT + QuestFinale.ROOM
end

-- `show`: the dream spa plays (finaleShow), with its own two lengths.
function QuestFinale.at(t: number, room: boolean, still: boolean?, show: boolean?): Beat
	if show then
		local street = if still then 0 else FinaleShowRules.STREET
		local inside = if still then QuestFinale.STILL else FinaleShowRules.ROOM
		local inRoom = t >= street
		return {
			shot = if inRoom then "room" else "front",
			along = if still
				then 0.5
				else math.clamp(if inRoom then (t - street) / inside else t / street, 0, 1),
			words = t - street,
			done = t >= street + inside,
		}
	end
	local total = QuestFinale.total(still)
	if still then
		return { shot = "front", along = 0.5, words = t, done = t >= total }
	end
	local inRoom = room and t >= QuestFinale.FRONT
	local along = if not room
		then t / total
		elseif inRoom then (t - QuestFinale.FRONT) / QuestFinale.ROOM
		else t / QuestFinale.FRONT
	return {
		shot = if inRoom then "room" else "front",
		along = math.clamp(along, 0, 1),
		words = t - QuestFinale.FRONT,
		done = t >= total,
	}
end

-- Where the swing's camera is `u` (0 to 1) along, as SceneView's own try: the turn runs evenly, so the camera never
-- stops or starts inside a shot, and it closes in as it goes.
local function tryAt(swing: Swing, u: number): SceneView.Try
	return {
		turn = swing.turn + swing.spread * (2 * u - 1),
		out = swing.step.out * (1 - swing.closer * u),
		up = swing.step.up,
	}
end

function QuestFinale.eyeOf(swing: Swing, u: number): Vector3
	return SceneView.eye(swing.focus, swing.toward, tryAt(swing, u), swing.dist, 0)
end

function QuestFinale.poseOf(swing: Swing, u: number): CFrame
	return CFrame.lookAt(QuestFinale.eyeOf(swing, u), swing.focus)
end

-- The first swing whose every sample passes SceneView's test with nothing between two samples: the widest first, and
-- for each width the steps and turns in their order.
local function swingFor(
	base: Swing,
	spreads: { number },
	turns: { number },
	steps: { SceneView.Step },
	viewport: Vector2,
	fov: number,
	skip: { Instance },
	extras: { SceneView.Extra }
): Swing?
	local passed: { [string]: boolean } = {} -- a spot is asked for more than once: a still camera, a shared end
	local function clearAt(swing: Swing, u: number): boolean
		local try = tryAt(swing, u)
		local key = string.format("%.2f %.4f %.2f", try.turn, try.out, try.up)
		local known = passed[key]
		if known == nil then
			known = SceneView.pick({
				box = swing.box,
				size = swing.size,
				focus = swing.focus,
				toward = swing.toward,
				dist = swing.dist,
				side = 0,
				fov = fov,
				viewport = viewport,
				skip = skip,
				extras = extras,
				turns = { try.turn },
				steps = { { out = try.out, up = try.up } },
			}) ~= nil
			passed[key] = known
		end
		return known
	end
	for _, spread in spreads do
		for _, step in steps do
			for _, turn in turns do
				local swing = table.clone(base)
				swing.turn, swing.spread, swing.step = turn, spread, step
				local ok = true
				local last: Vector3? = nil
				for i = 0, QuestFinale.SAMPLES - 1 do
					local u = i / (QuestFinale.SAMPLES - 1)
					local eye = QuestFinale.eyeOf(swing, u)
					if
						not clearAt(swing, u)
						or (last and not SceneView.clear(last, eye - last, skip, extras))
					then
						ok = false
						break
					end
					last = eye
				end
				if ok then
					return swing
				end
			end
		end
	end
	return nil
end

-- The street's swing: the whole front of the spa, framed as the Spa Level scene frames it (BuildScene.levelShot).
function QuestFinale.frontSwing(
	plot: Model,
	slot: number,
	from: CFrame,
	viewport: Vector2,
	fov: number,
	skip: { Instance },
	extras: { SceneView.Extra }
): Swing?
	local level = BuildScene.levelShot(plot, slot, from, viewport, fov, skip)
	if level == nil then
		return nil
	end
	local aspect = if viewport.Y > 0 then viewport.X / viewport.Y else 16 / 9
	return swingFor(
		{
			focus = level.look,
			toward = level.front,
			dist = BuildScene.levelFrame(level.width, level.height, fov, aspect),
			turn = 0,
			spread = 0,
			closer = QuestFinale.FRONT_CLOSER,
			step = QuestFinale.FRONT_STEPS[1],
			box = level.box,
			size = level.size,
		},
		QuestFinale.FRONT_SPREADS,
		QuestFinale.FRONT_TURNS,
		QuestFinale.FRONT_STEPS,
		viewport,
		fov,
		skip,
		extras
	)
end

-- The inside swing: high over the counter, toward the tub and the helpers. `tub` is the wash tub's spot, `helper` the
-- first helper's stand (the tub again when the plot has none) and `front` the flat way out of the spa's front. The
-- side away from the helper is tried first, so the camera looks across the tub at them.
function QuestFinale.roomSwing(
	tub: Vector3,
	helper: Vector3,
	front: Vector3,
	viewport: Vector2,
	fov: number,
	skip: { Instance },
	extras: { SceneView.Extra }
): Swing?
	local aside = helper - tub
	local middle = tub
		+ Vector3.new(aside.X, 0, aside.Z) * QuestFinale.ROOM_HELPER
		+ front * QuestFinale.ROOM_FRONT
	local focus = middle + Vector3.new(0, QuestFinale.ROOM_UP, 0)
	local seen = middle + Vector3.new(0, QuestFinale.ROOM_BOX_UP, 0)
	-- a turn of more than 0 brings the camera to the side SceneView.turned turns `front` to
	local side = if SceneView.turned(front, 90):Dot(aside) > 0 then -1 else 1
	local turns: { number } = {}
	for _, turn in QuestFinale.ROOM_TURNS do
		table.insert(turns, turn * side)
	end
	return swingFor({
		focus = focus,
		toward = front,
		dist = QuestFinale.ROOM_DIST,
		turn = 0,
		spread = 0,
		closer = QuestFinale.ROOM_CLOSER,
		step = QuestFinale.ROOM_STEPS[1],
		box = CFrame.lookAt(seen, seen + front),
		size = QuestFinale.ROOM_SIZE,
	}, QuestFinale.ROOM_SPREADS, turns, QuestFinale.ROOM_STEPS, viewport, fov, skip, extras)
end

-- From here on: instances. Nothing below runs in the specs.

-- The scene's shots of the player's own spa: the street's and the room's, each nil when it has no clear way.
function QuestFinale.shots(
	from: CFrame,
	viewport: Vector2,
	fov: number,
	skip: { Instance }
): (Swing?, Swing?)
	local SpaLayout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SpaLayout"))
	local slot = SpaLayout.slotOf(Players.LocalPlayer)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	if slot == nil or plot == nil then
		return nil, nil
	end
	local extras = SceneView.extras(plot, skip)
	local pivot = plot:GetPivot()
	local opening: CFrame = SpaLayout.slotSpot("SpotOpening", slot)
	local way =
		Vector3.new(opening.Position.X - pivot.Position.X, 0, opening.Position.Z - pivot.Position.Z)
	local front = if way.Magnitude > 1 then way.Unit else -pivot.LookVector
	-- the front is straight on one of the plot's own sides (SpotOpening stands before the door, which is off the middle)
	local look = pivot.LookVector
	local right = pivot.RightVector
	local along = if math.abs(front:Dot(look)) >= math.abs(front:Dot(right)) then look else right
	local straight = if front:Dot(along) >= 0 then along else -along
	local tub: Vector3 = SpaLayout.slotTubSpot(slot).Position
	local stand = plot:FindFirstChild(QuestFinale.HELPER_SPOT, true)
	return QuestFinale.frontSwing(plot, slot, from, viewport, fov, skip, extras),
		QuestFinale.roomSwing(
			tub,
			if stand and stand:IsA("Attachment") then (stand :: Attachment).WorldPosition else tub,
			straight,
			viewport,
			fov,
			skip,
			extras
		)
end

local playing = false

function QuestFinale.isPlaying(): boolean
	return playing
end

-- UI is asked for only when the scene plays: the specs load this module, and UI needs a real screen.
local function ui(): Instance
	return (script.Parent :: any).Parent:WaitForChild("UI")
end
local function uiModule(name: string): any
	return require(ui():WaitForChild(name) :: ModuleScript) :: any
end

local function controlHold(hold: boolean)
	local module = (script.Parent :: any).Parent:WaitForChild("Spa"):WaitForChild("ControlHold")
	local ok, err = pcall(function()
		(require(module) :: any).set(QuestFinale.HOLD, hold)
	end)
	if not ok then
		warn(`[QuestFinale] {err}`)
	end
end

function QuestFinale.play(): boolean
	local camera = Workspace.CurrentCamera
	if
		playing
		or camera == nil
		or camera.CameraType == Enum.CameraType.Scriptable
		or BuildMoment.busy()
		or BuildMoment.inWash()
	then
		return false
	end
	local showOn = LiveFlags.isOn(FinaleShowRules.FLAG)
	local still = Effects.reducedMotion()
	if showOn and FinaleStage.coming(still) then
		return false -- asked again in a moment
	end
	local stage: FinaleStage.Stage? = if showOn then FinaleStage.open(still) else nil
	local skip: { Instance } = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(skip, other.Character)
		end
	end
	local restore = BuildScene.grabCamera(camera)
	-- an error in finding the shots must not stop the scene or its caller: the words then come over the player's own view
	local front: Swing?, room: Swing? = nil, nil
	local found, err = pcall(function()
		if stage == nil then
			front, room =
				QuestFinale.shots(restore.from, camera.ViewportSize, camera.FieldOfView, skip)
		end
	end)
	if not found then
		warn(`[QuestFinale] {err}`)
	end
	local swings: { [string]: Swing } = {}
	if front or room then
		swings.front = (front or room) :: Swing -- with only one of them clear, that one plays the whole scene
	end
	local both = front ~= nil and room ~= nil
	if both then
		swings.room = room :: Swing
	end

	playing = true
	BuildMoment.setBusy(true)
	controlHold(true)
	local card: any = nil
	local connection: RBXScriptConnection? = nil
	local respawn: RBXScriptConnection? = nil
	local stopSkip: (() -> ())? = nil
	local ended = false
	local told = false -- the crate under the words was seen
	local cheered, meowed = false, false
	local began = os.clock()
	local function finish()
		if ended then
			return
		end
		ended = true
		for _, c in { connection, respawn } do
			if c then
				c:Disconnect()
			end
		end
		if stopSkip then
			stopSkip()
		end
		if card then
			card.remove()
		end
		BuildScene.giveCamera(restore)
		if stage then
			stage.close()
		end
		controlHold(false)
		BuildMoment.setBusy(false)
		playing = false
		if not told then
			local shared = ReplicatedStorage:WaitForChild("Shared")
			local rules = require(shared:WaitForChild("QuestFinaleRules"))
			local UI = require(ui() :: ModuleScript) :: any
			UI.toast(rules.prize(), "info", rules.icon())
		end
	end
	local function step()
		local t = os.clock() - began
		local beat = QuestFinale.at(t, both, still, stage ~= nil)
		local cam = Workspace.CurrentCamera
		if beat.done or cam == nil or BuildMoment.inWash() then
			finish()
			return
		end
		local swing = swings[beat.shot]
		if swing or stage then
			if cam.CameraType ~= Enum.CameraType.Scriptable then
				cam.CameraType = Enum.CameraType.Scriptable
			end
			cam.CFrame = if stage
				then stage.step(t, beat.shot, beat.along)
				else QuestFinale.poseOf(swing :: Swing, beat.along)
		end
		card.step(beat.words)
		if beat.words >= 0 and not cheered then
			cheered = true
			BuildMoment.audioPlay(QuestFinale.CHEER, nil)
		end
		if beat.words >= QuestFinale.MEOW_AT and not meowed then
			meowed = true
			told = true
			BuildMoment.audioPlay(QuestFinale.MEOW, nil)
		end
	end
	local function safely(what: () -> ())
		local ok = xpcall(what, function(err: unknown)
			warn(`[QuestFinale] {err}`)
		end)
		if not ok then
			finish()
		end
	end
	safely(function()
		card = uiModule("QuestFinaleCard").show(still)
		stopSkip =
			uiModule("SceneSkip").show(finish, if showOn then QuestFinale.SKIP_AFTER else nil)
		respawn = Players.LocalPlayer.CharacterAdded:Connect(finish)
		connection = RunService.PreRender:Connect(function()
			safely(step)
		end)
	end)
	return true
end

return QuestFinale
