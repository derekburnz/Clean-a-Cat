--!strict
-- JoinTimes (switch joinFast, issue 3997): writes one output line per join with how long each step took on this
-- device: the switches read, the save in, the HUD's own pictures in, the loading screen gone and the first menu
-- button on screen (shared/JoinTimeRules has the words). It only looks, a few times a second until every step is in
-- or JoinTimeRules.GIVE_UP: nothing waits for it and nothing is sent. Off: no line, no looks.
--   JoinTimes.start()   once at UI.init
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local JoinTimeRules = require(Shared:WaitForChild("JoinTimeRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))

local LoadingScreen = require(script.Parent:WaitForChild("LoadingScreen"))
local PictureReady = require(script.Parent:WaitForChild("HUD"):WaitForChild("PictureReady"))
local SideButtons = require(script.Parent:WaitForChild("HUD"):WaitForChild("SideButtons"))

local JoinTimes = {}

-- Menu buttons a returning player has: the first of them on screen is the "menu buttons shown" time.
local MENU = { "Shop", "Build", "CatIndex", "Helpers", "Pets", "Quests" }

local began = os.clock() -- the client's start
local started = false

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

local function menuShown(): boolean
	for _, window in MENU do
		if seen(SideButtons.find(window)) then
			return true
		end
	end
	return false
end

function JoinTimes.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		LiveFlags.waitForRead()
		if not LiveFlags.isOn(JoinTimeRules.FLAG) then
			return
		end
		local player = Players.LocalPlayer
		local marks: { [string]: number } = { switches = os.clock() - began }
		local looks: { [string]: () -> boolean } = {
			save = function(): boolean
				return player:GetAttribute(StarterRules.VISITS_ATTRIBUTE) ~= nil
			end,
			pictures = function(): boolean
				return not PictureReady.held()
			end,
			screen = function(): boolean
				return not LoadingScreen.up()
			end,
			buttons = menuShown,
		}
		while true do
			local now = os.clock() - began
			for step, look in looks do
				if marks[step] == nil and look() then
					marks[step] = now
				end
			end
			if JoinTimeRules.finished(marks, now) then
				break
			end
			task.wait(JoinTimeRules.POLL)
		end
		print(JoinTimeRules.line(marks))
	end)
end

return JoinTimes
