--!strict
-- FigureWatchService: adds up what the devices report about their customers (switch figureWatch, issue 1579;
-- WatchRules has why). Each device measures every customer at a door and sends, at most twice a minute,
--   FigureWatch(looks: int, splits: int, worst: int, own: boolean)
-- how many customers it measured, how many it found with a part out of reach, how many studs over its reach the
-- worst part was, and whether those customers were built on the device (localCustomers) or by the server.
-- The numbers are checked (WatchRules.clean) and added to this server's totals. Every FLUSH_SECONDS, and when the
-- server closes, the totals go into the day's entry of the DataStore WatchRules.STORE with one UpdateAsync, where
-- tools/opencloud/figure-watch.sh reads them. Nothing about the player is kept: no name, no user id.
-- A device can send any numbers it likes: they change only this count, which nobody plays for.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local WatchRules = require(Shared:WaitForChild("WatchRules"))

local NetService = require(script.Parent:WaitForChild("NetService"))

local TRIES = 2

local FigureWatchService = {}

local device = WatchRules.empty() -- customers each device built
local server = WatchRules.empty() -- customers the server built
local dirty = false
local flushing = false

local function onReport(
	_player: Player,
	rawLooks: unknown,
	rawSplits: unknown,
	rawWorst: unknown,
	rawOwn: unknown
)
	if not LiveFlags.isOn(WatchRules.FLAG) then
		return
	end
	local counts = WatchRules.clean(rawLooks, rawSplits, rawWorst)
	local own = Guard.bool(rawOwn)
	if counts == nil or own == nil then
		return
	end
	if own then
		device = WatchRules.add(device, counts)
	else
		server = WatchRules.add(server, counts)
	end
	dirty = true
end

local function store(): DataStore?
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(
			if RunService:IsStudio() then WatchRules.STUDIO_STORE else WatchRules.STORE
		)
	end)
	return if ok then result else nil
end

-- Adds this server's totals to the day's entry and starts them again from nothing. Yields. Totals that could not be
-- written are kept for the next time.
local function flush()
	if not dirty or flushing then
		return
	end
	flushing = true
	local sendDevice, sendServer = device, server
	device, server, dirty = WatchRules.empty(), WatchRules.empty(), false
	local data = store()
	local written = false
	if data then
		local now = os.time()
		for try = 1, TRIES do
			local ok = pcall(function()
				(data :: DataStore):UpdateAsync(WatchRules.dayKey(now), function(old: unknown)
					return WatchRules.merge(old, sendDevice, sendServer, game.PlaceVersion, now)
				end)
			end)
			if ok then
				written = true
				break
			end
			if try < TRIES then
				task.wait(3)
			end
		end
	end
	if not written then
		device = WatchRules.add(device, sendDevice)
		server = WatchRules.add(server, sendServer)
		dirty = true
	end
	flushing = false
end

function FigureWatchService.Init(_services: { [string]: any }) end

function FigureWatchService.Start()
	NetService.on(WatchRules.REMOTE, { perSecond = 1 / 20, burst = 2 }, onReport)
	task.spawn(function()
		while true do
			task.wait(WatchRules.FLUSH_SECONDS)
			flush()
		end
	end)
	game:BindToClose(function()
		-- a flush still writing returns at once from a second call: wait for it, then send what it put back (issue 2947)
		local deadline = os.clock() + 10
		while flushing and os.clock() < deadline do
			task.wait(0.2)
		end
		flush()
	end)
end

return FigureWatchService
