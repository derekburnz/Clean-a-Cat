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
--            button does not count
--   comfort  Reduced Motion or Less shake: no moment at all (BuildCheer's glow still plays under cheerFx)
--   never    during the wash, before the tutorial has ended, while another moment plays, or further than RANGE studs
--   builder  a client copy of the plot's "Builder" (CustomerMotion swings his hammer while its Building mark is set);
--            with no builder on the plot the camera move and the dust still play
--
-- Client only and cosmetic: it decides nothing and never moves the build. The build is hidden for the first part by
-- LocalTransparencyModifier only and always shown again at the end.
--
--   BuildMoment.at(t) -> Beat                          pure: the moment's state t seconds in
--   BuildMoment.total() -> number                      pure: seconds the whole moment takes
--   BuildMoment.standOff(x, y, z) -> (number, number, number)   pure: for a build's box size, how far out the builder
--                                                      stands, how far out the camera sits and how high
--   BuildMoment.play(build, folder, show?) -> boolean   plays it on a built Model inside the plot's stations folder;
--                                                      true when it started. show (switch buildShow, issue 1745):
--                                                      range = studs it may play from (RANGE when nil), onStart =
--                                                      called once as it starts (EffectsController closes an open
--                                                      window there, since the Build window hid the whole moment)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Effects = require(script.Parent)

local BuildMoment = {}

BuildMoment.FLAG = "buildMoment"
BuildMoment.IN = 0.6 -- seconds the camera takes to reach the build
BuildMoment.HAMMER = 2.4 -- seconds of hammering
BuildMoment.SHOW_AT = 0.7 -- share of the hammering after which the build fades in
BuildMoment.SHOW_SECONDS = 0.35
BuildMoment.OUT = 0.5 -- seconds the camera takes to go back
BuildMoment.SKIP_AFTER = 0.3
BuildMoment.DUST_EVERY = 0.55 -- seconds between puffs while hammering
BuildMoment.RANGE = 150 -- studs from the camera
BuildMoment.SHOW_RANGE = 300 -- (buildShow) the Build window opens from anywhere on the plot or the street
BuildMoment.SHOW_FLAG = "buildShow"
BuildMoment.TUTORIAL_DONE = "TutorialDone" -- OutdoorWalkRules.ATTRIBUTE on the player
BuildMoment.BUILDER_NAME = "Builder" -- StationService's builder on the plot
BuildMoment.DUST = "roadDust"
BuildMoment.SPARKLE = "revealSparkle"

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

-- A hammering copy of the plot's builder, standing at `at`; nil when the plot has none.
local function builderCopy(plot: Instance?, at: CFrame): Model?
	local found = if plot then plot:FindFirstChild(BuildMoment.BUILDER_NAME, true) else nil
	if not (found and found:IsA("Model")) then
		return nil
	end
	local source = found :: Model
	local was = source.Archivable
	source.Archivable = true
	local ok, made = pcall(function(): Instance
		return source:Clone()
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
		elseif d:IsA("ProximityPrompt") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	copy:PivotTo(at)
	copy:SetAttribute("Building", true) -- CustomerMotion swings the hammer while this is set
	return copy
end

function BuildMoment.play(build: Model, folder: string, show: Show?): boolean
	local parent = build.Parent
	if playing or parent == nil or parent.Name ~= folder or not build:IsDescendantOf(Workspace) then
		return false
	end
	local player = Players.LocalPlayer
	if player == nil or player:GetAttribute(BuildMoment.TUTORIAL_DONE) ~= true then
		return false
	end
	if Effects.reducedMotion() or inWash() then
		return false
	end
	local camera = Workspace.CurrentCamera
	if camera == nil or camera.CameraType == Enum.CameraType.Scriptable then
		return false -- no camera, or another shot has it
	end
	local box, size = build:GetBoundingBox()
	local from = camera.CFrame
	local typeWas = camera.CameraType
	local subjectWas = camera.CameraSubject
	local range = if show and show.range then show.range else BuildMoment.RANGE
	if (from.Position - box.Position).Magnitude > range then
		return false
	end
	-- seen from the side the player's camera is on, so the move is short and nothing new is in the way
	local flat = Vector3.new(from.Position.X - box.Position.X, 0, from.Position.Z - box.Position.Z)
	local toward = if flat.Magnitude > 0.5 then flat.Unit else box.LookVector
	local side = Vector3.new(0, 1, 0):Cross(toward)
	local builderOut, camOut, camUp = BuildMoment.standOff(size.X, size.Y, size.Z)
	local floor = box.Position.Y - size.Y / 2
	local stand = Vector3.new(box.Position.X, floor, box.Position.Z)
		+ toward * builderOut
		+ side * 1.5
	local facing = Vector3.new(box.Position.X, floor, box.Position.Z)
	local to = CFrame.lookAt(
		box.Position + toward * camOut + side * 3 + Vector3.yAxis * camUp,
		box.Position
	)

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
	local builder = builderCopy(parent.Parent, CFrame.lookAt(stand, facing))
	if builder then
		builder.Parent = scene
	end
	show(0)

	local began = os.clock()
	local dusted = 0
	local sparkled = false
	local connection: RBXScriptConnection? = nil
	local tap: RBXScriptConnection? = nil
	local function finish()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if tap then
			tap:Disconnect()
			tap = nil
		end
		show(1)
		scene:Destroy()
		-- the camera goes back to what it was; with that gone, to the player's own Humanoid
		local cam = Workspace.CurrentCamera
		if cam then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if subjectWas and subjectWas.Parent then
				cam.CameraSubject = subjectWas
			elseif humanoid then
				cam.CameraSubject = humanoid :: Humanoid
			end
			cam.CameraType = typeWas
		end
		playing = false
	end
	tap = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		-- a touch the game already used (the thumbstick, a button) is not a skip: a walking phone player keeps the moment
		if processed and input.KeyCode ~= Enum.KeyCode.ButtonA then
			return -- gamepad A is also jump, so it can arrive as used; it still skips
		end
		local kind = input.UserInputType
		if
			os.clock() - began >= BuildMoment.SKIP_AFTER
			and (
				kind == Enum.UserInputType.Touch
				or kind == Enum.UserInputType.MouseButton1
				or input.KeyCode == Enum.KeyCode.ButtonA
			)
		then
			finish()
		end
	end)
	connection = RunService.PreRender:Connect(function()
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
	end)
	return true
end

return BuildMoment
