--!strict
-- TownGiftService: the Christmas town gifts on the server (TownGiftRules; issues 2560, 2562, 2563). Behind townGifts
-- with christmasEvent, inside the Winter Bells dates and only while the town ring is placed (with cosmeticCrates on, the
-- event and its dates do not matter: TownGiftRules.running).
--   * Spawns gift boxes on the ring's ground (a ray down from a TownGiftRules.ringPoint, which must land on the town,
--     not on a spa plot, with room for the box), at most TownGiftRules.cap(active players) at once.
--   * Takes a gift away after its lifetime with no active player near, and after the hard lifetime whatever.
--   * One gift, one pickup: the first active player to reach it takes it, and it is destroyed here on the server in
--     that same step, before the reward is paid, so it goes for every player at once and nobody else can take it.
--     Switch giftNoWait (issue 3304): the wait between one player's pickups is 1 s, not 20 s (a box reached inside
--     the 20 s stood there shut, for everyone, with the player on it), and the pickup check runs every 0.1 s.
--   * Switch giftClear (issue 3628): no gift spawns within STAND_CLEAR studs of a town stand's body, so walking up
--     to the Ideas Board or a stand's ring never also picks up a gift and opens two windows at once.
--   * Picks up for an active player whose feet come within REACH: this check runs here on the server, so no client
--     remote is trusted. Daily cap (save field townGifts) and cooldown first; the reward is rolled here, paid, and
--     sent to that player alone (TownGiftOpened) for the roll pop-up. A player's first ever gift (switch giftFirst,
--     issue 3312) rolls from the crates and pets only.
-- Idle: a player counts as active only after moving MOVED_STUDS within IDLE_SECONDS, so a server with only idle
-- players spawns nothing and an idle player picks nothing up. Nothing here costs Robux or bells.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownGiftRules = require(Shared:WaitForChild("TownGiftRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local CheckinService = require(script.Parent:WaitForChild("CheckinService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local TownGiftService = {}

local TICK = 0.25 -- seconds between pickup checks
local QUICK_TICK = 0.1 -- (giftNoWait, issue 3304) the same, so a gift goes the moment a player reaches it
local SPAWN_TRIES = 10 -- ring points tried for one gift
local RETRY = 5 -- seconds before trying again when no point fitted
local CAP_NOTICE_EVERY = 60 -- seconds between "all found today" notices for one player
local SOURCE = "town_gift"

-- the stand-in's colours: the white and pink look (no purple), until Model-Agent's model lands (issue 2561)
local WHITE = Color3.fromHex("FFF8FB")
local PINK = Color3.fromHex("FF6FA8")

type Gift = { id: string, model: Model, at: Vector3, born: number }
type Track = { pos: Vector3, at: number }

local gifts: { [string]: Gift } = {}
local tracks: { [Player]: Track } = {}
local lastClaim: { [Player]: number } = {}
local capNoticeAt: { [Player]: number } = {}
local capGift: { [Player]: string } = {} -- (giftNoWait) the gift a player at the day's limit was last told at
local nextLeft = 0 -- (giftNoWait) when the Players' gifts left attribute is next written
local LEFT_EVERY = 1 -- seconds
local nextId = 0
local nextSpawn = 0
local random = Random.new()

local function folder(): Folder
	local found = Workspace:FindFirstChild(TownGiftRules.FOLDER)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = TownGiftRules.FOLDER
	made.Parent = Workspace
	return made
end

local function running(): boolean
	local now = ChristmasRules.now()
	return TownGiftRules.running(
		LiveFlags.isOn(TownGiftRules.FLAG),
		LiveFlags.isOn(TownGiftRules.EVENT_FLAG),
		ChristmasRules.running(true, now),
		SpaLayout.ring(),
		CosmeticCrateRules.on()
	)
end

local function part(
	model: Model,
	name: string,
	size: Vector3,
	at: Vector3,
	color: Color3,
	shape: Enum.PartType?
): Part
	local piece = Instance.new("Part")
	piece.Name = name
	piece.Size = size
	piece.Shape = shape or Enum.PartType.Block
	piece.Color = color
	piece.Material = Enum.Material.SmoothPlastic
	piece.Anchored = true
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.CFrame = CFrame.new(at)
	piece.Parent = model
	return piece
end

-- The parts stand-in: a white box with a pink ribbon cross and a pink bow, its pivot at the bottom centre.
local function standIn(): Model
	local model = Instance.new("Model")
	local box = part(model, "Box", Vector3.new(2.2, 2, 2.2), Vector3.new(0, 1, 0), WHITE)
	part(model, "Lid", Vector3.new(2.45, 0.45, 2.45), Vector3.new(0, 2.1, 0), WHITE)
	part(model, "RibbonX", Vector3.new(2.5, 2.4, 0.42), Vector3.new(0, 1.2, 0), PINK)
	part(model, "RibbonZ", Vector3.new(0.42, 2.4, 2.5), Vector3.new(0, 1.2, 0), PINK)
	part(
		model,
		"BowLeft",
		Vector3.new(0.75, 0.75, 0.75),
		Vector3.new(-0.42, 2.62, 0),
		PINK,
		Enum.PartType.Ball
	)
	part(
		model,
		"BowRight",
		Vector3.new(0.75, 0.75, 0.75),
		Vector3.new(0.42, 2.62, 0),
		PINK,
		Enum.PartType.Ball
	)
	model.PrimaryPart = box
	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

local function newModel(): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(TownGiftRules.ASSET) else nil
	local model: Model
	if asset and asset:IsA("Model") then
		model = (asset :: Model):Clone() :: Model
		for _, piece in model:GetDescendants() do
			if piece:IsA("BasePart") then
				local solid = piece :: BasePart
				solid.Anchored = true
				solid.CanCollide = false
				solid.CanQuery = false
				solid.CanTouch = false
			elseif piece:IsA("Script") or piece:IsA("LocalScript") then
				piece:Destroy()
			end
		end
	else
		model = standIn()
	end
	-- every client keeps every gift, so the ! shows from across the town
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	return model
end

-- Whether `hit` is town ground: under Workspace.SpaPlots but not on a spa plot or a prop's blocker.
local function onTown(hit: Instance): boolean
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	if plots == nil or not hit:IsDescendantOf(plots) then
		return false
	end
	local at: Instance? = hit
	while at ~= nil and at ~= plots do
		if string.sub(at.Name, 1, 4) == "Plot" or at.Name == "Blocker" then
			return false
		end
		at = at.Parent
	end
	return true
end

local function ignoreList(): { Instance }
	local list: { Instance } = { folder() }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end

-- (giftClear) Each town stand's body as a flat circle: the middle of its bounding box and half its widest side.
local function standCircles(): { TownGiftRules.Stand }
	local out: { TownGiftRules.Stand } = {}
	if not LiveFlags.isOn(TownGiftRules.CLEAR_FLAG) then
		return out
	end
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	if stations == nil then
		return out
	end
	for _, child in stations:GetChildren() do
		if child:IsA("Model") then
			local box, size = child:GetBoundingBox()
			table.insert(out, { at = box.Position, radius = math.max(size.X, size.Z) / 2 })
		end
	end
	return out
end

-- A free spot on the town's ground for a new gift, or nil.
local function findSpot(taken: { Vector3 }): Vector3?
	local stands = standCircles()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreList()
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = ignoreList()
	for _ = 1, SPAWN_TRIES do
		local flat =
			TownGiftRules.ringPoint(SpaLayout.RING_CENTRE, random:NextNumber(), random:NextNumber())
		if
			not TownGiftRules.farEnough(flat, taken)
			or not TownGiftRules.clearOfStands(flat, stands)
		then
			continue
		end
		local result =
			Workspace:Raycast(flat + Vector3.new(0, 120, 0), Vector3.new(0, -260, 0), params)
		if result == nil or result.Normal.Y < 0.85 or not onTown(result.Instance) then
			continue
		end
		local ground = result.Position
		-- room for the box: nothing solid where it would stand
		local blocked = false
		for _, other in
			Workspace:GetPartBoundsInBox(
				CFrame.new(ground + Vector3.new(0, 2, 0)),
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
			return ground
		end
	end
	return nil
end

local function remove(gift: Gift)
	gifts[gift.id] = nil
	gift.model:Destroy()
end

local function clearAll()
	for _, gift in gifts do
		remove(gift)
	end
end

local function spawnOne(clock: number): boolean
	local taken = {}
	for _, gift in gifts do
		table.insert(taken, gift.at)
	end
	local spot = findSpot(taken)
	if spot == nil then
		return false
	end
	nextId += 1
	local id = tostring(nextId)
	local model = newModel()
	model.Name = `TownGift{id}`
	model:SetAttribute(TownGiftRules.GIFT_ATTRIBUTE, id)
	model:PivotTo(CFrame.new(spot) * CFrame.Angles(0, random:NextNumber() * math.pi * 2, 0))
	model.Parent = folder()
	gifts[id] = { id = id, model = model, at = spot, born = clock }
	return true
end

-- Pays `entry` into the save. A crate or pet with the pets switch off pays its worth in coins.
local function pay(player: Player, save: any, entry: TownGiftRules.Reward)
	local petsOn = LiveFlags.isOn(CrateRules.FLAG)
	if entry.coins then
		CheckinService.give(player, save, { coins = entry.coins, text = entry.text }, 1, SOURCE)
	elseif entry.supply then
		CheckinService.give(
			player,
			save,
			{ supplies = { { item = entry.supply, uses = entry.uses or 1 } }, text = entry.text } :: any,
			1,
			SOURCE
		)
	elseif entry.cosmetic then
		CheckinService.give(
			player,
			save,
			{ cosmetic = entry.cosmetic, worth = entry.worth, text = entry.text },
			1,
			SOURCE
		)
	elseif entry.crate and petsOn then
		CheckinService.give(player, save, { crate = entry.crate, text = entry.text }, 1, SOURCE)
	elseif entry.pet and petsOn and PetService.givePet(player, entry.pet, 1) then
		Telemetry.event(player, "town_gift_pet", 1, { entry.pet })
	else
		CheckinService.give(
			player,
			save,
			{ coins = entry.worth or 0, text = entry.text },
			1,
			SOURCE
		)
	end
end

-- Player walked into `gift`: true when it was picked up.
local function claim(player: Player, gift: Gift, clock: number): boolean
	local save = DataService.get(player)
	if save == nil then
		return false
	end
	local day = TownGiftRules.today(save.townGifts, ChristmasRules.now())
	local why = TownGiftRules.blocked(
		day,
		lastClaim[player],
		clock,
		LiveFlags.isOn(TownGiftRules.QUICK_FLAG)
	)
	if why == "cap" and LiveFlags.isOn(TownGiftRules.QUICK_FLAG) then
		-- (giftNoWait) told each time they reach a gift, so a box that stays shut always says why
		local said = capNoticeAt[player]
		if TownGiftRules.capSays(gift.id, capGift[player], if said then clock - said else nil) then
			capNoticeAt[player] = clock
			NetService.notice(player, TownGiftRules.CAP_TEXT, "info", "Gift")
		end
		capGift[player] = gift.id
		return false
	elseif why == "cap" then
		local said = capNoticeAt[player]
		if said == nil or clock - said >= CAP_NOTICE_EVERY then
			capNoticeAt[player] = clock
			NetService.notice(
				player,
				"You found all of today's gifts! More tomorrow",
				"info",
				"Gift"
			)
		end
		return false
	elseif why ~= nil then
		return false
	end
	-- (giftFirst, issue 3312) a save with no townGifts never picked one up: its first gift is a crate or better
	local first = TownGiftRules.isFirst(save.townGifts)
		and TownGiftRules.firstOn(
			LiveFlags.isOn(TownGiftRules.FIRST_FLAG),
			LiveFlags.isOn(CrateRules.FLAG)
		)
	-- saved as taken before it pays, so nothing pays twice
	day.count += 1
	save.townGifts = { day = day.day, count = day.count }
	lastClaim[player] = clock
	local at = gift.at
	remove(gift)
	local roll = random:NextNumber()
	local entry = if first then TownGiftRules.pickFirst(roll) else TownGiftRules.pick(roll)
	pay(player, save, entry)
	if LiveFlags.isOn(TownGiftRules.QUICK_FLAG) then
		player:SetAttribute(TownGiftRules.LEFT_ATTRIBUTE, TownGiftRules.DAILY_CAP - day.count)
	end
	NetService.fire(
		player,
		TownGiftRules.REMOTE,
		entry.id,
		at,
		TownGiftRules.DAILY_CAP - day.count,
		first
	)
	Telemetry.event(player, "town_gift", TownGiftRules.rank(entry.rarity), { entry.id })
	return true
end

local function feetOf(player: Player): Vector3?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then (root :: BasePart).Position else nil
end

local function step(clock: number)
	if not running() then
		if next(gifts) ~= nil then
			clearAll()
		end
		return
	end
	-- who is active: moved MOVED_STUDS since their last mark, within IDLE_SECONDS
	local active: { [Player]: Vector3 } = {}
	local activeCount = 0
	for _, player in Players:GetPlayers() do
		local feet = feetOf(player)
		if feet == nil then
			continue
		end
		local track = tracks[player]
		if track == nil then
			-- a new character starts idle until it moves
			tracks[player] = { pos = feet, at = -math.huge }
		elseif (feet - track.pos).Magnitude >= TownGiftRules.MOVED_STUDS then
			track.pos = feet
			track.at = clock
		end
		local mark = tracks[player]
		if TownGiftRules.active(mark.at, clock) then
			active[player] = feet
			activeCount += 1
		end
	end
	-- pickups, then the old gifts go
	for _, gift in gifts do
		local near = false
		for player, feet in active do
			if
				TownGiftRules.within(feet, gift.at, TownGiftRules.REACH)
				and claim(player, gift, clock)
			then
				break
			end
			if TownGiftRules.within(feet, gift.at, TownGiftRules.KEEP_NEAR) then
				near = true
			end
		end
		if gifts[gift.id] ~= nil and TownGiftRules.expired(clock - gift.born, near) then
			remove(gift)
		end
	end
	if LiveFlags.isOn(TownGiftRules.QUICK_FLAG) then
		-- a player at the day's limit who stepped off the gift is told again at the next one they reach
		for player, id in capGift do
			local gift = gifts[id]
			local feet = feetOf(player)
			if
				gift == nil
				or feet == nil
				or not TownGiftRules.within(feet, gift.at, TownGiftRules.REACH)
			then
				capGift[player] = nil
			end
		end
		-- each player's gifts left today, for their own ! markers (TownGiftRules.markerLeft); a new UTC day refills it
		if clock >= nextLeft then
			nextLeft = clock + LEFT_EVERY
			local now = ChristmasRules.now()
			for _, player in Players:GetPlayers() do
				local save = DataService.get(player)
				if save ~= nil then
					local day = TownGiftRules.today(save.townGifts, now)
					player:SetAttribute(
						TownGiftRules.LEFT_ATTRIBUTE,
						TownGiftRules.DAILY_CAP - day.count
					)
				end
			end
		end
	end
	-- a new gift while under the cap
	if clock >= nextSpawn then
		local count = 0
		for _ in gifts do
			count += 1
		end
		if count < TownGiftRules.cap(activeCount) then
			nextSpawn = if spawnOne(clock) then clock + TownGiftRules.SPAWN_EVERY else clock + RETRY
		else
			nextSpawn = clock + RETRY
		end
	end
end

-- (goalGiftOpen, issue 3810; Derek 2026-12-21: "on the \"you found your gift\" make it actually open a gift") The
-- "Find your gift" goal's own gift, reached at `at` (GoalVarietyService checked the distance on the server): rolled
-- from the same table, paid here and sent to that player for the gift roll pop-up, like a town gift. It does not
-- count toward the daily town gift limit; a player's first gift still rolls a crate or better. Needs townGifts, so
-- the client has the pop-up: false (nothing paid) when that is off, and the caller keeps its plain notice.
function TownGiftService.openFor(player: Player, at: Vector3): boolean
	if not LiveFlags.isOn(TownGiftRules.FLAG) then
		return false
	end
	local save = DataService.get(player)
	if save == nil then
		return false
	end
	local day = TownGiftRules.today(save.townGifts, ChristmasRules.now())
	local first = TownGiftRules.isFirst(save.townGifts)
		and TownGiftRules.firstOn(
			LiveFlags.isOn(TownGiftRules.FIRST_FLAG),
			LiveFlags.isOn(CrateRules.FLAG)
		)
	if first then
		-- saved before it pays: no longer a first gift, today's count as it was
		save.townGifts = { day = day.day, count = day.count }
	end
	local roll = random:NextNumber()
	local entry = if first then TownGiftRules.pickFirst(roll) else TownGiftRules.pick(roll)
	pay(player, save, entry)
	NetService.fire(
		player,
		TownGiftRules.REMOTE,
		entry.id,
		at,
		TownGiftRules.DAILY_CAP - day.count,
		first
	)
	Telemetry.event(player, "town_gift", TownGiftRules.rank(entry.rarity), { entry.id, "goal" })
	return true
end

function TownGiftService.Init(_services: { [string]: any }) end

function TownGiftService.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		tracks[player] = nil
		lastClaim[player] = nil
		capNoticeAt[player] = nil
		capGift[player] = nil
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(function()
				step(os.clock())
			end)
			if not ok then
				warn(`[TownGiftService] {err}`)
			end
			task.wait(if LiveFlags.isOn(TownGiftRules.QUICK_FLAG) then QUICK_TICK else TICK)
		end
	end)
end

return TownGiftService
