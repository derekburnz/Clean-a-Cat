--!strict
-- BuildMoment: a short moment when a build finishes (issue 1570, switch buildMoment, off by default). Derek,
-- 2026-12-03: "when they build something ... they instantly show a the camera move and a building animation with a
-- builder, (we should do this when builds finish with a cool animation) but also we can keep our time needed to build".
--
-- The build timers stay. When the server finishes a build (Moments.BuildFinished, the same word BuildCheer hears) the
-- camera eases over to the new station or room, a copy of the plot's builder stands in front of it and hammers with
-- puffs of dust, the build fades in with a sparkle, and the camera eases back to where it was and is the player's
-- again. About 3.5 seconds.
--
--   camera   Scriptable for the moment only; it always goes back to the type and subject it had, also when
--            the moment is skipped, the build goes away or the camera is replaced
--   skip     a tap, click or gamepad A after SKIP_AFTER seconds ends it at once; a touch on the thumbstick or a
--            button does not count. (switch sceneSkipButton, issue 4737) only the Skip button at the bottom right
--            (UI/SceneSkip) ends it, from the first moment; a tap, click or jump press elsewhere does nothing
--   comfort  Reduced Motion or Less shake: no moment at all (BuildCheer's glow still plays under cheerFx)
--   never    during the wash, before the tutorial has ended, while another moment plays, or further than RANGE studs
--   builder  a client copy of the plot's "Builder" (CustomerMotion swings his hammer while its Building mark is set);
--            with no builder on the plot the camera move and the dust still play
--            (builderAway, issue 2575) the builder who was working (BuilderRounds' copy, or one walking home) is
--            borrowed instead and walks into place over WALK_IN seconds at his own height, so he never jumps; at the
--            end, skipped or not, he is given back and BuilderPuff walks him home. Only one builder is ever seen.
--
-- Client only and cosmetic: it decides nothing and never moves the build. The build is hidden for the first part by
-- LocalTransparencyModifier only and always shown again at the end.
--
--   BuildMoment.at(t) -> Beat                          pure: the moment's state t seconds in
--   BuildMoment.total() -> number                      pure: seconds the whole moment takes
--   BuildMoment.standOff(x, y, z) -> (number, number, number)   pure: for a build's box size, how far out the builder
--                                                      stands, how far out the camera sits and how high
--   BuildMoment.dropAt(t) -> DropBeat                  pure: the drop version's state t seconds in (switch buildDrop)
--   BuildMoment.dropTotal() -> number                   pure: seconds the drop version takes (about 4.5)
--   BuildMoment.groups(count) -> { {number, number} }   pure: the build's parts (bottom up) in at most MAX_PIECES pieces
--   BuildMoment.pieceFall(t, i, n) -> number            pure: piece i of n, 0 not dropped yet to 1 landed
--   BuildMoment.dropFrame(x, y, z, dropH, vfov, aspect) -> (number, number)   pure: how far out the camera sits and
--                                                      how high above the floor it looks, so the outline and every
--                                                      piece at the top of its drop fit the screen (a phone too)
--   BuildMoment.play(build, folder, show?, drop?) -> (boolean, string?)   plays it on a built Model inside the
--                                                      plot's stations folder; true when it started, else false and
--                                                      why (issue 2571). show (switch buildShow, issue 1745):
--                                                      range = studs it may play from (RANGE when nil), onStart =
--                                                      called once as it starts (EffectsController closes an open
--                                                      window there, since the Build window hid the whole moment)
--                                                      drop (switch buildDrop, issue 2277): true plays the drop
--                                                      version: a blue outline, the build's own parts fall in one
--                                                      piece at a time (moved on this device only, put back at the
--                                                      end) with a puff and a thud each, the builder works on three
--                                                      sides, then the glow
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local BuilderPuff = require(script.Parent:WaitForChild("BuilderPuff"))
local BuilderRounds = require(script.Parent:WaitForChild("BuilderRounds"))
local Effects = require(script.Parent)
local SceneView = require(script.Parent:WaitForChild("SceneView"))

local BuildMoment = {}

BuildMoment.FLAG = "buildMoment"
BuildMoment.IN = 0.6 -- seconds the camera takes to reach the build
BuildMoment.HAMMER = 2.4 -- seconds of hammering
BuildMoment.SHOW_AT = 0.7 -- share of the hammering after which the build fades in
BuildMoment.SHOW_SECONDS = 0.35
BuildMoment.OUT = 0.5 -- seconds the camera takes to go back
BuildMoment.SKIP_AFTER = 0.3
BuildMoment.SKIP_FLAG = "sceneSkipButton"
BuildMoment.DUST_EVERY = 0.55 -- seconds between puffs while hammering
BuildMoment.RANGE = 150 -- studs from the camera
BuildMoment.SHOW_RANGE = 300 -- (buildShow) the Build window opens from anywhere on the plot or the street
BuildMoment.SHOW_FLAG = "buildShow"
BuildMoment.TUTORIAL_DONE = "TutorialDone" -- OutdoorWalkRules.ATTRIBUTE on the player
BuildMoment.BUILDER_NAME = "Builder" -- StationService's builder on the plot
BuildMoment.WALK_IN = 0.8 -- (builderAway) seconds a borrowed builder takes to walk to where the moment needs him
BuildMoment.DUST = "roadDust"
BuildMoment.SPARKLE = "revealSparkle"

BuildMoment.DROP_FLAG = "buildDrop"
BuildMoment.DROP_IN = 0.5 -- the camera goes over; the outline fades in as it does
BuildMoment.DROP_OUTLINE = 0.4 -- the outline stands alone for a moment before the first piece
BuildMoment.DROP_WORK = 2.6 -- the pieces drop and the builder works round the build
BuildMoment.DROP_FINISH = 0.5 -- the outline fades, the glow and sparkle
BuildMoment.DROP_OUT = 0.5
BuildMoment.DROP_SIDES = 3 -- the near side and both flanks
BuildMoment.DROP_WALK = 0.35 -- seconds of each new side spent walking over before he hammers
BuildMoment.FALL = 0.4 -- seconds one piece takes to fall
BuildMoment.SETTLE = 0.2 -- the last piece lands this long before the work ends
BuildMoment.MAX_PIECES = 12 -- also the most puffs a scene makes
BuildMoment.MAX_STEP = 0.3 -- seconds between two pieces at most
BuildMoment.OUTLINE_COLOR = Color3.fromRGB(90, 170, 255)
BuildMoment.THUD = "boxThud" -- Audio/Cues

export type Show = {
	range: number?,
	onStart: (() -> ())?,
}

export type Beat = {
	camIn: number, -- 0 to 1: how far the camera has gone over to the build
	hammering: boolean,
	shown: number, -- 0 hidden to 1 shown: the build fading in
	camOut: number, -- 0 to 1: how far the camera has gone back
	done: boolean,
}

local function smooth(u: number): number
	local c = math.clamp(u, 0, 1)
	return c * c * (3 - 2 * c)
end

export type DropBeat = {
	camIn: number, -- 0 to 1: how far the camera has gone over to the build
	outline: number, -- 0 to 1: how strong the blue outline is
	side: number, -- 1 to DROP_SIDES: which side the builder works on (or walks to)
	walk: number, -- 0 to 1: how far along the walk to that side (1 at the first side from the start)
	hammering: boolean,
	finishing: boolean, -- the last piece has landed: the glow and sparkle play
	camOut: number,
	done: boolean,
}

function BuildMoment.dropTotal(): number
	return BuildMoment.DROP_IN
		+ BuildMoment.DROP_OUTLINE
		+ BuildMoment.DROP_WORK
		+ BuildMoment.DROP_FINISH
		+ BuildMoment.DROP_OUT
end

function BuildMoment.dropAt(t: number): DropBeat
	local workFrom = BuildMoment.DROP_IN + BuildMoment.DROP_OUTLINE
	local workTo = workFrom + BuildMoment.DROP_WORK
	local finishTo = workTo + BuildMoment.DROP_FINISH
	local per = BuildMoment.DROP_WORK / BuildMoment.DROP_SIDES
	local into = math.max(t - workFrom, 0)
	local side = math.clamp(math.floor(into / per) + 1, 1, BuildMoment.DROP_SIDES)
	local inSide = into - (side - 1) * per
	local working = t >= workFrom and t < workTo
	local walk = if side == 1 then 1 else smooth(inSide / BuildMoment.DROP_WALK)
	local outline = if t < workTo
		then math.clamp((t - BuildMoment.DROP_IN) / BuildMoment.DROP_OUTLINE, 0, 1)
		else 1 - math.clamp((t - workTo) / BuildMoment.DROP_FINISH, 0, 1)
	return {
		camIn = smooth(t / BuildMoment.DROP_IN),
		outline = outline,
		side = side,
		walk = walk,
		hammering = working and (side == 1 or inSide >= BuildMoment.DROP_WALK),
		finishing = t >= workTo,
		camOut = smooth((t - finishTo) / BuildMoment.DROP_OUT),
		done = t >= BuildMoment.dropTotal(),
	}
end

-- `count` parts, bottom up, in at most MAX_PIECES pieces: piece j holds parts first to last.
function BuildMoment.groups(count: number): { { number } }
	local list: { { number } } = {}
	if count <= 0 then
		return list
	end
	local n = math.min(count, BuildMoment.MAX_PIECES)
	for j = 1, n do
		table.insert(list, { math.floor((j - 1) * count / n) + 1, math.floor(j * count / n) })
	end
	return list
end

-- Piece i of n (1 first): how far it has fallen at t, 0 (still up, unseen) to 1 (landed). The pieces start one
-- after another, bottom up, so the last has landed SETTLE seconds before the work ends.
function BuildMoment.pieceFall(t: number, i: number, n: number): number
	local workFrom = BuildMoment.DROP_IN + BuildMoment.DROP_OUTLINE
	local step = 0
	if n > 1 then
		step = math.min(
			(BuildMoment.DROP_WORK - BuildMoment.FALL - BuildMoment.SETTLE) / (n - 1),
			BuildMoment.MAX_STEP
		)
	end
	return math.clamp((t - workFrom - (i - 1) * step) / BuildMoment.FALL, 0, 1)
end

-- A box x wide, y tall and z deep with its pieces dropping from dropH above: the camera's distance from the box's
-- middle and the height above the floor it looks at, for a camera with vertical field of view `vfov` degrees on a
-- screen `aspect` (width over height) wide. The shorter side decides, so a 667 by 375 phone fits it all too.
function BuildMoment.dropFrame(
	x: number,
	y: number,
	z: number,
	dropH: number,
	vfov: number,
	aspect: number
): (number, number)
	local halfH = (y + dropH) / 2 + 1
	local halfW = math.max(x, z) / 2 + 2
	local tanV = math.tan(math.rad(math.clamp(vfov, 20, 100)) / 2)
	local dist = math.max(halfH / tanV, halfW / (tanV * math.max(aspect, 0.4))) * 1.15 + z / 2
	return math.clamp(dist, 14, 80), (y + dropH) / 2
end

function BuildMoment.total(): number
	return BuildMoment.IN + BuildMoment.HAMMER + BuildMoment.OUT
end

function BuildMoment.at(t: number): Beat
	local hammerFrom = BuildMoment.IN
	local hammerTo = hammerFrom + BuildMoment.HAMMER
	local showFrom = hammerFrom + BuildMoment.HAMMER * BuildMoment.SHOW_AT
	return {
		camIn = smooth(t / BuildMoment.IN),
		hammering = t >= hammerFrom and t < hammerTo,
		shown = math.clamp((t - showFrom) / BuildMoment.SHOW_SECONDS, 0, 1),
		camOut = smooth((t - hammerTo) / BuildMoment.OUT),
		done = t >= BuildMoment.total(),
	}
end

-- For a build whose box is x wide, y tall and z deep: how far from its middle the builder stands, how far out the
-- camera sits and how high over the box's middle. A big room is seen from further back than a small station.
function BuildMoment.standOff(x: number, y: number, z: number): (number, number, number)
	local reach = math.max(x, z) / 2
	local builder = reach + 1.5
	local camera = math.clamp(reach * 1.6 + 9, 12, 40)
	local up = math.clamp(y * 0.35 + 4, 5, 16)
	return builder, camera, up
end

local playing = false

local function partsOf(model: Model): { BasePart }
	local list: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d :: BasePart)
		end
	end
	return list
end

local function inWash(): boolean
	local client = script.Parent.Parent
	local spa = if client then client:FindFirstChild("Spa") else nil
	local module = if spa then spa:FindFirstChild("WashView") else nil
	if not (module and module:IsA("ModuleScript")) then
		return false
	end
	local ok, WashView = pcall(require, module)
	if not ok or type(WashView) ~= "table" or type(WashView.active) ~= "function" then
		return false
	end
	local okActive, active = pcall(WashView.active)
	return okActive and active == true
end

-- The way out of a finish scene that began at `began` (os.clock), for this moment and both BuildScene scenes: `skip` is
-- called when the player asks for its end. Returns what stops listening.
--   sceneSkipButton (issue 4737; Derek, 2026-12-27: "make the build animation a skip button in bottom right not tap to
--   skip because people will accidentally tap and ksip it"): the Skip button and nothing else
--   without it: a tap, click or gamepad A once `after` seconds have passed
function BuildMoment.skipOn(began: number, after: number, skip: () -> ()): () -> ()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local flags = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags")
	if (require(flags) :: any).isOn(BuildMoment.SKIP_FLAG) then
		local client = script.Parent and script.Parent.Parent
		local module = (client :: Instance):WaitForChild("UI"):WaitForChild("SceneSkip")
		return (require(module) :: any).show(skip)
	end
	local tap = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		-- a touch the game already used (the thumbstick, a button) is not a skip: a walking phone player keeps the moment
		if processed and input.KeyCode ~= Enum.KeyCode.ButtonA then
			return -- gamepad A is also jump, so it can arrive as used; it still skips
		end
		local kind = input.UserInputType
		if
			os.clock() - began >= after
			and (
				kind == Enum.UserInputType.Touch
				or kind == Enum.UserInputType.MouseButton1
				or input.KeyCode == Enum.KeyCode.ButtonA
			)
		then
			skip()
		end
	end)
	return function()
		tap:Disconnect()
	end
end

-- A hammering copy of the plot's builder, standing at `at`; nil when the plot has none.
-- (buildInstant, issue 4733) builds take no time, so no builder shows, in a scene or out of one
local function noBuilder(): boolean
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local rules = shared and shared:FindFirstChild("BuildRules")
	local flags = shared and shared:FindFirstChild("LiveFlags")
	if rules == nil or flags == nil then
		return false
	end
	return (require(rules) :: any).allNow((require(flags) :: any).isOn)
end

local function builderCopy(plot: Instance?, at: CFrame): Model?
	local found = if plot then plot:FindFirstChild(BuildMoment.BUILDER_NAME, true) else nil
	if not (found and found:IsA("Model")) then
		return nil
	end
	local source = found :: Model
	local was = source.Archivable
	source.Archivable = true
	local ok, made: any = false, nil
	-- (builderOne, issue 4016) a builder BuilderRounds hides on this device is copied as the server drew him
	BuilderRounds.bare(source, function()
		ok, made = pcall(function(): Instance
			return source:Clone()
		end)
	end)
	source.Archivable = was
	if not ok or not (made and made:IsA("Model")) then
		return nil
	end
	local copy = made :: Model
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.LocalTransparencyModifier = 0 -- (builderAway) the real one may be hidden on this device
		elseif d:IsA("ProximityPrompt") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	copy:PivotTo(at)
	copy:SetAttribute("Building", true) -- CustomerMotion swings the hammer while this is set
	return copy
end

-- (builderAway, issue 2575) The moment's builder: the one already working, borrowed with where he stands now, else a
-- new copy (with no start, so it stands where the moment puts it). (builderTwo, issue 4050) `item` names the build
-- the moment is for (its id, or its built model's name), so with two builders the one of that build comes.
local function borrow(plot: Instance?, at: CFrame, item: string?): (Model?, CFrame?)
	-- (buildInstant, issue 4733) nobody builds: a finish scene plays with no builder
	if noBuilder() then
		return nil, nil
	end
	if BuilderPuff.on() then
		local taken = BuilderRounds.take(at.Position, item) or BuilderPuff.take(at.Position)
		if taken then
			taken:SetAttribute("Building", false)
			return taken, taken:GetPivot()
		end
	end
	local made = builderCopy(plot, at)
	if made then
		BuilderRounds.cover(made) -- (builderOne, issue 4016) the plot's own builder is hidden while this one plays
	end
	return made, nil
end

-- Puts the moment's builder at `goal` t seconds in: a borrowed one (start set) walks there over WALK_IN seconds and
-- keeps his own height; true once he is there.
local function place(builder: Model, start: CFrame?, goal: CFrame, t: number): boolean
	if start == nil then
		builder:PivotTo(goal)
		return true
	end
	local y = start.Position.Y
	local to = Vector3.new(goal.Position.X, y, goal.Position.Z)
	if t >= BuildMoment.WALK_IN then
		builder:PivotTo(CFrame.new(to) * goal.Rotation)
		return true
	end
	local at = start.Position:Lerp(to, smooth(t / BuildMoment.WALK_IN))
	local flat = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
	builder:PivotTo(
		if flat.Magnitude > 0.05
			then CFrame.lookAt(at, at + flat.Unit)
			else CFrame.new(at) * goal.Rotation
	)
	return false
end

-- The moment is over: with builderAway (or a borrowed builder) he is handed on, out of the scene before it goes.
local function giveBack(builder: Model?, borrowed: boolean)
	if builder and (borrowed or BuilderPuff.on()) and builder.Parent ~= nil then
		BuilderRounds.giveBack(builder)
	end
end

type DropScene = {
	build: Model,
	box: CFrame,
	size: Vector3,
	from: CFrame,
	to: CFrame,
	spots: { Vector3 },
	stand: CFrame,
	typeWas: Enum.CameraType,
	subjectWas: (BasePart | Humanoid)?,
	dropH: number,
}

local function audioPlay(cue: string, at: Instance?)
	local client = script.Parent.Parent
	local audio = if client then client:FindFirstChild("Audio") else nil
	if not (audio and audio:IsA("ModuleScript")) then
		return
	end
	local ok, Audio = pcall(require, audio)
	if ok and type(Audio) == "table" and type(Audio.play) == "function" then
		pcall(Audio.play, cue, if at then { at = at } else nil)
	end
end

local function roundSpots(box: CFrame, size: Vector3, from: Vector3): { Vector3 }
	local effects = script.Parent
	local module = if effects then effects:FindFirstChild("BuilderRounds") else nil
	if module and module:IsA("ModuleScript") then
		local ok, Rounds = pcall(require, module)
		if ok and type(Rounds) == "table" and type(Rounds.spots) == "function" then
			local okSpots, spots = pcall(Rounds.spots, box.Position, size, from)
			if okSpots and type(spots) == "table" and #spots >= 4 then
				return { spots[1], spots[2], spots[4] } -- the near side, then each flank
			end
		end
	end
	return {}
end

-- The drop version (switch buildDrop, issue 2277). Returns true once it has started.
local function runDrop(scene: DropScene, onStart: (() -> ())?): boolean
	local player = Players.LocalPlayer
	local build = scene.build
	local parts = partsOf(build)
	table.sort(parts, function(a: BasePart, b: BasePart)
		return a.Position.Y < b.Position.Y
	end)
	local origin: { [BasePart]: CFrame } = {}
	local collide: { [BasePart]: boolean } = {}
	for _, p in parts do
		if p.Anchored then
			origin[p] = p.CFrame
			collide[p] = p.CanCollide
			p.CanCollide = false -- a lifted piece must not catch the player, put back as it lands
		end
	end
	local pieces = BuildMoment.groups(#parts)
	local n = #pieces
	local landed: { boolean } = {}
	local floorY = scene.box.Position.Y - scene.size.Y / 2

	playing = true
	if onStart then
		pcall(onStart)
	end
	local function setPiece(j: number, p: number)
		local span = pieces[j]
		local off = scene.dropH * (1 - p * p)
		local seen = if p > 0 then 0 else 1
		for k = span[1], span[2] do
			local part = parts[k]
			if part.Parent then
				part.LocalTransparencyModifier = seen
				local was = origin[part]
				if was then
					part.CFrame = was + Vector3.new(0, off, 0)
					if p >= 1 then
						part.CanCollide = collide[part]
					end
				end
			end
		end
	end
	for j = 1, n do
		setPiece(j, 0)
	end

	local folderScene = Instance.new("Folder")
	folderScene.Name = "CleanACat_Fx_BuildMoment"
	folderScene.Parent = Workspace
	local ghost = Instance.new("Part")
	ghost.Name = "Outline"
	ghost.Anchored = true
	ghost.CanCollide = false
	ghost.CanQuery = false
	ghost.CanTouch = false
	ghost.CastShadow = false
	ghost.Material = Enum.Material.SmoothPlastic
	ghost.Color = BuildMoment.OUTLINE_COLOR
	ghost.Size = scene.size
	ghost.CFrame = scene.box
	ghost.Transparency = 1
	ghost.Parent = folderScene
	local lines = Instance.new("SelectionBox")
	lines.Adornee = ghost
	lines.Color3 = BuildMoment.OUTLINE_COLOR
	lines.LineThickness = 0.06
	lines.SurfaceTransparency = 1
	lines.Transparency = 1
	lines.Parent = folderScene

	local builder, start = borrow(build.Parent and build.Parent.Parent, scene.stand, build.Name)
	if builder and start == nil then
		builder.Parent = folderScene
	end
	local facing = Vector3.new(scene.box.Position.X, floorY, scene.box.Position.Z)
	local spots = scene.spots

	local began = os.clock()
	local sparkled = false
	local connection: RBXScriptConnection? = nil
	local stopSkip: (() -> ())? = nil
	local function finish()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if stopSkip then
			stopSkip()
			stopSkip = nil
		end
		giveBack(builder, start ~= nil)
		for _, p in parts do
			if p.Parent then
				p.LocalTransparencyModifier = 0
				local was = origin[p]
				if was then
					p.CFrame = was
					p.CanCollide = collide[p]
				end
			end
		end
		folderScene:Destroy()
		local cam = Workspace.CurrentCamera
		if cam then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			-- (issue 2571) put back where it was before the camera module takes it again: Custom starts from
			-- Camera.CFrame, so a skip mid-scene would otherwise leave the view at the build
			cam.CFrame = scene.from
			if scene.subjectWas and scene.subjectWas.Parent then
				cam.CameraSubject = scene.subjectWas
			elseif humanoid then
				cam.CameraSubject = humanoid :: Humanoid
			end
			cam.CameraType = scene.typeWas
		end
		playing = false
	end
	stopSkip = BuildMoment.skipOn(began, BuildMoment.SKIP_AFTER, finish)
	local function step()
		local t = os.clock() - began
		local beat = BuildMoment.dropAt(t)
		local cam = Workspace.CurrentCamera
		if beat.done or cam == nil or build.Parent == nil or inWash() then
			finish()
			return
		end
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		cam.CFrame = scene.from:Lerp(scene.to, beat.camIn * (1 - beat.camOut))
		ghost.Transparency = 1 - 0.15 * beat.outline
		lines.Transparency = 1 - 0.9 * beat.outline
		for j = 1, n do
			local p = BuildMoment.pieceFall(t, j, n)
			if p > 0 and not landed[j] then
				setPiece(j, p)
				if p >= 1 then
					landed[j] = true
					local first = parts[pieces[j][1]]
					local land = first.Position - Vector3.yAxis * (first.Size.Y / 2)
					Effects.burst(BuildMoment.DUST, land)
					audioPlay(BuildMoment.THUD, first)
				end
			end
		end
		if builder and #spots > 0 then
			local here = spots[math.min(beat.side, #spots)]
			local before = spots[math.max(math.min(beat.side, #spots) - 1, 1)]
			local at = before:Lerp(here, beat.walk)
			if beat.side == 3 and #spots >= 3 then
				-- flank to flank goes back round the near side, never across the build
				local front = spots[1]
				at = if beat.walk < 0.5
					then before:Lerp(front, beat.walk * 2)
					else front:Lerp(here, (beat.walk - 0.5) * 2)
			end
			local there = place(builder, start, CFrame.lookAt(at, facing), t)
			local hammering = builder:GetAttribute("Building") == true
			if hammering ~= (beat.hammering and there) then
				builder:SetAttribute("Building", beat.hammering and there)
			end
		end
		if beat.finishing and not sparkled then
			sparkled = true
			Effects.burst(
				BuildMoment.SPARKLE,
				scene.box.Position + Vector3.yAxis * (scene.size.Y / 2 + 0.6)
			)
			Effects.glow(build, 1.2)
		end
	end
	-- (issue 2571) an error mid-scene must not leave the camera at the build or `playing` stuck true, which would
	-- refuse every later moment of the visit
	connection = RunService.PreRender:Connect(function()
		local ok = xpcall(step, function(err: unknown)
			warn(`[BuildMoment] {err}`)
		end)
		if not ok then
			finish()
		end
	end)
	return true
end

-- The moment's shot of a build whose box is `box` and `size`, for a player's camera at `from` on a screen of
-- `viewport` pixels with vertical field of view `fov`: where the camera goes, what it looks at, and the flat way
-- from the build to the camera and its side. `drop` picks the drop version's framing. play and the scene check
-- (tools/cloudcheck/scenecheck) both call this, so what is checked is what plays.
function BuildMoment.shotOf(
	box: CFrame,
	size: Vector3,
	from: CFrame,
	viewport: Vector2,
	fov: number,
	drop: boolean?,
	skip: { Instance }?,
	root: Instance?
): (CFrame?, Vector3, Vector3, Vector3)
	-- seen from the side the player's camera is on, so the move is short and nothing new is in the way
	local flat = Vector3.new(from.Position.X - box.Position.X, 0, from.Position.Z - box.Position.Z)
	local toward = if flat.Magnitude > 0.5 then flat.Unit else box.LookVector
	local side = Vector3.new(0, 1, 0):Cross(toward)
	if SceneView.on() then
		-- (sceneSure, issue 3944) only a spot that was tested: room round the camera, a clear screen, the build in
		-- sight; nil when there is none (play then shows no moment)
		local focus, dist = box.Position, 0
		if drop == true then
			local floor = box.Position.Y - size.Y / 2
			local dropH = math.clamp(size.Y + 6, 10, 20)
			local aspect = if viewport.Y > 0 then viewport.X / viewport.Y else 16 / 9
			local lookUp
			dist, lookUp = BuildMoment.dropFrame(size.X, size.Y, size.Z, dropH, fov, aspect)
			focus = Vector3.new(box.Position.X, floor + lookUp, box.Position.Z)
		else
			local _, camOut = BuildMoment.standOff(size.X, size.Y, size.Z)
			dist = camOut
		end
		local looked = skip or {}
		local pick = SceneView.pick({
			box = box,
			size = size,
			focus = focus,
			toward = toward,
			dist = dist,
			side = 3,
			fov = fov,
			viewport = viewport,
			skip = looked,
			extras = if root then SceneView.extras(root, looked) else nil,
		})
		if pick == nil then
			return nil, focus, toward, side
		end
		return CFrame.lookAt(pick.eye, focus),
			focus,
			pick.toward,
			Vector3.new(0, 1, 0):Cross(pick.toward)
	end
	if drop == true then
		local floor = box.Position.Y - size.Y / 2
		local dropH = math.clamp(size.Y + 6, 10, 20)
		local aspect = if viewport.Y > 0 then viewport.X / viewport.Y else 16 / 9
		local dist, lookUp = BuildMoment.dropFrame(size.X, size.Y, size.Z, dropH, fov, aspect)
		local focus = Vector3.new(box.Position.X, floor + lookUp, box.Position.Z)
		return CFrame.lookAt(
			focus + toward * dist + side * 3 + Vector3.yAxis * (dist * 0.12),
			focus
		),
			focus,
			toward,
			side
	end
	local _, camOut, camUp = BuildMoment.standOff(size.X, size.Y, size.Z)
	return CFrame.lookAt(
		box.Position + toward * camOut + side * 3 + Vector3.yAxis * camUp,
		box.Position
	),
		box.Position,
		toward,
		side
end

-- (issue 2571) The second value says why a moment did not start, for the Studio output (EffectsController).
function BuildMoment.play(
	build: Model,
	folder: string,
	show: Show?,
	drop: boolean?
): (boolean, string?)
	local parent = build.Parent
	if playing then
		return false, "another build moment is playing"
	end
	if parent == nil or parent.Name ~= folder or not build:IsDescendantOf(Workspace) then
		return false, `{build:GetFullName()} is not a built model in the plot's {folder}`
	end
	local player = Players.LocalPlayer
	if player == nil or player:GetAttribute(BuildMoment.TUTORIAL_DONE) ~= true then
		return false, "the tutorial is not done (Player attribute TutorialDone)"
	end
	if Effects.reducedMotion() then
		return false, "Reduced Motion is on (Roblox setting or the comfort toggles)"
	end
	if inWash() then
		return false, "the player is washing"
	end
	local camera = Workspace.CurrentCamera
	if camera == nil or camera.CameraType == Enum.CameraType.Scriptable then
		return false, "another shot has the camera" -- no camera, or another shot has it
	end
	local box, size = build:GetBoundingBox()
	local from = camera.CFrame
	local typeWas = camera.CameraType
	local subjectWas = camera.CameraSubject
	local range = if show and show.range then show.range else BuildMoment.RANGE
	if (from.Position - box.Position).Magnitude > range then
		return false, `the build is more than {range} studs from the camera`
	end
	local skip: { Instance } = { build }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(skip, other.Character)
		end
	end
	local shot, _, toward, side = BuildMoment.shotOf(
		box,
		size,
		from,
		camera.ViewportSize,
		camera.FieldOfView,
		drop,
		skip,
		parent.Parent
	)
	if shot == nil then
		return false, "no spot has a clear view of the build (sceneSure)"
	end
	local to: CFrame = shot
	local builderOut = BuildMoment.standOff(size.X, size.Y, size.Z)
	local floor = box.Position.Y - size.Y / 2
	local stand = Vector3.new(box.Position.X, floor, box.Position.Z)
		+ toward * builderOut
		+ side * 1.5
	local facing = Vector3.new(box.Position.X, floor, box.Position.Z)

	if drop == true then
		local dropH = math.clamp(size.Y + 6, 10, 20)
		local started = runDrop({
			build = build,
			box = box,
			size = size,
			from = from,
			to = to,
			spots = roundSpots(box, size, from.Position),
			stand = CFrame.lookAt(stand, facing),
			typeWas = typeWas,
			subjectWas = subjectWas,
			dropH = dropH,
		}, if show then show.onStart else nil)
		return started, nil
	end

	playing = true
	local onStart = if show then show.onStart else nil
	if onStart then
		pcall(onStart) -- a window that will not close must not stop the moment
	end
	local parts = partsOf(build)
	local function show(seen: number)
		for _, p in parts do
			if p.Parent then
				p.LocalTransparencyModifier = 1 - seen
			end
		end
	end
	local scene = Instance.new("Folder")
	scene.Name = "CleanACat_Fx_BuildMoment"
	scene.Parent = Workspace
	local standAt = CFrame.lookAt(stand, facing)
	local builder, start = borrow(parent.Parent, standAt, build.Name)
	if builder and start == nil then
		builder.Parent = scene
	end
	show(0)

	local began = os.clock()
	local dusted = 0
	local sparkled = false
	local connection: RBXScriptConnection? = nil
	local stopSkip: (() -> ())? = nil
	local function finish()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if stopSkip then
			stopSkip()
			stopSkip = nil
		end
		show(1)
		giveBack(builder, start ~= nil)
		scene:Destroy()
		-- the camera goes back to what it was; with that gone, to the player's own Humanoid
		local cam = Workspace.CurrentCamera
		if cam then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			cam.CFrame = from -- (issue 2571) as in the drop version: never left at the build on a skip
			if subjectWas and subjectWas.Parent then
				cam.CameraSubject = subjectWas
			elseif humanoid then
				cam.CameraSubject = humanoid :: Humanoid
			end
			cam.CameraType = typeWas
		end
		playing = false
	end
	stopSkip = BuildMoment.skipOn(began, BuildMoment.SKIP_AFTER, finish)
	local function step()
		local t = os.clock() - began
		local beat = BuildMoment.at(t)
		local cam = Workspace.CurrentCamera
		if beat.done or cam == nil or build.Parent == nil or inWash() then
			finish()
			return
		end
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		cam.CFrame = from:Lerp(to, beat.camIn * (1 - beat.camOut))
		show(beat.shown)
		if builder and start then
			-- (builderAway) the borrowed builder walks over, then hammers
			local there = place(builder, start, standAt, t)
			if (builder:GetAttribute("Building") == true) ~= there then
				builder:SetAttribute("Building", there)
			end
		end
		if beat.hammering then
			local due = math.floor((t - BuildMoment.IN) / BuildMoment.DUST_EVERY) + 1
			if due > dusted then
				dusted = due
				Effects.burst(
					BuildMoment.DUST,
					stand - side * 1.5 - toward * 1.2 + Vector3.yAxis * 0.5
				)
			end
		end
		if beat.shown > 0 and not sparkled then
			sparkled = true
			Effects.burst(BuildMoment.SPARKLE, box.Position + Vector3.yAxis * (size.Y / 2 + 0.6))
			Effects.glow(build, 1.2)
		end
	end
	-- (issue 2571) an error mid-scene must not leave the camera at the build or `playing` stuck true, which would
	-- refuse every later moment of the visit
	connection = RunService.PreRender:Connect(function()
		local ok = xpcall(step, function(err: unknown)
			warn(`[BuildMoment] {err}`)
		end)
		if not ok then
			finish()
		end
	end)
	return true, nil
end

-- (switch buildScene, issue 3329) BuildScene shares the moment's builder, its busy mark and its helpers, so only one
-- builder is ever seen and two scenes never hold the camera at once.
function BuildMoment.busy(): boolean
	return playing
end

function BuildMoment.setBusy(on: boolean)
	playing = on
end

BuildMoment.borrow = borrow
BuildMoment.place = place
BuildMoment.giveBack = giveBack
BuildMoment.roundSpots = roundSpots
BuildMoment.inWash = inWash
BuildMoment.audioPlay = audioPlay

return BuildMoment
