--!strict
-- TipsOfferController: the one "Turn off tips?" card (TipsOfferRules, issue 5194, switch tipsOffer). When the server
-- says it is due (TipsOfferDue) it waits its turn in the ask queue (id "tips": never in a wash, a recap or a window)
-- and shows as Suds's small card. A player who goes straight from cat to cat never stands free for that line, so it also
-- comes as a result card closes, while they walk on. Its button turns the tips off right there, through the Settings card's
-- own setting, so it is saved and Settings can turn them back on; the X just closes. Either way it never comes back; a card
-- the next cat took away before it could be read (TipsOfferRules.over) comes again after a later wash.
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
local recap: any = nil -- RecapController: a result card closed
local looking = false
local wanted = false
local shown = false -- this session: the card is up, or over for good
local seconds = 0 -- how long it has been up, all its times added

local function due(): boolean
	return not shown
		and player:GetAttribute(TipsOfferRules.ATTRIBUTE) == true
		and TipsOfferRules.on(LiveFlags.isOn)
		and Hints.shown() -- turned off in Settings meanwhile: nothing to offer
end

local sync: () -> ()

local function show()
	if not due() then
		ask.skip(ID)
		wanted = false
		return
	end
	shown = true
	local upAt = os.clock()
	local pressed = false
	UI.showBubble(TipsOfferRules.BUBBLE, function()
		pressed = true
		SettingsCard.set("hints", false)
	end, function(closed: boolean)
		wanted = false
		local answer: AskRules.Answer = if pressed then "yes" elseif closed then "no" else "closed"
		ask.done(ID, answer)
		seconds += os.clock() - upAt
		if TipsOfferRules.over(pressed or closed, seconds) then
			Remotes.event("RequestTipsOfferSeen"):FireServer()
		else
			shown = false
			sync()
		end
	end)
	AskGoes.start(UI.bubbleBlocked) -- (askGoes) left alone, it goes by itself
end

function sync()
	if due() then
		if not wanted then
			wanted = ask.want(ID, show, UI.hideBubble)
		end
	elseif wanted and not shown then
		wanted = false
		ask.drop(ID)
	end
end

-- A result card closed: the card shows in the walk to the next cat, if the line lets it now.
local function afterWash()
	if looking or not due() then
		return
	end
	looking = true
	task.spawn(function()
		local untilAt = os.clock() + TipsOfferRules.LOOK_SECONDS
		while os.clock() < untilAt and due() do
			if ask.between() and ask.takeNow(ID) then
				show()
				break
			end
			task.wait(TipsOfferRules.LOOK_EVERY)
		end
		looking = false
	end)
end

function TipsOfferController.Init(controllers: { [string]: any })
	ask = controllers.AskController
	recap = controllers.RecapController
end

function TipsOfferController.Start()
	player:GetAttributeChangedSignal(TipsOfferRules.ATTRIBUTE):Connect(sync)
	recap.closed:Connect(afterWash)
	for _, flag in TipsOfferRules.NEEDS do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(sync)
	end
	sync()
end

return TipsOfferController
