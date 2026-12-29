--!strict
-- OpeningController: the opening (claim #285, switches openingBox and sudsWash, off by default). A truck hits a bump,
-- a plain brown box falls in front of the player (Effects/OpeningScene, Motion-FX), the camera comes back, and the
-- player taps the box to find the muddy kitten who becomes Suds.
--
-- The server decides when it plays: it sets the Player attribute SudsBox (SudsRules.BOX_ATTRIBUTE) to true while it
-- holds the kitten back for the box, which is only before a brand new save ever opened it. So the scene plays once
-- per save, again on a rejoin before the tap, and never for an older save. The tap is the player's own: the box opens
-- only after the server accepts RequestOpenBox (it sets SudsBox to false), then the kitten peeks and shakes.
--
-- The carry (Derek 2026-11-24: "we should pick him up out of crate"): the tip line says "Pick him up" and the player
-- taps him (a prompt on the kitten). He goes into their folded arms with a purr (Effects/Carry), and the floor trail
-- and "Wash him" lead to the tub, where a prompt sets him down. RequestPlaceKitten asks the server to hand him to the
-- tub (it checks the player stands by it); his hop in plays at once, and the camera eases into the close-up wash
-- view (Effects/WashCamera, Derek: "after you place him in the tub it should switch to the minigame view") with the
-- player's movement held while it is up. "Open the spa!" on his naming card eases it back out (RecapController calls
-- leaveWash). No window or menu opens by itself, and nothing is done for the player.
--
-- (switch boxWalkOpen, issue 4724, BoxWalkRules) Walking up to the landed box opens it as a tap would, and Suds gets the
-- box's big arrow with "Take" over it: a tap on that takes him.
--
-- It starts the instant it can (Derek: hook them instantly, no standing still): the server marks the box as the save
-- loads, and on a plot the box's spot is known without the character, so the shot starts without waiting for it.
-- The console says how long after the join the truck started, to measure on a phone.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local ArrowGateRules = require(Shared:WaitForChild("ArrowGateRules"))
local BoxPointRules = require(Shared:WaitForChild("BoxPointRules"))
local BoxWalkRules = require(Shared:WaitForChild("BoxWalkRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LoadWholeRules = require(Shared:WaitForChild("LoadWholeRules"))
local OpeningTipRules = require(Shared:WaitForChild("OpeningTipRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))
local WashScreenRules = require(Shared:WaitForChild("WashScreenRules"))

local Client = script.Parent.Parent
local BoxPointer = require(Client:WaitForChild("Effects"):WaitForChild("BoxPointer"))
local Carry = require(Client:WaitForChild("Effects"):WaitForChild("Carry"))
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))
local ControlHold = require(Client:WaitForChild("Spa"):WaitForChild("ControlHold"))
local FloorTrail = require(Client:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local OpeningScene = require(Client:WaitForChild("Effects"):WaitForChild("OpeningScene"))
local PromptFocus = require(Client:WaitForChild("Spa"):WaitForChild("PromptFocus"))
local TipLine = require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("TipLine"))
local UI = require(Client:WaitForChild("UI"))
local WashView = require(Client:WaitForChild("Spa"):WaitForChild("WashView"))

local AHEAD = 6 -- studs in front of the player where the box lands without a SpotBox
local RETAP_SECONDS = 2 -- a tap the server did not answer can be tried again after this
local RESEND_SECONDS = 2 -- a placement the server has not taken yet is asked again this often
local RESENDS = 3
local CHARACTER_WAIT = 10
local PICK_REACH = 14 -- studs: the kitten's prompt
local PLACE_REACH = 10 -- studs: the tub's prompt, well inside the server's SudsRules.PLACE_REACH
local CLICK_REACH = { pick = 40, place = 12 } -- studs: a click or tap on the kitten or the tub
local SUDS = SudsRules.NAME
local RECAP_FLAG = "recapCard"
local LAND_FLAG = "placeAfterHop"
local PICK_STAND = 2.6 -- studs from the kitten where the player stops to lift him (Derek: walk up, then pick up)
local WALK_SECONDS = 4 -- the walk up gives up after this and the lift plays where they are
-- OpeningScene's own copy of the pothole on the road (its BUMP_NAME). Once Suds is inside it goes, so the road is
-- back to normal (Derek 2026-11-24: "after bringing cat inside you can clear the pothole and make road go back to
-- normal"). It was only ever on this player's screen.
local POTHOLE_NAME = OpeningScene.BUMP_NAME
local POTHOLE_FADE = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
-- the tip line's steps: OpeningTipRules (switches boxTip, issue 1230, and tubNoPill, issue 2595)
local TIP_FLAG = OpeningTipRules.BOX_FLAG
-- seconds from the scene's start to the frame the box is still on the ground and the camera is the player's again
-- (TruckDrop.BEATS.settle and .done; with no shot the box has landed by then too)
local TIP_OPEN_AFTER = 5.1
-- (switch introWait, issue 5062) the scene itself is asked instead, this often: its clock stands still while the game
-- loads, so on a slow device the tip came with no box there
local DOWN_EVERY = 0.1

local function pickTip(arrowSeen: boolean?)
	return OpeningTipRules.pick(LiveFlags.isOn, arrowSeen)
end

-- (switch tubNoPill, issue 2595, Derek 2026-12-09: "make it automattically do it for spudds tutorial cat also") he
-- goes into the tub as the player walks up with him, with no "Wash him" pill; the tip says where to take him
local AUTO_CHECK_SECONDS = 0.2
local AUTO_SETTLE_SECONDS = 0.6 -- after the lift, as CarryController's walk-up drop
local liftedAt = 0

local function washTip()
	return OpeningTipRules.wash(LiveFlags.isOn)
end
local HINT_FOLLOW_SECONDS = 10 -- TelemetryRules.HINT_FOLLOW_SECONDS: hint_followed_10s

local OpeningController = {}

local player = Players.LocalPlayer
local scriptsStarted = os.clock() -- the client's scripts began (this module loads with Main)
local handle: OpeningScene.Handle? = nil
local tappedAt = -math.huge
local leading = false -- the trail and tip point at the tub until he is set down there
local picker: Instance? = nil -- the prompt and click on the kitten in the box
local takeArrow: BoxPointer.Pointer? = nil -- (boxWalkOpen) the big arrow over him
local placer: BasePart? = nil -- the tub's prompt while he is carried
local placing = false -- he is being set down: his hop plays while the server hands him out
local landed = false -- his hop into the tub has landed (switch placeAfterHop: only then is the server asked)
local scrub: any = nil
local hopping: Model? = nil -- (sudsHop) the kitten moved out of the scene's folder for his hop into the tub
local walking = false -- the player is walking up to the box to lift him
local hintShownAt: { [string]: number } = {} -- the opening's tips showing, by their funnel name ("pick", "wash")

local function boxState(): unknown
	return player:GetAttribute(SudsRules.BOX_ATTRIBUTE)
end

local function holdControls(hold: boolean)
	ControlHold.set("opening", hold)
end

-- (switch openLook, issue 4483) The player's camera frame `was`, turned round them to face the counter's front cat and
-- the door the first customer comes in by; nil leaves it as it was.
local function towardFront(was: CFrame): CFrame?
	local OpenLookRules = require(Shared:WaitForChild("OpenLookRules"))
	local CounterRules = require(Shared:WaitForChild("CounterRules"))
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if character == nil or root == nil or not root:IsA("BasePart") then
		return nil
	end
	local head = (root :: BasePart).Position + Vector3.yAxis * OpenLookRules.HEAD
	local spots: { Vector3 } = {}
	local slot = SpaLayout.slotOf(player)
	local counter = if slot then SpaLayout.counterSpot(CounterRules.SPOT_PREFIX, 1, slot) else nil
	if counter then
		table.insert(spots, counter.Position)
	end
	table.insert(spots, SpaLayout.spot(SpaLayout.DOOR_SPOT).Position)
	local way = OpenLookRules.toward(head, spots)
	if way == nil then
		return nil
	end
	local look = OpenLookRules.look(way, was.LookVector)
	local far = (was.Position - head).Magnitude
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local wall = Workspace:Raycast(head, -look * far, params)
	local distance = OpenLookRules.distance(far, if wall then wall.Distance else nil)
	return CFrame.lookAt(head - look * distance, head)
end

-- The close-up wash view goes back to the player's camera, and they can walk again.
-- The view itself, with the avatar hidden (Derek: "your character gets in way"), is Spa/WashView's, held here under
-- "opening"; with the switch washView on, ScrubController holds it too while Suds is in the tub.
-- onDone runs once the view has eased back to the player (WashView.set), so what comes next waits for it.
-- `opens`: this is "Open the spa!", so the view ends facing the spa's front (openLook).
function OpeningController.leaveWash(onDone: (() -> ())?, opens: boolean?)
	if opens and LiveFlags.isOn("openLook") then
		WashView.turnHome(towardFront)
	end
	WashView.set("opening", false, onDone)
	holdControls(false)
end

local function enterWash()
	if WashView.holds("opening") then
		return
	end
	holdControls(true)
	WashView.set("opening", true)
end

-- The funnel's hint_shown and hint_followed_10s (FunnelService logs each once per save, first session only).
local function hintShown(name: string)
	hintShownAt[name] = os.clock()
	Remotes.event("ReportStep"):FireServer("hint_shown", name)
end

local function hintFollowed(name: string)
	local shownAt = hintShownAt[name]
	hintShownAt[name] = nil
	if shownAt and os.clock() - shownAt <= HINT_FOLLOW_SECONDS then
		Remotes.event("ReportStep"):FireServer("hint_followed_10s", name)
	end
end

local function clearPicker()
	local arrow = takeArrow
	takeArrow = nil
	if arrow then
		arrow.destroy()
	end
	local found = picker
	picker = nil
	if found then
		found:Destroy()
	end
end

local function clearPlacer()
	local found = placer
	placer = nil
	if found then
		found:Destroy()
	end
end

-- (boxTip) Takes "1/3 Open the box" off the tip line if it is the tip showing.
local openTipShown = false
local function clearOpenTip()
	if openTipShown then
		openTipShown = false
		UI.setTip(nil)
	end
end

-- (switch boxTipClear, issue 5094) While `scene`'s box waits closed, its tip is hidden where the box's big arrow meets it.
local function keepTipClear(scene: OpeningScene.Handle)
	local hid = false
	local min, max = Vector2.zero, Vector2.zero -- where the tip stands on the screen, read while it is drawn
	while handle == scene and openTipShown do
		local pill = TipLine.shown()
		if pill and pill.Visible then
			min = pill.AbsolutePosition + GuiService:GetGuiInset()
			max = min + pill.AbsoluteSize
		end
		local tip = OpeningTipRules.open(
			LiveFlags.isOn,
			scene.arrowMeets(min, max, if hid then BoxPointRules.KEEP else BoxPointRules.GAP)
		)
		if (tip.hidden == true) ~= hid then
			hid = tip.hidden == true
			UI.setTip(tip)
		end
		RunService.PreRender:Wait()
	end
end

-- (switch pickTipClear; Sync-Agent's run on dev cbd4d45: the kitten went to the tub by himself, the server's own
-- CARRY_SECONDS, and "2 / 3 Pick him up" stayed up over the wash's step line) Takes "Pick him up" off the tip line if
-- it is the tip showing. Only the pick up itself took it off before, so a scene that ended any other way left it.
local PICK_CLEAR_FLAG = "pickTipClear"
local pickTipShown = false
local function clearPickTip()
	if pickTipShown then
		pickTipShown = false
		if LiveFlags.isOn(PICK_CLEAR_FLAG) then
			UI.setTip(nil)
		end
	end
end

local function stopLeading()
	clearPlacer()
	if leading then
		leading = false
		FloorTrail.hideOwn(SpaLayout.tubSpot().Position)
		UI.setTip(nil)
	end
end

-- Fades the opening's pothole out of the road and removes it. Renamed first, so a scene that starts again (the
-- owner's replay) lays a fresh one instead of finding this one on its way out.
local function clearPothole()
	local found = Workspace:FindFirstChild(POTHOLE_NAME)
	if found == nil then
		return
	end
	found.Name = POTHOLE_NAME .. "_Gone"
	for _, item in found:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			TweenService:Create(item, POTHOLE_FADE, { Transparency = 1 }):Play()
		end
	end
	task.delay(POTHOLE_FADE.Time, function()
		found:Destroy()
	end)
end

local function clearScene()
	clearOpenTip()
	clearPickTip()
	clearPothole()
	local scene = handle
	handle = nil
	placing = false
	landed = false
	clearPicker()
	stopLeading()
	if scene then
		scene.destroy()
	end
	-- (sudsHop) he left the scene's folder for his hop, so he goes here
	local cat = hopping
	hopping = nil
	if cat then
		cat:Destroy()
	end
end

-- (switch sudsHop, issue 4130) The wash screen hides every figure while it is up, and the kitten in the scene's
-- folder is one by his asset's name: he went the moment the room appeared, part way through his hop, and the tub
-- stood empty until the server's kitten came. A customer's carried cat is a model straight under Workspace under
-- the carried cat's name, with CanQuery off, which the wash screen leaves alone. So he hops in as one of those.
local function showHop(scene: OpeningScene.Handle)
	local cat = scene.kitten
	if cat == nil or not LiveFlags.isOn(WashScreenRules.SUDS_HOP_FLAG) then
		return
	end
	for _, item in cat:GetDescendants() do
		if item:IsA("BasePart") then
			(item :: BasePart).CanQuery = false
		end
	end
	cat.Name = WashScreenRules.heldName(cat.Name, true)
	cat.Parent = Workspace
	hopping = cat
end

-- A prompt and a click on `part` that call `fn`, kept in one folder so they go together.
local function tapTarget(
	part: BasePart,
	action: string,
	reach: number,
	click: number,
	fn: () -> ()
): Instance
	local holder = Instance.new("Folder")
	holder.Name = "CleanACat_OpeningTap"
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = SUDS
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = reach
	prompt.Triggered:Connect(function(_who: Player)
		fn()
	end)
	prompt.Parent = part
	local detector = Instance.new("ClickDetector")
	detector.MaxActivationDistance = click
	detector.MouseClick:Connect(function(_who: Player)
		fn()
	end)
	detector.Parent = part
	-- both go when the holder goes
	holder.Destroying:Connect(function()
		prompt:Destroy()
		detector:Destroy()
	end)
	holder.Parent = part
	return holder
end

-- Asks the server to hand him to the tub, again a few times while it has not (a lost message).
local function askToPlace()
	Remotes.event("RequestPlaceKitten"):FireServer()
	task.spawn(function()
		for _ = 1, RESENDS do
			task.wait(RESEND_SECONDS)
			if not placing or boxState() ~= false then
				return
			end
			Remotes.event("RequestPlaceKitten"):FireServer()
		end
		task.wait(RESEND_SECONDS)
		if placing and boxState() == false then
			-- The server never took it (it should not happen): the player gets their camera and walking back, and
			-- the server's own CARRY_SECONDS still puts him in the tub, so nobody is left frozen in the close view.
			OpeningController.leaveWash()
		end
	end)
end

-- "Wash him": the arms open, he hops into the tub and the camera eases into the wash view.
local function setDown()
	local scene = handle
	if scene == nil or placing or boxState() ~= false then
		return
	end
	placing = true
	landed = false
	hintFollowed("wash")
	stopLeading()
	-- With placeAfterHop on, the server hears once he lands, so the tub's kitten (which comes with its answer) never
	-- shows while this one is still in the air (the owner's dev note: he appeared in the tub before the drop ended).
	local afterHop = LiveFlags.isOn(LAND_FLAG)
	if not afterHop then
		askToPlace()
	end
	showHop(scene)
	enterWash()
	-- He lands at the tub kitten's size, so the swap to the tub's sit body is not a jump in size.
	scene.placeIn(
		if scrub then scrub.seatSpot() else SpaLayout.tubSpot(),
		if afterHop
			then function()
				if handle == scene and placing and boxState() == false then
					landed = true
					askToPlace()
				end
			end
			else nil,
		if scrub then scrub.seatScale() else nil
	)
end

-- He is in the player's arms: the trail and the tip lead to the tub, where a prompt sets him down.
local function leadToTub()
	leading = true
	local tub = SpaLayout.tubSpot()
	FloorTrail.show(
		tub.Position,
		require(Shared:WaitForChild("ArrowGateRules")).during(function(): boolean
			return handle ~= nil and not placing -- he is in the arms, not yet on his way into the tub
		end)
	)
	UI.setTip(washTip())
	hintShown("wash")
	clearPlacer()
	local spot = Instance.new("Part")
	spot.Name = "CleanACat_OpeningTub"
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanTouch = false
	spot.Transparency = 1
	spot.Size = Vector3.new(4, 3, 4)
	spot.CFrame = if scrub then scrub.seatSpot() else tub
	tapTarget(spot, "Wash him", PLACE_REACH, CLICK_REACH.place, setDown)
	local wash = spot:FindFirstChildOfClass("ProximityPrompt")
	if wash and LiveFlags.isOn(CarryRules.NO_PILL_FLAG) then
		wash:SetAttribute(CarryRules.PILL_HIDDEN, true) -- (tubNoPill) set before it is parented: never drawn
	end
	liftedAt = os.clock()
	spot.Parent = Workspace
	placer = spot
	-- with him in their arms, "Wash him" always wins over a board's prompt nearby (switch promptFocus, #540)
	if wash then
		PromptFocus.claim(wash :: ProximityPrompt)
	end
end

-- The player walks up to `target` (stopping PICK_STAND short of it) and turns to face it, then `onArrive`. Their
-- own walking is held on the way, so a stray thumb on the stick does not fight it. Gives up after WALK_SECONDS.
local function walkUpTo(character: Model, target: Vector3, onArrive: () -> (), onLost: () -> ())
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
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
	if away.Magnitude <= PICK_STAND + 0.5 then
		face()
		onArrive()
		return
	end
	walking = true
	holdControls(true)
	local arrived = false
	local connection: RBXScriptConnection? = nil
	local function finish()
		if arrived then
			return
		end
		arrived = true
		walking = false
		if connection then
			connection:Disconnect()
		end
		holdControls(false)
		if player.Character ~= character then
			onLost() -- a reset on the way: the new character starts over, nothing is lifted to where it spawned
			return
		end
		face()
		onArrive()
	end
	connection = humanoid.MoveToFinished:Connect(finish)
	humanoid:MoveTo(flat + away.Unit * PICK_STAND)
	task.delay(WALK_SECONDS, finish)
end

-- (boxWalkOpen) The box's big arrow over the kitten in it, `body`, with "Take": a tap on it is a tap on him. It goes
-- with his prompt (clearPicker). The tip "Take him" is hidden while the arrow is on the screen (takeTipClear).
local function showTakeArrow(scene: OpeningScene.Handle, body: BasePart, onTap: () -> ())
	local kitten = scene.kitten
	if kitten == nil then
		return
	end
	local box, size = kitten:GetBoundingBox()
	local arrow = BoxPointer.new(
		body,
		box.Position.Y + size.Y / 2 - body.Position.Y,
		ArrowGateRules.during(function(): boolean
			return handle == scene and picker ~= nil and boxState() == false
		end),
		onTap,
		BoxWalkRules.TAKE
	)
	if arrow == nil then
		return
	end
	takeArrow = arrow
	local hid = false
	task.spawn(function()
		while takeArrow == arrow do
			arrow.step(os.clock(), Comfort.reducedMotion())
			local tip = pickTip(arrow.seen())
			if pickTipShown and (tip.hidden == true) ~= hid then
				hid = tip.hidden == true
				UI.setTip(tip)
			end
			RunService.PreRender:Wait()
		end
	end)
end

-- (boxWalkOpen) While `scene`'s box waits closed, walking up to it opens it, as a tap would.
local function watchWalkUp(scene: OpeningScene.Handle, open: () -> ())
	while handle == scene and boxState() == true do
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if
			BoxWalkRules.opens(
				LiveFlags.isOn(BoxWalkRules.FLAG),
				scene.closedAt(),
				if root and root:IsA("BasePart") then (root :: BasePart).Position else nil,
				UI.anyWindowOpen()
			)
		then
			open() -- asked again every RETAP_SECONDS until the server answers
		end
		task.wait(BoxWalkRules.EVERY)
	end
end

-- The kitten peeked out of the open box: "Pick him up", and a tap on him walks the player up to the box, then lifts
-- him into their arms (Derek: no teleport into the arms).
local offerPickUp: (scene: OpeningScene.Handle) -> ()
function offerPickUp(scene: OpeningScene.Handle)
	if handle ~= scene or boxState() ~= false then
		return
	end
	local function lift()
		local character = player.Character
		if handle ~= scene or character == nil or boxState() ~= false then
			return
		end
		scene.pickUp(character, function()
			if handle == scene and boxState() == false then
				leadToTub()
			end
		end)
	end
	local function pickUp()
		local character = player.Character
		if handle ~= scene or character == nil or picker == nil or walking then
			return
		end
		local kitten = scene.kitten
		local at = if kitten then kitten:GetPivot().Position else nil
		clearPicker()
		pickTipShown = false
		UI.setTip(nil)
		hintFollowed("pick")
		if at == nil then
			lift()
			return
		end
		walkUpTo(character, at :: Vector3, lift, function()
			offerPickUp(scene)
		end)
	end
	local kitten = scene.kitten
	local body = if kitten
		then kitten.PrimaryPart or kitten:FindFirstChildWhichIsA("BasePart", true)
		else nil
	if body == nil then
		-- no kitten to lift (should not happen): lead to the tub, where the prompt still sets him down
		leadToTub()
		return
	end
	clearPicker()
	local take = LiveFlags.isOn(BoxWalkRules.FLAG)
	picker = tapTarget(
		body :: BasePart,
		if take then BoxWalkRules.TAKE else "Pick up",
		PICK_REACH,
		CLICK_REACH.pick,
		pickUp
	)
	UI.setTip(pickTip())
	pickTipShown = true
	hintShown("pick")
	if take then
		showTakeArrow(scene, body :: BasePart, pickUp)
	end
end

-- Off a plot, the box lands AHEAD studs in front of the player, on the ground, facing the way the player faces.
local function landing(root: BasePart, character: Model): CFrame
	local facing = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	facing = if facing.Magnitude > 0.01 then facing.Unit else Vector3.new(0, 0, -1)
	local above = root.Position + facing * AHEAD
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = Workspace:Raycast(above, Vector3.new(0, -30, 0), params)
	local ground = if hit then hit.Position else above - Vector3.new(0, 3, 0)
	return CFrame.lookAt(ground, ground + facing)
end

local function onTap()
	if boxState() ~= true or os.clock() - tappedAt < RETAP_SECONDS then
		return
	end
	tappedAt = os.clock()
	Remotes.event("RequestOpenBox"):FireServer()
end

-- The box's spot on the player's plot, known without the character; nil off a plot.
local function plotLanding(): CFrame?
	if SpaLayout.onPlot() and SpaLayout.plotSpot(SudsRules.BOX_SPOT) then
		return SpaLayout.spot(SudsRules.BOX_SPOT)
	end
	return nil
end

-- How long the opening took to start, for a measure in a Studio run (Sync-Agent's timing check). Silent in a real
-- server, so players' consoles stay clean (Review-QA, after #422).
local function sayStarted()
	if not RunService:IsStudio() then
		return
	end
	local joined = player:GetAttribute(SudsRules.JOINED_ATTRIBUTE)
	local sinceJoin = if type(joined) == "number"
		then string.format("%.2f", Workspace:GetServerTimeNow() - joined)
		else "?"
	local sinceScripts = string.format("%.2f", os.clock() - scriptsStarted)
	print(
		`[Opening] truck moving {sinceJoin} s after the join, {sinceScripts} s after the scripts started`
	)
end

-- The early camera hold (issue #541): from the moment a new save's box is known until the scene starts, so the
-- default camera never shows a frame behind the player first. The scene takes it over; if the scene never starts
-- (the box goes, the switch is off), it gives the camera back, and after HOLD_SECONDS at the latest.
local HOLD_SECONDS = 5
local releaseHold: (() -> ())? = nil

local function dropHold()
	local release = releaseHold
	releaseHold = nil
	if release then
		release()
	end
end

local function holdEarly()
	if
		releaseHold ~= nil
		or handle ~= nil
		or boxState() ~= true
		or not LiveFlags.isOn(SudsRules.BOX_FLAG)
	then
		return
	end
	local release = OpeningScene.holdCamera(plotLanding)
	releaseHold = release
	task.delay(HOLD_SECONDS, function()
		if releaseHold == release then
			dropHold()
		end
	end)
end

-- (adHold, issue 3470) true while the scene waits for Roblox's pre-roll ad to end
local adWaiting = false

local function play()
	if handle ~= nil then
		return
	end
	-- (adHold) behind Roblox's pre-roll ad the truck would come and go unseen: it starts once the player is in
	if AdHold.waiting(player) then
		if not adWaiting then
			adWaiting = true
			AdHold.onConnected(player, function()
				adWaiting = false
				play()
			end)
		end
		return
	end
	if boxState() ~= true or not LiveFlags.isOn(SudsRules.BOX_FLAG) then
		dropHold()
		return
	end
	holdEarly()
	local spot = plotLanding()
	if spot == nil then
		-- Off a plot the box lands in front of the player, so this one waits for the character.
		local character = player.Character or player.CharacterAdded:Wait()
		local root = character:WaitForChild("HumanoidRootPart", CHARACTER_WAIT)
		if handle ~= nil or root == nil or not root:IsA("BasePart") or boxState() ~= true then
			if handle == nil then
				dropHold()
			end
			return
		end
		spot = landing(root :: BasePart, character)
	end
	local boxWaits = LiveFlags.isOn(LoadWholeRules.FIRST_FLAG)
	local reported = false
	local function reportLanded()
		if not reported then
			reported = true
			Remotes.event("ReportStep"):FireServer("box_landed")
		end
	end
	local function openBox()
		if boxWaits then
			reportLanded() -- opened before the camera was back: the box is down all the same, and this comes first
		end
		onTap()
	end
	local scene = OpeningScene.play(spot :: CFrame, { shot = true, onTap = openBox })
	handle = scene
	releaseHold = nil -- the scene has the camera now
	sayStarted()
	if LiveFlags.isOn(BoxWalkRules.FLAG) then
		task.spawn(watchWalkUp, scene, openBox)
	end
	-- (cleanFunnels, issue 2304) onboarding_v3's truck_arrived and box_landed; the server logs them only where the
	-- save stands, so a replay or a rejoin before the tap moves nothing
	Remotes.event("ReportStep"):FireServer("truck_arrived")
	-- (boxTip) "1/3 Open the box" once the box is down and the camera is back, while it is still shut
	local function boxDown()
		if handle == scene and boxState() == true then
			reportLanded()
		end
		if handle == scene and boxState() == true and LiveFlags.isOn(TIP_FLAG) then
			UI.setTip(OpeningTipRules.open(LiveFlags.isOn))
			openTipShown = true
			if LiveFlags.isOn(OpeningTipRules.BOX_CLEAR_FLAG) then
				task.spawn(keepTipClear, scene)
			end
		end
	end
	if not boxWaits then
		task.delay(TIP_OPEN_AFTER, boxDown)
		return
	end
	task.spawn(function()
		while handle == scene and boxState() == true do
			if scene.closedAt() then
				boxDown()
				return
			end
			task.wait(DOWN_EVERY)
		end
	end)
end

-- The server took the tap (SudsBox false): the flaps pop and the kitten peeks out, then the carry. The server
-- handing him out (SudsBox gone) after he was set down ends the scene; any other end (the switch off, or the server
-- putting him in the tub by itself) clears it at once.
local function onBoxChanged()
	local state = boxState()
	if state == true then
		task.spawn(play)
		return
	end
	local scene = handle
	if scene == nil then
		dropHold()
		return
	end
	if state == false then
		clearOpenTip() -- (boxTip) the box is open: "Pick him up" follows once he peeks out
		scene.open(function()
			offerPickUp(scene)
		end)
		return
	end
	if placing and landed then
		-- he landed before the server was asked (placeAfterHop): the tub's kitten takes his place now
		clearScene()
		return
	end
	if placing then
		-- his hop into the tub is still playing: the scene goes once he lands, as the tub's kitten comes
		task.delay(Carry.HOP_SECONDS, function()
			if handle == scene then
				clearScene()
			end
		end)
		return
	end
	clearScene()
end

-- A cat came to the tub. Suds before he was set down (the server's own CARRY_SECONDS): the scene goes. Any other cat
-- means his wash is over, so the wash view goes back to the player.
local function onCatReady(_id: unknown, kind: unknown)
	if kind == SUDS then
		-- before he was set down, or after he landed (placeAfterHop): the tub's kitten is now in his place
		if handle ~= nil and (not placing or landed) then
			clearScene()
		end
		return
	end
	OpeningController.leaveWash()
end

-- Suds is named. With the recap card off there is no "Open the spa!", so the wash view goes back now.
local function onStage()
	local stage = SudsRules.cleanStage(player:GetAttribute(SudsRules.ATTRIBUTE))
	if stage >= SudsRules.DONE and not LiveFlags.isOn(RECAP_FLAG) then
		OpeningController.leaveWash()
	end
end

-- (switch openArrow, issue 3837) Where the kitten is being led while he is in the player's arms ("Take him to the
-- tub"), else nil: OpenArrowController's edge arrow points there while it is off the screen.
-- (switch boxPoint, issue 4599) Before that, the closed box while it waits to be opened.
function OpeningController.leadSpot(): Vector3?
	if not leading then
		local scene = handle
		-- (boxWalkOpen) then the kitten in the open box, while his own arrow is off the screen
		local arrow = takeArrow
		if scene and arrow and scene.kitten then
			return if arrow.seen() then nil else scene.kitten:GetPivot().Position
		end
		if scene == nil or boxState() ~= true or not LiveFlags.isOn(BoxPointRules.FLAG) then
			return nil
		end
		return scene.waiting()
	end
	return (if scrub then scrub.seatSpot() else SpaLayout.tubSpot()).Position
end

function OpeningController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
end

function OpeningController.Start()
	player:GetAttributeChangedSignal(SudsRules.BOX_ATTRIBUTE):Connect(onBoxChanged)
	player:GetAttributeChangedSignal(SudsRules.ATTRIBUTE):Connect(onStage)
	-- The box can arrive a moment before the switch itself replicates; the scene starts when the switch shows on.
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SudsRules.BOX_FLAG)
		:Connect(function()
			if boxState() == true then
				task.spawn(play)
			end
		end)
	Remotes.event("CatReady").OnClientEvent:Connect(onCatReady)
	-- a new character (a reset) is the player's own again
	-- (Roblox's controls keep their enabled state across a respawn, so leaveWash's Enable is what frees them.)
	player.CharacterAdded:Connect(function()
		walking = false
		OpeningController.leaveWash()
	end)
	onBoxChanged()
	-- (switch tubNoPill) walking up to the tub with him in their arms sets him down, as a tap on "Wash him" would
	task.spawn(function()
		while true do
			task.wait(AUTO_CHECK_SECONDS)
			if not LiveFlags.isOn(CarryRules.NO_PILL_FLAG) then
				continue
			end
			if
				not leading
				or placing
				or handle == nil
				or boxState() ~= false
				or os.clock() - liftedAt < AUTO_SETTLE_SECONDS
				or UI.anyWindowOpen()
			then
				continue
			end
			local character = player.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			if
				root
				and root:IsA("BasePart")
				and CarryRules.within(
					(root :: BasePart).Position,
					SpaLayout.tubSpot().Position,
					CarryRules.AUTO_PLACE_REACH
				)
			then
				setDown()
			end
		end
	end)
end

return OpeningController
