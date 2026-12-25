--!strict
-- NetService: creates every remote in shared/Remotes and is the only place client calls come in.
--
--   NetService.on("BuyItem", { perSecond = 2 }, function(player, rawId)
--       local id = Guard.id(rawId)
--       if id == nil then return end
--       ...
--   end)
--
-- Each handler gets the calling player first and the raw arguments after. NetService drops a call when the
-- player is over the remote's rate limit, and runs the handler in a pcall so one bad call can't break the remote.
-- The handler still checks every argument with Guard and every rule (ownership, range, cooldowns) on the server.
-- (readyFirst, issue 4535) What is sent to a player whose client does not listen yet waits for its ClientReady
-- (Util/JoinHold), so every listener gets the first state, not the first listener alone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JoinHold = require(script.Parent.Parent.Util.JoinHold)
local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local NoticeRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NoticeRules"))
local RateLimiter = require(script.Parent.Parent.Util.RateLimiter)
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local NetService = {}

export type Limit = {
	perSecond: number, -- calls a second, refilled continuously
	burst: number?, -- calls allowed at once (default: perSecond, at least 1)
}

local events: { [string]: RemoteEvent } = {}
local limiters: { RateLimiter.RateLimiter } = {}
local joining: JoinHold.JoinHold<Player> = JoinHold.new(
	function(player: Player, name: string, ...: any)
		events[name]:FireClient(player, ...)
	end,
	function(seconds: number, fn: () -> ())
		task.delay(seconds, fn)
	end
)

-- Whether this send waits for the player's client. One who has left is never kept.
local function waits(player: Player, name: string, ...: any): boolean
	return player.Parent ~= nil and joining:take(player, LiveFlags.isOn(JoinHold.FLAG), name, ...)
end

local function ensureFolder(): Folder
	local folder = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		local made = Instance.new("Folder")
		made.Name = Remotes.FolderName
		made.Parent = ReplicatedStorage
		folder = made
	end
	return folder :: Folder
end

local function create(name: string)
	local existing: RemoteEvent? = events[name]
	if existing ~= nil then
		return
	end
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = ensureFolder()
	events[name] = event
end

-- Listens for a client -> server remote. Call it in a service's Init or Start.
function NetService.on(name: string, limit: Limit, handler: (Player, ...unknown) -> ())
	assert(
		table.find(Remotes.ClientToServer, name),
		`NetService.on: {name} is not in Remotes.ClientToServer`
	)
	create(name)
	local burst = math.max(1, limit.burst or limit.perSecond)
	local limiter = RateLimiter.new(burst, burst / limit.perSecond)
	table.insert(limiters, limiter)
	events[name].OnServerEvent:Connect(function(player: Player, ...: unknown)
		if not limiter:allow(player) then
			return
		end
		local args = table.pack(...)
		local ok, err = pcall(function()
			handler(player, table.unpack(args, 1, args.n))
			return nil :: any
		end)
		if not ok then
			warn(`NetService: {name} failed: {err}`)
		end
	end)
end

function NetService.fire(player: Player, name: string, ...: any)
	assert(
		table.find(Remotes.ServerToClient, name),
		`NetService.fire: {name} is not in Remotes.ServerToClient`
	)
	create(name)
	if not waits(player, name, ...) then
		events[name]:FireClient(player, ...)
	end
end

function NetService.fireAll(name: string, ...: any)
	assert(
		table.find(Remotes.ServerToClient, name),
		`NetService.fireAll: {name} is not in Remotes.ServerToClient`
	)
	create(name)
	local anyWaits = false
	for _, player in Players:GetPlayers() do
		anyWaits = anyWaits or joining:waiting(player)
	end
	if not anyWaits then
		events[name]:FireAllClients(...)
		return
	end
	-- (readyFirst) someone is still joining: theirs waits in its place behind what they already wait for
	for _, player in Players:GetPlayers() do
		if not waits(player, name, ...) then
			events[name]:FireClient(player, ...)
		end
	end
end

-- A short toast on one player's screen.
-- `icon`: the cat the notice is about, for its portrait on the card (switch toastCards).
function NetService.notice(player: Player, text: string, kind: ("info" | "warning")?, icon: string?)
	NetService.fire(player, "Notice", kind or "info", text, icon)
end

-- A notice that only confirms what the player just did and can already see: a build started, a tool bought, a helper
-- hired (issue 1590, Derek 2026-12-03: "remove the bubble popups for doing a lot of actions like starting building
-- just adds bloat"). With the switch quietNotices on it is not sent. A refusal, something that happened off screen or
-- a reward with no other sign stays a NetService.notice.
function NetService.done(player: Player, text: string, kind: ("info" | "warning")?, icon: string?)
	if NoticeRules.sent(true, LiveFlags.isOn(NoticeRules.FLAG)) then
		NetService.notice(player, text, kind, icon)
	end
end

function NetService.Init(_services: { [string]: any })
	-- Every remote exists before any client asks for it, even ones no service listens to yet.
	for _, name in Remotes.ClientToServer do
		create(name)
	end
	for _, name in Remotes.ServerToClient do
		create(name)
	end
end

function NetService.Start()
	NetService.on("Ping", { perSecond = 2 }, function(_player: Player) end)
	NetService.on(JoinHold.REMOTE, { perSecond = 1 }, function(player: Player)
		joining:free(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		for _, limiter in limiters do
			limiter:forget(player)
		end
		joining:forget(player)
	end)
end

return NetService
