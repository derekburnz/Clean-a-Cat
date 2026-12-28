--!strict
-- OwnerModeService: the game owner's two tools (OwnerModeRules, switches ownerMode and ownerSpectate, issues 3385 and
-- 3386). Who the owner is comes from Roblox on the server (the creator, or the owner of the creating group; any
-- player in Studio); the client is never asked. Every other player gets no attribute, no state and no answer.
--   Owner mode: ON by default, kept in the owner's own DataStore key (not the save, so the save schema is untouched).
--     OwnerModeService.passesOff(player)   owner mode is off for the owner: PassService and OwnerTestService treat
--                                          the owner as a normal player
--     OwnerModeService.grantsAll(player)   owner mode is on for the owner: PassService owns every pass but Lou
--     OwnerModeService.freeSkips(player)   same: BuildService finishes a build at once with no price
--     OwnerModeService.waitReady(player)   yields until the owner lookup and the saved mode are known
--   Spectate: RequestSpectate(userId) hides the owner's avatar from everyone and holds it still (so a hidden owner
--     cannot trip a prompt), and asks Roblox to stream the watched player's area to the owner so the camera has
--     something to show. nil, a respawn, the target leaving the server with nobody left, or the owner leaving ends it.
--   Spectate time (switch ownerSpectateTime, issue 4714): each accepted RequestSpectate is answered with SpectateTime,
--     to that owner alone: the watched player's play time in all and this visit (Telemetry, the save's playSeconds). It
--     waits while their save loads or Roblox's ad still plays for them. The owner's device counts on from there.
--   Spectate wash (switch ownerSpectateWash, issue 4754): the watched player's device is told so (WashWatched, to that
--     device alone) and sends the wash on its screen (ReportWash) until it is told to stop. A report from anyone nobody
--     watches is dropped; one from a watched player is checked and built anew (WashWatchRules) and goes to their owner
--     alone (SpectateWash). It is only shown: nothing here reads it.
local DataStoreService = game:GetService("DataStoreService")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnerModeRules = require(Shared:WaitForChild("OwnerModeRules"))
local Signal = require(Shared:WaitForChild("Signal"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WashWatchRules = require(Shared:WaitForChild("WashWatchRules"))

local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local OwnerModeService = {}

local STORE_NAME = "CleanACat_OwnerMode_v1"
local STREAM_EVERY = 2 -- seconds between asking Roblox to stream the watched player's area to the owner
local WAIT_MOST = 12 -- seconds waitReady waits at most

OwnerModeService.changed = Signal.new() :: Signal.Signal<Player>

local ownerId: number? = nil -- the owner's user id once looked up (0 when none could be found)
local lookedUp = false
local modeOn: { [Player]: boolean } = {} -- the owner's saved mode, once loaded
local watching: { [Player]: number } = {} -- owner -> the user id being watched
local timeWaits: { [Player]: boolean? } = {} -- owners whose watched player has no play time to send yet
local washTold: { [Player]: boolean? } = {} -- players whose device was told to send its wash
local hidden: { [Player]: { parts: { [Instance]: number }, anchored: boolean } } = {}
local store: DataStore? = nil

local function lookupOwner()
	if RunService:IsStudio() then
		lookedUp = true
		return -- every player is the owner in Studio
	end
	local id = 0
	local ok, result = pcall(function(): number
		if game.CreatorType == Enum.CreatorType.Group then
			local info = GroupService:GetGroupInfoAsync(game.CreatorId)
			local owner = if type(info) == "table" then info.Owner else nil
			return if type(owner) == "table" and type(owner.Id) == "number" then owner.Id else 0
		end
		return game.CreatorId
	end)
	if ok and type(result) == "number" then
		id = result
	end
	ownerId = id
	lookedUp = true
end

function OwnerModeService.isOwner(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	local id = ownerId
	return id ~= nil and id > 0 and player.UserId == id
end

local function toolsOn(): boolean
	return LiveFlags.isOn(OwnerModeRules.MODE_FLAG)
end

function OwnerModeService.passesOff(player: Player): boolean
	return toolsOn() and OwnerModeService.isOwner(player) and modeOn[player] == false
end

function OwnerModeService.grantsAll(player: Player): boolean
	return toolsOn() and OwnerModeService.isOwner(player) and modeOn[player] == true
end

OwnerModeService.freeSkips = OwnerModeService.grantsAll

function OwnerModeService.waitReady(player: Player)
	local deadline = os.clock() + WAIT_MOST
	while not lookedUp and os.clock() < deadline and player.Parent == Players do
		task.wait(0.1)
	end
	if not OwnerModeService.isOwner(player) then
		return
	end
	while modeOn[player] == nil and os.clock() < deadline and player.Parent == Players do
		task.wait(0.1)
	end
end

local function show(player: Player)
	local owner = OwnerModeService.isOwner(player)
	local shown: boolean? = if owner
			and (toolsOn() or LiveFlags.isOn(OwnerModeRules.SPECTATE_FLAG))
		then true
		else nil
	if player:GetAttribute(OwnerModeRules.OWNER_ATTRIBUTE) ~= shown then
		player:SetAttribute(OwnerModeRules.OWNER_ATTRIBUTE, shown)
	end
	local on: boolean? = if shown and modeOn[player] ~= nil then modeOn[player] else nil
	if player:GetAttribute(OwnerModeRules.MODE_ATTRIBUTE) ~= on then
		player:SetAttribute(OwnerModeRules.MODE_ATTRIBUTE, on)
	end
end

local function keyOf(player: Player): string
	return tostring(player.UserId)
end

local function load(player: Player)
	if not lookedUp then
		OwnerModeService.waitReady(player)
	end
	if player.Parent ~= Players or not OwnerModeService.isOwner(player) then
		show(player)
		return
	end
	local saved: unknown = nil
	local s = store
	if s then
		local ok, value = pcall(function(): unknown
			return s:GetAsync(keyOf(player))
		end)
		if ok then
			saved = value
		end
	end
	if player.Parent ~= Players then
		return
	end
	modeOn[player] = OwnerModeRules.stored(saved)
	show(player)
	OwnerModeService.changed:Fire(player)
end

local function save(player: Player, on: boolean)
	local s = store
	if s == nil then
		return
	end
	local ok, err = pcall(function()
		s:SetAsync(keyOf(player), { on = on })
	end)
	if not ok then
		warn(`[OwnerModeService] could not save owner mode: {err}`)
	end
end

local function onMode(player: Player, raw: unknown)
	if not toolsOn() or not OwnerModeService.isOwner(player) then
		return
	end
	local on = OwnerModeRules.parseMode(raw)
	if on == nil or modeOn[player] == nil or modeOn[player] == on then
		return
	end
	modeOn[player] = on
	show(player)
	task.spawn(save, player, on)
	NetService.notice(
		player,
		if on
			then "Owner mode on. Rejoin to get your passes."
			else "Owner mode off. Rejoin to play as a normal player."
	)
end

-- Spectate: hide the owner's avatar and hold it still, remembering what each part looked like.
local function hide(player: Player)
	local character = player.Character
	if character == nil or hidden[player] ~= nil then
		return
	end
	local kept = { parts = {} :: { [Instance]: number }, anchored = false }
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			local visible: any = item
			kept.parts[item] = visible.Transparency
			visible.Transparency = 1
		end
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		kept.anchored = root.Anchored
		root.Anchored = true
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid?
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	hidden[player] = kept
end

-- (ownerSpectateWash) Tells each device whose watching changed: called after every change of `watching`.
local function tellWatched()
	local now: { [Player]: boolean? } = {}
	if LiveFlags.isOn(WashWatchRules.FLAG) and LiveFlags.isOn(OwnerModeRules.SPECTATE_FLAG) then
		for _, id in watching do
			local target = Players:GetPlayerByUserId(id)
			if target then
				now[target] = true
			end
		end
	end
	for target in table.clone(washTold) do
		if not now[target] then
			washTold[target] = nil
			if target.Parent == Players then
				NetService.fire(target, WashWatchRules.WATCHED_REMOTE, false)
			end
		end
	end
	for target in now do
		if not washTold[target] then
			washTold[target] = true
			NetService.fire(target, WashWatchRules.WATCHED_REMOTE, true)
		end
	end
end

-- (ownerSpectateWash) A watched player's wash, on to the owner who watches them.
local function onWash(player: Player, raw: unknown)
	if not washTold[player] then
		return
	end
	local wash = if raw == false
		then nil
		else WashWatchRules.read(raw, SpaLayout.tubSpot(player).Position)
	if wash == nil and raw ~= false then
		return
	end
	local out: any = if wash then WashWatchRules.pack(wash) else false
	for owner, id in watching do
		if id == player.UserId then
			NetService.fire(owner, WashWatchRules.WASH_REMOTE, id, out)
		end
	end
end

local function unhide(player: Player)
	local kept = hidden[player]
	hidden[player] = nil
	watching[player] = nil
	timeWaits[player] = nil
	tellWatched()
	if kept == nil then
		return
	end
	for item, transparency in kept.parts do
		if item.Parent ~= nil then
			local visible: any = item
			visible.Transparency = transparency
		end
	end
	local character = player.Character
	if character then
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.Anchored = kept.anchored
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid?
		if humanoid then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		end
	end
end

-- (ownerSpectateTime) Tells the owner how long the player they watch has played. The caller has checked the owner.
local function sendTime(owner: Player)
	local id = watching[owner]
	local target = if id then Players:GetPlayerByUserId(id) else nil
	if target == nil or not LiveFlags.isOn(OwnerModeRules.TIME_FLAG) then
		timeWaits[owner] = nil
		return
	end
	local total = if AdHold.waiting(target) then nil else Telemetry.played(target)
	timeWaits[owner] = if total == nil then true else nil -- streamLoop asks again
	if total ~= nil then
		NetService.fire(
			owner,
			OwnerModeRules.TIME_REMOTE,
			id,
			total,
			Telemetry.sessionSeconds(target)
		)
	end
end

local function onSpectate(player: Player, raw: unknown)
	if not LiveFlags.isOn(OwnerModeRules.SPECTATE_FLAG) or not OwnerModeService.isOwner(player) then
		return
	end
	local id = OwnerModeRules.parseTarget(raw)
	if id == nil then
		unhide(player)
		return
	end
	if id == player.UserId or Players:GetPlayerByUserId(id) == nil then
		return
	end
	watching[player] = id
	hide(player)
	sendTime(player)
	tellWatched()
end

local function streamLoop()
	while true do
		task.wait(STREAM_EVERY)
		for owner, id in watching do
			local target = Players:GetPlayerByUserId(id)
			local root = if target and target.Character
				then target.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				else nil
			if owner.Parent == Players and root then
				pcall(function()
					owner:RequestStreamAroundAsync(root.Position)
				end)
			end
			if timeWaits[owner] then
				sendTime(owner)
			end
		end
	end
end

function OwnerModeService.Init(_services: { [string]: any }) end

function OwnerModeService.Start()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result :: DataStore
	end
	NetService.on(OwnerModeRules.MODE_REMOTE, { perSecond = 0.5, burst = 2 }, onMode)
	NetService.on(OwnerModeRules.SPECTATE_REMOTE, { perSecond = 4, burst = 6 }, onSpectate)
	NetService.on(
		WashWatchRules.REPORT_REMOTE,
		{ perSecond = WashWatchRules.PER_SECOND, burst = WashWatchRules.BURST },
		onWash
	)
	local function added(player: Player)
		task.spawn(load, player)
		player.CharacterAdded:Connect(function()
			if watching[player] ~= nil then
				hidden[player] = nil -- the new body is a new one: hide it too
				task.defer(hide, player)
			end
		end)
	end
	Players.PlayerAdded:Connect(added)
	Players.PlayerRemoving:Connect(function(player: Player)
		hidden[player] = nil
		watching[player] = nil
		timeWaits[player] = nil
		task.defer(function()
			modeOn[player] = nil
			washTold[player] = nil
			tellWatched()
		end)
	end)
	task.spawn(function()
		lookupOwner()
		for _, player in Players:GetPlayers() do
			added(player)
		end
	end)
	for _, flag in { OwnerModeRules.MODE_FLAG, OwnerModeRules.SPECTATE_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					show(player)
				end
				if not LiveFlags.isOn(OwnerModeRules.SPECTATE_FLAG) then
					for player in table.clone(hidden) do
						unhide(player)
					end
				end
				tellWatched()
			end)
	end
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. OwnerModeRules.TIME_FLAG)
		:Connect(function()
			for owner in table.clone(watching) do
				sendTime(owner)
			end
		end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WashWatchRules.FLAG)
		:Connect(tellWatched)
	task.spawn(streamLoop)
end

return OwnerModeService
