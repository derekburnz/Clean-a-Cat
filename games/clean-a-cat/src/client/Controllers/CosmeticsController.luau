--!strict
-- CosmeticsController: the Looks window on the client (switch cosmeticsMenu, issue 2195; CosmeticsViewRules). It
-- keeps what the server last said the player owns and has on (the PassWear remote, PassWearService) and the Player
-- attribute CollectionCount (switch collectionBonus, issue 2191), and sends a tap on a tile through the one wear path
-- there is (PassWearRules.REMOTE: a kind and an item, or "none"). The server puts on only what the save owns.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CollectionRules = require(Shared:WaitForChild("CollectionRules"))
local CosmeticsViewRules = require(Shared:WaitForChild("CosmeticsViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local CosmeticsController = {}

local player = Players.LocalPlayer
local wear: PassWearRules.State? = nil -- as the server last sent it

local function on(): boolean
	return LiveFlags.isOn(CosmeticsViewRules.FLAG) and LiveFlags.isOn(PassWearRules.FLAG)
end

local function refresh()
	local collection = LiveFlags.isOn(CollectionRules.FLAG)
	local tiles: { [string]: { CosmeticsViewRules.Tile } } = {}
	for _, tab in CosmeticsViewRules.TABS do
		tiles[tab.kind] = CosmeticsViewRules.tiles(tab.kind, wear, collection)
	end
	UI.setCosmetics({
		top = CosmeticsViewRules.top(
			collection,
			player:GetAttribute(CollectionRules.COUNT_ATTRIBUTE),
			wear
		),
		tiles = tiles,
	})
end

function CosmeticsController.Init(_controllers: { [string]: any }) end

function CosmeticsController.Start()
	Remotes.event(PassWearRules.STATE_REMOTE).OnClientEvent:Connect(function(raw: unknown)
		wear = if type(raw) == "table" then PassWearRules.cleanState(raw) else nil
		refresh()
	end)
	UI.onCosmeticsWear(function(kind: string, item: string)
		if on() and wear ~= nil and table.find(PassWearRules.KINDS, kind) then
			Remotes.event(PassWearRules.REMOTE):FireServer(kind, item)
		end
	end)
	player:GetAttributeChangedSignal(CollectionRules.COUNT_ATTRIBUTE):Connect(refresh)
	for _, flag in { CosmeticsViewRules.FLAG, CollectionRules.FLAG, PassWearRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	refresh()
end

return CosmeticsController
