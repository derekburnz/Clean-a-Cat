--!strict
-- JoinReady (switch loadWhole, issue 4555): what of the join is in on this device, for the loading screen.
--   JoinReady.started()          UIController: every controller has started, so every remote has its listeners
--   JoinReady.sent()             UIController: the server's JoinSent, which comes after all it sends at join
--   JoinReady.look(first, saved) all of it now, as LoadWholeRules.missing takes it
--   JoinReady.menuShown()        whether a menu button a returning player has is on screen (UI/JoinTimes too)
--   JoinReady.reset()            the UI gate's scene: as before the join
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LoadWholeRules = require(Shared:WaitForChild("LoadWholeRules"))
local SettledRules = require(Shared:WaitForChild("SettledRules"))

local PictureReady = require(script.Parent:WaitForChild("HUD"):WaitForChild("PictureReady"))
local SideButtons = require(script.Parent:WaitForChild("HUD"):WaitForChild("SideButtons"))

local JoinReady = {}

-- Menu buttons a returning player has.
local MENU = { "Shop", "Build", "CatIndex", "Helpers", "Pets", "Quests" }

local isStarted = false
local isSent = false

-- Whether `piece` and everything it sits in is set to show.
local function seen(piece: Instance?): boolean
	local at = piece
	while at and at:IsA("GuiObject") do
		if not at.Visible then
			return false
		end
		at = at.Parent
	end
	return piece ~= nil
end

function JoinReady.menuShown(): boolean
	for _, window in MENU do
		if seen(SideButtons.find(window)) then
			return true
		end
	end
	return false
end

function JoinReady.started()
	isStarted = true
end

function JoinReady.sent()
	isSent = true
end

function JoinReady.reset()
	isStarted = false
	isSent = false
end

function JoinReady.look(first: boolean, saved: boolean): LoadWholeRules.Look
	local washed = Players.LocalPlayer:GetAttribute(SettledRules.WASHED_ATTRIBUTE)
	return {
		first = first,
		saved = saved,
		started = isStarted,
		sent = isSent,
		loaded = game:IsLoaded(),
		pictures = PictureReady.whole(),
		menu = LoadWholeRules.menuIn(washed, JoinReady.menuShown()),
	}
end

return JoinReady
