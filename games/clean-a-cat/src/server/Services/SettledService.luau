--!strict
-- SettledService: marks each player whose first session has settled (SettledRules.ATTRIBUTE), so the launch coin
-- offer (switch coinOffer, issue 1807) and the invite chip (switch inviteChip, issue 1776) never show in the
-- tutorial. Reads only: nothing is saved, no remote.
-- (switch firstCalm, issue 2005) It also marks whether the player's first cat is washed (SettledRules.WASHED_ATTRIBUTE),
-- which the HUD waits for: set as soon as the save loads, so a returning player's buttons are there at once, and
-- looked at again every second until it is true.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SettledRules = require(Shared:WaitForChild("SettledRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local CHECK_SECONDS = 5
local WASHED_SECONDS = 1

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

-- (firstCalm) The first-wash mark: false or true while the switch is on, nil while it is off.
local function checkWashed(player: Player)
	if not LiveFlags.isOn(SettledRules.CALM_FLAG) then
		if player:GetAttribute(SettledRules.WASHED_ATTRIBUTE) ~= nil then
			player:SetAttribute(SettledRules.WASHED_ATTRIBUTE, nil)
		end
		return
	end
	if player:GetAttribute(SettledRules.WASHED_ATTRIBUTE) == true then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local washed = SettledRules.washed(
		SudsRules.cleanStage(save.suds) >= SudsRules.DONE,
		save.stars,
		Telemetry.played(player) or save.playSeconds
	)
	if player:GetAttribute(SettledRules.WASHED_ATTRIBUTE) ~= washed then
		player:SetAttribute(SettledRules.WASHED_ATTRIBUTE, washed)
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
	DataService.onLoaded:Connect(function(player: Player)
		checkWashed(player)
	end)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				checkWashed(player)
			end
			task.wait(WASHED_SECONDS)
		end
	end)
end

return SettledService
