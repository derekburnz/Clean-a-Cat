--!strict
-- FeedbackStandController: the feedback stand's hand prompt (switch feedbackStand with feedback, issue 1766) and, with
-- feedbackMailbox (issue 2185), the same prompt on the town's mailbox. Each
-- stand FeedbackStandService placed gets one prompt on its Pad, "Tell us"; a tap opens the Send feedback card, the same
-- one Settings opens. Walking onto the pad opens nothing (no menu opens by itself).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FeedbackRules = require(Shared:WaitForChild("FeedbackRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local FeedbackStandController = {}

local function on(): boolean
	return FeedbackRules.standOn(LiveFlags.isOn)
end

local function mailboxOn(): boolean
	return FeedbackRules.mailboxOn(LiveFlags.isOn)
end

-- A hand prompt "Tell us" on `stand`'s Attachment `spot` (the stand's Pad, the mailbox's Prompt), once; a tap opens
-- the card while `allowed()`.
local function promptOn(stand: Instance?, spot: string, allowed: () -> boolean)
	local pad = if stand then stand:FindFirstChild(spot, true) else nil
	if pad and pad:IsA("Attachment") and pad:FindFirstChild("FeedbackPrompt") == nil then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "FeedbackPrompt"
		prompt.ActionText = "Tell us"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = FeedbackRules.STAND_REACH
		prompt.RequiresLineOfSight = false
		prompt.Parent = pad
		prompt.Triggered:Connect(function()
			if allowed() then
				UI.openFeedback()
			end
		end)
	end
end

-- (feedbackMailbox, issue 2185) the mailbox on Bubble Square: Workspace.SpaPlots.Town.Stations.TownFeedback
local function addMailboxPrompt()
	local folder = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if folder then folder:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	promptOn(
		if stations then stations:FindFirstChild(FeedbackRules.MAILBOX_NAME) else nil,
		FeedbackRules.MAILBOX_PROMPT,
		mailboxOn
	)
end

local function addPrompts()
	for slot = 1, SpaLayout.PLOT_COUNT do
		local plot = SpaLayout.plotModel(slot)
		local props = if plot then plot:FindFirstChild(SpaLayout.PROPS_FOLDER) else nil
		local stand = if props then props:FindFirstChild(FeedbackRules.STAND_NAME) else nil
		promptOn(stand, FeedbackRules.STAND_PAD, on)
	end
end

function FeedbackStandController.Init(_controllers: { [string]: any }) end

function FeedbackStandController.Start()
	task.spawn(function()
		while true do
			if on() then
				addPrompts()
			end
			if mailboxOn() then
				addMailboxPrompt()
			end
			task.wait(3)
		end
	end)
end

return FeedbackStandController
