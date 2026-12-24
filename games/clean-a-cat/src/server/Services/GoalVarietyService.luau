--!strict
-- GoalVarietyService: the goals that send a player somewhere (switch goalVariety, issue 3365; GoalVarietyRules).
-- Only the player's current Next goal is looked at, and only on the guide's VARIETY list:
--   * "Find your gift": a gift spot on the town ring is picked for this player (the valid one nearest their feet) and
--     set as their Player attribute GIFT_ATTRIBUTE; only their own client draws the box and its !. Walking within
--     GIFT_REACH studs of it saves the gift as found (save.goalMore) and clears the attribute. It has no lifetime: it
--     stays until it is found. The server checks the distance, so there is no remote and nothing a client can send.
--   * "Visit the <stand>": the player's feet within STAND_REACH studs of the stand's body saves the stand as visited.
-- GuideService reads the saved facts as state steps and pays the goal, so a gift found is paid like any goal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GoalVarietyRules = require(Shared:WaitForChild("GoalVarietyRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownGiftRules = require(Shared:WaitForChild("TownGiftRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))

local GoalVarietyService = {}

local RETRY = 2 -- seconds before a player's gift spot is tried for again when none fitted
local CANDIDATES = 6 -- valid ring points to choose the nearest from

local spots: { [Player]: Vector3 } = {}
local retryAt: { [Player]: number } = {}
local random = Random.new()

-- Whether `hit` is town ground: under Workspace.SpaPlots but not on a spa plot or a prop's blocker (as TownGiftService).
local function onTown(hit: Instance): boolean
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	if plots == nil or not hit:IsDescendantOf(plots) then
		return false
	end
	local at: Instance? = hit
	while at ~= nil and at ~= plots do
		if string.sub(at.Name, 1, 4) == "Plot" or at.Name == TownPropRules.BLOCK_NAME then
			return false
		end
		at = at.Parent
	end
	return true
end

local function feetOf(player: Player): Vector3?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then (root :: BasePart).Position else nil
end

-- The valid ring ground nearest `from`, out of CANDIDATES found, or nil when none fitted this time.
local function findSpot(from: Vector3): Vector3?
	local ignore: { Instance } = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignore, other.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = ignore
	local found: { Vector3 } = {}
	for _ = 1, GoalVarietyRules.SPOT_TRIES do
		local flat =
			TownGiftRules.ringPoint(SpaLayout.RING_CENTRE, random:NextNumber(), random:NextNumber())
		local result =
			Workspace:Raycast(flat + Vector3.new(0, 120, 0), Vector3.new(0, -260, 0), params)
		if result == nil or result.Normal.Y < 0.85 or not onTown(result.Instance) then
			continue
		end
		local blocked = false
		for _, other in
			Workspace:GetPartBoundsInBox(
				CFrame.new(result.Position + Vector3.new(0, 2, 0)),
				Vector3.new(3, 3.4, 3),
				overlap
			)
		do
			if other.CanCollide then
				blocked = true
				break
			end
		end
		if not blocked then
			table.insert(found, result.Position)
			if #found >= CANDIDATES then
				break
			end
		end
	end
	return GoalVarietyRules.nearest(from, found)
end

-- The stand model for `station` on the town, or nil.
local function standModel(station: string): Model?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stands = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local found = if stands
		then stands:FindFirstChild(TownPropRules.NAME_PREFIX .. station)
		else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

-- The model's box: its frame and size (the engine's typing says one value; it returns two).
local function bounds(model: Model): (CFrame, Vector3)
	local box: any = model
	return box:GetBoundingBox()
end

local function mark(_player: Player, save: any, key: string)
	local more: any = GoalVarietyRules.clean(save.goalMore)
	if key == "gift" then
		more.gift = true
	else
		local stands: { [string]: boolean } = more.stands or {}
		stands[key] = true
		more.stands = stands
	end
	save.goalMore = more
end

local function setSpot(player: Player, at: Vector3?)
	local current: any = player:GetAttribute(GoalVarietyRules.GIFT_ATTRIBUTE)
	if current ~= at then
		player:SetAttribute(GoalVarietyRules.GIFT_ATTRIBUTE, at)
	end
end

local function check(player: Player, clock: number)
	local save = DataService.get(player)
	if save == nil or save.guide == nil then
		setSpot(player, nil)
		return
	end
	local guide = GuideRules.clean(save.guide)
	-- under the switches: (indexEarly) the gift hunt and the Index goal trade places
	local current = if guide.at > GuideRules.VARIETY_BASE
		then GuideRules.stepNow(guide.at, LiveFlags.isOn)
		else nil
	local id = if current then current.id else nil
	local feet = feetOf(player)
	local more = GoalVarietyRules.clean((save :: any).goalMore)
	if id == "findGift" and more.gift ~= true and SpaLayout.ring() then
		local at: Vector3? = spots[player]
		if at == nil and feet ~= nil and clock >= (retryAt[player] or 0) then
			at = findSpot(feet)
			if at then
				spots[player] = at
			else
				retryAt[player] = clock + RETRY
			end
		end
		setSpot(player, at)
		if
			at ~= nil
			and feet ~= nil
			and GoalVarietyRules.within(feet, at, GoalVarietyRules.GIFT_REACH)
		then
			mark(player, save, "gift")
			spots[player] = nil
			setSpot(player, nil)
			-- (goalGiftOpen, issue 3810) the gift really opens: the town gift roll with its own reward
			local opened = LiveFlags.isOn(GoalVarietyRules.OPEN_FLAG)
				and require(script.Parent:WaitForChild("TownGiftService")).openFor(player, at)
			if not opened then
				NetService.notice(player, "You found your gift!", "info", "Gift")
			end
		end
		return
	end
	setSpot(player, nil)
	local stand = GoalVarietyRules.standOf(id)
	if
		stand == nil
		or feet == nil
		or (more.stands ~= nil and more.stands[stand.station] == true)
	then
		return
	end
	local model = standModel(stand.station)
	if model == nil then
		return
	end
	local cf, size = bounds(model)
	if
		GoalVarietyRules.boxDistance(cf:PointToObjectSpace(feet), size)
		<= GoalVarietyRules.STAND_REACH
	then
		mark(player, save, stand.station)
	end
end

function GoalVarietyService.Init(_services: { [string]: any }) end

function GoalVarietyService.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		spots[player] = nil
		retryAt[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(GoalVarietyRules.CHECK_SECONDS)
			local on = LiveFlags.isOn(GoalVarietyRules.FLAG) and LiveFlags.read()
			for _, player in Players:GetPlayers() do
				if on then
					local ok, err = pcall(function()
						check(player, os.clock())
					end)
					if not ok then
						warn(`[GoalVarietyService] {err}`)
					end
				else
					setSpot(player, nil)
				end
			end
		end
	end)
end

return GoalVarietyService
