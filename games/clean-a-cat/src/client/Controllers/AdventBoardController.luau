--!strict
-- AdventBoardController: the advent board on Bubble Square on this device (AdventBoardRules, issue 2376; switch
-- advent with christmasEvent and the town ring; TownMapService stands the board, TownPropRules station Advent).
-- While the calendar is offered (AdventController.view, also before the event starts) it draws a gold ring on the
-- ground in front of the board with the calendar's picture in the middle; walking into it opens the advent card and
-- walking out closes it (AdventBoardRules.step). Each door this player has opened turns on its hinge, for this
-- player only (the server never moves them), with the prize's picture in the nook behind it; a red ! hangs over the
-- star while today's door waits. All of it is local: nothing here fires a remote.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventBoardRules = require(Shared:WaitForChild("AdventBoardRules"))
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local AdventBoardController = {}

local LOOK_SECONDS = 1 -- how often the square is looked at for the board (it streams and comes with switches)
local WALK_SECONDS = 0.1 -- how often the ring checks where the player stands
local RING_NAME = "AdventRing"
local PRIZE_NAME = "AdventPrize"
local BANG_NAME = "ReadyBang" -- a plain red !; the shared one (issue 2339) takes its place by this name
local GOLD = Color3.fromHex("FFC94D")
local BANG_RED = Color3.fromHex("F0453A")
local SEGMENTS = 28 -- the ring's rim pieces
local RIM_STUDS = 0.45 -- the rim's width
local ICON_SHARE = 0.42 -- the calendar picture's width, of the ring's
local PRIZE_STUDS = 1.1
local BANG_STUDS = 3
local BANG_OVER = 1 -- studs over BangAnchor

type AdventView = {
	offered: boolean,
	running: boolean,
	opened: { number },
	today: number?,
}

local player = Players.LocalPlayer
local adventController: any = nil
local board: Model? = nil -- the board the doors were read from
local closed: { [Model]: CFrame } = {} -- each door's shut frame, read the first time it is seen
local applied: { [number]: number } = {} -- each door's turn as drawn
local ringMiddle: Vector3? = nil
local inside = false
local openedByRing = false

local function view(): AdventView?
	local controller = adventController
	if controller == nil then
		return nil
	end
	return controller.view() :: AdventView
end

