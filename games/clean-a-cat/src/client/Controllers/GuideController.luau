--!strict
-- Switch guideQuest (issue 1581, Design-Agent's half): feeds the side panel the guide quest's current step. The server
-- (GuideService) counts, pays and moves on; it sets the Player attributes GuideRules.AT_ATTRIBUTE and COUNT_ATTRIBUTE,
-- and this turns them into the panel's line (GuideViewRules.line). It fires nothing and opens nothing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local GuideController = {}

local player = Players.LocalPlayer

local function refresh()
	UI.setGuide(GuideViewRules.line(
		player:GetAttribute(GuideRules.AT_ATTRIBUTE),
		player:GetAttribute(GuideRules.COUNT_ATTRIBUTE),
		LiveFlags.isOn(GuideRules.SMALL_FLAG) -- guideSmall: the step's smaller goal and pay (issue 1746)
	))
end

function GuideController.Init(_controllers: { [string]: any }) end

function GuideController.Start()
	player:GetAttributeChangedSignal(GuideRules.AT_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(GuideRules.COUNT_ATTRIBUTE):Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GuideRules.SMALL_FLAG)
		:Connect(refresh)
	refresh()
end

return GuideController
