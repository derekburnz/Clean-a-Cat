--!strict
-- TipsOfferController: the one "Turn off tips?" card (TipsOfferRules, issue 5194, switch tipsOffer). When the server
-- says it is due (TipsOfferDue) it waits its turn in the ask queue (id "tips": never in a wash, a recap or a window)
-- and shows as Suds's small card. Its button turns the tips off right there, through the Settings card's own setting,
-- so it is saved and Settings can turn them back on; the X just closes. Either way it never comes back.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AskRules = require(Shared:WaitForChild("AskRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local TipsOfferRules = require(Shared:WaitForChild("TipsOfferRules"))

local Client = script.Parent.Parent
local AskGoes = require(Client:WaitForChild("UI"):WaitForChild("AskGoes"))
local Hints = require(Client:WaitForChild("UI"):WaitForChild("Hints"))
local SettingsCard = require(Client:WaitForChild("UI"):WaitForChild("Settings"))
local UI = require(Client:WaitForChild("UI"))

local ID = TipsOfferRules.ASK_ID

local TipsOfferController = {}

local player = Players.LocalPlayer
local ask: any = nil -- AskController
local wanted = false
local shown = false -- this session: the card went up

local function due(): boolean
	return not shown
		and player:GetAttribute(TipsOfferRules.ATTRIBUTE) == true
		and TipsOfferRules.on(LiveFlags.isOn)
		and Hints.shown() -- turned off in Settings meanwhile: nothing to offer
end

local function show()
	if not due() then
		ask.skip(ID)
		wanted = false
		return
	end
	shown = true
	Remotes.event("RequestTipsOfferSeen"):FireServer()
	local pressed = false
	UI.showBubble(TipsOfferRules.BUBBLE, function()
		pressed = true
		SettingsCard.set("hints", false)
	end, function(closed: boolean)
		wanted = false
		local answer: AskRules.Answer = if pressed then "yes" elseif closed then "no" else "closed"
		ask.done(ID, answer)
	end)
	AskGoes.start(UI.bubbleBlocked) -- (askGoes) left alone, it goes by itself
end

local function sync()
	if due() then
		if not wanted then
			wanted = ask.want(ID, show, UI.hideBubble)
		end
	elseif wanted and not shown then
		wanted = false
		ask.drop(ID)
	end
end

function TipsOfferController.Init(controllers: { [string]: any })
	ask = controllers.AskController
end

function TipsOfferController.Start()
	player:GetAttributeChangedSignal(TipsOfferRules.ATTRIBUTE):Connect(sync)
	for _, flag in TipsOfferRules.NEEDS do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(sync)
	end
	sync()
end

return TipsOfferController
