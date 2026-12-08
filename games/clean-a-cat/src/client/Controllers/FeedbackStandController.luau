--!strict
-- FeedbackStandController: the feedback stand's hand prompt (switch feedbackStand with feedback, issue 1766). Each
-- stand FeedbackStandService placed gets one prompt on its Pad, "Tell us"; a tap opens the Send feedback card, the same
-- one Settings opens. Walking onto the pad opens nothing (no menu opens by itself).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FeedbackRules = require(Shared:WaitForChild("FeedbackRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local FeedbackStandController = {}

local function on(): boolean
	return LiveFlags.isOn(FeedbackRules.FLAG) and LiveFlags.isOn(FeedbackRules.STAND_FLAG)
end

local function addPrompts()
	for slot = 1, SpaLayout.PLOT_COUNT do
		local plot = SpaLayout.plotModel(slot)
		local props = if plot then plot:FindFirstChild(SpaLayout.PROPS_FOLDER) else nil
		local stand = if props then props:FindFirstChild(FeedbackRules.STAND_NAME) else nil
		local pad = if stand then stand:FindFirstChild(FeedbackRules.STAND_PAD, true) else nil
		if pad and pad:IsA("Attachment") and pad:FindFirstChild("FeedbackPrompt") == nil then
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "FeedbackPrompt"
			prompt.ActionText = "Tell us"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = FeedbackRules.STAND_REACH
			prompt.RequiresLineOfSight = false
			prompt.Parent = pad
			prompt.Triggered:Connect(function()
				if on() then
					UI.openFeedback()
				end
			end)
		end
	end
end

function FeedbackStandController.Init(_controllers: { [string]: any }) end

function FeedbackStandController.Start()
	task.spawn(function()
		while true do
			if on() then
				addPrompts()
			end
			task.wait(3)
		end
	end)
end

return FeedbackStandController
