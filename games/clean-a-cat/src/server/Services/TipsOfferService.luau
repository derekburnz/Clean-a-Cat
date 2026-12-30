--!strict
-- TipsOfferService: when the one "Turn off tips?" card is due (TipsOfferRules, issue 5194, switch tipsOffer). It sets
-- the Player attribute TipsOfferDue; the client shows the card when the ask queue gives it a turn and reports
-- RequestTipsOfferSeen, which saves it as shown for good. The setting itself is saved by SettingsService.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TipsOfferRules = require(Shared:WaitForChild("TipsOfferRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local SpaService = require(script.Parent:WaitForChild("SpaService"))

local CHECK_SECONDS = 1

local TipsOfferService = {}

local washes: { [Player]: number } = {} -- hand washes this visit

local function check(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local due = TipsOfferRules.on(LiveFlags.isOn)
		and TipsOfferRules.due({
			washes = TipsOfferRules.washes(save.profile, save.badges, washes[player] or 0),
			asked = save.asks[TipsOfferRules.SAVE_KEY] == true,
			settings = save.settings,
		})
	local want = if due then true else nil
	if player:GetAttribute(TipsOfferRules.ATTRIBUTE) ~= want then
		player:SetAttribute(TipsOfferRules.ATTRIBUTE, want)
	end
end

-- The card was answered or up long enough to read: never again for this save. Only while it is due.
local function onSeen(player: Player)
	local save = DataService.get(player)
	if save == nil or player:GetAttribute(TipsOfferRules.ATTRIBUTE) ~= true then
		return
	end
	save.asks[TipsOfferRules.SAVE_KEY] = true
	player:SetAttribute(TipsOfferRules.ATTRIBUTE, nil)
end

function TipsOfferService.Init(_services: { [string]: any }) end

function TipsOfferService.Start()
	NetService.on("RequestTipsOfferSeen", { perSecond = 1, burst = 2 }, onSeen)
	SpaService.washed:Connect(function(player: Player, _counts: any)
		washes[player] = (washes[player] or 0) + 1
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		washes[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for _, player in Players:GetPlayers() do
				check(player)
			end
		end
	end)
end

return TipsOfferService
