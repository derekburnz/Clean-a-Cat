--!strict
-- ShowHow: the show-how finger over a wash step a player has not started or has stopped (switch washShowHow, issue
-- 1232, ShowHowRules). A see-through tap dot (the like how-to's, issue 869: a dot, never a drawn hand) with the
-- step's tool beside it plays the motion over the cat: circles to scrub, strokes down the fur to brush, a tap on the
-- camera. It fades in after the wait, and goes the moment a finger touches the screen or the step moves on.
--
--   ShowHow.build(playerGui, windowOpen)  makes it once, hidden, in its own ScreenGui in GUI space; windowOpen()
--                                   says whether any window is open (switch showHowClear, issue 1375: it hides then)
--   ShowHow.setStage(stage, icon)   the wash step now (ScrubController.stage) and its tool's Icons name; nil ends it
--   ShowHow.progress()              the step's meter moved: the clock starts again
--   ShowHow.touch(at, centre)       a finger at `at` (nil once it lifts); `centre` is the cat's middle, kept as the
--                                   finger's target
--   ShowHow.claws(source)           (clawSnip) source() gives the next claw in the world and the seconds the claw step
--                                   has waited (ScrubController.nextClaw); while it gives a claw, the finger taps it
--
-- It only shows; it is not pressable and never takes a touch.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClawSnipRules = require(Shared:WaitForChild("ClawSnipRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))

local ShowHow = {}

ShowHow.FLAG = ShowHowRules.FLAG

local DOT = 56 -- design px: the tap dot
local TOOL = 72 -- design px: the tool beside it
local CAT_SIZE = 220 -- design px: the cat's size on screen in the wash view, the motion's scale
local SEE_THROUGH = 0.25 -- the finger is drawn this see-through at its strongest
-- Where the cat's middle and the photo camera sit from the tub (ScrubController: SEAT_HEIGHT 1.5, PHOTO_SPOT)
local CAT_MIDDLE = Vector3.new(0, 2.4, 0)
local CAMERA_SPOT = CFrame.new(-4.5, 1.6, -1)

type Parts = { layer: ScreenGui, holder: Frame, dot: Frame, tool: Frame }

local parts: Parts? = nil
local stage: string? = nil
local icon: string? = nil
local drawnIcon: string? = nil
local since = 0
local begun = false
local touching = false
local catCentre: Vector2? = nil
local shownFor = 0 -- seconds the finger has been fading in (or out, going down)
local clawSource: (() -> (Vector3?, number))? = nil
local windowOpen: (() -> boolean)? = nil

local function project(world: Vector3): Vector2?
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local at, onScreen = camera:WorldToViewportPoint(world)
	if not onScreen then
		return nil
	end
	local inset = GuiService:GetGuiInset()
	return Vector2.new(at.X, at.Y) - inset
end

-- The finger's target in GUI space: the camera for the photo, else the cat's middle.
local function target(motion: string): Vector2?
	local ok, tub = pcall(function(): CFrame
		return SpaLayout.tubSpot(nil)
	end)
	if not ok or typeof(tub) ~= "CFrame" then
		return catCentre
	end
	if motion == "tap" then
		return project((tub * CAMERA_SPOT).Position)
	end
	return catCentre or project((tub :: CFrame).Position + CAT_MIDDLE)
end

local function hide(p: Parts)
	p.holder.Visible = false
	shownFor = 0
end

local function step(dt: number)
	local p = parts
	if p == nil then
		return
	end
	local now = os.clock()
	if not LiveFlags.isOn(ShowHow.FLAG) then
		hide(p)
		return
	end
	-- (showHowClear) under an open window the finger goes, and the step's wait starts again when the window closes
	local open = if windowOpen then windowOpen() else false
	if ShowHowRules.covered(open, LiveFlags.isOn(ShowHowRules.CLEAR_FLAG)) then
		since = now
		hide(p)
		return
	end
	-- (clawSnip) the claw step: a tap on the next claw once the step has waited ClawSnipRules.HINT_AFTER
	local claw, idle = nil, 0
	if clawSource then
		local ok, at, waited = pcall(clawSource :: () -> (Vector3?, number))
		if ok and typeof(at) == "Vector3" and type(waited) == "number" then
			claw, idle = at, waited
		end
	end
	local motion: string
	local spot: Vector2?
	if claw then
		if touching or not ClawSnipRules.hintDue(idle) then
			hide(p)
			return
		end
		motion = "tap"
		spot = project(claw)
	else
		if not ShowHowRules.due(stage, since, begun, touching, now) then
			hide(p)
			return
		end
		motion = ShowHowRules.MOTION[stage :: string]
		spot = target(motion)
	end
	if spot == nil then
		hide(p)
		return
	end
	shownFor += dt
	local scale = Kit.screenScale()
	local offset, pressed = ShowHowRules.at(motion, shownFor)
	if Comfort.reducedMotion() then
		-- Reduced Motion: the finger rests on the spot and presses slowly, with no circles or strokes
		offset = Vector2.zero
		pressed = 0.5 + 0.5 * math.sin(shownFor * math.pi)
	end
	local size = if motion == "tap" then 120 * scale else CAT_SIZE * scale
	local at = spot + offset * size
	local fade = math.clamp(shownFor / ShowHowRules.FADE, 0, 1)
	local see = 1 - (1 - SEE_THROUGH) * fade
	p.holder.Position = UDim2.fromOffset(at.X, at.Y)
	p.holder.Visible = true
	local dot = DOT * scale * (1 - 0.25 * pressed)
	p.dot.Size = UDim2.fromOffset(dot, dot)
	p.dot.BackgroundTransparency = see + (1 - see) * 0.2 * (1 - pressed)
	local stroke = p.dot:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if stroke then
		stroke.Transparency = see
	end
	-- the tool sits up and to the right of the dot, as HeldTool draws it under a real finger
	local tool = if motion == "tap" then 0 else TOOL * scale
	p.tool.Size = UDim2.fromOffset(tool, tool)
	p.tool.Position = UDim2.fromOffset(dot * 0.4, -dot * 0.4)
	p.tool.Visible = tool > 0 and icon ~= nil
	if icon ~= drawnIcon and icon ~= nil then
		drawnIcon = icon
		for _, child in p.tool:GetChildren() do
			child:Destroy()
		end
		Icons.draw(icon, p.tool)
	end
	for _, piece in p.tool:GetDescendants() do
		if piece:IsA("ImageLabel") then
			(piece :: ImageLabel).ImageTransparency = see
		end
	end
end

function ShowHow.setStage(now: string?, tool: string?)
	if now ~= stage then
		stage = now
		since = os.clock()
		begun = false
	end
	icon = tool
end

function ShowHow.claws(source: () -> (Vector3?, number))
	clawSource = source
end

function ShowHow.progress()
	since = os.clock()
	begun = true
end

function ShowHow.touch(at: Vector2?, centre: Vector2?)
	touching = at ~= nil
	if centre then
		catCentre = centre
	end
	if touching then
		since = os.clock()
	end
end

function ShowHow.build(playerGui: Instance, anyWindowOpen: (() -> boolean)?)
	if parts then
		return
	end
	windowOpen = anyWindowOpen
	local layer = Instance.new("ScreenGui")
	layer.Name = "ShowHow"
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = false
	layer.DisplayOrder = 20
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local holder = Instance.new("Frame")
	holder.Name = "Finger"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Visible = false
	holder.Active = false
	holder.Parent = layer
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.BackgroundColor3 = Kit.WHITE
	dot.Active = false
	Kit.corner(dot, UDim.new(0.5, 0))
	local stroke = Instance.new("UIStroke")
	stroke.Color = Kit.INK
	stroke.Thickness = 3
	stroke.Parent = dot
	dot.Parent = holder
	local tool = Instance.new("Frame")
	tool.Name = "Tool"
	tool.BackgroundTransparency = 1
	tool.AnchorPoint = Vector2.new(0, 1)
	tool.Active = false
	tool.Parent = holder
	layer.Parent = playerGui
	parts = { layer = layer, holder = holder, dot = dot, tool = tool }
	RunService.Heartbeat:Connect(step)
end

return ShowHow
