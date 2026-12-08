--!strict
-- RareShoutService: rare moments shared (issue 2057, switch rareShout, off by default). PetService calls `found` when a
-- crate gives a Legendary pet and SpaService when a Legendary customer is washed by hand; this server then publishes
-- one message on MessagingService topic RareShoutRules.TOPIC. Every server of the game, this one too, hears it, checks
-- it (RareShoutRules.parse) and puts it in its line; at most one banner each RareShoutRules.SHOW_EVERY seconds leaves
-- the line, sent to each player here on the RareShout remote (RareShoutController shows it unless the player turned
-- "Rare finds" off). The finder already has their own reward popup, so the banner skips them on their own server.
-- A message holds the display name, the pet or cat and a random tag, never a user id. MessagingService has limits
-- (a few hundred messages a minute for a whole game), so one player sends at most one shout each SEND_EVERY seconds.
-- A subscribe that fails (a Studio place never published) is tried three times; then shouts show on this server only.
local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RareShoutRules = require(Shared:WaitForChild("RareShoutRules"))

local NetService = require(script.Parent:WaitForChild("NetService"))

local RareShoutService = {}

local SUBSCRIBE_WAITS = { 5, 15 } -- seconds before the second and third tries
local TICK = 1 -- seconds between looks at the line

local line = RareShoutRules.newLine()
local subscribed = false
local lastSent: { [Player]: number } = {}
local ownTags: { [string]: Player } = {} -- this server's own sends: the finder is skipped when it comes back

local function decode(text: string): unknown
	return HttpService:JSONDecode(text)
end

local function hear(data: unknown)
	if not LiveFlags.isOn(RareShoutRules.FLAG) then
		return
	end
	local shout = RareShoutRules.parse(data, decode, CrateRules.rarityOf, CatRules.rarityOf)
	if shout then
		RareShoutRules.push(line, shout, os.clock())
	end
end

local function show(shout: RareShoutRules.Shout)
	local finder = ownTags[shout.tag]
	ownTags[shout.tag] = nil
	for _, player in Players:GetPlayers() do
		if player ~= finder then
			NetService.fire(player, "RareShout", shout.who, shout.what, shout.sort)
		end
	end
end

-- `player` just got Legendary `what`: a crate pet ("pet") or a customer washed by hand ("cat"). Anything not Legendary,
-- or a second shout from one player inside SEND_EVERY seconds, sends nothing.
function RareShoutService.found(player: Player, what: string, sort: RareShoutRules.Sort)
	if not LiveFlags.isOn(RareShoutRules.FLAG) then
		return
	end
	local rarityOf = if sort == "pet" then CrateRules.rarityOf else CatRules.rarityOf
	if not RareShoutRules.worthy(what, rarityOf) then
		return
	end
	local now = os.clock()
	local last = lastSent[player]
	if last ~= nil and now - last < RareShoutRules.SEND_EVERY then
		return
	end
	lastSent[player] = now
	local who = RareShoutRules.cleanName(player.DisplayName) or RareShoutRules.SOMEONE
	local tag = HttpService:GenerateGUID(false)
	ownTags[tag] = player
	local message = RareShoutRules.message(who, what, sort, tag)
	task.spawn(function()
		local ok = subscribed
			and pcall(function()
				MessagingService:PublishAsync(RareShoutRules.TOPIC, HttpService:JSONEncode(message))
			end)
		if not ok then
			hear(message) -- no messaging (Studio, a failed publish): this server still shows it
		end
		task.delay(RareShoutRules.MAX_WAIT * 2, function()
			ownTags[tag] = nil -- a send that never came back
		end)
	end)
end

function RareShoutService.Init(_services: { [string]: any }) end

function RareShoutService.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		lastSent[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			local shout = RareShoutRules.take(line, os.clock())
			if shout then
				show(shout)
			end
		end
	end)
	local lastError = ""
	for attempt = 1, #SUBSCRIBE_WAITS + 1 do
		local ok, err = pcall(function()
			MessagingService:SubscribeAsync(RareShoutRules.TOPIC, function(message: any)
				hear(if type(message) == "table" then message.Data else nil)
			end)
		end)
		if ok then
			subscribed = true
			return
		end
		lastError = tostring(err)
		local wait = SUBSCRIBE_WAITS[attempt]
		if wait ~= nil then
			task.wait(wait)
		end
	end
	warn("RareShoutService: rare finds show on this server only: " .. lastError)
end

return RareShoutService