local function findBoard(): Model?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local found = if stations
		then stations:FindFirstChild(TownPropRules.NAME_PREFIX .. AdventBoardRules.STATION)
		else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function localPart(name: string, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

-- The ring on the ground in front of the board: a gold rim, a faint gold floor and the calendar's picture lying in
-- the middle, its top toward the board so it reads for a player walking up.
local function drawRing(model: Model)
	local anchor = model:FindFirstChild(AdventBoardRules.PROMPT_ANCHOR, true)
	if not (anchor and anchor:IsA("Attachment")) then
		ringMiddle = nil
		return
	end
	local pivot = model:GetPivot()
	local front = Vector3.new(pivot.LookVector.X, 0, pivot.LookVector.Z)
	front = if front.Magnitude > 1e-3 then front.Unit else Vector3.new(0, 0, -1)
	local at = (anchor :: Attachment).WorldPosition
	local radius = AdventBoardRules.RADIUS
	local middle = Vector3.new(at.X, pivot.Position.Y, at.Z) + front * radius
	ringMiddle = middle
	if model:FindFirstChild(RING_NAME) then
		return
	end
	local ring = Instance.new("Model")
	ring.Name = RING_NAME
	local turn = pivot.Rotation
	local floor = localPart("Floor", ring)
	floor.Shape = Enum.PartType.Cylinder
	floor.Material = Enum.Material.SmoothPlastic
	floor.Color = GOLD
	floor.Transparency = 0.75
	floor.Size = Vector3.new(0.06, radius * 2, radius * 2)
	floor.CFrame = CFrame.new(middle + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	local chord = 2 * math.pi * radius / SEGMENTS + 0.1
	for k = 1, SEGMENTS do
		local angle = (k - 0.5) * 2 * math.pi / SEGMENTS
		local rim = localPart("Rim", ring)
		rim.Material = Enum.Material.Neon
		rim.Color = GOLD
		rim.Size = Vector3.new(RIM_STUDS, 0.12, chord)
		rim.CFrame = CFrame.new(middle + Vector3.new(0, 0.07, 0))
			* CFrame.Angles(0, angle, 0)
			* CFrame.new(radius - RIM_STUDS / 2, 0, 0)
	end
	local side = radius * 2 * ICON_SHARE
	local plate = localPart("Picture", ring)
	plate.Transparency = 1
	plate.Size = Vector3.new(side, 0.05, side)
	-- (ui CONTEXT, SurfaceGui axes) on a Top face the canvas's up is the part's -X, so a quarter turn puts it toward
	-- the board
	plate.CFrame = CFrame.new(middle + Vector3.new(0, 0.1, 0))
		* turn
		* CFrame.Angles(0, math.pi / 2, 0)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.CanvasSize = Vector2.new(256, 256)
	gui.LightInfluence = 0
	gui.Parent = plate
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = gui
	Icons.draw("Calendar", holder)
	ring.Parent = model
end

local function clearRing(model: Model?)
	local ring = if model then model:FindFirstChild(RING_NAME) else nil
	if ring then
		ring:Destroy()
	end
	ringMiddle = nil
end

-- Door `door` turned to `degrees` about its hinge; a swing to open over SWING_SECONDS when `swing`.
local function turnDoor(door: Model, degrees: number, swing: boolean)
	local known: CFrame? = closed[door]
	local from: CFrame = if known then known else door:GetPivot()
	closed[door] = from
	if not swing or Comfort.reducedMotion() then
		door:PivotTo(from * CFrame.Angles(0, math.rad(degrees), 0))
		return
	end
	local alpha = Instance.new("NumberValue")
	alpha.Value = 0
	alpha.Changed:Connect(function(value: number)
		if door.Parent then
			door:PivotTo(from * CFrame.Angles(0, math.rad(degrees * value), 0))
		end
	end)
	local tween = TweenService:Create(
		alpha,
		TweenInfo.new(
			AdventBoardRules.SWING_SECONDS,
			Enum.EasingStyle.Back,
			Enum.EasingDirection.Out
		),
		{ Value = 1 }
	)
	tween.Completed:Connect(function()
		alpha:Destroy()
	end)
	tween:Play()
end

-- The prize's picture in door `n`'s nook while it is open.
local function drawPrize(model: Model, n: number, open: boolean)
	local anchor = model:FindFirstChild(AdventBoardRules.PRIZE_PREFIX .. n, true)
	if not (anchor and anchor:IsA("Attachment")) then
		return
	end
	local old = anchor:FindFirstChild(PRIZE_NAME)
	if not open then
		if old then
			old:Destroy()
		end
		return
	end
	if old then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = PRIZE_NAME
	gui.Size = UDim2.fromScale(PRIZE_STUDS, PRIZE_STUDS)
	gui.MaxDistance = 70
	gui.LightInfluence = 0
	gui.Adornee = anchor
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = gui
	Icons.draw(AdventRules.iconOf(AdventRules.REWARDS[n], n), holder)
	gui.Parent = anchor
end

local function drawDoors(model: Model, opened: { number }, swing: boolean)
	local degrees = model:GetAttribute(AdventBoardRules.ANGLE_ATTRIBUTE)
	for _, child in model:GetChildren() do
		local n = child:GetAttribute(AdventBoardRules.DOOR_ATTRIBUTE)
		if not (child:IsA("Model") and type(n) == "number") then
			continue
		end
		local door: number = n
		local want = AdventBoardRules.angle(door, opened, degrees)
		if applied[door] ~= want then
			-- a door that was drawn shut and opens now swings; the first draw is at once
			turnDoor(child :: Model, want, swing and applied[door] == 0 and want ~= 0)
			applied[door] = want
		end
		drawPrize(model, door, want ~= 0)
	end
end

-- A plain red ! over the star while today's door waits.
local function drawBang(model: Model, want: boolean)
	local anchor = model:FindFirstChild(AdventBoardRules.BANG_ANCHOR, true)
	local old = if anchor then anchor:FindFirstChild(BANG_NAME) else nil
	if not want or not (anchor and anchor:IsA("Attachment")) then
		if old then
			old:Destroy()
		end
		return
	end
	if old then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = BANG_NAME
	gui.Size = UDim2.fromScale(BANG_STUDS, BANG_STUDS)
	gui.StudsOffsetWorldSpace = Vector3.new(0, BANG_OVER, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 200
	gui.Adornee = anchor
	local badge = Instance.new("TextLabel")
	badge.Name = "Badge"
	badge.Size = UDim2.fromScale(1, 1)
	badge.BackgroundColor3 = BANG_RED
	badge.Text = "!"
	badge.TextScaled = true
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.Font = Enum.Font.FredokaOne -- Kit.FONT
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = badge
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Color3.new(1, 1, 1)
	edge.Thickness = 3
	edge.Parent = badge
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.12, 0)
	pad.Parent = badge
	badge.Parent = gui
	gui.Parent = anchor
end

local function look()
	local model = findBoard()
	local fresh = model ~= board
	if fresh then
		-- a new board (placed again or streamed back in): its doors are shut, read them again
		board = model
		table.clear(closed)
		table.clear(applied)
	end
	if model == nil then
		ringMiddle = nil
		return
	end
	local now = view()
	if now == nil or not now.offered then
		clearRing(model)
		drawDoors(model, {}, false)
		drawBang(model, false)
		return
	end
	drawRing(model)
	drawDoors(model, now.opened, not fresh)
	drawBang(model, AdventBoardRules.bang(now.running, now.today))
end

-- The ring's walk-up: a step in opens the card, a step out closes the one the ring opened.
local function walk()
	local middle = ringMiddle
	local character = player.Character
	local root = if character then character.PrimaryPart else nil
	if middle == nil or root == nil then
		inside = false
		return
	end
	local at = root.Position
	local distance = Vector3.new(at.X - middle.X, 0, at.Z - middle.Z).Magnitude
	local now = view()
	local free = now ~= nil
		and now.offered
		and not UI.anyWindowOpen()
		and player:GetAttribute(CarryRules.ATTRIBUTE) == nil
	local step = AdventBoardRules.step(distance, inside, free)
	inside = step.inside
	if step.open then
		openedByRing = true
		UI.open(AdventRules.WINDOW)
	elseif step.close then
		if openedByRing and UI.isOpen(AdventRules.WINDOW) then
			UI.close(AdventRules.WINDOW)
		end
		openedByRing = false
	end
end

function AdventBoardController.Init(controllers: { [string]: any })
	adventController = controllers.AdventController
end

function AdventBoardController.Start()
	if adventController then
		adventController.onChanged(function()
			look()
		end)
	end
	task.spawn(function()
		while true do
			local ok, problem = pcall(function()
				look()
				return nil :: any
			end)
			if not ok then
				warn(`[AdventBoard] {problem}`)
			end
			task.wait(LOOK_SECONDS)
		end
	end)
	task.spawn(function()
		while true do
			walk()
			task.wait(WALK_SECONDS)
		end
	end)
end

return AdventBoardController
