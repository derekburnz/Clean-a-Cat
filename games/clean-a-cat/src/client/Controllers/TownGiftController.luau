--!strict
-- TownGiftController: the Christmas town gifts on this client (switch townGifts; issues 2560, 2562, 2563).
-- TownGiftService puts the gift boxes in Workspace.TownGifts only while the gifts run, and picks one up on the server
-- when the player walks into it; nothing here fires a remote. This controller:
--   * hands each gift to Effects/TownGiftFx (turn, bob, glow and the red ! marker) and shows its ! while the player
--     is outside their own spa, or in sight of it from inside (TownGiftRules.markerShown); with softMarks on
--     (issue 3301) never from inside the spa, and the ! is small and calm;
--   * on TownGiftOpened (the reward the server rolled and paid, where the gift stood and how many are left today)
--     plays the pickup burst and the roll pop-up (UI/TownGiftRoll). A reward id it does not know is dropped.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownGiftRules = require(Shared:WaitForChild("TownGiftRules"))

local OwnRoof = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("OwnRoof"))
local TownGiftFx = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("TownGiftFx"))
local TownGiftRoll = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("TownGiftRoll"))

local TownGiftController = {}

local MARKER_TICK = 0.25 -- seconds between ! checks

local player = Players.LocalPlayer
local models: { [Model]: boolean } = {}

local function feet(): Vector3?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then (root :: BasePart).Position else nil
end

local function spaPivot(): Vector3?
	local slot = SpaLayout.slotOf(player)
	return if slot then SpaLayout.slotFrame(slot).Position else nil
end

local function watch(child: Instance)
	if not child:IsA("Model") or child:GetAttribute(TownGiftRules.GIFT_ATTRIBUTE) == nil then
		return
	end
	local model = child :: Model
	if not models[model] then
		models[model] = true
		TownGiftFx.attach(model)
	end
end

local function watchFolder(folder: Instance)
	for _, child in folder:GetChildren() do
		watch(child)
	end
	folder.ChildAdded:Connect(watch)
	folder.ChildRemoved:Connect(function(child: Instance)
		if child:IsA("Model") then
			models[child :: Model] = nil
		end
	end)
end

local function onOpened(rawId: unknown, rawAt: unknown, rawLeft: unknown, rawFirst: unknown)
	local reward = TownGiftRules.byId(rawId)
	if reward == nil or not LiveFlags.isOn(TownGiftRules.FLAG) then
		return
	end
	if typeof(rawAt) == "Vector3" then
		TownGiftFx.burst(rawAt :: Vector3)
	end
	local left = if type(rawLeft) == "number" then math.floor(rawLeft :: number) else 0
	-- (giftFirst, issue 3312) the server says this was the player's first gift: its odds card shows those chances
	TownGiftRoll.play(reward, left, rawFirst == true)
end

function TownGiftController.Init(_controllers: { [string]: any }) end

function TownGiftController.Start()
	-- the folder may not exist yet (no gifts so far): FindFirstChild plus ChildAdded, never an endless wait
	local found = Workspace:FindFirstChild(TownGiftRules.FOLDER)
	if found then
		watchFolder(found)
	else
		local waiting: RBXScriptConnection? = nil
		waiting = Workspace.ChildAdded:Connect(function(child: Instance)
			if child.Name == TownGiftRules.FOLDER and waiting then
				waiting:Disconnect()
				waiting = nil
				watchFolder(child)
			end
		end)
	end
	task.spawn(function()
		local event = Remotes.event(TownGiftRules.REMOTE)
		event.OnClientEvent:Connect(onOpened)
	end)
	task.spawn(function()
		while true do
			task.wait(MARKER_TICK)
			if next(models) ~= nil then
				local at = feet()
				local spa = spaPivot()
				local soft = LiveFlags.isOn(TownGiftRules.SOFT_FLAG) -- issue 3301
				-- (doorMarks, issue 3518) outside as soon as the own spa's roof is no longer over the player
				local roofed: boolean? = if soft
						and at
						and LiveFlags.isOn(TownGiftRules.DOOR_FLAG)
					then OwnRoof.over(at)
					else nil
				-- (giftNoWait, issue 3304) no ! for a player who found all of today's gifts, until tomorrow
				local mayShow = TownGiftRules.markerLeft(
					player:GetAttribute(TownGiftRules.LEFT_ATTRIBUTE),
					LiveFlags.isOn(TownGiftRules.QUICK_FLAG)
				)
				for model in models do
					local pivot = model:GetPivot().Position
					TownGiftFx.setMarker(
						model,
						mayShow and TownGiftRules.markerShown(at, pivot, spa, soft, roofed),
						soft
					)
				end
			end
		end
	end)
end

return TownGiftController
