--!strict
-- NotifyAskController: Suds's one notification ask (NotifyAskRules, issue 814, switch notifyAsk). When the server says
-- it is due (NotifyAskDue) and Roblox would show this player the opt-in prompt (CanPromptOptInAsync: never under 13 or
-- once opted in), it waits its turn in the ask queue (id "notify", so never in a wash or a recap and a minute from any
-- other ask) and shows Design's bubble. Only a tap on Sure! calls PromptOptIn; the X just closes. Either way the
-- server saves it as shown, so it never comes back. With notifyAsk3 (issue 2299) the server makes it due only after the
-- tutorial and 3 minutes into the session, and the bubble has the event and daily words with a bell on its button.
-- With askAfter3 (issue 4577) it also waits a little when the group tile has only just come on screen.
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AskRules = require(Shared:WaitForChild("AskRules"))
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local ComeBackRules = require(Shared:WaitForChild("ComeBackRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local NotifyAskRules = require(Shared:WaitForChild("NotifyAskRules"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local Client = script.Parent.Parent
local AskGoes = require(Client:WaitForChild("UI"):WaitForChild("AskGoes"))
local UI = require(Client:WaitForChild("UI"))

local ID = NotifyAskRules.ASK_ID

local NotifyAskController = {}

local player = Players.LocalPlayer
local ask: any = nil -- AskController
local groupAsk: any = nil -- GroupAskController
local canPrompt: boolean? = nil -- nil until Roblox answered
local asking = false
local wanted = false
local shown = false -- this session: the bubble went up

local function on(): boolean
	return (
		LiveFlags.isOn(NotifyAskRules.FLAG)
		or LiveFlags.isOn(NotifyAskRules.FLAG3)
		or LiveFlags.isOn(NotifyAskRules.EVENT_FLAG)
	)
		and LiveFlags.isOn(BubbleRules.FLAG)
		and ask.on()
end

local sync: () -> ()

local function show()
	if shown or player:GetAttribute(NotifyAskRules.ATTRIBUTE) ~= true or not on() then
		ask.skip(ID)
		wanted = false
		return
	end
	-- (askAfter3) never together with the group tile: back in the line once the tile has stood a while
	local wait = NotifyAskRules.tileWait(groupAsk.sinceSeen(), LiveFlags.isOn)
	if wait > 0 then
		ask.skip(ID)
		wanted = false
		task.delay(wait, sync)
		return
	end
	shown = true
	Remotes.event("RequestNotifyAskSeen"):FireServer()
	local pressed = false
	local bubble = table.clone(
		NotifyAskRules.bubble(
			LiveFlags.isOn,
			ReplicatedStorage:GetAttribute(ComeBackRules.READY_ATTRIBUTE)
		)
	)
	bubble.title = PlainWordsRules.now(bubble.title)
	UI.showBubble(bubble, function()
		pressed = true
		-- only this tap opens Roblox's prompt
		if pcall(function()
			ExperienceNotificationService:PromptOptIn()
		end) then
			Remotes.event("ReportOptIn"):FireServer("shown")
		end
	end, function(closed: boolean)
		wanted = false
		local answer: AskRules.Answer = if pressed then "yes" elseif closed then "no" else "closed"
		ask.done(ID, answer)
	end)
	AskGoes.start(UI.bubbleBlocked) -- (askGoes) left alone, it goes by itself
end

function sync()
	local due = player:GetAttribute(NotifyAskRules.ATTRIBUTE) == true and on() and not shown
	if not due then
		if wanted then
			wanted = false
			ask.drop(ID)
		end
		return
	end
	if canPrompt == nil then
		if not asking then
			asking = true
			task.spawn(function()
				local ok, result = pcall(function()
					return ExperienceNotificationService:CanPromptOptInAsync()
				end)
				canPrompt = ok and result == true
				asking = false
				sync()
			end)
		end
		return
	end
	if canPrompt and not wanted then
		wanted = ask.want(ID, show, UI.hideBubble)
	end
end

function NotifyAskController.Init(controllers: { [string]: any })
	ask = controllers.AskController
	groupAsk = controllers.GroupAskController
end

function NotifyAskController.Start()
	player:GetAttributeChangedSignal(NotifyAskRules.ATTRIBUTE):Connect(sync)
	for _, flag in
		{
			NotifyAskRules.FLAG,
			NotifyAskRules.FLAG3,
			NotifyAskRules.EVENT_FLAG,
			BubbleRules.FLAG,
			AskRules.FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(sync)
	end
	sync()
end

return NotifyAskController
