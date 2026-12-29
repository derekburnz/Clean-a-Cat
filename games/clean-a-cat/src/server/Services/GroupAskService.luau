--!strict
-- GroupAskService: when the group tile has the Starter Pack's spot (GroupAskRules, issue 4507, switch groupAsk). It
-- keeps the Player attribute GroupAskDue; the client draws the tile and reports it shown, its Join tapped or its X
-- tapped (ReportGroupAsk). The X is saved for good. (packAfterGift) An offer nobody tapped for two minutes is passed
-- over for this visit, and the Starter Pack has the spot. The gift itself is GiftService's (VerifyGroup).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GiftRules = require(Shared:WaitForChild("GiftRules"))
local GroupAskRules = require(Shared:WaitForChild("GroupAskRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local CHECK_SECONDS = 1

local GroupAskService = {}

-- (packAfterGift, issue 5143) this visit only: seconds the offer had the spot, and who passed it over
local dueFor: { [Player]: number } = {}
local passed: { [Player]: boolean } = {}

local function stateOf(player: Player, save: SaveSchema.Save): GroupAskRules.State
	return {
		played = Telemetry.played(player) or save.playSeconds,
		place = GroupAskRules.place(player:GetAttribute(GuideRules.AT_ATTRIBUTE)),
		claimed = save.giftClaimed == true,
		declined = save.asks[GroupAskRules.NO_KEY] == true,
		waiting = save.asks[GroupAskRules.WAIT_KEY] == true,
		-- (groupGift, issue 4748) never "Join our group" to a member
		member = GroupAskRules.gifts(LiveFlags.isOn)
			and player:GetAttribute(GiftRules.GROUP_ATTRIBUTE) == true,
		passed = passed[player] == true,
		-- (starterTwenty) a join Roblox never confirmed asks again only once the pack's minutes are over
		packRuns = LiveFlags.isOn(StarterRules.TWENTY_FLAG)
			and StarterRules.twentyRuns(save, os.time()),
	}
end

-- Whether the tile has the spot for this player now. StarterService asks too: its pack is not on screen then.
function GroupAskService.due(player: Player): boolean
	local save = DataService.get(player)
	return save ~= nil
		and GroupAskRules.on(LiveFlags.isOn)
		and GroupAskRules.due(stateOf(player, save))
end

-- (starterTwenty, issue 4746) Whether the Starter Pack's clock may start now (GroupAskRules.packReady).
function GroupAskService.packReady(player: Player, save: SaveSchema.Save, settled: boolean): boolean
	local state = stateOf(player, save)
	if player:GetAttribute(GiftRules.LOOKED_ATTRIBUTE) ~= true then
		state.waiting = false -- a join promised on an earlier visit: GiftService has not looked for it yet
	end
	return GroupAskRules.packReady(GroupAskRules.on(LiveFlags.isOn), state, settled)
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
	if due then
		dueFor[player] = (dueFor[player] or 0) + CHECK_SECONDS
	end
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
	if report == "ignored" then
		-- the device counts what was on its screen; never sooner than the server gave it the spot
		if
			GroupAskRules.passes(LiveFlags.isOn, StarterRules.twentyStarted(save))
			and (dueFor[player] or 0) >= GroupAskRules.PASS_SECONDS - GroupAskRules.PASS_SLACK
		then
			passed[player] = true
			Telemetry.event(player, "gift_step", 1, { "group_passed" })
			check(player)
		end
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
	Players.PlayerRemoving:Connect(function(player: Player)
		dueFor[player] = nil
		passed[player] = nil
	end)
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
