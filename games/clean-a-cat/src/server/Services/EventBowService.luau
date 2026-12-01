--!strict
-- EventBowService: a live event's freeBow effect (EventRules, switch liveEvents, issue 1399): the next bow tier for
-- washing EventRules.FREE_BOW_WASHES cats by hand during the event, once an event (save.eventWashes counts them by
-- event id). With every tier owned it pays EventRules.FREE_BOW_WORTH coins instead. Paid through CheckinService.give.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowRules = require(Shared:WaitForChild("BowRules"))
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local EventRules = require(Shared:WaitForChild("EventRules"))

local CheckinService = require(script.Parent:WaitForChild("CheckinService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EventService = require(script.Parent:WaitForChild("EventService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local SpaService = require(script.Parent:WaitForChild("SpaService"))

local EventBowService = {}

local function onWashed(player: Player, counts: { [string]: number })
	if (counts.wash or 0) < 1 then
		return
	end
	local id = EventService.eventOf("freeBow")
	local save = DataService.get(player)
	if id == nil or save == nil then
		return
	end
	if not EventRules.countWash(save.eventWashes, id) then
		local count = save.eventWashes[id] or 0
		if count < EventRules.FREE_BOW_WASHES then
			NetService.notice(
				player,
				`Event: {count} of {EventRules.FREE_BOW_WASHES} cats washed for a free bow`
			)
		end
		return
	end
	local tier = CheckinRules.nextBow(BowRules.TIERS, save.bows)
	CheckinService.give(
		player,
		save,
		{ nextBow = true, worth = EventRules.FREE_BOW_WORTH, text = "Free bow" } :: CheckinRules.Reward,
		1,
		"event"
	)
	NetService.notice(
		player,
		if tier
			then `Event gift: the {BowRules.TIER[tier].name} bow!`
			else `Event gift: {EventRules.FREE_BOW_WORTH} coins (you have every bow)!`
	)
end

function EventBowService.Init(_services: { [string]: any }) end

function EventBowService.Start()
	SpaService.washed:Connect(onWashed)
end

return EventBowService
