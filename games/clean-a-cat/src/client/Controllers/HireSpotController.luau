--!strict
-- HireSpotController (switch hireSpot, issues 4708 and 4709): reads the facts HireSpotRules asks for five times a second
-- and shows or hides the lit Helpers button (UI/HireSpot). A window that opens and a cat picked up take it away in the
-- same frame. (switch questLead, issue 5112) Main Quests 3 to 5 light the HUD button their arrow is on the same way.
-- (switch hireAgain, issue 5187) After Helpers was closed without hiring Jo, one more wash brings the light back.
-- It opens nothing and presses nothing for the player. With the switch off: no work and no light.
--   HireSpotController.ahead()       (groupGiftClear, issue 4981) the light is still to come this visit, or shows now
--   HireSpotController.onAhead(fn)   fn() when that changed
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local HireSpotRules = require(Shared:WaitForChild("HireSpotRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestLeadRules = require(Shared:WaitForChild("QuestLeadRules"))

local Client = script.Parent.Parent
local Arrow = require(Client:WaitForChild("UI"):WaitForChild("GuideArrow"))
local Hints = require(Client:WaitForChild("UI"):WaitForChild("Hints"))
local HireSpot = require(Client:WaitForChild("UI"):WaitForChild("HireSpot"))
local LoadingScreen = require(Client:WaitForChild("UI"):WaitForChild("LoadingScreen"))
local UI = require(Client:WaitForChild("UI"))

local HireSpotController = {}

local CHECK_SECONDS = 0.2

local player = Players.LocalPlayer
local scrub: any = nil -- ScrubController: a wash step under way
local opened = false -- the lit button's window was opened since the quest came up
local at: string? = nil -- the quest `opened` is about
local last: GuiObject? = nil -- (questLead) the HUD button its arrow was last on
local since: number? = nil
local wasAhead = false
local aheadListeners: { () -> () } = {}

local wire: () -> () -- defined below

local function stepId(): string?
	local step = GuideRules.stepNow(player:GetAttribute(GuideRules.AT_ATTRIBUTE), LiveFlags.isOn)
	return if step then step.id else nil
end

local function ready(): boolean
	return player:GetAttribute(GuideRules.READY_ATTRIBUTE) == true
end

-- Read fresh, not kept from the last look: the group offer comes due in the moment this quest comes up.
function HireSpotController.ahead(): boolean
	return HireSpotRules.ahead(
		LiveFlags.isOn(HireSpotRules.FLAG),
		stepId(),
		ready(),
		opened,
		Hints.shown()
	)
end

function HireSpotController.onAhead(fn: () -> ())
	table.insert(aheadListeners, fn)
end

-- The facts HireSpotRules asks for that are not about the quest
local function calm(on: boolean, id: string?): HireSpotRules.Facts
	return {
		on = on,
		step = id,
		ready = ready(),
		opened = opened,
		pointed = false,
		hints = Hints.shown(),
		carrying = player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS,
		washing = UI.washing()
			or (scrub ~= nil and HireSpotRules.washing(scrub.stage(), scrub.leaving())),
		busy = UI.busy() or UI.bubbleShown() or LoadingScreen.up(),
	}
end

-- (arrowRing) No light now: the ring alone on a button the arrow has no place beside, else nothing.
local function ringOrHide(facts: HireSpotRules.Facts)
	local button = Arrow.ringed()
	if button and HireSpotRules.rings(facts, since ~= nil) then
		HireSpot.show(button, true)
	else
		HireSpot.hide()
	end
end

local function look()
	local on = LiveFlags.isOn(HireSpotRules.FLAG)
	if not on and not HireSpot.isShown() then
		since = nil
		return -- switch off: no work
	end
	wire()
	local id = stepId()
	local leads = QuestLeadRules.leads(id, ready(), LiveFlags.isOn)
	if id ~= at then
		at, opened, since, last = id, false, nil, nil
	end
	local facts = calm(on, id)
	if id ~= HireSpotRules.STEP and not leads then
		since = nil
		ringOrHide(facts)
		return
	end
	local button: GuiObject? = UI.sideButton(HireSpotRules.WINDOW)
	if leads then
		button = if UI.anyWindowOpen() then nil else Arrow.pointed()
		last = button or last
	end
	if opened and HireSpotRules.forgets(id, facts.washing, LiveFlags.isOn) then
		opened = false -- (hireAgain) the light is back once this wash is over
	end
	facts.leads = leads
	facts.opened = opened
	facts.pointed = button ~= nil and Arrow.pointed() == button
	local now = os.clock()
	since = HireSpotRules.track(since, HireSpotRules.due(facts), now)
	if button and HireSpotRules.shows(since, now) then
		HireSpot.show(button, leads and opened)
	else
		ringOrHide(facts)
	end
end

-- One look; Start runs it five times a second, the UI gate's scene by hand.
function HireSpotController.check()
	look()
	local ahead = HireSpotController.ahead()
	if ahead ~= wasAhead then
		wasAhead = ahead
		for _, fn in aheadListeners do
			fn()
		end
	end
end

-- What takes it away in the same frame. Once only, from the first look with the switch on.
local wired = false
function wire()
	if wired then
		return
	end
	wired = true
	UI.onOpened(function(name: string)
		if at == HireSpotRules.STEP then
			opened = opened or name == HireSpotRules.WINDOW
		elseif last ~= nil and UI.sideButton(name) == last then
			opened = true
		end
	end)
	local function lookNow()
		if HireSpot.isShown() then
			HireSpotController.check()
		end
	end
	UI.onWindowsChanged(lookNow)
	player:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(lookNow)
	player:GetAttributeChangedSignal(GuideRules.AT_ATTRIBUTE):Connect(lookNow)
	player:GetAttributeChangedSignal(GuideRules.READY_ATTRIBUTE):Connect(lookNow)
end

function HireSpotController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
end

function HireSpotController.Start()
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			HireSpotController.check()
		end
	end)
end

return HireSpotController
