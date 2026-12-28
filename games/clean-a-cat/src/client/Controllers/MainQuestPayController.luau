--!strict
-- MainQuestPayController (switch mainQuestPays, issue 4575): a finished Main Quest pays by itself. Once its card has
-- been in plain view for a moment (MainQuestPayRules), this presses the card's Claim for the player: the same remote as
-- the tap, checked and paid by the server. Several finished quests pay one after another. With the switch off, or with
-- no quest waiting: no work.
-- (switch mainQuestNow, issue 4722) The server pays by itself, so this only shows it: once the paid quest's card is in
-- plain view the same call lets its coins fly and the next quest up, with no wait for a recap's own coins.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MainQuestPayRules = require(Shared:WaitForChild("MainQuestPayRules"))

local Client = script.Parent.Parent
local LoadingScreen = require(Client:WaitForChild("UI"):WaitForChild("LoadingScreen"))
local UI = require(Client:WaitForChild("UI"))

local MainQuestPayController = {}

local CHECK_SECONDS = 0.2
local PAID_SECONDS = 0.05 -- (mainQuestNow) while a paid quest waits to be shown

local player = Players.LocalPlayer
local scrub: any = nil -- ScrubController: a washed cat whose recap is on its way
local recap: any = nil -- RecapController: a recap that waits for its photo print
local since: number? = nil -- os.clock() since when the done card is in plain view
local recapAt = -math.huge -- os.clock() when a recap was last seen open

-- One look; Start runs it five times a second, the UI gate's scene by hand.
function MainQuestPayController.check()
	local paid = UI.questPaid()
	if
		not paid
		and (
			player:GetAttribute(GuideRules.READY_ATTRIBUTE) ~= true
			or not MainQuestPayRules.on(LiveFlags.isOn)
			or MainQuestPayRules.now(LiveFlags.isOn)
		)
	then
		since = nil
		return
	end
	local now = os.clock()
	if UI.recapOpen() then
		recapAt = now
	end
	since = MainQuestPayRules.track(since, {
		covered = not UI.questWaits(),
		busy = UI.busy(),
		landing = not paid and now - recapAt < MainQuestPayRules.LAND,
		washing = UI.washing()
			or (scrub ~= nil and scrub.leaving())
			or (recap ~= nil and recap.coming()),
		loading = LoadingScreen.up(),
	}, now)
	if MainQuestPayRules.due(since, now, paid) then
		since = nil -- no answer from the server: the card waits again, and so does the next ask
		UI.payQuest()
	end
end

function MainQuestPayController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	recap = controllers.RecapController
end

function MainQuestPayController.Start()
	task.spawn(function()
		while true do
			task.wait(if UI.questPaid() then PAID_SECONDS else CHECK_SECONDS)
			MainQuestPayController.check()
		end
	end)
end

return MainQuestPayController
