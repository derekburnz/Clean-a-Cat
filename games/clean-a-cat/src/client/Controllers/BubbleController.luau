--!strict
-- BubbleController: when Suds's help bubble (BubbleRules, UI/SudsBubble, switch sudsBubble, off by default) shows,
-- and what its "Show me" does. It looks at what the player's device already knows (the coins, the owned tools, the
-- builds, the customers at the door, the opening's stage) and shows the first bubble that is due and that this save
-- has not shown, one at a time.
--
-- Nothing talks over a wash (Design-Agent): a bubble only shows while the tub is empty, and one still up when a cat
-- lands in the tub goes. The natural moment is as a recap card closes: RecapController hands us the next cat request
-- (afterRecap), so the due bubbles show one after another with the tub still empty, and the next cat is asked for
-- once the last one goes (by its button, its X, a window opening or the switch going off). A bubble never holds the
-- game up (Design-Agent): at most CHAIN in a row, and one left up for WAIT_SECONDS goes and the next cat comes
-- anyway, so the player never has to clear bubbles to keep playing. That is where "Let's open the spa!" and "First customer!" land, after Suds's naming card, before the customer's cat comes.
-- Between washes it also checks once a second, waiting while a window, the recap card or the dim step is up, while
-- the opening runs, and for a moment after the screen frees up.
--
-- "Show me" only points the way: the floor trail (switch tutorialTrail) to the tub, the Tools board or the builder
-- board, and Moments.SudsPoint so Suds can trot there from his bed. It never opens a window, buys, builds or moves
-- the player; they still walk there and tap the thing themselves. The trail goes once they arrive, start a scrub, or
-- after TRAIL_SECONDS. With `menuOnly` on, a card whose thing is done in a window (hire Jo in Helpers, a build or a
-- tool in Build: MenuRules.windowFor) has no trail, and its "Show me" opens that window instead (issue 1028).
--
-- With askQueue on (issue 522), every bubble but the opening's own (BubbleRules.OPENING) is the ask "bubble"
-- (AskController): between washes it waits its turn in the line and goes by itself after ASK_UP_SECONDS; as a recap
-- card closes it shows only if the line lets it now (else the next cat comes and it waits for a later turn), so it
-- never comes within a minute of the check in card or another ask, and never holds one back for long.
--
-- With calmCards on (issue 3164, CalmCardRules) every card but the opening's own skips the row as a recap closes (the
-- next cat comes at once), waits between washes until the player has stood free for a few seconds, and starts no
-- trail by itself; SudsBubble shows it small at the top right.
--
-- With recapPickWide on (issue 3212, RecapPickWideRules) a card that waits for calm also waits for the visit's first
-- finished wash, so none opens at join; and "Bring the cat to the tub" shows as Suds's naming card closes
-- (recapClosed), not seconds later when the cat reaches the door.
--
-- With oneGuide on (issue 3228, OneGuideRules) that card does not show at all where the "Take the cat" finger guides
-- (washShowHow and firstPointer): one guide at a time in the opening.
--
-- It tells the server each bubble it shows (ReportBubbleSeen), so a rejoin never shows it again.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local BuildArrowRules = require(Shared:WaitForChild("BuildArrowRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CalmCardRules = require(Shared:WaitForChild("CalmCardRules"))
local CalmRules = require(Shared:WaitForChild("CalmRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local ExpansionRules = require(Shared:WaitForChild("ExpansionRules"))
local JoinQuiet = require(Shared:WaitForChild("JoinQuiet"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MenuRules = require(Shared:WaitForChild("MenuRules"))
local Moments = require(Shared:WaitForChild("Moments"))
local OneGuideRules = require(Shared:WaitForChild("OneGuideRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local QuestViewRules = require(Shared:WaitForChild("QuestViewRules"))
local RecapPickWideRules = require(Shared:WaitForChild("RecapPickWideRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SpecialRules = require(Shared:WaitForChild("SpecialRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))
local ToolRules = require(Shared:WaitForChild("ToolRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local Client = script.Parent.Parent
local FloorTrail = require(Client:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local UI = require(Client:WaitForChild("UI"))
local Guide = {
	-- (switch showMeArrow) the arrow's look and the Build window's row buttons; required from their modules so the
	-- UI module's top level gains nothing
	Arrow = require(Client:WaitForChild("UI"):WaitForChild("GuideArrow")),
	Build = require(Client:WaitForChild("UI"):WaitForChild("BuildWindow")),
	Do = require(Client:WaitForChild("UI"):WaitForChild("GoalDo")), -- (arrowGate)
	Hints = require(Client:WaitForChild("UI"):WaitForChild("Hints")), -- (tipsOffer)
}

local CHECK_SECONDS = 1
local SETTLE_SECONDS = 1.5 -- the screen stays free this long before a bubble shows between washes
local CHAIN = 2 -- at most this many bubbles one after another as a recap card closes
local WAIT_SECONDS = 6 -- a bubble left up this long as the next cat waits goes, and the next cat comes
local ARRIVE = 8 -- studs from the spot where the trail is done
local TRAIL_SECONDS = 30
local ASK = "bubble" -- AskRules.IDS
local ASK_UP_SECONDS = 20 -- with askQueue on, a bubble shown between washes goes by itself after this
local SOAP = "BubbleSoap"
local TOOLS_SPOT = "Tools"
local TOOLS_FLAG = "toolsBoard"
local BUILDS_FLAG = "builds"
local MASCOT_FOLDER = "Mascot" -- MascotService's folder in the plot
local QUESTS_FLAG = "quests"
local HOTEL_FLAG = "catHotel" -- HotelRules.FLAG
local HUD_FLAG = "gameHud" -- the Quests button lives on the HUD

local BubbleController = {}

local player = Players.LocalPlayer
local LEAD_FLAG = "doorLead" -- issue 1227: CarryController leads to the cat to take
local happened = { firstCustomer = false, wetCat = false, stationReady = false, special = false } -- this session's sightings
local scrub: any = nil
local ask: any = nil -- AskController
local carry: any = nil -- CarryController (calmCards: a Next cat fetch under way)
local calmSince: number? = nil -- (calmCards) when the player last became free; nil while busy
local washes = 0 -- (recapPickWide, issue 3212) customers' recap cards closed this visit: finished washes
local told: { [string]: boolean } = {} -- shown here, before the server's list catches up
local haveBuilds = false
local builds: { [string]: BuildRules.Build } = {}
local built: { [string]: boolean } = {}
local freeSince = -math.huge
local chaining = false -- a recap card closed and the next cat waits for the bubbles in a row (afterRecap)
local hurryRow: (() -> ())? = nil -- (switch tipTake) ends that row now, so the next cat is asked for (hurry)
local trailUntil: number? = nil -- os.clock() when our trail goes; nil while it is not ours
local trailTo: Vector3? = nil

local function coins(): number
	local raw = player:GetAttribute(Wallet.ATTRIBUTE)
	return if type(raw) == "number" then raw else 0
end

local function canBuild(id: string): boolean
	if not haveBuilds or not LiveFlags.isOn(BUILDS_FLAG) then
		return false
	end
	if not table.find(BuildRules.offered(LiveFlags.isOn), id) then
		return false
	end
	return (
		BuildRules.canStart(
			{ coins = coins(), stations = built, builds = builds },
			id,
			LiveFlags.isOn,
			if player:GetAttribute(Passes.ATTRIBUTE_PREFIX .. "SecondBuilder") == true then 2 else 1
		)
	)
end

-- (switch doorLead, issue 1227) "First customer!" waits until the cat is at the door to be taken: shown before, it
-- told the player to bring a cat that was still walking in (Sync's sweep on 04261db).
local function firstCustomerDue(): boolean
	if not LiveFlags.isOn(LEAD_FLAG) then
		return happened.firstCustomer
	end
	return happened.firstCustomer and player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.DOOR
end

-- (issue 3148, the wash loop timing run: "Buy the Bubble Soap" opened by itself right after Next cat, against "no menu
-- opens by itself") with it on the newSoap card is never due.
local SOAP_CARD_FLAG = "soapNoCard"
local CRATE_ONE_LINE_FLAG = "crateOneLine" -- ToastRules.LINE_FLAG

local function facts(): { [string]: boolean }
	local soap = ToolRules.TOOLS[SOAP]
	-- (buildInstant, issue 4734) builds take no time, so no card says one builds while the player is away
	local timed = not BuildRules.allNow(LiveFlags.isOn)
	return {
		openSpa = SudsRules.cleanStage(player:GetAttribute(SudsRules.ATTRIBUTE)) >= SudsRules.DONE,
		-- (oneGuide, issue 3228) where the "Take the cat" finger guides, no tub guide card on top of it
		firstCustomer = firstCustomerDue() and not OneGuideRules.cutsTubCard(LiveFlags.isOn),
		stationReady = happened.stationReady,
		wetCat = happened.wetCat,
		-- (soapNoCard, issue 3148) no Bubble Soap card by itself after Next cat; the Build window's tab dot and the
		-- Next goal still point at it
		newSoap = not LiveFlags.isOn(SOAP_CARD_FLAG)
			and LiveFlags.isOn(TOOLS_FLAG)
			and player:GetAttribute(ToolRules.ATTRIBUTE_PREFIX .. SOAP) ~= true
			and coins() >= soap.price,
		-- with the tubs on (tubBuilds), the first build is the Second Tub
		build = canBuild(MenuRules.firstBuild(LiveFlags.isOn)),
		longBuild = timed and not BuildRules.shown("ThirdTub", LiveFlags.isOn) and canBuild(
			"VipRoom"
		),
		longBuildTub = timed and BuildRules.shown("ThirdTub", LiveFlags.isOn) and canBuild(
			"ThirdTub"
		),
		-- contextAsks (issue 877): a special visitor at the door, and a crate held (the first one only, once a save)
		-- (starOnly, issue 3281) no card for a visitor: the star over their head says it
		special = happened.special and SpecialRules.announces(LiveFlags.isOn),
		-- (crateOneLine, issue 4364) no card: the crate's own prize pop up said it, and Pets wears its red "!"
		crate = not LiveFlags.isOn(CRATE_ONE_LINE_FLAG)
			and (tonumber(player:GetAttribute(SpecialRules.CRATES_ATTRIBUTE)) or 0) > 0,
		-- issue 913: Jo is affordable and not hired, with the helpers on
		hireJo = LiveFlags.isOn(WorkerRules.FLAG)
			and player:GetAttribute("WorkerLevel_Jo") == nil
			and coins() >= (WorkerRules.priceOf("Jo", LiveFlags.isOn) or math.huge),
		-- issue 1051: the Cat Hotel is open (its build done, or the back door unlocked before catHotel)
		-- (hotelExpeditions, issue 3414) no card: the Expedition Desk's prompt is the way in
		hotel = LiveFlags.isOn(HOTEL_FLAG)
			and not LiveFlags.isOn("hotelExpeditions")
			and player:GetAttribute(ExpansionRules.ATTRIBUTE) == true,
		quests = LiveFlags.isOn(QUESTS_FLAG) and LiveFlags.isOn(HUD_FLAG) and player:GetAttribute(
			QuestViewRules.OPEN_ATTRIBUTE
		) == true,
	}
end

-- Where "Show me" points for each bubble; nil for the OK ones.
local function target(id: string): Vector3?
	if id == "firstCustomer" then
		return SpaLayout.tubSpot().Position
	elseif id == "newSoap" then
		return SpaLayout.spot(TOOLS_SPOT).Position
	elseif id == "wetCat" or id == "build" or id == "longBuild" or id == "longBuildTub" then
		return SpaLayout.spot(SpaLayout.BUILDER_SPOT).Position
	elseif id == "special" then
		-- where the customers wait: the counter window's first place (counterLine), else the head of the line
		return SpaLayout.spot(
			if LiveFlags.isOn(CounterRules.FLAG)
				then CounterRules.SPOT_PREFIX .. "1"
				else "SpotQueue1"
		).Position
	elseif id == "crate" then
		-- CrateController's crate; none with crateMenu on (noOldCrateArrow, issue 2492)
		local spot = JoinQuiet.crateSpot(LiveFlags.isOn)
		return if spot then SpaLayout.spot(spot).Position else nil
	elseif id == "hireJo" then
		return SpaLayout.spot(WorkerRules.WORKERS.Jo.spot).Position
	elseif id == "hotel" then
		return SpaLayout.spot(ExpansionRules.SPOT).Position
	end
	return nil
end

-- (switch showMeArrow, issue 2595; Derek 2026-12-09: "when doing tutorial with spudds and clicking show me show yellow
-- arrows beside what they should actually be clicking by on and clear when it done if they close the menu make sure it
-- shows arrow in the proper location to click to re open the menu and go finish that task until they do it show the
-- arrow but make sure it clears after done") After a card's "Show me" opened its window, a yellow arrow sits beside
-- the row's Buy or Build button. With the window closed it sits beside the HUD button that opens it again (and the
-- row is lit again as it opens). It goes once the task is done: the card's fact is no longer true (the soap owned,
-- the build started, Jo hired, the crate opened) or the player pressed that row's button; or after GUIDE_SECONDS.
-- It hides while a cat is in the tub and while another window is open. It never opens or presses anything.
local ARROW_FLAG = "showMeArrow"
local GUIDE_SECONDS = 300
local GUIDE_CHECK_SECONDS = 0.2
type Guided = { id: string, window: string, kind: string?, row: string?, untilAt: number }
local guided: Guided? = nil

local function endGuide()
	guided = nil
	Guide.Arrow.clear("bubble")
end

local function startGuide(id: string, window: string, kind: string?, row: string?)
	if not LiveFlags.isOn(ARROW_FLAG) then
		return
	end
	guided =
		{ id = id, window = window, kind = kind, row = row, untilAt = os.clock() + GUIDE_SECONDS }
end

local function stopTrail()
	if trailUntil ~= nil then
		local mine = trailTo
		trailUntil, trailTo = nil, nil
		FloorTrail.hideOwn(mine)
	end
end

-- Suds on his bed in the player's own plot (MascotService), if he is there.
local function sudsOnBed(): Model?
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	local folder = if plot then plot:FindFirstChild(MASCOT_FOLDER) else nil
	local suds = if folder then folder:FindFirstChild(SudsRules.NAME) else nil
	return if suds and suds:IsA("Model") then suds :: Model else nil
end

-- True while a cat is in the tub; defined below.
local catInTub: () -> boolean

-- `id`: the card whose thing is at `spot`. Its trail goes the moment that is done or cannot be done any more, as the
-- card's own fact says, or a wash begins (arrowGate, issue 4607: it stayed up to TRAIL_SECONDS after).
local function pointTo(spot: Vector3, id: string)
	stopTrail()
	FloorTrail.show(spot, {
		can = function(): boolean
			return facts()[id] == true
		end,
		done = function(): boolean
			return catInTub()
		end,
	})
	if FloorTrail.isShown() then
		trailUntil, trailTo = os.clock() + TRAIL_SECONDS, spot
	end
	local suds = sudsOnBed()
	if suds then
		Moments.SudsPoint:Fire(suds, spot)
	end
end

local function checkTrail()
	local until_, spot = trailUntil, trailTo
	if until_ == nil or spot == nil then
		return
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local near = root ~= nil
		and root:IsA("BasePart")
		and ((root :: BasePart).Position - spot).Magnitude <= ARRIVE
	if near or os.clock() > until_ or not FloorTrail.isShown() then
		stopTrail()
	end
end

-- True while a cat is in the tub (from landing until it leaves after the photo): no bubble then. The photo sets the
-- stage to "done" a few seconds before the recap card comes; without the leaving check, "Let's open the spa!" showed
-- at Suds's photo, 1.4 s before and then under his "Meet Suds!" card (Sync-Agent's run on ff0803d).
function catInTub(): boolean
	local stage = if scrub then scrub.stage() else nil
	if stage == "done" then
		return scrub ~= nil and scrub.leaving()
	end
	return stage ~= nil and stage ~= "waiting"
end

-- (switch calmCards, issue 3164) What keeps a guide card waiting: a window, the recap or a wash (or its calm after),
-- a cat in the tub or just washed there, a cat in the arms, a Next cat fetch or a customer just at the door, walking.
local function calmLook(): CalmCardRules.Look
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return {
		busy = UI.busy() or (ask ~= nil and ask.held()),
		tub = catInTub() or (scrub ~= nil and scrub.doneWaiting()),
		arms = player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS,
		fetch = (carry ~= nil and carry.fetchPending()) or (scrub ~= nil and scrub.doorWaiting()),
		walking = CalmRules.walking(if humanoid then humanoid.MoveDirection.Magnitude else nil),
	}
end

-- (showMeArrow) Where the arrow points now, and whether the guided task is done.
local function checkGuide()
	local g = guided
	if g == nil then
		return
	end
	if not LiveFlags.isOn(ARROW_FLAG) or os.clock() > g.untilAt or not facts()[g.id] then
		endGuide()
		return
	end
	local lit: GuiObject? = nil
	if catInTub() then
		lit = nil
	elseif UI.isOpen(g.window) then
		if g.kind and g.row then
			lit = Guide.Build.buttonFor(g.kind, g.row)
		end
	elseif not UI.anyWindowOpen() then
		local button = UI.sideButton(g.window)
		lit = if button and button.Visible then button else nil
	end
	Guide.Arrow.point(lit, "bubble", {
		can = function(): boolean
			-- the row it leads to can be bought or built now (a card whose fact stays true, as the dryer's, too)
			return not catInTub()
				and (g.kind == nil or g.row == nil or Guide.Do.rowOpen(g.kind, g.row))
		end,
		done = function(): boolean
			return not facts()[g.id]
				or (
					g.kind ~= nil
					and g.row ~= nil
					and BuildArrowRules.guideDone(Guide.Build.rowState(g.kind, g.row))
				)
		end,
	})
end

-- The bubble due now, or nil: the switch on, the save's list loaded, and nothing else on screen or in the tub.
local function due(): BubbleRules.Bubble?
	if
		not LiveFlags.isOn(BubbleRules.FLAG)
		or UI.bubbleBlocked()
		or catInTub()
		or player:GetAttribute(SudsRules.BOX_ATTRIBUTE) == true
		or SudsRules.cleanStage(player:GetAttribute(SudsRules.ATTRIBUTE)) == SudsRules.BOX -- the kitten hops to the tub
	then
		return nil
	end
	local seen = BubbleRules.unpack(player:GetAttribute(BubbleRules.ATTRIBUTE))
	if seen == nil then
		return nil -- the save has not loaded yet
	end
	for id in told do
		seen[id] = true
	end
	local picked = BubbleRules.pick(facts(), seen, LiveFlags.isOn)
	if picked == nil then
		return nil
	end
	-- (tipsOffer, issue 5194) tips turned off: none of his tip cards either; the opening's own steps still show
	if
		LiveFlags.isOn("tipsOffer")
		and not Guide.Hints.shown()
		and not BubbleRules.OPENING[picked.id]
	then
		return nil
	end
	-- (sudsQuickTip) a quick tip with its picture; "Show me" stays only where it opens a window
	local opens = MenuRules.windowFor(picked.id, LiveFlags.isOn) ~= nil
		or JoinQuiet.window(picked.id, LiveFlags.isOn) ~= nil
	return BubbleRules.asQuick(picked, opens, LiveFlags.isOn)
end

-- `stays` (recapPickWide's early tub guide): the caller takes the card away itself, so no timed close here.
local function show(bubble: BubbleRules.Bubble, onGone: ((closed: boolean) -> ())?, stays: boolean?)
	told[bubble.id] = true
	Remotes.event("ReportBubbleSeen"):FireServer(bubble.id)
	-- (joinQuiet, issue 1871) the crate's card opens the Pets window where no crate stands in the spa to trail to
	local window: string? = nil
	if bubble.showMe then
		window = MenuRules.windowFor(bubble.id, LiveFlags.isOn)
		if window == nil then
			window = JoinQuiet.window(bubble.id, LiveFlags.isOn)
		end
	end
	if window then
		local opens: string = window
		UI.showBubble(bubble, function()
			-- (showLit, issue 1811) the Build window opens on the row the card is about, lit in gold
			local kind, row = MenuRules.rowFor(bubble.id, LiveFlags.isOn)
			if kind and row then
				UI.lightBuild(kind, row)
			else
				UI.open(opens)
			end
			startGuide(bubble.id, opens, kind, row) -- (showMeArrow) the arrow beside the button to tap
		end, onGone)
		return
	end
	-- (sudsQuickTip) an OK card goes by itself after a few seconds; its trail or point started as it showed
	local quick = BubbleRules.quickOn(LiveFlags.isOn) and not bubble.showMe
	if quick and not stays then
		task.delay(BubbleRules.QUICK_SECONDS, function()
			if UI.shownBubble() == bubble then
				UI.hideBubble()
			end
		end)
	end
	if bubble.id == "firstCustomer" and LiveFlags.isOn(LEAD_FLAG) then
		local function point()
			local at = FloorTrail.target()
			local suds = sudsOnBed()
			if at and suds then
				Moments.SudsPoint:Fire(suds, at)
			end
		end
		if quick then
			point() -- (sudsQuickTip) Suds points as the card shows; CarryController's lead is already there
			UI.showBubble(bubble, nil, onGone)
			return
		end
		-- (doorLead) CarryController already leads to the cat; "Show me" only has Suds point at it, so no second
		-- trail of ours replaces that one and hides it as the player arrives
		UI.showBubble(bubble, point, onGone)
		return
	end
	-- (sudsQuickTip) a card that pointed the way with "Show me" now does it as it shows
	local original = BubbleRules.get(bubble.id)
	local guides = bubble.showMe or (quick and original ~= nil and original.showMe)
	local spot = if guides then target(bubble.id) else nil
	-- contextAsks (issue 877): a guide card shows its trail with it, not only after "Show me"
	if spot and (BubbleRules.contextOn(LiveFlags.isOn) or quick) then
		-- (calmCards) a card that waited for calm starts no trail by itself: the trail is on "Show me" only
		if not CalmCardRules.holds(bubble.id, LiveFlags.isOn) then
			pointTo(spot, bubble.id)
		end
		if bubble.id == "hireJo" then
			-- Motion-FX's walk up (issue 913) on WorkerController's prompt anchor for Jo
			local prompts = Workspace:FindFirstChild("CleanACat_WorkerPrompts")
			local pad = if prompts then prompts:FindFirstChild("Jo") else nil
			if pad and pad:IsA("BasePart") then
				Moments.JoArrives:Fire(pad :: BasePart)
			end
		end
	end
	UI.showBubble(
		bubble,
		if spot and not quick
			then function()
				pointTo(spot, bubble.id)
			end
			else nil,
		onGone
	)
end

-- (switch recapPickWide, issue 3212; round 6 of the Studio timing run: "Bring the cat to the tub" came 4.3 s after
-- the tap on "Open the spa!") RecapController calls this the moment a recap card closes, before the view eases
-- back: `mascot` is Suds's naming card. A customer's card counts as a finished wash (the join hold of the guide
-- cards). On Suds's card the tub guide shows now, with the switch on, and stays until the cat has been at the door
-- for a while (or GUIDE_MAX); a cat in the tub, its OK or its X take it away as ever. It holds nothing up.
function BubbleController.recapClosed(mascot: boolean)
	if not mascot then
		washes += 1
		return
	end
	-- (oneGuide, issue 3228) the finger guides the take: no card with it. The wash screen kept this one out of sight
	-- until 4.3 s, over the finger, and its stay ran out 2.9 s later
	if OneGuideRules.cutsTubCard(LiveFlags.isOn) then
		return
	end
	local seen = BubbleRules.unpack(player:GetAttribute(BubbleRules.ATTRIBUTE))
	if seen then
		for id in told do
			seen[id] = true
		end
	end
	if not RecapPickWideRules.tubGuideNow(seen, LiveFlags.isOn) or UI.bubbleShown() then
		return
	end
	local picked = RecapPickWideRules.tubGuide(LiveFlags.isOn)
	if picked == nil then
		return
	end
	local bubble = BubbleRules.asQuick(picked, false, LiveFlags.isOn)
	UI.bubbleOutOfCalm() -- not kept out of sight by the calm after Suds's wash
	show(bubble, nil, true)
	local shownAt = os.clock()
	task.spawn(function()
		local doorAt: number? = nil
		while UI.shownBubble() == bubble do
			local now = os.clock()
			if doorAt == nil and player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.DOOR then
				doorAt = now
				-- the cat is here to take: Suds points at it, as the card's own moment did (doorLead)
				local at = FloorTrail.target()
				local suds = sudsOnBed()
				if at and suds then
					Moments.SudsPoint:Fire(suds, at)
				end
			end
			if
				RecapPickWideRules.tubGuideOver(now - shownAt, if doorAt then now - doorAt else nil)
			then
				UI.hideBubble()
				break
			end
			task.wait(0.25)
		end
	end)
end

-- RecapController calls this as a recap card closes, with the request for the next cat. The tub is still empty, so
-- the due bubbles show one after another, and the next cat is asked for once the last goes. With nothing due (or the
-- switch off) it asks at once, so the tub is never left empty by us.
function BubbleController.afterRecap(nextCat: () -> ())
	local left = CHAIN
	local finished = false
	chaining = true
	local function finish()
		if not finished then
			finished = true
			hurryRow = nil
			chaining = false
			freeSince = os.clock() -- the once-a-second check waits again before a bubble of its own
			nextCat()
		end
	end
	hurryRow = function()
		left = 0 -- no more in this row; the one shown stays until it goes by itself
		finish()
	end
	local step: () -> ()
	-- Every step runs guarded: an error anywhere in the row still brings the next cat.
	local function guarded()
		local failure = ""
		local ok = xpcall(step, function(err: unknown)
			failure = tostring(err)
		end)
		if not ok then
			warn(`BubbleController: a bubble failed, next cat now: {failure}`)
			finish()
		end
	end
	step = function()
		local bubble = if left > 0 and not finished then due() else nil
		if bubble == nil then
			finish()
			return
		end
		-- (calmCards) a guide card never shows as the recap closes: the next cat comes now, the card waits for calm
		if CalmCardRules.holds(bubble.id, LiveFlags.isOn) then
			finish()
			return
		end
		local asked = ask ~= nil and ask.on() and not BubbleRules.OPENING[bubble.id]
		if asked and not ask.takeNow(ASK) then
			finish() -- the line says wait: the next cat comes, and the bubble waits its turn between washes
			return
		end
		left -= 1
		show(bubble, function(closed: boolean)
			if asked then
				ask.done(ASK, "closed")
			end
			if closed then
				left = 0 -- the player's X ends the row (Review-QA on #300)
			end
			guarded()
		end)
		task.delay(WAIT_SECONDS, function()
			if UI.shownBubble() ~= bubble then
				return
			end
			left = 0 -- no more in this row: the next cat comes as this one goes
			local stay = BubbleRules.stay(bubble.showMe, WAIT_SECONDS, LiveFlags.isOn)
			if stay <= WAIT_SECONDS then
				UI.hideBubble()
				return
			end
			-- (showLit, issue 1811) the next cat comes now, and the "Show me" card stays for the player's tap
			finish()
			task.delay(stay - WAIT_SECONDS, function()
				if UI.shownBubble() == bubble then
					UI.hideBubble()
				end
			end)
		end)
	end
	guarded()
end

-- (switch tipTake, issue 1017) Whether the next cat waits on Suds's bubbles after a recap card closed.
function BubbleController.holdingNextCat(): boolean
	return hurryRow ~= nil
end

-- (switch tipTake) The player tapped a cat on the counter while the next cat waits on a bubble: it is asked for now,
-- and the bubble shown stays until it goes by itself (Sync on 0e6a8f5: for 6 s every cat sat there with no Take).
-- False when nothing waits.
function BubbleController.hurry(): boolean
	local row = hurryRow
	if row == nil then
		return false
	end
	row()
	return true
end

-- (cardAfterClaim, issue 4483) Whether card `id` waits for the first quest's Claim to be tapped.
local function waitsForClaim(id: string): boolean
	local rules = require(Shared:WaitForChild("CardAfterClaimRules"))
	if not LiveFlags.isOn(rules.FLAG) then
		return false
	end
	local guideRules = require(Shared:WaitForChild("GuideRules"))
	local guideAt = Players.LocalPlayer:GetAttribute(guideRules.AT_ATTRIBUTE)
	return rules.waits(id, guideAt, UI.claimButton() ~= nil, LiveFlags.isOn)
end

-- (leadCalm) Whether card `id` waits for a quest that leads by itself: its arrow is on a button of the screen, or that
-- button is lit (UI/HireSpot).
function BubbleController.waitsForLead(id: string): boolean
	local rules = require(Shared:WaitForChild("LeadCalmRules"))
	if not LiveFlags.isOn(rules.FLAG) then
		return false
	end
	local spot = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HireSpot"))
	local expected = spot.expected()
	local leading = spot.isShown() or (expected ~= nil and Guide.Arrow.pointed() == expected)
	return rules.waits(id, leading, LiveFlags.isOn)
end

-- The ask's turn came (askQueue): the bubble due now, if one still is, up for at most ASK_UP_SECONDS.
local function showAsked()
	local bubble = if chaining or UI.bubbleShown() then nil else due()
	if bubble == nil or BubbleRules.OPENING[bubble.id] then
		ask.skip(ASK)
		return
	end
	-- (recapPickWide) no guide card before the visit's first finished wash
	if RecapPickWideRules.waitsForWash(bubble.id, washes, LiveFlags.isOn) then
		ask.skip(ASK)
		return
	end
	if waitsForClaim(bubble.id) or BubbleController.waitsForLead(bubble.id) then
		ask.skip(ASK)
		return
	end
	-- (calmCards) the line's turn came but the player is no longer free: it waits for the next calm
	if CalmCardRules.holds(bubble.id, LiveFlags.isOn) and not CalmCardRules.free(calmLook()) then
		ask.skip(ASK)
		return
	end
	show(bubble, function()
		ask.done(ASK, "closed")
	end)
	task.delay(ASK_UP_SECONDS, function()
		if UI.shownBubble() == bubble then
			UI.hideBubble()
		end
	end)
end

local function check()
	checkTrail()
	if not LiveFlags.isOn(BubbleRules.FLAG) then
		UI.hideBubble()
		return
	end
	local now = os.clock()
	-- (calmCards) how long the player has been free; nothing is read with the switch off
	calmSince = if LiveFlags.isOn(CalmCardRules.FLAG)
		then CalmCardRules.track(calmSince, calmLook(), now)
		else nil
	if chaining or UI.bubbleShown() then
		freeSince = now -- a bubble just going is no free screen (Review-QA on #300)
		return
	end
	if UI.bubbleBlocked() or catInTub() or FloorTrail.isShown() then
		freeSince = now
		return
	end
	if now - freeSince < SETTLE_SECONDS then
		return
	end
	local bubble = due()
	if bubble == nil then
		return
	end
	if
		CalmCardRules.holds(bubble.id, LiveFlags.isOn) and not CalmCardRules.ready(calmSince, now)
	then
		return -- (calmCards) the player has not stood free long enough yet
	end
	if RecapPickWideRules.waitsForWash(bubble.id, washes, LiveFlags.isOn) then
		return -- (recapPickWide, issue 3212) no guide card at join: it waits for the visit's first finished wash
	end
	if waitsForClaim(bubble.id) then
		return -- (cardAfterClaim) the first quest's Claim comes before any guide card
	end
	if BubbleController.waitsForLead(bubble.id) then
		return -- (leadCalm) so does a quest that leads by itself
	end
	if ask ~= nil and ask.on() and not BubbleRules.OPENING[bubble.id] then
		if ask.shown() ~= ASK then
			ask.want(ASK, showAsked, UI.hideBubble)
		end
		return
	end
	show(bubble, nil)
end

-- A cat landed in the tub: any bubble still up goes, and the first that needs a dryer not built makes "Wet cat!" due
-- for after its wash.
local function onCatReady(_catId: unknown, _kind: unknown, _needs: unknown, locked: unknown)
	UI.hideBubble()
	if type(locked) == "table" and table.find(locked :: { unknown }, "wet") then
		happened.wetCat = true
	end
end

-- The customers at the door: the first one makes "First customer!" due.
local function onQueue(kinds: unknown)
	if type(kinds) == "table" and #(kinds :: { unknown }) > 0 then
		happened.firstCustomer = true
		for _, kind in kinds :: { unknown } do
			if type(kind) == "string" and CatRules.rarityOf(kind) == CatRules.SPECIAL then
				happened.special = true -- contextAsks: "A special visitor!"
			end
		end
	end
end

local function onBuilds(rawBuilds: unknown, rawBuilt: unknown)
	builds = BuildRules.cleanBuilds(rawBuilds)
	table.clear(built)
	if type(rawBuilt) == "table" then
		for _, id in rawBuilt :: { unknown } do
			if type(id) == "string" and BuildRules.ITEMS[id] then
				built[id] = true
			end
		end
	end
	haveBuilds = true
end

function BubbleController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	ask = controllers.AskController
	carry = controllers.CarryController
end

function BubbleController.Start()
	Remotes.event("CatReady").OnClientEvent:Connect(onCatReady)
	Remotes.event("CustomerQueue").OnClientEvent:Connect(onQueue)
	Remotes.event("Builds").OnClientEvent:Connect(onBuilds)
	Remotes.event("BuildFinished").OnClientEvent:Connect(function(rawId: unknown)
		if type(rawId) == "string" and BuildRules.ITEMS[rawId] then
			happened.stationReady = true
		end
	end)
	Moments.ScrubStart:Connect(function()
		stopTrail()
	end)
	-- (showMeArrow) the guided row lit again as its window opens, and a press on it ends the guide
	UI.onOpened(function(name: string)
		local g = guided
		if g and name == g.window and g.kind and g.row then
			Guide.Build.light(g.kind, g.row)
		end
	end)
	UI.onBuildPress(function(kind: string, id: string)
		local g = guided
		if g and g.kind == kind and g.row == id then
			endGuide()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(GUIDE_CHECK_SECONDS)
			checkGuide()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			check()
		end
	end)
end

return BubbleController
