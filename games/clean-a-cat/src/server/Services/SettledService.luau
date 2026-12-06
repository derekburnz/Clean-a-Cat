--!strict
-- SettledService: marks each player whose first session has settled (SettledRules.ATTRIBUTE), so the launch coin
-- offer (switch coinOffer, issue 1807) and the invite chip (switch inviteChip, issue 1776) never show in the
-- tutorial. Reads only: nothing is saved, no remote.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SettledRules = require(Shared:WaitForChild("SettledRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local CHECK_SECONDS = 5

local SettledService = {}

local function check(player: Player)
	if not SettledRules.wanted(LiveFlags.isOn) then
		if player:GetAttribute(SettledRules.ATTRIBUTE) ~= nil then
			player:SetAttribute(SettledRules.ATTRIBUTE, nil)
		end
		return
	end
	if player:GetAttribute(SettledRules.ATTRIBUTE) == true then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	-- the first cat washed, as StarterService reads it for calmStart: Suds is done, or the spa has a star
	local firstWash = SudsRules.cleanStage(save.suds) >= SudsRules.DONE or save.stars > 0
	if SettledRules.settled(Telemetry.played(player) or save.playSeconds, firstWash) then
		player:SetAttribute(SettledRules.ATTRIBUTE, true)
	end
end

function SettledService.Init(_services: { [string]: any }) end

function SettledService.Start()
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				check(player)
			end
			task.wait(CHECK_SECONDS)
		end
	end)
end

return SettledService
