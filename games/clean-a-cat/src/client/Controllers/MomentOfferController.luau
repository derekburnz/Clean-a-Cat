--!strict
-- MomentOfferController (switch momentOffer, issue 5142; MomentOfferRules): which coin pass UI/MomentOffer offers on a
-- wash recap and beside a buy the player is short of coins for. It reads what the Shop reads (the pass prices and the
-- player's own pass attributes), counts this visit's paid washes, and stops for the visit once Roblox's prompt for a
-- coin pass is closed without buying. A tap sends RequestPass(key, place): the server checks everything again and
-- opens the prompt. Nothing opens by itself. Each recap that shows the row is told to the server once (issue 5386).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoinBoostViewRules = require(Shared:WaitForChild("CoinBoostViewRules"))
local CoinOfferRules = require(Shared:WaitForChild("CoinOfferRules"))
local EventRules = require(Shared:WaitForChild("EventRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MomentOfferRules = require(Shared:WaitForChild("MomentOfferRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ShopTrackRules = require(Shared:WaitForChild("ShopTrackRules"))

local MomentOffer = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("MomentOffer"))

local MomentOfferController = {}

local player = Players.LocalPlayer
local closed = false -- a coin pass's prompt was closed this visit
local washes = 0 -- paid washes this visit
local last: number? = nil -- the one whose recap last showed the offer
local given = "" -- the pass offered to the recap that is open

local function price(key: string): unknown
	return ReplicatedStorage:GetAttribute(Passes.PRICE_PREFIX .. key)
end

local function owns(key: string): boolean
	return player:GetAttribute(Passes.ATTRIBUTE_PREFIX .. key) == true
end

local function refresh()
	-- never in the first session's tutorial
	local ready = player:GetAttribute(CoinBoostViewRules.READY_ATTRIBUTE) == true
	MomentOffer.set(
		if ready then MomentOfferRules.offer(price, owns, LiveFlags.isOn, closed) else nil
	)
end

-- A coin pass's prompt was closed without buying: no offer again this visit.
function MomentOfferController.rest()
	closed = true
	refresh()
end

local listening = false
-- Everything it listens to, once the switch is on: with it off nothing here runs.
local function listen()
	if listening or not LiveFlags.isOn(MomentOfferRules.FLAG) then
		return
	end
	listening = true
	MomentOffer.forRecap = function(recap: RecapRules.Recap): MomentOfferRules.Offer?
		if recap.mascot then
			return nil
		end
		washes += 1
		local offer = MomentOffer.now()
		if offer == nil or not MomentOfferRules.recapDue(washes, last) then
			return nil
		end
		local event = ReplicatedStorage:GetAttribute(EventRules.ATTRIBUTE_PREFIX .. "coins")
		local extra = MomentOfferRules.extra(
			recap,
			offer.key,
			owns,
			LiveFlags.isOn,
			if type(event) == "number" then event else nil
		)
		if extra == nil then
			return nil
		end
		local mine = table.clone(offer)
		mine.extra = extra
		given = mine.key
		return mine
	end
	MomentOffer.onRecap = function()
		last = washes
		Remotes.event(ShopTrackRules.REMOTE)
			:FireServer(MomentOfferRules.SHOWN, given, MomentOfferRules.RECAP)
	end
	MomentOffer.onTap(function(key: string, place: string)
		if MomentOffer.now() then
			Remotes.event("RequestPass"):FireServer(key, place)
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(who: Player, id: number, bought: boolean)
			local key = if who == player and not bought then Passes.keyOf(id) else nil
			if key and table.find(CoinOfferRules.RUNGS, key) then
				MomentOfferController.rest()
			end
		end
	)
	for _, flag in { Passes.FLAG, Passes.LADDER_FLAG, Passes.QUAD_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	for _, key in CoinOfferRules.RUNGS do
		ReplicatedStorage:GetAttributeChangedSignal(Passes.PRICE_PREFIX .. key):Connect(refresh)
		player:GetAttributeChangedSignal(Passes.ATTRIBUTE_PREFIX .. key):Connect(refresh)
	end
	player:GetAttributeChangedSignal(CoinBoostViewRules.READY_ATTRIBUTE):Connect(refresh)
end

function MomentOfferController.Init(_controllers: { [string]: any }) end

function MomentOfferController.Start()
	local function switched()
		listen()
		refresh()
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. MomentOfferRules.FLAG)
		:Connect(switched)
	switched()
end

return MomentOfferController
