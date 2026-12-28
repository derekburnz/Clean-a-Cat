--!strict
-- CheckinController: the check in card (UI/CheckinCard, issue 517), behind the switch checkinCard. It draws the card
-- from the Player attributes CheckinService keeps (CheckinReady, the day waiting or nil; CheckinDays, the days taken)
-- and sends RequestCheckin when Claim is pressed; the server checks the day and gives the gift once.
--
-- The card opens by itself once for each day that comes ready (the first at about 3:45 of play, then the first join
-- of each new day played), and only between washes (Design-Agent): never while a cat is in the tub or in the
-- player's arms, while the opening runs, or while a window, the recap card, the dim step or a Suds bubble is up, and
-- only after the screen has been free for SETTLE_SECONDS. Closed with its X, it waits on the HUD's Gifts button.
-- The good crate's chance button opens the crate window, and the card comes back when that closes (not after Open
-- crate there, so the reveal plays clear).
-- With askQueue on (issue 522), the card's own opening goes through AskController instead: it waits its turn in the
-- one ask queue (a minute from any other ask) and the queue's screen free test, and with the switch off the old
-- path above runs as before.
-- With checkinTap on (issue 1604) the card never opens by itself, by either path: the red "!" on its button
-- (MoreArrowController) says a day is waiting and a tap opens it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CheckinViewRules = require(Shared:WaitForChild("CheckinViewRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))

local FloorTrail = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local CHECK_SECONDS = 1
local SETTLE_SECONDS = 1.5 -- the screen stays free this long before the card opens by itself
local CLAIM_WAIT = 5 -- (dailyCards) seconds the card's own Claimed stands before the server's state is drawn again
local WINDOW = "Checkin"
local ASK = "checkin" -- AskRules id

local CheckinController = {}

local player = Players.LocalPlayer
local scrub: any = nil
local crates: any = nil
local ask: any = nil
local openedFor: number? = nil -- the day the card already opened by itself for, this session
local freeSince = -math.huge
local selfOpened = false -- (doneBusy) the card showing now opened by itself, not from the player's button

local function on(): boolean
	return LiveFlags.isOn(CheckinRules.FLAG)
end

local function state(): (number?, number)
	return CheckinViewRules.read(
		player:GetAttribute(CheckinRules.READY_ATTRIBUTE),
		player:GetAttribute(CheckinRules.DAYS_ATTRIBUTE)
	)
end

local function chancesOn(): boolean
	return crates ~= nil and LiveFlags.isOn(CrateViewRules.FLAG) and LiveFlags.isOn(CrateRules.FLAG)
end

local function refresh()
	local ready, days = state()
	UI.setCheckin(ready, days, chancesOn())
end

-- True from a cat landing in the tub until it leaves after the photo (the same reading as BubbleController's).
local function catInTub(): boolean
	local stage = if scrub then scrub.stage() else nil
	if stage == "done" then
		-- (switch doneBusy, issue 1210) a washed cat still in the tub is busy too, until it has sat a while
		return scrub ~= nil
			and (scrub.leaving() or (LiveFlags.isOn("doneBusy") and scrub.doneWaiting()))
	end
	return stage ~= nil and stage ~= "waiting"
end

local function free(): boolean
	return not (
		UI.busy()
		or UI.bubbleShown()
		or catInTub()
		or player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS
		-- (doneBusy, issues 1210 and 1217) a customer just arrived at the door with their cat is a step under way, for
		-- its first 15 s
		or (LiveFlags.isOn("doneBusy") and scrub ~= nil and scrub.doorWaiting())
		-- (guideHold, issue 1280) the gold guide is up: the card must not cover its arrow
		or (LiveFlags.isOn("guideHold") and FloorTrail.isShown())
		or player:GetAttribute(SudsRules.BOX_ATTRIBUTE) == true
		or SudsRules.cleanStage(player:GetAttribute(SudsRules.ATTRIBUTE)) == SudsRules.BOX
	)
end

-- The card's turn in the ask queue (askQueue on).
local function showAsked()
	local ready = state()
	if not on() or ready == nil then
		ask.done(ASK, "closed")
		return
	end
	openedFor = ready
	refresh()
	UI.open(WINDOW)
	selfOpened = true
	UI.onceClosed(WINDOW, function()
		selfOpened = false
		ask.done(ASK, "closed")
	end)
end

local function tick()
	if not on() then
		freeSince = -math.huge
		if ask and ask.on() then
			ask.drop(ASK)
		end
		return
	end
	local ready = state()
	-- (switch checkinTap, issue 1604) the card never opens by itself: its button's "!" says a day is waiting
	if not CheckinViewRules.opensItself(LiveFlags.isOn(CheckinViewRules.TAP_FLAG)) then
		freeSince = -math.huge
		if ask and ask.on() then
			ask.drop(ASK)
		end
		return
	end
	if ask and ask.on() then
		freeSince = -math.huge
		if ready == nil or ready == openedFor then
			ask.drop(ASK)
		else
			ask.want(ASK, showAsked)
		end
		return
	end
	if ready == nil or ready == openedFor then
		return
	end
	if not free() then
		freeSince = -math.huge
		return
	end
	local now = os.clock()
	if freeSince == -math.huge then
		freeSince = now
	end
	if now - freeSince >= SETTLE_SECONDS then
		openedFor = ready
		refresh()
		UI.open(WINDOW)
		selfOpened = true
		UI.onceClosed(WINDOW, function()
			selfOpened = false
		end)
	end
end

function CheckinController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	crates = controllers.CrateWindowController
	ask = controllers.AskController
end

function CheckinController.Start()
	UI.onCheckinClaim(function()
		if on() and state() ~= nil then
			Remotes.event("RequestCheckin"):FireServer()
			if LiveFlags.isOn(CheckinViewRules.CARDS_FLAG) then
				-- the card says Claimed from the tap on; the server's own state again, in case it said no
				task.delay(CLAIM_WAIT, refresh)
			end
		end
	end)
	UI.onCheckinChances(function(kind: string)
		local held = player:GetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind)
		if crates and chancesOn() and crates.show(kind) then
			UI.onceClosed("Crate", function()
				-- back to the card after a look at the chances; not after Open crate, so the reveal plays clear
				local opened = player:GetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind)
					~= held
				if on() and not opened and not UI.busy() then
					refresh()
					UI.open(WINDOW)
				end
			end)
		end
	end)
	-- (doneBusy, issue 1210, Sync on 0997dbd) a card that opened by itself steps aside when the player takes a cat, so
	-- it never covers the tub prompt with the cat in their arms; it comes back once the screen is free again
	local function stepAside()
		if selfOpened and LiveFlags.isOn("doneBusy") and UI.isOpen(WINDOW) then
			openedFor = nil
			freeSince = -math.huge
			UI.close(WINDOW)
		end
	end
	player:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(function()
		if player:GetAttribute(CarryRules.ATTRIBUTE) ~= nil then
			stepAside()
		end
	end)
	-- a cat landing in the tub (catInTub reads true) does the same
	if scrub then
		scrub.stageChanged:Connect(function()
			if catInTub() then
				stepAside()
			end
		end)
	end
	player:GetAttributeChangedSignal(CheckinRules.READY_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(CheckinRules.DAYS_ATTRIBUTE):Connect(refresh)
	for _, name in { CheckinRules.FLAG, CrateViewRules.FLAG, CrateRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. name)
			:Connect(refresh)
	end
	refresh()
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			tick()
		end
	end)
end

return CheckinController
