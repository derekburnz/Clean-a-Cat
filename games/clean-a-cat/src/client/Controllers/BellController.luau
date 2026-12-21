--!strict
-- BellController: Winter Bells on the client (switch christmasEvent, issue 2051; BellViewRules). It feeds the HUD's
-- bell pill and the Event Booth window from what BellService keeps: the Workspace attribute ChristmasOn, the Player
-- attributes Bells, BellsToday, BellGiftReady and BellPresentReady, and the BellItems remote (the items owned). It
-- sends the booth's three asks, ClaimBellGift(), BuyBellItem(id) and ClaimBellPresent(id); the server checks each
-- (the event running, the booth, the bells, once each) and the screens change only when its answer comes back.
-- (snowCrate, issue 2674) The booth's Snow Crate row from the Player attribute BellsSnow: a confirmed buy sends
-- BuySnowCrate() with no arguments (the server checks the event, the booth, the bells and the 4 an event), and its
-- odds button opens the crate window on the Snow Crate (CrateWindowController.show) with every pet's chance.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellViewRules = require(Shared:WaitForChild("BellViewRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CollectionRules = require(Shared:WaitForChild("CollectionRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateShelfRules = require(Shared:WaitForChild("CrateShelfRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local BellController = {}

local player = Players.LocalPlayer
local owned: { string } = {}
local showCrate: ((kind: string) -> boolean)? = nil -- CrateWindowController.show, for the Snow Crate's odds

-- (snowCrate) the Snow Crate row, or nil while it is not offered
local function snowRow(shown: boolean): BellViewRules.SnowRow?
	local kind = CrateRules.SNOW_KIND
	return BellViewRules.snow(
		LiveFlags.isOn(CrateRules.SNOW_FLAG),
		shown,
		player:GetAttribute(ChristmasRules.SNOW_ATTRIBUTE),
		player:GetAttribute(ChristmasRules.BELLS_ATTRIBUTE),
		CrateRules.icon(kind),
		CrateShelfRules.rareText(kind),
		LiveFlags.isOn(ChristmasRules.SNOW_NO_CAP_FLAG) -- (snowNoCap, issue 3751)
	)
end

local function pill(): BellViewRules.Pill
	return BellViewRules.pill(
		LiveFlags.isOn(BellViewRules.FLAG),
		Workspace:GetAttribute(ChristmasRules.ON_ATTRIBUTE),
		player:GetAttribute(ChristmasRules.BELLS_ATTRIBUTE),
		player:GetAttribute(ChristmasRules.EARNED_ATTRIBUTE),
		player:GetAttribute(ChristmasRules.GIFT_ATTRIBUTE),
		player:GetAttribute(ChristmasRules.PRESENT_ATTRIBUTE)
	)
end

local function refresh()
	local now = pill()
	local bells = player:GetAttribute(ChristmasRules.BELLS_ATTRIBUTE)
	local collection = LiveFlags.isOn(CollectionRules.FLAG) -- (issue 2191) tiles show the collection share
	UI.setBells(now, {
		bells = now.text,
		gift = now.shown and player:GetAttribute(ChristmasRules.GIFT_ATTRIBUTE) == true,
		rows = BellViewRules.rows(owned, bells, collection),
		presents = if now.shown
			then BellViewRules.presents(
				player:GetAttribute(ChristmasRules.PRESENT_ATTRIBUTE),
				owned,
				collection
			)
			else {},
		snow = snowRow(now.shown),
	})
end

-- Whether an ask may go: the screens are up (the switch on, the event running, the bells sent).
local function usable(): boolean
	return pill().shown
end

function BellController.Init(controllers: { [string]: any })
	local window = controllers.CrateWindowController
	if window and type(window.show) == "function" then
		showCrate = window.show
	end
end

function BellController.Start()
	UI.onBellGift(function()
		if usable() then
			Remotes.event("ClaimBellGift"):FireServer()
		end
	end)
	UI.onBellBuy(function(id: string)
		if usable() and ChristmasRules.itemOf(id) ~= nil then
			Remotes.event("BuyBellItem"):FireServer(id)
		end
	end)
	UI.onBellPresent(function(id: string)
		if usable() and ChristmasRules.itemOf(id) ~= nil then
			Remotes.event("ClaimBellPresent"):FireServer(id)
		end
	end)
	UI.onSnowBuy(function()
		if usable() and LiveFlags.isOn(CrateRules.SNOW_FLAG) then
			Remotes.event(ChristmasRules.SNOW_REMOTE):FireServer()
		end
	end)
	UI.onSnowOdds(function()
		local show = showCrate
		if show then
			show(CrateRules.SNOW_KIND)
		end
	end)
	Remotes.event("BellItems").OnClientEvent:Connect(function(raw: unknown)
		owned = BellViewRules.cleanOwned(raw)
		refresh()
	end)
	for _, name in
		{
			ChristmasRules.BELLS_ATTRIBUTE,
			ChristmasRules.EARNED_ATTRIBUTE,
			ChristmasRules.GIFT_ATTRIBUTE,
			ChristmasRules.PRESENT_ATTRIBUTE,
			ChristmasRules.SNOW_ATTRIBUTE,
		}
	do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	Workspace:GetAttributeChangedSignal(ChristmasRules.ON_ATTRIBUTE):Connect(refresh)
	for _, flag in
		{
			BellViewRules.FLAG,
			CollectionRules.FLAG,
			CrateRules.SNOW_FLAG,
			CrateRules.PICS_FLAG,
			ChristmasRules.SNOW_NO_CAP_FLAG,
			"giftGreen",
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	refresh()
end

return BellController
