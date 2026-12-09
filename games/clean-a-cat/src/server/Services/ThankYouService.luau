--!strict
-- ThankYouService: the Thank You item (issue 2359, ThankYouRules), behind the switch thankYouItem, off by default.
--
--   RequestThankYou ()   opens Roblox's prompt for the ThankYou product (PurchaseService.prompt) while the switch is
--                        on, the save is loaded, the player is under ThankYouRules.DAILY_MAX buys today and
--                        ThankYouRules.PROMPT_SECONDS have passed since their last prompt. Nothing else opens it.
--
-- The grant (PurchaseService.register) adds one to save.thanks and gives the heart: the Player attribute
-- ThankYouRules.ATTRIBUTE, which SpaSignController and ThankYouController read. It is registered whatever the switch,
-- so a receipt Roblox sends after the switch went off is still granted and stored; the attribute shows only while the
-- switch is on. The receipt's Robux go on the Top Supporters board in PurchaseService itself (topSupporters).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OwnerTestRules = require(Shared:WaitForChild("OwnerTestRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local ThankYouRules = require(Shared:WaitForChild("ThankYouRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PurchaseService = require(script.Parent:WaitForChild("PurchaseService"))

local ThankYouService = {}

local lastPrompt: { [Player]: number } = {}

local function on(): boolean
	return LiveFlags.isOn(ThankYouRules.FLAG)
end

-- The heart attribute from the save: true for a buyer while the switch is on, else nil.
local function showHeart(player: Player, save: SaveSchema.Save?)
	local heart = on() and save ~= nil and ThankYouRules.hasHeart(save.thanks)
	local value = if heart then true else nil
	if player:GetAttribute(ThankYouRules.ATTRIBUTE) ~= value then
		player:SetAttribute(ThankYouRules.ATTRIBUTE, value)
	end
end

local function showAll()
	for _, player in Players:GetPlayers() do
		showHeart(player, DataService.get(player))
	end
end

-- Checks before it changes anything and does not yield (PurchaseService.register).
local function grant(player: Player, save: SaveSchema.Save, receipt: { [string]: any }): boolean
	save.thanks = ThankYouRules.add(save.thanks, os.time())
	showHeart(player, save)
	if not OwnerTestRules.isTest(tostring(receipt.PurchaseId)) then
		-- one thank you, nothing that asks for another buy (a test buy gets PurchaseService's TEST notice instead)
		NetService.notice(player, ThankYouRules.THANKS_TEXT, "info")
	end
	return true
end

local function onRequest(player: Player)
	if not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local clock = os.clock()
	if not ThankYouRules.mayPrompt(save.thanks, os.time(), lastPrompt[player], clock) then
		return
	end
	if PurchaseService.prompt(player, ThankYouRules.PRODUCT) then
		lastPrompt[player] = clock
	end
end

function ThankYouService.Init(_services: { [string]: any }) end

function ThankYouService.Start()
	PurchaseService.register(ThankYouRules.PRODUCT, grant)
	NetService.on(
		"RequestThankYou",
		{ perSecond = ThankYouRules.REQUEST_PER_SECOND, burst = 1 },
		onRequest
	)
	DataService.onLoaded:Connect(showHeart)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ThankYouRules.FLAG)
		:Connect(showAll)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastPrompt[player] = nil
	end)
end

return ThankYouService
