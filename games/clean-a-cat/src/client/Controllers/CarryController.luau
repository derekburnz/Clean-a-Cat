--!strict
-- CarryController: carrying a customer's cat from the door to the tub (switch customerCarry, claim #406). The owner's
-- dev note of 2026-11-25: "take it from customer and walk it over to the bathtub and when you put it in tub thats when
-- it puts you into the minigame scene". It works like the opening's carry of Suds (OpeningController), with the same
-- arms (Effects/Carry), floor trail and tub prompt.
--
-- The server says where the cat is with the Player attribute CarryRules.ATTRIBUTE, and this only draws it and asks:
--   "door"  the front customer holds it: a "Take" prompt on them. A tap walks the player up and asks RequestTakeCat.
--   "arms"  it is the player's: a client-only copy of the cat is lifted into their arms, and the trail and a
--           "Put in tub" prompt lead to the tub. A tap there hops it into the tub and asks RequestPlaceCat; the close-up
--           wash view starts at once (WashView, reason "carry") and the wash takes over when CatReady comes. With
--           autoTubDrop on (issue 2384) walking up to the tub does the same with no tap, once per carry.
--   nil     in the tub (or no carry): the copy goes; ScrubController's own cat is in the tub by then.
-- With counterLine on (issue 746), "door" puts a "Take cat" prompt on every waiting cat on the counter instead
-- (FigureService's CounterCat models, CounterRules); a tap walks the player up to that cat and asks
-- RequestTakeCat(place), so any cat can be taken from where it sits. Before the first customer is served only the
-- front one can (the server checks it too).
-- A copy that hopped in but was never taken (the server refused or never heard) is lifted back up after a few tries,
-- so the player is never left with a cat stuck in the tub and no wash. Nothing here decides anything.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TakeSteadyRules = require(Shared:WaitForChild("TakeSteadyRules"))

local Client = script.Parent.Parent
local AutoWalk = require(Client:WaitForChild("Spa"):WaitForChild("AutoWalk"))
local Carry = require(Client:WaitForChild("Effects"):WaitForChild("Carry"))
local ControlHold = require(Client:WaitForChild("Spa"):WaitForChild("ControlHold"))
local FloorTrail = require(Client:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local HelperTubLabel = require(Client:WaitForChild("Spa"):WaitForChild("HelperTubLabel"))
local OwnerPickup = require(Client:WaitForChild("Spa"):WaitForChild("OwnerPickup"))
local PickupPointer = require(Client:WaitForChild("Effects"):WaitForChild("PickupPointer"))
local PromptFocus = require(Client:WaitForChild("Spa"):WaitForChild("PromptFocus"))
local UI = require(Client:WaitForChild("UI"))
local WashView = require(Client:WaitForChild("Spa"):WaitForChild("WashView"))

local CarryController = {}

local PROMPT_REACH = 10 -- studs; well inside the server's CarryRules reaches
local PILLS_FLAG = "counterPills" -- issue 1263: each counter cat's pill over that cat, and a tap on the cat takes it
local PILL_ABOVE = "PillAbove" -- PromptController.ABOVE_ATTRIBUTE
local PILL_OVER = "PillOver" -- PromptController.OVER_ATTRIBUTE
local CARD_TOP = "CardTop" -- RarityMarkRules.OVER_ATTRIBUTE, on a counter cat with a heart bar over it

-- (issue 1922) The Take pill of counter cat `cat` rests on the top of that cat's heart bar and tag: the cat carries
-- where that is over its main part (CounterCardController), and the pill hangs from the tap box `box`, so the studs
-- are counted from the box's middle. Nothing to rest on (no card): the pill stays over the cat's top as before.
local function restPill(prompt: ProximityPrompt, cat: Model, box: BasePart)
	local top = cat:GetAttribute(CARD_TOP)
	local main = cat.PrimaryPart or cat:FindFirstChildWhichIsA("BasePart", true)
	local over: Vector2? = nil
	if typeof(top) == "Vector2" and main then
		over = Vector2.new(main.Position.Y + top.X - box.Position.Y, top.Y)
	end
	if prompt:GetAttribute(PILL_OVER) ~= over then
		prompt:SetAttribute(PILL_OVER, over)
	end
end
-- (switch takeSteady, issue 3143) Where `cat`'s tap box sits: on the seat the server gave its place, so the pill moves
-- once on a step up instead of sliding with the walk (TakeSteadyRules.anchor). Off: the cat's bounds, as before.
local function boxFrame(cat: Model): CFrame
	local bounds = cat:GetBoundingBox()
	if not LiveFlags.isOn(TakeSteadyRules.FLAG) then
		return bounds
	end
	return TakeSteadyRules.anchor(
		cat:GetAttribute(CounterRules.SPOT_AT_ATTRIBUTE),
		cat:GetPivot(),
		bounds
	)
end

-- (switch takePill, issue 1574, Derek 2026-12-03: "make the take cat ui smaller and better maybe a more obvious color
-- and just take") the take prompts read "Take" and PromptController draws their pill green
local TAKE_FLAG = "takePill"
local PILL_TAKE = "PillTake" -- PromptController.TAKE_ATTRIBUTE

-- (switch liftNear, issue 1734, Derek 2026-12-04: "when picking up a cat off counter it seems to appear around spudds
-- area and teleport/transport across the room into my hands") When the lift has no record of where the taken cat sat,
-- it starts from the nearest cat on the counter, else just in front of the player, never from the old line's front
-- spot (SpotQueue1), which with the counter line stands across the room.
local LIFT_FLAG = "liftNear"

local function takeWords(): string
	return if LiveFlags.isOn(TAKE_FLAG) then "Take" else "Take cat"
end
local HIT_FOLDER = "CleanACat_CounterHits"
local CLICK_REACH_COUNTER = 32 -- studs: a tap on a cat this far away walks the player up to take it
local PROMPT_HEIGHT = 3 -- studs above the front customer's spot, about their chest
local CAT_HEIGHT = 2 -- studs above the front spot where the cat sits in the carrier, where the lift starts
local STAND = 2.6 -- studs from the customer where the player stops to take the cat (as the opening's PICK_STAND)
local WALK_SECONDS = 4 -- the walk up gives up after this and the take is asked where they are
local RESEND_SECONDS = 2 -- an ask the server has not answered is sent again this often
local RESENDS = 3
local ASSET_WAIT_SECONDS = 5
local HOLD_REASON = "carry" -- ControlHold, while walking up to the customer
local VIEW_REASON = "carry" -- WashView, from the hop into the tub until the wash holds it
local WASH_FLAG = "washView"
local BODY_WAIT_SECONDS = 5 -- a new character's root and humanoid, after a reset while carrying
local BODY_TRIES = 6 -- waits of BODY_WAIT_SECONDS for that root: a slow phone can take longer than one (Review-QA, #414)
local BODY_SETTLE_SECONDS = 0.3
local COUNTER_FIND_SECONDS = 3 -- (nextCatCarry) how long a fetch looks for the counter's front cat
local COUNTER_SCAN_SECONDS = 0.5 -- how often the counter's prompts follow the line while a cat is at the door
local SERVED_ATTRIBUTE = "ChanceBoardLit" -- SpaService: true once a customer has been served (takes past the front open)
local CUSTOMERS_FOLDER = "Customers" -- FigureService's figures in the plot

local player = Players.LocalPlayer
local scrub: any = nil -- ScrubController: where the tub's seat is and the size a cat sits at there
local bubbles: any = nil -- BubbleController: whether the next cat waits on Suds's tip (switch tipTake)
local TIP_FLAG = "tipTake"
local pendingPlace: number? = nil -- (switch tipTake) the counter place tapped while the next cat waited on a tip
local pendingAt = 0 -- os.clock() of that tap: a tap whose cat never came to the door (a stray's turn) is dropped
local PENDING_SECONDS = 8
local HELD_ATTRIBUTE = "CarryHeldAs" -- on the client's own copy: how it is held, from the model it was made from

local prompt: BasePart? = nil -- the anchor of the current prompt ("Take" at the door or "Put in tub")
local carried: Model? = nil -- the client-only copy of the cat
local held: Carry.Handle? = nil
local trailShown = false -- the floor trail is this controller's (the opening uses it too)
local trailAt: Vector3? = nil -- where it leads
local LEAD_FLAG = "doorLead" -- (issue 1227) the trail leads to the cat waiting to be taken, at the door or counter
-- (issue 1383, Derek 2026-11-30: the tutorial's trail still showed long after it was done) with this switch on, the
-- trails to the cat to take and to the tub show only until the first session's tutorial ends; the prompts stay
local FIRST_ONLY_FLAG = "leadFirstOnly"
local TUTORIAL_DONE = "TutorialDone" -- OutdoorWalkRules.ATTRIBUTE: set by the server at SpaRules.TUTORIAL_ENDS_AT
local walking = false
local placing = false -- the copy is hopping in or in the tub, waiting for the server
-- (switch firstPointer) the server was asked to put the cat now in the arms into the tub; false again at each lift
local askedPlace = false
-- (switch autoTubDrop, issue 2384) the walk-up drop: `armed` while the cat in the arms may still be put in by walking
-- up (true at each new carry, false once it asked, true again after a step back out: CarryRules.autoPlace);
-- `liftedAt` is os.clock() of the last lift, so the arms close round the cat before it hops out again
local AUTO_CHECK_SECONDS = 0.2
local AUTO_SETTLE_SECONDS = 0.6
-- (switch loopQuick, issue 3183) `settle`: seconds after the lift before the cat may hop out again; shorter for a cat
-- a Next cat tap fetched (LoopQuickRules.settle)
local auto = { armed = false, liftedAt = 0, settle = AUTO_SETTLE_SECONDS }
-- (switch nextCatCarry, issue 3127) Next cat on a recap fetches the next cat: `at` is os.clock() of that tap (it lapses
-- after CarryRules.FETCH_SECONDS, or once used), `taking` is true from the fetch's take ask until the cat is in the
-- arms, when the walk back to the tub starts (Spa/AutoWalk; any move of the player's own ends it)
-- (switch recapPick, issue 3195) `pick`: the waiting cat whose face was tapped on the recap, nil for Next cat (the front)
-- (switch pickHold, issue 3503) `picked`: the running fetch came from a face, so the cat stays in the arms
local fetch = {
	at = -math.huge,
	taking = false,
	picked = false,
	pick = nil :: { place: number, cat: string }?,
}
-- (switch loopQuick, issue 3183) the fetch's dead time, cut: Shared.LoopQuickRules, required where it is used (this
-- file's top level is near Luau's 200 locals)
local function loopQuick(): any
	return require(Shared:WaitForChild("LoopQuickRules"))
end
-- (switch walkSteady, issue 3213) the take's quick second ask and the tub's ask before the landing
local function walkSteady(): any
	return require(Shared:WaitForChild("WalkSteadyRules"))
end
local turn = 0 -- bumped on every change of where the cat is, so a stale walk or resend stops
local counterPrompts: { [Model]: ProximityPrompt } = {} -- (switch counterLine) a prompt on each cat on the counter
-- (switch takeSteady, issue 3143) `shown`: the counter cat whose Take pill shows (TakeSteadyRules.pick); `aim`: the
-- cat being walked up to, which keeps it; `asking`: bumped by each take ask, so an older one stops
local steady: { shown: Model?, aim: Model?, asking: number, tapAt: number? } =
	{ shown = nil, aim = nil, asking = 0, tapAt = nil }
-- (switch takeButton, issue 3296; Derek 2026-12-16: "pickup button is not that easy to click on mobile should be
-- frictionless like a button to take in middle of screen ish") the take is one steady button on the screen (UI's
-- TakeButton) for the cat takeSteady picked, from as far as a tap on the cat reaches; that cat's pill over it is not
-- drawn meanwhile. Rules: Shared.TakeButtonRules, required where it is used (this file is near Luau's 200 locals).
local function takeButtonRules(): any
	return require(Shared:WaitForChild("TakeButtonRules"))
end
local function takeButtonOn(): boolean
	return LiveFlags.isOn(takeButtonRules().FLAG) and LiveFlags.isOn(TakeSteadyRules.FLAG)
end
local takenFrom: CFrame? = nil -- (switch counterLine) where the cat asked for sat, for the lift
-- (switch catBack, issue 1930) "Put back": while the cat is in the player's arms, a second pill where it was taken
-- from puts it back on the counter (RequestCatBack). It has its own key, so it shows beside the tub's pill.
local BACK_ICON = "Drop" -- the Drop pill's arrow onto a pad (UI/HUD/Icons); was the crate until issue 2557
local PILL_ICON = "PillIcon" -- PromptController.ICON_ATTRIBUTE
local BACK_OUT = 1.8 -- studs from the counter cat's spot toward the spa's inside, clear of the cat now sitting there
local BACK_DOWN = 1.2 -- and studs under it, so the pill is under that cat's heart bar and tag, not on them
local BACK_AGAIN_SECONDS = 2.5 -- an ask the server did not take: the pill comes again
local backPrompt: BasePart? = nil
-- (switch dropButton, issue 1981; Derek 2026-12-07: "the q to put back thing is really buggy and should just be a
-- like 'drop' button on the bottom of screen (don't have it for tutorial steps)") the HUD's Drop button in place of
-- that pill. What was wrong with the pill: it stood only at the counter place the cat came from, so it was out of
-- sight from the tub; it went quiet whenever the tub's own pill was in reach; a touch screen had no Q key and a
-- small pill to hit; and at a far counter place the server, which measured from the front place, refused the ask
-- with no sign. The button shows wherever the player stands, after the tutorial (TutorialDone).
local DROP_FLAG = "dropButton"
-- (catBack) the links that keep "Put back" quiet while the tub's own pill is in range, so only one pill shows at the
-- tub (Sync-Agent saw both there, 2026-12-07)
local backLinks: { RBXScriptConnection } = {}
local backAt: CFrame? = nil -- where the cat in the arms was lifted from
local was: string? = nil -- where the cat was at the last change

local function where(): string?
	local value = player:GetAttribute(CarryRules.ATTRIBUTE)
	return if type(value) == "string" then value else nil
end

local function clearCounter()
	for _, counterPrompt in counterPrompts do
		counterPrompt:Destroy()
	end
	table.clear(counterPrompts)
	UI.setTake(false) -- (takeButton) no cat left to take
end

local function clearBack()
	for _, link in backLinks do
		link:Disconnect()
	end
	table.clear(backLinks)
	local anchor = backPrompt
	backPrompt = nil
	if anchor then
		anchor:Destroy()
	end
	UI.setDrop(false) -- (dropButton)
end

-- (catBack) The pill of the step the player is on ("Put in the tub"), when it is in the world.
local function carryPrompt(): ProximityPrompt?
	local anchor = prompt
	if anchor == nil then
		return nil
	end
	local found = anchor:FindFirstChildWhichIsA("ProximityPrompt")
	if found and found:IsA("ProximityPrompt") then
		return found :: ProximityPrompt
	end
	return nil
end

-- (catBack) Is the player near enough to use that pill? Both pills showing at the tub reads as two jobs, and a kid
-- taps either one, so "Put back" stands down while the tub's pill is in range.
local function carryNear(): boolean
	local anchor = prompt
	local root = if player.Character then player.Character.PrimaryPart else nil
	if anchor == nil or root == nil then
		return false
	end
	return (anchor.Position - root.Position).Magnitude <= PROMPT_REACH
end

local function clearPrompt()
	clearCounter()
	clearBack()
	local anchor = prompt
	prompt = nil
	if anchor then
		anchor:Destroy()
	end
end

local function hideTrail()
	if trailShown then
		trailShown = false
		FloorTrail.hideOwn(trailAt)
		PickupPointer.hide()
	end
end

local function letGo()
	local handle = held
	held = nil
	if handle then
		handle.destroy()
	end
	local copy = carried
	carried = nil
	if copy then
		copy:Destroy()
	end
	placing = false
	WashView.set(VIEW_REASON, false)
end

-- A tap target at `cframe`: an invisible part with a prompt.
local function promptAt(
	cframe: CFrame,
	size: Vector3,
	action: string,
	fn: () -> (),
	focus: boolean?,
	hidden: boolean?
)
	clearPrompt()
	local anchor = Instance.new("Part")
	anchor.Name = "CleanACat_CarryPrompt"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = size
	anchor.CFrame = cframe
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.HoldDuration = 0
	p.RequiresLineOfSight = false
	p.MaxActivationDistance = PROMPT_REACH
	p:SetAttribute("PillWins", true) -- the carry's step always shows over a nearby board or crate (issue 648)
	if hidden then
		p:SetAttribute(CarryRules.PILL_HIDDEN, true) -- (tubNoPill) set before it is parented, so it is never drawn
	end
	p.Triggered:Connect(function(_who: Player)
		fn()
	end)
	p.Parent = anchor
	anchor.Parent = Workspace
	prompt = anchor
	if focus then
		PromptFocus.claim(p) -- with the cat in their arms, the tub's prompt always wins (switch promptFocus, #540)
	end
end

-- Sends `name` now and again every RESEND_SECONDS while the cat is still `from` in this turn; `onGiveUp` when the
-- server never moved it.
local function ask(name: string, from: string, onGiveUp: (() -> ())?, place: number?)
	local mine = turn
	Remotes.event(name):FireServer(place)
	task.spawn(function()
		for _ = 1, RESENDS do
			task.wait(RESEND_SECONDS)
			if turn ~= mine or where() ~= from then
				return
			end
			Remotes.event(name):FireServer(place)
		end
		task.wait(RESEND_SECONDS)
		if turn == mine and where() == from and onGiveUp then
			onGiveUp()
		end
	end)
end

-- (switch takeSteady, issue 3143) The take of counter cat `cat` (nil: the door's front customer, at `place`): waits for
-- the cat to sit (TakeSteadyRules.settleWait), then asks with its place as it is at each send, every RESEND_SECONDS,
-- while the cat is still at the door in this turn and no newer take was asked. A cat with no place any more (it left)
-- ends it: the pills stay for another tap. `onGiveUp` when the server never took it. Off: `ask`, as before.
local function askTake(cat: Model?, place: number?, onGiveUp: (() -> ())?)
	if not LiveFlags.isOn(TakeSteadyRules.FLAG) then
		ask("RequestTakeCat", CarryRules.DOOR, onGiveUp, place)
		return
	end
	local mine = turn
	steady.asking += 1
	local asking = steady.asking
	local function current(): boolean
		return turn == mine and steady.asking == asking and where() == CarryRules.DOOR
	end
	local function giveUp()
		steady.aim = nil
		local after = onGiveUp
		if after then
			after()
		end
	end
	task.spawn(function()
		if cat then
			-- (switch takeOnSit, issue 3217) the cat sits: the crate's fade is not waited for
			local left = TakeSteadyRules.settleWait(
				CounterRules.takeAt(
					cat:GetAttribute(CounterRules.READY_ATTRIBUTE),
					LiveFlags.isOn(CounterRules.TAKE_EARLY_FLAG)
				),
				Workspace:GetServerTimeNow()
			)
			if left > 0 then
				task.wait(left)
			end
		end
		-- (switch walkSteady, issue 3213) the second ask follows the first quickly: an ask that reached the server
		-- a moment before the cat sat no longer costs RESEND_SECONDS
		local quickAgain = LiveFlags.isOn(walkSteady().FLAG)
		for sent = 1, TakeSteadyRules.RESENDS + 1 do
			if not current() then
				return
			end
			local at = place
			if cat then
				at = TakeSteadyRules.placeNow(cat:GetAttribute(CounterRules.PLACE_ATTRIBUTE))
				if at == nil then
					giveUp()
					return
				end
			end
			Remotes.event("RequestTakeCat"):FireServer(at)
			task.wait(walkSteady().resend(quickAgain, sent, TakeSteadyRules.RESEND_SECONDS))
		end
		if current() then
			giveUp()
		end
	end)
end

-- (switch takeSteady) Where the player walks to take `cat`: the seat the server gave its place (where the server
-- measures the take from), not where a step up's walk has got to. Off: where the cat is.
local function takeAt(cat: Model): Vector3
	local seat = cat:GetAttribute(CounterRules.SPOT_AT_ATTRIBUTE)
	if LiveFlags.isOn(TakeSteadyRules.FLAG) and typeof(seat) == "CFrame" then
		return (seat :: CFrame).Position
	end
	return cat:GetPivot().Position
end

-- The player walks up to `target`, stopping STAND short of it, and turns to face it; then `onArrive`. Their own
-- walking is held on the way. Gives up after WALK_SECONDS.
local function walkUpTo(target: Vector3, onArrive: () -> ())
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if humanoid == nil or root == nil or not root:IsA("BasePart") then
		onArrive()
		return
	end
	local body = root :: BasePart
	local flat = Vector3.new(target.X, body.Position.Y, target.Z)
	local away = body.Position - flat
	local function face()
		if (flat - body.Position).Magnitude > 0.1 then
			body.CFrame = CFrame.lookAt(body.Position, flat)
		end
	end
	if away.Magnitude <= STAND + 0.5 then
		face()
		onArrive()
		return
	end
	walking = true
	ControlHold.set(HOLD_REASON, true)
	local done = false
	local connection: RBXScriptConnection? = nil
	local function finish()
		if done then
			return
		end
		done = true
		walking = false
		if connection then
			connection:Disconnect()
		end
		ControlHold.set(HOLD_REASON, false)
		if player.Character == character then
			face()
		end
		onArrive()
	end
	connection = (humanoid :: Humanoid).MoveToFinished:Connect(finish);
	(humanoid :: Humanoid):MoveTo(flat + away.Unit * STAND)
	task.delay(WALK_SECONDS, finish)
end

local function frontSpot(): CFrame
	return SpaLayout.lineSpot("SpotQueue", 1)
end

type GoCat = { place: number, at: Vector3, ready: boolean } -- GoCatRules.Cat

-- (switch counterLine) The cats on the counter of the player's own plot, each with its place.
local function counterCats(): { [Model]: number }
	local found: { [Model]: number } = {}
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	local folder = if plot then plot:FindFirstChild(CUSTOMERS_FOLDER) else nil
	if folder == nil then
		return found
	end
	for _, item in folder:GetDescendants() do
		local place = item:GetAttribute(CounterRules.PLACE_ATTRIBUTE)
		if item:IsA("Model") and item.Name == CounterRules.CAT_NAME and type(place) == "number" then
			found[item :: Model] = place
		end
	end
	return found
end

-- (switch tipTake, issue 1017) Whether the next cat waits on Suds's tip after a recap card: the cats on the counter
-- still look ready to take, so they keep their prompt and a tap brings the next cat now.
local function holdingForTip(): boolean
	return where() == nil
		and LiveFlags.isOn(TIP_FLAG)
		and LiveFlags.isOn(CounterRules.FLAG)
		and bubbles ~= nil
		and bubbles.holdingNextCat() == true
end

-- (switch tipTake) Takes the cat tapped while the next cat waited on a tip, now that it is at the door. Its place is
-- the same: the door's customer is the one who stood first.
local function takePending()
	local place = pendingPlace
	pendingPlace = nil
	if
		place == nil
		or walking
		or where() ~= CarryRules.DOOR
		or os.clock() - pendingAt > PENDING_SECONDS
	then
		return
	end
	for cat, at in counterCats() do
		if at == place then
			takenFrom = cat:GetPivot()
		end
	end
	OwnerPickup.expect(place) -- (switch ownerPickup) this customer waits by the door for the clean cat
	ask("RequestTakeCat", CarryRules.DOOR, nil, place)
end

-- (switch counterLine) A tap on `cat` on the counter, from its prompt or (counterPills) a tap on the cat itself.
local function takeFromCounter(cat: Model)
	if takeButtonOn() then
		-- (takeButton) the button, its key and the cat's own prompt can all answer one press: it counts once
		local at = os.clock()
		if not takeButtonRules().counts(at, steady.tapAt) then
			return
		end
		steady.tapAt = at
	end
	local now = cat:GetAttribute(CounterRules.PLACE_ATTRIBUTE)
	if not walking and type(now) == "number" and holdingForTip() then
		-- (tipTake) the tap asks for the next cat now; this cat is taken once it is at the door
		pendingPlace = now :: number
		pendingAt = os.clock()
		bubbles.hurry()
		walkUpTo(cat:GetPivot().Position, function()
			if where() == CarryRules.DOOR then
				takePending()
			end
		end)
		return
	end
	if walking or where() ~= CarryRules.DOOR or type(now) ~= "number" then
		return
	end
	local mine = turn
	if LiveFlags.isOn(TakeSteadyRules.FLAG) then
		steady.aim = cat -- (takeSteady) its pill stays while the player walks up
	end
	walkUpTo(takeAt(cat), function()
		local still = cat:GetAttribute(CounterRules.PLACE_ATTRIBUTE)
		if turn == mine and where() == CarryRules.DOOR and type(still) == "number" then
			takenFrom = cat:GetPivot()
			OwnerPickup.expect(still)
			if LiveFlags.isOn(TakeSteadyRules.FLAG) then
				askTake(cat, still)
			else
				ask("RequestTakeCat", CarryRules.DOOR, nil, still)
			end
		elseif steady.aim == cat then
			steady.aim = nil
		end
	end)
end

-- (switch counterPills, issue 1263) A see-through box over `cat`'s whole body: the counter's prompt sits on it, so its
-- pill stands centred over that cat, and a tap or click on the cat itself takes it (a ClickDetector; the figures
-- themselves catch no rays). Kept in its own folder, so nothing that measures the cat counts it.
local function hitboxFor(cat: Model): BasePart
	local _, size = cat:GetBoundingBox()
	local frame = boxFrame(cat)
	local box = Instance.new("Part")
	box.Name = "CleanACat_CounterHit"
	box.Anchored = true
	box.CanCollide = false
	box.CanTouch = false
	box.CanQuery = true -- the ClickDetector needs the box to catch the tap
	box.Transparency = 1
	box.CastShadow = false
	box.Size = size + Vector3.new(0.3, 0.3, 0.3)
	box.CFrame = frame
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = CLICK_REACH_COUNTER
	click.MouseClick:Connect(function()
		takeFromCounter(cat)
	end)
	click.Parent = box
	local folder = Workspace:FindFirstChild(HIT_FOLDER)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = HIT_FOLDER
		folder.Parent = Workspace
	end
	box.Parent = folder
	return box
end

-- (switch takeButton, issue 3296) Shows the screen's Take button while the cat takeSteady picked (`steady.shown`)
-- waits within TakeButtonRules.REACH, no walk up or ask is under way and prompts are allowed (no window, no wash);
-- hides it otherwise. `from`: where the player stands. The button shows that cat's own prompt keys and stands just
-- under the cat as the camera sees it (the lowest point of its tap box; nil with the cat behind the camera).
local function syncTakeButton(from: Vector3?)
	local cat = steady.shown
	local counterPrompt = if cat then counterPrompts[cat] else nil
	local anchor = if counterPrompt then counterPrompt.Parent else nil
	-- (switch takeNear, issue 3491) only close by, with a little give once shown, and only while the cat is in view;
	-- (switch takeClose, issue 3568) a few steps along the floor
	local rules = takeButtonRules()
	local near = LiveFlags.isOn(rules.NEAR_FLAG)
	local close = near and LiveFlags.isOn(rules.CLOSE_FLAG)
	local away: number? = nil
	if from and anchor and anchor:IsA("BasePart") then
		away = rules.away((anchor :: BasePart).Position, from, close)
	end
	local show = counterPrompt ~= nil
		and rules.shows(
			takeButtonOn(),
			away,
			where() == CarryRules.DOOR or holdingForTip(),
			walking or steady.aim ~= nil,
			game:GetService("ProximityPromptService").Enabled,
			rules.reach(near, UI.takeShown(), close)
		)
	if show and counterPrompt then
		local under: Vector2? = nil
		local camera = Workspace.CurrentCamera
		if camera and anchor and anchor:IsA("BasePart") then
			local box = anchor :: BasePart
			local point = camera:WorldToScreenPoint(box.Position - Vector3.yAxis * (box.Size.Y / 2))
			if point.Z > 0 then
				under = Vector2.new(point.X, point.Y)
			end
		end
		UI.setTake(true, counterPrompt.KeyboardKeyCode, counterPrompt.GamepadKeyCode, under, near)
	else
		UI.setTake(false)
	end
end

-- (switch takeSteady, issue 3143) Roblox shows one prompt a key, the nearest, so with a Take prompt on every counter
-- cat the one pill hopped from cat to cat as the player or the line moved. With the switch on only one is enabled:
-- the cat being walked up to, else the one that has it until another is clearly nearer (TakeSteadyRules.pick). A tap
-- on any cat itself (counterPills) still takes it. Off: every prompt enabled, as before.
local function steadyPick()
	if not LiveFlags.isOn(TakeSteadyRules.FLAG) then
		steady.shown, steady.aim = nil, nil
		for _, counterPrompt in counterPrompts do
			if not counterPrompt.Enabled then
				counterPrompt.Enabled = true
			end
		end
		syncTakeButton(nil)
		return
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		syncTakeButton(nil)
		return
	end
	local from = (root :: BasePart).Position
	-- (switch takeFace, issue 3732; Derek 2026-12-21: "too sticky to last cat") along the floor, toward the cat the
	-- player faces, with a small margin (TakeFaceRules, required here: this file is near Luau's 200 locals)
	local face: any = if LiveFlags.isOn("takeFace")
		then require(Shared:WaitForChild("TakeFaceRules"))
		else nil
	local facing = (root :: BasePart).CFrame.LookVector
	local away: { [Model]: number } = {}
	local order: { Model } = {}
	for cat, counterPrompt in counterPrompts do
		local anchor = counterPrompt.Parent
		if anchor and anchor:IsA("BasePart") then
			local at = (anchor :: BasePart).Position
			away[cat] = if face then face.score(at, from, facing) else (at - from).Magnitude
			table.insert(order, cat)
		end
	end
	table.sort(order, function(a: Model, b: Model): boolean
		local pa: unknown = a:GetAttribute(CounterRules.PLACE_ATTRIBUTE)
		local pb: unknown = b:GetAttribute(CounterRules.PLACE_ATTRIBUTE)
		local na = if type(pa) == "number" then pa else math.huge
		local nb = if type(pb) == "number" then pb else math.huge
		return na < nb
	end)
	local pick = TakeSteadyRules.pick(
		away,
		order,
		steady.shown,
		steady.aim,
		if face then face.MARGIN else TakeSteadyRules.MARGIN
	)
	steady.shown = pick
	local button = takeButtonOn()
	for cat, counterPrompt in counterPrompts do
		local on = cat == pick
		if counterPrompt.Enabled ~= on then
			counterPrompt.Enabled = on
		end
		-- (takeButton) the screen's button stands for the pill: the prompt keeps its key, its pill is not drawn
		if (counterPrompt:GetAttribute(CarryRules.PILL_HIDDEN) == true) ~= button then
			counterPrompt:SetAttribute(CarryRules.PILL_HIDDEN, if button then true else nil)
		end
	end
	syncTakeButton(from)
end

-- (switch counterPills) Each frame every hit box sits on its cat: counter cats are seated on the device after the box
-- is made (CustomerWalkController.seatCounterCat at the mat, the crate's settle), so a box set once stays at the
-- server's spot (Review-QA on #1297). At most one box per counter cat; the follow stops when none is left.
local boxFollow: RBXScriptConnection? = nil
local function followBoxes()
	if boxFollow ~= nil then
		return
	end
	boxFollow = RunService.PreRender:Connect(function()
		local any = false
		for cat, counterPrompt in counterPrompts do
			local box = counterPrompt.Parent
			if box and box:IsA("BasePart") and box.Name == "CleanACat_CounterHit" then
				any = true
				if cat.Parent ~= nil then
					local frame = boxFrame(cat)
					if (box :: BasePart).CFrame ~= frame then
						(box :: BasePart).CFrame = frame
						restPill(counterPrompt, cat, box :: BasePart) -- (issue 1922) the pill stays on the bar's top
					end
				end
			end
		end
		if any then
			steadyPick()
		else
			UI.setTake(false) -- (takeButton)
			local connection = boxFollow
			boxFollow = nil
			if connection then
				connection:Disconnect()
			end
		end
	end)
end

local boxWarned = false -- (issue 1330) a failed tap box is warned about once a session

-- (switch counterLine) A "Take cat" prompt on each cat on the counter, following the line as it changes.
local function syncCounter()
	local served = player:GetAttribute(SERVED_ATTRIBUTE) == true
	local wanted = counterCats()
	local now = Workspace:GetServerTimeNow()
	local keepMoving = LiveFlags.isOn(TakeSteadyRules.FLAG)
	-- (switch counterCrate) a cat still coming out of its crate is not offered yet; the scan offers it once it sits.
	-- (switch takeSteady) a cat already offered keeps its pill when a step up times its set-down again.
	for cat, place in wanted do
		local settled = CounterRules.takeable(
			cat:GetAttribute(CounterRules.READY_ATTRIBUTE),
			now,
			LiveFlags.isOn(CounterRules.TAKE_EARLY_FLAG)
		)
		local had: ProximityPrompt? = counterPrompts[cat]
		local offered = if keepMoving
			then TakeSteadyRules.offered(had ~= nil, place, served, settled)
			else settled
		if not offered then
			wanted[cat] = nil
		end
	end
	for cat, counterPrompt in counterPrompts do
		local place = wanted[cat]
		if place == nil or (place > 1 and not served) or counterPrompt.Parent == nil then
			counterPrompt:Destroy()
			counterPrompts[cat] = nil
		else
			local box = counterPrompt.Parent
			if box and box:IsA("BasePart") and box.Name == "CleanACat_CounterHit" then
				(box :: BasePart).CFrame = boxFrame(cat) -- (counterPills) the line moved: the box follows
				restPill(counterPrompt, cat, box :: BasePart)
			end
		end
	end
	for cat, place in wanted do
		if counterPrompts[cat] or (place > 1 and not served) then
			continue
		end
		local holder = cat.PrimaryPart or cat:FindFirstChildWhichIsA("BasePart", true)
		if holder == nil then
			continue
		end
		local p = Instance.new("ProximityPrompt")
		p.Name = "CleanACat_CounterTake"
		p.ActionText = takeWords()
		p:SetAttribute(PILL_TAKE, true)
		if takeButtonOn() then
			p:SetAttribute(CarryRules.PILL_HIDDEN, true) -- (takeButton) set before it is parented: never drawn
		end
		p.HoldDuration = 0
		p.RequiresLineOfSight = false
		p.MaxActivationDistance = PROMPT_REACH
		p.Triggered:Connect(function(_who: Player)
			takeFromCounter(cat)
		end)
		if LiveFlags.isOn(PILLS_FLAG) then
			-- (issue 1330) a box that cannot take its prompt is dropped with it, the reason is warned once, and the next
			-- scan makes a fresh one, so one bad box never leaves a cat with no Take cat.
			local box: BasePart? = nil
			local placed, why = pcall(function()
				local made = hitboxFor(cat)
				box = made
				p:SetAttribute(PILL_ABOVE, true)
				p.Parent = made
			end)
			local madeBox = box
			if not placed or madeBox == nil then
				if not boxWarned then
					boxWarned = true
					warn(
						`[CarryController] a counter cat's tap box failed, retrying on the next scan: {why}`
					)
				end
				pcall(function()
					p:Destroy()
					if madeBox then
						madeBox:Destroy()
					end
				end)
				continue
			end
			local hit = madeBox :: BasePart
			restPill(p, cat, hit)
			local onTop = cat:GetAttributeChangedSignal(CARD_TOP):Connect(function()
				if p.Parent == hit then
					restPill(p, cat, hit)
				end
			end)
			p.Destroying:Connect(function()
				onTop:Disconnect()
			end)
			-- deferred: when the box itself is being destroyed (its prompt goes with it), destroying it again from
			-- inside that is the locked-Parent error of issue 1330 (Review-QA on 1332)
			p.Destroying:Connect(function()
				task.defer(function()
					if hit.Parent ~= nil then
						hit:Destroy()
					end
				end)
			end)
			followBoxes()
		else
			p.Parent = holder
		end
		counterPrompts[cat] = p
	end
	steadyPick()
end

-- (switch counterLine) Offers every cat on the counter while the next cat is at the door. False when there is none to
-- offer (the figures are not drawn), so the front customer's own prompt is used.
local function offerCounter(): boolean
	if not LiveFlags.isOn(CounterRules.FLAG) or next(counterCats()) == nil then
		return false
	end
	local mine = turn
	-- the scan starts first, so one failed sync can never stop the retries (issue 1330)
	task.spawn(function()
		while turn == mine and where() == CarryRules.DOOR do
			task.wait(COUNTER_SCAN_SECONDS)
			if turn == mine and where() == CarryRules.DOOR then
				syncCounter()
			end
		end
	end)
	syncCounter()
	return true
end

-- (switch doorLead, issue 1227; Derek 2026-11-30: "the go get your first cat should have an arrow to it no need to
-- click the show me box") Where the cat to take sits: the front cat on the counter (counterLine), else the door's
-- front spot.
-- (switch takeOne, issue 3629) With takeSteady on it is the cat takeSteady picked (`steady.shown`, the one the Take
-- button and its key take), so the "Take the cat" finger and the button name one cat (TakeOneRules.aim).
-- The cat itself comes second, nil with none drawn on the counter.
local function takeSpot(): (Vector3, Model?)
	local cats = counterCats()
	local front: Model? = nil
	for cat, place in cats do
		if place == 1 then
			front = cat
		end
	end
	local rules = require(Shared:WaitForChild("TakeOneRules"))
	local on = LiveFlags.isOn(rules.FLAG) and LiveFlags.isOn(TakeSteadyRules.FLAG)
	local shown = steady.shown
	local picked: Model? = if shown and cats[shown] ~= nil then shown else nil
	local cat: Model? = rules.aim(on, picked, front)
	if cat then
		return cat:GetPivot().Position, cat
	end
	return frontSpot().Position, nil
end

-- (switch takeSat, issue 4277; Derek 2026-12-24: "don't show the take the cat arrow while its in crate wait until on
-- counter") Whether the take guide may point at `cat` (nil: none drawn on the counter) now: once this device shows it
-- out of its crate (TakeSatRules). `noneSince`: when the guide first found no cat drawn; `try`: the newest lead retry.
local sat: { noneSince: number?, try: number } = { noneSince = nil, try = 0 }
local function satNow(cat: Model?): boolean
	local rules = require(Shared:WaitForChild("TakeSatRules"))
	local on = LiveFlags.isOn(rules.FLAG)
	if cat then
		sat.noneSince = nil
		local crate = require(Client:WaitForChild("Effects"):WaitForChild("CounterCrate"))
		return rules.points(
			on,
			cat:GetAttribute(crate.OUT_ATTRIBUTE) == true,
			cat:GetAttribute(CounterRules.READY_ATTRIBUTE),
			Workspace:GetServerTimeNow()
		)
	end
	local since = sat.noneSince or os.clock()
	sat.noneSince = since
	local counter = LiveFlags.isOn(CounterRules.FLAG) and SpaLayout.big()
	return rules.pointsAtNone(on, counter, os.clock() - since)
end

-- Whether the carry's trails still guide this player: always, unless leadFirstOnly is on and the tutorial is done.
local function guiding(): boolean
	return not (LiveFlags.isOn(FIRST_ONLY_FLAG) and player:GetAttribute(TUTORIAL_DONE) == true)
end

-- (switch questArrow, issue 4584) Whether the current quest needs a cat, so an arrow may point at one.
local function questWantsCat(): boolean
	local rules = require(Shared:WaitForChild("QuestArrowRules"))
	return rules.wantsCat(function(name: string): unknown
		return player:GetAttribute(name)
	end, LiveFlags.isOn)
end

-- (switch doorLead) While a cat waits to be taken, the floor trail (and with goalArrow its big arrow) leads to it,
-- with no tap on Suds's "Show me". It goes when the cat is in the player's arms, and the tub's trail takes over.
local leadToTake: () -> ()
function leadToTake()
	if not LiveFlags.isOn(LEAD_FLAG) or where() ~= CarryRules.DOOR or not guiding() then
		return
	end
	if not questWantsCat() then
		return -- (questArrow) questMoved calls again when the quest changes
	end
	local spot, cat = takeSpot()
	if not satNow(cat) then
		-- (takeSat) the cat is still in its crate: look again until it sits
		sat.try += 1
		local mine, try = turn, sat.try
		task.delay(COUNTER_SCAN_SECONDS, function()
			if turn == mine and sat.try == try then
				leadToTake()
			end
		end)
		return
	end
	-- (switch pickupPointer, issue 1902) a small bouncing pointer over the cat, not a line over the floor
	local pointer = LiveFlags.isOn(PickupPointer.FLAG)
	local shown = if pointer then PickupPointer.target() else FloorTrail.target()
	if trailShown and shown ~= nil and (shown - spot).Magnitude < 0.5 then
		return -- already leads there
	end
	local before = trailAt
	trailShown, trailAt = true, spot
	-- (arrowGate) the arrow is for a cat that waits at the door while the quest needs one
	local why = {
		can = function(): boolean
			return guiding() and questWantsCat()
		end,
		done = function(): boolean
			return where() ~= CarryRules.DOOR
		end,
	}
	if pointer then
		FloorTrail.hideOwn(before)
		PickupPointer.show(spot, why)
	else
		PickupPointer.hide()
		FloorTrail.show(spot, why)
	end
end

-- "door": the front customer holds the cat; "Take" walks the player up and asks for it.
local function offerTake()
	sat.noneSince = nil
	letGo()
	hideTrail()
	takenFrom = nil
	if offerCounter() then
		leadToTake()
		return
	end
	local front = frontSpot()
	promptAt(front * CFrame.new(0, PROMPT_HEIGHT, 0), Vector3.new(2, 2, 2), takeWords(), function()
		if walking or where() ~= CarryRules.DOOR then
			return
		end
		local mine = turn
		walkUpTo(front.Position, function()
			if turn == mine and where() == CarryRules.DOOR then
				OwnerPickup.expect(1)
				ask("RequestTakeCat", CarryRules.DOOR, nil)
			end
		end)
	end)
	local doorTake = if prompt then prompt:FindFirstChildOfClass("ProximityPrompt") else nil
	if doorTake then
		doorTake:SetAttribute(PILL_TAKE, true)
	end
	-- (switch counterLine) on a join the counter's figures, or their CounterPlace, can reach this device after the
	-- first try (issue 872, Sync-Agent's dev run): look again while the cat waits at the door, and swap the front
	-- prompt for the counter's once they are there
	if LiveFlags.isOn(CounterRules.FLAG) then
		local mine = turn
		task.spawn(function()
			while turn == mine and where() == CarryRules.DOOR do
				task.wait(COUNTER_SCAN_SECONDS)
				if turn == mine and where() == CarryRules.DOOR and next(counterCats()) ~= nil then
					clearPrompt()
					offerCounter()
					leadToTake() -- the counter's front cat, now that it is there
					return
				end
			end
		end)
	end
	leadToTake()
end

-- (switch nextCatCarry) Whether a Next cat tap still asks for the next cat to be fetched.
local function fetching(): boolean
	return LiveFlags.isOn(CarryRules.NEXT_FLAG)
		and os.clock() - fetch.at <= CarryRules.FETCH_SECONDS
end

-- (switch nextCatCarry) The cat waits at the door after a Next cat tap: walk the player up to the front waiting cat
-- (the counter's place 1, else the door's front customer) and take it, as a tap on its Take would. The counter's cat
-- can reach this device a moment after the door does (offerTake's scan), so it is looked for a little while.
local function fetchFront()
	if not fetching() or walking or where() ~= CarryRules.DOOR then
		return
	end
	fetch.at = -math.huge -- used: one fetch a tap
	local picked = fetch.pick
	fetch.pick = nil
	fetch.picked = picked ~= nil
	local mine = turn
	task.spawn(function()
		local cat: Model? = nil
		if LiveFlags.isOn(CounterRules.FLAG) and SpaLayout.big() then
			local giveUp = os.clock() + COUNTER_FIND_SECONDS
			while cat == nil and os.clock() < giveUp and turn == mine do
				-- (switch recapPick) the cat picked on the recap, where it sits now; gone: the front cat
				local want = 1
				if picked then
					local seen: { { place: number, kind: string? } } = {}
					for found, place in counterCats() do
						local kind = found:GetAttribute(CounterRules.KIND_ATTRIBUTE)
						table.insert(
							seen,
							{ place = place, kind = if type(kind) == "string" then kind else nil }
						)
					end
					local RecapPickRules = require(Shared:WaitForChild("RecapPickRules")) :: any
					want = RecapPickRules.resolve(picked, seen) or 1
				end
				for found, place in counterCats() do
					if place == want then
						cat = found
					end
				end
				if cat == nil then
					task.wait(COUNTER_SCAN_SECONDS / 2)
				end
			end
		end
		if turn ~= mine or walking or where() ~= CarryRules.DOOR then
			return
		end
		local spot = if cat then takeAt(cat) else frontSpot().Position
		if cat and LiveFlags.isOn(TakeSteadyRules.FLAG) then
			steady.aim = cat -- (takeSteady) the fetched cat's pill stays while the walk passes the others
		end
		local asked = false
		local function take()
			if asked then
				return
			end
			asked = true
			local place: number? = nil
			if cat then
				local still = cat:GetAttribute(CounterRules.PLACE_ATTRIBUTE)
				place = if type(still) == "number" then still else 1
				takenFrom = cat:GetPivot()
			end
			OwnerPickup.expect(place or 1)
			fetch.taking = true
			askTake(cat, place, function()
				fetch.taking = false
			end)
		end
		-- (switch loopQuick, issue 3183) the take is asked on the way, LoopQuickRules.TAKE_REACH from the seat, and the
		-- walk goes on until the cat is in the arms (update then turns the player back to the tub)
		local quick = LiveFlags.isOn(loopQuick().FLAG)
		walking = true
		AutoWalk.go(spot, STAND, function(): boolean
			local going = turn == mine and where() == CarryRules.DOOR
			if going and quick and not asked then
				local character = player.Character
				local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
				if
					root
					and root:IsA("BasePart")
					and loopQuick().takeNow(true, (root :: BasePart).Position, spot)
				then
					take()
				end
			end
			return going
		end, function()
			walking = false
			if turn ~= mine or where() ~= CarryRules.DOOR then
				return
			end
			take()
		end, function()
			walking = false
			if steady.aim == cat then
				steady.aim = nil
			end
			-- (loopQuick) the player took the walk over after the take was asked: the cat still comes to the arms,
			-- and the walk back to the tub is theirs too
			if asked and turn == mine and where() == CarryRules.DOOR then
				fetch.taking = false
			end
		end)
	end)
end

-- A client-only copy of the cat of `kind`, posed to sit, that never collides, catches a ray or touches anything.
local function copyOf(kind: string): Model?
	local assets = ReplicatedStorage:WaitForChild("Assets", ASSET_WAIT_SECONDS)
	local found = assets :: Instance
	local asset = if assets
		then found:FindFirstChild((CarryRules.modelName(kind, function(name: string): boolean
			return found:FindFirstChild(name) ~= nil
		end, LiveFlags.isOn(CarryRules.LOAF_FLAG))))
		else nil
	if not (asset and asset:IsA("Model")) then
		warn(`CarryController: ReplicatedStorage.Assets has no dirty model for {kind}`)
		return nil
	end
	local model = asset:Clone() :: Model
	model.Name = "CleanACat_CarriedCat"
	-- (switch carrySize, issue 1266) the size it had waiting on the counter or in its carrier, not the asset's own
	if LiveFlags.isOn(CarryRules.SIZE_FLAG) then
		model:ScaleTo(CounterRules.CAT_SCALE)
	end
	-- (switch heldDirt, issue 1153) its own dirt level, which the server puts on this character with the take. The
	-- attribute can replicate after the take, so the copy also trims (once) when it arrives while the copy is held.
	local character = player.Character
	if LiveFlags.isOn(CarryRules.DIRT_FLAG) and character then
		local DirtRules = require(Shared:WaitForChild("DirtRules"))
		local function trimNow(): boolean
			local dirt = DirtRules.levelOf(character:GetAttribute(CarryRules.CHARACTER_DIRT))
			if dirt then
				DirtRules.trim(model, dirt)
			end
			return dirt ~= nil
		end
		if not trimNow() then
			local changed: RBXScriptConnection? = nil
			changed = character
				:GetAttributeChangedSignal(CarryRules.CHARACTER_DIRT)
				:Connect(function()
					if trimNow() and changed then
						changed:Disconnect()
					end
				end)
			model.Destroying:Once(function()
				if changed then
					changed:Disconnect()
				end
			end)
		end
	end
	model:SetAttribute(
		HELD_ATTRIBUTE,
		if CarryRules.isLoaf(asset.Name) then CarryRules.LOAF else CarryRules.SIT
	)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		elseif item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy()
		end
	end
	return model
end

local leadToTub: () -> ()

-- Lifts the copy into the player's arms from `from` (the carrier, or the tub after a refused place); `reach` bends
-- down for it first. (switch loopQuick, issue 3183) `quick`: a Next cat tap's fetch, which is already walking back to
-- the tub: no bend, the arms fold round the cat on the way, and it may hop into the tub once they have.
local function lift(kind: string, from: CFrame?, reach: boolean, quick: boolean?)
	askedPlace = false
	local character = player.Character
	if character == nil then
		return
	end
	local copy = carried
	if copy == nil then
		copy = copyOf(kind)
		if copy == nil or where() ~= CarryRules.ARMS then
			if copy then
				copy:Destroy()
			end
			return
		end
		carried = copy
	end
	local model = copy :: Model
	local root = character:FindFirstChild("HumanoidRootPart")
	if from then
		if reach then
			backAt = from -- (catBack) a take: where it can be put back
		end
		model:PivotTo(from)
	elseif model.Parent == nil and root and root:IsA("BasePart") then
		model:PivotTo((root :: BasePart).CFrame) -- a new copy with no spot (after a reset): it starts at the player
	end
	model.Parent = Workspace
	local before = held
	if before then
		before.destroy()
	end
	-- (switch loafCarry) a held loaf lies across the arms like Suds; any other body sits on them
	local heldAs: Carry.Held = if model:GetAttribute(HELD_ATTRIBUTE) == CarryRules.LOAF
		then "loaf"
		else "sit"
	held = Carry.hold(character, model, heldAs, reach and quick ~= true)
	placing = false
	auto.liftedAt = os.clock()
	auto.settle = if quick
		then loopQuick().settle(true, AUTO_SETTLE_SECONDS)
		else AUTO_SETTLE_SECONDS
	leadToTub()
end

-- "Put in tub": the arms open, the cat hops onto the seat, the wash view starts, and the server is asked to take it.
-- If it never does, the cat is lifted back up and the prompt comes again.
local function putIn()
	local handle = held
	if handle == nil or placing or where() ~= CarryRules.ARMS then
		return
	end
	placing = true
	auto.armed = false -- (autoTubDrop) a tap counts too: a refused ask never repeats by itself at the tub
	clearPrompt()
	hideTrail()
	if LiveFlags.isOn(WASH_FLAG) then
		WashView.set(VIEW_REASON, true)
	end
	local seat: CFrame = if scrub then scrub.seatSpot() else SpaLayout.tubSpot()
	local mine = turn
	local asked = false
	local function askPlace()
		if asked or turn ~= mine or where() ~= CarryRules.ARMS then
			return
		end
		asked = true
		askedPlace = true
		ask("RequestPlaceCat", CarryRules.ARMS, function()
			-- refused or lost: back into the arms, the view back to the player's
			askedPlace = false -- (switch firstPointer) also when no lift follows: the ask did not count
			WashView.set(VIEW_REASON, false)
			local kind = player:GetAttribute(CarryRules.KIND_ATTRIBUTE)
			if type(kind) == "string" then
				lift(kind, nil, false)
			end
		end)
	end
	handle.placeIn(seat, askPlace, if scrub then scrub.seatScale() else nil)
	-- (switch walkSteady, issue 3213) the ask goes a little before the landing, so the wash starts as the cat lands
	local lead = walkSteady().placeWait(LiveFlags.isOn(walkSteady().FLAG), Carry.HOP_SECONDS)
	if lead ~= nil then
		task.delay(lead, askPlace)
	end
end

-- (switch nextCatCarry) The fetched cat is in the arms: once the arms close round it, walk the player back to their
-- own tub. autoTubDrop puts it in on the way; with it off, the walk's end does the same as the tub's "Put in tub".
-- (switch loopQuick, issue 3183) `quick`: the walk starts now, while the arms fold, not AUTO_SETTLE_SECONDS later.
local function walkToTub(quick: boolean?)
	local mine = turn
	local function go()
		if turn ~= mine or where() ~= CarryRules.ARMS or held == nil or placing then
			return
		end
		AutoWalk.go(SpaLayout.tubSpot().Position, CarryRules.TUB_STAND, function(): boolean
			return turn == mine and where() == CarryRules.ARMS and not placing
		end, function()
			local function drop()
				if turn == mine and where() == CarryRules.ARMS then
					putIn()
				end
			end
			-- (loopQuick) a tub right by the counter: the arms still close round the cat before it hops out
			local early = auto.settle - (os.clock() - auto.liftedAt)
			if quick and early > 0 then
				task.delay(early, drop)
			else
				drop()
			end
		end)
	end
	if quick then
		go()
	else
		task.delay(AUTO_SETTLE_SECONDS, go)
	end
end

-- (switch catBack) Offers "Put back" where the cat in the arms came from. Only after a first customer was served (the
-- server's rule: a new spa's first cat cannot go back), and never while the cat hops into the tub.
local function offerBack()
	clearBack()
	local from = backAt
	if
		from == nil
		or not LiveFlags.isOn(CounterRules.BACK_FLAG)
		or player:GetAttribute(SERVED_ATTRIBUTE) ~= true
		or where() ~= CarryRules.ARMS
	then
		return
	end
	if LiveFlags.isOn(DROP_FLAG) then
		-- (dropButton) the HUD's button, and no pill in the world; never during the tutorial's steps
		UI.setDrop(player:GetAttribute(TUTORIAL_DONE) == true and not placing)
		return
	end
	local at = from.Position
	if LiveFlags.isOn(CounterRules.FLAG) and SpaLayout.big() then
		-- on the counter: a little toward the spa's inside and down, in front of the cat that sits there now
		local stand = SpaLayout.spot("SpotCounter1", player).Position
		local sits = SpaLayout.spot("SpotCounterCat1", player).Position
		local inward = (sits - stand) * Vector3.new(1, 0, 1)
		if inward.Magnitude > 0.01 then
			at += inward.Unit * BACK_OUT - Vector3.new(0, BACK_DOWN, 0)
		end
	end
	local anchor = Instance.new("Part")
	anchor.Name = "CleanACat_BackPrompt"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(at)
	local p = Instance.new("ProximityPrompt")
	p.Name = "CleanACat_CatBack"
	p.ActionText = "Put back"
	p.HoldDuration = 0
	p.RequiresLineOfSight = false
	p.MaxActivationDistance = PROMPT_REACH
	p.KeyboardKeyCode = Enum.KeyCode.Q -- its own key: Roblox shows one prompt a key, and the tub's has E
	p.GamepadKeyCode = Enum.KeyCode.ButtonY
	p:SetAttribute(PILL_ICON, BACK_ICON)
	p:SetAttribute(PILL_ABOVE, true)
	-- quiet while the tub's pill is in range, and it follows the player as they walk away from it
	p.Enabled = not carryNear()
	local step = carryPrompt()
	if step then
		table.insert(
			backLinks,
			step.PromptShown:Connect(function()
				p.Enabled = false
			end)
		)
		table.insert(
			backLinks,
			step.PromptHidden:Connect(function()
				p.Enabled = true
			end)
		)
	end
	p.Triggered:Connect(function(_who: Player)
		if placing or held == nil or where() ~= CarryRules.ARMS then
			return
		end
		clearBack()
		-- asked once, with no resend: an ask that lands late must never take the cat back out of a walk to the tub
		Remotes.event("RequestCatBack"):FireServer()
		local mine = turn
		task.delay(BACK_AGAIN_SECONDS, function()
			if turn == mine and where() == CarryRules.ARMS and not placing then
				offerBack()
			end
		end)
	end)
	p.Parent = anchor
	anchor.Parent = Workspace
	backPrompt = anchor
	PromptFocus.claim(p) -- (promptFocus) with the tub's pill, the only two in reach while the cat is in the arms
end

function leadToTub()
	local seat: CFrame = if scrub then scrub.seatSpot() else SpaLayout.tubSpot()
	if not trailShown and guiding() then
		local tub = SpaLayout.tubSpot().Position
		trailShown, trailAt = true, tub
		FloorTrail.show(tub, {
			can = guiding,
			done = function(): boolean
				return where() ~= CarryRules.ARMS
			end,
		})
	end
	-- (switch tubNoPill, issue 2595) the cat goes in by walking up, so the pill is not drawn (PromptController); the
	-- prompt stays for the walk-up drop's checks and the E key
	promptAt(
		seat,
		Vector3.new(4, 3, 4),
		"Put in tub",
		putIn,
		true,
		LiveFlags.isOn(CarryRules.NO_PILL_FLAG)
	)
	offerBack()
end

-- The cat is in the tub (the attribute cleared): the copy goes, and ScrubController's cat takes its place. The wash
-- holds the view from CatReady; this lets go of its own hold a moment later, inside WashView's grace.
local function inTub()
	clearPrompt()
	hideTrail()
	local copy = carried
	carried = nil
	local handle = held
	held = nil
	placing = false
	if handle then
		handle.destroy()
	end
	if copy then
		copy:Destroy()
	end
	task.delay(0.1, function()
		if where() == nil then
			WashView.set(VIEW_REASON, false)
		end
	end)
end

-- Where the lift of a taken cat starts when the take did not record where the cat sat: see LIFT_FLAG.
local function liftStart(): CFrame
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not LiveFlags.isOn(LIFT_FLAG) or root == nil or not root:IsA("BasePart") then
		return frontSpot() * CFrame.new(0, CAT_HEIGHT, 0)
	end
	local body = (root :: BasePart).CFrame
	local best: CFrame? = nil
	local bestAway = CLICK_REACH_COUNTER
	for cat in counterCats() do
		local at = cat:GetPivot()
		local away = (at.Position - body.Position).Magnitude
		if away < bestAway then
			best, bestAway = at, away
		end
	end
	return best or body * CFrame.new(0, 0, -STAND)
end

local function update()
	turn += 1
	steady.aim = nil -- (takeSteady) a new turn: no walk up holds a pill
	local now = where()
	local before = was
	was = now
	if now == CarryRules.DOOR then
		if before == CarryRules.ARMS then
			-- (switch catBack) the cat went back on the counter: the tub's and the put back pills go, the copy in the
			-- arms goes with offerTake, and the owner who had come to wait is in the line again
			clearPrompt()
			OwnerPickup.back()
		end
		backAt = nil
		offerTake()
		if fetching() and before ~= CarryRules.ARMS then
			fetchFront() -- (switch nextCatCarry) the Next cat tap's fetch
		end
		-- (tipTake) a cat tapped while the next cat waited on a tip; still walking up, the walk's end takes it
		if pendingPlace ~= nil and not walking then
			takePending()
		end
	elseif now == CarryRules.ARMS then
		pendingPlace = nil
		if held == nil then
			clearPrompt()
			if LiveFlags.isOn(LEAD_FLAG) then
				hideTrail() -- the take's lead goes; the tub's trail shows from the lift (leadToTub)
			end
			local kind = player:GetAttribute(CarryRules.KIND_ATTRIBUTE)
			if type(kind) == "string" then
				local from = takenFrom or liftStart()
				takenFrom = nil
				auto.armed = true -- (autoTubDrop) a new carry
				local fetched = fetch.taking
				fetch.taking = false
				-- (switch loopQuick, issue 3183) a fetched cat is lifted and walked back with no wait
				local quick = fetched and LiveFlags.isOn(loopQuick().FLAG)
				lift(kind, from, true, quick)
				-- (switch nextCatCarry) the fetched cat goes on to the tub; (switch pickHold, issue 3503) not a cat
				-- picked by its face on the recap: it stays in the arms
				local PickHoldRules = require(Shared:WaitForChild("PickHoldRules")) :: any
				if
					PickHoldRules.walksToTub(
						fetched,
						fetch.picked,
						LiveFlags.isOn(PickHoldRules.FLAG)
					)
				then
					walkToTub(quick)
				end
				fetch.picked = false
			end
		end
	else
		inTub()
	end
end

-- (switch firstPointer, issue 1583) For the first-time pointer (FirstTaskController): where the cat to take is, while
-- one waits and the player is not already walking up to it; nil otherwise. `anyQuest` (secondTake): also when the
-- quest is not done with a cat; the caller has its own answer to that.
function CarryController.takePoint(anyQuest: boolean?): Vector3?
	if walking or where() ~= CarryRules.DOOR or not (anyQuest or questWantsCat()) then
		return nil
	end
	local spot, cat = takeSpot()
	if not satNow(cat) then
		return nil -- (takeSat) still in its crate
	end
	-- with no cat drawn on the counter that is the front customer's spot on the floor: the cat is in the carrier
	if (spot - frontSpot().Position).Magnitude < 0.01 then
		return spot + Vector3.new(0, CAT_HEIGHT, 0)
	end
	return spot
end

-- (firstEpic) The cat takePoint names, as drawn on the counter; nil with none drawn.
function CarryController.takeCat(): Model?
	local _, cat = takeSpot()
	return cat
end

-- (switch firstPointer) And where the tub's seat is, while the cat is in the player's arms and not yet hopping in.
function CarryController.tubPoint(): Vector3?
	if placing or where() ~= CarryRules.ARMS then
		return nil
	end
	local seat: CFrame = if scrub then scrub.seatSpot() else SpaLayout.tubSpot()
	return seat.Position
end

-- (switch carryStay, issue 4701) Whether the cat is really in the player's arms on this device. False when the server
-- says "arms" but no cat could be drawn, so nothing holds a player who has nothing to put in the tub.
function CarryController.holding(): boolean
	return held ~= nil and where() == CarryRules.ARMS
end

-- (switch firstPointer) Whether the player's own "Put in tub" was asked for the cat last in their arms. The carry
-- attribute also clears when a cat is replaced or the carry switch goes off; only with this was it the player's doing.
function CarryController.placeAsked(): boolean
	return askedPlace
end

-- (switch nextCatCarry, issue 3127) Next cat was tapped on a customer's recap (RecapController): the next cat to
-- reach the door, within CarryRules.FETCH_SECONDS, is fetched and carried to the tub with no other tap. Nothing with
-- the switch or customerCarry off.
-- (switch recapPick, issue 3195) `pick` is the waiting cat whose face was tapped on the recap: the fetch goes to that
-- cat's counter place instead of the front (RecapPickRules.resolve); the server's RequestTakeCat checks are the same.
function CarryController.fetchNext(pick: { place: number, cat: string }?)
	if not (LiveFlags.isOn(CarryRules.NEXT_FLAG) and LiveFlags.isOn(CarryRules.FLAG)) then
		return
	end
	fetch.at = os.clock()
	fetch.taking = false
	fetch.pick = pick
	fetch.picked = false
	if where() == CarryRules.DOOR then
		fetchFront()
	end
end

-- (switch recapPick, issue 3195) Whether a cat sits at counter place `place`, out of its crate: the recap shows a face
-- only for such a cat, so a tap on it always has a cat to walk to.
function CarryController.pickReady(place: number): boolean
	if not (LiveFlags.isOn(CounterRules.FLAG) and SpaLayout.big()) then
		return false
	end
	local now = Workspace:GetServerTimeNow()
	for cat, at in counterCats() do
		if at == place then
			return CounterRules.takeable(
				cat:GetAttribute(CounterRules.READY_ATTRIBUTE),
				now,
				LiveFlags.isOn(CounterRules.TAKE_EARLY_FLAG)
			)
		end
	end
	return false
end

-- (switch goRealCat, issue 4292) The cats on the counter for a wash goal's Go: each one's place, its seat and whether
-- the player can take it now (the Take prompt's own rules).
function CarryController.goCats(): { GoCat }
	local served = player:GetAttribute(SERVED_ATTRIBUTE) == true
	local now = Workspace:GetServerTimeNow()
	local early = LiveFlags.isOn(CounterRules.TAKE_EARLY_FLAG)
	local list: { GoCat } = {}
	for cat, place in counterCats() do
		table.insert(list, {
			place = place,
			at = takeAt(cat),
			ready = (place == 1 or served) and CounterRules.takeable(
				cat:GetAttribute(CounterRules.READY_ATTRIBUTE),
				now,
				early
			),
		})
	end
	return list
end

-- (switch calmCards, issue 3164) True while a Next cat tap's fetch may still run: Suds's cards wait it out.
function CarryController.fetchPending(): boolean
	return fetching()
end

function CarryController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	bubbles = controllers.BubbleController
end

function CarryController.Start()
	player:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(update)
	-- (switch giveUpClear, issue 4170) a wash given up: the owner who came to wait for that cat stops waiting, so the
	-- waiting area never fills with owners whose cat is not being washed. The server sends the kind only with the switch on.
	Remotes.event("CatGaveUp").OnClientEvent
		:Connect(function(_id: unknown, rawKind: unknown, rawHome: unknown)
			if type(rawKind) == "string" and LiveFlags.isOn("giveUpClear") then -- GiveUpClearRules.FLAG
				OwnerPickup.gaveUp(rawKind, rawHome == true)
			end
		end)
	-- (dropButton) the HUD's Drop: the same ask as the pill's, once, and the button comes again if the server did
	-- not take it
	UI.onDrop(function()
		if
			not LiveFlags.isOn(DROP_FLAG)
			or placing
			or held == nil
			or where() ~= CarryRules.ARMS
		then
			return
		end
		clearBack()
		Remotes.event("RequestCatBack"):FireServer()
		local mine = turn
		task.delay(BACK_AGAIN_SECONDS, function()
			if turn == mine and where() == CarryRules.ARMS and not placing then
				offerBack()
			end
		end)
	end)
	local function reoffer()
		if where() == CarryRules.ARMS and held ~= nil and not placing then
			offerBack()
		end
	end
	player:GetAttributeChangedSignal(TUTORIAL_DONE):Connect(reoffer)
	for _, flag in { DROP_FLAG, CounterRules.BACK_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(reoffer)
	end
	-- (leadFirstOnly) the tutorial ending mid carry takes a trail away at once
	local function unguide()
		if not guiding() then
			hideTrail()
		end
	end
	player:GetAttributeChangedSignal(TUTORIAL_DONE):Connect(unguide)
	-- (switch questArrow, issue 4584) the quest moved on or waits for Claim: the arrow at the cat goes at once when the
	-- quest needs none, and comes when it does
	local function questMoved()
		if not LiveFlags.isOn("questArrow") or where() ~= CarryRules.DOOR then
			return
		end
		if questWantsCat() then
			leadToTake()
		else
			hideTrail()
		end
	end
	for _, name in require(Shared:WaitForChild("QuestArrowRules")).ATTRIBUTES do
		player:GetAttributeChangedSignal(name):Connect(questMoved)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. "questArrow")
		:Connect(questMoved)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FIRST_ONLY_FLAG)
		:Connect(unguide)
	-- (switch helperTubLabel, issue 1335) at a helper tub the carry prompt gives way to that tub's label
	HelperTubLabel.start(function(): ProximityPrompt?
		local anchor = prompt
		local found = if anchor then anchor:FindFirstChildWhichIsA("ProximityPrompt") else nil
		return if found then found :: ProximityPrompt else nil
	end, function(): boolean
		return where() == CarryRules.ARMS
	end)
	player:GetAttributeChangedSignal(CarryRules.KIND_ATTRIBUTE):Connect(function()
		-- a new cat while one is carried (it should not happen): start over with the right one
		if where() == CarryRules.ARMS and carried ~= nil and not placing then
			letGo()
			update()
		end
	end)
	-- A reset while carrying: the new character picks the cat up where it stands, with no reach.
	-- It waits for the new body to be built (its root and arms), or the copy would sit where the asset was made
	-- with no arms to follow (Sync-Agent's run on 542efbc: the cat at the world's origin).
	player.CharacterAdded:Connect(function(character: Model)
		walking = false
		if where() ~= CarryRules.ARMS then
			return
		end
		local kind = player:GetAttribute(CarryRules.KIND_ATTRIBUTE)
		letGo()
		if type(kind) ~= "string" then
			return
		end
		local mine = turn
		task.spawn(function()
			local root: Instance? = nil
			for _ = 1, BODY_TRIES do
				root = character:WaitForChild("HumanoidRootPart", BODY_WAIT_SECONDS)
				if root ~= nil or turn ~= mine or player.Character ~= character then
					break
				end
			end
			character:WaitForChild("Humanoid", BODY_WAIT_SECONDS)
			task.wait(BODY_SETTLE_SECONDS) -- the arms' joints are made a moment after the root
			if
				root ~= nil
				and turn == mine
				and player.Character == character
				and where() == CarryRules.ARMS
				and held == nil
			then
				lift(kind, nil, false)
			end
		end)
	end)
	-- The plot came or went: the line's and the tub's spots moved.
	SpaLayout.changed(function()
		task.delay(1, function()
			if where() == CarryRules.DOOR then
				offerTake()
			elseif where() == CarryRules.ARMS and not placing and held ~= nil then
				leadToTub()
			end
		end)
	end)
	-- (switch autoTubDrop, issue 2384) walking up to their own tub with the cat in their arms puts it in, as a tap on
	-- "Put in tub" would. Not while a window is open (no prompt shows then), nor at a helper tub (HelperTubLabel turns
	-- the carry's pill off there).
	task.spawn(function()
		local promptService = game:GetService("ProximityPromptService")
		while true do
			-- (switch loopQuick, issue 3183) while the game walks the player the look is LoopQuickRules.CHECK_SECONDS
			task.wait(
				if AutoWalk.walking()
					then loopQuick().check(
						LiveFlags.isOn(loopQuick().FLAG),
						true,
						AUTO_CHECK_SECONDS
					)
					else AUTO_CHECK_SECONDS
			)
			if
				not LiveFlags.isOn(CarryRules.AUTO_PLACE_FLAG)
				and not LiveFlags.isOn(CarryRules.NO_PILL_FLAG)
			then
				continue -- switches off: nothing new runs
			end
			local pill = carryPrompt()
			local character = player.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			if
				placing
				or held == nil
				or where() ~= CarryRules.ARMS
				or os.clock() - auto.liftedAt < auto.settle
				or pill == nil
				or not pill.Enabled
				or not promptService.Enabled
				or root == nil
				or not root:IsA("BasePart")
			then
				continue
			end
			local step = CarryRules.autoPlace(
				(root :: BasePart).Position,
				SpaLayout.tubSpot().Position,
				auto.armed
			)
			if step == "place" then
				putIn()
			elseif step == "rearm" then
				auto.armed = true
			end
		end
	end)
	-- (switch takeButton, issue 3296) the screen's Take button takes the cat it stands for, as a tap on that cat
	UI.onTake(function()
		local cat = steady.shown
		local offered: ProximityPrompt? = if cat then counterPrompts[cat] else nil
		if cat and offered then
			takeFromCounter(cat)
		end
	end)
	-- (switch tipTake) while the next cat waits on Suds's tip, the counter's cats keep their prompts
	task.spawn(function()
		while true do
			task.wait(COUNTER_SCAN_SECONDS)
			if not LiveFlags.isOn(TIP_FLAG) then
				continue -- switch off: nothing new runs
			end
			if holdingForTip() then
				syncCounter()
			elseif where() == nil and next(counterPrompts) ~= nil then
				clearCounter()
			end
		end
	end)
	update()
end

return CarryController
