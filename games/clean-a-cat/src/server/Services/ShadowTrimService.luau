--!strict
-- ShadowTrimService: takes the shadow off dirt pieces and small parts (shared/ShadowRules, issue 1432), behind the
-- switch shadowTrim. It works on the model templates (ReplicatedStorage.Assets and the server's stash), so every
-- copy made afterwards, on the server or on a client, comes without those shadows, and on what already stands in
-- the Workspace (the street is placed at about the same moment the switches are first read). Each part it changes
-- gets ShadowRules.TAG; the switch off gives exactly the tagged parts their shadow back. A model a client copied
-- before a flip keeps what it had until it is drawn again.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetStashRules = require(Shared:WaitForChild("AssetStashRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShadowRules = require(Shared:WaitForChild("ShadowRules"))

local BATCH = 2000 -- parts looked at between yields, so a big walk never holds up a frame

local ShadowTrimService = {}

local applied = false
local running = false

-- The templates first and the Workspace last: a copy made while the templates are being walked may be half
-- trimmed, and it is in the Workspace (and so walked) by the time the walk gets there.
local function roots(): { Instance }
	local list: { Instance } = {}
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if assets then
		table.insert(list, assets)
	end
	local stash = ServerStorage:FindFirstChild(AssetStashRules.FOLDER)
	if stash then
		table.insert(list, stash)
	end
	table.insert(list, Workspace)
	return list
end

local function trim(): number
	local changed = 0
	local seen = 0
	for _, root in roots() do
		for _, item in root:GetDescendants() do
			if item:IsA("BasePart") then
				local part = item :: BasePart
				local size = part.Size
				if
					part.CastShadow
					and part.Transparency < 1
					and ShadowRules.trims(part.Name, size.X, size.Y, size.Z)
				then
					part.CastShadow = false
					CollectionService:AddTag(part, ShadowRules.TAG)
					changed += 1
				end
				seen += 1
				if seen % BATCH == 0 then
					task.wait()
				end
			end
		end
	end
	return changed
end

local function restore(): number
	local changed = 0
	for index, item in CollectionService:GetTagged(ShadowRules.TAG) do
		if item:IsA("BasePart") then
			(item :: BasePart).CastShadow = true
			changed += 1
		end
		CollectionService:RemoveTag(item, ShadowRules.TAG)
		if index % BATCH == 0 then
			task.wait()
		end
	end
	return changed
end

-- Brings the world in line with the switch. One walk at a time: a flip during a walk is picked up when it ends.
local function refresh()
	if running then
		return
	end
	running = true
	while LiveFlags.isOn(ShadowRules.FLAG) ~= applied do
		if applied then
			local count = restore()
			applied = false
			print(`[ShadowTrimService] shadowTrim off: {count} parts cast their shadow again`)
		else
			local count = trim()
			applied = true
			print(
				`[ShadowTrimService] shadowTrim on: {count} dirt pieces and small parts cast no shadow`
			)
		end
	end
	running = false
end

function ShadowTrimService.Init(_services: { [string]: any }) end

function ShadowTrimService.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ShadowRules.FLAG)
		:Connect(refresh)
	-- the street is placed from the templates when the switches are first read: trim once that read is in
	LiveFlags.waitForRead()
	refresh()
end

return ShadowTrimService
