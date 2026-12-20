--!strict
-- BoardController: draws the street board (BoardRules, switch streetBoard, issue 1767). BoardService places the board
-- on the street and mirrors its words into the ReplicatedStorage attribute BoardRules.ATTRIBUTE; this draws them on
-- the board's screen (a SurfaceGui on its Screen part: the newest updates and up to six ideas) and adds one hand
-- prompt that opens the board's window with the older entries. Walking past opens nothing. No remote.
-- (issue 2605, switch boardUpdates) Also draws on the town's board (TownMapService's Town<station> prop on Bubble
-- Square), which stood blank before, and shows up to SHOWN_NEWS_FULL updates on the screen while no ideas show.
-- (issue 3569, switch boardLeave) A window the Look prompt opened closes once the player walks more than
-- BoardRules.LEAVE_REACH studs from the board, like a town stand's ring. Closed by hand first, it is left alone.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoardRules = require(Shared:WaitForChild("BoardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local Client = script.Parent.Parent
local BoardView = require(Client:WaitForChild("UI"):WaitForChild("BoardView"))
local UI = require(Client:WaitForChild("UI"))

local BoardController = {}

local PIXELS_PER_STUD = 90
local SCREEN_PIC = 66 -- px on the board's screen: big enough to read from 20 studs on a phone

local drawnOn: BasePart? = nil
local LEAVE_TICK = 0.25 -- seconds between distance checks while a Look window is up
local leaveWatch = 0 -- bumped by each Look press, so only the newest watch runs

local function decode(text: string): unknown
	return HttpService:JSONDecode(text)
end

local function current(): BoardRules.Board
	return BoardView.decode(ReplicatedStorage:GetAttribute(BoardRules.ATTRIBUTE), decode)
end

local function updatesOn(): boolean
	return LiveFlags.isOn(BoardRules.UPDATES_FLAG)
end

local function screenPart(): BasePart?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local street = if plots then plots:FindFirstChild("Street") else nil
	local board: Instance? = if street then street:FindFirstChild(BoardRules.MODEL_NAME) else nil
	if board == nil and plots and updatesOn() then
		-- (boardUpdates) the town's board on Bubble Square
		local town = plots:FindFirstChild(SpaLayout.RING_NAME)
		local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
		board = if stations
			then stations:FindFirstChild(TownPropRules.NAME_PREFIX .. "Board")
			else nil
	end
	local screen = if board then board:FindFirstChild(BoardRules.SCREEN, true) else nil
	return if screen and screen:IsA("BasePart") then screen :: BasePart else nil
end

-- (boardLeave) the Look prompt opened the window: close it once the player walks away from `screen`
local function watchLeave(screen: BasePart)
	leaveWatch += 1
	local mine = leaveWatch
	task.spawn(function()
		while mine == leaveWatch do
			task.wait(LEAVE_TICK)
			if mine ~= leaveWatch or not UI.isOpen(BoardRules.WINDOW) or screen.Parent == nil then
				return
			end
			local character = Players.LocalPlayer.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			local distance: number? = if root and root:IsA("BasePart")
				then (root.Position - screen.Position).Magnitude
				else nil
			if BoardRules.walkedAway(distance) then
				UI.close(BoardRules.WINDOW)
				return
			end
		end
	end)
end

local function draw()
	local board = current()
	UI.setBoard(board)
	local screen = screenPart()
	if screen == nil or not LiveFlags.isOn(BoardRules.FLAG) then
		drawnOn = nil
		return
	end
	local gui = screen:FindFirstChild("BoardGui") :: SurfaceGui?
	if gui == nil then
		local made = Instance.new("SurfaceGui")
		made.Name = "BoardGui"
		made.Face = Enum.NormalId.Front
		made.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		made.PixelsPerStud = PIXELS_PER_STUD
		made.LightInfluence = 0
		made.Parent = screen
		local paper = Instance.new("Frame")
		paper.Name = "Paper"
		paper.BackgroundColor3 = Color3.fromHex("FFFDF5")
		paper.Size = UDim2.fromScale(1, 1)
		paper.Parent = made
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
		pad.Parent = paper
		gui = made
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "BoardPrompt"
		prompt.ActionText = "Look"
		prompt.ObjectText = BoardRules.NEWS_TITLE
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = BoardRules.PROMPT_REACH
		prompt.RequiresLineOfSight = false
		prompt.Parent = screen
		prompt.Triggered:Connect(function()
			if LiveFlags.isOn(BoardRules.FLAG) then
				UI.open(BoardRules.WINDOW)
				local on = prompt.Parent
				if LiveFlags.isOn(BoardRules.LEAVE_FLAG) and on and on:IsA("BasePart") then
					watchLeave(on :: BasePart)
				end
			end
		end)
	end
	drawnOn = screen
	local paper = (gui :: SurfaceGui):FindFirstChild("Paper") :: Frame
	-- (boardUpdates) with no ideas to show, the screen has room for two rows of updates
	local news = if updatesOn() and #board.ideas == 0
		then BoardRules.SHOWN_NEWS_FULL
		else BoardRules.SHOWN_NEWS
	BoardView.draw(paper, board, news, BoardRules.SHOWN_IDEAS, SCREEN_PIC, os.time())
end

function BoardController.Init(_controllers: { [string]: any }) end

function BoardController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(BoardRules.ATTRIBUTE):Connect(draw)
	for _, flag in { BoardRules.FLAG, BoardRules.NEXT_FLAG, BoardRules.UPDATES_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(draw)
	end
	-- the board streams in after the street; look for it now and then until it is drawn, and redraw each hour so the
	-- "New" tag and the next line follow the date
	task.spawn(function()
		local hourly = os.clock()
		while true do
			local screen = screenPart()
			if screen ~= drawnOn or os.clock() - hourly > 3600 then
				hourly = os.clock()
				draw()
			end
			task.wait(5)
		end
	end)
end

return BoardController
