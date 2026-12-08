--!strict
-- AchievementController: the Trophies card on this device (UI/AchievementCard; AchievementRules, switch
-- achievements, issue 2184). It draws the card from the server's Achievements remote (sent once the card is open at
-- an hour of play, after each count and after each claim), sends RequestAchievementClaim with the track's key when
-- a tile's Claim is pressed (the server checks the tier and pays it), and keeps the HUD button's red "!" on while a
-- tier waits (the Player attribute AchievementsWaiting). The HUD's Trophies button waits for AchievementsOpen
-- (UI/HUD/SideButtons); the card opens only from it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AchievementRules = require(Shared:WaitForChild("AchievementRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local TitleRules = require(Shared:WaitForChild("TitleRules"))

local AchievementCard =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("AchievementCard"))
local SideButtons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("SideButtons"))

local AchievementController = {}

local player = Players.LocalPlayer

local function alert()
	local waiting = player:GetAttribute(AchievementRules.WAITING_ATTRIBUTE)
	SideButtons.setAlert(
		AchievementRules.WINDOW,
		LiveFlags.isOn(AchievementRules.FLAG) and type(waiting) == "number" and waiting > 0
	)
end

function AchievementController.Init(_controllers: { [string]: any }) end

function AchievementController.Start()
	AchievementCard.onClaim(function(key: string)
		if LiveFlags.isOn(AchievementRules.FLAG) then
			Remotes.event(AchievementRules.CLAIM_REMOTE):FireServer(key)
		end
	end)
	-- (achievementTitles) a tap on an owned title wears it; "" takes the worn one off
	AchievementCard.onWear(function(key: string)
		if LiveFlags.isOn(AchievementRules.FLAG) and LiveFlags.isOn(TitleRules.FLAG) then
			Remotes.event(TitleRules.WEAR_REMOTE):FireServer(key)
		end
	end)
	Remotes.event(AchievementRules.STATE_REMOTE).OnClientEvent
		:Connect(function(raw: unknown, titles: unknown)
			AchievementCard.setTitles(
				if titles == nil then nil else TitleRules.cleanEntries(titles)
			)
			AchievementCard.set(AchievementRules.cleanRows(raw))
		end)
	player:GetAttributeChangedSignal(AchievementRules.WAITING_ATTRIBUTE):Connect(alert)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. AchievementRules.FLAG)
		:Connect(alert)
	alert()
end

return AchievementController
