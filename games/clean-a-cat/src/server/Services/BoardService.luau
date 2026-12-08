--!strict
-- BoardService: the street board (BoardRules, issue 1767), behind the switch streetBoard, off by default.
-- With the switch on and the street placed, it puts one CleanACat_Prop_IdeasBoard at the street model's IdeasBoardSpot
-- (Model-Agent's Attachment; with no spot nothing is placed) and reads the board's words from the DataStore entry
-- BoardRules.STORE / KEY when it starts and each READ_SECONDS. The cleaned board goes to every device as JSON in the
-- ReplicatedStorage attribute BoardRules.ATTRIBUTE; BoardController draws it. No remote: devices only read.
-- The entry is written only by tools/opencloud/board.sh (the team's own words and our own icon names).
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoardRules = require(Shared:WaitForChild("BoardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local BoardService = {}

local store: DataStore? = nil
local lastRead = -math.huge
local warned = false

local function on(): boolean
	return LiveFlags.isOn(BoardRules.FLAG)
end

local function street(): Instance?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	return if plots then plots:FindFirstChild("Street") else nil
end

local function placed(): Instance?
	local folder = street()
	return if folder then folder:FindFirstChild(BoardRules.MODEL_NAME) else nil
end

local function place()
	local existing = placed()
	if not on() then
		if existing then
			existing:Destroy()
		end
		return
	end
	local folder = street()
	if existing or folder == nil then
		return
	end
	local spot = folder:FindFirstChild(BoardRules.SPOT, true)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(BoardRules.ASSET) else nil
	if not (spot and spot:IsA("Attachment") and asset and asset:IsA("Model")) then
		if not warned then
			warned = true
			warn(
				`[BoardService] no {BoardRules.SPOT} in the street or no {BoardRules.ASSET}; the board is not placed`
			)
		end
		return
	end
	local board = (asset :: Model):Clone()
	board.Name = BoardRules.MODEL_NAME
	board:PivotTo((spot :: Attachment).WorldCFrame)
	for _, part in board:GetDescendants() do
		if part:IsA("BasePart") then
			(part :: BasePart).Anchored = true
		end
	end
	board.Parent = folder
end

local function read()
	if not on() then
		ReplicatedStorage:SetAttribute(BoardRules.ATTRIBUTE, nil)
		return
	end
	lastRead = os.clock()
	if store == nil then
		local ok, found = pcall(function()
			return DataStoreService:GetDataStore(BoardRules.STORE)
		end)
		if not ok then
			return
		end
		store = found
	end
	local from = store :: DataStore
	local ok, raw = pcall(function()
		return from:GetAsync(BoardRules.KEY)
	end)
	if not ok then
		return -- the last good board stays; the next read tries again
	end
	local encoded = HttpService:JSONEncode(BoardRules.clean(raw))
	if ReplicatedStorage:GetAttribute(BoardRules.ATTRIBUTE) ~= encoded then
		ReplicatedStorage:SetAttribute(BoardRules.ATTRIBUTE, encoded)
	end
end

function BoardService.Init(_services: { [string]: any }) end

function BoardService.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BoardRules.FLAG)
		:Connect(function()
			place()
			read()
		end)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(place)
	task.spawn(function()
		while true do
			place()
			if on() and os.clock() - lastRead >= BoardRules.READ_SECONDS then
				read()
			end
			task.wait(5)
		end
	end)
end

return BoardService
