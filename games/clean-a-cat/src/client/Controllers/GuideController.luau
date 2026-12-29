--!strict
-- Switch guideQuest (issue 1581, Design-Agent's half): feeds the side panel the guide quest's current step. The server
-- (GuideService) counts, pays and moves on; it sets the Player attributes GuideRules.AT_ATTRIBUTE and COUNT_ATTRIBUTE,
-- and this turns them into the panel's line (GuideViewRules.line).
--
-- Switch guideClaim (issue 1895): the panel's Claim asks the server for the done step's coins (GuideRules.CLAIM_REMOTE,
-- no arguments; the server checks everything). Switch guideGo (issue 1894): the panel's Go opens the window where the
-- step is done when its HUD button is on screen, else the floor arrow points at the place for GO_SECONDS. Go only
-- shows the way: it buys nothing and moves nobody.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local ArrowHoldRules = require(Shared:WaitForChild("ArrowHoldRules"))
local BuildArrowRules = require(Shared:WaitForChild("BuildArrowRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local CrateGoalRules = require(Shared:WaitForChild("CrateGoalRules"))
local DoneCloseRules = require(Shared:WaitForChild("DoneCloseRules"))
local FloorTrail = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local GoAffordRules = require(Shared:WaitForChild("GoAffordRules"))
local GoCatRules = require(Shared:WaitForChild("GoCatRules"))
local GoGoneRules = require(Shared:WaitForChild("GoGoneRules"))
local GoTubRules = require(Shared:WaitForChild("GoTubRules"))
local GoalVarietyRules = require(Shared:WaitForChild("GoalVarietyRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
local HireLeadRules = require(Shared:WaitForChild("HireLeadRules"))
local JoinQuiet = require(Shared:WaitForChild("JoinQuiet"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MudGoalRules = require(Shared:WaitForChild("MudGoalRules"))
local QuestArrowRules = require(Shared:WaitForChild("QuestArrowRules"))
local QueueViewRules = require(Shared:WaitForChild("QueueViewRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ShampooGoalRules = require(Shared:WaitForChild("ShampooGoalRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))
local Client = script.Parent.Parent
local Guide = {
	-- (switch goArrow, issue 2640) the yellow arrow, and the windows whose buttons it points at
	Arrow = require(Client:WaitForChild("UI"):WaitForChild("GuideArrow")),
	Build = require(Client:WaitForChild("UI"):WaitForChild("BuildWindow")),
	Do = require(Client:WaitForChild("UI"):WaitForChild("GoalDo")), -- (arrowGate)
	-- (switch giftLead, issue 4726) the play gift quest leads by itself to Claim in this window
	Gifts = require(Client:WaitForChild("UI"):WaitForChild("PlayGiftLadder")),
	GiftRules = require(Shared:WaitForChild("GiftLeadRules")),
	Pets = require(Client:WaitForChild("UI"):WaitForChild("PetsWindow")),
	Tabs = require(Client:WaitForChild("UI"):WaitForChild("WindowTabs")), -- (tabArrow) the tab a window without a HUD button is
	-- (switch shelfPages, issue 4290) the Crates window, and when a crate goal's arrow leads through it
	Shelf = require(Client:WaitForChild("UI"):WaitForChild("CrateShelf")),
	ShelfRules = require(Shared:WaitForChild("ShelfPageRules")),
	Market = require(Shared:WaitForChild("MarketLeadRules")), -- (marketLead, issue 4950)
	QuestLead = require(Shared:WaitForChild("QuestLeadRules")), -- (questLead, questLeadLate) quests 3 to 10
	Hints = require(Client:WaitForChild("UI"):WaitForChild("Hints")),
	Spot = require(Client:WaitForChild("UI"):WaitForChild("HireSpot")), -- (questLead) the light on their HUD button
	SpotRules = require(Shared:WaitForChild("HireSpotRules")),
}

local GuideController = {}

local scrub: any = nil -- ScrubController: a wash under way (questLeadLate)
local walkUp: any = nil -- WalkUpController: where a town stand opens (questLeadLate)
local carry: any = nil -- CarryController, for the cats on the counter (goRealCat)

local player = Players.LocalPlayer

-- (switch doneClose, issue 3807) A goal done by one tap in a window closes that window, so the card shows it done and
-- the next goal at once. Done is the step waiting for Claim (guideClaim) or the guide moving past it; each step closes
-- once. `seen` is the step last looked at, `closed` the guide place already handled.
local done = { seen = nil :: { at: number, id: string }?, closed = nil :: number? }

-- (switch shampooFirst, issue 4700) The pack was just bought in the open Supplies tab: the tab stays, the arrow goes to
-- Use on the same row, and pressing it closes the tab (useNow). True from the buy until the quest "Use Bubble Shampoo"
-- is guided as after a Go, or the way is left.
local useSoon = false

local function closeDone()
	local at = player:GetAttribute(GuideRules.AT_ATTRIBUTE)
	local before = done.seen
	local now = if type(at) == "number" then GuideRules.stepNow(at, LiveFlags.isOn) else nil
	done.seen = if now and type(at) == "number" then { at = at, id = now.id } else nil
	if not LiveFlags.isOn(DoneCloseRules.FLAG) then
		return
	end
	local window: string? = nil
	local finished: string? = nil
	if now and type(at) == "number" and player:GetAttribute(GuideRules.READY_ATTRIBUTE) == true then
		if done.closed ~= at then
			done.closed = at
			finished = now.id
			local after = GuideRules.stepNow(at + 1, LiveFlags.isOn)
			window = DoneCloseRules.closes(now.id, if after then after.id else nil, LiveFlags.isOn)
		end
	elseif before and type(at) == "number" and at > before.at and done.closed ~= before.at then
		done.closed = before.at
		finished = before.id
		window = DoneCloseRules.closes(before.id, if now then now.id else nil, LiveFlags.isOn)
	end
	if window and UI.isOpen(window) then
		UI.close(window)
	end
	if
		finished == ShampooGoalRules.BUY_STEP
		and ShampooGoalRules.firstOn(LiveFlags.isOn)
		and UI.isOpen(ShampooGoalRules.WINDOW)
	then
		useSoon = true
	end
end

local function refresh()
	closeDone()
	UI.setGuide(GuideViewRules.line(
		player:GetAttribute(GuideRules.AT_ATTRIBUTE),
		player:GetAttribute(GuideRules.COUNT_ATTRIBUTE),
		LiveFlags.isOn(GuideRules.SMALL_FLAG), -- guideSmall: the step's smaller goal and pay (issue 1746)
		player:GetAttribute(GuideRules.READY_ATTRIBUTE),
		LiveFlags.isOn(GuideRules.LEVELS_FLAG), -- toolLevels: "Upgrade the Brush" (issue 2915)
		LiveFlags.isOn(GuideRules.PACE_FLAG), -- goalPace (issue 3368)
		LiveFlags.isOn(GuideRules.WORD_FLAG), -- goalLevelWord (issue 3370)
		LiveFlags.isOn(GuideRules.LOUD_FLAG), -- firstLoud: "Wash 4 cats" first (issue 3684)
		LiveFlags.isOn(GuideRules.END_FLAG), -- goalEnd: no card past the fixed goals (issue 3734)
		LiveFlags.isOn(GuideRules.CRATE_FLAG) -- crateGoal: "Open 1 crate"
	))
end

local BUILDER_SPOT = SpaLayout.BUILDER_SPOT
local LINE_SPOT = "line" -- GuideViewRules' spot for every wash, bow and visitor step: the next cat in line
local trailToken = 0
local goSpot: Vector3? = nil -- (stuckGo) where Go's floor arrow was last put

-- (mudSure, issue 4009) the dirt levels of the line as the server last sent it, front first
local lineDirts: { [number]: number } = {}

-- (mudSure) The counter place of the cat the goal "Wash 2 muddy cats" wants, or nil for any other goal, with the
-- switch off or with no muddy cat waiting: Go then points at the first cat as always.
local function muddyPlace(): number?
	if not LiveFlags.isOn(MudGoalRules.FLAG) then
		return nil
	end
	local step = GuideRules.stepNow(player:GetAttribute(GuideRules.AT_ATTRIBUTE), LiveFlags.isOn)
	if step == nil or step.id ~= GuideRules.DIRTY_STEP then
		return nil
	end
	return MudGoalRules.pick(lineDirts)
end

-- (guideGo) the world place a Go points at, or nil when the spa has no such place yet
local function place(spot: string): Vector3?
	-- (goalVariety, issue 3365) this player's own gift, or a town stand
	if spot == "gift" then
		local at = player:GetAttribute(GoalVarietyRules.GIFT_ATTRIBUTE)
		return if typeof(at) == "Vector3" then at :: Vector3 else nil
	elseif string.sub(spot, 1, #GuideViewRules.STAND_SPOT) == GuideViewRules.STAND_SPOT then
		local station = string.sub(spot, #GuideViewRules.STAND_SPOT + 1)
		local plots = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
		local town = if plots then plots:FindFirstChild(SpaLayout.RING_NAME) else nil
		local stands = if town then town:FindFirstChild(TownPropRules.FOLDER) else nil
		local stand = if stands
			then stands:FindFirstChild(TownPropRules.NAME_PREFIX .. station)
			else nil
		if stand == nil or not stand:IsA("Model") then
			return nil
		end
		-- (questLeadLate) the stand opens on the ring beside it, so the arrow ends there
		local ring: Vector3? = if walkUp and LiveFlags.isOn(Guide.QuestLead.LATE_FLAG)
			then walkUp.ringOf(stand)
			else nil
		return ring or (stand :: Model):GetPivot().Position
	end
	-- (noOldCrateArrow, issue 2492) where the held crate is now; no arrow while it is in the Pets window
	local crateAt = JoinQuiet.crateSpot(LiveFlags.isOn)
	if spot == "crate" and crateAt == nil then
		return nil
	end
	-- (goRealCat, issue 4292) a cat that really sits on the counter, never an empty mat; nil with none to take
	if
		spot == LINE_SPOT
		and carry ~= nil
		and LiveFlags.isOn(GoCatRules.FLAG)
		and LiveFlags.isOn(CounterRules.FLAG)
	then
		return GoCatRules.pick(carry.goCats(), muddyPlace())
	end
	local ok, where = pcall(function(): Vector3
		if spot == "jo" then
			return SpaLayout.spot(WorkerRules.WORKERS.Jo.spot).Position
		elseif spot == "sam" then
			return SpaLayout.spot(WorkerRules.WORKERS.Sam.spot).Position
		elseif spot == "tools" then
			return SpaLayout.spot("Tools").Position
		elseif spot == "builder" then
			return SpaLayout.spot(BUILDER_SPOT).Position
		elseif spot == "crate" then
			return SpaLayout.spot(crateAt :: string).Position
		end
		-- the next cat: the counter window's first place (counterLine), else the head of the line
		-- (goalSlim, issue 2623) with the counter line, the first cat itself on the counter
		if LiveFlags.isOn(CounterRules.FLAG) and LiveFlags.isOn(FloorTrail.SLIM_FLAG) then
			local muddy = muddyPlace()
			local slot = SpaLayout.slotOf(player)
			local at = if muddy and slot
				then SpaLayout.counterSpot(CounterRules.CAT_SPOT_PREFIX, muddy, slot)
				else nil
			return (at or SpaLayout.spot(CounterRules.CAT_SPOT_PREFIX .. "1")).Position
		end
		return SpaLayout.spot(
			if LiveFlags.isOn(CounterRules.FLAG)
				then CounterRules.SPOT_PREFIX .. "1"
				else "SpotQueue1"
		).Position
	end)
	return if ok then where else nil
end

local function attribute(name: string): unknown
	return player:GetAttribute(name)
end

-- Where Go leads for the goal `id`: GuideViewRules.go, or (crateGoal) with no crate held the first town stand that
-- has one and is placed.
local function whereFor(id: string?): GuideViewRules.Go
	local stands = CrateGoalRules.stands(id, attribute, LiveFlags.isOn)
	if stands then
		for _, station in stands do
			local spot = GuideViewRules.STAND_SPOT .. station
			if place(spot) ~= nil then
				return { spot = spot }
			end
		end
	end
	-- (shampooGoal, issue 4167) the shampoo is ready, or there is none to use and too few coins for a pack: the way
	-- is the next cat, not the Supplies tab; (shampooFirst, issue 4700) with too few coins the Supplies tab all the same
	local stage: ShampooGoalRules.Stage? = ShampooGoalRules.stageFor(id, attribute, LiveFlags.isOn)
	if ShampooGoalRules.toCat(stage, LiveFlags.isOn) then
		return { spot = LINE_SPOT }
	end
	return GuideViewRules.go(id)
end

local go: (id: string?, own: boolean?) -> () -- defined below; (shampooGoal) checkGuide leads on to the cat with it

-- (switch goArrow, issue 2640) The goal Go is guiding: its window and button, until the goal is done (the step moves on
-- or waits for Claim) or ARROW_SECONDS pass. With the window open the arrow is on the button inside it; with no window
-- open it is on the HUD button that opens it again (the row lit again, a helper's pet slot picked again).
type Guided = {
	id: string,
	window: string,
	target: GuideViewRules.Target?,
	at: unknown,
	untilAt: number,
	waits: boolean?, -- (goAfford) no arrow now: the player cannot pay for the target yet
}
local guided: Guided? = nil

-- (readyArrow, issue 3356) the button the ready build's arrow is on, nil while that arrow is not up (checkReady)
local readyLit: GuiObject? = nil

-- Takes the goal's arrow away; the ready build's own arrow, up while a goal's waits for coins, stays.
local function dropArrow()
	if readyLit == nil or Guide.Arrow.pointed() ~= readyLit then
		Guide.Arrow.clear("goal")
	end
end

local function endGuide()
	guided = nil
	dropArrow()
end

-- The first TextButton under `root` named `name` whose "Says" starts with `says` (any when nil).
local function findButton(root: Instance, name: string, says: string?): GuiObject?
	for _, item in root:GetDescendants() do
		if item:IsA("GuiButton") and item.Name == name then
			local label = item:GetAttribute("Says")
			if says == nil or (type(label) == "string" and string.sub(label, 1, #says) == says) then
				return item :: GuiObject
			end
		end
	end
	return nil
end

-- The button inside `window` that `target` names, or nil.
local function inside(window: string, target: GuideViewRules.Target?): GuiObject?
	local frame = UI.windowFrame(window)
	if guided and frame and Guide.GiftRules.claims(guided.id, LiveFlags.isOn) then
		return Guide.Gifts.claimButton()
	end
	-- (questTen) "Claim a Daily gift": Claim on today's card, or in the card's foot
	if guided and guided.id == "checkin" and frame and GuideRules.tenOn(LiveFlags.isOn) then
		local claim = findButton(frame, "Claim", "Claim today") or findButton(frame, "Claim")
		return if claim and claim.Visible then claim else nil
	end
	if target == nil or frame == nil then
		return nil
	end
	if target.kind and target.row then
		return Guide.Build.buttonFor(target.kind, target.row)
	elseif target.helper and target.button then
		-- HelpersWindow: one card a helper, named by its id, holding a Hire or Level button
		local rows = frame:FindFirstChild("Rows", true)
		local card = if rows then rows:FindFirstChild(target.helper, true) else nil
		return if card then findButton(card, target.button) else nil
	elseif target.slot then
		-- PetsWindow: with the helper's slot picked, one tap on a pet tile gives it to them
		-- (questLeadLate) with another slot picked that tap goes elsewhere, so their own slot comes first
		local own = if guided and Guide.QuestLead.leads(guided.id, false, LiveFlags.isOn)
			then Guide.Pets.slotSpot(target.slot)
			else nil
		if own then
			return own
		end
		return findButton(frame, "Tap", "Put ")
	elseif target.supply then
		-- (shampooGoal) SupplyWindow: one row an item, named by its id, holding Buy and Use; Buy while none is held,
		-- then Use
		-- (shampooEarly) for the buy goal its Buy alone
		local id = if guided then guided.id else nil
		local name =
			ShampooGoalRules.button(ShampooGoalRules.stageFor(id, attribute, LiveFlags.isOn))
		local row = frame:FindFirstChild(target.supply, true)
		local found: Instance? = if row and name then row:FindFirstChild(name) else nil
		if found and found:IsA("GuiObject") and (found :: GuiObject).Visible then
			return found :: GuiObject
		end
		return nil
	end
	return nil
end

-- Opens `window` on the thing `target` is about (the Build row lit, the helper's slot picked).
local function openOn(window: string, target: GuideViewRules.Target?)
	if target and target.slot then
		Guide.Pets.pickOnOpen(target.slot)
	end
	UI.open(window)
	if target and target.kind and target.row then
		Guide.Build.light(target.kind, target.row)
	end
end

-- (shelfPages, issue 4290) Whether goal `id` is to open a crate the player holds, so the arrow leads to that crate.
local function crateLeads(id: string?): boolean
	return Guide.ShelfRules.leads(
		id,
		player:GetAttribute(GuideRules.READY_ATTRIBUTE),
		attribute,
		LiveFlags.isOn
	)
end

-- (shelfPages) In the Crates window the side arrow toward the held crate, then its Open; in the Pets window the crates
-- row's button.
local function crateSpot(): GuiObject?
	return Guide.Shelf.spot() or Guide.Pets.crateSpot()
end

-- (shampooEarly, issue 4293) Go led to Buy and the pack is bought: with the Supplies tab still open the arrow goes on
-- to the next goal's Use by itself, once that goal is the current one. True from the buy until then.
local bought = false

local function useNext()
	if not bought then
		return
	end
	if not UI.isOpen(ShampooGoalRules.WINDOW) then
		bought = false
		return
	end
	local step = GuideRules.stepNow(player:GetAttribute(GuideRules.AT_ATTRIBUTE), LiveFlags.isOn)
	local id = if step then step.id else nil
	if id == ShampooGoalRules.STEP then
		bought = false
		go(id)
	elseif id ~= ShampooGoalRules.BUY_STEP then
		bought = false
	end
end

-- (switch tabArrow, issue 4377) `window` has no HUD button of its own: it is a tab of another (Supplies in Build). The way
-- back to it is that one's HUD button, then the tab. nil where there is none to show.
local function tabWay(window: string): GuiObject?
	local lead = Guide.Tabs.lead(window)
	if not LiveFlags.isOn("tabArrow") or lead == nil or lead == window then
		return nil
	end
	if UI.isOpen(lead) then
		return Guide.Tabs.button(window)
	end
	local button = if UI.anyWindowOpen() then nil else UI.sideButton(lead)
	return if button and button.Visible then button else nil
end

-- Whether goal `id`'s arrow waits: no coins for it yet (goAfford), nothing to do in its window now (arrowGate), or
-- (questLead) a cat in the arms and no window open.
local function goalWaits(id: string): boolean
	return GoAffordRules.waits(id, attribute, Guide.Build.rowShort, LiveFlags.isOn)
		or Guide.Do.waits(id)
		or (
			Guide.QuestLead.rests(id, attribute(CarryRules.ATTRIBUTE), LiveFlags.isOn)
			and not UI.anyWindowOpen()
		)
end

-- (arrowGate) The two answers of any arrow for the goal at `at`: `can` as given, done once the goal moved on or waits
-- for Claim.
local function goalWhy(at: unknown, can: () -> boolean): ArrowGateRules.Why
	return {
		can = can,
		done = function(): boolean
			return player:GetAttribute(GuideRules.AT_ATTRIBUTE) ~= at
				or player:GetAttribute(GuideRules.READY_ATTRIBUTE) == true
		end,
	}
end

local function checkGuide()
	local g = guided
	if g == nil then
		return
	end
	-- (shampooGoal, issue 4167) Use was tapped, so the shampoo is ready: the Supplies tab closes and Go's arrow leads
	-- on to the next cat, where the goal is done
	if
		ShampooGoalRules.stageFor(g.id, attribute, LiveFlags.isOn) == ShampooGoalRules.CAT
		and player:GetAttribute(GuideRules.AT_ATTRIBUTE) == g.at
		and player:GetAttribute(GuideRules.READY_ATTRIBUTE) ~= true
	then
		endGuide()
		if UI.isOpen(g.window) then
			UI.close(g.window)
		end
		go(g.id)
		return
	end
	if
		not LiveFlags.isOn(GuideViewRules.ARROW_FLAG)
		or os.clock() > g.untilAt
		or player:GetAttribute(GuideRules.AT_ATTRIBUTE) ~= g.at
		or player:GetAttribute(GuideRules.READY_ATTRIBUTE) == true
		-- (crateGoal) the last crate is gone: nothing left to open in the Pets window
		or CrateGoalRules.stands(g.id, attribute, LiveFlags.isOn) ~= nil
		-- (goStarted, issue 3356) a build goal's arrow goes once that build is started
		or (
			LiveFlags.isOn(BuildArrowRules.STARTED_FLAG)
			and g.target ~= nil
			and g.target.kind ~= nil
			and g.target.row ~= nil
			and BuildArrowRules.guideDone(Guide.Build.rowState(g.target.kind, g.target.row))
		)
	then
		-- (shampooEarly) the buy goal done: its Use comes next in the same tab
		bought = g.id == ShampooGoalRules.BUY_STEP
			and not ShampooGoalRules.firstOn(LiveFlags.isOn) -- (shampooFirst) useNow leads on
			and (
				player:GetAttribute(GuideRules.AT_ATTRIBUTE) ~= g.at
				or player:GetAttribute(GuideRules.READY_ATTRIBUTE) == true
			)
		endGuide()
		return
	end
	-- (goAfford, issue 4295) no arrow at something the player cannot pay for yet; its time starts once they can
	-- (arrowGate, issue 4607) nor at a locked row, a gift not ready, a menu with nothing to claim, give or fuse
	if goalWaits(g.id) then
		g.untilAt = math.max(g.untilAt, os.clock() + GuideViewRules.ARROW_SECONDS)
		if not g.waits then
			g.waits = true
			dropArrow()
		end
		return
	end
	g.waits = false
	local why = goalWhy(g.at, function(): boolean
		return not goalWaits(g.id)
	end)
	-- (shelfPages) a held crate: the arrow leads through the crate windows to its Open
	-- (questLeadLate) Pets also comes back by itself, when the Crates window it led to closes: on the helper's slot too
	if
		g.target
		and g.target.slot
		and not UI.isOpen(g.window)
		and Guide.QuestLead.leads(g.id, false, LiveFlags.isOn)
	then
		Guide.Pets.pickOnOpen(g.target.slot)
	end
	local lit: GuiObject? = if crateLeads(g.id) then crateSpot() else nil
	if lit then
		Guide.Arrow.point(lit, "goal", why)
		return
	end
	if UI.isOpen(g.window) then
		lit = inside(g.window, g.target)
	elseif not UI.anyWindowOpen() then
		if g.target and g.target.slot then
			Guide.Pets.pickOnOpen(g.target.slot) -- the next open, from the HUD button, starts on the slot too
		end
		local button = UI.sideButton(g.window)
		lit = if button and button.Visible then button else tabWay(g.window)
	else
		lit = tabWay(g.window)
	end
	local lights = Guide.SpotRules.comes(
		LiveFlags.isOn(Guide.SpotRules.FLAG),
		Guide.QuestLead.leads(g.id, false, LiveFlags.isOn),
		Guide.Hints.shown()
	)
	Guide.Spot.expect(if lights and not UI.anyWindowOpen() then lit else nil)
	Guide.Arrow.point(lit, "goal", why)
end

-- (switch shampooFirst, issue 4700) After the buy, with or without a Go before it: while the paid quest still shows as
-- done the arrow is on Use already; once "Use Bubble Shampoo" is the quest it is guided as after a Go, so the arrow
-- also finds the way back when the tab is closed first. Use pressed: the tab closes and the arrow leads to the next cat.
local function useNow()
	if not useSoon then
		return
	end
	local at = player:GetAttribute(GuideRules.AT_ATTRIBUTE)
	local ready = player:GetAttribute(GuideRules.READY_ATTRIBUTE) == true
	local step = GuideRules.stepNow(at, LiveFlags.isOn)
	local id: string = if step then step.id else ""
	local window = ShampooGoalRules.WINDOW
	local stage: ShampooGoalRules.Stage = ShampooGoalRules.stage(attribute, LiveFlags.isOn)
	if id == ShampooGoalRules.BUY_STEP then
		if stage == ShampooGoalRules.CAT then
			if UI.isOpen(window) then
				dropArrow()
				UI.close(window)
			end
			return
		end
		local target = GuideViewRules.target(ShampooGoalRules.STEP)
		local frame = if UI.isOpen(window) then UI.windowFrame(window) else nil
		local row = if frame
				and target
				and target.supply
			then frame:FindFirstChild(target.supply, true)
			else nil
		local use = if row and stage == ShampooGoalRules.USE
			then row:FindFirstChild(ShampooGoalRules.button(stage) :: string)
			else nil
		if use and use:IsA("GuiObject") then
			Guide.Arrow.point(
				use :: GuiObject,
				"goal",
				ArrowGateRules.during(function(): boolean
					return UI.isOpen(window)
						and ShampooGoalRules.stage(attribute, LiveFlags.isOn)
							== ShampooGoalRules.USE
				end)
			)
		end
		return
	end
	useSoon = false
	if id ~= ShampooGoalRules.STEP or ready then
		dropArrow()
	elseif stage ~= ShampooGoalRules.CAT then
		guided = {
			id = id,
			window = window,
			target = GuideViewRules.target(id),
			at = at,
			untilAt = os.clock() + GuideViewRules.ARROW_SECONDS,
		}
		checkGuide()
	else
		dropArrow()
		if UI.isOpen(window) then
			UI.close(window)
		end
		go(id)
	end
end

-- (switch hireLead, issue 3798) On a hire a helper step the goal arrow guides by itself, as a Go would but with no
-- tap, no window opened for the player and no time limit: on the HUD's Helpers button, then on Hire inside the window,
-- until the step moves on (checkGuide ends it). (switch giftLead, issue 4726) The play gift step the same way: on the
-- HUD's button for the gifts, then on Claim. (switch questLead) "Use Bubble Shampoo", "Build a Second Tub" and "Claim a
-- Daily gift" the same way. (switch questLeadLate) "Open a crate", "Give Jo a pet", "Reach Spa Level 2" and "Open the Cat
-- Hotel" too.
local function lead()
	if not LiveFlags.isOn(GuideViewRules.ARROW_FLAG) then
		return
	end
	local at = player:GetAttribute(GuideRules.AT_ATTRIBUTE)
	local step = GuideRules.stepNow(at, LiveFlags.isOn)
	local id = if step then step.id else nil
	local ready = player:GetAttribute(GuideRules.READY_ATTRIBUTE)
	if
		not HireLeadRules.leads(id, ready, LiveFlags.isOn)
		and not Guide.GiftRules.leads(id, ready, LiveFlags.isOn)
		and not Guide.QuestLead.leads(id, ready, LiveFlags.isOn)
	then
		return
	end
	local g = guided
	if g ~= nil and g.id == id and g.at == at then
		return
	end
	if CrateGoalRules.stands(id, attribute, LiveFlags.isOn) ~= nil then
		return -- (questLeadLate) no crate held: checkGuide would end it again at once
	end
	local where = GuideViewRules.go(id)
	local window = JoinQuiet.goWindow(where.window, where.spot, LiveFlags.isOn)
	if id == nil or window == nil or UI.windowFrame(window) == nil then
		return
	end
	guided = {
		id = id,
		window = window,
		target = GuideViewRules.target(id),
		at = at,
		untilAt = math.huge,
	}
end

-- (shelfPages, issue 4290) On a goal to open a crate with one held, opening the Pets or Crates window starts the goal
-- arrow as a Go would, so it leads to the crate also for a player who never pressed Go.
local function leadCrate()
	if
		not (LiveFlags.isOn(Guide.ShelfRules.FLAG) and LiveFlags.isOn(GuideViewRules.ARROW_FLAG))
	then
		return
	end
	local at = player:GetAttribute(GuideRules.AT_ATTRIBUTE)
	local g = guided
	if (g ~= nil and g.at == at) or crateSpot() == nil then
		return
	end
	local step = GuideRules.stepNow(at, LiveFlags.isOn)
	local id = if step then step.id else nil
	if id == nil or not crateLeads(id) then
		return
	end
	local where = GuideViewRules.go(id)
	guided = {
		id = id,
		window = JoinQuiet.goWindow(where.window, where.spot, LiveFlags.isOn) or "Pets",
		target = nil,
		at = at,
		untilAt = os.clock() + GuideViewRules.ARROW_SECONDS,
	}
end

-- (readyArrow, issue 3356) The ready build's arrow: on the HUD's Build button, then on the row's Finish button. It
-- only moves or clears the arrow while the arrow is its own (`readyLit`), so a tutorial or goal arrow is never taken.
local function checkReady()
	if readyLit == nil and not LiveFlags.isOn(BuildArrowRules.READY_FLAG) then
		return -- switch off: no work
	end
	local free = (guided == nil or guided.waits == true)
		and (Guide.Arrow.pointed() == nil or Guide.Arrow.pointed() == readyLit)
	local id = Guide.Build.readyRow()
	local buildOpen = UI.isOpen(BuildViewRules.WINDOW)
	local where = BuildArrowRules.where(
		LiveFlags.isOn,
		id ~= nil,
		buildOpen,
		not buildOpen and UI.anyWindowOpen(),
		free
	)
	local lit: GuiObject? = nil
	if where == "row" and id then
		lit = Guide.Build.buttonFor("build", id)
	elseif where == "hud" then
		local button = UI.sideButton(BuildViewRules.WINDOW)
		lit = if button and button.Visible then button else nil
	end
	if lit == readyLit then
		return
	end
	if free then
		Guide.Arrow.point(
			lit,
			"ready",
			ArrowGateRules.during(function(): boolean
				return Guide.Build.readyRow() ~= nil
			end)
		)
		readyLit = lit
	else
		-- (arrowHold) a goal with nothing to light no longer clears this arrow, so it goes here (refused when another
		-- guide has taken it since)
		if LiveFlags.isOn(ArrowHoldRules.FLAG) then
			Guide.Arrow.clear("ready")
		end
		readyLit = nil
	end
end

-- (switch goTub, issue 3318; Derek 2026-12-16: "if you click go on wash a cat but pick up a different one it doesn't
-- stop showing the arrow for a bit make it instantly disapear and after picking up any cat it just points at tub until
-- game started") A wash goal's Go follows where the cat is (the Player attribute CarryRules.ATTRIBUTE): its arrow is
-- on the next cat for GO_SECONDS; the moment any cat is in the arms it leaves the counter and points at the player's
-- own tub, and it goes when that cat is in the tub (the wash starts) or back on the counter (GoTubRules).
-- `phase`: where the arrow is now, nil with no such Go guiding; `spot`: the place it was shown at; `hooked`: the
-- attribute is followed, from the first such Go (with the switch off nothing is connected). `untilAt`: (goRealCat) the
-- arrow follows the cats on the counter until then, nil when it does not.
local line = {
	phase = nil :: GoTubRules.Phase?,
	spot = nil :: Vector3?,
	hooked = false,
	untilAt = nil :: number?,
}

local function lineEnd()
	local spot = line.spot
	line.phase, line.spot = nil, nil
	trailToken += 1 -- the cat arrow's timer stops
	-- only our own arrow: a tutorial step that pointed somewhere else since keeps its own
	if spot ~= nil and FloorTrail.target() == spot then
		FloorTrail.hide()
	end
end

local function lineShow(phase: GoTubRules.Phase)
	lineEnd()
	local spot: Vector3? = nil
	if phase == GoTubRules.TUB then
		local ok, tub = pcall(function(): Vector3
			return SpaLayout.tubSpot().Position
		end)
		spot = if ok then tub else nil
	else
		spot = place("line")
	end
	if spot == nil then
		return
	end
	line.phase, line.spot = phase, spot
	goSpot = spot
	FloorTrail.show(
		spot,
		ArrowGateRules.during(function(): boolean
			local arms = player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS
			if phase == GoTubRules.TUB then
				return arms
			end
			return not arms and QuestArrowRules.goMayPoint(attribute, LiveFlags.isOn)
		end),
		nil,
		true
	)
	if phase == GoTubRules.CAT then
		local mine = trailToken
		task.delay(GuideViewRules.GO_SECONDS, function()
			if mine == trailToken then
				lineEnd()
			end
		end)
	end
end

local function carryChanged()
	local before = line.phase
	local after = GoTubRules.after(before, player:GetAttribute(CarryRules.ATTRIBUTE))
	if after == before then
		return
	end
	if after == nil then
		lineEnd()
	else
		lineShow(after) -- hides the arrow on the counter first, in this same frame
	end
end

local function lineGo()
	if not line.hooked then
		line.hooked = true
		player:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(carryChanged)
	end
	local phase = GoTubRules.start(player:GetAttribute(CarryRules.ATTRIBUTE))
	line.untilAt = if phase == GoTubRules.CAT and LiveFlags.isOn(GoCatRules.FLAG)
		then os.clock() + GuideViewRules.GO_SECONDS
		else nil
	lineShow(phase)
end

-- (switch goRealCat, issue 4292) While Go's arrow leads to a cat it stays on one that is there: it moves on when a
-- helper takes that cat, goes with none left, and comes when the next one sits down.
local function lineCheck()
	-- (questArrow, issue 4584) the quest moved on, waits for Claim or needs no cat any more: the cat arrow goes now
	if
		(line.phase == GoTubRules.CAT or line.untilAt ~= nil)
		and not QuestArrowRules.goMayPoint(attribute, LiveFlags.isOn)
	then
		line.untilAt = nil
		if line.phase == GoTubRules.CAT then
			lineEnd()
		end
		return
	end
	local untilAt = line.untilAt
	if untilAt == nil then
		return
	end
	local shown = line.spot
	if
		os.clock() > untilAt
		or player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS
		or (shown ~= nil and FloorTrail.target() ~= shown) -- another arrow took over
	then
		line.untilAt = nil
		if line.phase == GoTubRules.CAT then
			lineEnd()
		end
		return
	end
	local now = place(LINE_SPOT)
	if now == nil then
		if shown ~= nil then
			lineEnd()
		end
	elseif GoCatRules.moved(shown, now) then
		lineShow(GoTubRules.CAT)
	end
end

-- (switch goGone, issue 4144; Derek 2026-12-23: "the arrow to find your gift stays pointing for a couple seconds even
-- after already claimed") The place arrow Go last showed, or nil: it goes the moment its goal is done or, for the
-- gift, the moment the gift is picked up (GoGoneRules), and not only when its GO_SECONDS run out.
local spotGo: GoGoneRules.Shown? = nil
local spotHooked = false -- the attributes are followed from the first such Go (with the switch off nothing is connected)

local function spotCheck()
	local shown = spotGo
	if shown == nil then
		return
	end
	if FloorTrail.target() ~= shown.spot then
		spotGo = nil -- timed out, or another arrow took over: not ours any more
		return
	end
	if
		GoGoneRules.gone(
			LiveFlags.isOn(GoGoneRules.FLAG),
			shown,
			player:GetAttribute(GuideRules.AT_ATTRIBUTE),
			player:GetAttribute(GuideRules.READY_ATTRIBUTE),
			player:GetAttribute(GoalVarietyRules.GIFT_ATTRIBUTE)
		)
	then
		spotGo = nil
		trailToken += 1 -- the arrow's timer stops
		FloorTrail.hide()
	end
end

-- (questLeadLate) Whether the floor arrow to the Market is there by itself for the quest `id` now.
local function walks(id: string?): boolean
	return Guide.QuestLead.walks(
		id,
		player:GetAttribute(GuideRules.READY_ATTRIBUTE),
		player:GetAttribute(CarryRules.ATTRIBUTE),
		UI.washing() or (scrub ~= nil and Guide.SpotRules.washing(scrub.stage(), scrub.leaving())),
		LiveFlags.isOn
	)
end

-- `own`: no Go was tapped (walks), so the arrow also goes with a cat in the arms or a wash, and has no time limit
function go(id: string?, own: boolean?)
	line.untilAt = nil -- (goRealCat) this Go decides anew
	local where = whereFor(id)
	local window = JoinQuiet.goWindow(where.window, where.spot, LiveFlags.isOn)
	-- (goArrow) the window opens even with its HUD button in the tray, and the arrow points at the button inside
	if
		id ~= nil
		and window ~= nil
		and LiveFlags.isOn(GuideViewRules.ARROW_FLAG)
		and UI.windowFrame(window) ~= nil
	then
		local target = GuideViewRules.target(id)
		openOn(window, target)
		guided = {
			id = id,
			window = window,
			target = target,
			at = player:GetAttribute(GuideRules.AT_ATTRIBUTE),
			untilAt = os.clock() + GuideViewRules.ARROW_SECONDS,
		}
		checkGuide()
		return
	end
	if window and UI.openIfShown(window) then
		return
	end
	-- (questArrow, issue 4584) a quest with no cat in it never falls back to an arrow at the next cat
	if where.spot == LINE_SPOT and not QuestArrowRules.goMayPoint(attribute, LiveFlags.isOn) then
		lineEnd()
		return
	end
	if where.spot == LINE_SPOT and LiveFlags.isOn(GoTubRules.FLAG) then
		lineGo() -- (goTub) the next cat, then the tub once any cat is in the arms
		return
	end
	lineEnd() -- (goTub) another goal's Go takes over
	local spot = place(where.spot)
	if spot == nil then
		return
	end
	trailToken += 1
	local mine = trailToken
	-- (switch goalSlim, issue 2623) a slight line, and the small arrow over the first cat on the counter rather than
	-- the customer's feet
	local shown: GoGoneRules.Shown = {
		spot = spot,
		gift = where.spot == "gift",
		at = player:GetAttribute(GuideRules.AT_ATTRIBUTE),
	}
	goSpot = spot
	FloorTrail.show(spot, {
		can = function(): boolean
			-- the goal still leads here (a crate got at the stand leads on to its window), and the place is there
			return whereFor(id).spot == where.spot
				and place(where.spot) ~= nil
				and (own ~= true or walks(id))
		end,
		done = function(): boolean
			-- (marketLead) at the Market: the arrow on FREE takes over (checkMarket)
			if Guide.Market.leads(id, LiveFlags.isOn) and UI.isOpen(Guide.Market.WINDOW) then
				return true
			end
			return GoGoneRules.gone(
				true,
				shown,
				player:GetAttribute(GuideRules.AT_ATTRIBUTE),
				player:GetAttribute(GuideRules.READY_ATTRIBUTE),
				player:GetAttribute(GoalVarietyRules.GIFT_ATTRIBUTE)
			)
		end,
	}, nil, true)
	-- (goGone) remembered, so the arrow goes in the same moment the goal is done or the gift is picked up
	if LiveFlags.isOn(GoGoneRules.FLAG) then
		spotGo = shown
		if not spotHooked then
			spotHooked = true
			for _, name in
				{
					GoalVarietyRules.GIFT_ATTRIBUTE,
					GuideRules.AT_ATTRIBUTE,
					GuideRules.READY_ATTRIBUTE,
				}
			do
				player:GetAttributeChangedSignal(name):Connect(spotCheck)
			end
		end
	end
	if own then
		return
	end
	task.delay(Guide.Market.seconds(id, LiveFlags.isOn), function()
		-- only our own arrow: a tutorial step that pointed somewhere else since keeps its own
		if mine == trailToken and FloorTrail.target() == spot then
			FloorTrail.hide()
		end
	end)
end

-- (switch marketLead, issue 4950) On the quest that takes the Market's free gift the yellow arrow is on FREE while the
-- Market is open, with or without a Go before it, until the gift is taken.
local freeLit: GuiObject? = nil
local function checkMarket()
	local at = player:GetAttribute(GuideRules.AT_ATTRIBUTE)
	local step = GuideRules.stepNow(at, LiveFlags.isOn)
	local window = Guide.Market.WINDOW
	local lit: GuiObject? = nil
	if
		step ~= nil
		and Guide.Market.leads(step.id, LiveFlags.isOn)
		and LiveFlags.isOn(GuideViewRules.ARROW_FLAG)
		and player:GetAttribute(GuideRules.READY_ATTRIBUTE) ~= true
		and UI.isOpen(window)
	then
		local frame = UI.windowFrame(window)
		lit = if frame then findButton(frame, Guide.Market.BUTTON) else nil
	end
	if lit then
		freeLit = lit
		Guide.Arrow.point(
			lit,
			"goal",
			goalWhy(at, function(): boolean
				return UI.isOpen(window)
			end)
		)
	elseif freeLit then
		if Guide.Arrow.pointed() == freeLit then
			Guide.Arrow.clear("goal")
		end
		freeLit = nil
	end
end

-- (switch questLeadLate, issue 5167) "Get a Market gift": Go's floor arrow is there with no tap, whenever no other floor
-- arrow is and the Market is shut.
local function leadMarket()
	local step = GuideRules.stepNow(player:GetAttribute(GuideRules.AT_ATTRIBUTE), LiveFlags.isOn)
	local id = if step then step.id else nil
	if walks(id) and FloorTrail.target() == nil and not UI.isOpen(Guide.Market.WINDOW) then
		go(id, true)
	end
end

local function pressed(kind: string, id: string?)
	if kind == "claim" then
		if LiveFlags.isOn(GuideRules.CLAIM_FLAG) then
			Remotes.event(GuideRules.CLAIM_REMOTE):FireServer()
		end
	elseif kind == "go" and LiveFlags.isOn(GuideViewRules.GO_FLAG) then
		go(id)
	end
end

-- (stuckPointer, issue 2211) the stuck pointer's Go does what the goal card's Go does (StuckPointerController)
function GuideController.go(id: string?)
	go(id)
end
-- (stuckGo, issue 4968) whether Go's floor arrow is up now; a tutorial's or another guide's arrow is not Go's
function GuideController.leading(): boolean
	return goSpot ~= nil and FloorTrail.target() == goSpot
end
-- one look of the goal's and of the ready build's arrow, as GuideController.check does it; also the UI gate's way to
-- play them one at a time (scene file ArrowHold)
GuideController.checkGuide = checkGuide
GuideController.checkReady = checkReady
-- the card and the done goal's window brought up to date, as on every change of the guide (gate scene file ClaimClose)
GuideController.refresh = refresh

-- One look at every guide arrow; Start runs it five times a second, a gate scene (GoAfford, ShelfPages) by hand.
function GuideController.check()
	lead() -- (hireLead, giftLead, questLead)
	leadCrate() -- (shelfPages)
	GuideController.checkGuide()
	useNext() -- (shampooEarly)
	useNow() -- (shampooFirst) nothing to do until a pack was bought
	GuideController.checkReady()
	lineCheck() -- (goRealCat) nothing to do while no Go leads to a cat
	spotCheck() -- (goGone) nothing to do while no such Go is showing
	leadMarket() -- (questLeadLate)
	checkMarket() -- (marketLead) nothing to do away from the Market or on another quest
end

function GuideController.Init(controllers: { [string]: any })
	carry = controllers.CarryController
	scrub = controllers.ScrubController
	walkUp = controllers.WalkUpController
	Guide.Do.use(controllers.IndexController)
end

function GuideController.Start()
	player:GetAttributeChangedSignal(GuideRules.AT_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(GuideRules.COUNT_ATTRIBUTE):Connect(refresh)
	player:GetAttributeChangedSignal(GuideRules.READY_ATTRIBUTE):Connect(refresh)
	UI.onGuidePress(pressed)
	-- (mudSure) which waiting cat is the muddiest; a Go arrow on the counter follows it when the line moves up
	Remotes.event("CustomerQueue").OnClientEvent
		:Connect(function(_: unknown, _: unknown, dirts: unknown)
			lineDirts = QueueViewRules.cleanDirt(dirts)
			if
				LiveFlags.isOn(MudGoalRules.FLAG)
				and line.phase == GoTubRules.CAT
				and muddyPlace() ~= nil
				and place(LINE_SPOT) ~= line.spot
			then
				lineShow(GoTubRules.CAT)
			end
		end)
	-- (goArrow) the guided Build row lit again when the window opens from its HUD button
	UI.onOpened(function(name: string)
		local g = guided
		if g and name == g.window and g.target and g.target.kind and g.target.row then
			Guide.Build.light(g.target.kind, g.target.row)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			GuideController.check()
		end
	end)
	for _, flag in
		{
			GuideRules.SMALL_FLAG,
			GuideRules.LEVELS_FLAG,
			GuideRules.PACE_FLAG,
			GuideRules.WORD_FLAG,
			GuideRules.SHAMPOO_FLAG, -- (shampooGoal) the goal in the brush goal's place
			ShampooGoalRules.EARLY_FLAG, -- (shampooEarly) the order of the goals
			GuideRules.EARLY_FLAG, -- (indexEarly) the Index goal in the gift hunt's place
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	for _, flag in GuideRules.GONE do -- a goal taken off the track: the card's count changes (issue 4291)
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refresh)
	end
	refresh()
end

return GuideController
