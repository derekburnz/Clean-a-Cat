--!strict
-- CoinOfferService: marks each player whose first session has settled (CoinOfferRules.READY_ATTRIBUTE), so the
-- launch coin offer never shows in the tutorial (switch coinOffer, issue 1807). Reads only: nothing is saved, no
-- remote. The purchase itself is PassService's (RequestPass), unchanged.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoinOfferRules = require(Shared:WaitForChild("CoinOfferRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local CHECK_SECONDS = 5

local CoinOfferService = {}

local function check(player: Player)
	if not CoinOfferRules.active(LiveFlags.isOn) then
		if player:GetAttribute(CoinOfferRules.READY_ATTRIBUTE) ~= nil then
			player:SetAttribute(CoinOfferRules.READY_ATTRIBUTE, nil)
		end
		return
	end
	if player:GetAttribute(CoinOfferRules.READY_ATTRIBUTE) == true then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	-- the first cat washed, as StarterService reads it for calmStart: Suds is done, or the spa has a star
	local firstWash = SudsRules.cleanStage(save.suds) >= SudsRules.DONE or save.stars > 0
	if CoinOfferRules.ready(Telemetry.played(player) or save.playSeconds, firstWash) then
		player:SetAttribute(CoinOfferRules.READY_ATTRIBUTE, true)
	end
end

function CoinOfferService.Init(_services: { [string]: any }) end

function CoinOfferService.Start()
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				check(player)
			end
			task.wait(CHECK_SECONDS)
		end
	end)
end

return CoinOfferService
