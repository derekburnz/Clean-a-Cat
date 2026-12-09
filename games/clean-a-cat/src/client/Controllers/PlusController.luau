--!strict
-- PlusController: the client side of the Roblox Plus perks card (issue 2531, PlusRules), behind the switch plusPerks,
-- off by default. Get Roblox Plus on the card (UI/PlusCard) asks the server (RequestPlusPrompt); the server checks the
-- switch, membership and its own cooldown and opens Roblox's own Plus prompt. Nothing here decides who is a member.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlusRules = require(Shared:WaitForChild("PlusRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local PlusController = {}

function PlusController.Init(_controllers: { [string]: any }) end

function PlusController.Start()
	UI.onPlusGet(function()
		if
			not LiveFlags.isOn(PlusRules.FLAG)
			or Players.LocalPlayer:GetAttribute(PlusRules.ATTRIBUTE) == true
		then
			return
		end
		Remotes.event(PlusRules.REMOTE):FireServer()
	end)
end

return PlusController
