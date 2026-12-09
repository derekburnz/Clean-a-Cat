--!strict
-- BoardController: draws the street board (BoardRules, switch streetBoard, issue 1767). BoardService places the board
-- on the street and mirrors its words into the ReplicatedStorage attribute BoardRules.ATTRIBUTE; this draws them on
-- the board's screen (a SurfaceGui on its Screen part: the newest updates and up to six ideas) and adds one hand
-- prompt that opens the board's window with the older entries. Walking past opens nothing. No remote.
-- (issue 2487) The board also stands on Bubble Square (TownPropRules station Board, placed by TownMapService as
-- Workspace.SpaPlots.Town.Stations.TownBoard). Before this only the street's copy was drawn, so the town's showed a
-- blank white screen; now every copy's Screen gets the same words and prompt.
local HttpService = game:GetService("HttpService")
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

local drawnOn: { BasePart } = {}

local function decode(text: string): unknown
	return HttpService:JSONDecode(text)
end

local function current(): BoardRules.Board
	return BoardView.decode(ReplicatedStorage:GetAttribute(BoardRules.ATTRIBUTE), decode)
end

local function screenOf(board: Instance?): BasePart?
	local screen = if board then board:FindFirstChild(BoardRules.SCREEN, true) else nil
	return if screen and screen:IsA("BasePart") then screen :: BasePart else nil
end

-- Every board's Screen that stands now: the street's, then the town square's.
local function screenParts(): { BasePart }
	local out: { BasePart } = {}
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local street = if plots then plots:FindFirstChild("Street") else nil
	local town = if plots then plots:FindFirstChild("Town") else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	for _, board in
		{
			if street then street:FindFirstChild(BoardRules.MODEL_NAME) else nil,
			if stations then stations:FindFirstChild(TownPropRules.NAME_PREFIX .. "Board") else nil,
		}
	do
		local screen = screenOf(board)
		if screen then
			table.insert(out, screen)
		end
	end
	return out
end

local function same(a: { BasePart }, b: { BasePart }): boolean
	if #a ~= #b then
		return false
	end
	for i, part in a do
		if b[i] ~= part then
			return false
		end
	end
	return true
end

local function drawOn(screen: BasePart, board: BoardRules.Board)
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
			end
		end)
	end
	local paper = (gui :: SurfaceGui):FindFirstChild("Paper") :: Frame
	BoardView.draw(
		paper,
		board,
		BoardRules.SHOWN_NEWS,
		BoardRules.SHOWN_IDEAS,
		SCREEN_PIC,
		os.time()
	)
end

local function draw()
	local board = current()
	UI.setBoard(board)
	if not LiveFlags.isOn(BoardRules.FLAG) then
		drawnOn = {}
		return
	end
	local screens = screenParts()
	for _, screen in screens do
		drawOn(screen, board)
	end
	drawnOn = screens
end

function BoardController.Init(_controllers: { [string]: any }) end

function BoardController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(BoardRules.ATTRIBUTE):Connect(draw)
	for _, flag in { BoardRules.FLAG, BoardRules.NEXT_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(draw)
	end
	-- the board streams in after the street; look for it now and then until it is drawn, and redraw each hour so the
	-- "New" tag and the next line follow the date
	task.spawn(function()
		local hourly = os.clock()
		while true do
			if not same(screenParts(), drawnOn) or os.clock() - hourly > 3600 then
				hourly = os.clock()
				draw()
			end
			task.wait(5)
		end
	end)
end

return BoardController
