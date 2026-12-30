--!strict
-- SpaService: one cat's visit per player, server authoritative. It hands out a cat, checks each step the client
-- reports (scrub, brush strokes, bow, photo) against SpaRules and pays the photo coins once, into the save.
-- The client only reports what the player did; it never says how many coins. Behind `scrubPrototype`.
-- Cats live in memory only: a rejoin starts a fresh cat. Coins are saved through DataService.
--
-- Customers (behind `customers` as well): each player has a queue of QUEUE_SIZE customers at the door, each
-- holding a cat rolled from CatRules. The next cat comes from the front of the queue and the queue refills at
-- once, so it is never empty. The photo hands the cat back: the customer pays CatRules.pay (coins plus tip)
-- and stars instead of PHOTO_COINS. The first customer of a save (no stars yet) always brings a common cat, or with
-- `firstEpic` (issue 4732) FirstEpicRules' Epic cat.
-- With `queuePick` on as well, the player may pick which waiting customer is next (RequestPickCustomer, #201): it
-- only reorders the line, so it can never reroll or skip paying for a cat.
-- With `sudsWash` on, a brand new save's first cat is the opening's kitten (SudsRules, #285): ahead of strays and
-- customers, no bows, a 3 star score that is never added to the save, and nothing paid. His photo names him Suds.
-- With `openingBox` on too, he waits in the box from the opening scene: no cat comes until the player taps the box
-- (RequestOpenBox), which the save remembers, so the scene never plays again once he is out.
-- With `customerCarry` on too (claim #406), a customer's cat stays in its carrier with the front customer until the
-- player takes it (RequestTakeCat) and goes into the tub only when the player puts it there (RequestPlaceCat); the
-- Player attribute CarryRules.ATTRIBUTE says where it is. Until then the client gets no CatReady, so no wash starts.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local ArrivalRules = require(Shared:WaitForChild("ArrivalRules"))
local BenchSave = require(Shared:WaitForChild("BenchSave"))
local BowRules = require(Shared:WaitForChild("BowRules"))
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local DayRules = require(Shared:WaitForChild("DayRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local EventRules = require(Shared:WaitForChild("EventRules"))
local FiveStarRules = require(Shared:WaitForChild("FiveStarRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local HeartRules = require(Shared:WaitForChild("HeartRules"))
local HiddenMarkRules = require(Shared:WaitForChild("HiddenMarkRules"))
local LatePayRules = require(Shared:WaitForChild("LatePayRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Passes = require(Shared:WaitForChild("Passes"))
local PickToolRules = require(Shared:WaitForChild("PickToolRules"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SpaRarerRules = require(Shared:WaitForChild("SpaRarerRules"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))
local SpecialRules = require(Shared:WaitForChild("SpecialRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
local ToolRules = require(Shared:WaitForChild("ToolRules"))
local VisitRules = require(Shared:WaitForChild("VisitRules"))
local WashDraft = require(Shared:WaitForChild("WashDraft"))
local WashPace = require(Shared:WaitForChild("WashPace"))
local WashTimingRules = require(Shared:WaitForChild("WashTimingRules"))
local WindowRules = require(Shared:WaitForChild("WindowRules"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))
local OPENING_BONUS_FLAG = "openingBonus" -- WorkerRules.OPENING_FLAG: the first customer tops up to Jo (issue 913)

local CheckinService = require(script.Parent:WaitForChild("CheckinService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local DayService = require(script.Parent:WaitForChild("DayService"))
local EventService = require(script.Parent:WaitForChild("EventService"))
local FigureService = require(script.Parent:WaitForChild("FigureService"))
local IndexService = require(script.Parent:WaitForChild("IndexService"))
local LikeAskService = require(script.Parent:WaitForChild("LikeAskService"))
local MascotService = require(script.Parent:WaitForChild("MascotService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassService = require(script.Parent:WaitForChild("PassService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local PlotService = require(script.Parent:WaitForChild("PlotService"))
local RareShoutService = require(script.Parent:WaitForChild("RareShoutService"))
local SpaRarerService = require(script.Parent:WaitForChild("SpaRarerService"))
local StationService = require(script.Parent:WaitForChild("StationService"))
local SupplyService = require(script.Parent:WaitForChild("SupplyService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local VisitService = require(script.Parent:WaitForChild("VisitService"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))
local WindowService = require(script.Parent:WaitForChild("WindowService"))

local FLAG = "scrubPrototype"
local CUSTOMERS_FLAG = "customers"
local HELPER_WAIT_FLAG = "helperWait" -- (issue 2893) a helper's customer waits in the waiting area too
local STRAYS_FLAG = "strays"
local PICK_FLAG = "queuePick"
local RECAP_FLAG = "recapCard"
-- Per cat toasts that repeat what the screen shows (the coin counter, the recap card, the line) are left out (issue 743)
local QUIET_FLAG = "helperPopups"
local QUEUE_SIZE = SpaRules.QUEUE_SIZE
local BOARD_LIT = "ChanceBoardLit" -- Player attribute: true once a customer has been served, so the board shows
local MAX_CAT_ID = 2 ^ 31
local OWNER_WAIT_SECONDS = 3 -- the opening replay's owner check, at most this long after the save loads

local SpaService = {}

-- Fired once for each customer's cat the player washed by hand and was paid for: (player, facts), the facts by quest
-- kind (QuestRules.Facts) for the quest book (QuestService, issue 516).
SpaService.washed = (require(Shared:WaitForChild("Signal")) :: any).new()

local cats: { [Player]: SpaRules.Cat } = {}
local nextId: { [Player]: number } = {}
local lastSeq: { [Player]: number } = {} -- the newest report number each client sent
local queues: { [Player]: { string } } = {} -- customers waiting at the door, front first
-- What each waiting customer brings, in the same order as queues: rolled when the customer joins the line, so the
-- card shows it before the pick, and moved with the customer on a pick.
type Order = {
	needs: { CatRules.Need }, -- what the cat needs (#267)
	dirt: number, -- its dirt level (DirtRules, switch dirtLevels)
	since: number, -- server time the customer's heart bar started full (HeartRules, switch heartBar)
	lasts: number, -- seconds from full to empty, fixed when they join
	span: number?, -- (barsMove) the bar's own length, before it was made longer to end clear of the others
	early: boolean?, -- picked to go next while their bar was still nearly full (switch queuePick)
	heartLeft: number?, -- (fiveStars) the share of their bar left when they were picked to go next
	reservedUntil: number?, -- os.clock() until which the player's pick is kept from the workers (worker.reserve)
	special: boolean?, -- a special visitor (SpecialRules, switch specialVisitors): only the player washes their cat
	tutorial: boolean, -- one of a new spa's first customers (HeartRules.TUTORIAL_STARS_CUSTOMERS)
	-- (switch doorFlagsKept, issue 2954) a door customer sent back to the line by a take keeps the early and heart
	-- flags they had at the door; their fresh bar no longer earns them again
	kept: boolean?,
	-- (switch helperReach, issues 4194 and 4195) os.clock() until which a helper on the way to the counter has this
	-- cat claimed: the other helpers leave it, the player may still take it
	helperUntil: number?,
	wash: any?, -- (switch washOwn, issue 4428) a wash given up: its clock and hidden mark (WashOwnRules.Kept)
}
local queueOrders: { [Player]: { Order } } = {}
-- (switch benchGrow) os.clock() when the next customer may join a line that is short of its bench size
local refillAt: { [Player]: number } = {}
local KEPT_FLAG = "doorFlagsKept" -- (issue 2954)
-- Whether `order`, picked or taken at server time `now`, earns the early bonus: its pick counts, and a door customer
-- sent back to the line keeps what they had (issue 2954) instead of a fresh full bar earning it again.
local function earlyOf(order: Order, now: number): boolean
	if order.kept == true then
		return order.early == true
	end
	return order.early == true or HeartRules.early(order.since, order.lasts, now)
end
local DROP_FLAG = "dropButton" -- (issue 1981) the HUD's Drop button puts a carried cat back from anywhere
local arrivals: { [Player]: ArrivalRules.Clock } = {} -- (switch arrivalClock, issue 2000) each player's arrival clock
-- The save's play time when it loaded and the os.clock() then, for the heart bars' first minutes.
local playBase: { [Player]: { play: number, at: number } } = {}
-- Whether the last heart tick was still in the first minutes (no cat leaves), to see the moment they end.
local noLeaveWas: { [Player]: boolean } = {}
local handedOut: { [Player]: number } = {} -- cats handed out this session, for the stray turns
-- Asked for a cat before the save loaded while sudsWash is on: answered once it loads, so a slow load can never hand
-- a brand new player a customer's cat in place of the kitten.
local waiting: { [Player]: boolean } = {}
-- The save-loaded step below has finished for this player (the owner replay is applied), so a parked ask may run.
local loadDone: { [Player]: boolean } = {}
local random = Random.new()
-- (hiddenMarks, issue 3094) the mark the cat in the tub hides this wash, rolled once when it sits in the tub (sendCat)
local hiddenMark: { [SpaRules.Cat]: string } = setmetatable({}, { __mode = "k" }) :: any
-- (washOwn, issue 4428) Another cat comes into the record `cat` (a take from the counter, a put back): it goes on with
-- its own started wash `kept`, or starts fresh. A mark already shown was the cat before's.
local function loadWash(player: Player, cat: SpaRules.Cat, kept: any?)
	local WashOwnRules = require(Shared:WaitForChild("WashOwnRules"))
	if not LiveFlags.isOn(WashOwnRules.FLAG) then
		return
	end
	hiddenMark[cat] = WashOwnRules.load(cat, kept) :: any
	if player:GetAttribute(HiddenMarkRules.ATTRIBUTE) ~= nil then
		player:SetAttribute(HiddenMarkRules.ATTRIBUTE, nil)
	end
end
-- Where each player's customer cat is while it is carried in (switch customerCarry): "door" with the front customer,
-- "arms" while carried; nil once it is in the tub, or for a cat that is never carried.
local carrying: { [Player]: CarryRules.Where } = {}
-- (switch catBack, issue 1930) while a cat taken from a counter place behind the front is in the arms: the entry it
-- was taken from, its own order, and the order of the cat that went from the door to the front of the line
local takenFrom: { [Player]: { entry: number, order: any, front: any } } = {}
local washHeld: { [Player]: number } = {} -- (switch washPause) server time of the last tick that held the bars
-- (washPause's cap) per player: the cat whose wash holds the bars, when its hold first began, how long it has held them
-- in all, and the server time of the player's last wash input. (holdPauses) Also each phase between washes, by its
-- cat (nil: none out yet) and phase (HeartRules.phase).
type HoldRecord = { cat: SpaRules.Cat?, phase: HeartRules.Phase, from: number, held: number }
local washHold: { [Player]: HoldRecord } = {}
local washInputAt: { [Player]: number } = {}
local tookCat: { [Player]: boolean } = {} -- (holdPauses) the player has had a cat in arms or tub this session
-- (switch pickTool, issue 1752) per player: the cat in their tub and the seconds its tools waited to be picked up,
-- which come off that wash's hand work (PickToolRules.Clock)
local pickClocks: { [Player]: { cat: SpaRules.Cat, clock: PickToolRules.Clock } } = {}
-- Special visitors (switch specialVisitors): when the next is due, in seconds of play, and the cat of one who is due
-- and joins the line at its next free place (the back, as any new customer), so the line never grows past its size.
local visitorDue: { [Player]: number } = {}
local visitorPending: { [Player]: string } = {}
local visitedThisSession: { [Player]: boolean } = {}

-- (switch firstEpic, issue 4732) The Epic cat this save's first customer brings, or nil when it is not owed (one was
-- served, or it is out already). `handing`: the cat out now is being replaced, so it does not count. The devices read
-- its name off the player until it is paid for.
local function firstEpicFor(player: Player, handing: boolean): string?
	local rules = require(Shared:WaitForChild("FirstEpicRules"))
	if not LiveFlags.isOn(rules.FLAG) then
		return nil
	end
	local save = DataService.get(player)
	local cat = cats[player]
	local kind = rules.kind(CatRules.roster()[rules.RARITY])
	local out = if cat and not handing then cat.kind else nil
	if kind == nil or not rules.due(true, if save then save.stars else nil, kind, out) then
		return nil
	end
	CatRules.using(kind) -- (catStash) its models are brought back as a rolled cat's are
	player:SetAttribute(rules.ATTRIBUTE, kind)
	return kind
end

local function rollCustomer(player: Player): string
	local save = DataService.get(player)
	local queue = queues[player]
	-- The first customer of a save is common: no stars yet and nobody queued ahead of them.
	local first = (save == nil or save.stars <= 0) and (queue == nil or #queue == 0)
	local epic = if first then firstEpicFor(player, false) else nil
	if epic then
		return epic
	end
	-- (switch spaRarer, issue 5218) the Legendary that comes once after Spa Level 2
	local legend = if first then nil else SpaRarerService.take(player, queue or {})
	if legend then
		return legend
	end
	-- (switch doorSign) the built Spa Sign moves a share of each roll one rarity up, as the board shows
	local rarer = if save then BuildRules.catalogueRarer(save.stations, LiveFlags.isOn) else 0
	-- (switch petPerks) and so do the pets beside the player, under their own cap
	rarer += PetService.perks(player).rarer
	-- (switch liveEvents, issue 1399) a live event's rare rush, or (switch dayEvents, issue 1576) Lucky Day's, as
	-- the board shows it
	local tier = if save then SpaRarerRules.tier(save.stars, save.stations, LiveFlags.isOn) else 1
	local rush = DayRules.rush(DayService.current(), EventService.value("rareRush"))
	-- (switch spaSupplies, issue 1615) a readied Catnip Bubble Bomb: this customer's cat is Rare or better, by the
	-- same chances among those. It is spent only when such a cat can come at all, and never on a save's first.
	local atLeast: string? = nil
	if
		not first
		and SupplyService.isReady(player, SupplyRules.BOMB)
		and CatRules.rollsFrom(tier, rarer, rush, SupplyRules.BOMB_FROM)
		and SupplyService.use(player, SupplyRules.BOMB)
	then
		atLeast = SupplyRules.BOMB_FROM
		local words = SupplyRules.bombWords(LiveFlags.isOn)
		if words then
			NetService.notice(player, words)
		end
	end
	return CatRules.roll(function()
		return random:NextNumber()
	end, first, tier, rarer, rush, atLeast)
end

local function nextNumber(): number
	return random:NextNumber()
end

-- A cat's dirt level (DirtRules): rolled by rarity. In a new spa's first line (no serve yet), `place` is the
-- customer's place in it, so the tutorial's first two customers get DirtRules.TUTORIAL's easy levels.
local function rollDirt(player: Player, kind: string, place: number): number
	local save = DataService.get(player)
	local fresh = save == nil or save.stars <= 0
	return DirtRules.roll(kind, nextNumber, if fresh then place else nil, LiveFlags.isOn)
end

-- A cat's needs: with dirt levels on, its rarity's plus its level's; otherwise its rarity's plus the later needs whose
-- switches are on, by chance (WashDraft, #267).
local function rollNeeds(kind: string, dirt: number): { CatRules.Need }
	if LiveFlags.isOn(DirtRules.FLAG) then
		return DirtRules.needs(kind, dirt)
	end
	return CatRules.rollNeeds(kind, nextNumber, LiveFlags.isOn)
end

-- The orders beside the player's door queue, kept as long as the queue.
local function ordersFor(player: Player): { Order }
	local list = queueOrders[player]
	if list == nil then
		list = {}
		queueOrders[player] = list
	end
	return list :: { Order }
end

-- Seconds this save has been played, this session included (0 before it loads).
local function played(player: Player): number
	local base = playBase[player]
	if base == nil then
		return 0
	end
	if AdHold.waiting(player) then
		return base.play -- (adHold, issue 3470) time behind Roblox's pre-roll ad is not play
	end
	return base.play + math.max(0, os.clock() - base.at)
end

-- How long a waiting customer's heart bar lasts: HeartRules' length, longer by the Build catalogue's patience
-- (switch buildCatalogue, issue 1374: the Front Garden and the Fish Tank, capped in CatalogueRules).
local function lastsFor(player: Player, kind: string): number
	local lasts = HeartRules.lasts(
		kind,
		played(player),
		LiveFlags.isOn(HeartRules.SHORT_FLAG),
		LiveFlags.isOn(HeartRules.FAST_FLAG)
	)
	if SpaRarerService.keeps(player, kind) then
		-- (spaRarer, issue 5351) the promised Legendary waits as long as a special visitor
		lasts = math.max(lasts, SpaRarerRules.lasts(LiveFlags.isOn(HeartRules.FAST_FLAG)))
	end
	local save = DataService.get(player)
	if save == nil then
		return lasts
	end
	local _, patience = BuildRules.cataloguePerks(save.stations, LiveFlags.isOn)
	-- (switch petPerks) the pets beside the player add theirs, under their own cap
	return lasts * (1 + patience + PetService.perks(player).patience)
end

-- A new customer's order for a cat of `kind`, joining the line now at `place`.
-- Where the bar of the order last in `orders` ends (server time), or nil for an empty line.
local function lastEnds(orders: { Order }): number?
	local last = orders[#orders]
	return if last and LiveFlags.isOn(HeartRules.SPACING_FLAG) then last.since + last.lasts else nil
end

-- The start of a bar of `lasts` seconds joining the line `orders` at `now`: now with barSpacing off; with it on, a
-- stagger after the bar at the back (HeartRules.spacedSince), or with barSpread (issue 2000) only as late as keeps
-- its end a stagger clear of every other bar's end (HeartRules.spreadSince). With barsMove (issue 4183) on top of
-- barSpread the bar starts now and is that much longer instead, so it never stands full and still: also returned is
-- the bar's length.
local function barStart(now: number, lasts: number, orders: { Order }): (number, number)
	if LiveFlags.isOn(HeartRules.SPACING_FLAG) and LiveFlags.isOn(HeartRules.SPREAD_FLAG) then
		local ends: { number } = {}
		for _, order in orders do
			table.insert(ends, order.since + order.lasts)
		end
		if LiveFlags.isOn(HeartRules.MOVE_FLAG) then
			return now, HeartRules.spreadLasts(now, lasts, ends)
		end
		return HeartRules.spreadSince(now, lasts, ends), lasts
	end
	return HeartRules.spacedSince(now, lasts, lastEnds(orders)), lasts
end

-- (switch dirtyGoal, issue 3369) Whether the save's current goal is "Wash a dirty cat" (a dirt level 3 or 4 cat
-- washed by hand), so a muddy cat must come up for it to finish. `flag` is the asking switch: dirtyGoal, or mudSure.
local function goalWantsMud(save: SaveSchema.Save, flag: string?): boolean
	local GuideRules = require(Shared:WaitForChild("GuideRules")) -- here: this module is near the local limit
	local guide = save.guide
	if not LiveFlags.isOn(flag or GuideRules.MUD_FLAG) or not LiveFlags.isOn(GuideRules.FLAG) then
		return false
	end
	if type(guide) ~= "table" then
		return false
	end
	local step = GuideRules.stepNow(guide.at, LiveFlags.isOn)
	return step ~= nil
		and step.id == GuideRules.DIRTY_STEP
		and GuideRules.available(step, LiveFlags.isOn)
end

-- A new customer's order for a cat of `kind`, joining the line now at `place`, behind `orders`. Its bar ends a
-- stagger after the one ahead (HeartRules.spacedSince), so customers who join together do not leave together.
local function newOrder(player: Player, kind: string, place: number, orders: { Order }): Order
	local dirt = rollDirt(player, kind, place)
	local save = DataService.get(player)
	local fresh = save == nil or save.stars <= 0
	if dirt < 3 and save ~= nil and not fresh and goalWantsMud(save) then
		-- (dirtyGoal) the goal needs a muddy cat: one in the line is enough, so the rest roll as usual
		local waiting = false
		for _, order in orders do
			waiting = waiting or order.dirt >= 3
		end
		if not waiting then
			dirt = 3
		end
	end
	if SpaRarerService.keeps(player, kind) then
		dirt = SpaRarerRules.DIRT -- (spaRarer) the scripted Legendary is never the longest wash
	end
	local span = lastsFor(player, kind)
	local since, lasts = barStart(Workspace:GetServerTimeNow(), span, orders)
	local needs = rollNeeds(kind, dirt)
	local FirstEpicRules = require(Shared:WaitForChild("FirstEpicRules"))
	if
		fresh and FirstEpicRules.isCat(true, player:GetAttribute(FirstEpicRules.ATTRIBUTE), kind)
	then
		needs = FirstEpicRules.needs(needs) -- (firstEpic) the wash a common cat's would be
	end
	return {
		needs = needs,
		dirt = dirt,
		since = since,
		lasts = lasts,
		span = span,
		tutorial = fresh and place <= HeartRules.TUTORIAL_STARS_CUSTOMERS,
	}
end

-- How many customers wait on the player's bench now: QUEUE_SIZE, or with benchGrow once the spa has served its first
-- customer, 3 plus one per built tub (BuildRules.benchSize, issue 515), or with counterSteps and buildLines 3 plus
-- one per built Counter step (BuildRules.counterPlaces). Until the tutorial ends (2:45 of play), with
-- tutorialBench, 1 and then 2 (SpaRules.tutorialBench), whether or not a customer was served.
local function benchSize(player: Player): number
	local save = DataService.get(player)
	local tutorial = if LiveFlags.isOn(SpaRules.TUTORIAL_BENCH_FLAG) and save
		then SpaRules.tutorialBench(played(player))
		else nil
	if tutorial then
		return tutorial -- bench.tutorialSize: 1, then 2 at 2:00, until the tutorial ends at 2:45
	end
	if not SpaRules.benchOn(LiveFlags.isOn) or save == nil or save.stars <= 0 then
		return QUEUE_SIZE
	end
	if BuildRules.counterStepsOn(LiveFlags.isOn) then
		-- (counterSteps) 3 places, and one more for each Counter step built
		return BuildRules.counterPlaces(save.stations, LiveFlags.isOn)
	end
	if LiveFlags.isOn(SpaRules.SIX_FLAG) then
		return SpaRules.MAX_QUEUE -- (benchSix, issue 1247) the full bench once the tutorial is over
	end
	return BuildRules.benchSize(save.stations, LiveFlags.isOn)
end

-- How many customers may wait now: benchSize less the customer still at the door holding their cat (switch
-- customerCarry), who stands on the first mat. So every waiting customer has a place of their own and is drawn: one
-- past the last mat would wait unseen with their heart bar running down (bug hunt B3, issue 595). The bench's size
-- the player sees (BenchSize) stays benchSize.
local function waitingSize(player: Player): number
	-- (switch catBack) a cat in the arms keeps its place too, so a take and a put back call nobody new; not for a new
	-- spa's first customer, who cannot be put back (onCatBack), so the first minute is as it was
	local save = DataService.get(player)
	local back = LiveFlags.isOn(CounterRules.BACK_FLAG) and save ~= nil and save.stars > 0
	return CounterRules.waiting(benchSize(player), carrying[player], back)
end

-- (switch benchGrow) Whether a customer may join now: always when the line is empty, else one each
-- bench.refillSeconds (6 less one per built tub) after the line came up short. With arrivalClock (issue 2000) the
-- arrival clock decides instead (ArrivalRules): slower, and an empty line waits too.
local function mayJoin(player: Player, length: number): boolean
	local save = DataService.get(player)
	if LiveFlags.isOn(ArrivalRules.FLAG) then
		-- (arrivalClock, issue 2000) arrivals come on the clock: never the moment a place empties, an empty counter
		-- included. A new spa's first customers are as they were, so the first minute does not change.
		if save == nil or save.stars <= 0 then
			return true
		end
		local clock = arrivals[player]
		if clock == nil then
			clock = ArrivalRules.new()
			arrivals[player] = clock
		end
		return ArrivalRules.may(
			clock :: ArrivalRules.Clock,
			os.clock(),
			BuildRules.arrivalSeconds(save.stations, LiveFlags.isOn)
		)
	end
	if not SpaRules.benchOn(LiveFlags.isOn) or length == 0 or save == nil or save.stars <= 0 then
		return true
	end
	local at = refillAt[player]
	if at == nil then
		refillAt[player] = os.clock() + BuildRules.refillSeconds(save.stations, LiveFlags.isOn)
		return false
	end
	if os.clock() < at then
		return false
	end
	refillAt[player] = nil
	return true
end

-- The player's door queue, filled to its bench size (benchSize), so there is always a customer waiting. With
-- `keepOnly` it only keeps the orders in step and lets nobody join: a newcomer must always go out with sendQueue, so
-- a caller that does not send (the heart bars, the workers' look at the line) never fills the line unseen (bug hunt
-- B4, issue 595: the line filled in tickHearts, then the bench loop saw it full and never sent it).
local function queueFor(player: Player, keepOnly: boolean?): { string }
	local queue = queues[player]
	if queue == nil then
		queue = {}
		queues[player] = queue
	end
	local q = queue :: { string }
	local o = ordersFor(player)
	-- out of step: roll what is missing, drop what is extra
	while #o < #q do
		table.insert(o, newOrder(player, q[#o + 1], #o + 1, o))
	end
	while #o > #q do
		table.remove(o)
	end
	local size = if keepOnly then 0 else waitingSize(player)
	while #q < size and mayJoin(player, #q) do
		local visitor = visitorPending[player]
		if visitor then
			-- a special visitor walks in: always the dirtiest, with the first one's long bar (SpecialRules); with
			-- specialSoon the first one's wash is a short one instead
			visitorPending[player] = nil
			local save = DataService.get(player)
			local sooner = LiveFlags.isOn(SpecialRules.SOON_FLAG)
			local first = save ~= nil
				and save.asks[SpecialRules.FIRST_DONE] ~= true
				and not (sooner and SpecialRules.washed(save.index) > 0)
			local span = if first
				then HeartRules.FIRST_SPECIAL_SECONDS
				else HeartRules.SECONDS.Special
			if LiveFlags.isOn(HeartRules.FAST_FLAG) then
				span = HeartRules.faster(span) -- (barsFaster) a special's bar too: "rush a special its fine"
			end
			local since, lasts = barStart(Workspace:GetServerTimeNow(), span, o)
			local dirt = SpecialRules.dirtFor(first, sooner, DirtRules.SPECIAL_LEVEL)
			local needs = rollNeeds(visitor, dirt)
			if first and sooner then
				needs = require(Shared:WaitForChild("FirstEpicRules")).needs(needs) -- no blow dry
			end
			table.insert(q, visitor)
			table.insert(o, {
				needs = needs,
				dirt = dirt,
				since = since,
				lasts = lasts,
				span = span,
				tutorial = false,
				special = true,
			})
			if not SpecialRules.announces(LiveFlags.isOn) then
				-- starOnly (issue 3281): no card; the star over the visitor says it, with a red mark the first time
				player:SetAttribute(SpecialRules.FIRST_ATTRIBUTE, first)
			elseif LiveFlags.isOn(BubbleRules.CONTEXT_FLAG) then
				-- contextAsks (issue 877): our card with the visitor's portrait; Suds's guide card trails the way
				NetService.notice(
					player,
					`A special visitor brought {CatRules.displayName(visitor)}! Only you can wash them`,
					nil,
					visitor
				)
			else
				NetService.notice(player, "A special visitor is here! Only you can wash their cat")
			end
			continue
		end
		local promised = player:GetAttribute(SpaRarerRules.ATTRIBUTE)
		local kind = rollCustomer(player)
		local named: unknown = player:GetAttribute(SpaRarerRules.ATTRIBUTE)
		local place = if promised == nil and type(named) == "string"
			then table.find(q, named)
			else nil
		if place then
			-- (spaRarer, issue 5351) one who waited already is the promised Legendary now: its bar starts again, long
			local span = lastsFor(player, q[place])
			o[place].since, o[place].lasts, o[place].span = Workspace:GetServerTimeNow(), span, span
		end
		table.insert(q, kind)
		table.insert(o, newOrder(player, kind, #q, o))
	end
	local clock = arrivals[player]
	if clock and not keepOnly and #q >= size then
		ArrivalRules.full(clock) -- (arrivalClock) no free place: the count toward the next arrival stops
	end
	return q
end

-- The opening replay for timing on a real phone (switch openingReplay): the game's owner only. Their kitten's stage
-- is set back to none as their save loads, and the stars and residents that would make it an old save are ignored,
-- so the box and the kitten come again on every join. Checked as the player joins, while the save loads.
local isOwner: { [Player]: boolean } = {}

local function checkOwner(player: Player)
	LiveFlags.waitForRead()
	if not LiveFlags.isOn(SudsRules.REPLAY_FLAG) then
		return
	end
	if player.Parent ~= Players then
		return
	end
	if RunService:IsStudio() then
		isOwner[player] = true
		return
	end
	local ok, owner = pcall(function(): boolean
		if game.CreatorType == Enum.CreatorType.Group then
			local info = GroupService:GetGroupInfoAsync(game.CreatorId)
			local owner = if type(info) == "table" then info.Owner else nil
			return type(owner) == "table" and owner.Id == player.UserId
		end
		return player.UserId == game.CreatorId
	end)
	if player.Parent ~= Players then
		return -- (issue 2948) left during the lookup: the leave already cleared isOwner
	end
	isOwner[player] = ok and owner == true
end

local function replaying(player: Player): boolean
	return isOwner[player] == true
		and LiveFlags.isOn(SudsRules.REPLAY_FLAG)
		and LiveFlags.isOn(SudsRules.FLAG)
end

-- Whether this player's next cat is the opening's kitten (switch sudsWash).
local function sudsNext(player: Player): boolean
	local save = DataService.get(player)
	if save == nil then
		return false
	end
	if replaying(player) and SudsRules.cleanStage(save.suds) < SudsRules.DONE then
		return true
	end
	return SudsRules.isNext(save.suds, save.stars, #WindowService.residents(player), LiveFlags.isOn)
end

-- Whether the kitten is still in the box (switch openingBox): the server hands out no cat until it is opened.
local function inBox(player: Player): boolean
	local save = DataService.get(player)
	if save == nil then
		return false
	end
	if
		replaying(player)
		and LiveFlags.isOn(SudsRules.BOX_FLAG)
		and SudsRules.cleanStage(save.suds) == SudsRules.NONE
	then
		return true
	end
	return SudsRules.waitsForBox(
		save.suds,
		save.stars,
		#WindowService.residents(player),
		LiveFlags.isOn
	)
end

-- Shows the player's client where the carried cat is (nil: not carried, or in the tub).
local function hasAsset(name: string): boolean
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	return assets ~= nil and assets:FindFirstChild(name) ~= nil
end

-- Marks what is in the player's arms on their character, so every other player's game can draw it (switch
-- carryShared, Motion-FX): a customer's cat once taken, or Suds from the box opening until he is in the tub.
local function showHeld(player: Player)
	local character = player.Character
	if character == nil then
		return
	end
	local model: string?, held: string? = nil, nil
	local dirt: number? = nil
	local cat = cats[player]
	if carrying[player] == "arms" and cat and cat.kind then
		model, held =
			CarryRules.modelName(cat.kind :: string, hasAsset, LiveFlags.isOn(CarryRules.LOAF_FLAG))
		-- (switch heldDirt, issue 1153) so every game trims the held copy to this cat's own dirt level
		dirt = if LiveFlags.isOn(CarryRules.DIRT_FLAG) then DirtRules.levelOf(cat.dirt) else nil
	elseif player:GetAttribute(SudsRules.BOX_ATTRIBUTE) == false then
		local loaf = SudsRules.asset("_Dirty_Loaf", hasAsset)
		if hasAsset(loaf) then
			model, held = loaf, "loaf"
		else
			model, held = SudsRules.asset("_Dirty_Sit", hasAsset), "sit"
		end
	end
	character:SetAttribute(CarryRules.CHARACTER_CAT, model)
	character:SetAttribute(CarryRules.CHARACTER_HELD, held)
	character:SetAttribute(CarryRules.CHARACTER_DIRT, dirt)
end

local function sayCarry(player: Player, kind: string?)
	local where = carrying[player]
	-- (switch walkSteady, issue 3213) a cat at the door or in the arms: its kind is said first, so no device ever
	-- sees "arms" with the kind of the cat that stood at the front (a pick from the counter swaps the kind). The
	-- client lifted that cat, then started the carry over for the right one and dropped a Next cat tap's walk.
	if where ~= nil and LiveFlags.isOn("walkSteady") then
		player:SetAttribute(CarryRules.KIND_ATTRIBUTE, kind)
	end
	player:SetAttribute(CarryRules.ATTRIBUTE, where)
	player:SetAttribute(CarryRules.KIND_ATTRIBUTE, if where then kind else nil)
	showHeld(player)
end

local function newCat(player: Player): SpaRules.Cat
	-- (switch spaSupplies) a Speedy Soap's quick hands end with the wash they were on
	if player:GetAttribute(SupplyRules.SPEED_ATTRIBUTE) ~= nil then
		player:SetAttribute(SupplyRules.SPEED_ATTRIBUTE, nil)
	end
	takenFrom[player] = nil
	if player:GetAttribute(HiddenMarkRules.ATTRIBUTE) ~= nil then
		player:SetAttribute(HiddenMarkRules.ATTRIBUTE, nil) -- (hiddenMarks) the last cat's mark goes with it
	end
	local where = carrying[player]
	if where then
		-- a customer still holding a cat that is being replaced hands it over and leaves (Review-QA's nit on #408)
		local old = cats[player]
		if where == "door" and old and old.kind then
			FigureService.served(player, old.kind :: string)
		end
		carrying[player] = nil
		sayCarry(player, nil)
	end
	local id = (nextId[player] or 0) + 1
	nextId[player] = id
	local cat = SpaRules.newCat(id, os.clock())
	cat.brushStrokes = WashPace.pace(LiveFlags.isOn).brushStrokes -- the kitten's too (switch washPace)
	if sudsNext(player) then
		-- The kitten comes first and is nobody's: he takes no customer from the line and no stray turn.
		cat.kind = SudsRules.NAME
		cat.mascot = true
		cat.needs = table.clone(SudsRules.NEEDS)
		cats[player] = cat
		return cat
	end
	local count = handedOut[player] or 0
	handedOut[player] = count + 1
	local save = DataService.get(player)
	-- The Pro Brush (switch proBrush, #267) brushes the tangles out in fewer strokes; the save says who owns it.
	local tools: { [string]: boolean } = if save then save.tools else {}
	cat.brushStrokes = ToolRules.brushStrokes(
		WashPace.pace(LiveFlags.isOn).brushStrokes, -- 8 with the switch washPace (issue 865), else 3
		function(toolId: string): boolean
			return tools[toolId] == true
		end,
		LiveFlags.isOn
	)
	if LiveFlags.isOn(STRAYS_FLAG) and save then
		local residents = #WindowService.residents(player)
		local brandNew = save.stars <= 0 and residents == 0
		if WindowRules.isStrayTurn(count, residents, brandNew) then
			-- A stray waits at the back door; a brand new player's first one is common.
			cat.kind = CatRules.roll(function()
				return random:NextNumber()
			end, brandNew, SpaRarerRules.tier(save.stars, save.stations, LiveFlags.isOn))
			cat.stray = true
			cat.dirt = DirtRules.roll(
				cat.kind :: string,
				nextNumber,
				if brandNew then 1 else nil,
				LiveFlags.isOn
			)
			cat.needs = rollNeeds(cat.kind :: string, cat.dirt :: number)
			cats[player] = cat
			return cat
		end
	end
	if LiveFlags.isOn(CUSTOMERS_FLAG) then
		-- The front customer hands over their cat; queueFor refills the line when it is next read.
		local line = queueFor(player)
		-- (firstEpic) the first cat a save is handed is its Epic, also when the one that came before was given up or
		-- replaced unwashed and somebody else stands in front by now
		local epic = firstEpicFor(player, true)
		if epic and line[1] ~= epic then
			table.insert(ordersFor(player), 1, newOrder(player, epic, 1, {}))
			table.insert(line, 1, epic)
		end
		cat.kind = table.remove(line, 1)
		local order = table.remove(ordersFor(player), 1)
		if order then
			cat.needs = order.needs
			cat.dirt = order.dirt
			cat.tutorial = order.tutorial
			cat.special = order.special
			-- picked or taken while the heart bar was still nearly full: the early bonus (switch heartBar)
			cat.early = earlyOf(order, Workspace:GetServerTimeNow())
			-- (fiveStars) how full the bar was at the pick-up, for the heart star
			cat.heartLeft = order.heartLeft
				or HeartRules.left(order.since, order.lasts, Workspace:GetServerTimeNow())
			loadWash(player, cat, order.wash) -- (washOwn) a cat given up before goes on with its own clock
		end
		if CarryRules.carried(cat.kind, cat.stray, cat.mascot, LiveFlags.isOn) then
			-- (switch customerCarry) the customer stays at the front holding their cat until the player takes it
			carrying[player] = "door" -- CarryRules.DOOR
		else
			FigureService.served(player, cat.kind :: string) -- that customer's figure leaves the line
		end
		Telemetry.onboarding(player, "first_customer")
	end
	cats[player] = cat
	return cat
end

-- Tells the client a dirty cat is in the tub; for a customer's cat, which cat, its needs and the needs whose
-- station is not built yet. Last, the brush strokes this cat takes (fewer with the Pro Brush), so the client
-- counts the same strokes as the server.
local quickCut: { [SpaRules.Cat]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- (brushQuick)

-- (washThorough, issue 5160) Whether `cat` gets the longer wash: never one of a new save's first cats.
local function thoroughFor(save: any, cat: SpaRules.Cat): boolean
	if save == nil or cat.mascot then
		return false
	end
	local profile, badges = save.profile, save.badges
	return require(Shared:WaitForChild("WashThoroughRules")).long(save.stars, {
		if type(profile) == "table" and type(profile.all) == "table"
			then profile.all.washes
			else nil,
		if type(badges) == "table" then badges.washes else nil,
	})
end

local function sendCat(player: Player, cat: SpaRules.Cat)
	local kind = cat.kind
	if kind == nil then
		NetService.fire(player, "CatReady", cat.id, nil, nil, nil, nil, cat.brushStrokes)
		return
	end
	local WashOwnRules = require(Shared:WaitForChild("WashOwnRules"))
	local own = LiveFlags.isOn(WashOwnRules.FLAG)
	if own then
		-- (washOwn) the hand work and the soap are this time in the tub's
		cat.washSeconds, cat.supply = nil, nil
		if player:GetAttribute(SupplyRules.SPEED_ATTRIBUTE) ~= nil then
			player:SetAttribute(SupplyRules.SPEED_ATTRIBUTE, nil)
		end
	end
	if own or cat.washFrom == nil then
		-- (switch spaSupplies, issue 1615) a Speedy Soap readied by now is on this wash: its hand steps go quicker
		-- (ScrubController reads the attribute), and the use is spent when the wash pays
		if not cat.mascot and not cat.stray and SupplyService.isReady(player, SupplyRules.SOAP) then
			cat.supply = SupplyRules.SOAP
			player:SetAttribute(SupplyRules.SPEED_ATTRIBUTE, SupplyRules.SPEED)
		end
	end
	if cat.washFrom == nil then
		cat.washFrom = os.clock() -- in the tub: the wash grade's clock starts (HeartRules)
		-- (hiddenMarks, issue 3094) once per cat: does this wash hide the cat's mark under its mud? Washing only, no
		-- Robux, item or pass changes the chance. Never the kitten's or a tutorial customer's cat.
		if LiveFlags.isOn(HiddenMarkRules.FLAG) and not cat.mascot and not cat.tutorial then
			local mark = HiddenMarkRules.roll(kind, function(): number
				return random:NextNumber()
			end, CatRules.isSpecial)
			if mark then
				hiddenMark[cat] = mark
			end
		end
	end
	local save = DataService.get(player)
	local needs = CatRules.liveNeeds(cat.needs or CatRules.needs(kind), LiveFlags.isOn)
	local locked = CatRules.lockedNeeds(needs, if save then save.stations else {}, LiveFlags.isOn)
	-- the dirt level only while its switch is on, so switching it off gives every new cat its full mud again
	local dirt = if LiveFlags.isOn(DirtRules.FLAG) and not cat.mascot then cat.dirt else nil
	-- (starterSlow, issue 1721 part B) the slower starter hand steps: never the kitten's or the tutorial's
	-- customers'. The hand brush takes more strokes (counted here, as every stroke is); the client is told so its
	-- scrub and lather ask for more too.
	local slow = WashPace.slow(LiveFlags.isOn, cat.mascot == true or cat.tutorial == true)
	if own then
		-- (washOwn) with the brush owned now, not the one owned when this cat came to the door
		local tools: { [string]: boolean } = if save then save.tools else {}
		cat.brushStrokes = WashOwnRules.strokes(cat, function(toolId: string): boolean
			return tools[toolId] == true
		end, LiveFlags.isOn)
		quickCut[cat] = true
	end
	cat.brushStrokes = WashPace.slowStrokes(cat.brushStrokes, slow)
	-- (brushQuick, issue 2599) every brushing a little shorter; slowStrokes reads the full count, so this goes last,
	-- once a cat (sendCat runs again for the same cat)
	if not quickCut[cat] then
		quickCut[cat] = true
		cat.brushStrokes = WashPace.quickStrokes(cat.brushStrokes, LiveFlags.isOn)
	end
	NetService.fire(
		player,
		"CatReady",
		cat.id,
		kind,
		needs,
		locked,
		cat.stray,
		cat.brushStrokes,
		dirt,
		slow,
		thoroughFor(save, cat)
	)
end

-- Sends the door line to the client and the figures (switch customers).
local function sendQueue(player: Player)
	local line = queueFor(player)
	local orders = ordersFor(player)
	local needs: { { CatRules.Need } } = {}
	for place, order in orders do
		needs[place] = CatRules.liveNeeds(order.needs, LiveFlags.isOn)
	end
	local dirtOn = LiveFlags.isOn(DirtRules.FLAG)
	-- a cat still with its customer at the door (switch customerCarry): that customer stays at the front of the line
	local cat = cats[player]
	local kinds, shownNeeds = CarryRules.shownLine(
		line,
		needs,
		carrying[player],
		if cat then cat.kind else nil,
		if cat and cat.kind
			then CatRules.liveNeeds(cat.needs or CatRules.needs(cat.kind), LiveFlags.isOn)
			else nil
	)
	-- each card's dirt level (switch dirtLevels), with the customer still at the door in front as in kinds
	local shownDirt: { number }? = nil
	if dirtOn then
		local list: { number } = {}
		for place, order in orders do
			list[place] = order.dirt
		end
		if #kinds > #line then
			table.insert(list, 1, if cat and cat.dirt then cat.dirt else 1)
		end
		shownDirt = list
	end
	-- each card's heart bar (switch heartBar): { since, lasts, stops, paused } with since the server time it started
	-- full, lasts its seconds, stops 1 while it never empties (the first minutes of play) and paused 1 while it does
	-- not drain at all (before the first serve); the customer still at the door, whose cat is taken, shows full
	local shownHearts: { { number } }? = nil
	if LiveFlags.isOn(HeartRules.FLAG) then
		local list: { { number } } = {}
		local stops = if played(player) < HeartRules.NO_LEAVE_BEFORE then 1 else 0
		local save = DataService.get(player)
		local paused = if save == nil or save.stars <= 0 then 1 else 0
		local frozen = washHeld[player] ~= nil
		local now = Workspace:GetServerTimeNow()
		local empties = LiveFlags.isOn(HeartRules.EMPTY_FLAG)
		for place, order in orders do
			-- (emptyLeaves) a bar on its last bit runs on through the hold, so its card is not told to stand still
			list[place] = if frozen
					and not (empties and HeartRules.runsOut(order.since, order.lasts, now))
				then {
					order.since,
					order.lasts,
					stops,
					paused,
					HeartRules.left(order.since, order.lasts, now),
				}
				else { order.since, order.lasts, stops, paused }
		end
		if #kinds > #line then
			table.insert(list, 1, { 0, 0, 1, 1 })
		end
		shownHearts = list
	end
	NetService.fire(player, "CustomerQueue", kinds, shownNeeds, shownDirt, shownHearts)
	local trimDirt = shownDirt ~= nil and LiveFlags.isOn(CounterRules.DIRT_FLAG) -- (switch counterDirt, issue 1171)
	if trimDirt and shownDirt then
		FigureService.setDirt(player, shownDirt) -- before showQueue, so new figures trim to this line's levels
	end
	FigureService.showQueue(player, table.clone(kinds))
	if trimDirt then
		FigureService.trimDrawn(player)
	end
	-- (switch benchSave, issue 523) who waits goes into the save each time the line is sent, for the next join
	local save = DataService.get(player)
	if save and LiveFlags.isOn(BenchSave.FLAG) then
		save.bench = BenchSave.snapshot(line, orders :: any) :: any
	end
end

-- (switch benchSave, issue 523) A spa that has served before gets its saved line back on join, each customer with a
-- full heart bar, at most as many as its bench holds now. Before the line is first read, so nobody is rolled first.
local function restoreBench(player: Player, save: SaveSchema.Save)
	if not LiveFlags.isOn(BenchSave.FLAG) or save.stars <= 0 or queues[player] ~= nil then
		return
	end
	local saved = BenchSave.restore(save.bench)
	local size = benchSize(player)
	local line: { string } = {}
	local orders: { Order } = {}
	local now = Workspace:GetServerTimeNow()
	for _, entry in saved do
		if #line >= size then
			break
		end
		local span = lastsFor(player, entry.kind)
		local since, lasts = barStart(now, span, orders)
		table.insert(line, entry.kind)
		table.insert(orders, {
			needs = entry.needs,
			dirt = entry.dirt,
			since = since,
			lasts = lasts,
			span = span,
			tutorial = false,
		})
	end
	if #line > 0 then
		queues[player] = line
		queueOrders[player] = orders
	end
end

-- A brand new save's kitten waits in the box (switch openingBox): the client plays the scene while SudsBox is true.
-- The first time, the player stands at their entrance facing the street, where the box lands (Model-Agent). True
-- when the kitten is held for the box.
local function holdForBox(player: Player): boolean
	if not LiveFlags.isOn(FLAG) or cats[player] ~= nil or not inBox(player) then
		return false
	end
	if player:GetAttribute(SudsRules.BOX_ATTRIBUTE) ~= true then
		PlotService.standOn(player, SudsRules.OPENING_SPOT)
	end
	player:SetAttribute(SudsRules.BOX_ATTRIBUTE, true)
	return true
end

local function onRequestCat(player: Player)
	-- A new server's first player can ask before the switches are read, when every switch still reads off; the ask
	-- waits for the read, so the opening is never skipped for them (2026-11-24).
	if not LiveFlags.read() then
		waiting[player] = true
		return
	end
	if not LiveFlags.isOn(FLAG) then
		return
	end
	if LiveFlags.isOn(SudsRules.FLAG) and DataService.get(player) == nil then
		waiting[player] = true
		return
	end
	local cat = cats[player]
	if cat == nil and holdForBox(player) then
		return -- the opening: the kitten is in the box in front of the player
	end
	-- A dirty cat is resent (the client may have missed it). A done cat is replaced by a fresh dirty one. An
	-- unfinished cat is replaced only after a whole visit's time; sooner, it goes back to dirty and is resent,
	-- so asking again never rerolls a cheap cat into a rare one (issue #164).
	if cat == nil then
		cat = newCat(player)
	elseif cat.stage ~= "dirty" then
		if not SpaRules.canReplace(cat, os.clock()) then
			SpaRules.restart(cat)
		else
			local named = cat.mascot and cat.stage == "done"
			cat = newCat(player)
			if named then
				-- His wash is over and the tub has the next cat: Suds goes home to his bed (switch sudsMascot).
				MascotService.refresh(player)
				if LiveFlags.isOn("onboardingFunnel") and LiveFlags.isOn(SudsRules.MASCOT_FLAG) then
					Telemetry.event(player, "suds_home")
				end
			end
		end
	end
	if carrying[player] then
		sayCarry(player, cat.kind) -- still at the door or in the player's arms: no wash until it is in the tub
	else
		sendCat(player, cat :: SpaRules.Cat)
	end
	if LiveFlags.isOn(CUSTOMERS_FLAG) then
		sendQueue(player)
	end
end

-- The kitten's first cat for a player whose box just opened or whose wait ended: sent unless a cat is already out.
local function handOut(player: Player)
	player:SetAttribute(SudsRules.BOX_ATTRIBUTE, nil)
	PlotService.release(player)
	if player.Parent ~= Players or cats[player] ~= nil or not LiveFlags.isOn(FLAG) then
		return
	end
	sendCat(player, newCat(player))
	if LiveFlags.isOn(CUSTOMERS_FLAG) then
		sendQueue(player)
	end
end

-- The player tapped the box (switch openingBox): the save remembers it. The kitten peeks out, the player picks him
-- up and carries him to the tub (RequestPlaceKitten); he goes there by himself after CARRY_SECONDS if that never
-- comes.
local function onOpenBox(player: Player)
	if not LiveFlags.isOn(FLAG) or cats[player] ~= nil or not inBox(player) then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	save.suds = SudsRules.BOX
	player:SetAttribute(SudsRules.ATTRIBUTE, save.suds)
	player:SetAttribute(SudsRules.BOX_ATTRIBUTE, false)
	PlotService.release(player)
	if LiveFlags.isOn("onboardingFunnel") then
		Telemetry.event(player, "box_opened")
	end
	task.delay(SudsRules.CARRY_SECONDS, function()
		if player:GetAttribute(SudsRules.BOX_ATTRIBUTE) == false then
			handOut(player)
		end
	end)
end

-- The player set the kitten down in the tub: he is handed out there. Only while this session's box is open and not
-- yet handed out (SudsBox false), with no cat out, and with the player standing by their own tub.
local function onPlaceKitten(player: Player)
	if
		not LiveFlags.isOn(FLAG)
		or cats[player] ~= nil
		or player:GetAttribute(SudsRules.BOX_ATTRIBUTE) ~= false
	then
		return
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return
	end
	local offset = (root :: BasePart).Position - SpaLayout.tubSpot(player).Position
	if Vector3.new(offset.X, 0, offset.Z).Magnitude > SudsRules.PLACE_REACH then
		return
	end
	handOut(player)
end

-- Whether the player's character stands within `reach` studs (along the ground) of `spot`.
local function standsNear(player: Player, spot: Vector3, reach: number): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return root ~= nil
		and root:IsA("BasePart")
		and CarryRules.within((root :: BasePart).Position, spot, reach)
end

-- (switch counterLine, issue 746) The player takes the cat at counter place `place` (2 or more) while the front
-- customer holds `cat` at the door: that customer's cat goes back on the counter at the front of the line, with a
-- full heart bar, and the cat at `place` is the one handed over, with its order, as a pick would (#201). True when
-- it was taken.
local function takeFromCounter(player: Player, cat: SpaRules.Cat, place: number): boolean
	local save = DataService.get(player)
	-- a new spa's first customer is the guaranteed cat (common, or firstEpic's): as with picks, the counter opens
	-- once one is served
	if save == nil or save.stars <= 0 or cat.kind == nil then
		return false
	end
	local line = queueFor(player, true)
	local orders = ordersFor(player)
	local entry = CounterRules.entryFor(place, true, #line)
	if entry == nil or entry < 1 then
		return false
	end
	local kind = cat.kind :: string
	local now = Workspace:GetServerTimeNow()
	local back: Order = {
		needs = (cat.needs or CatRules.needs(kind)) :: any,
		dirt = cat.dirt or 1,
		since = now, -- their bar was held full at the door
		lasts = lastsFor(player, kind),
		tutorial = cat.tutorial == true,
		special = cat.special,
		-- the player put them back: workers leave them for a moment, as for a pick (tuning worker.reserve)
		reservedUntil = os.clock() + WorkerRules.RESERVE_SECONDS,
	}
	if LiveFlags.isOn(KEPT_FLAG) then
		-- (issue 2954) the fresh bar is only so they do not run out at once: the bonus flags stay as they were
		back.kept, back.early, back.heartLeft = true, cat.early == true, cat.heartLeft
	end
	local WashOwnRules = require(Shared:WaitForChild("WashOwnRules"))
	if LiveFlags.isOn(WashOwnRules.FLAG) then
		back.wash = WashOwnRules.keep(cat, hiddenMark[cat]) -- (washOwn) a given up cat's clock waits with it
	end
	local taken, order = CounterRules.swapIn(line, orders, entry, { kind = kind, order = back })
	if taken == nil or order == nil then
		return false
	end
	cat.kind = taken
	cat.needs = order.needs :: any
	cat.dirt = order.dirt
	cat.tutorial = order.tutorial
	cat.special = order.special
	cat.early = earlyOf(order, now)
	cat.heartLeft = order.heartLeft or HeartRules.left(order.since, order.lasts, now) -- (fiveStars)
	loadWash(player, cat, order.wash)
	-- the figures follow: the one taken goes first (with their look), so served takes them and not the one put back
	FigureService.picked(player, place)
	takenFrom[player] = { entry = entry, order = order, front = back }
	return true
end

-- Where the cat at shown `place` of the player's line waits: on the counter (`counter`, on their own plot) or with
-- its customer in the door line.
local function takeSpot(player: Player, place: number, counter: boolean): Vector3
	local slot = SpaLayout.slotOf(player)
	return if counter
			and slot
			and SpaLayout.onPlot(player)
		then FigureService.counterCatSpot(place, slot).Position
		else SpaLayout.lineSpot("SpotQueue", place, player).Position
end

-- The player takes a cat (switch customerCarry): it is in their arms, and that customer leaves the line. Only while
-- the next cat is at the door and the player stands by it: the front of the line, or with counterLine on the cat at
-- counter place `rawPlace` (1, the front, when nil), which may be any place in the line as shown (issue 746).
local function onTakeCat(player: Player, rawPlace: unknown)
	local cat = cats[player]
	if
		not (LiveFlags.isOn(FLAG) and LiveFlags.isOn(CarryRules.FLAG))
		or carrying[player] ~= CarryRules.DOOR
		or cat == nil
		or cat.kind == nil
	then
		return
	end
	-- the counter is only on the big plot (FigureService's counterOn, #871)
	local counter = LiveFlags.isOn(CounterRules.FLAG) and SpaLayout.big()
	local place = if rawPlace == nil then 1 else Guard.int(rawPlace, 1, SpaRules.MAX_QUEUE + 1)
	if place == nil or (place > 1 and not counter) then
		return
	end
	if not standsNear(player, takeSpot(player, place, counter), CarryRules.TAKE_REACH) then
		return
	end
	-- (switch counterCrate) not while its crate is still being set down and the cat walks out
	-- (switch takeOnSit, issue 3217) the cat sits: the crate's fade is not waited for
	if
		counter
		and not FigureService.counterSettled(
			player,
			place,
			LiveFlags.isOn(CounterRules.TAKE_EARLY_FLAG)
		)
	then
		return
	end
	takenFrom[player] = nil
	if place > 1 and not takeFromCounter(player, cat, place) then
		return
	end
	carrying[player] = "arms" -- CarryRules.ARMS
	FigureService.served(player, cat.kind :: string)
	sayCarry(player, cat.kind)
	sendQueue(player)
end

-- The player puts the carried cat in the tub (switch customerCarry): the wash starts (CatReady). Only while it is in
-- their arms and they stand by their own tub.
local function onPlaceCat(player: Player)
	local cat = cats[player]
	if
		not (LiveFlags.isOn(FLAG) and LiveFlags.isOn(CarryRules.FLAG))
		or carrying[player] ~= CarryRules.ARMS
		or cat == nil
		or not standsNear(player, SpaLayout.tubSpot(player).Position, CarryRules.PLACE_REACH)
	then
		return
	end
	carrying[player] = nil
	takenFrom[player] = nil
	sayCarry(player, nil)
	sendCat(player, cat)
	if LiveFlags.isOn(CounterRules.BACK_FLAG) then
		sendQueue(player) -- its place in the line is free now (CounterRules.waiting)
	end
end

-- (switch catBack, issue 1930) The player puts the cat in their arms back on the counter: the wrong one was taken.
-- Only while it is in their arms, after their first customer, and they stand by the front of the line. The line is
-- as it was before the take (CounterRules.backIn): the cat is back at its place with its own heart bar, which ran
-- on in the arms, and the customer who stood at the door holds theirs there again. Nobody new was called meanwhile
-- (waitingSize) and no cat is rolled again, so a take and a put back never bring a better cat.
local function onCatBack(player: Player)
	local cat = cats[player]
	local save = DataService.get(player)
	if
		not (
			LiveFlags.isOn(FLAG)
			and LiveFlags.isOn(CarryRules.FLAG)
			and LiveFlags.isOn(CounterRules.BACK_FLAG)
		)
		or carrying[player] ~= CarryRules.ARMS
		or cat == nil
		or cat.kind == nil
		or save == nil
		or save.stars <= 0
	then
		return
	end
	local counter = LiveFlags.isOn(CounterRules.FLAG) and SpaLayout.big()
	-- (switch dropButton, issue 1981) the HUD's Drop button works wherever the player stands: the cat goes back to
	-- its own kept place with its own bar, so where they stand gains nothing. Without it, only by the front place.
	if
		not LiveFlags.isOn(DROP_FLAG)
		and not standsNear(player, takeSpot(player, 1, counter), CarryRules.TAKE_REACH)
	then
		return
	end
	local kind = cat.kind :: string
	local was = takenFrom[player]
	takenFrom[player] = nil
	local shown = 1 -- where the cat stands in the line as shown once it is back
	if was then
		local now = Workspace:GetServerTimeNow()
		local own: Order = was.order -- its heart bar never stopped: `since` is as it was
		own.early, own.heartLeft = nil, nil
		own.reservedUntil = os.clock() + WorkerRules.RESERVE_SECONDS -- workers leave it for a moment, as for a pick
		local frontKind, front: Order? = CounterRules.backIn(
			queueFor(player, true),
			ordersFor(player),
			{ kind = kind, order = own },
			was.entry,
			was.front
		)
		if frontKind ~= nil and front ~= nil then
			-- the customer who stood at the door holds their cat there again
			shown = was.entry + 1
			cat.kind = frontKind
			cat.needs = front.needs :: any
			cat.dirt = front.dirt
			cat.tutorial = front.tutorial
			cat.special = front.special
			cat.early = earlyOf(front, now)
			cat.heartLeft = front.heartLeft or HeartRules.left(front.since, front.lasts, now)
			loadWash(player, cat, front.wash)
		end
	end
	FigureService.back(player, kind, shown)
	carrying[player] = "door" -- CarryRules.DOOR
	sayCarry(player, cat.kind)
	sendQueue(player)
end

-- The carry switched off while a cat is out of the tub: it goes straight into the tub, as before the switch, and a
-- customer still holding it leaves the line.
local function dropCarry(player: Player)
	local where = carrying[player]
	local cat = cats[player]
	takenFrom[player] = nil
	if where == nil then
		return
	end
	carrying[player] = nil
	sayCarry(player, nil)
	if cat == nil then
		return
	end
	if where == CarryRules.DOOR and cat.kind then
		FigureService.served(player, cat.kind :: string)
	end
	sendCat(player, cat)
	if LiveFlags.isOn(CUSTOMERS_FLAG) then
		sendQueue(player)
	end
end

-- The player picks a waiting customer to be washed next: it moves to the front of the line (#201).
local function onPickCustomer(player: Player, rawIndex: unknown)
	if
		not (LiveFlags.isOn(FLAG) and LiveFlags.isOn(CUSTOMERS_FLAG) and LiveFlags.isOn(PICK_FLAG))
	then
		return
	end
	local index = Guard.int(rawIndex, 2, SpaRules.MAX_QUEUE) -- SpaRules.pickNext refuses a place past the line
	-- No pick while a customer still holds the cat at the door (switch customerCarry): the line the player sees then
	-- has that customer in front of the server's line, so the places would not match.
	if index == nil or queues[player] == nil or carrying[player] == CarryRules.DOOR then
		return
	end
	-- A new save's first customer is the guaranteed cat (common, or firstEpic's); picking past it would skip that.
	-- Picks open once a customer has been served (stars > 0), the same moment the chance board lights.
	local save = DataService.get(player)
	if save == nil or save.stars <= 0 then
		return
	end
	local line = queueFor(player)
	local picked = ordersFor(player)[index]
	if
		picked
		and picked.kept ~= true
		and HeartRules.early(picked.since, picked.lasts, Workspace:GetServerTimeNow())
	then
		picked.early = true -- the pick is what counts, not when the wash before it ends
	end
	if picked and picked.heartLeft == nil then
		-- (fiveStars) the same for the heart star: how full their bar was when the player picked them
		picked.heartLeft = HeartRules.left(picked.since, picked.lasts, Workspace:GetServerTimeNow())
	end
	if picked then
		-- the player's pick is theirs: workers leave it for WorkerRules.RESERVE_SECONDS (tuning worker.reserve)
		picked.reservedUntil = os.clock() + WorkerRules.RESERVE_SECONDS
	end
	local front = ordersFor(player)[1]
	if SpaRules.pickNext(line, index) then
		SpaRules.pickNext(ordersFor(player), index) -- the cat's order moves with it
		if front and front ~= picked and front.kept ~= true then
			-- (issue 2948) the customer pushed back from the front loses what a pick stamped on them, so picking
			-- back and forth cannot leave every waiting customer with the early bonus and a full heart star
			front.early, front.heartLeft = nil, nil
		end
		FigureService.picked(player, index) -- the customer's look goes to the front with their cat (#206)
		sendQueue(player)
	end
end

-- Tells the client where the server stands, so a refused step never leaves it stuck ahead of the server.
local function sendStage(player: Player, cat: SpaRules.Cat, seq: number)
	NetService.fire(player, "CatStage", cat.id, seq, cat.stage, cat.strokes, cat.photoTaken)
end

-- Runs `step` on the player's current cat when `rawId` names it and the switch is on, then answers with the
-- stage, echoing the client's report number `rawSeq`. A report for another cat (a stale client) is answered with
-- the current cat's id (0 for none) and changes nothing; the client then asks for a cat through RequestCat, which
-- has its own rate limit. Malformed reports get no answer.
local function withCat(player: Player, rawId: unknown, rawSeq: unknown, step: (SpaRules.Cat) -> ())
	if not LiveFlags.isOn(FLAG) then
		return
	end
	local id = Guard.int(rawId, 1, MAX_CAT_ID)
	local seq = Guard.int(rawSeq, 0, MAX_CAT_ID)
	if id == nil or seq == nil then
		return
	end
	local cat = cats[player]
	if cat == nil or cat.id ~= id then
		NetService.fire(player, "CatStage", if cat then cat.id else 0, seq, "dirty", 0, false)
		return
	end
	if carrying[player] ~= nil then
		-- still at the door or in the player's arms: nothing is washed before the tub (issue 3861). The photo's wait
		-- counts from the cat's arrival, so steps sent from the counter used to be taken
		sendStage(player, cat, seq)
		return
	end
	lastSeq[player] = seq
	washInputAt[player] = Workspace:GetServerTimeNow() -- (washPause) a wash step is a wash input
	step(cat)
	sendStage(player, cat, seq)
end

local function payPhoto(player: Player, cat: SpaRules.Cat)
	if cats[player] ~= cat or not LiveFlags.isOn(FLAG) then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		-- No save loaded yet: nothing is paid and the client gets the camera back to try again.
		cat.photoTaken = false
		sendStage(player, cat, lastSeq[player] or 0)
		return
	end
	local coins = SpaRules.photo(cat, os.clock(), LiveFlags.isOn("photoBeat"))
	if coins <= 0 then
		-- (photoSure, issue 4440) a held photo whose timer ended a hair early still pays
		local left = SpaRules.photoLeft(cat, os.clock(), LiveFlags.isOn("photoBeat"))
		if left and LiveFlags.isOn(SpaRules.PHOTO_SURE_FLAG) then
			task.delay(left, payPhoto, player, cat)
		end
		return
	end
	Telemetry.onboarding(player, "first_photo")
	if cat.mascot then
		-- The kitten's naming: he is Suds from now on. Nothing is paid, stamped or added to the spa's stars.
		save.suds = SudsRules.DONE
		player:SetAttribute(SudsRules.ATTRIBUTE, save.suds)
		if LiveFlags.isOn(RECAP_FLAG) then
			-- (fiveStars) Suds always gets 5 of 5
			local recap = RecapRules.mascot(
				SudsRules.NAME,
				SudsRules.STARS,
				if LiveFlags.isOn(FiveStarRules.FLAG) then FiveStarRules.all() else nil
			)
			NetService.fire(player, "PhotoPaid", cat.id, 0, save.coins, recap)
		else
			NetService.fire(player, "PhotoPaid", cat.id, 0, save.coins)
			NetService.notice(player, `You washed {SudsRules.NAME}!`)
		end
		return
	end
	local kind = cat.kind
	local isNew = false
	if kind ~= nil then
		isNew = IndexService.stamp(player, kind, "washed")
		-- (hiddenMarks, issue 3094) a mark found under this cat's mud is its own Index stamp, on a paid wash only
		if hiddenMark[cat] then
			hiddenMark[cat] = nil
			IndexService.stampMark(player, kind)
		end
		if isNew and cat.special and save.stations[SpaLayout.VIP_ID] then
			StationService.refresh(player) -- a new resident for the VIP Room (issue 515)
		end
	end
	if kind ~= nil and cat.stray then
		-- A stray has nobody to pay: the photo coins, and it moves into the window when there is room.
		save.coins += coins
		WalletService.show(player)
		NetService.fire(player, "PhotoPaid", cat.id, coins, save.coins)
		local moved = WindowService.addResident(player, kind, cat.bow)
		if not LiveFlags.isOn(QUIET_FLAG) then
			NetService.notice(
				player,
				if moved
					then `+{coins} coins. {CatRules.displayName(kind)} moved into your window`
					else `+{coins} coins`
			)
		elseif moved then
			NetService.notice(player, `{CatRules.displayName(kind)} moved into your window`) -- a one-off: the window has a new cat
		end
		return
	end
	if kind == nil then
		save.coins += coins
		WalletService.show(player)
		NetService.fire(player, "PhotoPaid", cat.id, coins, save.coins)
		if not LiveFlags.isOn(QUIET_FLAG) then
			NetService.notice(player, `+{coins} coins`)
		end
		return
	end
	-- A customer's cat goes home: the customer pays coins plus a tip, and the spa earns stars.
	local pay = CatRules.pay(kind)
	local extra: RecapRules.Extra? = nil
	local dirtOn = LiveFlags.isOn(DirtRules.FLAG)
	if LiveFlags.isOn(HeartRules.FLAG) then
		-- The pay formula (issue 507): base x wash grade x early pick x dirt, one recap line for each.
		local needs = CatRules.liveNeeds(cat.needs or CatRules.needs(kind), LiveFlags.isOn)
		local seconds = cat.washSeconds or (os.clock() - (cat.washFrom or os.clock()))
		-- the bow is not timed; (foamSplit, issue 2074) Foam up is a hand step of every customer's wash
		local handSteps = DirtRules.timedSteps(needs, LiveFlags.isOn("foamSplit"))
		-- (pickTool, issue 1752) the clock for a step starts when its tool is picked, so the pick never costs a star:
		-- the waits the server measured come off, each capped, for no more tools than this wash has (the bath's
		-- rinse is a tool of its own)
		local picking = pickClocks[player]
		if picking and picking.cat == cat and LiveFlags.isOn(PickToolRules.FLAG) then
			seconds = PickToolRules.seconds(seconds, picking.clock, handSteps + 1)
		end
		-- (washTimeFloor, issue 3009) a wash under the server's own floors is paid as a slow one; any other keeps
		-- every star it earned, however fast
		if LiveFlags.isOn(WashTimingRules.FLAG) then
			seconds = WashTimingRules.graded(seconds, handSteps, cat.rushed == true)
		end
		-- (fiveStars, issue 1751) the score out of 5, from what the server measured itself: the hand work's
		-- seconds on its own clock and the heart bar's share at the pick-up; the tutorial's washes get every star
		local earned: { boolean }? = nil
		if LiveFlags.isOn(FiveStarRules.FLAG) then
			local stars = if cat.tutorial
				then FiveStarRules.all()
				else FiveStarRules.earned(seconds, handSteps, cat.heartLeft)
			local beat = cat.beat
			if beat then
				-- (perfumeBeat, issue 4730) a well timed perfume wins back one missed star, never the fifth
				local Beat = require(Shared:WaitForChild("PerfumeBeatRules"))
				stars = Beat.winBack(stars, Beat.share(beat.perfect, beat.good), seconds > 0)
			end
			earned = stars
		end
		local score = if earned then FiveStarRules.score(earned) else nil
		local formula = HeartRules.pay(kind, {
			grade = if score
				then score
				elseif cat.tutorial then 3
				else HeartRules.grade(seconds, handSteps),
			times = if score then FiveStarRules.payTimes(score) else nil,
			early = cat.early == true,
			dirt = if dirtOn then cat.dirt else nil,
		})
		-- a slow wash pays less, but the card never shows a minus line: that part comes off the wash's own line
		local base = formula.base + math.min(formula.speed, 0)
		-- with gradeStars (issue 868) the wash's 1 to 3 stars are what the spa earns, plus a rarer cat's extra
		-- (fiveStars) the customer gives the score, plus a rarer cat's extra; a 5 star wash doubles the tip
		local stars = if not LiveFlags.isOn(CatRules.GRADE_STARS_FLAG)
			then formula.stars
			elseif score then FiveStarRules.spaStars(formula.stars, score)
			else CatRules.gradeStars(formula.stars, formula.grade)
		pay = {
			coins = base,
			tip = if score then FiveStarRules.tip(formula.tip, score) else formula.tip,
			stars = stars,
		}
		local lines: RecapRules.Extra = {
			speed = math.max(formula.speed, 0),
			early = formula.early,
			dirt = formula.dirt,
			grade = math.min(formula.grade, 3), -- an older client's card knows 1 to 3
			score = score,
			earned = if earned then FiveStarRules.pack(earned) else nil,
		}
		if score and not cat.tutorial then
			-- the share of washes at each score is what the 8 s is tuned by (Design, issue 1751)
			Telemetry.event(player, "wash_stars", score, { tostring(#needs) })
		end
		extra = lines
	elseif dirtOn then
		pay = DirtRules.pay(pay, cat.dirt) -- a dirtier cat pays more
	end
	-- Built stations (a Brush Table, a dryer) make every customer pay a little more; only while builds are on.
	-- Each built tub adds TUB_HAND_BONUS to a cat washed by hand (switch tubBuilds); this is the hand path only.
	local bonus = if LiveFlags.isOn("builds")
		then BuildRules.payBonus(save.stations, LiveFlags.isOn) + BuildRules.handBonus(
			save.stations,
			LiveFlags.isOn
		)
		else 0
	-- The bow tied by hand pays on top (switch bowTiers, tuning "then + bow + tip"); a worker's cat never comes here.
	if LiveFlags.isOn(BowRules.FLAG) and cat.bow ~= nil then
		local lines: RecapRules.Extra = extra or {}
		local tier = BowRules.best(save.bows)
		lines.bow = BowRules.bonus(tier)
		lines.bowTier = tier
		extra = lines
	end
	-- (issue 530) the events of a finished wash, and a special visitor's. The wash's seconds are the event's value,
	-- not a field, so the Creator Hub can average them and the fields stay small fixed sets.
	local washSeconds = math.floor(cat.washSeconds or (os.clock() - (cat.washFrom or os.clock())))
	Telemetry.event(player, "wash_done", math.max(washSeconds, 0), {
		tostring(if dirtOn then cat.dirt or 0 else 0),
		tostring(#(cat.needs or {})),
	})
	if CatRules.rarityOf(cat.kind or "") == "Legendary" then
		Telemetry.hook(player, "legendary_washed") -- (profile, issue 2192) ProfileRules.HOOK_LEGENDARY; sends nothing
	end
	if cat.special then
		Telemetry.event(player, "visitor_result", 1, {
			"washed",
			tostring(save.asks[SpecialRules.FIRST_DONE] ~= true),
		})
	end
	-- (likeAsk) a good moment: a special visitor's cat finished, or a three star wash (not the tutorial's own)
	if cat.special then
		LikeAskService.moment(player, "special")
	elseif
		extra
		and not cat.tutorial
		and (if extra.score then extra.score >= FiveStarRules.LIKE_SCORE else extra.grade == 3)
	then
		LikeAskService.moment(player, "stars")
	end
	-- A special visitor's cat may leave a crate (switch specialVisitors): always the first of a save, then rarely.
	if cat.special and LiveFlags.isOn(SpecialRules.FLAG) then
		local firstDone = save.asks[SpecialRules.FIRST_DONE] == true
		-- (specialSoon) the first one comes in the middle of the first quests, so its crate waits for the next
		local waits = SpecialRules.crateWaits(
			firstDone,
			isNew,
			SpecialRules.washed(save.index),
			LiveFlags.isOn(SpecialRules.SOON_FLAG)
		)
		if not waits then
			save.asks[SpecialRules.FIRST_DONE] = true
		end
		if player:GetAttribute(SpecialRules.FIRST_ATTRIBUTE) == true then
			player:SetAttribute(SpecialRules.FIRST_ATTRIBUTE, false) -- (starOnly) the star's red mark goes
		end
		if not waits and SpecialRules.dropsCrate(firstDone, nextNumber) then
			local kind = SpecialRules.CRATE_KIND
			save.crates[kind] = (save.crates[kind] or 0) + 1
			player:SetAttribute(SpecialRules.CRATES_ATTRIBUTE, save.crates[kind])
			Telemetry.event(player, "crate_earned", 1, { "visitor" })
			PetService.show(player)
			NetService.notice(
				player,
				`{CatRules.displayName(cat.kind :: string)} left you a crate!`
			)
		end
	end
	-- The player's own pet adds to their tips (switch pets, tuning pet.boost)
	-- and the Build catalogue's counter and decor (switch buildCatalogue, issue 1374; capped in CatalogueRules), with
	-- the Warm Towel Rack on a cat that needed drying (switch towelRack)
	local facts = { wet = table.find(cat.needs or {}, "wet") ~= nil }
	-- and the Cat Index's permanent tip bonus (switch indexMilestones)
	local otherTips = PetService.playerBoost(player) + PetService.perks(player).tips
	local buildTips = (BuildRules.cataloguePerks(save.stations, LiveFlags.isOn, facts))
	local tipBoost = otherTips + buildTips
	-- (switch groomingRoom) the Grooming Room adds to a Rare or rarer cat's coins
	-- (christmasEvent, issue 2051) and the Winter Bells items' wash coins buffs
	local coinBoost = BuildRules.cataloguePay(
		save.stations,
		LiveFlags.isOn,
		CatRules.rarityOf(cat.kind or "")
	) + PetService.washCoins(player)
	if tipBoost > 0 or coinBoost > 0 then
		-- (switches boostWholeWash and tipFloor, issue 2975) the coin boost on the whole wash line, and a floor of a
		-- coin for each full 10% of the Build tip perks (LatePayRules); both off: today's rule
		pay = {
			coins = if LiveFlags.isOn(LatePayRules.WHOLE_FLAG)
				then LatePayRules.wholeBase(pay.coins, extra, coinBoost)
				else math.floor(pay.coins * (1 + coinBoost) + 0.5),
			tip = LatePayRules.tip(
				pay.tip,
				otherTips,
				buildTips,
				LiveFlags.isOn(LatePayRules.TIP_FLAG)
			),
			stars = pay.stars,
		}
	end
	local more: RecapRules.Extra = extra or {}
	-- A day event (switch dayEvents, issue 1576): Big Tips Day adds to this hand wash's tip after every other tip
	-- bonus, Bow Day pays the bow again; its own line. A helper's wash never comes here.
	local dayEvent = DayService.current()
	local dayExtra = DayRules.tipExtra(pay.tip, dayEvent)
		+ DayRules.bowExtra(more.bow or 0, dayEvent)
	if dayExtra > 0 then
		more.day = dayExtra
		more.dayLine = DayRules.name(dayEvent)
		extra = more
	end
	-- (perfumeBeat, issue 4730) the perfume's circles hit in time pay a share of the wash's own coins, on a line of its own
	local beat = cat.beat
	if beat then
		local Beat = require(Shared:WaitForChild("PerfumeBeatRules"))
		local own = pay.coins + (more.speed or 0) + (more.early or 0) + (more.dirt or 0)
		local beatExtra = Beat.bonus(own, Beat.share(beat.perfect, beat.good))
		if beatExtra > 0 then
			more.beat = beatExtra
			more.beatHits = beat.perfect + beat.good
			extra = more
		end
	end
	coins = pay.coins
		+ (more.speed or 0)
		+ (more.early or 0)
		+ (more.dirt or 0)
		+ (more.bow or 0)
		+ (more.beat or 0)
		+ pay.tip
		+ bonus
		+ dayExtra
	-- A spa supply (switch spaSupplies, issue 1615), one a wash: the Speedy Soap that was on this wash, else the
	-- ready item. Bubble Shampoo adds a share of the wash's pay so far and a Silk Ribbon pays the bow again, as its
	-- own line; a use is spent only when the item did its job. A helper's wash never comes here.
	local supplyItem: string? = cat.supply or SupplyService.readied(player)
	if LiveFlags.isOn(SupplyRules.STACK_FLAG) then
		-- (switch supplyStack, issue 1884) every ready supply does its job on this wash and one use of each is spent:
		-- the soap that was on it, Bubble Shampoo on the pay so far and a Silk Ribbon on the bow. The two coin
		-- bonuses are each worked out on their own part and added, never one on top of the other.
		if cat.supply == SupplyRules.SOAP then
			SupplyService.use(player, SupplyRules.SOAP)
			player:SetAttribute(SupplyRules.SPEED_ATTRIBUTE, nil)
		end
		local before = coins
		local paid, paidItem, paidKinds = 0, nil :: string?, 0
		for _, item in { SupplyRules.SHAMPOO, SupplyRules.RIBBON } do
			local part = if SupplyService.isReady(player, item)
				then SupplyRules.coinsExtra(before, item) + SupplyRules.bowExtra(
					more.bow or 0,
					item
				)
				else 0
			if part > 0 and SupplyService.use(player, item) then
				cat.shampooed = cat.shampooed or item == SupplyRules.SHAMPOO -- (shampooGoal)
				paid += part
				paidItem = item
				paidKinds += 1
			end
		end
		if paid > 0 then
			more.supply = paid
			-- one line on the recap: the item's name for one, "Spa supplies" for both
			more.supplyItem = if paidKinds == 1 then paidItem else nil
			extra = more
			coins += paid
		end
	elseif supplyItem == SupplyRules.SOAP then
		-- a soap readied after the cat went in the tub waits for the next wash
		if cat.supply == SupplyRules.SOAP then
			SupplyService.use(player, SupplyRules.SOAP)
			player:SetAttribute(SupplyRules.SPEED_ATTRIBUTE, nil)
		end
	elseif supplyItem ~= nil then
		local supplyExtra = SupplyRules.coinsExtra(coins, supplyItem)
			+ SupplyRules.bowExtra(more.bow or 0, supplyItem)
		if supplyExtra > 0 and SupplyService.use(player, supplyItem) then
			cat.shampooed = supplyItem == SupplyRules.SHAMPOO -- (shampooGoal)
			more.supply = supplyExtra
			more.supplyItem = supplyItem
			extra = more
			coins += supplyExtra
		end
	end
	-- Friends in the server (switch friendBonus, issue 520; tuning pay.friend): on the hand wash's total, its own line
	local friendExtra = VisitRules.friendExtra(coins, VisitService.friends(player))
	if friendExtra > 0 then
		more.friends = friendExtra
		extra = more
		coins += friendExtra
	end
	-- Roblox Plus (switch plusPerks, issue 2531): PlusRules.COIN_SHARE of the pay so far, added after the coin passes
	-- so they never multiply it; its own line. Required here to spare a top level local.
	local plusExtra = 0
	if LiveFlags.isOn("plusPerks") then
		local PlusService = require(script.Parent:WaitForChild("PlusService")) :: any
		local PlusRules =
			require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlusRules")) :: any
		plusExtra = PlusRules.coinExtra(coins, PlusService.isMember(player), true)
	end
	-- 2x Coins and the Golden Sponge (switch passes, issue 518): on top of this hand wash's whole pay, its own line
	local function owns(key: string): boolean
		return PassService.owns(player, key)
	end
	local passExtra = Passes.handExtra(coins, owns, LiveFlags.isOn(Passes.SPONGE_BIG_FLAG))
	if passExtra > 0 then
		more.pass = passExtra
		more.passLine = Passes.handLine(owns)
		extra = more
		coins += passExtra
	end
	if plusExtra > 0 then
		more.plus = plusExtra
		extra = more
		coins += plusExtra
	end
	local beforeLucky = coins
	-- Lucky Hour (switch checkinPlus, issue 1286; the check in card's day 3): this hand wash's whole pay again, its own
	-- line, while the player's 15 minutes of play run
	if CheckinService.lucky(player) then
		local luckyExtra = math.floor(coins * (CheckinRules.LUCKY_TIMES - 1))
		if luckyExtra > 0 then
			more.lucky = luckyExtra
			extra = more
			coins += luckyExtra
		end
	end
	-- A live event's coins (switch liveEvents, issue 1399): from the pay before Lucky Hour, so the two add (2x and
	-- Lucky Hour pay 3x, never 4x), its own line
	local eventExtra = EventRules.coinExtra(beforeLucky, EventService.value("coins"))
	if eventExtra > 0 then
		more.event = eventExtra
		extra = more
		coins += eventExtra
	end
	-- The Grand opening gift (switch openingBonus, issue 913; Derek: "make it so you can afford 300 coins after your
	-- first wash"): a brand new spa's first customer tops the player up to Jo's price, once a save (save.asks).
	if
		LiveFlags.isOn(OPENING_BONUS_FLAG)
		and save.stars <= 0
		and save.asks[OPENING_BONUS_FLAG] ~= true
	then
		save.asks[OPENING_BONUS_FLAG] = true
		local gift = WorkerRules.openingGift(save.coins + coins, LiveFlags.isOn)
		if gift > 0 then
			more.opening = gift
			extra = more
			coins += gift
		end
	end
	save.coins += coins
	WalletService.show(player)
	-- (issue 2049) the wash's pay and tip as spa earnings, for analytics and the Best spa board; the one-off opening
	-- gift is left out
	Telemetry.economy(
		player,
		"coins",
		"source",
		coins - (more.opening or 0),
		save.coins,
		"Gameplay",
		"wash_pay"
	)
	local dirt = if dirtOn then cat.dirt else nil
	local MudGoalRules = require(Shared:WaitForChild("MudGoalRules"))
	SpaService.washed:Fire(player, {
		wash = 1,
		-- (mudSure, issue 4009) what the goal "Wash 2 muddy cats" counts; the quests and awards read `dirty`
		mud = MudGoalRules.counts(
			dirt,
			if dirt and dirt >= 3 then 1 else 0,
			LiveFlags.isOn(MudGoalRules.FLAG)
		),
		bow = if LiveFlags.isOn(BowRules.FLAG) and cat.bow ~= nil then 1 else 0,
		dirty = if dirt and dirt >= 3 then 1 else 0,
		dirt4 = if dirt == 4 then 1 else 0,
		threeStars = if (
				if more.score then more.score >= FiveStarRules.QUEST_SCORE else more.grade == 3
			)
			then 1
			else 0,
		early = if cat.early == true then 1 else 0,
		special = if cat.special then 1 else 0,
		-- (shampooGoal, issue 4167) a Bubble Shampoo use was really spent on this wash: what that goal counts
		shampoo = if cat.shampooed then 1 else 0,
	})
	if not cat.tutorial then
		RareShoutService.found(player, kind, "cat") -- (rareShout, issue 2057) a Legendary customer: every server sees it
	end
	local starsBefore = save.stars
	save.stars += pay.stars
	local epicMark = require(Shared:WaitForChild("FirstEpicRules")).ATTRIBUTE
	if player:GetAttribute(epicMark) ~= nil then
		player:SetAttribute(epicMark, nil) -- (firstEpic) the first customer is served: every cat after is rolled
	end
	SpaRarerService.paid(player, kind)
	player:SetAttribute(BOARD_LIT, true)
	player:SetAttribute(
		CatRules.TIER_ATTRIBUTE,
		SpaRarerRules.tier(save.stars, save.stations, LiveFlags.isOn)
	)
	if LiveFlags.isOn(RECAP_FLAG) then
		-- The recap card shows the payment line by line (#224), so it replaces the toast.
		-- the full card's FULL_BELOW_STARS counts old-size stars, so the first customers keep it with gradeStars
		local recap = RecapRules.make(
			kind,
			pay,
			bonus,
			starsBefore // CatRules.starScale(LiveFlags.isOn),
			isNew,
			extra,
			LiveFlags.isOn(RecapRules.EVERY_FLAG) -- the full card after every cat (issue 890)
		)
		NetService.fire(player, "PhotoPaid", cat.id, coins, save.coins, recap)
	else
		NetService.fire(player, "PhotoPaid", cat.id, coins, save.coins)
		if not LiveFlags.isOn(QUIET_FLAG) then
			NetService.notice(
				player,
				`+{coins} coins, +{pay.stars} {if pay.stars == 1 then "star" else "stars"}`
			)
		end
	end
end

-- (pickTool) Work on `cat` was reported: a tool that was said to be waiting was not, and that wait earns nothing.
local function pickWorked(player: Player, cat: SpaRules.Cat)
	local picking = pickClocks[player]
	if picking and picking.cat == cat then
		PickToolRules.work(picking.clock)
	end
end

-- (pickTool, issue 1752) The client says a step's tool started to wait on the table (picked false) or was picked up
-- (true). Only the times are kept, measured here, for the player's own cat in their own tub while its hand work is
-- still on the clock; PickToolRules caps each wait and the number of picks. Nothing is paid or saved here.
local function onToolPick(player: Player, rawId: unknown, rawPicked: unknown)
	local id = Guard.int(rawId, 1, MAX_CAT_ID)
	local picked = Guard.bool(rawPicked)
	local cat = cats[player]
	if
		id == nil
		or picked == nil
		or cat == nil
		or cat.id ~= id
		or cat.washFrom == nil
		or cat.washSeconds ~= nil
		or not LiveFlags.isOn(PickToolRules.FLAG)
	then
		return
	end
	local picking = pickClocks[player]
	local clock: PickToolRules.Clock
	if picking ~= nil and picking.cat == cat then
		clock = picking.clock
	else
		clock = PickToolRules.newClock()
		pickClocks[player] = { cat = cat, clock = clock }
	end
	if picked then
		PickToolRules.pick(clock, os.clock())
	else
		PickToolRules.wait(clock, os.clock())
	end
end

local function onScrubbed(player: Player, rawId: unknown, rawSeq: unknown)
	withCat(player, rawId, rawSeq, function(cat)
		pickWorked(player, cat)
		if SpaRules.scrubbed(cat) then
			-- (hiddenMarks) the mud is off: the client may draw the mark the server rolled for this cat
			local mark = hiddenMark[cat]
			if mark and LiveFlags.isOn(HiddenMarkRules.FLAG) then
				player:SetAttribute(HiddenMarkRules.ATTRIBUTE, mark)
			end
			-- (washTimeFloor, issue 3009) a scrub sooner than a hand step after the tub was not done by hand
			if
				LiveFlags.isOn(WashTimingRules.FLAG)
				and WashTimingRules.scrubRushed(cat.washFrom, os.clock())
			then
				cat.rushed = true
			end
			Telemetry.onboarding(player, "first_reveal")
			Telemetry.hook(player, "scrubbed") -- (washFunnelV2, issue 2155)
		end
	end)
end

local function onBrushStroke(player: Player, rawId: unknown, rawSeq: unknown)
	withCat(player, rawId, rawSeq, function(cat)
		pickWorked(player, cat)
		local now = os.clock()
		local counted, fluffed = SpaRules.brushStroke(cat, now)
		-- (washTimeFloor, issue 3009) the strokes' span over the whole brushing, checked when it ends; no stroke is
		-- refused, so bunched packets never leave the cat stuck
		if counted and LiveFlags.isOn(WashTimingRules.FLAG) then
			if cat.firstStrokeAt == nil then
				cat.firstStrokeAt = now
			end
			if fluffed and WashTimingRules.brushRushed(cat.firstStrokeAt, now, cat.strokes) then
				cat.rushed = true
			end
		end
		if fluffed then
			cat.fluffedAt = now -- (perfumeBeat) no perfume is played before this
			Telemetry.hook(player, "brushed") -- (washFunnelV2, issue 2155)
		end
	end)
end

local function onPickBow(player: Player, rawId: unknown, rawSeq: unknown, rawBow: unknown)
	local bow = Guard.oneOf(rawBow, SpaRules.BOWS)
	withCat(player, rawId, rawSeq, function(cat)
		if bow and SpaRules.pickBow(cat, bow) then
			Telemetry.hook(player, "bow_tied") -- (washFunnelV2, issue 2155)
			if cat.washFrom then
				-- the bow ends the hand steps: the wash grade counts from the tub to here (tuning pay.starTimes)
				cat.washSeconds = os.clock() - (cat.washFrom :: number)
			end
		end
	end)
end

-- (switch perfumeBeat, issue 4730) The perfume's circles are over: how many were Perfect and how many Good. Taken once a
-- wash, for a brushed cat not photographed yet whose wash has the perfume step, and held to what the step and the time
-- since the last brush stroke allow (PerfumeBeatRules.allowed). It only adds to the pay (payPhoto).
local function onPerfume(
	player: Player,
	rawId: unknown,
	rawSeq: unknown,
	rawPerfect: unknown,
	rawGood: unknown
)
	withCat(player, rawId, rawSeq, function(cat)
		local Beat = require(Shared:WaitForChild("PerfumeBeatRules"))
		local Epic = require(Shared:WaitForChild("FirstEpicRules"))
		local from = cat.fluffedAt
		if
			not LiveFlags.isOn(Beat.FLAG)
			or cat.beat ~= nil
			or from == nil
			or (cat.stage ~= "fluffed" and cat.stage ~= "styled")
			or cat.photoTaken
			or not Beat.stepFor(
				cat.kind,
				cat.dirt,
				cat.mascot == true,
				Epic.isCat(LiveFlags.isOn(Epic.FLAG), player:GetAttribute(Epic.ATTRIBUTE), cat.kind),
				LiveFlags.isOn
			)
		then
			return
		end
		local perfect, good = Beat.allowed(rawPerfect, rawGood, os.clock() - from)
		if perfect ~= nil and good ~= nil then
			cat.beat = { perfect = perfect, good = good }
		end
	end)
end

local function onPhoto(player: Player, rawId: unknown, rawSeq: unknown)
	withCat(player, rawId, rawSeq, function(cat)
		local wait = SpaRules.askPhoto(cat, os.clock(), LiveFlags.isOn("photoBeat")) -- (photoBeat, issue 3736)
		if wait == nil then
			return
		end
		Telemetry.hook(player, "photo_taken") -- (washFunnelV2, issue 2155)
		-- An early photo is held, not refused: it pays once the visit is long enough.
		if wait > 0 then
			task.delay(wait, payPhoto, player, cat)
		else
			payPhoto(player, cat)
		end
	end)
end

-- The customer at `place` of the server's line leaves with their cat (switch heartBar): their bar ran out. That job is
-- lost and nothing else is taken; the line refills at once. The client hears it first (CustomerLeft, at the place as
-- shown, before the figures are redrawn) so the leaving customer can still be found for the moment and sound.
local function customerLeaves(player: Player, place: number)
	local line = queues[player]
	local kind = if line then line[place] else nil
	if line == nil or kind == nil then
		return
	end
	-- (issue 530) a cat lost to an empty heart bar, and a special visitor missed
	local lost = ordersFor(player)[place]
	Telemetry.event(player, "cat_lost", 1, {
		tostring(if lost then lost.dirt else 0),
		CatRules.rarityOf(kind) or "Common",
	})
	if CatRules.isSpecial(kind) then
		local save = DataService.get(player)
		Telemetry.event(player, "visitor_result", 1, {
			"missed",
			tostring(save ~= nil and save.asks[SpecialRules.FIRST_DONE] ~= true),
		})
	end
	local shownPlace = place + (if carrying[player] == CarryRules.DOOR then 1 else 0)
	-- In place (lineReuse), the device hears it after the redraw, so it gets the newcomer and the leave in the same
	-- frame and the line never counts one short (issue 571); the leaver's figure lingers to be found. Otherwise first.
	local after = FigureService.inPlace()
	if not after then
		NetService.fire(player, "CustomerLeft", shownPlace, kind)
	end
	table.remove(line, place)
	table.remove(ordersFor(player), place)
	SpaRarerService.left(player, kind)
	FigureService.left(player, shownPlace, after)
	sendQueue(player)
	if after then
		NetService.fire(player, "CustomerLeft", shownPlace, kind)
	end
	if not LiveFlags.isOn(QUIET_FLAG) then
		NetService.notice(player, `{CatRules.displayName(kind)} went home`)
	end
	LikeAskService.bad(player) -- (likeAsk) never within two minutes of a lost cat
end

-- (switch washPause, issue 1247) Whether the player's own tub holds a cat they are washing: in the tub (not at the
-- door or in their arms) and not yet photographed.
local function washing(player: Player): boolean
	local cat = cats[player]
	return cat ~= nil and carrying[player] == nil and cat.stage ~= "done"
end

-- (switch washShow, issue 5237) The cat in the player's own tub while they wash it: its number, its model's name and
-- its dirt level (0: none). Nil with no cat there and for the prototype's cat without a kind.
function SpaService.tubCat(player: Player): (number?, string?, number)
	local cat = cats[player]
	if cat == nil or not washing(player) then
		return nil, nil, 0
	elseif cat.mascot then
		return cat.id, SudsRules.asset("_Dirty_Sit", hasAsset), 0
	elseif cat.kind == nil then
		return nil, nil, 0
	end
	return cat.id, `CleanACat_Cat_{cat.kind}_Dirty_Sit`, DirtRules.levelOf(cat.dirt) or 0
end

-- (switch giveUp, issue 3363) The player gives up the wash of the cat in their tub: it goes back to its owner at the
-- door, as a cat they have not taken yet (CarryCat "door"), and the wash starts over when they take it again. Only a
-- customer's cat in mid wash, never the kitten, a stray or a tutorial cat (GiveUpRules.allowed), and only with the
-- carry on. Nothing is paid; its owner's heart bar and the wash grade's clock stay as they were, so giving up never
-- earns a better grade or a better cat.
local function onGiveUp(player: Player, rawId: unknown)
	local GiveUpRules = require(Shared:WaitForChild("GiveUpRules")) :: any
	local cat = cats[player]
	if
		not (
			LiveFlags.isOn(FLAG)
			and LiveFlags.isOn(CarryRules.FLAG)
			and LiveFlags.isOn(GiveUpRules.FLAG)
		)
	then
		return
	end
	if LiveFlags.isOn(GiveUpRules.SURE_FLAG) then
		-- (giveUpSure, issue 4169) the device names its cat and every ask gets an answer: a cat the server does not
		-- have in the tub is cleared from the device, which then sees where the real one is
		local asked = Guard.int(rawId, 1, MAX_CAT_ID)
		local where = carrying[player]
		local tutorialDone = player:GetAttribute("TutorialDone") == true -- OutdoorWalkRules.ATTRIBUTE
		local answer = GiveUpRules.answer(
			asked,
			if cat then cat.id else nil,
			where,
			cat ~= nil and GiveUpRules.allowed(cat, tutorialDone)
		)
		if answer == "clear" then
			NetService.fire(player, "CatGaveUp", asked)
			if cat ~= nil and where ~= nil then
				sayCarry(player, cat.kind)
			elseif cat ~= nil and cat.stage ~= "done" then
				-- another cat sits in the tub: it starts over and is sent again, as for a device that lost its place
				SpaRules.restart(cat)
				sendCat(player, cat)
			end
			sendQueue(player)
			return
		elseif answer ~= "wash" then
			return
		end
	elseif cat == nil or not washing(player) or not GiveUpRules.allowed(cat) then
		return
	end
	if cat == nil then
		return
	end
	local kind = cat.kind :: string
	local left = cat.id
	pickClocks[player] = nil
	local Clear = require(Shared:WaitForChild("GiveUpClearRules")) :: any
	local clear = LiveFlags.isOn(Clear.FLAG)
	if
		clear and Clear.goesHome(#queueFor(player, true), benchSize(player), cat.special == true)
	then
		-- (giveUpClear, issue 4170) the counter is full: the owner goes home with the cat, and the next cat is handed
		-- out as after a wash (the front customer holds it at the door), so the counter never has one customer too many
		NetService.fire(player, "CatGaveUp", left, kind, true)
		SpaRarerService.left(player, kind)
		local nextCat = newCat(player)
		if carrying[player] then
			sayCarry(player, nextCat.kind)
		else
			sendCat(player, nextCat)
		end
		sendQueue(player)
		return
	end
	SpaRules.restart(cat) -- the wash starts over: dirty again, no strokes, no bow
	FigureService.back(player, kind, 1)
	carrying[player] = "door" -- CarryRules.DOOR
	sayCarry(player, kind)
	sendQueue(player)
	if clear then
		NetService.fire(player, "CatGaveUp", left, kind, false) -- the owner who sat down is at the counter again
	else
		NetService.fire(player, "CatGaveUp", left)
	end
end

-- (washPause) Moves the start of every held bar on by the time since the last tick, so it stands still; with
-- emptyLeaves (issue 4633) not a bar on its last bit, which runs out so its customer leaves.
local function moveHeld(orders: { Order }, heldAt: number, now: number)
	local empties = LiveFlags.isOn(HeartRules.EMPTY_FLAG)
	for _, order in orders do
		if not (empties and HeartRules.runsOut(order.since, order.lasts, heldAt)) then
			order.since += now - heldAt
		end
	end
end

-- Once a second (switch heartBar): bars drain, a customer whose bar is empty leaves (one a second at most), and each
-- figure gets its bar as HeartFill. Nothing drains before the spa's first serve, which is the tutorial.
local function tickHearts()
	local now = Workspace:GetServerTimeNow()
	for player in queues do
		local save = DataService.get(player)
		if save == nil or player.Parent ~= Players then
			continue
		end
		queueFor(player, true) -- keeps the orders in step with the line
		local orders = ordersFor(player)
		local playTime = played(player)
		-- (adHold, issue 3470) behind Roblox's pre-roll ad the line is held full too, as before the first serve
		local paused = save.stars <= 0 or AdHold.waiting(player)
		local noLeave = playTime < HeartRules.NO_LEAVE_BEFORE
		local minutesEnded = noLeaveWas[player] == true and not noLeave
		noLeaveWas[player] = noLeave
		if minutesEnded then
			-- the cats on the sliver get a grumpy bar's worth back, and the cards learn their bars empty now
			for place, order in orders do
				order.since = HeartRules.graceSince(order.since, order.lasts, now, place)
			end
			sendQueue(player)
		end
		-- (washPause) while the player washes, every bar stands still: each start moves on by the time since the
		-- last tick. The cards hear once as it starts and once as it ends (sendQueue), and show the share held.
		local pauses = LiveFlags.isOn(HeartRules.PAUSES_FLAG)
		local cat = cats[player]
		local phase: HeartRules.Phase =
			HeartRules.phase(cat ~= nil, carrying[player], if cat then cat.stage else nil)
		if phase == "wash" or phase == "arms" then
			tookCat[player] = true -- (holdPauses) the session's first take ends the join's longer hold
		end
		local hold = not paused
			and LiveFlags.isOn(HeartRules.PAUSE_FLAG)
			and (washing(player) or (pauses and phase ~= "wash"))
		if hold and phase ~= "wash" then
			-- (holdPauses) a phase between washes: PAUSE_MAX from the action that began it (JOIN_MAX at join)
			local record = washHold[player]
			if record == nil or record.cat ~= cat or record.phase ~= phase then
				record = { cat = cat, phase = phase, from = now, held = 0 } :: HoldRecord
				washHold[player] = record
			end
			hold = HeartRules.holdsPause(phase, record.held, tookCat[player] == true)
		elseif hold then
			-- the cap: HOLD_IDLE after the last wash input, HOLD_MAX per cat (Design on #1247)
			local record = washHold[player]
			if record == nil or record.cat ~= cat or record.phase ~= phase then
				record = { cat = cat, phase = phase, from = now, held = 0 } :: HoldRecord
				washHold[player] = record
			end
			local lastInput: number? = washInputAt[player]
			if lastInput ~= nil and lastInput < record.from then
				lastInput = nil -- an input for an earlier cat
			end
			-- (holdWhileWashing) a slow player who keeps touching the wash keeps the line longer
			hold = HeartRules.holds(
				now,
				lastInput,
				record.held,
				record.from,
				LiveFlags.isOn(HeartRules.LONG_FLAG),
				if pauses then HeartRules.PAUSE_IDLE else nil
			)
		end
		local heldAt = washHeld[player]
		if hold then
			if heldAt ~= nil then
				moveHeld(orders, heldAt, now)
				local record = washHold[player]
				if record then
					record.held += now - heldAt
				end
			end
			washHeld[player] = now
			if heldAt == nil then
				sendQueue(player)
			end
		elseif heldAt ~= nil then
			moveHeld(orders, heldAt, now)
			washHeld[player] = nil
			sendQueue(player)
		end
		local leaving: number? = nil
		local aheadEnds: number? = nil
		local ahead: { number } = {} -- (barSpread) the ends of the bars ahead, as set in this pass
		local spread = LiveFlags.isOn(HeartRules.SPACING_FLAG)
			and LiveFlags.isOn(HeartRules.SPREAD_FLAG)
		for place, order in orders do
			if paused and spread and LiveFlags.isOn(HeartRules.MOVE_FLAG) then
				-- (barsMove) held full until the first serve; each then starts at once, its end a stagger clear
				local span = order.span or order.lasts
				order.span = span
				order.since = now
				order.lasts = HeartRules.spreadLasts(now, span, ahead)
				table.insert(ahead, order.since + order.lasts)
				aheadEnds = order.since + order.lasts
			elseif paused then
				-- held full until the first serve, each a stagger after the one ahead for when they start
				order.since = if spread
					then HeartRules.spreadSince(now, order.lasts, ahead)
					else HeartRules.spacedSince(now, order.lasts, aheadEnds)
				table.insert(ahead, order.since + order.lasts)
				aheadEnds = if LiveFlags.isOn(HeartRules.SPACING_FLAG)
					then order.since + order.lasts
					else nil
			elseif leaving == nil and HeartRules.gone(order.since, order.lasts, now, playTime) then
				leaving = place
			end
		end
		if leaving then
			customerLeaves(player, leaving)
		end
		local offset = if carrying[player] == CarryRules.DOOR then 1 else 0
		local fills: { number } = {}
		if offset == 1 then
			fills[1] = 1
		end
		for place, order in ordersFor(player) do
			local fill = HeartRules.shown(order.since, order.lasts, now, playTime)
			fills[place + offset] = math.floor(fill * 50 + 0.5) / 50 -- steps of 2 percent, so not every tick replicates
		end
		FigureService.setHearts(player, fills)
	end
end

-- Whether the player's spa has a special visitor now: waiting, due to walk in, or their cat with the player.
local function hasVisitor(player: Player): boolean
	if visitorPending[player] ~= nil then
		return true
	end
	local cat = cats[player]
	if cat and cat.special and not cat.photoTaken then
		return true
	end
	for _, order in ordersFor(player) do
		if order.special then
			return true
		end
	end
	return false
end

-- (switch specialGoal, issue 1940) Whether the save's current goal is "Wash a special visitor's cat".
local function goalWantsVisitor(save: SaveSchema.Save): boolean
	if not LiveFlags.isOn(SpecialRules.GOAL_FLAG) then
		return false
	end
	-- required here, not at the top: this module is near Luau's limit of top-level locals
	local GuideRules = require(Shared:WaitForChild("GuideRules"))
	local guide = save.guide
	if not LiveFlags.isOn(GuideRules.FLAG) or type(guide) ~= "table" then
		return false
	end
	local step = GuideRules.stepNow(guide.at, LiveFlags.isOn)
	return step ~= nil
		and step.id == SpecialRules.GOAL_STEP
		and GuideRules.available(step, LiveFlags.isOn)
end

-- Once a second (switch specialVisitors): a visitor is due after a while of play, one per spa at a time. The first of
-- a save comes at about 4:00; the rest 8 to 15 minutes of play after the last one left or was washed (with moreSpecials
-- 2 to 4 minutes after a join, then 5 to 8; with specialSoon at 1:50, 1 to 2 and 3 to 5).
local function tickVisitors()
	for player in queues do
		local save = DataService.get(player)
		local base = playBase[player]
		if save == nil or base == nil or player.Parent ~= Players or save.stars <= 0 then
			continue -- not before the first serve: the tutorial's line is the player's own
		end
		if hasVisitor(player) then
			visitorDue[player] = nil
			continue
		end
		local now = played(player)
		local due = visitorDue[player]
		if due == nil then
			local scripted = save.asks[SpecialRules.FIRST_DONE] ~= true
				and not visitedThisSession[player]
			due = SpecialRules.dueAt(
				now,
				base.play,
				not scripted,
				nextNumber,
				BuildRules.hasVip(save.stations, LiveFlags.isOn),
				EventService.value("visitors"), -- (liveEvents) a live event's visitors effect
				LiveFlags.isOn(SpecialRules.MORE_FLAG), -- (issue 4703) sooner after a join, and more often
				visitedThisSession[player],
				LiveFlags.isOn(SpecialRules.SOON_FLAG) -- (issue 5214) a first one at 1:50, and more often still
			)
			visitorDue[player] = due
		end
		-- (specialGoal) the current goal asks for a visitor: one is on the way soon
		local soon = SpecialRules.soon(due :: number, now, goalWantsVisitor(save))
		if soon ~= due then
			due = soon
			visitorDue[player] = soon
		end
		if now >= (due :: number) then
			visitorDue[player] = nil
			visitedThisSession[player] = true
			visitorPending[player] = SpecialRules.pickCat(nextNumber) -- walks in at the next free place
		end
	end
end

-- The waiting line as the player's workers see it (WorkerService, switch workers), front first: what each cat is, how
-- dirty, and how much of its heart bar is left. Empty before the spa's first serve (the tutorial's line is the
-- player's own) and before the save loads.
function SpaService.lineForWorkers(player: Player): { WorkerRules.Entry }
	local save = DataService.get(player)
	local line = queues[player]
	if save == nil or save.stars <= 0 or line == nil then
		return {}
	end
	queueFor(player, true) -- keeps the orders in step with the line
	local now = Workspace:GetServerTimeNow()
	local out: { WorkerRules.Entry } = {}
	-- (switch helperSettle) a cat whose customer is still walking in and setting down their crate is not ready for a
	-- helper yet: taking it made the newcomer vanish 3 s after appearing (Sync on 0d564b9, 2026-11-29)
	local settle = LiveFlags.isOn(CounterRules.HELPER_SETTLE_FLAG)
		and LiveFlags.isOn(CounterRules.FLAG)
		and SpaLayout.big()
	local door = if carrying[player] == CarryRules.DOOR then 1 else 0
	-- required here, not at the top: this module is near Luau's limit of top-level locals
	local HelperReachRules = require(Shared:WaitForChild("HelperReachRules"))
	local reach = LiveFlags.isOn(HelperReachRules.FLAG)
	for place, order in ordersFor(player) do
		local kind = line[place]
		if kind == nil then
			break
		end
		local left = if LiveFlags.isOn(HeartRules.FLAG)
			then HeartRules.left(order.since, order.lasts, now)
			else 1
		-- the player's pick for a while, and a special visitor always, are the player's own
		local reserved = order.special == true
			or SpaRarerService.keeps(player, kind) -- (spaRarer) and so is the Legendary of Spa Level 2
			or (order.reservedUntil ~= nil and os.clock() < (order.reservedUntil :: number))
			or (settle and not FigureService.counterSettled(player, place + door))
			-- (helperReach) a helper is already on the way for it, or its customer is still stepping up to the place
			or (reach and HelperReachRules.claimed(order.helperUntil, os.clock()))
			or (reach and not FigureService.standing(player, place + door))
		table.insert(out, { kind = kind, dirt = order.dirt, left = left, reserved = reserved })
	end
	-- (mudSure, issue 4009) the goal asks for a muddy cat washed by hand: helpers leave the muddiest one waiting
	local MudGoalRules = require(Shared:WaitForChild("MudGoalRules"))
	if goalWantsMud(save, MudGoalRules.FLAG) then
		local dirts: { number } = {}
		for place, entry in out do
			dirts[place] = entry.dirt
		end
		local kept = MudGoalRules.pick(dirts)
		if kept then
			out[kept].reserved = true
		end
	end
	return out
end

-- A worker takes the customer at `place` of the line (as lineForWorkers gave it): they leave the line with their cat,
-- which goes to the worker's station, and the line refills. Returns the cat's kind and dirt level, or nil when there
-- is nobody at that place any more.
-- A helper takes the cat at `place` of the line. With `handOver` (switch helperFetch, issue 884) its cat is left where
-- it sat for the helper to fetch: also returned are that cat (when it sat on the counter) and where it was.
-- `helper` (switch helperWait, issue 2893) is the taking helper's id: the owner's device is told first, so the
-- customer walks to the waiting area as one whose cat the player took does (client Spa/OwnerPickup).
function SpaService.takeForWorker(
	player: Player,
	place: number,
	kind: string,
	handOver: boolean?,
	helper: string?
): (string?, number?, Model?, CFrame?)
	local line = queues[player]
	if line == nil or line[place] ~= kind then
		return nil, nil, nil, nil
	end
	local order = ordersFor(player)[place]
	local dirt = if order then order.dirt else 1
	local shownPlace = place + (if carrying[player] == CarryRules.DOOR then 1 else 0)
	if helper and LiveFlags.isOn(HELPER_WAIT_FLAG) then
		-- sent before the figure leaves: events and replication reach the device in the order they were made
		NetService.fire(player, "HelperOwner", "take", helper, shownPlace, kind)
	end
	local cat, at = nil, nil
	if handOver then
		cat, at = FigureService.handOver(player, shownPlace)
	end
	table.remove(line, place)
	table.remove(ordersFor(player), place)
	FigureService.left(player, shownPlace)
	sendQueue(player)
	return kind, dirt, cat, at
end

-- (switch helperReach, issues 4194 and 4195) A helper sets off for the cat at `place` of the line (as lineForWorkers
-- gave it): nothing is taken yet. The cat and its customer stay in the line, the other helpers leave it for
-- `seconds`, and the player may still take it. Returns the claim (for takeClaimed), where the helper stops for the
-- cat and its dirt level, or nil when nobody of that kind is at that place any more.
function SpaService.claimForWorker(
	player: Player,
	place: number,
	kind: string,
	seconds: number
): (unknown, CFrame?, number?)
	local line = queues[player]
	local order = ordersFor(player)[place]
	if line == nil or line[place] ~= kind or order == nil then
		return nil, nil, nil
	end
	local shownPlace = place + (if carrying[player] == CarryRules.DOOR then 1 else 0)
	local at = FigureService.reachSpot(player, shownPlace)
	if at == nil then
		return nil, nil, nil
	end
	order.helperUntil = os.clock() + seconds
	return order, at, order.dirt
end

-- (switch helperReach) The helper `helper` reached the cat they claimed (claimForWorker's `claim`): it is taken now,
-- as takeForWorker takes one, wherever its customer stands in the line by now. The helper has the cat in hand on
-- every device this moment, so no copy is left on the counter. Returns its kind and dirt level, or nil when it is
-- not in the line any more (the player took it, or its customer left): the helper then walks back with nothing.
function SpaService.takeClaimed(player: Player, claim: unknown, helper: string): (string?, number?)
	local line = queues[player]
	local place = if line then table.find(ordersFor(player), claim :: any) else nil
	local kind = if line and place then line[place] else nil
	if place == nil or kind == nil then
		return nil, nil
	end
	local order = ordersFor(player)[place]
	order.helperUntil = nil
	local taken, dirt, cat = SpaService.takeForWorker(player, place, kind, true, helper)
	if cat then
		cat:Destroy()
	end
	return taken, dirt
end

function SpaService.Init(services: { [string]: any })
	-- (stashBack, issue 4355) the cats in tubs, arms and lines and on their way: their models stay in every client
	services.AssetStashService.inPlay(function(): unknown
		return { cats, queues, takenFrom, visitorPending } :: { any }
	end)
end

function SpaService.Start()
	MascotService.whileInTub(function(player: Player): boolean
		local cat = cats[player]
		return cat ~= nil and cat.mascot == true
	end)
	NetService.on("RequestCat", { perSecond = 1, burst = 2 }, onRequestCat)
	task.spawn(function()
		while true do
			task.wait(1)
			if
				LiveFlags.isOn(HeartRules.FLAG)
				and LiveFlags.isOn(FLAG)
				and LiveFlags.isOn(CUSTOMERS_FLAG)
			then
				local ok, err = pcall(function()
					tickHearts()
					return nil :: any
				end)
				if not ok then
					warn("SpaService: heart bars:", err)
				end
			end
			if
				(
					SpaRules.benchOn(LiveFlags.isOn)
					or LiveFlags.isOn(SpaRules.TUTORIAL_BENCH_FLAG)
					or LiveFlags.isOn(ArrivalRules.FLAG) -- (arrivalClock) the clock is looked at every second
				)
				and LiveFlags.isOn(FLAG)
				and LiveFlags.isOn(CUSTOMERS_FLAG)
			then
				-- a short line takes its next customer when the refill time is up (switch benchGrow), and the
				-- tutorial's line grows to 2 at 2:00 (switch tutorialBench)
				local ok, err = pcall(function()
					for player, line in queues do
						if player.Parent ~= Players then
							continue
						end
						local before = #line
						local size = benchSize(player)
						if player:GetAttribute(SpaRules.BENCH_ATTRIBUTE) ~= size then
							player:SetAttribute(SpaRules.BENCH_ATTRIBUTE, size)
						end
						local room = waitingSize(player)
						local clock = arrivals[player]
						if clock and before >= room then
							ArrivalRules.full(clock) -- (arrivalClock) full: no count runs toward the next arrival
						end
						if before < room and #queueFor(player) ~= before then
							sendQueue(player)
						end
					end
					return nil :: any
				end)
				if not ok then
					warn("SpaService: bench:", err)
				end
			end
			if
				LiveFlags.isOn(SpecialRules.FLAG)
				and LiveFlags.isOn(FLAG)
				and LiveFlags.isOn(CUSTOMERS_FLAG)
			then
				local ok, err = pcall(function()
					tickVisitors()
					return nil :: any
				end)
				if not ok then
					warn("SpaService: special visitors:", err)
				end
			end
		end
	end)
	-- When the server saw the join, so the client can print how long the opening took to start (OpeningController).
	-- (adHold, issue 3470) with the switch on, when the player came in from behind Roblox's pre-roll ad instead.
	local function stampJoin(player: Player)
		AdHold.onConnected(player, function()
			if player:GetAttribute(SudsRules.JOINED_ATTRIBUTE) == nil then
				player:SetAttribute(SudsRules.JOINED_ATTRIBUTE, Workspace:GetServerTimeNow())
			end
		end)
		task.spawn(checkOwner, player)
		-- what is in their arms, for everyone else (showHeld): Suds while the box is open, and on a new character
		player:GetAttributeChangedSignal(SudsRules.BOX_ATTRIBUTE):Connect(function()
			showHeld(player)
		end)
		player.CharacterAdded:Connect(function()
			showHeld(player)
		end)
	end
	Players.PlayerAdded:Connect(stampJoin)
	for _, player in Players:GetPlayers() do
		stampJoin(player)
	end
	-- (rareMore) a switch that changes the chances changes them for the very next roll, so everyone's shown tier
	-- moves in the same moment: the board, the Index and the line never print the table the rolls just left.
	for _, flag in
		{
			CatRules.RARE_MORE_FLAG,
			CatRules.GRADE_STARS_FLAG,
			CatRules.BALANCE_FLAG,
			CatRules.LEGEND_LESS_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					local save = DataService.get(player)
					if save then
						player:SetAttribute(
							CatRules.TIER_ATTRIBUTE,
							SpaRarerRules.tier(save.stars, save.stations, LiveFlags.isOn)
						)
					end
				end
			end)
	end
	-- The chance board lights up from the second customer: once a save has stars, a customer was served.
	DataService.onLoaded:Connect(function(player: Player, save)
		local base = { play = save.playSeconds, at = os.clock() }
		playBase[player] = base
		-- (adHold, issue 3470) time behind Roblox's pre-roll ad is not play: special visitors count from the player
		-- coming in
		AdHold.onConnected(player, function()
			base.at = os.clock()
		end)
		restoreBench(player, save)
		if save.stars > 0 then
			player:SetAttribute(BOARD_LIT, true)
		end
		-- The board shows the chances of the player's star tier, the same table their rolls use.
		player:SetAttribute(
			CatRules.TIER_ATTRIBUTE,
			SpaRarerRules.tier(save.stars, save.stations, LiveFlags.isOn)
		)
		-- crates held, for the crates' HUD (issue 511); set here as special visitors are the first to give one
		player:SetAttribute(
			SpecialRules.CRATES_ATTRIBUTE,
			save.crates[SpecialRules.CRATE_KIND] or 0
		)
		-- Whether the opening plays is decided once, here, so it waits for the server's first read of the switches
		-- (a fraction of a second; at most LiveFlags.READ_WAIT_SECONDS).
		LiveFlags.waitForRead()
		if player.Parent ~= Players then
			return
		end
		-- The owner's opening replay (switch openingReplay): their kitten starts over. The owner check started as they
		-- joined and is usually done; wait a moment for it if not.
		if LiveFlags.isOn(SudsRules.REPLAY_FLAG) then
			local deadline = os.clock() + OWNER_WAIT_SECONDS
			while isOwner[player] == nil and os.clock() < deadline and player.Parent == Players do
				task.wait()
			end
			if replaying(player) then
				save.suds = SudsRules.NONE
			end
			if player.Parent ~= Players then
				return -- (issue 2948) left during the wait: nothing is written back for a gone player
			end
		end
		-- How far the opening's kitten got, for the client's opening and Suds (#285).
		player:SetAttribute(SudsRules.ATTRIBUTE, SudsRules.cleanStage(save.suds))
		-- A new save's box is marked the moment the save loads, not when the client first asks for a cat, so the
		-- truck can start as soon as the player's game shows the world, and the first spawn is already on the
		-- opening spot (Derek: hook them instantly). The save starts loading as the player joins, so it is usually
		-- ready before their game has finished loading.
		holdForBox(player)
		loadDone[player] = true
		if waiting[player] then
			waiting[player] = nil
			onRequestCat(player)
		end
	end)
	-- Asks that came before the first read of the switches (onRequestCat), for saves that are already loaded.
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.READ_ATTRIBUTE):Connect(function()
		if not LiveFlags.read() then
			return
		end
		-- Only once the save-loaded step is done: before it, the owner replay is not applied yet, and answering the ask
		-- would hand the owner a normal cat (Review-QA on #322). That step answers its own parked ask at its end.
		for player in table.clone(waiting) do
			if loadDone[player] then
				waiting[player] = nil
				onRequestCat(player)
			end
		end
	end)
	NetService.on("ReportScrubbed", { perSecond = 2 }, onScrubbed)
	NetService.on("ReportBrushStroke", { perSecond = 8 }, onBrushStroke)
	NetService.on("RequestPickBow", { perSecond = 2 }, onPickBow)
	NetService.on("ReportPerfume", { perSecond = 1, burst = 2 }, onPerfume)
	NetService.on("RequestPhoto", { perSecond = 2 }, onPhoto)
	NetService.on("RequestPickCustomer", { perSecond = 1, burst = 2 }, onPickCustomer)
	NetService.on("RequestOpenBox", { perSecond = 1 }, onOpenBox)
	NetService.on("RequestPlaceKitten", { perSecond = 1 }, onPlaceKitten)
	NetService.on("RequestTakeCat", { perSecond = 1, burst = 2 }, onTakeCat)
	NetService.on("RequestPlaceCat", { perSecond = 1, burst = 2 }, onPlaceCat)
	NetService.on("RequestCatBack", { perSecond = 0.5, burst = 1 }, onCatBack)
	NetService.on("RequestGiveUp", { perSecond = 0.5, burst = 1 }, onGiveUp)
	NetService.on("ReportToolPick", { perSecond = 2, burst = 4 }, onToolPick)
	-- (washPause's cap) the player touched their wash: only the time is kept, for their own cat in their own tub
	NetService.on("ReportWashBusy", { perSecond = 1 }, function(player: Player, rawId: unknown)
		local id = Guard.int(rawId, 1, MAX_CAT_ID)
		local cat = cats[player]
		if id ~= nil and cat ~= nil and cat.id == id and LiveFlags.isOn(HeartRules.PAUSE_FLAG) then
			washInputAt[player] = Workspace:GetServerTimeNow()
		end
	end)
	-- The opening or the kitten switched off while a kitten waits in a box: the box goes, and the tub gets him (or,
	-- with sudsWash off, the usual first cat).
	for _, flag in { SudsRules.BOX_FLAG, SudsRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				if LiveFlags.isOn(flag) then
					return
				end
				for _, player in Players:GetPlayers() do
					-- in the box, or opened and still being carried
					if player:GetAttribute(SudsRules.BOX_ATTRIBUTE) ~= nil then
						handOut(player)
					end
				end
			end)
	end

	-- Switch turned off: drop every cat, so turning it on again starts clean.
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG)
		:Connect(function()
			if not LiveFlags.isOn(FLAG) then
				table.clear(cats)
				table.clear(takenFrom)
				for player in table.clone(carrying) do
					carrying[player] = nil
					sayCarry(player, nil)
				end
			end
		end)
	-- Customers switched on or off: the next cat follows the switch; a queue left over is dropped.
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CUSTOMERS_FLAG)
		:Connect(function()
			if not LiveFlags.isOn(CUSTOMERS_FLAG) then
				for player in table.clone(carrying) do
					dropCarry(player)
				end
				table.clear(queues)
				table.clear(queueOrders)
			end
		end)
	-- The carry switched off: a cat at the door or in someone's arms goes straight into their tub.
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CarryRules.FLAG)
		:Connect(function()
			if LiveFlags.isOn(CarryRules.FLAG) then
				return
			end
			for player in table.clone(carrying) do
				dropCarry(player)
			end
		end)
	-- A later wash step switched on or off: the waiting cards show or drop its need at once (CatRules.liveNeeds).
	for _, need in CatRules.LATER_NEEDS do
		ReplicatedStorage
			:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WashDraft.NEED_FLAG[need])
			:Connect(function()
				if not LiveFlags.isOn(CUSTOMERS_FLAG) then
					return
				end
				for player in queues do
					sendQueue(player)
				end
			end)
	end
	-- The dirt levels switched on or off: the waiting customers' needs follow at once (their levels stay as rolled).
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. DirtRules.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(CUSTOMERS_FLAG) then
				return
			end
			for player, line in queues do
				queueFor(player)
				local orders = ordersFor(player)
				for place, kind in line do
					orders[place].needs = rollNeeds(kind, orders[place].dirt)
				end
				sendQueue(player)
			end
		end)
	Players.PlayerRemoving:Connect(function(player: Player)
		cats[player] = nil
		washHeld[player] = nil
		washHold[player] = nil
		washInputAt[player] = nil
		tookCat[player] = nil
		pickClocks[player] = nil
		nextId[player] = nil
		lastSeq[player] = nil
		queues[player] = nil
		refillAt[player] = nil
		arrivals[player] = nil
		queueOrders[player] = nil
		playBase[player] = nil
		noLeaveWas[player] = nil
		handedOut[player] = nil
		waiting[player] = nil
		loadDone[player] = nil
		isOwner[player] = nil
		carrying[player] = nil
		takenFrom[player] = nil
		visitorDue[player] = nil
		visitorPending[player] = nil
		visitedThisSession[player] = nil
	end)
end

return SpaService
