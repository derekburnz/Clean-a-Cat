--!strict
-- PlayerListController: with the switch listOff on, Roblox's own player list stays off (issue 3746). On PC it opened
-- by itself on join, over the coin pill and the top row, and Roblox gives a game no way to move it or start it
-- closed. The wash screen (WashScreenController) and photo mode (UI/CameraMode) hide it too and put back what they
-- found, which is then "off". Nothing is fired and nothing is saved.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local FLAG = "listOff"

local PlayerListController = {}

local turnedOff = false -- this controller turned the list off, so it alone turns it back on

local function apply()
	local on = LiveFlags.isOn(FLAG)
	if on and not turnedOff then
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
		turnedOff = ok
	elseif not on and turnedOff then
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
		end)
		turnedOff = false
	end
end

function PlayerListController.Init(_controllers: { [string]: any }) end

function PlayerListController.Start()
	-- the default first, so the list is off from the first frame when the store already says so
	apply()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG):Connect(apply)
	LiveFlags.waitForRead()
	apply()
end

return PlayerListController
