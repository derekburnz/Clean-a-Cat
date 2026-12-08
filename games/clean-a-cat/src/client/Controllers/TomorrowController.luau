--!strict
-- TomorrowController: when the come back tomorrow card shows (UI/TomorrowCard; ReturnGiftRules, switch returnGift
-- with pets, issue 2055). Once, in the first session (Visits 1), after ReturnGiftRules.CARD_AT seconds of play:
-- with the ask line on (askQueue) the card waits its turn there like every other ask, so it shows only on a free
-- screen (no wash or its calm after, no window, no cat in the tub or the arms, no tutorial step) and never on top of
-- another ask; with the line off it waits for the same free screen itself. It hides by itself after CARD_SECONDS,
-- on a tap, when a window opens, when a wash starts or when the switch goes off. Nothing is sent to the server but
-- the ask line's own ask_shown and ask_answered reports; nothing is given here (ReturnGiftService gives the crate).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ReturnGiftRules = require(Shared:WaitForChild("ReturnGiftRules"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))

local TomorrowCard = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("TomorrowCard"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local WashView = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("WashView"))

local CHECK_SECONDS = 1
local SETTLE_SECONDS = 1.5 -- with the ask line off: the screen stays free this long first (AskController's)
local ID = ReturnGiftRules.ASK_ID

local TomorrowController = {}

type Stage = "wait" | "queued" | "up" | "done"

local player = Players.LocalPlayer
local ask: any = nil
local started = os.clock()
local stage: Stage = "wait"
local freeSince = -math.huge

local function on(): boolean
	return LiveFlags.isOn(ReturnGiftRules.FLAG) and LiveFlags.isOn(CrateRules.FLAG)
end

local function lineOn(): boolean
	return ask ~= nil and ask.on()
end

local function close()
	if stage ~= "up" then
		return
	end
	stage = "done"
	TomorrowCard.hide()
	if lineOn() then
		ask.done(ID, "closed")
	end
end

local function show()
	if stage == "up" or stage == "done" then
		return
	end
	if not on() then
		stage = "wait"
		if lineOn() then
			ask.done(ID, "closed")
		end
		return
	end
	stage = "up"
	local pics = ReturnGiftRules.cardPics(
		LiveFlags.isOn,
		player:GetAttribute(CheckinRules.READY_ATTRIBUTE),
		player:GetAttribute(CheckinRules.DAYS_ATTRIBUTE),
		player:GetAttribute(CheckinRules.WEEK_ATTRIBUTE)
	)
	TomorrowCard.show(player:WaitForChild("PlayerGui"), pics, close)
	task.delay(ReturnGiftRules.CARD_SECONDS, close)
end

-- With the ask line off: the same free screen test, held SETTLE_SECONDS.
local function freeLong(): boolean
	if ask == nil or not ask.free() or WashView.active() then
		freeSince = -math.huge
		return false
	end
	local now = os.clock()
	if freeSince == -math.huge then
		freeSince = now
	end
	return now - freeSince >= SETTLE_SECONDS
end

local function step()
	local visits = player:GetAttribute(StarterRules.VISITS_ATTRIBUTE)
	if stage == "wait" then
		if type(visits) == "number" and visits > 1 then
			stage = "done" -- not the first session: never this visit
			return
		end
		if not ReturnGiftRules.cardDue(on(), visits, os.clock() - started) then
			return
		end
		if lineOn() then
			if ask.want(ID, show, close) then
				stage = "queued"
			end
		elseif freeLong() then
			show()
		end
	elseif stage == "queued" then
		if not on() then
			ask.drop(ID)
			stage = "wait"
		elseif not lineOn() then
			stage = "wait" -- the line was emptied: wait for a free screen without it
		end
	elseif stage == "up" then
		if not on() or WashView.active() or UI.anyWindowOpen() then
			close()
		end
	end
end

function TomorrowController.Init(controllers: { [string]: any })
	ask = controllers.AskController
end

function TomorrowController.Start()
	started = os.clock()
	while stage ~= "done" do
		task.wait(CHECK_SECONDS)
		step()
	end
end

return TomorrowController
