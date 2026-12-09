--!strict
-- HelperLookController: the helper look card (HelperLookRules, switch helperLooks, issue 1747). The outfit button on a
-- hired helper's picture in Helpers opens the card with the looks Assets holds and the look and smock the server
-- shows now (HelperLook_<id>, HelperSmock_<id>); a tap sends SetHelperLook, and the card redraws when those come
-- back. Looks with no picture are drawn from a local copy of their model in the picked smock colour. Nothing opens by
-- itself. (issue 2329) It also sends every hired helper's look and smock to UI.setHelperLooks, so the Helpers and
-- Pets pictures follow the server's values too.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HelperLookRules = require(Shared:WaitForChild("HelperLookRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local HelperLookController = {}

local player = Players.LocalPlayer

local function staffAsset(look: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(HelperLookRules.assetOf(look)) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

-- The looks Assets holds, in the card's order.
local function offered(): { string }
	local out: { string } = {}
	for _, look in HelperLookRules.LOOKS do
		if staffAsset(look) then
			table.insert(out, look)
		end
	end
	return out
end

local function nameOf(id: string): string
	local named = player:GetAttribute(`StaffName_{id}`)
	if type(named) == "string" and named ~= "" then
		return named
	end
	local info = WorkerRules.WORKERS[id]
	return if info then info.name else id
end

local function current(id: string): (string, string)
	local look = HelperLookRules.cleanLook(
		player:GetAttribute(HelperLookRules.LOOK_ATTRIBUTE .. id)
	) or id
	local smock = HelperLookRules.cleanSmock(
		player:GetAttribute(HelperLookRules.SMOCK_ATTRIBUTE .. id)
	) or HelperLookRules.DEFAULT_SMOCK
	return look, smock
end

-- (issue 2329) What every hired helper shows now, for all their pictures: the server's values with the switch on,
-- none with it off (each helper's own look and the default smock).
local function sendLooks()
	local looks: { [string]: { look: string, smock: string } } = {}
	if LiveFlags.isOn(HelperLookRules.FLAG) then
		for _, id in WorkerRules.IDS do
			local look, smock = current(id)
			looks[id] = { look = look, smock = smock }
		end
	end
	UI.setHelperLooks(looks)
end

local function show(id: string, open: boolean)
	local look, smock = current(id)
	UI.showHelperLook(id, nameOf(id), offered(), look, smock, open)
end

-- A local copy of a look in `smock`, for the card's picture.
local function preview(look: string, smock: string): Model?
	local asset = staffAsset(look)
	if asset == nil then
		return nil
	end
	local copy = asset:Clone() :: Model
	local own = copy:GetAttribute(HelperLookRules.SMOCK_ATTRIBUTE_ON_MODEL)
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") then
			local p = part :: BasePart
			p.Anchored = true
			if
				smock ~= HelperLookRules.DEFAULT_SMOCK
				and typeof(own) == "Color3"
				and HelperLookRules.same(p.Color, own)
			then
				p.Color = HelperLookRules.color(smock)
			end
		elseif part:IsA("Script") or part:IsA("LocalScript") then
			part:Destroy()
		end
	end
	return copy
end

function HelperLookController.Init(_controllers: { [string]: any }) end

function HelperLookController.Start()
	UI.setHelperLookPreview(preview)
	UI.onHelperLookOpen(function(id: string)
		if LiveFlags.isOn(HelperLookRules.FLAG) and table.find(WorkerRules.IDS, id) then
			show(id, true)
		end
	end)
	UI.onHelperLookPick(function(id: string, look: string, smock: string)
		if LiveFlags.isOn(HelperLookRules.FLAG) then
			Remotes.event(HelperLookRules.REMOTE):FireServer(id, look, smock)
		end
	end)
	for _, id in WorkerRules.IDS do
		for _, prefix in { HelperLookRules.LOOK_ATTRIBUTE, HelperLookRules.SMOCK_ATTRIBUTE } do
			player:GetAttributeChangedSignal(prefix .. id):Connect(function()
				-- every picture of this helper follows (issue 2329), and the open card when it shows them
				sendLooks()
				if UI.helperLookShown() == id then
					show(id, false)
				end
			end)
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HelperLookRules.FLAG)
		:Connect(sendLooks)
	sendLooks()
end

return HelperLookController
