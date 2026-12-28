--!strict
-- DataService: loads each player's save with session locking (ProfileStore, vendored in server/Vendor), brings it
-- up to date with shared/SaveSchema, and saves it on leave, on shutdown and every few minutes.
--
-- Session locking means only one server can hold a player's save at a time. Without it, a player who hops servers
-- quickly can have an old server overwrite what the new one saved (lost items, or duplicated ones).
--
-- Other services:
--   DataService.get(player)               the loaded save, or nil before it loads or after it is released
--   DataService.onLoaded:Connect(fn)      fn(player, save) once the save is ready
--   DataService.lastSeenAtLoad(player)    the save's lastSeen as it loaded (the last leave), or nil before it loads.
--                                         Read this, not save.lastSeen, for time away: the load stamps lastSeen
--                                         with the join time so a server that stops without releasing the save
--                                         cannot pay time away twice (issue 2785)
--   DataService.beforeRelease(fn)         fn(player, save) runs, in order, just before the save is written for the
--                                         last time; use it to fold session numbers into the save
--   DataService.saveAndConfirm(player, check, timeout)
--                                         writes the save now and yields until a write whose saved copy passes
--                                         check(saved) lands, at most timeout seconds; true when one did. For a Robux
--                                         grant, which must be stored before Roblox is told it went through
--   DataService.replaceOnRelease(player, fresh, keep)
--                                         stores `fresh` instead of the save when this server lets go of it (the
--                                         beforeRelease steps still run on the old one first); the caller then kicks
--                                         the player. `keep(old, fresh)`, if given, runs on the last old save just
--                                         before, so a Robux grant that lands after the request still carries over
--                                         (issue 2964). For "Reset my game" (ResetService, issue 1037). False when no
--                                         save is held
--
-- Studio uses its own store (name + "_dev"), so a playtest with API access on never touches live saves. Without
-- "Enable Studio Access to API Services", ProfileStore runs on a mock store: the game works, nothing persists.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LoadWholeRules = require(Shared:WaitForChild("LoadWholeRules"))
local NetService = require(script.Parent.NetService)
local ProfileStore = require(script.Parent.Parent.Vendor.ProfileStore)
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local SaveStampRules = require(Shared:WaitForChild("SaveStampRules"))
local SaveWaitRules = require(Shared:WaitForChild("SaveWaitRules"))
local Signal = require(Shared:WaitForChild("Signal"))

type Save = SaveSchema.Save
type Session = {
	save: Save,
	profile: any, -- ProfileStore's profile; its Data is the save
	joinedAt: number,
	lastSeenAtLoad: number, -- the save's lastSeen before this load stamped it
	replacement: Save?, -- stored in place of the save on release (replaceOnRelease)
	keep: ((old: Save, fresh: Save) -> ())?, -- copies what must survive onto the replacement at release
}

local DataService = {}

DataService.STORE_NAME = "CleanACat_Saves"
DataService.KEY_PREFIX = "Player_"

DataService.onLoaded = Signal.new() :: Signal.Signal<Player, Save>

local sessions: { [Player]: Session } = {}
local finalizers: { (player: Player, save: Save) -> () } = {}
local store: any = nil
-- (leaveKeep, issue 4460) by user id: the released save whose last write has not landed yet
local leaving: { [number]: any } = {}

function DataService.get(player: Player): Save?
	local session = sessions[player]
	return if session ~= nil then session.save else nil
end

function DataService.lastSeenAtLoad(player: Player): number?
	local session = sessions[player]
	return if session ~= nil then session.lastSeenAtLoad else nil
end

function DataService.beforeRelease(fn: (player: Player, save: Save) -> ())
	table.insert(finalizers, fn)
end

function DataService.saveAndConfirm(
	player: Player,
	check: (saved: { [string]: any }) -> boolean,
	timeout: number
): boolean
	local session = sessions[player]
	if session == nil or not session.profile:IsActive() then
		return false
	end
	local done = false
	local connection = session.profile.OnAfterSave:Connect(function(saved: any)
		if type(saved) == "table" and check(saved) then
			done = true
		end
	end)
	session.profile:Save()
	local deadline = os.clock() + timeout
	while not done and os.clock() < deadline do
		task.wait(0.1)
	end
	connection:Disconnect()
	return done
end

function DataService.replaceOnRelease(
	player: Player,
	fresh: Save,
	keep: ((old: Save, fresh: Save) -> ())?
): boolean
	local session = sessions[player]
	if session == nil or not session.profile:IsActive() then
		return false
	end
	session.replacement = fresh
	session.keep = keep
	return true
end

local function finalize(player: Player, session: Session)
	for _, fn in finalizers do
		local ok, err = pcall(function()
			fn(player, session.save)
			return nil :: any
		end)
		if not ok then
			warn("DataService: a beforeRelease step failed:", err)
		end
	end
	local now = os.time()
	-- (adHold, issue 3470) time behind Roblox's pre-roll ad is not play time
	if not AdHold.waiting(player) then
		session.save.playSeconds += math.max(0, now - session.joinedAt)
	end
	session.joinedAt = now
	session.save.lastSeen = now
	session.profile.Data = session.save
end

-- (leaveKeep, issue 4460) Remembers a save being let go of until its last write lands: ProfileStore tries that write
-- until it works, and a load of the same save before then would read the one from before it.
local function keepUntilSaved(player: Player, profile: any)
	if not LiveFlags.isOn(SaveWaitRules.KEEP_FLAG) or not profile:IsActive() then
		return
	end
	local userId = player.UserId
	local last = { playSeconds = profile.Data.playSeconds, lastSeen = profile.Data.lastSeen }
	leaving[userId] = profile
	local function done()
		if leaving[userId] == profile then
			leaving[userId] = nil
		end
	end
	profile.OnAfterSave:Connect(function(saved: any)
		if SaveWaitRules.isLast(saved, last) then
			done()
		else
			task.delay(SaveWaitRules.OTHER_SECONDS, done)
		end
	end)
