--!strict
-- PlayGiftService: the playtime gift ladder (PlayGiftRules, issue 2060), behind the LiveFlags switch playGifts.
-- The server keeps the clock: every TICK_SECONDS it adds the time each player has been in the game to their save's
-- record for today (save.playGifts), starting a fresh record on a new day (the player's own calendar day,
-- SaveSchema.day). It keeps two Player attributes for the HUD button and the card: PlayGiftStart, the server time
-- today's clock read 0 (so the client's ring moves smoothly between ticks), and PlayGiftGot, the gifts taken today.
-- A tap on the card's Claim fires RequestPlayGift with no arguments; the server pays the next gift only when its
-- time has come on its own clock, once. Nothing here opens anything on the player's screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlayGiftRules = require(Shared:WaitForChild("PlayGiftRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

local CheckinService = require(script.Parent:WaitForChild("CheckinService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local TICK_SECONDS = 5
local DRIFT = 2 -- seconds the client's start may be off before it is set again

local PlayGiftService = {}

local lastTick: { [Player]: number } = {} -- os.clock() of each player's last counted tick

local function on(): boolean
	return LiveFlags.isOn(PlayGiftRules.FLAG)
end

-- The save's record for today, written back into the save's own table (a newer server's keys in it are kept).
local function recordOf(save: any, record: PlayGiftRules.Record?): PlayGiftRules.Record
	local today = SaveSchema.day(save, os.time())
	local current = record or PlayGiftRules.forDay(PlayGiftRules.clean(save.playGifts), today)
	local raw = save.playGifts
	if type(raw) ~= "table" then
		raw = {}
		save.playGifts = raw
	end
	raw.day, raw.seconds, raw.got = current.day, current.seconds, current.got
	return current
end

local function show(player: Player)
	local save = DataService.get(player)
	if save == nil or not on() then
		player:SetAttribute(PlayGiftRules.START_ATTRIBUTE, nil)
		player:SetAttribute(PlayGiftRules.GOT_ATTRIBUTE, nil)
		return
	end
	local record = recordOf(save)
	local start = Workspace:GetServerTimeNow() - record.seconds
	local was = player:GetAttribute(PlayGiftRules.START_ATTRIBUTE)
	if type(was) ~= "number" or math.abs((was :: number) - start) > DRIFT then
		player:SetAttribute(PlayGiftRules.START_ATTRIBUTE, start)
	end
	if player:GetAttribute(PlayGiftRules.GOT_ATTRIBUTE) ~= record.got then
		player:SetAttribute(PlayGiftRules.GOT_ATTRIBUTE, record.got)
	end
end

local function tick(player: Player, now: number)
	if AdHold.waiting(player) then
		lastTick[player] = nil -- (adHold, issue 3470) time behind Roblox's pre-roll ad is not play
		return
	end
	local save = DataService.get(player)
	local last = lastTick[player]
	lastTick[player] = now
	if save == nil or not on() or last == nil then
		return
	end
	local today = SaveSchema.day(save, os.time())
	local record = PlayGiftRules.forDay(PlayGiftRules.clean(save.playGifts), today)
	recordOf(save, PlayGiftRules.add(record, now - last))
end

local function onClaim(player: Player)
	if not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local record = recordOf(save)
	local index = PlayGiftRules.ready(record)
	if index == nil then
		return
	end
	-- marked taken before paying, so a second tap can never pay it twice
	recordOf(save, { day = record.day, seconds = record.seconds, got = index })
	local step = PlayGiftRules.steps()[index]
	CheckinService.give(player, save, step.reward, 1, "play_gift")
	show(player)
	NetService.notice(player, PlayGiftRules.notice(step.reward))
	Telemetry.event(player, "play_gift_claimed", index)
end

-- (claimAll, issue 2549) Every gift whose time has come on the server's own clock, in order, into `haul`: the save's
-- count moves past them all before any is paid, so a second tap can never pay one twice. ClaimAllService sends the
-- one notice.
function PlayGiftService.claimAll(player: Player, haul: ClaimAllRules.Haul)
	if not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local record = recordOf(save)
	local through = PlayGiftRules.readyThrough(record)
	if through == nil then
		return
	end
	local from = record.got + 1
	recordOf(save, { day = record.day, seconds = record.seconds, got = through })
	local steps = PlayGiftRules.steps()
	for index = from, through do
		local reward = steps[index].reward
		CheckinService.give(player, save, reward, 1, "play_gift")
		ClaimAllRules.add(
			haul,
			reward.coins,
			if reward.coins then nil else CheckinRules.nameOf(reward)
		)
		Telemetry.event(player, "play_gift_claimed", index)
	end
	show(player)
end

function PlayGiftService.Init(_services: { [string]: any }) end

function PlayGiftService.Start()
	NetService.on(PlayGiftRules.REMOTE, { perSecond = 1, burst = 2 }, onClaim)
	DataService.onLoaded:Connect(function(player: Player)
		-- (adHold, issue 3470) the clock starts once the player is in from behind Roblox's pre-roll ad
		AdHold.onConnected(player, function()
			lastTick[player] = os.clock()
			show(player)
		end)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		-- the time since the last tick counts too, before the save is written
		tick(player, os.clock())
		lastTick[player] = nil
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. PlayGiftRules.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				show(player)
			end
		end)
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				tick(player, now)
				show(player)
			end
		end
	end)
end

return PlayGiftService
