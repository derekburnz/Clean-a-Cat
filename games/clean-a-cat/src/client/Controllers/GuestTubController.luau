--!strict
-- GuestTubController: draws the wash tub of every other player's spa near the camera (switch guestTubs, issue 4913;
-- GuestTubRules). Each device builds only its own player's tub (ScrubController), so a visitor saw the bare mat.
-- A look, nothing more: no prompt, no taps, no water effects and no cat. It goes by the camera and not the character,
-- so an owner who spectates sees it too. One tub at most is built at each look, so none costs a frame with others.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuestTubRules = require(Shared:WaitForChild("GuestTubRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TubLookRules = require(Shared:WaitForChild("TubLookRules"))

-- While the owner watches a wash (issue 4754, client/Spa/WashWatch) that spa's tub is drawn there with its cat, and this
-- folder stands in Workspace with the plot's number: its tub here is left out.
local WATCHED_FOLDER = "CleanACat_Fx_WatchedWash"
local WATCHED_SLOT = "Slot"

local GuestTubController = {}

type Stand = { model: Model, asset: string, spot: CFrame }

local stands: { [number]: Stand } = {} -- by plot
local folder: Folder? = nil
local watching = false

local function template(name: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(name) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

local function has(name: string): boolean
	return template(name) ~= nil
end

local function remove(slot: number)
	local stand = stands[slot]
	if stand then
		stands[slot] = nil
		stand.model:Destroy()
	end
end

local function clear()
	for slot in stands do
		remove(slot)
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
end

local function build(slot: number, asset: string, spot: CFrame): boolean
	local source = template(asset)
	if source == nil then
		return false -- not here yet: the next look tries again
	end
	local model = source:Clone() :: Model
	model.Name = GuestTubRules.NAME
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			part.Anchored = true
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	model:PivotTo(spot) -- the pivot is the base centre on the floor
	if folder == nil then
		local home = Instance.new("Folder")
		home.Name = GuestTubRules.FOLDER
		home.Parent = Workspace
		folder = home
	end
	model.Parent = folder
	stands[slot] = { model = model, asset = asset, spot = spot }
	return true
end

-- The tub each other player's plot should have, by slot.
local function wanted(): { [number]: string }
	local out: { [number]: string } = {}
	local lookOn = LiveFlags.isOn(TubLookRules.FLAG)
	local watched = Workspace:FindFirstChild(WATCHED_FOLDER)
	local watchedSlot = if watched then watched:GetAttribute(WATCHED_SLOT) else nil
	for _, other in Players:GetPlayers() do
		local slot = if other == Players.LocalPlayer then nil else SpaLayout.slotOf(other)
		if slot and slot ~= watchedSlot and SpaLayout.plotModel(slot) then
			local asset =
				GuestTubRules.asset(other:GetAttribute(TubLookRules.ATTRIBUTE), lookOn, has)
			if asset then
				out[slot] = asset
			end
		end
	end
	return out
end

local function look()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local eye = camera.CFrame.Position
	local want = wanted()
	for slot in stands do
		if want[slot] == nil then
			remove(slot) -- its owner left, or it is drawn elsewhere
		end
	end
	for slot, asset in want do
		local spot = SpaLayout.slotTubSpot(slot)
		local stand = stands[slot]
		if not GuestTubRules.stands((spot.Position - eye).Magnitude, stand ~= nil) then
			remove(slot)
		elseif stand == nil or stand.asset ~= asset or stand.spot ~= spot then
			remove(slot)
			if build(slot, asset, spot) then
				return
			end
		end
	end
end

local function refresh()
	if watching or not LiveFlags.isOn(GuestTubRules.FLAG) then
		return -- a running watch sees the switch go off by itself
	end
	watching = true
	task.spawn(function()
		while LiveFlags.isOn(GuestTubRules.FLAG) do
			look()
			task.wait(GuestTubRules.CHECK_SECONDS)
		end
		clear()
		watching = false
	end)
end

function GuestTubController.Init(_controllers: { [string]: any }) end

function GuestTubController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GuestTubRules.FLAG)
		:Connect(refresh)
	refresh()
end

return GuestTubController
