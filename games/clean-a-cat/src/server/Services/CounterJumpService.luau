--!strict
-- CounterJumpService: (switch counterJump, issue 3771; CounterRules.isBarrier has Derek's words) with the switch on,
-- the counter's invisible barrier boxes in every spa plot let players through, so a jump lands on the counter top or
-- clears it. A box this service changed carries an attribute, so off puts back only those. It watches the plots
-- folder, so a plot drawn again or a counter place put back by CounterGrowService follows the switch. It sets parts
-- only: no remote, nothing saved.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local MARK = "CounterJumpOpen" -- on a barrier part this service let players through

local CounterJumpService = {}

local watched: { [Instance]: RBXScriptConnection } = {}

local function apply(instance: Instance)
	if not instance:IsA("BasePart") or not CounterRules.isBarrier(instance.Name) then
		return
	end
	local part = instance :: BasePart
	if LiveFlags.isOn(CounterRules.JUMP_FLAG) then
		if part.CanCollide then
			part.CanCollide = false
			part:SetAttribute(MARK, true)
		end
	elseif part:GetAttribute(MARK) == true then
		part.CanCollide = true
		part:SetAttribute(MARK, nil)
	end
end

local function applyAll(root: Instance)
	for _, descendant in root:GetDescendants() do
		apply(descendant)
	end
end

local function watch(folder: Instance)
	if watched[folder] then
		return
	end
	watched[folder] = folder.DescendantAdded:Connect(apply)
	folder.Destroying:Connect(function()
		local connection = watched[folder]
		watched[folder] = nil
		if connection then
			connection:Disconnect()
		end
	end)
	applyAll(folder)
end

local function plots(): Instance?
	return Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
end

function CounterJumpService.Init(_services: { [string]: any }) end

function CounterJumpService.Start()
	Workspace.ChildAdded:Connect(function(child: Instance)
		if child.Name == SpaLayout.PLOTS_FOLDER then
			watch(child)
		end
	end)
	local folder = plots()
	if folder then
		watch(folder)
	end
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CounterRules.JUMP_FLAG)
		:Connect(function()
			local now = plots()
			if now then
				applyAll(now)
			end
		end)
end

return CounterJumpService
