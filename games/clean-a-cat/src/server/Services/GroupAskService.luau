--!strict
-- GroupAskService: when the group tile has the Starter Pack's spot (GroupAskRules, issue 4507, switch groupAsk). It
-- keeps the Player attribute GroupAskDue; the client draws the tile and reports it shown, its Join tapped or its X
-- tapped (ReportGroupAsk). The X is saved for good. The gift itself is GiftService's (VerifyGroup).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GiftRules = require(Shared:WaitForChild("GiftRules"))
local GroupAskRules = require(Shared:WaitForChild("GroupAskRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local CHECK_SECONDS = 1

local GroupAskService = {}

-- Whether the tile has the spot for this player now. StarterService asks too: its pack is not on screen then.
function GroupAskService.due(player: Player): boolean
	local save = DataService.get(player)
	return save ~= nil
		and GroupAskRules.on(LiveFlags.isOn)
		and GroupAskRules.due({
			played = Telemetry.played(player) or save.playSeconds,
			place = GroupAskRules.place(player:GetAttribute(GuideRules.AT_ATTRIBUTE)),
			claimed = save.giftClaimed == true,
			declined = save.asks[GroupAskRules.NO_KEY] == true,
			waiting = save.asks[GroupAskRules.WAIT_KEY] == true,
			-- (groupGift, issue 4748) never "Join our group" to a member
			member = GroupAskRules.gifts(LiveFlags.isOn)
				and player:GetAttribute(GiftRules.GROUP_ATTRIBUTE) == true,
		})
end

local function check(player: Player)
	local due = GroupAskService.due(player)
	if
		due
		and GroupAskRules.gifts(LiveFlags.isOn)
		and player:GetAttribute(GiftRules.LOOKED_ATTRIBUTE) ~= true
	then
		due = false -- a moment after the join: the server has not asked Roblox about the group yet
	end
	local want = if due then true else nil
	if player:GetAttribute(GroupAskRules.ATTRIBUTE) ~= want then
		player:SetAttribute(GroupAskRules.ATTRIBUTE, want)
	end
end

local function onReport(player: Player, raw: unknown)
	local report = GroupAskRules.cleanReport(raw)
	local save = DataService.get(player)
	if report == nil or save == nil or player:GetAttribute(GroupAskRules.ATTRIBUTE) ~= true then
		return
	end
	if report == "no" then
		save.asks[GroupAskRules.NO_KEY] = true
		Telemetry.event(player, "gift_step", 1, { "group_no" })
		check(player)
		return
	end
	if report == "open" then
		Telemetry.event(player, "gift_step", 1, { "group_open" }) -- (groupGift) the card came up
		return
	end
	Telemetry.tabOnce(
		player,
		GroupAskRules.FLAG,
		GroupAskRules.FUNNEL,
		GroupAskRules.STEPS,
		if report == "shown" then 1 else 2
	)
end

function GroupAskService.Init(_services: { [string]: any }) end

function GroupAskService.Start()
	NetService.on(GroupAskRules.REMOTE, { perSecond = 1, burst = 3 }, onReport)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for _, player in Players:GetPlayers() do
				check(player)
			end
		end
	end)
end

return GroupAskService
