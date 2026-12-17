--!strict
-- AdHold (switch adHold, issue 3470): waits out Roblox's pre-roll video ad. Since 2026-12-15 Roblox may play a short
-- video ad on a phone while a free game loads. The server already sees the join (Players.PlayerAdded) and loads the
-- save during the ad, so anything that starts on join would start behind it. Player.Presence (read only; only the
-- engine sets it) turns to Enum.PlayerPresence.Connected when the ad is over and the player is really in. Roblox
-- starts ads in games that still need this on February 15, 2027.
--
-- One shared helper for both sides (a client reads its own LocalPlayer):
--   AdHold.waiting(player)           true while the switch is on and that player is still behind the ad
--   AdHold.onConnected(player, fn)   runs fn now if the player is in, else once they are; never for one who left
-- A player is let through when Presence reads Connected, when the switch is off (or goes off), or after
-- MAX_WAIT_SECONDS at the latest, so a quirk of the engine can never hold a join forever. An engine or test place
-- without the Presence property counts as in at once. Nothing here gives or takes anything: it only waits.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local AdHold = {}

AdHold.FLAG = "adHold"
AdHold.MAX_WAIT_SECONDS = 180 -- longer than any pre-roll ad (skippable after 5 s); a safety net, not a timer

type Watch = {
	queue: { () -> () },
	connections: { RBXScriptConnection },
}

local released: { [Player]: boolean } = {} -- players let through; cleared as they leave
local watches: { [Player]: Watch } = {}
local hooked = false
local LEFT_KEEP_SECONDS = 60

-- The engine's Presence, or nil where the property does not exist (an older engine, a test place).
local function presenceOf(player: Player): any
	local ok, value = pcall(function(): any
		return (player :: any).Presence
	end)
	return if ok then value else nil
end

local function connectedValue(): any
	local ok, value = pcall(function(): any
		return (Enum :: any).PlayerPresence.Connected
	end)
	return if ok then value else nil
end

-- True when the engine says this player is in (or cannot say).
local function isIn(player: Player): boolean
	local presence = presenceOf(player)
	if presence == nil then
		return true
	end
	local connected = connectedValue()
	return connected == nil or presence == connected
end

local function hookLeaving()
	if hooked then
		return
	end
	hooked = true
	Players.PlayerRemoving:Connect(function(player: Player)
		local watch = watches[player]
		watches[player] = nil
		-- kept a while, so other leave handlers still read the player as in (a leaving Presence is not an ad)
		task.delay(LEFT_KEEP_SECONDS, function()
			released[player] = nil
		end)
		if watch then
			for _, connection in watch.connections do
				connection:Disconnect()
			end
		end
	end)
end

local function release(player: Player)
	local watch = watches[player]
	watches[player] = nil
	if player.Parent ~= Players then
		released[player] = nil
		if watch then
			for _, connection in watch.connections do
				connection:Disconnect()
			end
		end
		return
	end
	released[player] = true
	if watch == nil then
		return
	end
	for _, connection in watch.connections do
		connection:Disconnect()
	end
	for _, fn in watch.queue do
		task.spawn(fn)
	end
end

-- The one watch for a player behind the ad: it lets them through when Presence reads Connected, when the switch goes
-- off, or MAX_WAIT_SECONDS after it began, whichever comes first, and then runs every queued fn. Started by the first
-- waiting() that answers true, so a caller that only asks (the loading screen) is let through by the safety net too.
local function watch(player: Player): Watch
	local current = watches[player]
	if current then
		return current
	end
	local fresh: Watch = { queue = {}, connections = {} }
	watches[player] = fresh
	local function check()
		if watches[player] ~= fresh then
			return
		end
		if not LiveFlags.isOn(AdHold.FLAG) or isIn(player) then
			release(player)
		end
	end
	local ok, signal = pcall(function(): RBXScriptSignal
		return (player :: any):GetPropertyChangedSignal("Presence")
	end)
	if ok then
		table.insert(fresh.connections, signal:Connect(check))
	end
	table.insert(
		fresh.connections,
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. AdHold.FLAG)
			:Connect(check)
	)
	task.delay(AdHold.MAX_WAIT_SECONDS, function()
		if watches[player] == fresh then
			release(player) -- the safety net: released from here on, so waiting() answers false
		end
	end)
	return fresh
end

-- True while the switch is on and the player is still behind the pre-roll ad.
function AdHold.waiting(player: Player): boolean
	hookLeaving()
	if released[player] or not LiveFlags.isOn(AdHold.FLAG) then
		return false
	end
	if isIn(player) then
		released[player] = true
		return false
	end
	if player.Parent == Players then
		watch(player)
	end
	return true
end

-- Runs fn at once when the player is in, else once they are (see the top). fn never runs for a player who left.
function AdHold.onConnected(player: Player, fn: () -> ())
	if not AdHold.waiting(player) then
		fn()
		return
	end
	table.insert(watch(player).queue, fn)
end

return AdHold