end

-- (issue 4764) Whether this server still holds the save from the player's visit before this one: the leave steps
-- (beforeRelease) can wait on Roblox before the save is let go of.
local function heldFromBefore(player: Player): boolean
	local holders: { number } = {}
	for other in sessions do
		if other ~= player then
			table.insert(holders, other.UserId)
		end
	end
	return SaveWaitRules.stillHeld(holders, player.UserId)
end

local function load(player: Player)
	local began = os.clock()
	local function givenUp(): boolean
		return SaveWaitRules.givesUp(
			LiveFlags.isOn(SaveWaitRules.FLAG),
			LiveFlags.missed(),
			os.clock() - began
		)
	end
	local function cancelled(): boolean
		return player.Parent ~= Players or givenUp()
	end
	-- (issue 4462) The first player of a new server can be here before the switches are. What onLoaded works out once
	-- (coins earned while away, the come back crate) would be lost with every switch still off, so wait for them. No
	-- switch of its own: it could not be read yet.
	LiveFlags.waitForAnswer(SaveWaitRules.SWITCH_SECONDS)
	-- (issue 4764) ProfileStore raises an error for a save this server still holds, and the player was left in the game
	-- with no save at all for that visit. No switch of its own: it only ever waits where the join broke before.
	while (heldFromBefore(player) or leaving[player.UserId] ~= nil) and not cancelled() do
		task.wait(0.1)
	end
	if player.Parent ~= Players then
		return
	end
	if heldFromBefore(player) then
		-- (issue 4764) the wait was given up with the save still held: asking for it now would only raise that error
		player:Kick(SaveWaitRules.SORRY)
		return
	end
	local profile = store:StartSessionAsync(DataService.KEY_PREFIX .. player.UserId, {
		Cancel = cancelled,
	})
	if profile == nil then
		-- Never play on a blank save: it would overwrite the real one later.
		player:Kick(
			if givenUp()
				then SaveWaitRules.SORRY
				else "Your save could not be loaded. Please rejoin in a minute."
		)
		return
	end
	profile:AddUserId(player.UserId) -- GDPR: lets Roblox find and erase this player's data on request
	local save, reason = SaveSchema.migrate(profile.Data, os.time())
	if save == nil then
		profile:EndSession()
		player:Kick("This server is out of date. Please rejoin to get the newest version.")
		warn("DataService:", reason)
		return
	end
	profile.Data = save
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	local now = os.time()
	local lastSeen = if type(save.lastSeen) == "number" and save.lastSeen == save.lastSeen
		then math.min(save.lastSeen, now)
		else now
	save.lastSeen = now
	if LiveFlags.isOn("createdStamp") and save.createdAt <= 0 then
		-- (issue 2951) ProfileStore makes a new save from SaveSchema.template(0), so createdAt stayed 0 and every
		-- "days since the first join" read (return gift, day funnels, holdout) took the first join for day 20,000.
		-- ProfileStore keeps the real first session time in the profile's meta data; an old save gets it too.
		save.createdAt = SaveStampRules.createdAt(save.createdAt, profile.FirstSessionTime, now)
	end
	local session: Session =
		{ save = save, profile = profile, joinedAt = now, lastSeenAtLoad = lastSeen }
	sessions[player] = session
	-- (adHold, issue 3470) play time counts from the player coming in from behind Roblox's pre-roll ad
	AdHold.onConnected(player, function()
		if sessions[player] == session then
			session.joinedAt = os.time()
		end
	end)
	profile.OnSave:Connect(function()
		-- (issue 2952) every write this server makes while it holds the save carries a fresh leave time, so a save
		-- taken by another server (a fast rejoin, a second device) or left by a crash does not count the whole last
		-- session as time away. A normal leave goes through release, which clears sessions[player] first.
		if sessions[player] == session and LiveFlags.isOn("saveSeenStamp") then
			session.save.lastSeen = os.time()
		end
	end)
	profile.OnSessionEnd:Connect(function()
		sessions[player] = nil
		if player.Parent == Players then
			player:Kick("Your save was opened on another server. Please rejoin.")
		end
	end)
	DataService.onLoaded:Fire(player, save)
	-- (loadWhole, issue 4555) behind every first state the services just sent, in the same line: the client's loading
	-- screen waits for it
	NetService.fire(player, LoadWholeRules.REMOTE)
end

local function release(player: Player)
	local session = sessions[player]
	if session == nil then
		return
	end
	finalize(player, session)
	local replacement = session.replacement
	if replacement then
		local keep = session.keep
		if keep then
			local ok, err = pcall(function()
				keep(session.save, replacement)
				return nil :: any
			end)
			if not ok then
				warn("DataService: keeping records on the new save failed:", err)
			end
		end
		replacement.lastSeen = os.time()
		session.profile.Data = replacement
	end
	sessions[player] = nil
	keepUntilSaved(player, session.profile)
	session.profile:EndSession()
end

function DataService.Init(_services: { [string]: any })
	local name = DataService.STORE_NAME .. (if RunService:IsStudio() then "_dev" else "")
	store = ProfileStore.New(name, SaveSchema.template(0) :: any)
end

function DataService.Start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(release)
	-- On shutdown ProfileStore saves every open session itself; folding the session numbers in first keeps them.
	game:BindToClose(function()
		for player in sessions do
			release(player)
		end
	end)
end

return DataService
