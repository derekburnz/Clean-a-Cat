--!strict
-- TomorrowController: when the come back tomorrow card shows (UI/TomorrowCard; ReturnGiftRules, switch returnGift
-- with pets, issue 2055). Once, in the first session (Visits 1), after ReturnGiftRules.CARD_AT seconds of play:
-- with the ask line on (askQueue) the card waits its turn there like every other ask, so it shows only on a free
-- screen (no wash or its calm after, no window, no cat in the tub or the arms, no tutorial step) and never on top of
-- another ask; with the line off it waits for the same free screen itself. It hides by itself after CARD_SECONDS,
-- on a tap, when a window opens, when a wash starts or when the switch goes off. Nothing is sent to the server but
-- the ask line's own ask_shown and ask_answered reports; nothing is given here (ReturnGiftService gives the crate).
--
-- (switch tomorrowSoon with askQueue, issue 5298) The card comes from the end of the tutorial on, once a customer's wash is
-- paid. It takes the first free screen (as every ask: standing still, no wash, window or cat in the arms) in which no
-- quest points at anything: no arrow, light, floor line or Take button. The player may walk on with it up; it goes the
-- moment a step comes, and if that was too soon to read it comes again a later time.
--
-- (switch tomorrowRecap, issue 5316) From the end of the tutorial on, the first customer's result card itself shows the same
-- picture (UI/Recap), and then this card does not come: the promise is made once.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ReturnGiftRules = require(Shared:WaitForChild("ReturnGiftRules"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))

local Client = script.Parent.Parent
local FloorTrail = require(Client:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local GuideArrow = require(Client:WaitForChild("UI"):WaitForChild("GuideArrow"))
local HireSpot = require(Client:WaitForChild("UI"):WaitForChild("HireSpot"))
local TakeButton = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("TakeButton"))
local TomorrowCard = require(Client:WaitForChild("UI"):WaitForChild("TomorrowCard"))
local UI = require(Client:WaitForChild("UI"))
local WashView = require(Client:WaitForChild("Spa"):WaitForChild("WashView"))

local CHECK_SECONDS = 1
local SOON_CHECK_SECONDS = 0.25 -- (tomorrowSoon) a moment between two washes is short
local SETTLE_SECONDS = 1.5 -- with the ask line off, and for tomorrowSoon: the screen stays free this long first (AskController's)
local ID = ReturnGiftRules.ASK_ID

local TomorrowController = {}

type Stage = "wait" | "queued" | "up" | "done"

local player = Players.LocalPlayer
local ask: any = nil
local started = os.clock()
local stage: Stage = "wait"
local freeSince = -math.huge
local recap: any = nil
local paid = false -- (tomorrowSoon) a customer's result card closed: their wash is paid
local upAt = 0
local seconds = 0 -- (tomorrowSoon) how long the card has been up, all its times added

local function on(): boolean
	return LiveFlags.isOn(ReturnGiftRules.FLAG) and LiveFlags.isOn(CrateRules.FLAG)
end

local function lineOn(): boolean
	return ask ~= nil and ask.on()
end

local function soon(): boolean
	return LiveFlags.isOn(ReturnGiftRules.SOON_FLAG) and lineOn()
end

-- (tomorrowSoon) No step of the game for the card to cover: it may stay up.
local function clear(): boolean
	if not ask.between() or player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS then
		return false
	end
	if HireSpot.isShown() or GuideArrow.isShown() or FloorTrail.isShown() or TakeButton.shown() then
		return false
	end
	return true
end

local function close()
	if stage ~= "up" then
		return
	end
	seconds += os.clock() - upAt
	stage = if soon() and seconds < ReturnGiftRules.READ_SECONDS then "wait" else "done"
	TomorrowCard.hide()
	if lineOn() then
		ask.done(ID, "closed")
	end
end

local function bigPic(): ReturnGiftRules.Pic?
	return ReturnGiftRules.bigPic(
		LiveFlags.isOn,
		player:GetAttribute(CheckinRules.DAYS_ATTRIBUTE),
		player:GetAttribute(CheckinRules.WEEK_ATTRIBUTE)
	)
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
	upAt = os.clock()
	local big = if soon() then bigPic() else nil
	if big then
		TomorrowCard.showBig(player:WaitForChild("PlayerGui"), big, function()
			seconds = math.huge -- tapped away: seen
			close()
		end)
		task.delay(ReturnGiftRules.CARD_SECONDS, close)
		return
	end
	local pics = ReturnGiftRules.cardPics(
		LiveFlags.isOn,
		player:GetAttribute(CheckinRules.READY_ATTRIBUTE),
		player:GetAttribute(CheckinRules.DAYS_ATTRIBUTE),
		player:GetAttribute(CheckinRules.WEEK_ATTRIBUTE)
	)
	TomorrowCard.show(player:WaitForChild("PlayerGui"), pics, close)
	task.delay(ReturnGiftRules.CARD_SECONDS, close)
end

-- (tomorrowRecap) Tomorrow's gift for the result card that opens now: a customer's, so a paid wash.
local function recapGift(): ReturnGiftRules.Pic?
	local due = (stage == "wait" or stage == "queued")
		and ReturnGiftRules.soonDue(
			LiveFlags.isOn(ReturnGiftRules.RECAP_FLAG),
			player:GetAttribute(StarterRules.VISITS_ATTRIBUTE),
			os.clock() - started,
			true
		)
	return if due then bigPic() else nil
end

local function recapSeen()
	if stage == "queued" and lineOn() then
		ask.drop(ID)
	end
	stage = "done"
end

-- With the ask line off, and for tomorrowSoon: the same free screen test, held SETTLE_SECONDS.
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
		if soon() then
			if
				ReturnGiftRules.soonDue(on(), visits, os.clock() - started, paid)
				and freeLong()
				and clear()
				and ask.takeNow(ID)
			then
				show()
			end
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
		if not on() or WashView.active() or UI.anyWindowOpen() or (soon() and not clear()) then
			close()
		end
	end
end

function TomorrowController.Init(controllers: { [string]: any })
	ask = controllers.AskController
	recap = controllers.RecapController
end

function TomorrowController.Start()
	started = os.clock()
	UI.setRecapGift(recapGift, recapSeen)
	recap.closed:Connect(function(mascot: boolean)
		paid = paid or not mascot
	end)
	while stage ~= "done" do
		task.wait(if soon() then SOON_CHECK_SECONDS else CHECK_SECONDS)
		step()
	end
end

return TomorrowController
