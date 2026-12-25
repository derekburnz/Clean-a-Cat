--!strict
-- NotifyAskService: when Suds's one notification ask is due (NotifyAskRules, issue 814, switch notifyAsk). It sets the
-- Player attribute NotifyAskDue from 1:45 of play for a save that never saw it; the client shows it when the ask queue
-- gives it a turn and Roblox would prompt, then reports RequestNotifyAskSeen, which saves it as shown for good.
-- Nothing here opens a prompt: only the player's tap on the bubble does, on their device. With notifyAsk3 (issue 2299)
-- it is due only once the tutorial is done and the session has lasted 3 minutes, and needs no build or build bell.
-- With notifyReal (issue 3052) it is due only where this server can send the message the bubble promises.
-- With eventAsk it is due from 1:00 of the session (see NotifyAskRules), for the next event's message.
-- With askAfter3 (issue 4577) none of them is due in the first 3 minutes of a visit.
-- With recapCalm (issue 3182) it is due only while a build is running (RecapCalmRules.reminderDue).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AskRules = require(Shared:WaitForChild("AskRules"))
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local NotifyAskRules = require(Shared:WaitForChild("NotifyAskRules"))
local NotifyRules = require(Shared:WaitForChild("NotifyRules"))
local RecapCalmRules = require(Shared:WaitForChild("RecapCalmRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local CHECK_SECONDS = 1
local BELL_FLAG = "longBuildOffer" -- NotifyService: the notification is only sent while it is on

local NotifyAskService = {}

local function on(): boolean
	if not (LiveFlags.isOn(AskRules.FLAG) and LiveFlags.isOn(BubbleRules.FLAG)) then
		return false
	end
	return LiveFlags.isOn(NotifyAskRules.EVENT_FLAG)
		or LiveFlags.isOn(NotifyAskRules.FLAG3)
		or (LiveFlags.isOn(NotifyAskRules.FLAG) and LiveFlags.isOn(BELL_FLAG))
end

local function dueFor(player: Player, save: any): boolean
	local asked = save.asks[NotifyAskRules.SAVE_KEY] == true
	local played: number = Telemetry.played(player) or save.playSeconds or 0
	if LiveFlags.isOn(NotifyAskRules.EVENT_FLAG) then
		return NotifyAskRules.dueEvent(Telemetry.sessionSeconds(player), asked)
	end
	if LiveFlags.isOn(NotifyAskRules.FLAG3) then
		local stars = if type(save.stars) == "number" then save.stars else 0
		return NotifyAskRules.due3(Telemetry.sessionSeconds(player), played, stars > 0, asked)
	end
	return NotifyAskRules.due(
		played,
		asked,
		-- contextAsks: a build started (save.builds) or finished (save.stations)
		next(save.builds or {}) ~= nil or next(save.stations or {}) ~= nil,
		LiveFlags.isOn
	)
end

local function check(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	-- (recapCalm, issue 3182) "A ding when your build is done" only while a build is running: in Studio's round 4
	-- it came with nothing being built. It stays due for later, so the next build brings it.
	-- (eventAsk) the event ask is not about a build, so it does not wait for one.
	local event = LiveFlags.isOn(NotifyAskRules.EVENT_FLAG)
	local due = on()
		and not NotifyAskRules.tooEarly(Telemetry.sessionSeconds(player), LiveFlags.isOn)
		and (
			if event
				then dueFor(player, save)
				else RecapCalmRules.reminderDue(
					dueFor(player, save),
					RecapCalmRules.building(save.builds, os.time()),
					LiveFlags.isOn(RecapCalmRules.FLAG)
				)
		)
	-- (notifyReal, issue 3052) only where this server can send what the bubble promises (NotifyService's word)
	due = NotifyAskRules.offered(
		due,
		LiveFlags.isOn,
		ReplicatedStorage:GetAttribute(NotifyRules.READY_ATTRIBUTE),
		ReplicatedStorage:GetAttribute(NotifyRules.EVENT_READY_ATTRIBUTE)
	)
	if player:GetAttribute(NotifyAskRules.ATTRIBUTE) ~= (if due then true else nil) then
		player:SetAttribute(NotifyAskRules.ATTRIBUTE, if due then true else nil)
	end
end

-- The bubble went up on the player's screen: never again for this save. Only while it is due.
local function onSeen(player: Player)
	local save = DataService.get(player)
	if save == nil or player:GetAttribute(NotifyAskRules.ATTRIBUTE) ~= true then
		return
	end
	save.asks[NotifyAskRules.SAVE_KEY] = true
	player:SetAttribute(NotifyAskRules.ATTRIBUTE, nil)
end

function NotifyAskService.Init(_services: { [string]: any }) end

function NotifyAskService.Start()
	NetService.on("RequestNotifyAskSeen", { perSecond = 1, burst = 2 }, onSeen)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for _, player in Players:GetPlayers() do
				check(player)
			end
		end
	end)
end

return NotifyAskService
