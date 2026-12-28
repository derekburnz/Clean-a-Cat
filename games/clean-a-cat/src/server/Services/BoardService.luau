--!strict
-- BoardService: the street board (BoardRules, issue 1767), behind the switch streetBoard, off by default.
-- With the switch on and the street placed, it puts one CleanACat_Prop_IdeasBoard at the street model's IdeasBoardSpot
-- (Model-Agent's Attachment; with no spot nothing is placed) and reads the board's words from the DataStore entry
-- BoardRules.STORE / KEY when it starts and each READ_SECONDS. The cleaned board goes to every device as JSON in the
-- ReplicatedStorage attribute BoardRules.ATTRIBUTE; BoardController draws it. No remote: devices only read.
-- The entry is written only by tools/opencloud/board.sh (the team's own words and our own icon names).
-- (issue 2605, switch boardUpdates) The repo's update files (Shared.BoardUpdates, one ModuleScript per update) are
-- added to the entry's news, each only while its own switch is on (BoardRules.withUpdates).
-- (issue 4928) An update with a start or an end shows only between them, on the CatPass's clock (CatPassRules.now), and
-- the board is read again within seconds of one passing. A read the DataStore refuses is tried again after
-- RETRY_SECONDS, and meanwhile the board is drawn from the last good one, so an update still starts on time.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoardRules = require(Shared:WaitForChild("BoardRules"))
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))

local BoardService = {}

local store: DataStore? = nil
local lastRead = -math.huge
local warned = false
local RETRY_SECONDS = 30
local lastGood: unknown = nil -- the entry's value at the last read that worked
local everRead = false
-- (issue 4928) the board as last read is right from readAt until changeAt, when an update starts or ends (nil: none does)
local readAt = 0
local changeAt: number? = nil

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
	local asset = AssetStashService.find(BoardRules.ASSET) -- (stashMore) kept off the phones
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

local function updatesOn(): boolean
	return LiveFlags.isOn(BoardRules.UPDATES_FLAG)
end

-- The BoardUpdates files' tables, newest file name first (names start with the date), so one day's updates show in
-- a fixed order. A file that does not load is skipped; BoardRules.clean drops one with bad fields.
local function repoUpdates(): { unknown }
	local out: { unknown } = {}
	local folder = Shared:FindFirstChild(BoardRules.UPDATES_FOLDER)
	if folder == nil then
		return out
	end
	local files = folder:GetChildren()
	table.sort(files, function(a: Instance, b: Instance): boolean
		return a.Name > b.Name
	end)
	for _, file in files do
		if file:IsA("ModuleScript") then
			local ok, update = pcall(function(): unknown
				return (require :: any)(file)
			end)
			if ok then
				table.insert(out, update)
			end
		end
	end
	return out
end

-- The DataStore entry's value, or (false, nil) when it cannot be read now.
local function fetch(): (boolean, unknown)
	if store == nil then
		local ok, found = pcall(function()
			return DataStoreService:GetDataStore(BoardRules.STORE)
		end)
		if not ok then
			return false, nil
		end
		store = found
	end
	local from = store :: DataStore
	return pcall(function(): unknown
		return from:GetAsync(BoardRules.KEY)
	end)
end

local function read()
	if not on() then
		ReplicatedStorage:SetAttribute(BoardRules.ATTRIBUTE, nil)
		return
	end
	lastRead = os.clock()
	local updates = if updatesOn() then repoUpdates() else {}
	local now = CatPassRules.now()
	readAt = now
	changeAt = BoardRules.nextChange(updates, now)
	local ok, raw = fetch()
	if ok then
		lastGood, everRead = raw, true
	else
		-- the last good entry stands in, with the updates as they are now; before any, the repo's updates show on
		-- their own (boardUpdates)
		lastRead = os.clock() - BoardRules.READ_SECONDS + RETRY_SECONDS
		if not (everRead or updatesOn()) then
			return
		end
		raw = lastGood
	end
	local value: unknown = if updatesOn()
		then BoardRules.withUpdates(raw, updates, LiveFlags.isOn, now)
		else raw
	local encoded = HttpService:JSONEncode(BoardRules.clean(value))
	if ReplicatedStorage:GetAttribute(BoardRules.ATTRIBUTE) ~= encoded then
		ReplicatedStorage:SetAttribute(BoardRules.ATTRIBUTE, encoded)
	end
end

-- (issue 4928) True once an update has started or ended since the last read, or the dev test clock was turned back.
local function timePassed(): boolean
	local now = CatPassRules.now()
	return now < readAt or (changeAt ~= nil and now >= changeAt)
end

function BoardService.Init(_services: { [string]: any }) end

function BoardService.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BoardRules.FLAG)
		:Connect(function()
			place()
			read()
		end)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BoardRules.UPDATES_FLAG)
		:Connect(read)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(place)
	task.spawn(function()
		while true do
			place()
			if on() and (os.clock() - lastRead >= BoardRules.READ_SECONDS or timePassed()) then
				read()
			end
			task.wait(5)
		end
	end)
end

return BoardService
