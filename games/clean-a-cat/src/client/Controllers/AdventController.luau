--!strict
-- AdventController: the Christmas advent calendar (UI/AdventWindow, switch advent, issue 1394). It draws the window
-- and its gift button from the Player attribute AdventDoors (AdventService keeps it), and sends RequestAdventDoor
-- when a ready door is pressed; the server checks the door and pays its prize once. The window opens only from the
-- gift button, never by itself.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdventRules = require(Shared:WaitForChild("AdventRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local AdventController = {}

local player = Players.LocalPlayer

local function refresh()
	UI.setAdvent(
		if LiveFlags.isOn(AdventRules.FLAG) then player:GetAttribute(AdventRules.ATTRIBUTE) else nil
	)
end

function AdventController.Init(_controllers: { [string]: any }) end

function AdventController.Start()
	UI.onAdventDoor(function(door: number)
		local states = AdventRules.decode(player:GetAttribute(AdventRules.ATTRIBUTE))
		if LiveFlags.isOn(AdventRules.FLAG) and states and states[door] == AdventRules.READY then
			Remotes.event(AdventRules.REMOTE):FireServer(door)
		end
	end)
	player:GetAttributeChangedSignal(AdventRules.ATTRIBUTE):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. AdventRules.FLAG)
		:Connect(refresh)
	refresh()
end

return AdventController
