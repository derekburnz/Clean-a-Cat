--!strict
-- CoinBoostController: the coin boost button in the HUD's quick menu (switch coinBoostButton, issue 2358;
-- CoinBoostViewRules). It reads what the Shop reads (the pass prices on ReplicatedStorage, the player's own pass
-- attributes), the tutorial's end (TutorialDone) and how long this session has run, and tells the HUD whether the
-- button shows and which pass it shows: 2x Coins, then 3x, then 4x, then nothing. A tap opens the Shop on that pass's
-- card; the Shop's own Buy sends RequestPass, where the server checks everything again before Roblox's prompt. Nothing
-- opens by itself. With boostBuyNow (issue 4135) the tap sends RequestPass(key) itself, the remote the Shop's Buy
-- sends, and no Shop opens: Roblox's prompt comes up at once. With boostBack (issue 4181) it notes when the
-- tutorial's mark arrived, so a player who comes back with the tutorial done does not wait 3 minutes again. With
-- boostSooner (issue 5144) it counts the paid hand washes (PhotoPaid) and shows at the second. The offers left of it
-- step aside when it comes, so it waits while a finger is on one of them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoinBoostViewRules = require(Shared:WaitForChild("CoinBoostViewRules"))
local CoinOfferRules = require(Shared:WaitForChild("CoinOfferRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Passes = require(Shared:WaitForChild("Passes"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SaleRules = require(Shared:WaitForChild("SaleRules"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local CoinBoostController = {}

local player = Players.LocalPlayer
local started = os.clock()
local shownKey: string? = nil
local readyAt: number? = nil -- (boostBack) the session second the tutorial's mark was first seen

local washes = 0 -- (boostSooner) customers' cats washed by hand and paid for on this visit
local PRESSED_AGAIN = 0.5 -- seconds until it looks again after a press on an offer beside it

local function price(key: string): unknown
	return ReplicatedStorage:GetAttribute(Passes.PRICE_PREFIX .. key)
end

local function owns(key: string): boolean
	return player:GetAttribute(Passes.ATTRIBUTE_PREFIX .. key) == true
end

local refresh: () -> ()
function refresh()
	local ready = CoinBoostViewRules.ready(
		LiveFlags.isOn,
		player:GetAttribute(CoinBoostViewRules.READY_ATTRIBUTE) == true,
		washes
	)
	local played = os.clock() - started
	if ready and readyAt == nil then
		readyAt = played
	end
	local boost = CoinBoostViewRules.boost(price, owns, LiveFlags.isOn, ready, played, readyAt)
	if
		boost
		and shownKey == nil
		and LiveFlags.isOn(CoinBoostViewRules.SOON_FLAG)
		and UI.offerPressed()
	then
		task.delay(PRESSED_AGAIN, refresh)
		return
	end
	shownKey = if boost then boost.key else nil
	UI.setCoinBoost(boost)
end

function CoinBoostController.Init(_controllers: { [string]: any }) end

function CoinBoostController.Start()
	UI.onCoinBoost(function()
		local key = shownKey
		if key and CoinBoostViewRules.buysNow(LiveFlags.isOn) then
			-- (boostBuyNow) Roblox's own prompt at once; the server checks the pass, the ladder and the price again
			if table.find(CoinBoostViewRules.RUNGS, key) then
				Remotes.event("RequestPass"):FireServer(key)
			end
		elseif key and LiveFlags.isOn(CoinBoostViewRules.FLAG) then
			UI.open(ShopViewRules.WINDOW)
			UI.showShopTab("Boosts") -- issue 2738: on the coin passes' tab, not Featured
			UI.showShopInfo(key)
		end
	end)
	for _, flag in
		{
			CoinBoostViewRules.FLAG,
			CoinBoostViewRules.BUY_FLAG,
			CoinBoostViewRules.BACK_FLAG,
			CoinBoostViewRules.SOON_FLAG,
			CoinOfferRules.FLAG,
			Passes.FLAG,
			Passes.LADDER_FLAG,
			Passes.QUAD_FLAG,
			Passes.SIDE_FLAG,
			SaleRules.FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	for _, key in CoinBoostViewRules.RUNGS do
		ReplicatedStorage:GetAttributeChangedSignal(Passes.PRICE_PREFIX .. key):Connect(refresh)
		player:GetAttributeChangedSignal(Passes.ATTRIBUTE_PREFIX .. key):Connect(refresh)
	end
	player:GetAttributeChangedSignal(CoinBoostViewRules.READY_ATTRIBUTE):Connect(refresh)
	Remotes.event("PhotoPaid").OnClientEvent:Connect(function(_catId: number, coins: number)
		if coins > 0 and washes < CoinBoostViewRules.SOON_WASHES then -- the opening's kitten pays nothing
			washes += 1
			refresh()
		end
	end)
	-- the first minutes pass with nothing to show; look again once they have
	task.delay(CoinBoostViewRules.HIDE_SECONDS + 1, refresh)
	local saleLeft = SaleRules.untilEnd()
	if saleLeft then
		task.delay(saleLeft + 1, refresh) -- the sale tags go in a game that is open when it ends (issue 4389)
	end
	refresh()
end

return CoinBoostController
