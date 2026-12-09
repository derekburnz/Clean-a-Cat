--!strict
-- GroupStandController: the claim hop on the group reward stand (switch groupStand, issue 2341; cat-cafe-stations.md
-- section 4, after Cat Cafe's Effects/Bellhop). When the server answers this player's gift claim (the Player attribute
-- GiftClaimed turns true) while they stand within GroupStandRules.CLAIM_RANGE of the stand, the pet on top (the
-- model's `_Cat_` pieces) bounces once, leaps to the player and fades out by them; a moment later it fades back onto
-- the plinth. Only on this device: the stand's own pieces only get LocalTransparencyModifier, the leaping copy is this
-- client's, so everyone else still sees the pet sitting there. None with Reduced Motion, and none while the gift is a
-- crate (giftCrate), when Starcoat is not what the player got. Listening only: it fires no remote. The ring, the card
-- and the "!" are WalkUpController's; breathing, blinking and waving are motion-fx's follow up.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local GiftRules = require(Shared:WaitForChild("GiftRules"))
local GroupStandRules = require(Shared:WaitForChild("GroupStandRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))

local GroupStandController = {}

local player = Players.LocalPlayer
local hopping = false
local hopCopy: Model? = nil -- the leaping copy while it is in Workspace, so an error mid hop still removes it

-- The stand on the square: Workspace.SpaPlots.Town.Stations.TownGift.
local function stand(): Model?
	local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
	local stations = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
	local found = if stations
		then stations:FindFirstChild(TownPropRules.NAME_PREFIX .. GroupStandRules.STATION)
		else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

-- The pet's parts: every part whose Model is one of the `_Cat_` pieces.
local function catParts(model: Model): { BasePart }
	local out: { BasePart } = {}
	for _, item in model:GetDescendants() do
		local holder = item.Parent
		if
			item:IsA("BasePart")
			and holder
			and holder ~= (model :: Instance)
			and holder:IsA("Model")
			and GroupStandRules.isCat(holder.Name)
		then
			table.insert(out, item :: BasePart)
		end
	end
	return out
end

local function setHidden(parts: { BasePart }, k: number)
	for _, part in parts do
		if part.Parent then
			part.LocalTransparencyModifier = k
		end
	end
end

local function hop(model: Model, root: BasePart)
	local parts = catParts(model)
	if #parts == 0 then
		return
	end
	hopping = true
	local sum = Vector3.zero
	for _, part in parts do
		sum += part.Position
	end
	local from = sum / #parts
	local base = CFrame.new(from)
	local copy = Instance.new("Model")
	copy.Name = "GroupStandHop"
	local copies: { { part: BasePart, offset: CFrame, see: number } } = {}
	for _, part in parts do
		local made = part:Clone() :: BasePart
		made.Anchored = true
		made.CanCollide = false
		made.CanQuery = false
		made.CanTouch = false
		made.LocalTransparencyModifier = 0
		made.Parent = copy
		table.insert(
			copies,
			{ part = made, offset = base:ToObjectSpace(part.CFrame), see = part.Transparency }
		)
	end
	copy.Parent = Workspace
	hopCopy = copy
	setHidden(parts, 1)
	local started = os.clock()
	while true do
		local alpha = (os.clock() - started) / GroupStandRules.HOP_SECONDS
		local look = GroupStandRules.hop(alpha)
		local to = if root.Parent then root.Position else from
		local at = from:Lerp(to, look.along) + Vector3.new(0, look.up, 0)
		for _, entry in copies do
			entry.part.CFrame = CFrame.new(at) * entry.offset
			entry.part.Transparency = entry.see + (1 - entry.see) * look.fade
		end
		if alpha >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	copy:Destroy()
	hopCopy = nil
	task.wait(GroupStandRules.BACK_AFTER)
	local back = os.clock()
	while true do
		local k = math.clamp((os.clock() - back) / GroupStandRules.BACK_SECONDS, 0, 1)
		setHidden(parts, 1 - k)
		if k >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	hopping = false
end

-- The claim landed: hop if the stand works, stands, and the player is near it.
local function claimed()
	if
		hopping
		or not GroupStandRules.on(LiveFlags.isOn)
		or LiveFlags.isOn(CrateRules.GIFT_FLAG)
		or Comfort.reducedMotion()
	then
		return
	end
	local model = stand()
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if model == nil or root == nil or not root:IsA("BasePart") then
		return
	end
	local spot = model:GetPivot().Position
	local at = (root :: BasePart).Position
	if not GroupStandRules.near(at.X - spot.X, at.Z - spot.Z) then
		return
	end
	local ok, problem = pcall(function()
		hop(model, root :: BasePart)
		return nil :: any
	end)
	if not ok then
		hopping = false
		if hopCopy then
			hopCopy:Destroy()
			hopCopy = nil
		end
		setHidden(catParts(model), 0)
		warn(`[GroupStand] {problem}`)
	end
end

function GroupStandController.Init(_controllers: { [string]: any }) end

function GroupStandController.Start()
	local was = player:GetAttribute(GiftRules.CLAIMED_ATTRIBUTE) == true
	player:GetAttributeChangedSignal(GiftRules.CLAIMED_ATTRIBUTE):Connect(function()
		local now = player:GetAttribute(GiftRules.CLAIMED_ATTRIBUTE) == true
		if now and not was then
			task.spawn(claimed)
		end
		was = now
	end)
end

return GroupStandController
