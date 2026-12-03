--!strict
-- FigureWatchController: this device measures its own customers (switch figureWatch, issue 1579; WatchRules).
--
-- Every WatchRules.LOOK_SECONDS it goes through every customer at a door (the figures tagged WalkRules.TAG in a
-- plot's "Customers" folder) and checks each part against where a pose can put it, from the spot the customer
-- stands on. A customer with a part out of reach is a split: the leg left on the pavement in Derek's screenshot of
-- 2026-12-03. Each split customer is counted once and named once in this device's log. Once a minute the counts go
-- to the server (FigureWatch), apart for customers this device built (localCustomers) and ones the server built.
-- A leaving customer is not measured: its walk off is a copy Motion-FX moves.
-- Nothing is shown to the player and nothing in the game depends on it.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local LineRecord = require(Shared:WaitForChild("LineRecord"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WalkRules = require(Shared:WaitForChild("WalkRules"))
local WatchRules = require(Shared:WaitForChild("WatchRules"))

local LEAVING_ATTRIBUTE = "LineLeaving"
local CARRIER_NAME = "Carrier"

local FigureWatchController = {}

type Tally = { looks: number, splits: number, worst: number }

local tallies: { [boolean]: Tally } = {
	[true] = { looks = 0, splits = 0, worst = 0 }, -- built on this device
	[false] = { looks = 0, splits = 0, worst = 0 }, -- built by the server
}
local counted: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- How far over its reach the worst part under `root` is, and that part. `kind` is what `root` belongs to.
local function worstIn(root: Instance, pivot: CFrame, kind: WatchRules.Kind): (number, Instance?)
	local worst = 0
	local which: Instance? = nil
	for _, child in root:GetChildren() do
		local childKind: WatchRules.Kind = kind
		if child.Name == CounterRules.CAT_NAME or child.Name == LineRecord.GONE_NAME then
			childKind = "cat"
		elseif child.Name == CARRIER_NAME then
			childKind = "carrier"
		end
		if child:IsA("BasePart") then
			local over = WatchRules.over(pivot:PointToObjectSpace(child.Position), childKind)
			if over > worst then
				worst, which = over, child
			end
		end
		local below, part = worstIn(child, pivot, childKind)
		if below > worst then
			worst, which = below, part
		end
	end
	return worst, which
end

-- One look at every customer. Returns how many it measured (for the fake game's check).
function FigureWatchController.look(): number
	local measured = 0
	for _, instance in CollectionService:GetTagged(WalkRules.TAG) do
		local home = instance.Parent
		local plot = if home then home.Parent else nil
		if
			not instance:IsA("Model")
			or home == nil
			or plot == nil
			or home.Name ~= LineRecord.FIGURES
			or instance:GetAttribute(LEAVING_ATTRIBUTE) == true
			or not instance:IsDescendantOf(Workspace)
		then
			continue
		end
		local figure = instance :: Model
		local tally = tallies[plot:FindFirstChild(LineRecord.FOLDER) ~= nil]
		tally.looks += 1
		measured += 1
		local over, part = worstIn(figure, figure:GetPivot(), "body")
		if over > 0 and not counted[figure] then
			counted[figure] = true
			tally.splits += 1
			tally.worst = math.max(tally.worst, over)
			warn(
				`[FigureWatch] {figure.Name} is split: {if part then part.Name else "a part"} is {math.ceil(
					over
				)} studs out of reach`
			)
		end
	end
	return measured
end

-- What would be sent now for customers built here (`own`) or by the server: (looks, splits, worst), nil with nothing
-- measured. Starts that count again.
function FigureWatchController.take(own: boolean): (number?, number?, number?)
	local tally = tallies[own]
	if tally.looks == 0 then
		return nil, nil, nil
	end
	local looks = math.min(tally.looks, WatchRules.MAX_LOOKS)
	local splits = math.min(tally.splits, WatchRules.MAX_SPLITS, looks)
	local worst = if splits > 0
		then math.clamp(math.ceil(tally.worst), 1, WatchRules.MAX_OVER)
		else 0
	tally.looks, tally.splits, tally.worst = 0, 0, 0
	return looks, splits, worst
end

function FigureWatchController.Init(_controllers: { [string]: any }) end

function FigureWatchController.Start()
	task.spawn(function()
		local sinceReport = 0
		while true do
			task.wait(WatchRules.LOOK_SECONDS)
			if not LiveFlags.isOn(WatchRules.FLAG) then
				continue
			end
			FigureWatchController.look()
			sinceReport += WatchRules.LOOK_SECONDS
			if sinceReport >= WatchRules.REPORT_SECONDS then
				sinceReport = 0
				for _, own in { true, false } do
					local looks, splits, worst = FigureWatchController.take(own)
					if looks then
						Remotes.event(WatchRules.REMOTE):FireServer(looks, splits, worst, own)
					end
				end
			end
		end
	end)
end

return FigureWatchController
