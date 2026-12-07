--!strict
-- FirstCalmController: a quiet HUD until the first cat is washed (switch firstCalm, issue 2005; SettledRules has
-- the rule and Sync-Agent's words). It reads the server's mark on the player (SettledRules.WASHED_ATTRIBUTE) and the
-- switch, and tells the UI to hold back the side buttons but Settings, the goal card and the event lines. Nothing is
-- sent to the server and nothing opens by itself.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SettledRules = require(Shared:WaitForChild("SettledRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local FirstCalmController = {}

local player = Players.LocalPlayer

local function refresh()
	UI.setFirstCalm(
		SettledRules.calm(LiveFlags.isOn, player:GetAttribute(SettledRules.WASHED_ATTRIBUTE))
	)
end

function FirstCalmController.Init(_controllers: { [string]: any }) end

function FirstCalmController.Start()
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SettledRules.CALM_FLAG)
		:Connect(refresh)
	player:GetAttributeChangedSignal(SettledRules.WASHED_ATTRIBUTE):Connect(refresh)
	refresh()
end

return FirstCalmController
