--!strict
-- AdventBoardController: the advent board on Bubble Square on this device (AdventBoardRules, issue 2376; switch
-- advent with christmasEvent and the town ring; TownMapService stands the board, TownPropRules station Advent).
-- Each door this player has opened turns on its hinge, for this player only (the server never moves them), with the
-- prize's picture in the nook behind it. The board's gold ring and its red ! are WalkUpController's (the one walk-up
-- ring and the shared ReadyBang for every town stand, issues 2320 and 2339). All of it is local: nothing here fires a
-- remote.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventBoardRules = require(Shared:WaitForChild("AdventBoardRules"))
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))

local AdventBoardController = {}

local LOOK_SECONDS = 1 -- how often the square is looked at for the board (it streams and comes with switches)
local PRIZE_NAME = "AdventPrize"
local PRIZE_STUDS = 1.1

type AdventView = {
	offered: boolean,
	running: boolean,
	opened: { number },
	today: number?,
}

local adventController: any = nil
local board: Model? = nil -- the board the doors were read from
local closed: { [Model]: CFrame } = {} -- each door's shut frame, read the first time it is seen
local applied: { [number]: number } = {} -- each door's turn as drawn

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
		return
	end
	local now = view()
	if now == nil or not now.offered then
		drawDoors(model, {}, false)
		return
	end
	drawDoors(model, now.opened, not fresh)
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
end

return AdventBoardController
