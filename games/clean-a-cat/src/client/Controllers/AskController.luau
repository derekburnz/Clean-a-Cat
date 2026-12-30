--!strict
-- AskController: the first session's ask queue on the client (AskRules, issue 522), behind the switch askQueue.
-- A feature that wants to ask something outside the wash calls
--
--   AskController.want(id, show, hide?)   puts the ask in the line; `show()` runs when its turn comes
--   AskController.done(id, answer)        the ask was answered ("yes", "no": final for the visit) or "closed"
--   AskController.drop(id)                takes a waiting ask out of the line (its reason went away)
--   AskController.takeNow(id)             true and `id` is up now if nothing is up and the gap is over (the caller
--                                         has checked its own screen); else false and it must wait its turn
--   AskController.between()               true between two washes, also while the player walks on (for takeNow)
--   AskController.skip(id)                `id` came up with nothing to show after all: no gap starts
--   AskController.on()                    true while askQueue is on; with it off, call your old path instead
--
-- The screen counts as free (the one test for every ask, lifted from CheckinController) when no window, recap card
-- or strip, dim step or Suds bubble is up, no cat is in the tub or in the player's arms, and the opening is not
-- running; it must stay free SETTLE_SECONDS before an ask shows. One ask at a time, a minute apart, never dropped
-- (AskRules). With the switch turned off, the ask up now is hidden (its `hide`) and the line is emptied, so every
-- feature goes back to its own path at once.
--
-- (switch popupHold, issue 2064: pop-ups kept covering washes) The hold in PopupHoldRules on top: the screen is not
-- free while the close-up wash view is up (WashView), for a calm moment after it, or while the big reward popup is up
-- and a moment after (an ask's bubble up when a wash starts stays hidden through that calm too: UI.setWashFocus); and
-- in the first session no ask that opens a menu by itself is wanted.
--   AskController.held()                  true while nothing may pop (for the visitor's arrival, the helper's coins)
--   AskController.washHeld()              true while a wash is on screen or just ended
--
-- (switch popsWait, issue 3193) The screen is not free during a Next cat fetch or its walk either, and this controller
-- gives UI the carry's part of what keeps a reward popup waiting (UI.setPopLook, PopsWaitRules).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AskRules = require(Shared:WaitForChild("AskRules"))
local CalmRules = require(Shared:WaitForChild("CalmRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PopsWaitRules = require(Shared:WaitForChild("PopsWaitRules"))
local PopupHoldRules = require(Shared:WaitForChild("PopupHoldRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))

local AutoWalk = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("AutoWalk"))
local FloorTrail = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local WashView = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("WashView"))

local CHECK_SECONDS = 0.5
local SETTLE_SECONDS = 1.5 -- the screen stays free this long before an ask shows

local AskController = {}

type Entry = { show: () -> (), hide: (() -> ())? }

local player = Players.LocalPlayer
local scrub: any = nil
local carry: any = nil -- CarryController (popsWait: a Next cat fetch under way)
local queue = AskRules.new()
local entries: { [string]: Entry } = {}
local freeSince = -math.huge
local hold = PopupHoldRules.new()

local function holdOn(): boolean
	return LiveFlags.isOn(PopupHoldRules.FLAG)
end

-- (popupHold) Reads the screen into the hold.
local function look()
	PopupHoldRules.see(hold, os.clock(), WashView.active(), UI.popShown())
end

-- (popupHold) True while nothing may pop: a wash on screen or just ended, or the reward popup up or just closed.
function AskController.held(): boolean
	if not holdOn() then
		return false
	end
	look()
	return PopupHoldRules.held(hold, os.clock())
end

-- (popupHold) True while a wash is on screen or just ended.
function AskController.washHeld(): boolean
	if not holdOn() then
		return false
	end
	look()
	return PopupHoldRules.washHeld(hold, os.clock())
end

function AskController.on(): boolean
	return LiveFlags.isOn(AskRules.FLAG)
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

-- (switch calmStart, issue 1604) True while the player's character walks: a card that opens by itself waits until
-- they stand still.
local function walking(): boolean
	if not LiveFlags.isOn(CalmRules.FLAG) then
		return false
	end
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return CalmRules.walking(if humanoid then humanoid.MoveDirection.Magnitude else nil)
end

-- The one "screen free" test: no wash, no recap, no window, no dim step or bubble, no cat held, no opening.
function AskController.free(): boolean
	return not (
		UI.busy()
		or walking()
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
		or AskController.held()
		-- (popsWait, issue 3193) nor during a Next cat fetch or its walk
		or not PopsWaitRules.askFree(
			carry ~= nil and carry.fetchPending(),
			AutoWalk.walking(),
			LiveFlags.isOn(PopsWaitRules.FLAG)
		)
	)
end

-- (tipsOffer, issue 5194) The looser test for a small card that covers nothing: between two washes, also while the player
-- walks or carries the next cat. free() never came true for a player who washes cat after cat.
function AskController.between(): boolean
	return not (
		UI.busy()
		or UI.bubbleShown()
		or catInTub()
		or player:GetAttribute(SudsRules.BOX_ATTRIBUTE) == true
		or AskController.held()
	)
end

function AskController.want(id: string, show: () -> (), hide: (() -> ())?): boolean
	if not AskController.on() then
		return false
	end
	-- (popupHold) no menu opens by itself in the first session
	if
		holdOn()
		and not PopupHoldRules.mayAsk(id, player:GetAttribute(StarterRules.VISITS_ATTRIBUTE))
	then
		return false
	end
	if not AskRules.want(queue, id, os.clock()) then
		return false
	end
	entries[id] = { show = show, hide = hide }
	return true
end

-- For the ask_shown and ask_answered events (issue 530): the server checks the id and logs it.
local function report(id: string, answer: AskRules.Answer?)
	if AskRules.QUIET[id] then
		return
	end
	Remotes.event("ReportAsk"):FireServer(id, answer)
end

function AskController.done(id: string, answer: AskRules.Answer)
	if queue.shown == id then
		report(id, answer)
	end
	AskRules.done(queue, id, answer, os.clock())
	if queue.shown ~= id and queue.waiting[id] == nil then
		entries[id] = nil
	end
end

function AskController.drop(id: string)
	AskRules.drop(queue, id)
	if queue.shown ~= id then
		entries[id] = nil
	end
end

function AskController.takeNow(id: string): boolean
	if not AskController.on() then
		return false
	end
	if AskController.held() then
		return false
	end
	local taken = AskRules.takeNow(queue, id, os.clock(), LiveFlags.isOn(AskRules.CALM_FLAG))
	if taken then
		report(id, nil)
	end
	return taken
end

function AskController.skip(id: string)
	AskRules.skip(queue, id)
	if queue.waiting[id] == nil then
		entries[id] = nil
	end
end

-- The ask up now, or nil.
function AskController.shown(): string?
	return queue.shown
end

local function clear()
	local up = queue.shown
	local entry = if up then entries[up] else nil
	local refused = queue.refused
	queue = AskRules.new()
	queue.refused = refused -- a no stays a no for the visit
	entries = {}
	freeSince = -math.huge
	if entry and entry.hide then
		task.spawn(entry.hide)
	end
end

local function tick()
	if not AskController.on() then
		return
	end
	local now = os.clock()
	if AskRules.stale(queue, now) then
		local up = queue.shown :: string
		AskRules.done(queue, up, "closed", now)
		entries[up] = nil
	end
	if queue.shown ~= nil or next(queue.waiting) == nil then
		freeSince = -math.huge
		return
	end
	if not AskController.free() then
		freeSince = -math.huge
		return
	end
	if freeSince == -math.huge then
		freeSince = now
	end
	if now - freeSince < SETTLE_SECONDS then
		return
	end
	local id = AskRules.pick(queue, now, true, LiveFlags.isOn(AskRules.CALM_FLAG))
	if id == nil then
		return
	end
	freeSince = -math.huge
	local entry = entries[id]
	if AskRules.QUIET[id] then
		entries[id] = nil
	end
	if not AskRules.QUIET[id] then
		report(id, nil)
	end
	if entry then
		local show = entry.show
		local ok, err: any = pcall(function()
			show()
		end)
		if not ok then
			warn(`AskController: {id} failed to show: {err}`)
			AskController.done(id, "closed")
		end
	else
		AskController.done(id, "closed")
	end
end

function AskController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	carry = controllers.CarryController
end

function AskController.Start()
	-- (popsWait, issue 3193) the carry's part of what keeps a reward popup waiting; UI reads it only with the switch
	-- on and a popup due
	UI.setPopLook(function(): (boolean, boolean, boolean, boolean)
		return catInTub() or (scrub ~= nil and scrub.doneWaiting() == true),
			player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS,
			carry ~= nil and carry.fetchPending() == true,
			AutoWalk.walking()
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. AskRules.FLAG)
		:Connect(function()
			if not AskController.on() then
				clear()
			end
		end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			tick()
		end
	end)
end

return AskController
