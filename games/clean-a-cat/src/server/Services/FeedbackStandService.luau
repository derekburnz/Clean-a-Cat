--!strict
-- FeedbackStandService: the feedback stand in each spa (FeedbackRules.STAND_*, switch feedbackStand with feedback,
-- issue 1766). With both on, every placed plot that holds Model-Agent's Attachment SpotFeedback gets one
-- CleanACat_Prop_FeedbackStand in its Props folder, its pivot on the spot; with either off it is taken away. The
-- stand only shows where to tell us: its hand prompt (FeedbackStandController) opens the Send feedback card, and the
-- card's SendFeedback remote keeps every check and limit of FeedbackService. No remote here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FeedbackRules = require(Shared:WaitForChild("FeedbackRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local FeedbackStandService = {}

local function on(): boolean
	return LiveFlags.isOn(FeedbackRules.FLAG) and LiveFlags.isOn(FeedbackRules.STAND_FLAG)
end

local function refresh()
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(FeedbackRules.STAND_ASSET) else nil
	for slot = 1, SpaLayout.PLOT_COUNT do
		local plot = SpaLayout.plotModel(slot)
		local props = if plot then plot:FindFirstChild(SpaLayout.PROPS_FOLDER) else nil
		if plot == nil or props == nil then
			continue
		end
		local found = props:FindFirstChild(FeedbackRules.STAND_NAME)
		local spot = plot:FindFirstChild(FeedbackRules.STAND_SPOT, true)
		if
			not on()
			or not (spot and spot:IsA("Attachment"))
			or not (asset and asset:IsA("Model"))
		then
			if found then
				found:Destroy()
			end
			continue
		end
		if found == nil then
			local made = (asset :: Model):Clone()
			made.Name = FeedbackRules.STAND_NAME
			made:PivotTo((spot :: Attachment).WorldCFrame)
			for _, part in made:GetDescendants() do
				if part:IsA("BasePart") then
					(part :: BasePart).Anchored = true
				end
			end
			made.Parent = props
		end
	end
end

function FeedbackStandService.Init(_services: { [string]: any }) end

function FeedbackStandService.Start()
	for _, flag in { FeedbackRules.FLAG, FeedbackRules.STAND_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(refresh)
	refresh()
end

return FeedbackStandService
