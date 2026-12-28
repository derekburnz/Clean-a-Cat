--!strict
-- MainQuestPayController (switch mainQuestPays, issue 4575): a finished Main Quest pays by itself. Once its card has
-- been in plain view for a moment (MainQuestPayRules), this presses the card's Claim for the player: the same remote as
-- the tap, checked and paid by the server. Several finished quests pay one after another. With the switch off, or with
-- no quest waiting: no work.
-- (switch mainQuestNow, issue 4722) The server pays by itself, so this only shows it: once the paid quest's card is in
-- plain view the same call lets its coins fly and the next quest up, with no wait for a recap's own coins.
-- (switch questFinale, issue 4761) The tenth and last quest is paid: once the player is free at their own spa its final
-- scene plays (Effects/QuestFinale), once a save. The server is told as it begins.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local HireSpotRules = require(Shared:WaitForChild("HireSpotRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MainQuestPayRules = require(Shared:WaitForChild("MainQuestPayRules"))
local QuestFinaleRules = require(Shared:WaitForChild("QuestFinaleRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownMapRules = require(Shared:WaitForChild("TownMapRules"))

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

local freeSince: number? = nil -- os.clock() since when the player is free for the final scene

-- Whether the player stands at their own spa: in its plot's box or on the forecourt.
local function atHome(): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	if plot == nil or not (root and root:IsA("BasePart")) then
		return false
	end
	local frame, size = plot:GetBoundingBox()
	return TownMapRules.homeGap(frame:PointToObjectSpace((root :: BasePart).Position), size)
		<= QuestFinaleRules.HOME_GAP
end

local scene: any = nil -- Effects/QuestFinale, once it was asked to play

-- (questFinale, issue 4990) Whether the final scene plays or is about to: reward popups wait for its end. Away from the
-- spa it can be long in coming, so nothing waits for it there.
local function finaleNear(): boolean
	if scene ~= nil and scene.isPlaying() then
		return true
	end
	return player:GetAttribute(QuestFinaleRules.ATTRIBUTE) == true and atHome()
end

-- (questFinale, issue 4761) One look for the final scene; true when it began. No work while none is due.
function MainQuestPayController.finale(): boolean
	if player:GetAttribute(QuestFinaleRules.ATTRIBUTE) ~= true then
		freeSince = nil
		return false
	end
	local Effects = (Client :: Instance):WaitForChild("Effects")
	local BuildMoment = require(Effects:WaitForChild("BuildMoment")) :: any
	local BuildScene = require(Effects:WaitForChild("BuildScene")) :: any
	local camera = Workspace.CurrentCamera
	local now = os.clock()
	freeSince = QuestFinaleRules.track(freeSince, {
		loading = LoadingScreen.up(),
		menu = UI.busy() or UI.popShown(),
		quest = UI.questPaid(),
		washing = UI.washing()
			or (scrub ~= nil and HireSpotRules.washing(scrub.stage(), scrub.leaving()))
			or (recap ~= nil and recap.coming()),
		carrying = player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS,
		scene = BuildScene.busy()
			or BuildMoment.busy()
			or camera == nil
			or camera.CameraType ~= Enum.CameraType.Custom,
		away = not atHome(),
	}, now)
	if not QuestFinaleRules.ready(freeSince, now) then
		return false
	end
	freeSince = nil
	scene = require(Effects:WaitForChild("QuestFinale")) :: any
	if not scene.play() then
		return false
	end
	player:SetAttribute(QuestFinaleRules.ATTRIBUTE, nil) -- the server's own answer follows
	Remotes.event(QuestFinaleRules.REMOTE):FireServer()
	return true
end

function MainQuestPayController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	recap = controllers.RecapController
	UI.setFinaleLook(finaleNear)
end

function MainQuestPayController.Start()
	task.spawn(function()
		while true do
			task.wait(if UI.questPaid() then PAID_SECONDS else CHECK_SECONDS)
			MainQuestPayController.check()
			MainQuestPayController.finale()
		end
	end)
end

return MainQuestPayController
