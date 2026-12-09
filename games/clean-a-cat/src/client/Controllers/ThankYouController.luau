--!strict
-- ThankYouController: the client side of the Thank You item (issue 2359, ThankYouRules), behind the switch
-- thankYouItem, off by default.
--
--   ThankYouController.price()   the price Roblox charges (Products.PRICE_PREFIX .. ThankYouRules.PRODUCT), or nil
--                                while the switch is off or the product is not made: a Shop card shows only with one
--   ThankYouController.buy()     asks the server to open Roblox's prompt (RequestThankYou); the server decides
--
-- The chat tag: a gold heart before the name of every player whose ThankYouRules.ATTRIBUTE the server set, drawn on
-- this device by TextChatService.OnIncomingMessage. That callback has one owner per client, and this is it: a later
-- chat tag adds its prefix here rather than setting the callback again. Nothing is sent for it. (plusPerks, issue
-- 2531) A Roblox Plus member's gold + (PlusRules.ATTRIBUTE, set by PlusService) goes right before the name, after
-- the heart.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlusRules = require(Shared:WaitForChild("PlusRules"))
local Products = require(Shared:WaitForChild("Products"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ThankYouRules = require(Shared:WaitForChild("ThankYouRules"))

local ThankYouController = {}

function ThankYouController.price(): number?
	if not LiveFlags.isOn(ThankYouRules.FLAG) then
		return nil
	end
	local price = ReplicatedStorage:GetAttribute(Products.PRICE_PREFIX .. ThankYouRules.PRODUCT)
	return if type(price) == "number" and price > 0 then price else nil
end

function ThankYouController.buy()
	if ThankYouController.price() == nil then
		return
	end
	task.spawn(function()
		Remotes.event("RequestThankYou"):FireServer()
	end)
end

-- Whether the speaker of `message` shows the heart.
local function hasHeart(message: TextChatMessage): boolean
	local source: TextSource? = message.TextSource
	if source == nil or not LiveFlags.isOn(ThankYouRules.FLAG) then
		return false
	end
	local player = Players:GetPlayerByUserId(source.UserId)
	return player ~= nil and player:GetAttribute(ThankYouRules.ATTRIBUTE) == true
end

-- Whether the speaker of `message` shows the Plus mark.
local function hasPlus(message: TextChatMessage): boolean
	local source: TextSource? = message.TextSource
	if source == nil or not LiveFlags.isOn(PlusRules.FLAG) then
		return false
	end
	local player = Players:GetPlayerByUserId(source.UserId)
	return player ~= nil and player:GetAttribute(PlusRules.ATTRIBUTE) == true
end

function ThankYouController.Init(_controllers: { [string]: any }) end

function ThankYouController.Start()
	TextChatService.OnIncomingMessage = function(
		message: TextChatMessage
	): TextChatMessageProperties?
		local heart, plus = hasHeart(message), hasPlus(message)
		if not heart and not plus then
			return nil
		end
		local properties = Instance.new("TextChatMessageProperties")
		properties.PrefixText =
			ThankYouRules.prefix(PlusRules.prefix(message.PrefixText, plus), heart)
		return properties
	end
end

return ThankYouController
