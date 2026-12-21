--!strict
-- AchievementController: the Trophies card on this device (UI/AchievementCard; AchievementRules, switch
-- achievements, issue 2184). It draws the card from the server's Achievements remote (sent once the card is open at
-- an hour of play, after each count and after each claim), sends RequestAchievementClaim with the track's key when
-- a tile's Claim is pressed (the server checks the tier and pays it), and keeps the HUD button's red "!" on while a
-- tier waits (the Player attribute AchievementsWaiting). The HUD's Trophies button waits for AchievementsOpen
-- (UI/HUD/SideButtons); the card opens only from it.
-- (questPassAwards, issue 2215) The same rows and titles also go to the Quests window's Awards tab, whose Claim and
-- Wear send the same remotes; with that switch on the Trophies button hides and the red "!" moves to Quests.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AchievementRules = require(Shared:WaitForChild("AchievementRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local TitleRules = require(Shared:WaitForChild("TitleRules"))

local AchievementCard =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("AchievementCard"))
local QuestTabs = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("QuestTabs"))
local SideButtons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("SideButtons"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local AWARDS_FLAG = "questPassAwards" -- QuestTabsViewRules.FLAG

local AchievementController = {}

local player = Players.LocalPlayer

-- (questClaimRow, issue 3780) Derek 2026-12-21: "put a small red exclamation mark on the actual quests symbol if
-- their are stuff to claim": with that switch the Quests button's "!" also follows the Awards list itself (a star
-- shown with its Claim), not only the server's waiting count, so the two can never disagree.
local ROW_FLAG = "questClaimRow" -- QuestTabs.ROW_FLAG

local function alert()
	local waiting = player:GetAttribute(AchievementRules.WAITING_ATTRIBUTE)
	local any = LiveFlags.isOn(AchievementRules.FLAG) and type(waiting) == "number" and waiting > 0
	local inQuests = LiveFlags.isOn(AWARDS_FLAG)
	local listed = LiveFlags.isOn(AchievementRules.FLAG)
		and LiveFlags.isOn(ROW_FLAG)
		and QuestTabs.waiting("awards") > 0
	SideButtons.setAlert(AchievementRules.WINDOW, any and not inQuests)
	SideButtons.setAlert("Quests", (any or listed) and inQuests)
end

function AchievementController.Init(_controllers: { [string]: any }) end

function AchievementController.Start()
	local function claim(key: string)
		if LiveFlags.isOn(AchievementRules.FLAG) then
			Remotes.event(AchievementRules.CLAIM_REMOTE):FireServer(key)
		end
	end
	AchievementCard.onClaim(claim)
	UI.onAwardClaim(claim) -- (questPassAwards) the Awards tab's Claim
	-- (claimAll, issue 2549) the Awards tab's Claim all: the server pays every star that is won
	QuestTabs.onClaimAll(function()
		if LiveFlags.isOn(AchievementRules.FLAG) and LiveFlags.isOn(ClaimAllRules.FLAG) then
			Remotes.event(ClaimAllRules.REMOTE):FireServer("achievements")
		end
	end)
	-- (achievementTitles) a tap on an owned title wears it; "" takes the worn one off
	local function wear(key: string)
		if LiveFlags.isOn(AchievementRules.FLAG) and LiveFlags.isOn(TitleRules.FLAG) then
			Remotes.event(TitleRules.WEAR_REMOTE):FireServer(key)
		end
	end
	AchievementCard.onWear(wear)
	UI.onTitleWear(wear) -- (questPassAwards) the Awards tab's Wear
	Remotes.event(AchievementRules.STATE_REMOTE).OnClientEvent
		:Connect(function(raw: unknown, titles: unknown)
			local cleanTitles = if titles == nil then nil else TitleRules.cleanEntries(titles)
			local rows = AchievementRules.cleanRows(raw)
			AchievementCard.setTitles(cleanTitles)
			AchievementCard.set(rows)
			-- (questPassAwards) the Awards tab reads the same rows and titles (QuestTabsViewRules.clean)
			UI.setAwards(
				if LiveFlags.isOn(AchievementRules.FLAG)
					then { rows = rows, titleEntries = cleanTitles }
					else nil
			)
			alert() -- (questClaimRow) the "!" follows the list just drawn
		end)
	player:GetAttributeChangedSignal(AchievementRules.WAITING_ATTRIBUTE):Connect(alert)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. AchievementRules.FLAG)
		:Connect(alert)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. AWARDS_FLAG)
		:Connect(alert)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ROW_FLAG)
		:Connect(alert)
	alert()
end

return AchievementController
