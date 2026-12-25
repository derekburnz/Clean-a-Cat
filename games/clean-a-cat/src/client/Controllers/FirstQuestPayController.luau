--!strict
-- FirstQuestPayController (switch firstQuestPays, issue 4575): a new player's first Main Quest pays by itself. Once it
-- is done and its card has been in plain view for a moment (FirstQuestPayRules), this presses the card's Claim for the
-- player: the same remote as the tap, checked and paid by the server. Later quests are never pressed. With the switch
-- off, or once the first quest is paid: no work.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FirstQuestPayRules = require(Shared:WaitForChild("FirstQuestPayRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Client = script.Parent.Parent
local LoadingScreen = require(Client:WaitForChild("UI"):WaitForChild("LoadingScreen"))
local UI = require(Client:WaitForChild("UI"))

local FirstQuestPayController = {}

local CHECK_SECONDS = 0.2

local player = Players.LocalPlayer
local scrub: any = nil -- ScrubController: a washed cat whose recap is on its way
local recap: any = nil -- RecapController: a recap that waits for its photo print
local since: number? = nil -- os.clock() since when the done card is in plain view

-- One look; Start runs it five times a second, the UI gate's scene by hand.
function FirstQuestPayController.check()
	if
		player:GetAttribute(GuideRules.READY_ATTRIBUTE) ~= true
		or not FirstQuestPayRules.pays(
			player:GetAttribute(GuideRules.AT_ATTRIBUTE),
			LiveFlags.isOn
		)
	then
		since = nil
		return
	end
	local now = os.clock()
	since = FirstQuestPayRules.track(since, {
		covered = not UI.firstQuestWaits(),
		busy = UI.busy(),
		washing = UI.washing()
			or (scrub ~= nil and scrub.leaving())
			or (recap ~= nil and recap.coming()),
		loading = LoadingScreen.up(),
	}, now)
	if FirstQuestPayRules.due(since, now) then
		since = nil -- no answer from the server: the card waits again, and so does the next ask
		UI.payFirstQuest()
	end
end

function FirstQuestPayController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	recap = controllers.RecapController
end

function FirstQuestPayController.Start()
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			FirstQuestPayController.check()
		end
	end)
end

return FirstQuestPayController
