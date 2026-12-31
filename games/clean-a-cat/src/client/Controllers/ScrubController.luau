--!strict
-- ScrubController: one cat's visit on the player's own device. The server (SpaService) hands out a cat; the player
-- scrubs the mud off (80% clean pops the rest), brushes the tangles out in three strokes, taps one of three bows
-- and taps the camera for the photo, which the server pays. Rules live in Shared.ScrubRules and Shared.SpaRules;
-- effects and sound listen to Shared.Moments. Behind the LiveFlags switch `scrubPrototype`.
--
-- The cat is Model-Agent's dirty cat from ReplicatedStorage.Assets (see assets/clean-a-cat/blender/README.md):
-- every nested Model named `..._MudNN` is one scrub patch and every `..._TangleNN` is brushed out. It sits on
-- the wash tub's CatSeat attachment. The bow and the buttons are still placeholders.
--
-- Input: a finger drag or a held left mouse button on the cat scrubs and brushes; a tap or click on a bow or the
-- camera picks it. Gamepad: hold the right trigger with the cat in the middle of the screen and turn the camera
-- with the right stick; the right trigger also picks the bow or camera in the middle of the screen.
-- The client only reports what the player did. The server checks every step and alone decides the coins.
--
-- Later steps (#267, drafts in Shared.WashDraft): after the fluff (and the dryer) and before the bows, a cat that
-- needs them takes the Bubble Bath (swirl on the cat until the suds are gone, switch bubbleBath) and the Pawdicure
-- (hold on each front paw until its long claws clip, switch pawdicure), each only once its station is built. Like the
-- dryer they are only a look: the server pays the stations' bonus from the save.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local BowDrag = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BowDrag"))
local BowFit = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BowFit"))
local BowFront = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BowFront"))
local BowGuide = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BowGuide"))
local BrushShine = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("BrushShine"))
local ControlHold = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("ControlHold"))
local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local ToolOnCat = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("ToolOnCat"))
local WashView = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("WashView"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowRules = require(Shared:WaitForChild("BowRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local ClawSnipRules = require(Shared:WaitForChild("ClawSnipRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local LaterStepRules = require(Shared:WaitForChild("LaterStepRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Moments = require(Shared:WaitForChild("Moments"))
local PerkRules = require(Shared:WaitForChild("PerkRules"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ScrubRules = require(Shared:WaitForChild("ScrubRules"))
local Signal = require(Shared:WaitForChild("Signal"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))
local SudsRules = require(Shared:WaitForChild("SudsRules"))
local ToolRules = require(Shared:WaitForChild("ToolRules"))
local Trove = require(Shared:WaitForChild("Vendor"):WaitForChild("Trove"))
local WashDraft = require(Shared:WaitForChild("WashDraft"))
local WashMeter = require(Shared:WaitForChild("WashMeter"))
local WashPace = require(Shared:WaitForChild("WashPace"))
local WashSidesRules = require(Shared:WaitForChild("WashSidesRules"))

local FLAG = "scrubPrototype"
local TOOLS_FLAG = "toolsBoard" -- owned tools (Bubble Soap) widen the sponge only while this is on
local TURN_FLAG = "scrubTurn" -- the cat turns to show its muddy side when too little faces the camera
local NOW_FLAG = "mudTurnNow" -- issue 1265: he turns mid-scrub, still held, the moment the side in view is clean
local FEEL_FLAG = "scrubFeel" -- a patch takes a few strokes, and a finger on the cat never walks the player
local WASH_FLAG = "washView" -- every cat in the tub is washed in the close-up wash view, the avatar hidden
local SCENE_FLAG = "washScene" -- Motion-FX's tighter close-up (Effects/WashCamera): the bow column moves in to stay in it
local WASH_REASON = "scrub" -- this controller's hold on Spa/WashView
local OPENING_REASON = "opening" -- the opening's own hold on the view (OpeningController): no Walk button then
local MARKER_UP = 3.6 -- studs over the cat's seat where the paw marker bobs while the player has stepped out
local MARKER_BOB = TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local WASH_PROMPT_REACH = 12 -- studs: the tub's "Wash" prompt while the player has stepped out
local TURN_TWEEN = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local DRY_FLAG = "stations" -- with the Blow Dryer built, a fluffed cat sits on its stool before the bows
local DRY_SECONDS = 2.5
local CAT_ASSET = "CleanACat_Cat_Smudge_Dirty_Sit" -- the prototype's cat; a customer's cat uses its own kind
local TUB_ASSET = "CleanACat_Station_Tub"
local PHOTO_FLAG = "photoCamera" -- Model-Agent's photo camera on its stand instead of the pink placeholder block
local PHOTO_ASSET = "CleanACat_Prop_PhotoCamera" -- pivot at the base centre, lens on its front (-Z)
-- The photo camera stands here in the tub's frame (its front, -Z, faces the player): beside the tub, on the floor,
-- 4.5 studs to the screen's right. (switch toolTableRight, issue 2599, Derek: "table ... on the right side of the
-- tub/cat in minigame and camera on left") the tool table takes the right, so the camera stands on the left.
local function photoSpot(): CFrame
	return CFrame.new(if LiveFlags.isOn("toolTableRight") then 4.5 else -4.5, 0, -1)
end
-- The tap target over the camera model: its body is only about 1.4 by 0.9 studs, so an invisible box over the
-- whole camera and stand takes the tap, wide enough for a thumb on a phone (Review-QA on #359).
local PHOTO_HIT_SIZE = Vector3.new(2.2, 3.4, 2.2)
local PLACEHOLDER_SIZE = Vector3.new(1.4, 1, 1)
local CAT_SCALE = 1.5 -- Model-Agent's size for a cat sitting in the tub
local ASSET_WAIT_SECONDS = 5
local WET_DARKEN = 0.3 -- used when the cat has no WetDarken attribute
local SEAT_HEIGHT = 1.5 -- the tub's inner floor (Model-Agent #171), used when the tub has no CatSeat attachment
local BOW_SIZE = Vector3.new(0.5, 0.25, 0.15) -- studs at scale 1; the stand-in when a bow model is missing
local PIECE_FADE = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) -- mud and tangles fade, not blink
local STROKE_TRAVEL = 2.5 -- studs of drag on the cat that make one brush stroke
local NEXT_CAT_SECONDS = 3 -- after the photo pays, the next cat is asked for
local LEAVE_SECONDS = 1.2 -- after the photo, the cat leaves: home with its owner or into the window
local RESEND_SECONDS = 2 -- the newest report is sent again when the server has not answered it by then
local RESEND_TRIES = 3
-- The gamepad button that holds the tool down is the right trigger, not A, which jumps (Spa/PadCursor.key; with the
-- switch padWash A too, while the wash hand shows and jumping is paused).
local BUTTON_COLOR = Color3.fromRGB(205, 205, 210)
local SUDS_COLOR = Color3.fromRGB(250, 252, 255)
local SUDS_POP = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) -- a puff shrinks as it fades
-- Model-Agent's three foam shapes (#433), taken in turn round the cat at ScaleTo(0.36 * the cat's width); each has
-- its pivot at the middle of its back and its front at -Z, so it faces out from the cat
local FOAM_ASSETS =
	{ "CleanACat_Prop_FoamPuff", "CleanACat_Prop_FoamPuff2", "CleanACat_Prop_FoamPuff3" }
-- (switch latherFoam) the owner's note of 2026-11-25, with My Pet Salon's "so foamy" for reference: rubbing lathers
-- foam onto the fur where the finger goes, `count` puffs over WashDraft.SWIRL_TRAVEL studs, each popping in at
-- `size` of a ring puff (give or take `vary`); once he is covered the foam rinses off by itself, one puff `gap` s
-- after another from `wait` s on, and the bath is done
local LATHER = {
	flag = "latherFoam",
	count = 14,
	size = 0.62,
	vary = 0.18,
	grow = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	wait = 0.55,
	gap = 0.07,
}
local SNIP = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) -- a claw shortens as it fades
local RING_COLOR = Color3.fromHex("FFC94D") -- the outline on the paw to press next
-- The HUD's name for each later step (stageChanged): a step bar entry for each comes with the HUD's part of #267.
local LATER_STAGE: { [string]: string } = {
	smell = "bath",
	claws = "claws",
	[LaterStepRules.PERFUME] = LaterStepRules.PERFUME, -- (rareSteps) the perfume, after the bow
	dry = "fluffed", -- (dryHold, issue 3327) the player's own dry runs in the bow's stage, before the bows show
}
-- Model-Agent's bow buttons (#441): CleanACat_Prop_BowButton plus the bow id without "Bow" (Pink, Mint, Sky), 1.1
-- studs across with the pivot at the middle and the face at -Z. The slab stays as the invisible tap target, about
-- their size, with the model inside it as its Look; a missing model leaves the coloured slab.
-- The slab is flat and a little under the model's size: seen from the wash camera above, a deeper one overlapped
-- its neighbour by about 20 px (Sync-Agent on b9c0008).
local BOW_LOOK =
	{ prefix = "CleanACat_Prop_BowButton", hit = Vector3.new(1, 0.95, 0.1), name = "Look" }
local BOW_COLORS: { [string]: Color3 } = {
	BowPink = Color3.fromRGB(255, 150, 190),
	BowMint = Color3.fromRGB(150, 225, 190),
	BowSky = Color3.fromRGB(140, 195, 245),
}

type Stage = "waiting" | SpaRules.Stage

-- One mud blob or tangle: a nested Model of the cat.
type Piece = {
	model: Model,
	parts: { BasePart },
	position: Vector3,
	wide: number?, -- (scrubSpot, issue 3347) its widest side in studs, as built
}

-- A front paw and its long claws (#267): the leg Model the claws ride on. Its claws clip together.
type Paw = {
	leg: Model,
	claws: { Piece },
	sizes: { [BasePart]: Vector3 }, -- each claw part's long size at tub scale, to put it back after a roll back
	clipped: boolean,
	snipped: { [number]: boolean }, -- (clawSnip) the claws (by index in `claws`) already tapped short
	dots: { [number]: BillboardGui }, -- (clawSnip) the pulsing yellow dot on each claw still long
	glow: { [number]: { Instance } }, -- (clawClear) the glow on each claw still long, by index in `claws`
}

-- The cat in the tub, cloned fresh for every visit.
type Cat = {
	model: Model,
	mud: { Piece }, -- in name order; patch index i is mud[i]
	tangles: { Piece }, -- in name order; brushed out from the first
	fluff: { Piece }, -- fur puffs, hidden until the cat is fluffed; never caught by a ray
	paws: { Paw }, -- the front paws' long claws, hidden unless this cat takes the Pawdicure
	coat: { [BasePart]: Color3 }, -- dry colours of the coat, to undo the wet look
	wetDarken: number,
	bow: BasePart, -- the stand-in bow, shown only when the picked bow's model cannot be worn
	head: BasePart?, -- the head's main part, so the tool under the finger can keep off the face
}

type Visit = {
	folder: Folder,
	seat: CFrame?, -- where the cat sits, once the tub is in
	tubAsset: string?, -- (tubLook) the tub model the tub was built from, so a new look builds a new tub
	cat: Cat?,
	bowButtons: { BasePart },
	camera: BasePart, -- the photo tap target: the placeholder block, or the invisible box over the camera model
	cameraModel: Model?, -- Model-Agent's photo camera (switch photoCamera), shown with the tap target
	scrub: ScrubRules.State,
	catParams: RaycastParams,
	buttonParams: RaycastParams,
	catId: number?,
	stage: Stage,
	strokes: number,
	brushStrokes: number, -- strokes this cat's brushing takes, as the server said (fewer with the Pro Brush)
	strokeTravel: number,
	lastStrokeAt: number,
	needs: { string }, -- this cat's needs and the ones still locked, as the server said (CatReady)
	locked: { string },
	later: { string }, -- later steps still to come (LaterStepRules.steps), front first
	brushLast: boolean, -- (stepOrder) this cat's later steps come before the brush; read once as the cat is armed
	split: boolean, -- (foamSplit) Foam up is its own step right after the scrub; read once as the cat is armed
	plan: { string }, -- all of this cat's later steps, as the HUD names them
	step: string?, -- the later step under way: "smell" (the Bubble Bath) or "claws" (the Pawdicure)
	suds: { Model }, -- the bath's foam puffs (Model-Agent's CleanACat_Prop_FoamPuff, or PH_Suds balls), cleared in order
	swirl: number, -- studs swirled on the cat in this bath
	lather: boolean, -- this bath lathers foam on (the switch latherFoam as the bath began)
	rinsing: boolean, -- (latherFoam) he is covered and the foam is rinsing off
	rinsed: number, -- (washMeter) puffs the player has sprayed off in the rinse
	rinseWet: number, -- (rinseNow) the soaking of the puffs still on, in puffs (RinseRules.fill)
	popped: { [Model]: boolean }, -- (washMeter) those puffs
	sides: { [string]: number }, -- (washSides) how many of each step's turns have run
	long: boolean, -- (washThorough) the server says this cat gets the longer wash
	slow: boolean, -- (starterSlow) the server says this cat's hand steps are the slower starter ones
	spritz: number?, -- (rareSteps) seconds of perfume held on this cat; nil for a cat that does not get the step
	spray: { began: number, puffs: number, box: CFrame, size: Vector3, shots: number? }?, -- (sprayFirst) the bottle waiting by itself
	beat: boolean?, -- (perfumeBeat, issue 4730) this cat's perfume is played as circles to tap (Spa/PerfumeBeat)
	dry: number?, -- (dryHold, issue 3327) seconds blown dry in the player's own dry step; nil outside it
	dryAt: number?, -- (dryHold) os.clock() the dry step began
	sideYaw: number, -- (washSides) radians he has turned from the front since the last step's shake
	front: CFrame?, -- (faceFront, issue 4695) the seat he sits on, which faces the camera
	-- (mudSight, issue 1828) for the cat `cat`: the mud patches (by index) a press from the camera cannot reach, as
	-- last looked at `at` (os.clock), when he last turned, and the backstop's count
	sight: {
		cat: Cat?,
		at: number,
		blocked: { [number]: boolean },
		turnAt: number,
		stall: ScrubRules.Stall,
	},
	shaking: string?, -- (washMeter) the step whose full bar the cat is shaking off; input waits until it ends
	fairBank: number, -- (scrubFair, issue 3145) studs rubbed while the cat turned, counted on the next rub
	held: string?, -- (washMeter) the full bar still shown after the shake until heldUntil (os.clock), or the next
	heldUntil: number, -- step's first progress
	away: boolean, -- the cat sits at a later step's station, not in the tub
	hold: Paw?, -- the paw under the press in the Pawdicure, held since holdSince
	holdSince: number,
	ring: Highlight?, -- the outline on the paw to press next
	clawIdleAt: number?, -- (clawSnip) os.clock() at the claw step's start or its last snip
	foamRubAt: number?, -- (washTrim, issue 3192) os.clock() of the last rubbing that lathered
	-- (washThorough, issue 5160) the sides and spots of this cat's Foam up or rinse, nil when the step runs as before;
	-- and the foam puff on each spot
	work: any?,
	workPuffs: { [any]: Model }?,
	latherAt: number, -- os.clock() of the last rubbing in that Foam up
	foamWatch: boolean?, -- (washTrim) the foam bar is near full and is watched for the rubbing to stop
	clawShot: Vector3?, -- (stepsFinish, issue 3163) the claw close-up's camera now, and os.clock() it was last looked at
	clawLookAt: number?,
	mascot: boolean, -- the opening's kitten (SudsRules, #285): no bows, and his collar pops on at the naming
	offAt: Vector2?, -- (scrubReach) where the held pointer last was while off the cat, on the screen
	steppedOut: boolean, -- the player pressed Walk: the cat waits in the tub, the close-up is let go (washView)
	marker: BasePart?, -- while stepped out: the paw marker over the cat and the tub's "Wash" prompt
	picked: string?, -- (pickTool) the hand step (PickToolRules.STEPS) whose tool the player has picked up
	-- (recapBeforeAfter, issue 3093) how dirty the cat came in (1 to DirtRules.LEVELS), kept at the wash's start for the
	-- recap's before picture; looks only, never sent or saved. nil with the switch off.
	arrived: number?,
	-- (recapDryWord, issue 3148) this cat sat on the Blow Dryer's stool, or (handDryer, issue 3177) the hand Blow
	-- Dryer dried him in the tub; looks only, never sent or saved
	dried: boolean?,
	-- (bowInPictures, issue 4165) the bow this cat wears since the bow step ("BowMintDouble"), for the recap's clean
	-- picture; looks only, never sent or saved. nil before the bow, for the kitten and with the switch off.
	worn: string?,
}

type Args = { n: number, [number]: any }

local ScrubController = {}
-- (switch padWash, issue 3262) the wash hand a gamepad's left stick moves in the close-up, where the camera is held
-- and the middle of the screen can no longer travel over the cat. A field, not a local: this file is near Luau's
-- limit of locals.
ScrubController.pad = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("PadCursor"))

-- Fires (stage) each time the visit moves to another step, and (nil) when the visit ends. The HUD's step bar and
-- tool tray listen (HudController, #210). Read-only for listeners, like Moments.
ScrubController.stageChanged = Signal.new() :: Signal.Signal<string?>
-- Fires (later) when the cat's later steps are known: their HUD names in order ("bath", "claws"), maybe none.
ScrubController.planChanged = Signal.new() :: Signal.Signal<{ string }>
-- Fires (shown) when the Walk button (UI/HUD/WalkButton) should show or hide: while a customer's cat is washed in
-- the close-up wash view (switch washView), never during Suds's opening. Pressing it calls ScrubController.stepOut.
ScrubController.walkChanged = Signal.new() :: Signal.Signal<boolean>
-- Fires (shown, still) when the Give up button (UI/HUD/GiveUpButton, switch giveUp, issue 3363) should show or hide: while a
-- customer's cat is mid wash, never the opening's kitten or a stray, and only once the first minutes are over.
ScrubController.giveUpChanged = Signal.new() :: Signal.Signal<boolean, boolean>
ScrubController.giveUpStill = false -- (washTidy) the last `still` it fired: walking is paused, the corner is free
ScrubController.photoCat = nil :: any -- (giveUpPhoto) the cat whose photo camera has just come: no Give up button yet
ScrubController.giveUpAsks = 0 -- (giveUpSure) counts the confirmed taps, so an old tap's resend stops for a newer one
-- Fires (at, centre, head) while a finger or the mouse works on the cat: where it is, where the cat's middle and head
-- are on the screen (GUI space, as InputObject.Position; nil when off screen), and (nil, nil, nil) when it lifts. The
-- HUD draws the step's tool there (UI/HUD/HeldTool, switch toolCursor). Not for a gamepad, whose point is the middle.
ScrubController.pointerMoved = Signal.new() :: Signal.Signal<Vector2?, Vector2?, Vector2?>
-- (switch pressHand, issue 2597) Fires (at) where the pointer rests on the cat with the hand step's tool and nothing
-- pressed, in GUI space: the mouse's hover, or on a phone where a finger lifted off the cat; (nil) on any press, off
-- the cat or outside a hand step. The HUD draws the "hold to clean" hand there (UI/HUD/PressHint).
ScrubController.restingOnCat = Signal.new() :: Signal.Signal<Vector2?>
-- Fires (fill, step) as the player works an area step (switch washMeter, WashMeter): how full its bar is, 0 to 1,
-- and the step ("scrub", "brush", "lather", "rinse" or "claws"); (nil, nil) when no bar shows. The HUD draws the bar
-- at the top (HudController). ScrubController.meter() gives the latest.
ScrubController.meterChanged = Signal.new() :: Signal.Signal<number?, string?>

-- The recap card (#224, switch recapCard): RecapController sets a handler that shows the card after a customer's cat
-- goes home and calls `nextCat` once when the player closes it. With no handler, or the switch off, the next cat
-- comes by itself as before.
export type RecapHandler = (recap: RecapRules.Recap, nextCat: () -> ()) -> ()
local RECAP_FLAG = "recapCard"
-- (switch leaveOnTake, issue 1185) a washed cat removed from the tub inside LEAVE_SECONDS (clearDoneCat, when the
-- player's carry attribute changes) still walks home and still shows its recap card; before, the late step returned
-- early, so the tutorial's first customer got neither
local LEAVE_ON_TAKE_FLAG = "leaveOnTake"
local leftEarly: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- its leave moment has played
local recapHandler: RecapHandler? = nil

function ScrubController.setRecapHandler(handler: RecapHandler?)
	recapHandler = handler
end

-- Studio only, for Sync-Agent's runs (issue 1606: a press beside the cat that slid over the face patch did not clear
-- it, and nothing told a press the UI took from a stroke that rubbed too little). What became of each press and each
-- rub, kept as the Workspace attribute CleanACat_ScrubTrace, for example
-- "ui 1 button 0 off 0 beside 1 on 2 stroke 3 rub 14 studs 3.2 miss 5 turning 0":
--   ui       presses Roblox marked as taken by a button, the thumbstick or the jump button (never scrub)
--   button   presses that landed on a bow or the photo camera
--   off      presses beside the cat that were left alone (no close-up, or the switch scrubReach is off)
--   beside   presses taken beside the cat (scrubReach): they scrub once they slide onto him
--   on       presses taken on the cat
--   stroke   strokes started (a press on him, or a slide onto him)
--   rub      pointer steps that rubbed at least one mud patch, and `studs` the travel those steps counted
--   miss     pointer steps on the cat with no mud patch in the sponge's reach
--   turning  pointer steps skipped because the cat was turning
-- RunService:IsStudio() gates it, so a published game never writes it. The counts are fields of the module, not
-- locals: this file is near Luau's limit of locals.
ScrubController.traced = {} :: { [string]: number }
function ScrubController.note(key: string, amount: number?)
	if not RunService:IsStudio() then
		return
	end
	local counts = ScrubController.traced
	counts[key] = (counts[key] or 0) + (amount or 1)
	local parts: { string } = {}
	for _, name in
		{ "ui", "button", "off", "beside", "on", "stroke", "rub", "studs", "miss", "turning" }
	do
		local count = counts[name] or 0
		table.insert(
			parts,
			if name == "studs" then string.format("studs %.1f", count) else `{name} {count}`
		)
	end
	Workspace:SetAttribute("CleanACat_ScrubTrace", table.concat(parts, " "))
end

local visit: Visit? = nil
local enabled = false

-- (switch hiddenMarks, issue 3094) The cat in the tub and the spot of its biggest mud patch (the first, or its pivot
-- with no mud), for HiddenMarkController to draw the mark the server revealed. A field, not a local: see below.
function ScrubController.markSpot(): (Model?, Vector3?)
	local v = visit
	local cat = if v then v.cat else nil
	if cat == nil then
		return nil, nil
	end
	local first = cat.mud[1]
	return cat.model, if first then first.position else cat.model:GetPivot().Position
end

-- (switch pickTool, issue 1752; Design-Agent's spec on the issue) At each hand step the player taps that step's tool
-- on the side table to pick it up, and nothing on the cat answers until they have (Spa/PickTool shows the tools and
-- takes the taps; PickToolRules). The modules and the lists are fields of this module, not locals: this file is near
-- Luau's limit of locals.
ScrubController.pickRules = require(Shared:WaitForChild("PickToolRules"))
ScrubController.pickTool =
	require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("PickTool"))
-- What PickTool is told each frame (pickState). The step lists are made again a few times a second and handed over
-- as new tables only when they changed, so PickTool lays the table out again only then.
ScrubController.pick = {
	cat = nil :: Model?, -- the cat the lists were made for
	at = -math.huge, -- os.clock() when
	key = "",
	state = {
		folder = Workspace :: Instance,
		tub = CFrame.identity,
		hand = false,
		step = nil :: string?,
		picked = false,
		quiet = false,
		steps = {} :: { string },
		models = {} :: { [string]: string },
		teach = false,
	},
}

-- (pickTool) The hand step under way, by PickToolRules' names ("scrub", "brush", "lather", "rinse", "claws"), or nil.
function ScrubController.handStep(v: Visit): string?
	return ScrubController.pickRules.step(
		v.stage,
		v.step,
		v.rinsing and LiveFlags.isOn(WashMeter.FLAG),
		-- (stepOrder) a clean cat whose bath or claws come first: the brush is not the step yet
		not LaterStepRules.canBrush("clean", nil, #v.later, v.brushLast)
	)
end

-- (pickTool) The hand step whose tool still waits to be picked, or nil: the cat's input and the step's bar are held
-- for it. Never while the player has stepped out, and never when PickTool cannot show the tool (PickTool.offers), so
-- a fault there cannot stop a wash.
function ScrubController.picking(v: Visit?): string?
	if
		v == nil
		or v.cat == nil
		or v.steppedOut
		or not LiveFlags.isOn(ScrubController.pickRules.FLAG)
	then
		return nil
	end
	local step = ScrubController.handStep(v)
	if step == nil or v.picked == step or not ScrubController.pickTool.offers(step) then
		return nil
	end
	return step
end
local activeInput: InputObject? = nil -- the one press (mouse button, finger or trigger) on the cat
local stroking = false -- the active press is on the cat right now
local lastHit: Vector3? = nil
-- (rinseSlow, issue 1313) where the shower sprays now, while the finger is down on him
type RinseHold = { v: Visit, cat: Cat, point: Vector3, normal: Vector3 }
local rinseHold: RinseHold? = nil
local lastMoveTime = 0
local savedCameraType: Enum.CameraType? = nil
local trove = Trove.new() -- everything a visit makes; one Clean ends it
local nextCatThread: thread? = nil
local reportedScrub = false -- the funnel's first_scrub was sent this session
local turningCat: Model? = nil -- the cat turning in the tub; the sponge waits until it stops
local reportSeq = 0 -- numbers each spa report; the server echoes it in CatStage
local answeredSeq = 0 -- the newest report the server has answered
local warnedMissing: { [string]: boolean } = {}

-- (switch sprayFirst, issue 3905) Is this wash's perfume still to come before the bow? The plan says the order, so a
-- switch changed mid wash waits for the next cat. A field, not a local: this file is near Luau's 200 locals.
function ScrubController.sprayNext(v: Visit): boolean
	local rules = require(Shared:WaitForChild("SprayFirstRules"))
	return v.spritz ~= nil
		and v.stage == "fluffed"
		and table.find(v.plan, rules.PLAN) ~= nil
		and not LaterStepRules.spritzDone(v.spritz)
		and LiveFlags.isOn(LaterStepRules.PERFUME_FLAG)
end

-- The step the HUD shows: a later step under way, or the next one while the cat dries before it (so the bar never
-- says "Pick a bow" before the bath), else the stage.
local function hudStage(v: Visit): string
	if (v.step == nil or v.step == "dry") and ScrubController.sprayNext(v) then
		-- (sprayFirst) the dry has the next step's place on the list, as it has the bow's without the perfume
		return LaterStepRules.PERFUME
	end
	if v.step then
		return LATER_STAGE[v.step]
	end
	if v.stage == LaterStepRules.at(v.brushLast) and #v.later > 0 then
		return LATER_STAGE[v.later[1]]
	end
	return v.stage
end

-- Every step change goes through here, so the HUD hears each one.
-- The close-up wash view (Spa/WashView) is held while a cat is being washed: from the moment it sits down dirty
-- until its photo is taken, framed on the tub or on the later step's station it sits at (seatAt). Behind the switch
-- washView; the opening holds the same view for Suds on its own.
-- With the player stepped out (the Walk button), the cat waits in the tub and the view is let go until they come
-- back (a tap on the cat, or the tub's "Wash" prompt). The Walk button shows only while this controller's hold is
-- what keeps the view up: never for Suds, whose opening holds it on its own.
local walkShown = false
local giveUpShown = false
local function updateWashView(v: {
	stage: Stage,
	away: boolean,
	cat: Cat?,
	steppedOut: boolean,
	mascot: boolean,
}?)
	local washing = v ~= nil
		and v.cat ~= nil
		and v.stage ~= "waiting"
		and v.stage ~= "done"
		and LiveFlags.isOn(WASH_FLAG)
	-- the Walk button lets go at once (an onDone skips WashView's release grace): the player asked for their view
	local walkedOut = washing and v ~= nil and v.steppedOut
	WashView.set(
		WASH_REASON,
		washing and v ~= nil and not v.steppedOut,
		if walkedOut then function() end else nil
	)
	local walk = washing
		and v ~= nil
		and not v.steppedOut
		and not v.mascot
		and not WashView.holds(OPENING_REASON)
		-- the wash on its own screen has no Walk button (Derek on dev: "dont show walk"; switch washScreen, issue 856)
		and not LiveFlags.isOn("washScreen")
	if walk ~= walkShown then
		walkShown = walk
		ScrubController.walkChanged:Fire(walk)
	end
	-- (switch giveUp, issue 3363) the Give up button: a customer's cat mid wash, whether or not the player stepped out
	local giveUp = false
	if v ~= nil and v.cat ~= nil then
		local GiveUpRules = require(Shared:WaitForChild("GiveUpRules")) :: any
		giveUp = GiveUpRules.shows(
			LiveFlags.isOn(GiveUpRules.FLAG),
			Players.LocalPlayer:GetAttribute("TutorialDone") == true,
			v.stage ~= "waiting" and v.stage ~= "done",
			v.mascot,
			v.cat.model:GetAttribute("Stray") == true
		)
		if v.stage == "styled" and v.cat == ScrubController.photoCat then
			giveUp = false
		end
	end
	-- (switch washTidy, issue 3893) walking is paused while the close-up view is held, so the button has the corner
	local still = giveUp
		and washing
		and v ~= nil
		and not v.steppedOut
		and LiveFlags.isOn("washTidy") -- WashTidyRules.FLAG
	if giveUp ~= giveUpShown or still ~= ScrubController.giveUpStill then
		giveUpShown, ScrubController.giveUpStill = giveUp, still
		ScrubController.giveUpChanged:Fire(giveUp, still)
	end
end

-- (switch barsNeverStick, issue 3179) Shared.BarsNeverStickRules while the switch is on, else nil. A field with its
-- require inside: this file is near Luau's 200 locals.
function ScrubController.neverStick()
	local Never = require(Shared:WaitForChild("BarsNeverStickRules"))
	return if LiveFlags.isOn(Never.FLAG) then Never else nil
end

-- (switch washTrim, issue 3192) Shared.WashTrimRules and whether the switch is on. A field with its require inside:
-- this file is near Luau's 200 locals.
function ScrubController.trim()
	local Trim = require(Shared:WaitForChild("WashTrimRules"))
	return Trim, LiveFlags.isOn(Trim.FLAG)
end

-- (washTrim) Studs of brushing that make a stroke, and the seconds between two strokes that count.
function ScrubController.strokePace(): (number, number)
	local Trim, on = ScrubController.trim()
	return Trim.strokeTravel(on, STROKE_TRAVEL),
		Trim.strokeGap(on, WashPace.pace(LiveFlags.isOn).strokeGap)
end

-- (switch washFinal, issue 3214) Shared.WashFinalRules and whether the switch is on, and what it keeps: `press`
-- numbers the presses that took the wash's pointer, `workPress` is the last one that did another step's work (it
-- never brushes), `swipe` the strokes the brush swipe under way has counted, `lift` is set while a swipe's end is
-- counted; `anchor` is where the cat stood when the claw close-up was taken, `last` where at the last look, and
-- `shotAt` the os.clock() of that shot.
-- (switch brushHold, issue 4728) `clawPress` is the press held since the claw step, `brushOpen` whether the brush step
-- took input at the last look (ScrubController.brushOpens).
function ScrubController.finalOn()
	local Final = require(Shared:WaitForChild("WashFinalRules"))
	return Final, LiveFlags.isOn(Final.FLAG)
end
ScrubController.final = {
	press = 0,
	workPress = -1,
	swipe = 0,
	lift = false,
	cat = nil :: Model?, -- the cat that shot is of
	anchor = nil :: CFrame?,
	last = nil :: CFrame?,
	shotAt = -math.huge,
	clawPress = nil :: InputObject?,
	brushOpen = false,
}

-- (washTrim) The claw step's held finger: a slide snips each long claw it passes (ScrubController.slide).
ScrubController.slideState = { input = nil :: InputObject?, at = Vector2.zero }

-- Studs of rubbing the foam (or the Bubble Bath's lather) takes for this visit's cat.
function ScrubController.foamTravel(v: Visit): number
	-- (foamSplit) Foam up is short and the same for everyone: about 3 s of rubbing (WashDraft.FOAM_TRAVEL)
	return if v.split
		then WashDraft.FOAM_TRAVEL
		else WashPace.hand(LiveFlags.isOn, v.slow, ScrubController.ownsSoap()).swirlTravel
end

-- (spotsFoam) The coat of foam, told which spots wear theirs. Required here: it asks for Effects, which loads later.
function ScrubController.coat(): any
	return require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("FoamCoat"))
end

-- (switch washThorough, issue 5160) Shared.WashThoroughRules when this visit's cat is washed side by side, else nil. A
-- field with its require inside: this file is near Luau's 200 locals.
function ScrubController.thorough(v: Visit): any
	local Rules = require(Shared:WaitForChild("WashThoroughRules"))
	return if Rules.on(LiveFlags.isOn, v.long) then Rules else nil
end

-- (washThorough) The share of the mud at which the scrub's bar is full; nil: WashMeter's own.
function ScrubController.scrubShare(v: Visit): number?
	local Rules = ScrubController.thorough(v)
	return if Rules then Rules.SCRUB_FULL else nil
end

-- (washMeter) The area step under way and how much of it is done, 0 to 1, or nil.
local function workOf(v: Visit): (string?, number)
	local cat = v.cat :: Cat
	if v.step == "smell" then
		if not v.lather then
			return nil, 0
		elseif v.work then
			-- (washThorough) every side is a quarter of the bar
			return if v.rinsing then "rinse" else "lather",
				require(Shared:WaitForChild("WashThoroughRules")).fill(v.work)
		elseif v.rinsing then
			-- (switch rinseNow, issue 3305) the soaking counts too, so the bar moves with the first water
			local RinseRules = require(Shared:WaitForChild("RinseRules"))
			return "rinse",
				RinseRules.fill(
					LiveFlags.isOn(RinseRules.NOW_FLAG),
					WashMeter.fill(v.rinsed, #v.suds),
					v.rinsed,
					v.rinseWet,
					WashMeter.needed(#v.suds)
				)
		end
		local never = ScrubController.neverStick()
		if never ~= nil then
			-- (barsNeverStick) the bar follows the rubbing itself, full at 90% of it
			return "lather", never.foamFill(v.swirl, ScrubController.foamTravel(v))
		end
		return "lather", WashMeter.fill(#v.suds, LATHER.count, 1)
	elseif v.step == "claws" then
		if LiveFlags.isOn(ClawSnipRules.FLAG) then
			-- (clawSnip) the bar fills one claw at a time: 1/8 a claw on a cat with eight
			local snipped, total = 0, 0
			for _, paw in cat.paws do
				for index in paw.claws do
					total += 1
					if paw.clipped or paw.snipped[index] then
						snipped += 1
					end
				end
			end
			return "claws", WashMeter.fill(snipped, total, 1)
		end
		local clipped = 0
		for _, paw in cat.paws do
			if paw.clipped then
				clipped += 1
			end
		end
		return "claws", WashMeter.fill(clipped, #cat.paws, 1)
	elseif v.step == nil and v.stage == "dirty" then
		return "scrub",
			WashMeter.fill(v.scrub.clearedCount, v.scrub.total, ScrubController.scrubShare(v))
	elseif v.step == LaterStepRules.PERFUME then
		return LaterStepRules.PERFUME, LaterStepRules.spritzFill(v.spritz or 0)
	elseif v.step == "dry" then
		-- (dryHold, issue 3327) the bar fills as the dryer blows
		-- (drySlow, issue 3495) over the slow hold
		local rules = require(Shared:WaitForChild("DryStepRules"))
		return "dry", rules.fillFor(v.dry or 0, LiveFlags.isOn(rules.SLOW_FLAG))
	elseif LaterStepRules.canBrush(v.stage, v.step, #v.later, v.brushLast) then
		if ScrubController.neverStick() ~= nil then
			-- (barsNeverStick) the stroke under way shows too, so the bar moves with every drag
			local BrushParts =
				require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BrushParts"))
			local fill = BrushParts.fill(cat.model)
			if fill ~= nil then
				return "brush", fill
			end
		end
		return "brush", WashMeter.fill(v.strokes, v.brushStrokes, 1)
	end
	return nil, 0
end

-- (washMeter) The bar the HUD shows for this visit: its step and how full, or nil when no area step is under way.
-- While the cat shakes off a full bar, that bar stays full.
local function meterOf(v: Visit?): (string?, number)
	if v == nil or v.cat == nil or not LiveFlags.isOn(WashMeter.FLAG) then
		return nil, 0
	end
	if v.shaking then
		return v.shaking, 1
	end
	local step, fill = workOf(v)
	if v.held and os.clock() < v.heldUntil and fill <= 0 then
		return v.held, 1
	end
	if ScrubController.picking(v) ~= nil then
		return nil, 0 -- (pickTool) the step's bar starts only once its tool is picked
	end
	return step, fill
end

local METER_FRESH_FLAG = "meterFresh" -- issue 1317
local meterStep: string? = nil
local meterFill = 0

-- Tells the HUD the bar's step and fill when either changed.
local function syncMeter(v: Visit?)
	local step, fill = meterOf(v)
	if step == meterStep and (step == nil or fill == meterFill) then
		return
	end
	meterStep, meterFill = step, fill
	ScrubController.meterChanged:Fire(if step then fill else nil, step)
end

function ScrubController.meter(): (number?, string?)
	return if meterStep then meterFill else nil, meterStep
end

-- Turns the cat in the tub by `yaw` about the up axis through his pivot (the base centre), in TURN_TWEEN. The mud,
-- tangles and fluff remember their positions, so those move with him; his foam puffs are parts of his model. A turn
-- asked for while another runs waits for it. `v.sideYaw` keeps the sum, so washSides can turn him back to the front.
local function turnBy(v: Visit, cat: Cat, yaw: number)
	local model = cat.model
	if turningCat == model then
		task.spawn(function()
			while turningCat == model do
				task.wait()
			end
			if visit == v and v.cat == cat and model.Parent then
				turnBy(v, cat, yaw)
			end
		end)
		return
	end
	v.sideYaw += yaw
	v.sight.turnAt, v.sight.at = os.clock(), -math.huge -- (mudSight) looked at again once he stands still
	local pivot = model:GetPivot()
	local centre = pivot.Position
	local turn = CFrame.new(centre) * CFrame.Angles(0, yaw, 0) * CFrame.new(-centre)
	for _, list in { cat.mud, cat.tangles, cat.fluff } do
		for _, piece in list do
			piece.position = turn * piece.position
		end
	end
	local goal = turn * pivot
	local alpha = Instance.new("NumberValue")
	alpha.Changed:Connect(function(value: number)
		if model.Parent then
			model:PivotTo(pivot:Lerp(goal, value))
		end
	end)
	turningCat = model
	local tween = TweenService:Create(alpha, TURN_TWEEN, { Value = 1 })
	local ended = false
	-- ends the turn once, however it ends
	local function finish()
		if ended then
			return
		end
		ended = true
		if model.Parent then
			pcall(function()
				model:PivotTo(goal)
			end)
		end
		alpha:Destroy()
		if turningCat == model then
			turningCat = nil
		end
	end
	tween.Completed:Connect(finish)
	-- (issue 1828; Sync-Agent on dev 2ff5cce: "turningCat stays set with no turn running", so every rub counted as
	-- turning for good and no later turn could start) The turn also ends by the clock. This closure holds the tween
	-- and its value until then, so neither can be collected mid turn, and a Completed that never comes cannot
	-- leave the sponge waiting.
	task.delay(TURN_TWEEN.Time + 0.25, function()
		if not ended then
			finish()
			tween:Cancel()
		end
	end)
	tween:Play()
end

-- (switch faceFront, issue 4695; Derek 2026-12-25: "sometimes during wash cats get stuck on an angle") Turns the cat
-- to face the way his seat faces, the camera, measured from how he stands now (FaceFrontRules): `v.sideYaw` outlived
-- the cat it was summed for. A turn still running is waited for, once: one begun after it is a newer step's own.
-- False with the switch off. A field, not a local: this file is near Luau's 200 locals.
function ScrubController.faceFront(v: Visit, cat: Cat): boolean
	local Front = require(Shared:WaitForChild("FaceFrontRules"))
	if not LiveFlags.isOn(Front.FLAG) then
		return false
	end
	local model = cat.model
	local function face()
		local front = v.front
		if front == nil or turningCat == model then
			return
		end
		local yaw = Front.yawTo(model:GetPivot().LookVector, front.LookVector)
		if yaw ~= 0 then
			turnBy(v, cat, yaw)
		end
		v.sideYaw = 0
	end
	if turningCat ~= model then
		face()
		return true
	end
	task.spawn(function()
		while turningCat == model do
			task.wait()
		end
		if visit == v and v.cat == cat and model.Parent then
			face()
		end
	end)
	return true
end

-- (washSides, issue 899) Half way through the scrub, the lather and the rinse the cat turns once, so the player
-- works on another side: the hidden mud or foam comes round, the lather turns a quarter (WashSidesRules).
-- (brushTurn) The brush too: half way round.
local function turnSide()
	local v = visit
	local cat = if v then v.cat else nil
	local camera = Workspace.CurrentCamera
	if
		v == nil
		or cat == nil
		or camera == nil
		or v.shaking ~= nil
		or turningCat ~= nil
		or not LiveFlags.isOn(WashSidesRules.FLAG)
		or not LiveFlags.isOn(WashMeter.FLAG)
	then
		return
	end
	local step, fill = workOf(v)
	if v.work and (step == "lather" or step == "rinse") then
		return -- (washThorough) thoroughTick turns him, a side at a time
	end
	-- (starterSlow) two turns a step, at a third and two thirds, until Bubble Soap is owned
	local turns = WashPace.turns(v.slow, ScrubController.ownsSoap())
	if step == "lather" then
		-- (switch foamTurn, issue 3736) a quarter turn at a quarter, a half and three quarters: every side is foamed
		local rules = require(Shared:WaitForChild("FoamTurnRules"))
		turns = rules.turns(LiveFlags.isOn(rules.FLAG), turns)
	end
	-- (switch brushTurn, issue 4020; Derek 2026-12-22: "make cat turn while brushing also") half way through the
	-- brush he turns half way round once, so his back and tail are brushed too; the step's shake turns him back
	local brush = step == WashSidesRules.BRUSH and LiveFlags.isOn(WashSidesRules.BRUSH_FLAG)
	if brush then
		turns = 1
	end
	if step == nil or not WashSidesRules.dueOf(step, fill, v.sides[step] or 0, turns, brush) then
		return
	end
	v.sides[step] = (v.sides[step] or 0) + 1
	local centre = cat.model:GetPivot().Position
	local offsets: { Vector3 } = {}
	if step == "scrub" then
		for index, piece in cat.mud do
			if not v.scrub.cleared[index] then
				table.insert(offsets, piece.position - centre)
			end
		end
	elseif step == "rinse" then
		for _, puff in v.suds do
			if not v.popped[puff] and puff.Parent then
				table.insert(offsets, puff:GetPivot().Position - centre)
			end
		end
	end
	local yaw = WashSidesRules.yawFor(step, offsets, camera.CFrame.Position - centre)
	if yaw then
		turnBy(v, cat, yaw)
	end
end

-- (switch shakeQuick, issue 3150) Seconds from a full bar's shake to the next step taking input: WashMeter's 0.7, or
-- with the switch WashWaitRules.SHAKE_LOCK (the shake still plays out; the timing run, PR 3142, saw the next step's
-- bar not answer for about 1.5 s, 2 to 3 times a wash). A field, not a local: this file is near Luau's 200 locals.
function ScrubController.shakeLock(): number
	local waits = require(Shared:WaitForChild("WashWaitRules"))
	return waits.shakeLock(LiveFlags.isOn(waits.SHAKE_FLAG), WashMeter.SHAKE_SECONDS)
end

-- (washMeter) The bar of `step` is full: the cat shakes off what is left (Motion-FX's ShakeOff), the bar stays full
-- for the shake, and `after` runs once it ends while this visit and cat still stand.
local function shakeOff(v: Visit, cat: Cat, step: string, after: (() -> ())?)
	v.shaking = step
	-- (washSides) he turns back to the front as he shakes, so the next step starts facing the camera
	if
		not ScrubController.faceFront(v, cat)
		and LiveFlags.isOn(WashSidesRules.FLAG)
		and math.abs(v.sideYaw) > 1e-3
	then
		turnBy(v, cat, -v.sideYaw)
	end
	v.held = step
	v.heldUntil = os.clock() + WashMeter.HOLD_SECONDS
	syncMeter(v)
	task.delay(WashMeter.HOLD_SECONDS, function()
		if visit == v and v.held == step then
			v.held = nil
			syncMeter(v)
		end
	end)
	Moments.ShakeOff:Fire(cat.model, step)
	local during = v.step
	task.delay(ScrubController.shakeLock(), function()
		if visit ~= v or v.cat ~= cat or v.shaking ~= step then
			return
		end
		v.shaking = nil
		-- the step moved on meanwhile (a switch dropped it, or the claws' own delay): only the hold on input ends
		if after and v.step == during then
			after()
		end
		syncMeter(v)
	end)
end

-- (switch doneBusy, issue 1210) os.clock() when the current visit's cat reached "done", nil at any other stage
local doneAt: number? = nil
local DONE_IDLE_SECONDS = 15 -- a washed cat left in the tub this long with nothing else going on counts as idle

-- (switch brushParts, issue 1731) The parts of the coat still to brush glimmer through the brush step, and only
-- then (Spa/BrushParts, Shared.BrushPartsRules). A field with its require inside: this file is near Luau's 200 locals.
function ScrubController.brushCue(v: Visit)
	local BrushParts = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BrushParts"))
	local cat = v.cat
	if visit ~= v then
		return -- an older visit winding down: the cat in the tub now is not its to cue or clear
	end
	-- (stepOrder) with the bath and the claws first, the brush is not the step until none of them is left
	if cat ~= nil and LaterStepRules.canBrush(v.stage, v.step, #v.later, v.brushLast) then
		BrushParts.begin(cat.model, cat.coat, v.strokes, v.brushStrokes)
	else
		BrushParts.stop()
	end
end

local function setStage(v: Visit, stage: Stage)
	v.stage = stage
	doneAt = if stage == "done" then os.clock() else nil
	ToolOnCat.hide() -- the next touch shows the new step's tool (switch toolOnCat)
	ScrubController.brushCue(v)
	if v.cat and require(Shared:WaitForChild("FaceFrontRules")).at(stage) then
		ScrubController.faceFront(v, v.cat) -- (faceFront) however he stood, he faces the camera for this step
	end
	ScrubController.stageChanged:Fire(hudStage(v))
	if visit == v then
		updateWashView(v)
		syncMeter(v)
	end
end

-- Sends one numbered spa report. If the server has not answered it after RESEND_SECONDS (its rate limit may have
-- dropped it) and nothing newer was sent, it is sent again under a new number, up to RESEND_TRIES times.
local function send(name: string, catId: number?, args: Args, triesLeft: number)
	reportSeq += 1
	local seq = reportSeq
	Remotes.event(name):FireServer(catId, seq, table.unpack(args, 1, args.n))
	if triesLeft <= 0 then
		return
	end
	task.delay(RESEND_SECONDS, function()
		local v = visit
		if reportSeq == seq and answeredSeq < seq and v and v.catId == catId then
			send(name, catId, args, triesLeft - 1)
		end
	end)
end

-- Sends one spa report for the visit's cat; only the server's answer to the newest report is acted on.
local function report(name: string, v: { catId: number? }, ...: any)
	send(name, v.catId, table.pack(...), RESEND_TRIES)
end

local function makePart(name: string, size: Vector3, color: Color3, cframe: CFrame): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.CFrame = cframe
	part.Anchored = true
	part.CanCollide = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function show(part: BasePart, visible: boolean)
	local look = part:FindFirstChild(BOW_LOOK.name)
	if look then
		-- a bow button with its model: the slab only takes taps, the model shows (by its own look, kept as made)
		part.Transparency = 1
		for _, piece in look:GetDescendants() do
			if piece:IsA("BasePart") then
				(piece :: BasePart).LocalTransparencyModifier = if visible then 0 else 1
			end
		end
	else
		part.Transparency = if visible then 0 else 1
	end
	part.CanQuery = visible
end

-- Puts a bow button at `at`, its model with it.
local function placeBow(button: BasePart, at: CFrame)
	button.CFrame = at
	local look = button:FindFirstChild(BOW_LOOK.name)
	if look and look:IsA("Model") then
		(look :: Model):PivotTo(at)
	end
end

local function partsOf(model: Instance): { BasePart }
	local parts: { BasePart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant :: BasePart)
		end
	end
	return parts
end

-- Shows or hides the photo camera. With the switch photoCamera on and the model in, the model stands beside the
-- tub and an invisible box over it takes the tap; otherwise the pink placeholder block shows, as before. The switch
-- is read at each show, so turning it off goes back to the block at the next photo.
-- (switch photoInView, issue 2412) The camera's spot is picked from the wash view at each show (PhotoSpotRules.place):
-- the old spot when its whole tap box is on the screen, else the nearest spot beside the tub where it is, so a small cat
-- on a 4:3 or 16:10 tablet no longer leaves the camera past the screen's side.
local function photoFoot(v: { cat: Cat? }, tub: CFrame): CFrame
	local camera = Workspace.CurrentCamera
	if not (LiveFlags.isOn("photoInView") and camera and WashView.active()) then
		return tub * photoSpot()
	end
	-- (switch washNear, issue 4629) this close the camera's body is kept in plain sight beside the tub, not its feet
	local eye = WashView.shot()
	if eye and WashView.near() then
		local near = require(Shared:WaitForChild("WashNearRules")) :: any
		local spot: Vector3? =
			near.photoSpot(tub, photoSpot().Position, eye, camera.FieldOfView, camera.ViewportSize)
		if spot then
			return CFrame.new(spot) * tub.Rotation
		end
	end
	local rules = require(Shared:WaitForChild("PhotoSpotRules")) :: any
	local cat = v.cat
	local catBox, catSize = nil, nil
	if cat and cat.model.Parent then
		catBox, catSize = cat.model:GetBoundingBox()
	end
	local foot: Vector3 = rules.place(
		tub,
		photoSpot().Position,
		PHOTO_HIT_SIZE,
		WashView.shot() or camera.CFrame,
		camera.FieldOfView,
		camera.ViewportSize,
		game:GetService("GuiService"):GetGuiInset().Y,
		catBox,
		catSize
	)
	return CFrame.new(foot) * tub.Rotation
end

local function showCamera(v: { camera: BasePart, cameraModel: Model?, cat: Cat? }, visible: boolean)
	local target = v.camera
	local model = v.cameraModel
	local useModel = model ~= nil and LiveFlags.isOn(PHOTO_FLAG)
	local tub = SpaLayout.tubSpot()
	if useModel then
		target.Size = PHOTO_HIT_SIZE
		if visible or not LiveFlags.isOn("photoInView") then
			-- (photoInView) hidden while the photo develops, it stays where it stood: the hint reads its spot
			local foot = if visible then photoFoot(v, tub) else tub * photoSpot()
			target.CFrame = foot * CFrame.new(0, PHOTO_HIT_SIZE.Y / 2, 0)
			if visible and model then
				-- the lens turned on the tub's middle, as buildPhotoCamera stands it
				model:PivotTo(CFrame.lookAt(foot.Position, Vector3.new(tub.X, foot.Y, tub.Z)))
			end
		end
		target.Transparency = 1
		target.CanQuery = visible
	else
		target.Size = PLACEHOLDER_SIZE
		target.CFrame = tub * photoSpot() * CFrame.new(0, 2.5, 0)
		show(target, visible)
	end
	if model then
		model.Parent = if useModel and visible then target.Parent else nil
	end
	-- (switch photoTap, issue 3330) an arrow over the waiting camera, and its stand outlined on the first photo of
	-- a visit and after a while with no tap (Spa/PhotoTap); gone with the camera
	local PhotoTap = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("PhotoTap"))
	if visible and LiveFlags.isOn("photoTap") then
		PhotoTap.show(target, if useModel then model else nil)
	else
		PhotoTap.hide()
	end
	-- (switch giveUpPhoto, issue 5400) no Give up button over the camera until it has waited a while
	local GiveUpRules = require(Shared:WaitForChild("GiveUpRules"))
	local cat = v.cat
	if
		visible
		and cat
		and cat ~= ScrubController.photoCat
		and LiveFlags.isOn(GiveUpRules.PHOTO_FLAG)
	then
		ScrubController.photoCat = cat
		updateWashView(visit)
		task.delay(GiveUpRules.PHOTO_SECONDS, function()
			if ScrubController.photoCat == cat then
				ScrubController.photoCat = nil
				updateWashView(visit)
			end
		end)
	end
end

-- (clawSnip) The tub's water parts, kept by buildTub, so the claw step's close-up can see through them.
local tubWater: { BasePart } = {}
local WATER_SEE_THROUGH = 0.7 -- LocalTransparencyModifier on the water while a paw's close-up is up

-- (clawSnip, Sync and Review-QA on #1319) The claws sit about a quarter stud under the water in the claw step, so no
-- camera angle showed them: while the close-up is on a paw the water turns see-through on this screen only (nothing
-- moves, and everyone else sees the tub as it is), and solid again when the close-up lets go.
--
-- (switch clawClear, issue 1512; Derek on dev, 2026-12-02: "because of the water makes it hard to see the trimming
-- claws") 70 percent was not enough, and the white foam, the bubbles and the stream stayed whole over claws that are
-- near white themselves. With the switch on everything in the tub but the tub goes for the close-up
-- (ClawSnipRules.hidesForCloseUp), again on this screen only, and comes back when the close-up lets go.
local clearView: { tub: Model?, hidden: { BasePart }, low: boolean } =
	{ tub = nil, hidden = {}, low = false }

local function clearOn(): boolean
	return LiveFlags.isOn(ClawSnipRules.CLEAR_FLAG)
end

local function seeThroughWater(on: boolean)
	for _, part in clearView.hidden do
		if part.Parent ~= nil then
			part.LocalTransparencyModifier = 0
		end
	end
	clearView.hidden = {}
	local tub = clearView.tub
	if on and clearOn() and tub ~= nil and tub.Parent ~= nil then
		for _, descendant in tub:GetDescendants() do
			local holder = descendant.Parent
			if
				descendant:IsA("BasePart")
				and holder ~= nil
				and ClawSnipRules.hidesForCloseUp(holder.Name, descendant.Name)
			then
				local part = descendant :: BasePart
				-- (switch clipWater, issue 2599, Derek: "make the water there during this minigame just more
				-- transparent so it still feels like their in the tub just can see well") the water stays as a light
				-- see-through tint, ClawSnipRules.CLIP_WATER; foam, bubbles and stream still go
				part.LocalTransparencyModifier = if LiveFlags.isOn(ClawSnipRules.CLIP_WATER_FLAG)
						and string.sub(holder.Name, -6) == "_Water"
					then ClawSnipRules.waterSeeThrough(
						ClawSnipRules.CLIP_WATER,
						LiveFlags.isOn(ClawSnipRules.BLUE_WATER_FLAG)
					)
					else 1
				table.insert(clearView.hidden, part)
			end
		end
		return
	end
	local see = ClawSnipRules.waterSeeThrough(
		if LiveFlags.isOn(ClawSnipRules.CLIP_WATER_FLAG)
			then ClawSnipRules.CLIP_WATER
			else WATER_SEE_THROUGH,
		LiveFlags.isOn(ClawSnipRules.BLUE_WATER_FLAG)
	)
	for _, part in tubWater do
		if part.Parent ~= nil then
			part.LocalTransparencyModifier = if on then see else 0
		end
	end
end

-- (switch scrubReach, issue 1606) While the scrub has mud left on the paws at the water line (ScrubRules.isLow), the
-- water is see-through on this screen so that mud shows; solid again once it is gone or the scrub is over. A field
-- of the controller, not a local: this file is near Luau's 200 locals.
function ScrubController.lowWater()
	local v = visit
	local cat = if v then v.cat else nil
	local want = false
	if
		v
		and cat
		and v.stage == "dirty"
		and not v.scrub.revealed
		and LiveFlags.isOn(ScrubRules.REACH_FLAG)
		and not WashView.closedUp()
	then
		local baseY = cat.model:GetPivot().Position.Y
		for index, piece in cat.mud do
			if not v.scrub.cleared[index] and ScrubRules.isLow(piece.position, baseY) then
				want = true
				break
			end
		end
	end
	if want == clearView.low then
		return
	end
	clearView.low = want
	if want then
		for _, part in tubWater do
			if part.Parent ~= nil then
				part.LocalTransparencyModifier = ClawSnipRules.waterSeeThrough(
					WATER_SEE_THROUGH,
					LiveFlags.isOn(ClawSnipRules.BLUE_WATER_FLAG)
				)
			end
		end
	else
		seeThroughWater(WashView.closedUp())
	end
end

-- The close-up on a paw (WashView.closeUp), or back to the whole cat with nil, with the water to match.
local function closeUp(target: Vector3?, shot: CFrame?)
	WashView.closeUp(target, shot)
	clearView.low = false
	seeThroughWater(target ~= nil)
	ScrubController.lowWater()
end

-- The wash tub at SpaLayout.tubSpot, facing the spawn. Returns where the cat sits: the tub's CatSeat attachment.
local function buildTub(asset: Model, parent: Instance): CFrame
	local tub = asset:Clone() :: Model
	-- (tubLook) a tub of another material is still "the tub" to everything that finds it by name (Effects/TubLife)
	tub.Name = TUB_ASSET
	tubWater = {}
	clearView.tub = tub
	clearView.hidden = {}
	tub:PivotTo(SpaLayout.tubSpot()) -- the pivot is the base centre on the floor
	for _, part in partsOf(tub) do
		part.Anchored = true
	end
	-- Water and foam never catch a ray, so only the cat is scrubbed.
	for _, descendant in tub:GetDescendants() do
		if
			descendant:IsA("Model")
			and (
				string.match(descendant.Name, "_Water$") or string.match(descendant.Name, "_Foam$")
			)
		then
			local water = string.match(descendant.Name, "_Water$") ~= nil
			for _, part in partsOf(descendant) do
				part.CanQuery = false
				if water then
					table.insert(tubWater, part)
				end
			end
		end
	end
	tub.Parent = parent
	local seat = tub:FindFirstChild("CatSeat", true)
	if seat and seat:IsA("Attachment") then
		return (seat :: Attachment).WorldCFrame
	end
	return tub:GetPivot() * CFrame.new(0, SEAT_HEIGHT, 0)
end

-- Where bow button `index` sits, in the tub's frame (its front, -Z, faces the player, so +X is the player's left).
-- Above the tub in a row, or with the close-up wash view on (washView) in a column at the screen's left, beside the
-- cat and inside the shot: the row was off the top of the close-up (Sync-Agent's run on f01718c). The photo camera
-- stands on the other side.
local function bowSpot(index: number): CFrame
	-- the tighter wash scene cut the top bow off the left edge (Sync-Agent's run on 542efbc: BowPink at x -21 px)
	if LiveFlags.isOn(WASH_FLAG) and LiveFlags.isOn(SCENE_FLAG) then
		return CFrame.new(2.7, 3.3 - (index - 1) * 1.15, -1.5)
	end
	if LiveFlags.isOn(WASH_FLAG) then
		return CFrame.new(3.6, 4.1 - (index - 1) * 1.35, -1.5)
	end
	return CFrame.new((2 - index) * 2.2, 7, -1)
end

-- Three bow buttons (bowSpot) and a camera button beside the tub: placeholders for the bottom bar and the camera
-- stand in the first session plan.
local function buildButtons(parent: Instance): ({ BasePart }, BasePart)
	local tub = SpaLayout.tubSpot()
	local buttons = Instance.new("Model")
	buttons.Name = "PH_Buttons"
	local bowButtons: { BasePart } = {}
	local assets = ReplicatedStorage:WaitForChild("Assets", ASSET_WAIT_SECONDS)
	for index, bowId in SpaRules.BOWS do
		local found = if assets
			then assets:FindFirstChild(BOW_LOOK.prefix .. (string.gsub(bowId, "^Bow", "")))
			else nil
		local look: Model? = nil
		if found and found:IsA("Model") then
			local copy = (found :: Model):Clone() :: Model
			copy.Name = BOW_LOOK.name
			for _, piece in copy:GetDescendants() do
				if piece:IsA("BasePart") then
					local part = piece :: BasePart
					part.Anchored = true
					part.CanCollide = false
					part.CanQuery = false -- the slab takes the tap, so the button's BowId is read off it
					part.CanTouch = false
				elseif piece:IsA("Script") or piece:IsA("LocalScript") then
					piece:Destroy()
				end
			end
			look = copy
		end
		local button = makePart(
			bowId,
			if look then BOW_LOOK.hit else Vector3.new(1.6, 1.6, 0.4),
			BOW_COLORS[bowId] or BUTTON_COLOR,
			tub * bowSpot(index)
		)
		button:SetAttribute("BowId", bowId)
		if look then
			look.Parent = button
			placeBow(button, tub * bowSpot(index))
		end
		show(button, false)
		button.Parent = buttons
		table.insert(bowButtons, button)
	end
	local camera = makePart(
		"Camera",
		PLACEHOLDER_SIZE,
		-- pastel, not a black block (Derek's dev test); with the switch photoCamera on, the camera model shows instead
		Color3.fromRGB(255, 205, 222),
		tub * photoSpot() * CFrame.new(0, 2.5, 0)
	)
	show(camera, false)
	camera.Parent = buttons
	buttons.Parent = parent
	return bowButtons, camera
end

-- The cat's nested Models named `..._<kind>NN`, in number order.
local function collectPieces(model: Model, kind: string): { Piece }
	type Found = { order: number, model: Model }
	local found: { Found } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Model") then
			local order = ScrubRules.pieceNumber(descendant.Name, kind)
			if order then
				table.insert(found, { order = order, model = descendant :: Model })
			end
		end
	end
	table.sort(found, function(a: Found, b: Found): boolean
		return a.order < b.order
	end)
	local pieces: { Piece } = {}
	for _, entry in found do
		local box, size = entry.model:GetBoundingBox()
		table.insert(pieces, {
			model = entry.model,
			parts = partsOf(entry.model),
			position = box.Position,
			wide = math.max(size.X, size.Y, size.Z),
		})
	end
	return pieces
end

-- True when `part` sits inside one of the cat's eye Models, which keep their colour when the coat is wet.
local function inEye(part: Instance, root: Instance): boolean
	local node = part.Parent
	while node and node ~= root do
		if string.match(node.Name, "_Eye%d*$") then
			return true
		end
		node = node.Parent
	end
	return false
end

local function findHead(model: Model): BasePart?
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Model") and string.match(descendant.Name, "_Head$") then
			return (descendant :: Model).PrimaryPart
		end
	end
	return nil
end

local function hasAsset(name: string): boolean
	local assets = ReplicatedStorage:WaitForChild("Assets", ASSET_WAIT_SECONDS)
	return assets ~= nil and assets:FindFirstChild(name) ~= nil
end

local function findAsset(name: string): Model?
	local assets = ReplicatedStorage:WaitForChild("Assets", ASSET_WAIT_SECONDS)
	local asset = if assets then assets:FindFirstChild(name) else nil
	if asset and asset:IsA("Model") then
		return asset :: Model
	end
	if not warnedMissing[name] then
		warnedMissing[name] = true
		warn(`ScrubController: ReplicatedStorage.Assets.{name} is missing`)
	end
	return nil
end

-- A fresh copy of the dirty cat, sitting on `seat` (which faces the spawn). With a dirt level (switch dirtLevels) the
-- mud and tangle pieces above that level are taken off first, so a less dirty cat has less to scrub and brush.
local function buildCat(asset: Model, parent: Instance, seat: CFrame, dirt: number?): Cat
	local model = asset:Clone() :: Model
	if dirt then
		for _, piece in model:GetDescendants() do
			if piece:IsA("Model") and not DirtRules.keeps(DirtRules.pieceLevel(piece), dirt) then
				piece:Destroy()
			end
		end
		model:SetAttribute(DirtRules.ATTRIBUTE, dirt)
	end
	model:ScaleTo(CAT_SCALE)
	model:PivotTo(seat) -- the pivot is the base centre
	-- A part that ships hidden (the long claws, #100, and anything added later) stays as shipped: it never
	-- catches the sponge and is not coat, until code that owns it shows it.
	local shippedHidden: { [BasePart]: boolean } = {}
	for _, part in partsOf(model) do
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		if part.Transparency >= 1 then
			shippedHidden[part] = true
			part.CanQuery = false
		else
			part.CanQuery = true
		end
	end

	local mud = collectPieces(model, "Mud")
	-- Blobs past the cap are removed, so every blob on the cat can be scrubbed.
	while #mud > ScrubRules.MAX_PATCHES do
		local extra = table.remove(mud) :: Piece
		extra.model:Destroy()
	end
	local tangles = collectPieces(model, "Tangle")
	local fluff = collectPieces(model, "Fluff")
	for _, piece in fluff do
		for _, part in piece.parts do
			part.CanQuery = false
			part.Transparency = 1
		end
	end

	-- The long claws ship hidden; they are grouped by the front paw (leg Model) they ride on.
	local paws: { Paw } = {}
	local pawOf: { [Model]: Paw } = {}
	for _, claw in collectPieces(model, "Claw") do
		local leg = claw.model.Parent
		if leg and leg:IsA("Model") then
			local paw = pawOf[leg :: Model]
			if paw == nil then
				paw = {
					leg = leg :: Model,
					claws = {},
					sizes = {},
					clipped = false,
					snipped = {},
					dots = {},
					glow = {},
				}
				pawOf[leg :: Model] = paw
				table.insert(paws, paw)
			end
			table.insert(paw.claws, claw)
			for _, part in claw.parts do
				paw.sizes[part] = part.Size
			end
		end
	end

	local pieceParts: { [BasePart]: boolean } = {}
	for _, list in { mud, tangles, fluff } do
		for _, piece in list do
			for _, part in piece.parts do
				pieceParts[part] = true
			end
		end
	end
	local coat: { [BasePart]: Color3 } = {}
	for _, part in partsOf(model) do
		if not pieceParts[part] and not shippedHidden[part] and not inEye(part, model) then
			coat[part] = part.Color
		end
	end

	-- Placeholder bow on top of the head, shown once the player picks one.
	local head = findHead(model)
	local bowSize = BOW_SIZE * CAT_SCALE
	local bowCFrame = if head
		then head.CFrame * CFrame.new(0, (head.Size.Y + bowSize.Y) / 2, 0)
		else model:GetPivot() * CFrame.new(0, 2 * CAT_SCALE, 0)
	local bow = makePart("PH_Bow", bowSize, BUTTON_COLOR, bowCFrame)
	show(bow, false)
	bow.Parent = model

	local rawDarken = model:GetAttribute("WetDarken")
	local wetDarken = if type(rawDarken) == "number"
		then math.clamp(rawDarken, 0, 1)
		else WET_DARKEN
	model.Parent = parent
	-- Effects/BrushShine owns the coat's colours from here: the wet look, its gradual way back to dry under the
	-- brush, and the shine (Motion-FX's #372, Derek's dev test). Switch wetShade (issue 2489): a light coat darkens
	-- less, so a clean white cat never looks tan or darker than when muddy.
	BrushShine.track(model, coat, wetDarken, LiveFlags.isOn("wetShade"))
	return {
		model = model,
		mud = mud,
		tangles = tangles,
		fluff = fluff,
		paws = paws,
		coat = coat,
		wetDarken = wetDarken,
		bow = bow,
		head = head,
	}
end

-- A cleared piece stops catching the sponge at once and fades out over PIECE_FADE.
local function hidePiece(piece: Piece)
	for _, part in piece.parts do
		part.CanQuery = false
		TweenService:Create(part, PIECE_FADE, { Transparency = 1 }):Play()
	end
end

-- Fades a piece in: a tangle put back (the server was behind) catches rays again, fur puffs never do. The new
-- tween replaces a fade still running.
local function showPiece(piece: Piece, catchRays: boolean)
	for _, part in piece.parts do
		part.CanQuery = catchRays
		TweenService:Create(part, PIECE_FADE, { Transparency = 0 }):Play()
	end
end

-- The fur puffs stay hidden now (Derek 2026-11-24: "the brush the fur makes random circle bubbles of furr appear
-- on the side of their models no need for that"): a fluffed cat shows by its dry coat and the sparkle instead.
local function hideFluff(cat: Cat)
	for _, piece in cat.fluff do
		hidePiece(piece)
	end
end

-- How wet the coat looks: 1 just scrubbed (darkened by the cat's WetDarken), 0 dry. Each brush stroke dries a share
-- of it, so the colour comes back gradually (BrushShine).
local function setWet(cat: Cat, amount: number)
	BrushShine.setWet(cat.model, math.clamp(amount, 0, 1))
end

-- (switch dirtSteps, issue 3804) Does this cat's dirt level give it the dry? Always with the switch off or no level.
local function driesForDirt(v: Visit): boolean
	local cat = v.cat
	local level = if cat then cat.model:GetAttribute(DirtRules.ATTRIBUTE) else nil
	local rules = require(Shared:WaitForChild("DirtStepRules"))
	return rules.dries(level, LiveFlags.isOn(rules.FLAG))
end

-- (switch drySlow, issue 3495) Is this wash's dry the player's slow dry (DryStepRules): drySlow and dryHold with the
-- hand dryer, no built Blow Dryer station and not the opening's kitten. The brush then leaves the coat damp.
local function slowDry(v: Visit): boolean
	local rules = require(Shared:WaitForChild("DryStepRules"))
	if not (LiveFlags.isOn(rules.SLOW_FLAG) and LiveFlags.isOn(rules.HOLD_FLAG)) then
		return false
	end
	local station = LiveFlags.isOn(DRY_FLAG) and SpaLayout.station("Dryer") ~= nil
	return rules.hand(station, LiveFlags.isOn(rules.FLAG), v.mascot) and driesForDirt(v)
end

-- The wet share left after `strokes` of this cat's brush strokes (drySlow: down to DryStepRules.DAMP, not 0).
local function wetAfter(v: Visit, strokes: number): number
	return require(Shared:WaitForChild("DryStepRules")).brushWet(
		strokes,
		v.brushStrokes,
		slowDry(v)
	)
end

-- The ray under the pointer: the touch or mouse position, or the middle of the screen for a gamepad.
local function pointerRay(input: InputObject): Ray?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local kind = input.UserInputType
	if
		kind == Enum.UserInputType.Touch
		or kind == Enum.UserInputType.MouseButton1
		or kind == Enum.UserInputType.MouseMovement
	then
		return camera:ScreenPointToRay(input.Position.X, input.Position.Y)
	end
	local hand = ScrubController.pad.point()
	if hand then
		return camera:ScreenPointToRay(hand.X, hand.Y) -- (padWash) the gamepad's wash hand
	end
	local size = camera.ViewportSize
	return camera:ViewportPointToRay(size.X / 2, size.Y / 2)
end

local function cast(ray: Ray, params: RaycastParams): RaycastResult?
	return Workspace:Raycast(ray.Origin, ray.Direction * 200, params)
end

local function holdCamera(hold: boolean)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	if hold and savedCameraType == nil then
		-- A finger dragging on the world spins the default camera; hold it still while the finger is on the cat.
		savedCameraType = camera.CameraType
		camera.CameraType = Enum.CameraType.Scriptable
	elseif not hold and savedCameraType ~= nil then
		camera.CameraType = savedCameraType :: Enum.CameraType
		savedCameraType = nil
	end
end

-- On a phone the default thumbstick also reads a finger that lands in its corner, so a scrub that starts near the
-- lower left would walk the player away from the tub (issue #149). While a finger scrubs, the default controls
-- are paused; they come back when it lifts. Needs the scrubFeel switch, and does nothing when the game has no
-- default PlayerModule.
local function holdControls(hold: boolean)
	-- ControlHold owns the state, so a reset (which clears every reason) leaves nothing stale here
	if hold == ControlHold.holds("scrub") or (hold and not LiveFlags.isOn(FEEL_FLAG)) then
		return
	end
	ControlHold.set("scrub", hold)
end

-- The press left the cat or lifted: a scrub stroke ends (ScrubStop) and brush travel starts over.
local function endStroke()
	local v = visit
	local cat = if v then v.cat else nil
	if stroking and v and cat and v.stage == "dirty" then
		Moments.ScrubStop:Fire(cat.model, lastHit or cat.model:GetPivot().Position)
	end
	if v then
		v.strokeTravel = 0
	end
	ScrubController.final.swipe = 0 -- (washFinal) the next swipe counts its own stroke
	stroking = false
	lastHit = nil
	rinseHold = nil
end

-- The press on the cat is let go as if the finger lifted: the next touch is a new press.
local function dropPress()
	BowDrag.cancel() -- (bowDrag) a held bow goes home
	if activeInput ~= nil then
		ScrubController.pointerMoved:Fire(nil, nil, nil)
	end
	activeInput = nil
	ScrubController.final.clawPress = nil
	ToolOnCat.hide()
	local v = visit
	if v then
		v.hold = nil
		v.offAt = nil
	end
	endStroke()
	holdCamera(false)
	holdControls(false)
end

local function reveal(v: Visit, cat: Cat)
	for _, index in ScrubRules.reveal(v.scrub) do
		hidePiece(cat.mud[index])
	end
	setWet(cat, 1)
	endStroke()
	if LiveFlags.isOn(WashMeter.FLAG) then
		shakeOff(v, cat, "scrub") -- the last of the mud flies off; the brush waits for the shake
	end
	setStage(v, "clean")
	ScrubController.lowWater() -- (scrubReach) the water is solid again
	Moments.CatClean:Fire(cat.model)
	report("ReportScrubbed", v)
	if v.brushLast and #v.later > 0 then
		-- (stepOrder) the bath and the claws come now, before the brush; after the shake when there is one.
		-- laterFirst is nextLater, which is written further down this file.
		local go = (ScrubController :: any).laterFirst :: (Visit, Cat) -> ()
		if LiveFlags.isOn(WashMeter.FLAG) then
			task.delay(ScrubController.shakeLock(), function()
				if visit == v and v.cat == cat and v.stage == "clean" and v.step == nil then
					go(v, cat)
				end
			end)
		else
			go(v, cat)
		end
	end
end

local function ownsTool(id: string): boolean
	return Players.LocalPlayer:GetAttribute(ToolRules.ATTRIBUTE_PREFIX .. id) == true
end

-- An owned tool shows as its own model on the cat only while the Tools board is on (switch toolOnCat).
local function ownsUpgrade(id: string): boolean
	return LiveFlags.isOn(TOOLS_FLAG) and ownsTool(id)
end

-- (starterSlow) Bubble Soap brings the scrub, the lather and the turns back to today's pace. A field, not a local:
-- turnSide is written above ownsUpgrade, and this file is near Luau's 200 locals.
-- (switch spongePassSoap, issue 2955) the Golden Sponge pass is the best sponge there is, so it lifts the slow
-- scrub, lather and turns as Bubble Soap does.
function ScrubController.ownsSoap(): boolean
	if LiveFlags.isOn("spongePassSoap") then
		local Passes = require(Shared:WaitForChild("Passes")) -- here, not at the top: this file is near 200 locals
		if Players.LocalPlayer:GetAttribute(Passes.ATTRIBUTE_PREFIX .. "GoldenSponge") == true then
			return true
		end
	end
	return ownsUpgrade(WashPace.SOAP)
end

-- How far the sponge reaches: wider with Bubble Soap. The server sets the owned-tool attributes. The Golden Sponge
-- pass (issue 518; the server sets Pass_GoldenSponge only while the switch passes is on) is the best sponge there is.
-- (switch dayEvents, issue 1576) Quick Wash Day: how many times as quick every hand wash step goes today, 1 on any
-- other day. DayService keeps the running event in ReplicatedStorage's DayRules.ATTRIBUTE. A field, not a local:
-- this file is near Luau's 200 locals.
-- (switch spaSupplies, issue 1615) A Speedy Soap on this wash multiplies it: the server sets the Player attribute
-- SupplyRules.SPEED_ATTRIBUTE from the tub until the wash pays, and SupplyRules.hand trusts no more than its 30%.
-- (switch toolLevels, issue 2915) How many times as quick the rinse ("rinseTimes"), the claw clip ("clawTimes") or the
-- blow dry ("dryTimes", switch dryerLevels, issue 4729) goes with the Shower, Nail Clipper or Blow Dryer the server
-- says the player owns; 1 without one or with the Tools board off. A
-- field, not a local: this file is near Luau's 200 locals.
function ScrubController.toolTimes(field: "rinseTimes" | "clawTimes" | "dryTimes"): number
	if not LiveFlags.isOn(TOOLS_FLAG) then
		return 1
	end
	return ToolRules.times(field, ownsTool, LiveFlags.isOn)
end

function ScrubController.dayHand(): number
	local DayRules = require(Shared:WaitForChild("DayRules"))
	local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
	return DayRules.handTimes(ReplicatedStorage:GetAttribute(DayRules.ATTRIBUTE))
		* SupplyRules.hand(Players.LocalPlayer:GetAttribute(SupplyRules.SPEED_ATTRIBUTE))
end

-- (washThorough, issue 5160) The Sponge's level, 1 to 3; the Golden Sponge pass is the best there is.
function ScrubController.spongeLevel(): number
	local Passes = require(Shared:WaitForChild("Passes"))
	if Players.LocalPlayer:GetAttribute(Passes.ATTRIBUTE_PREFIX .. "GoldenSponge") == true then
		return ToolRules.MAX_LEVEL
	end
	return if LiveFlags.isOn(TOOLS_FLAG)
		then ToolRules.level("Sponge", ownsTool, LiveFlags.isOn)
		else 1
end

local function spongeRadius(): number
	local Passes = require(Shared:WaitForChild("Passes")) -- here, not at the top: this file is near Luau's 200 locals
	local radius = if Players.LocalPlayer:GetAttribute(Passes.ATTRIBUTE_PREFIX .. "GoldenSponge")
			== true
		then ToolRules.spongeRadius(ScrubRules.SPONGE_RADIUS, function()
			return true
		end, LiveFlags.isOn)
		elseif not LiveFlags.isOn(TOOLS_FLAG) then ScrubRules.SPONGE_RADIUS
		else ToolRules.spongeRadius(ScrubRules.SPONGE_RADIUS, ownsTool, LiveFlags.isOn)
	-- (scrubFair, issue 3145) the starter sponge reaches a little further, so a child's circles near the mud count
	local Fair = require(Shared:WaitForChild("ScrubFairRules"))
	return Fair.reach(radius, LiveFlags.isOn(Fair.FLAG))
end

-- (faceFront, issue 4695) Where the player looks at the cat from while he is washed: the close-up's own shot, though the
-- camera may still be gliding into it. The clean side look ran during the glide, from wherever the player had walked up:
-- a lightly dirty cat has no mud on his back or left side, so he turned for that view and then sat some 45 degrees off
-- the shot until he was scrubbed. Nil while the shot is still on its way up: no look yet. With no close-up held, or the
-- switch off, the camera itself.
function ScrubController.eye(camera: Camera): Vector3?
	if
		not LiveFlags.isOn(require(Shared:WaitForChild("FaceFrontRules")).FLAG)
		or not WashView.holds(WASH_REASON)
	then
		return camera.CFrame.Position
	end
	local shot = WashView.shot()
	return if shot then shot.Position else nil
end

-- (mudSight, issue 1828) The mud patches of `cat` (by index) that a press from the camera cannot reach: a ray from the
-- camera to the patch hits the cat further from it than the sponge reaches (ScrubRules.canSee). Looked at again
-- every ScrubRules.SIGHT_EVERY and after a turn, never while he turns. Nil with the switch off. A field, not a local:
-- this file is near Luau's 200 locals.
function ScrubController.sight(v: Visit, cat: Cat): { [number]: boolean }?
	local camera = Workspace.CurrentCamera
	if not LiveFlags.isOn(ScrubRules.SIGHT_FLAG) or camera == nil then
		return nil
	end
	local sight = v.sight
	if sight.cat ~= cat then
		sight.cat, sight.at, sight.turnAt = cat, -math.huge, -math.huge
		sight.stall = ScrubRules.newStall()
		table.clear(sight.blocked)
	end
	local now = os.clock()
	if turningCat ~= nil or now - sight.at < ScrubRules.SIGHT_EVERY then
		return sight.blocked
	end
	sight.at = now
	table.clear(sight.blocked)
	local from = ScrubController.eye(camera) or camera.CFrame.Position
	local radius = spongeRadius()
	local Spot = require(Shared:WaitForChild("ScrubSpotRules"))
	if LiveFlags.isOn(Spot.FLAG) then
		-- (scrubSpot, issue 3347) a press rubs a patch only from this near it, so only that near is in sight
		radius = Spot.margin(radius) / ScrubRules.SIGHT_SHARE
	end
	local baseY = if LiveFlags.isOn(ScrubRules.REACH_FLAG)
		then cat.model:GetPivot().Position.Y
		else nil
	for index, piece in cat.mud do
		if not v.scrub.cleared[index] then
			local result = Workspace:Raycast(from, (piece.position - from) * 2, v.catParams)
			local onPatch = result ~= nil and result.Instance:IsDescendantOf(piece.model)
			if
				not ScrubRules.canSee(
					piece.position,
					if result then result.Position else nil,
					onPatch,
					radius,
					baseY
				)
			then
				sight.blocked[index] = true
			end
		end
	end
	return sight.blocked
end

-- (mudSight) The mud left on `cat` as the turn rules take it: each patch's position from his centre, whether it has
-- been rubbed at all, and whether it is out of the camera's reach (nil with the switch off).
function ScrubController.mudLeft(v: Visit, cat: Cat): ({ Vector3 }, { boolean }, { boolean }?)
	local centre = cat.model:GetPivot().Position
	local out = ScrubController.sight(v, cat)
	local offsets: { Vector3 } = {}
	local started: { boolean } = {}
	local blocked: { boolean }? = if out then {} else nil
	for index, piece in cat.mud do
		if not v.scrub.cleared[index] then
			table.insert(offsets, piece.position - centre)
			table.insert(started, (v.scrub.rub[index] or 0) > 0)
			if blocked and out then
				table.insert(blocked, out[index] == true)
			end
		end
	end
	return offsets, started, blocked
end

-- (mudSight) True when a turn made for mud may run now: the switch off (as before), or SIGHT_GAP since his last turn.
function ScrubController.mayTurn(v: Visit): boolean
	return not LiveFlags.isOn(ScrubRules.SIGHT_FLAG)
		or os.clock() - v.sight.turnAt >= ScrubRules.SIGHT_GAP
end

-- (switch turnSure, issue 4019; Derek 2026-12-22: "sometimes zero dirt left on front but is on back but doesnt
-- turn") What the clean side look keeps for the cat in the scrub: when each mud patch (by index) was last rubbed,
-- the patches he showed that were not rubbed, when mud was last rubbed at all, and TurnSureRules' counts of turns
-- with no mud rubbed. Fields, with the require inside: this file is near Luau's 200 locals. With the switch off
-- nothing here runs past the switch's own check.
ScrubController.sureKeep = {
	cat = nil :: Cat?,
	rubAt = {} :: { [number]: number },
	passed = {} :: { [number]: boolean },
	workAt = -math.huge,
	counts = { misses = 0, idles = 0 },
}

function ScrubController.sureOn(): boolean
	return LiveFlags.isOn(require(Shared:WaitForChild("TurnSureRules")).FLAG)
end

-- (turnSure) The keep for `cat`, started again for a new cat.
function ScrubController.sureOf(cat: Cat)
	local keep = ScrubController.sureKeep
	if keep.cat ~= cat then
		keep.cat = cat
		table.clear(keep.rubAt)
		table.clear(keep.passed)
		keep.workAt = os.clock()
		keep.counts.misses, keep.counts.idles = 0, 0
	end
	return keep
end

-- (turnSure) The sponge rubbed mud patch `index` of `cat` just now: the patch holds him, and the counts start again.
function ScrubController.sureRub(cat: Cat, index: number)
	local keep = ScrubController.sureOf(cat)
	local now = os.clock()
	keep.rubAt[index] = now
	keep.workAt = now
	keep.counts.misses, keep.counts.idles = 0, 0
end

-- (turnSure) One clean side look (TurnSureRules.look): he turns to show mud on another side once no mud the player
-- can see holds him or the mud in view is left alone, and drops the rest once no side shows mud to get at.
function ScrubController.sureLook(v: Visit, cat: Cat, eye: Vector3)
	local Sure = require(Shared:WaitForChild("TurnSureRules"))
	local keep = ScrubController.sureOf(cat)
	local now = os.clock()
	local pivot = cat.model:GetPivot().Position
	local out = ScrubController.sight(v, cat)
	local patches: { Sure.Patch } = {}
	local indexes: { number } = {}
	for index, piece in cat.mud do
		if not v.scrub.cleared[index] then
			local part = piece.parts[1]
			local rubAt = keep.rubAt[index]
			table.insert(patches, {
				offset = piece.position - pivot,
				blocked = out ~= nil and out[index] == true,
				low = ScrubRules.isLow(piece.position, pivot.Y),
				-- (scrubWear) a rubbed patch fades; the first part stands for the patch
				look = if part and part.Parent then part.Transparency else 0,
				rubbed = if rubAt then now - rubAt else math.huge,
				passed = keep.passed[index] == true,
			})
			table.insert(indexes, index)
		end
	end
	local what, yaw, view = Sure.look(
		patches,
		eye - pivot,
		keep.counts,
		now - math.max(keep.workAt, v.sight.turnAt),
		-- mud left alone turns him only once a patch is off, and never while the player has stepped out
		v.scrub.clearedCount > 0 and not v.steppedOut
	)
	if what == "pop" then
		reveal(v, cat)
	elseif what == "turn" and yaw ~= nil then
		-- the mud on the camera's side that was not rubbed in this view is passed: it will not pull him back
		local sinceTurn = now - v.sight.turnAt
		for at, index in indexes do
			if Sure.passes(view.cone[at], patches[at].rubbed, sinceTurn) then
				keep.passed[index] = true
			end
		end
		turnBy(v, cat, yaw)
	end
end

-- (mudSight, issue 1828) The backstop, after a pointer step on the cat that did not end the scrub: rubbing that
-- reaches no mud adds up (ScrubRules.stall). At each stall he turns a quarter when no mud is in sight; after
-- ScrubRules.STALL_POPS of them with no patch cleared the rest of the mud comes off, as it does at the reveal. So a
-- scrub can never stick on mud the player cannot get to.
function ScrubController.stalled(
	v: Visit,
	cat: Cat,
	travel: number,
	reached: boolean,
	cleared: boolean
)
	if
		not LiveFlags.isOn(ScrubRules.SIGHT_FLAG)
		or v.stage ~= "dirty"
		or v.scrub.revealed
		or v.shaking ~= nil
	then
		return
	end
	local offsets, _, blocked = ScrubController.mudLeft(v, cat)
	local what = ScrubRules.stall(v.sight.stall, travel, reached, cleared)
	if what == "pop" and ScrubController.thorough(v) then
		-- (washThorough, issue 5160) rubbing clean fur took all the mud off at once: now the patch nearest the camera
		-- goes, so it still can never stick but a jiggle on one spot is the slow way round
		local eye = Workspace.CurrentCamera
		local from = if eye then eye.CFrame.Position else cat.model:GetPivot().Position
		local best: number? = nil
		local gap = math.huge
		for index, piece in cat.mud do
			local d = (piece.position - from).Magnitude
			if v.scrub.cleared[index] == false and d < gap then
				best, gap = index, d
			end
		end
		if best and ScrubRules.clear(v.scrub, best) then
			hidePiece(cat.mud[best])
			Moments.MudPatchCleared:Fire(
				cat.model,
				cat.mud[best].position,
				ScrubRules.patchesLeft(v.scrub)
			)
		end
		if WashMeter.full(v.scrub.clearedCount, v.scrub.total, ScrubController.scrubShare(v)) then
			reveal(v, cat)
		else
			syncMeter(v)
			ScrubController.lowWater()
		end
	elseif what == "pop" then
		reveal(v, cat)
	elseif what == "turn" and turningCat == nil then
		local camera = Workspace.CurrentCamera
		local centre = cat.model:GetPivot().Position
		if camera and ScrubRules.sideClean(offsets, camera.CFrame.Position - centre, blocked) then
			turnBy(v, cat, ScrubRules.QUARTER_TURN)
		end
	end
end

-- (scrubSpot, issue 3347; Derek 2026-12-16: "they have to scrub the section") Whether the sponge at `point` is on
-- mud `piece`: on one of its own parts or within `margin` of one. `lift` (scrubReach) is how far over a low patch
-- the sponge also reaches it from: paw mud under the water is rubbed from the leg just over it. A field, not a
-- local: this file is near Luau's 200 locals.
function ScrubController.onSpot(
	piece: Piece,
	point: Vector3,
	margin: number,
	lift: Vector3?
): boolean
	local Spot = require(Shared:WaitForChild("ScrubSpotRules"))
	local gaps: { number } = {}
	for _, part in piece.parts do
		-- (scrubWear) a rubbed part has shrunk; its full size is the patch
		local kept = part:GetAttribute(ScrubRules.WEAR_SIZE_ATTRIBUTE)
		local size: Vector3 = if typeof(kept) == "Vector3" then kept else part.Size
		table.insert(gaps, Spot.gap(part.CFrame:PointToObjectSpace(point), size))
		if lift then
			table.insert(gaps, Spot.gap(part.CFrame:PointToObjectSpace(point - lift), size))
		end
	end
	return Spot.onPatch(gaps, margin)
end

-- Rubs every mud piece within the sponge's reach of `point`, and the piece the sponge is touching (`hit`), so a
-- big or deep blob is never out of reach just because its middle is. (scrubSpot) Only the pieces the sponge is on.
local function rubAt(v: Visit, cat: Cat, point: Vector3, travel: number, hit: Instance?)
	local Fair = require(Shared:WaitForChild("ScrubFairRules"))
	local fair = LiveFlags.isOn(Fair.FLAG)
	if turningCat == cat.model then
		ScrubController.note("turning")
		if fair then
			-- (scrubFair, issue 3145) the rubbing while he turns is kept for the first rub after the turn
			v.fairBank = Fair.bank(v.fairBank, travel)
		end
		return
	end
	if fair and v.fairBank > 0 then
		travel += v.fairBank
		v.fairBank = 0
	end
	local radius = spongeRadius()
	local reached = false
	local clearedAny = false -- (mudSight) for the backstop
	-- (switch petPerks) a pet's quick hands: less rubbing clears a patch (the server sets HandSpeed, capped)
	local toClear = Fair.toClear(
		if LiveFlags.isOn(FEEL_FLAG)
			-- 3.6, or 2 with the switch washPace (issue 865); (starterSlow) 2.6 until Bubble Soap is owned
			then WashPace.hand(LiveFlags.isOn, v.slow, ScrubController.ownsSoap()).rubToClear
			else ScrubRules.RUB_TO_CLEAR,
		LiveFlags.isOn(ScrubRules.GRIT_FLAG), -- (scrubGrit, issue 2600) mud takes real scrubbing
		radius,
		fair -- (scrubFair, issue 3145) every honest rub counts, never one swipe a patch
	)
		/ (
			PerkRules.hand(Players.LocalPlayer:GetAttribute(PerkRules.SPEED_ATTRIBUTE))
			* ScrubController.dayHand()
		)
	-- (scrubReach, issue 1606) paw mud at the water line is also reached from the leg just over the water
	local reach = LiveFlags.isOn(ScrubRules.REACH_FLAG)
	local baseY = cat.model:GetPivot().Position.Y
	-- (scrubSpot, issue 3347) a rub counts for the patch under the sponge, not for every patch within its reach
	local Spot = require(Shared:WaitForChild("ScrubSpotRules"))
	local spot = LiveFlags.isOn(Spot.FLAG)
	local margin = Spot.margin(radius)
	local allNeed = toClear
	-- (firstLoud, issue 3684) Suds' mud takes a third of the rubbing, so the first scrub lands at once
	local Loud = require(Shared:WaitForChild("FirstLoudRules"))
	local loud = LiveFlags.isOn(Loud.FLAG)
	toClear = Loud.scrubNeed(toClear, loud, v.mascot)
	-- (washThorough, issue 5160) a patch takes longer, less so with each level of the Sponge
	local Thorough = ScrubController.thorough(v)
	local longer = if Thorough
		then Thorough.timesOf(Thorough.SCRUB_TIMES, ScrubController.spongeLevel())
		else 1
	local sure = ScrubController.sureOn() -- (turnSure, issue 4019) the clean side look hears of every rub on mud
	for index, piece in cat.mud do
		local touched = hit ~= nil and hit:IsDescendantOf(piece.model)
		local near: boolean
		if v.scrub.cleared[index] then
			near = false
		elseif touched then
			near = true
		elseif spot then
			near = ScrubController.onSpot(
				piece,
				point,
				margin,
				if reach and ScrubRules.isLow(piece.position, baseY)
					then ScrubRules.reachPoint(piece.position, baseY) - piece.position
					else nil
			)
		elseif reach then
			near = ScrubRules.reaches(piece.position, point, radius, baseY)
		else
			near = (piece.position - point).Magnitude <= radius
		end
		if near then
			toClear = Loud.scrubNeed(
				Spot.toClear(allNeed, radius, piece.wide or 0, spot),
				loud,
				v.mascot
			) * longer
			if not reportedScrub then
				-- The funnel's first_scrub: only the client sees the first rub. Once a session; the server keeps it
				-- once per save.
				reportedScrub = true
				Remotes.event("ReportStep"):FireServer("first_scrub")
			end
			reached = true
			if sure then
				ScrubController.sureRub(cat, index) -- (turnSure) he never turns away from a patch under the sponge
			end
			if ScrubRules.rub(v.scrub, index, travel, toClear) then
				clearedAny = true
				hidePiece(piece)
				Moments.MudPatchCleared:Fire(
					cat.model,
					piece.position,
					ScrubRules.patchesLeft(v.scrub)
				)
			elseif LiveFlags.isOn(ScrubRules.WEAR_FLAG) then
				-- (scrubWear, issue 1691) a patch part rubbed fades and shrinks by its share, so every pass shows
				local look = ScrubRules.wear(v.scrub, index, toClear)
				local small = ScrubRules.wearSize(v.scrub, index, toClear)
				for _, part in piece.parts do
					if part.Transparency < look then
						part.Transparency = look
					end
					-- its full size is kept on the part, so each pass shrinks from that and never from a shrunk one
					local kept = part:GetAttribute(ScrubRules.WEAR_SIZE_ATTRIBUTE)
					local full: Vector3 = if typeof(kept) == "Vector3" then kept else part.Size
					if kept == nil then
						part:SetAttribute(ScrubRules.WEAR_SIZE_ATTRIBUTE, full)
					end
					part.Size = full * small
				end
			end
		end
	end
	if reached then
		ScrubController.note("rub")
		ScrubController.note("studs", math.min(travel, ScrubRules.MAX_RUB_PER_STEP))
	else
		ScrubController.note("miss")
	end
	if
		if LiveFlags.isOn(WashMeter.FLAG)
			then not v.scrub.revealed and WashMeter.full(
				v.scrub.clearedCount,
				v.scrub.total,
				ScrubController.scrubShare(v)
			)
			else ScrubRules.shouldReveal(v.scrub)
	then
		reveal(v, cat)
	else
		syncMeter(v)
		ScrubController.lowWater()
		ScrubController.stalled(v, cat, travel, reached, clearedAny)
	end
end

-- The later step under way, or none; the HUD hears it as a stage of its own.
local function setStep(v: Visit, step: string?)
	v.step = step
	if step ~= "claws" then
		-- (clawSnip) any other step, or none, is never seen through a paw's close-up, whatever left it held (Sync on
		-- #1319: the switch turned off mid-step kept the close-up into "Drag the bow", so the wash could not go on)
		closeUp(nil)
	end
	ScrubController.brushCue(v) -- (brushParts with stepOrder) the brush can start as the last later step ends
	ScrubController.stageChanged:Fire(hudStage(v))
	syncMeter(v)
end

local function nextPaw(cat: Cat): Paw?
	for _, paw in cat.paws do
		if not paw.clipped then
			return paw
		end
	end
	return nil
end

-- Outlines the paw to press next (Design-Agent), or nothing.
local function ringPaw(v: Visit, paw: Paw?)
	local ring = v.ring
	if paw == nil or LiveFlags.isOn("calmTips") then
		if ring then
			ring.Enabled = false
		end
		return
	end
	if ring == nil then
		local made = Instance.new("Highlight")
		made.Name = "PH_PawRing"
		made.FillTransparency = 1
		made.OutlineColor = RING_COLOR
		made.DepthMode = Enum.HighlightDepthMode.Occluded
		made.Parent = v.folder
		require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Hints")).mark(made) -- (hintsToggle) off with Hints off
		v.ring = made
		ring = made
	end
	local r = ring :: Highlight
	r.Adornee = paw.leg
	r.Enabled = true
end

-- Long claws show on a cat that will take the Pawdicure; clipped or not needed, they stay hidden. Never in the way
-- of a ray: the paw itself is what the player holds.
local function showClaws(cat: Cat, long: boolean)
	for _, paw in cat.paws do
		paw.clipped = not long
		paw.snipped = {}
		for _, dot in paw.dots do
			dot:Destroy()
		end
		paw.dots = {}
		for _, marks in paw.glow do
			for _, mark in marks do
				mark:Destroy()
			end
		end
		paw.glow = {}
		for _, claw in paw.claws do
			for _, part in claw.parts do
				part.Size = paw.sizes[part] or part.Size
				part.CanQuery = false
				part.Transparency = if long then 0 else 1
			end
		end
	end
end

-- (switch clawSnip, issue 1262) Design-Agent's claw step: the camera moves in on the paw, each claw still long shows a
-- pulsing yellow dot, a tap on a claw snips it at once, a miss wobbles the nearest dot, the right trigger snips the
-- claw nearest the middle of the screen, and the camera eases to the next paw once one is done.
local DOT_COLOR = Color3.fromHex("FFD84D")
local DOT_PULSE = TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local DOT_WOBBLE = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 2, true)
local DOT_PX = 22

local function snipOn(): boolean
	return LiveFlags.isOn(ClawSnipRules.FLAG)
end

-- (clawClear) Takes the glow off claw `index` of `paw`, or off every claw of it with no index.
local function dropGlow(paw: Paw, index: number?)
	for key, marks in paw.glow do
		if index == nil or key == index then
			for _, mark in marks do
				mark:Destroy()
			end
			paw.glow[key] = nil
		end
	end
end

-- (clawSnip) Takes every paw's dot away, and (clawClear) its claws' glow; claws already tapped short stay short.
local function clearDots(cat: Cat)
	for _, paw in cat.paws do
		for _, dot in paw.dots do
			dot:Destroy()
		end
		paw.dots = {}
		dropGlow(paw, nil)
	end
end

-- The tip of a claw in the world: the middle of its parts' box.
local function clawTip(claw: Piece): Vector3
	return (claw.model:GetBoundingBox()).Position
end

-- (switch clipStay, issue 3325) Does the clipper stay in view by the next claw: the claw step as taps, switch on.
function ScrubController.clipStays(v: Visit?): boolean
	return v ~= nil
		and v.step == "claws"
		and snipOn()
		and LiveFlags.isOn(require(Shared:WaitForChild("ClipStayRules")).FLAG)
end

-- (clipStay) The clipper rests just under the next claw to clip (the first long claw of the first paw still to do,
-- the one the glow marks), or goes when none is left. Called as the step starts and after each snip's bite.
ScrubController.clipKept = { lookedAt = 0, biteUntil = 0 }
function ScrubController.clipRest(v: Visit, cat: Cat)
	if
		visit ~= v
		or v.cat ~= cat
		or not ScrubController.clipStays(v)
		or v.shaking
		or ScrubController.picking(v) ~= nil -- (pickTool) the clipper still waits on the table
		or os.clock() < ScrubController.clipKept.biteUntil - 0.02 -- a snip's bite is still on its claw
	then
		return
	end
	local camera = Workspace.CurrentCamera
	for _, paw in cat.paws do
		if paw.clipped then
			continue
		end
		for index, claw in paw.claws do
			if not paw.snipped[index] then
				local tip = clawTip(claw)
				ToolOnCat.clip(
					ToolOnCat.modelFor(v.stage, "claws", ownsUpgrade),
					if camera then ClawSnipRules.held(tip, camera.CFrame.Position) else tip,
					false
				)
				return
			end
		end
	end
end

-- (clipStay) Looked at from the Heartbeat, four times a second: the clipper is put back under the next claw, so it
-- returns after anything took it away (a hover over a button, the tool picked off the table) and stays flat to the
-- camera when the close-up moves.
function ScrubController.clipKeep(v: Visit?)
	local cat = if v then v.cat else nil
	local kept = ScrubController.clipKept
	if v == nil or cat == nil or os.clock() - kept.lookedAt < 0.25 then
		return
	end
	kept.lookedAt = os.clock()
	ScrubController.clipRest(v, cat)
end

local function pawCentre(paw: Paw): Vector3
	local sum = Vector3.zero
	for _, claw in paw.claws do
		sum += clawTip(claw)
	end
	return if #paw.claws > 0 then sum / #paw.claws else paw.leg:GetPivot().Position
end

-- (stepsFinish, issue 3163) The claw close-up: with the switch on, one shot on the claws of every paw still to do,
-- from outside the cat and clear of the touch controls (Shared.StepsFinishRules.clawShot); off, the close-up on `paw`
-- as before. Nil `paw` goes back to the whole cat. With `follow` the camera moves only when the claws have moved
-- (the cat ended a turn or a shake), so the step's start never frames a cat still on the move.
-- (switch viewSteady, issue 4011; Derek 2026-12-22: "sometimes camera slightly moved to side when clicked") The
-- step's first close-up waits for a cat who still turns back to the front. The shake that ends the step before turns
-- him over TURN_TWEEN (0.5 s) and with shakeQuick the claws open 0.2 s into that, so the shot was taken on claws a
-- third of the way round, and washFinal's retake slid the camera over half a second later, under the first clicks.
-- ScrubController.clawFollow asks again each frame, and the shot is taken once he has stood for a few frames
-- (Effects/SteadyView.look): one ease, to the right shot. `steady` is that wait. A field, not a local: this file is
-- near Luau's 200 locals.
ScrubController.steady =
	require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("SteadyView")).newWait()
function ScrubController.clawFrame(v: Visit, cat: Cat, paw: Paw?, follow: boolean?)
	local StepsFinishRules =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StepsFinishRules"))
	local steady = ScrubController.steady
	if paw == nil then
		steady.waiting = false
		v.clawShot = nil
		ScrubController.final.anchor = nil
		closeUp(nil)
		return
	end
	local camera = Workspace.CurrentCamera
	if not LiveFlags.isOn(StepsFinishRules.FLAG) or camera == nil then
		steady.waiting = false
		v.clawShot = nil
		ScrubController.final.anchor = nil
		closeUp(pawCentre(paw))
		return
	end
	local SteadyView =
		require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("SteadyView"))
	if v.clawShot ~= nil or not LiveFlags.isOn(SteadyView.FLAG) then
		steady.waiting = false
	elseif
		SteadyView.look(steady, cat.model, turningCat == cat.model, follow == true, os.clock())
	then
		return
	end
	-- (switch washFinal, issue 3214; Sync's round 6 run: about 1 claw in 8 moved off its tap spot) the shot is taken
	-- once, on every claw, from the cat at rest. It stays when a paw is done, and is taken again only when the cat
	-- itself stands somewhere new and has stopped moving (WashFinalRules.retake), never because claws were snipped.
	local Final, finalOn = ScrubController.finalOn()
	local final = ScrubController.final
	local pivot = cat.model:GetPivot()
	if finalOn and v.clawShot ~= nil and final.cat == cat.model and WashView.closedUp() then
		local anchor, last = final.anchor, final.last
		final.last = pivot
		if
			not follow
			or anchor == nil
			or last == nil
			or not Final.retake(
				anchor.Position,
				anchor.LookVector,
				last.Position,
				last.LookVector,
				pivot.Position,
				pivot.LookVector
			)
		then
			if Final.keepShot(finalOn, anchor ~= nil) then
				return
			end
		end
	end
	local tips: { Vector3 } = {}
	local body = cat.model:GetBoundingBox().Position
	local function measure()
		for _, each in cat.paws do
			if finalOn or not each.clipped then
				for index, claw in each.claws do
					if finalOn or not each.snipped[index] then
						table.insert(tips, clawTip(claw))
					end
				end
			end
		end
		body = cat.model:GetBoundingBox().Position
	end
	if finalOn then
		-- as he stands at rest, not half way through shaking off the rinse (a posed cat is not a cat at rest)
		local CatMotion =
			require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CatMotion")) :: any
		if not pcall(CatMotion.atRest, cat.model, measure) then
			table.clear(tips)
			measure()
		end
	else
		measure()
	end
	local wide = WashView.shot()
	local eye, look = StepsFinishRules.clawShot(
		tips,
		body,
		if wide then wide.Position else camera.CFrame.Position,
		camera.ViewportSize
	)
	if not finalOn and follow and not StepsFinishRules.reframe(v.clawShot, eye) then
		return
	end
	if finalOn then
		if v.clawShot == nil then
			final.shotAt = os.clock() -- the first shot of the step: taps are forgiven while the camera eases in
		end
		final.cat, final.anchor, final.last = cat.model, pivot, pivot
	end
	v.clawShot = eye
	closeUp(pawCentre(paw), if eye and look then CFrame.lookAt(eye, look) else nil)
end

-- One dot on each paw still to do, over its claw tips and drawn over everything so the tub's rim never hides it. Sync
-- on #1319: a dot per claw sat 7 to 8 px apart on a phone and read as two blobs, so each tap on a paw's dot snips that
-- paw's next long claw (PAW_DOT is the dot's key in paw.dots).
local PAW_DOT = 0

-- (switch clawClear, issue 1512) The claw step's marks with the switch on. The dot sat on the very claws it pointed at
-- and hid them, so: every claw still long glows (a box of its own shape drawn over everything, so neither water, foam,
-- the tub's rim nor the clipper hides it), and one ring goes round the claws of the paw the camera is on, sized in
-- the world (ClawSnipRules.ringAcross) so it holds the same claws on every screen. The ring keeps the dot's key and
-- its frame's name, so the rest of the step finds it as it finds the dot.
local GLOW_PULSE = TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local function makeMarks(v: Visit, cat: Cat)
	local onPaw = nextPaw(cat)
	for _, paw in cat.paws do
		local ring = paw.dots[PAW_DOT]
		if ring and (paw ~= onPaw or ring.Name ~= "PH_ClawRing") then
			ring:Destroy() -- a dot left from before the switch, or the ring of a paw the camera has left
			paw.dots[PAW_DOT] = nil
		end
		if paw.clipped then
			dropGlow(paw, nil)
			continue
		end
		local centre = pawCentre(paw)
		local spread = 0
		local first: BasePart? = nil
		-- (clawOne) only the next claw to trim glows: the first long claw of the paw the camera is on
		local one = LiveFlags.isOn(ClawSnipRules.ONE_FLAG) or LiveFlags.isOn("calmTips")
		local nextIndex: number? = nil
		if one and paw == onPaw then
			for index in paw.claws do
				if not paw.snipped[index] and (nextIndex == nil or index < nextIndex) then
					nextIndex = index
				end
			end
		end
		for index, claw in paw.claws do
			spread = math.max(spread, (clawTip(claw) - centre).Magnitude)
			first = first or claw.parts[1]
			if one and index ~= nextIndex then
				dropGlow(paw, index)
				continue
			end
			if LiveFlags.isOn("clawParts") or LiveFlags.isOn("calmTips") then
				dropGlow(paw, index) -- (issue 4598) Effects/ClawGlow's part marks the next claw: no adornment
				continue
			end
			if paw.snipped[index] or paw.glow[index] then
				continue
			end
			local marks: { Instance } = {}
			for _, part in claw.parts do
				local glow = Instance.new("BoxHandleAdornment")
				glow.Name = "PH_ClawGlow"
				glow.Adornee = part
				glow.Size = part.Size + Vector3.one * 0.016
				glow.Color3 = DOT_COLOR
				glow.Transparency = 0.1
				glow.AlwaysOnTop = true
				glow.ZIndex = 5
				glow.Parent = v.folder
				TweenService:Create(glow, GLOW_PULSE, { Transparency = 0.5 }):Play()
				table.insert(marks, glow)
			end
			paw.glow[index] = marks
		end
		local has: BillboardGui? = paw.dots[PAW_DOT]
		if paw == onPaw and has == nil and first ~= nil then
			local small = LiveFlags.isOn(ClawSnipRules.SMALL_FLAG)
			local across = ClawSnipRules.ringAcross(spread, small)
			local gui = Instance.new("BillboardGui")
			gui.Name = "PH_ClawRing"
			gui.Size = UDim2.fromScale(across, across) -- studs
			gui.AlwaysOnTop = true
			gui.LightInfluence = 0
			gui.Adornee = first
			-- StudsOffsetWorldSpace is read in the adornee's own axes, not the world's. A claw part is turned (some by
			-- half a turn), so a world offset put the ring between the paws; the big ring hid that (issue 1838).
			-- With clawRingSmall the offset is turned into the claw part's axes, so the ring sits on the paw's claws.
			local offset = centre - (first :: BasePart).Position
			gui.StudsOffsetWorldSpace = if small
				then (first :: BasePart).CFrame:VectorToObjectSpace(offset)
				else offset
			local dot = Instance.new("Frame")
			dot.Name = "Dot"
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromScale(0.5, 0.5)
			dot.Size = UDim2.fromScale(0.9, 0.9)
			dot.BackgroundColor3 = DOT_COLOR
			dot.BackgroundTransparency = if one then 1 else 0.88
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = dot
			local stroke = Instance.new("UIStroke")
			stroke.Color = DOT_COLOR
			stroke.Thickness = if small then 3 else 4
			stroke.Transparency = if one then 1 else 0 -- (clawOne) no ring: the glowing claw is the cue
			stroke.Parent = dot
			dot.Parent = gui
			gui.Parent = v.folder
			paw.dots[PAW_DOT] = gui
			TweenService:Create(dot, DOT_PULSE, { Size = UDim2.fromScale(0.78, 0.78) }):Play()
		end
	end
end

local function makeDots(v: Visit, cat: Cat)
	if clearOn() then
		makeMarks(v, cat)
		return
	end
	for _, paw in cat.paws do
		if paw.clipped or paw.dots[PAW_DOT] then
			continue
		end
		for index, claw in paw.claws do
			local first: BasePart? = claw.parts[1]
			if paw.snipped[index] or first == nil then
				continue
			end
			local gui = Instance.new("BillboardGui")
			gui.Name = "PH_ClawDot"
			gui.Size = UDim2.fromOffset(DOT_PX * 2, DOT_PX * 2)
			gui.AlwaysOnTop = true
			gui.LightInfluence = 0
			gui.Adornee = first
			gui.StudsOffsetWorldSpace = pawCentre(paw) - (first :: BasePart).Position
			local dot = Instance.new("Frame")
			dot.Name = "Dot"
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromScale(0.5, 0.5)
			dot.Size = UDim2.fromOffset(DOT_PX, DOT_PX)
			dot.BackgroundColor3 = DOT_COLOR
			dot.BackgroundTransparency = 0.1
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = dot
			local stroke = Instance.new("UIStroke")
			stroke.Color = Color3.new(1, 1, 1)
			stroke.Thickness = 2
			stroke.Parent = dot
			dot.Parent = gui
			gui.Parent = v.folder
			paw.dots[PAW_DOT] = gui
			TweenService
				:Create(dot, DOT_PULSE, { Size = UDim2.fromOffset(DOT_PX * 1.5, DOT_PX * 1.5) })
				:Play()
			break -- one dot a paw
		end
	end
end

local function wobble(gui: BillboardGui)
	local dot = gui:FindFirstChild("Dot")
	if dot and gui.Name == "PH_ClawRing" then
		-- (clawClear) a turn does not show on a ring, and its size is the pulse's: the line thickens and thins
		local line = dot:FindFirstChildOfClass("UIStroke")
		if line and line:IsA("UIStroke") then
			local stroke = line :: UIStroke
			stroke.Thickness = 4
			TweenService:Create(stroke, DOT_WOBBLE, { Thickness = 9 }):Play()
		end
		return
	end
	if dot and dot:IsA("Frame") then
		TweenService:Create(dot, DOT_WOBBLE, { Rotation = 18 }):Play()
	end
end

-- Where a cat sitting on `seat` faces, flat on the floor: its front is the seat's LookVector, as in the tub (the
-- tub's front faces the player and the cat sits facing it). A seat tipped straight up or down faces the tub's way.
local function facingOf(seat: CFrame): Vector3
	local look = seat.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		local tub = SpaLayout.tubSpot().LookVector
		return Vector3.new(tub.X, 0, tub.Z).Unit
	end
	return flat.Unit
end

-- Sits the cat on the CatSeat of station `id` in the player's plot (at the station's CatScale), or back in the tub
-- when `id` is nil or that station is not standing: a later step then happens in the tub. A cat that never left the
-- tub is not moved, so with the later steps off nothing changes (a cat turned to show its mud stays turned).
local function seatAt(v: Visit, cat: Cat, id: string?)
	local station = if id then SpaLayout.station(id) else nil
	local point = if station then station:FindFirstChild("CatSeat", true) else nil
	local target = v.seat
	local scale = CAT_SCALE
	if station and point and point:IsA("Attachment") then
		local raw = station:GetAttribute("CatScale")
		scale = if type(raw) == "number" and raw > 0 then raw else CAT_SCALE
		target = (point :: Attachment).WorldCFrame
		v.away = true
	elseif not v.away then
		return
	else
		v.away = false
	end
	if target == nil then
		return
	end
	if cat.model:GetScale() ~= scale then
		cat.model:ScaleTo(scale)
	end
	cat.model:PivotTo(target :: CFrame)
	v.front = target
	if visit == v then
		-- the close-up follows the cat: framed on the station's seat, dropped to about the floor (the tub's shot is
		-- framed from its floor spot) and turned the way he faces there, so the shot is on his face, not his side and
		-- back (Sync-Agent's run on ec29d4f: the stations' seats face across the room); or back on the tub
		local seat = (target :: CFrame).Position - Vector3.new(0, SEAT_HEIGHT, 0)
		WashView.frame(
			if v.away then CFrame.lookAlong(seat, facingOf(target :: CFrame)) else nil,
			cat.model
		)
		updateWashView(v)
	end
end

-- The later steps this cat takes, from its needs, the stations built and the switches; long claws show for the
-- Pawdicure. Called when the cat arrives and when the server puts it back before the fluff.
local function armLater(v: Visit, cat: Cat)
	for _, puff in v.suds do
		puff:Destroy()
	end
	v.suds = {}
	v.swirl = 0
	v.lather = false
	v.rinsing = false
	v.rinsed = 0
	v.rinseWet = 0
	v.popped = {}
	v.shaking = nil
	v.held = nil
	v.hold = nil
	v.step = nil
	v.picked = nil -- (pickTool) a new cat, or a step put back: its tool is on the table again
	ringPaw(v, nil)
	seatAt(v, cat, nil)
	-- (foamSplit, issue 2074) every customer's wash foams up right after the scrub: the bath first, before the brush
	v.split = LaterStepRules.splits(v.mascot, LiveFlags.isOn)
	v.later = LaterStepRules.split(LaterStepRules.steps(v.needs, v.locked, LiveFlags.isOn), v.split)
	v.brushLast = v.split or LiveFlags.isOn(LaterStepRules.ORDER_FLAG)
	showClaws(cat, table.find(v.later, "claws") ~= nil)
	local plan: { string } = {}
	for _, need in v.later do
		table.insert(plan, LATER_STAGE[need])
	end
	if v.brushLast then
		table.insert(plan, LaterStepRules.BRUSH_LAST) -- the step bar draws the brush after them
	end
	if v.spritz ~= nil then
		v.spritz = 0
		table.insert(plan, LaterStepRules.PERFUME) -- (rareSteps) one more step on the bar, after the bow
		local first = require(Shared:WaitForChild("SprayFirstRules"))
		if LiveFlags.isOn(first.FLAG) then
			table.insert(plan, first.PLAN) -- (sprayFirst, issue 3905) or just before it
		end
	end
	if v.mascot then
		table.insert(plan, SudsRules.NO_BOWS) -- the step bar leaves the bows out for the kitten
	end
	v.plan = plan
	ScrubController.planChanged:Fire(table.clone(plan))
	-- a new cat or a step put back: the bar shows this cat's work, never the last cat's full bar (Review-QA's pass A)
	syncMeter(v)
end

-- One foam puff: Model-Agent's shape `index` (taken in turn), or a placeholder ball in a Model of its own when the
-- shapes are missing. Never in the way of a ray, and anchored like the cat's own parts.
local function foamPuff(index: number, reach: number): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets") -- never waits: this runs inside a touch
	local name = FOAM_ASSETS[(index - 1) % #FOAM_ASSETS + 1]
	local asset = if assets then assets:FindFirstChild(name) else nil
	local puff: Model
	if asset and asset:IsA("Model") then
		puff = (asset :: Model):Clone() :: Model
		puff:ScaleTo(0.36 * reach)
	else
		puff = Instance.new("Model")
		local ball = makePart("Ball", Vector3.one * reach * 0.32, SUDS_COLOR, CFrame.identity)
		ball.Shape = Enum.PartType.Ball
		ball.Material = Enum.Material.SmoothPlastic
		ball.Transparency = 0.1
		ball.Parent = puff
		puff.PrimaryPart = ball
	end
	puff.Name = `PH_Suds{index}`
	for _, part in partsOf(puff) do
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
	end
	return puff
end

-- How far out from the cat's middle a puff sits in local direction `dir` (flat): 0.8 of the way to his box's face
-- that way, so the puffs hug the cat about as the balls did (Model-Agent's fit on a walking cat at 1.5).
local function foamReach(size: Vector3, dir: Vector3): number
	local x = if math.abs(dir.X) > 1e-3 then size.X / 2 / math.abs(dir.X) else math.huge
	local z = if math.abs(dir.Z) > 1e-3 then size.Z / 2 / math.abs(dir.Z) else math.huge
	return 0.8 * math.min(x, z)
end

-- The Bubble Bath's puffs: WashDraft.SUDS foam puffs round the cat, facing out.
local function makeSuds(v: Visit, cat: Cat)
	local size = cat.model:GetExtentsSize()
	local pivot = cat.model:GetPivot()
	local reach = math.max(size.X, size.Z)
	for index = 1, WashDraft.SUDS do
		local angle = (index - 1) / WashDraft.SUDS * 2 * math.pi
		local high = size.Y * (if index % 2 == 0 then 0.55 else 0.35)
		local turn = CFrame.Angles(0, angle, 0)
		local out = foamReach(size, turn.LookVector)
		local puff = foamPuff(index, reach)
		puff:PivotTo(pivot * turn * CFrame.new(0, high, -out))
		puff.Parent = cat.model
		table.insert(v.suds, puff)
	end
end

-- A puff pops: it shrinks to 30% as it fades, then goes.
local function popPuff(puff: Model)
	local start = puff:GetScale()
	local grow = Instance.new("NumberValue")
	grow.Value = 1
	grow.Changed:Connect(function(value: number)
		if puff.Parent then
			puff:ScaleTo(start * math.max(value, 0.05))
		end
	end)
	for _, part in partsOf(puff) do
		TweenService:Create(part, SUDS_POP, { Transparency = 1 }):Play()
	end
	local shrink = TweenService:Create(grow, SUDS_POP, { Value = 0.3 })
	shrink.Completed:Connect(function()
		grow:Destroy()
		puff:Destroy() -- gone, not kept hidden in the cat (Sync-Agent on b9c0008: 48 parts stayed per bath)
	end)
	shrink:Play()
end

-- The photo: the camera hides while it develops; the server pays once the visit is long enough, or hands the camera
-- back (CatStage) when it could not pay. A tap on the camera, or (washNoWait) the camera by itself.
function ScrubController.snap(v: Visit)
	showCamera(v, false)
	report("RequestPhoto", v)
	-- (switch photoBeat, issue 3736) the show-how hint on the camera goes with the tap, not when the pay lands
	if LiveFlags.isOn("photoBeat") then
		local rules = require(Shared:WaitForChild("PhotoBeatRules"))
		local ShowHow = require(
			script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("ShowHow")
		) :: any
		ShowHow.setStage(rules.HINT_STAGE, nil)
	end
end

-- (switch washNoWait, issue 3126) The camera has just come up for the photo: it snaps by itself
-- WashWaitRules.SNAP_SECONDS later, with the same flash and print as a tap (PhotoFx.press marks it as one). A tap
-- first still works, and the snap then finds the camera gone. Suds too: the opening does not teach the camera.
function ScrubController.snapSoon(v: Visit)
	local waits = require(Shared:WaitForChild("WashWaitRules"))
	if not LiveFlags.isOn(waits.FLAG) then
		return
	end
	if LiveFlags.isOn("photoTap") then
		return -- (switch photoTap, issue 3330; Derek: "make them need to click the camera for the photo")
	end
	task.delay(waits.snap(), function() -- (washTrim, issue 3192) sooner with that switch
		local cat = v.cat
		if
			visit ~= v
			or cat == nil
			or v.stage ~= "styled"
			or v.step ~= nil
			or not v.camera.CanQuery
		then
			return
		end
		require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("PhotoFx")).press()
		ScrubController.snap(v)
	end)
end

-- (sprayFirst, issue 3905) The perfume before the bow: true when it starts now, and the bows wait for its end.
function ScrubController.sprayStart(v: Visit, cat: Cat): boolean
	if not ScrubController.sprayNext(v) then
		return false
	end
	dropPress() -- a press held over from the brush or the dry does not spray
	v.spritz = 0
	local box, size = cat.model:GetBoundingBox() -- once: his box moves as he breathes, the bottle should not
	v.spray = { began = os.clock(), puffs = 0, box = box, size = size }
	ScrubController.beatStart(v, cat)
	setStep(v, LaterStepRules.PERFUME)
	return true
end

-- (switch perfumeBeat, issue 4730; Derek: "instead of holding areas it makes you click in certain circles that appear
-- at the correct time like a mini rhythm game") The perfume step begins as circles to tap (Spa/PerfumeBeat), with the
-- switch as it is now. Each hit fills the step's bar; at the end the server hears the hits and the wash goes on.
function ScrubController.beatStart(v: Visit, cat: Cat)
	local Rules = require(Shared:WaitForChild("PerfumeBeatRules"))
	v.beat = LiveFlags.isOn(Rules.FLAG)
	if not v.beat then
		return
	end
	if v.spray == nil then
		-- the perfume after the bow (sprayFirst off): the bottle waits beside him here too
		local box, size = cat.model:GetBoundingBox()
		v.spray = { began = os.clock(), puffs = 0, box = box, size = size }
	end
	ScrubController.beats().start(cat.model, v.catParams, function(hits: number)
		v.spritz = LaterStepRules.PERFUME_SECONDS * hits / Rules.COUNT
		syncMeter(v)
	end, function(perfect: number, good: number)
		report("ReportPerfume", v, perfect, good)
		v.spritz = LaterStepRules.PERFUME_SECONDS
		syncMeter(v) -- the full bar, seen by the wash funnel, before the step goes
		ScrubController.sprayDone(v, cat)
	end)
end

function ScrubController.beats()
	return require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("PerfumeBeat"))
end

-- Is this visit's step now the perfume as circles?
function ScrubController.beating(v: Visit?): boolean
	return v ~= nil and v.beat == true and v.cat ~= nil and v.step == LaterStepRules.PERFUME
end

-- Each frame: runs the circles. They wait while the player stepped out, has a window open or the cat still turns, and
-- go with the cat or the step.
function ScrubController.beatTick(v: Visit?, dt: number)
	if v == nil or not v.beat then
		return
	end
	local Beats = ScrubController.beats()
	if not ScrubController.beating(v) then
		v.beat = nil
		Beats.stop()
		return
	end
	local nav = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("GamepadNav"))
	Beats.tick(
		dt,
		v.steppedOut
			or v.shaking ~= nil
			or turningCat == (v.cat :: Cat).model
			or nav.openWindow() ~= nil
	)
end

-- A press during the circles: true when it was theirs, so it starts nothing else. A controller's press takes the next
-- circle with no aiming.
function ScrubController.beatPress(v: Visit?, input: InputObject): boolean
	if v == nil or v.steppedOut or not ScrubController.beating(v) then
		return false
	end
	ScrubController.beats().press(
		if ScrubController.pad.key(input)
			then nil
			else Vector2.new(input.Position.X, input.Position.Y)
	)
	return true
end

-- (sprayFirst) Each frame: until the player has pressed, the bottle floats beside him and puffs by itself, so the
-- step is seen to have started; after a press it only waits there while no finger is down.
function ScrubController.sprayWait(v: Visit?, pressed: boolean)
	local spray = if v then v.spray else nil
	if v == nil or spray == nil then
		return
	end
	local camera = Workspace.CurrentCamera
	if visit ~= v or v.cat == nil or v.step ~= LaterStepRules.PERFUME then
		v.spray = nil
		ToolOnCat.unrest()
		return
	end
	if pressed then
		spray.puffs = math.huge -- he has it: no more puffs of its own
		return
	end
	if camera == nil or v.steppedOut or v.shaking then
		ToolOnCat.unrest()
		return
	end
	local rules = require(Shared:WaitForChild("SprayFirstRules"))
	local dryer = require(Shared:WaitForChild("DryStepRules"))
	local still =
		require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort")).reducedMotion()
	local t = os.clock() - spray.began
	local middle, size = spray.box.Position, spray.size
	-- where the hand dryer waits: beside him on the screen's right, a little up and toward the camera
	local at = dryer.mouth(
		middle,
		math.max(size.X, size.Y, size.Z) / 2,
		camera.CFrame.RightVector,
		(camera.CFrame.Position - middle).Unit,
		0,
		true
	) + Vector3.new(0, rules.bob(t, still), 0)
	-- (perfumeBeat) the bottle points at the next circle, and puffs only on a hit
	local circle: Vector3? = if v.beat then ScrubController.beats().target() else nil
	-- (switch perfumeJet, issue 5213; Derek: "make perfume actually shoot out with each perfume circle click") each tap
	-- turns it to that circle, knocks it back and shoots a jet of mist there
	local Jet = require(Shared:WaitForChild("PerfumeJetRules"))
	if v.beat and LiveFlags.isOn(Jet.FLAG) then
		local spot, ago, shots = ScrubController.beats().shot()
		if spot and Jet.holds(ago) then
			circle = spot
			local way = spot - at
			if shots > (spray.shots or 0) then
				spray.shots = shots
				require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("PerfumeJet")).fire(
					at,
					spot
				)
			end
			if way.Magnitude > 1e-3 then
				at -= way.Unit * Jet.kick(ago, still)
			end
		end
	end
	local pose = rules.pose(at, circle or middle)
	local resting = ToolOnCat.rest(
		ToolOnCat.modelFor(v.stage, v.step, ownsUpgrade),
		CFrame.fromMatrix(pose.at, pose.x, pose.y, pose.z)
	)
	if resting and not v.beat and rules.puffDue(t, spray.puffs) then
		spray.puffs += 1
		Moments.PerfumeSpritz:Fire((v.cat :: Cat).model, at + pose.y * rules.AHEAD)
	end
end

-- (sprayFirst) Is the bottle still waiting for the step's first press? A mouse resting anywhere leaves it floating.
function ScrubController.sprayRests(v: Visit): boolean
	local spray = v.spray
	return spray ~= nil and spray.puffs < math.huge and v.step == LaterStepRules.PERFUME
end

-- Shows the bows once the later steps are done. The kitten skips them (his collar is his style moment), so the
-- camera shows instead; the server already moved him on to styled with his last brush stroke.
local function showBows(v: Visit, cat: Cat)
	if visit == v and v.cat == cat and v.stage == "fluffed" then
		if v.mascot then
			setStage(v, "styled")
			showCamera(v, true)
			ScrubController.snapSoon(v)
			return
		end
		if ScrubController.sprayStart(v, cat) then
			return -- (sprayFirst) sprayDone comes back here
		end
		local tub = SpaLayout.tubSpot()
		local guide = BowGuide.on()
		-- (bowFront, issue 1521) the bows shown are held in the middle of the lower screen, not beside the tub
		local front = BowFront.on()
		-- (bowTable, issue 1720) the bows sit on a little table beside the tub instead; required here, not at the
		-- top, where this file is close to Luau's 200 locals
		local BowTable = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BowTable"))
		local onTable = BowTable.on()
		local shown = if guide then 1 else #v.bowButtons
		ScrubController.bowSince = os.clock() -- (bowEasy)
		for index, button in v.bowButtons do
			-- (bowGuide, #1243) one bow, the player's best, in the middle; the others stay hidden
			if guide and index ~= BowGuide.ONLY then
				show(button, false)
				continue
			end
			-- (bowDrag, #889) each button shows the bow itself, in the player's best tier
			local bowId = button:GetAttribute("BowId")
			if BowDrag.on() and type(bowId) == "string" then
				BowDrag.dress(button, bowId)
			end
			placeBow(button, tub * bowSpot(index)) -- the switch is read as they show
			show(button, true)
			local seated = onTable
				and BowTable.hold(button, if guide then 1 else index, shown, tub, placeBow)
			if front and not seated then
				BowFront.hold(button, if guide then 1 else index, shown, cat.model, placeBow)
			end
			if guide and type(bowId) == "string" then
				-- the yellow outline where it goes, and a pop when an upgrade brought a new bow
				BowGuide.show(cat.model, bowId, CAT_SCALE)
				BowGuide.announce(button)
			end
		end
	end
end

-- The perfume's bar is full: (sprayFirst) the bows when it came before them, else the camera for the photo.
function ScrubController.sprayDone(v: Visit, cat: Cat)
	endStroke()
	v.spray = nil
	setStep(v, nil)
	if v.stage == "fluffed" then
		dropPress() -- the hold that sprayed does not pick the bow up
		showBows(v, cat)
		return
	end
	showCamera(v, true)
	ScrubController.snapSoon(v)
end

-- Starts the next later step, or shows the bows when none is left.
local function nextLater(v: Visit, cat: Cat)
	if visit ~= v or v.cat ~= cat then
		return
	end
	if v.stage ~= LaterStepRules.at(v.brushLast) then
		if v.stage == "fluffed" then
			showBows(v, cat) -- (stepOrder) the later steps came before the brush, so the bows are next
		end
		return
	end
	endStroke()
	v.hold = nil
	local step = table.remove(v.later, 1)
	v.rinsing = false -- the bath's rinse is over with the bath (issue 1924: the shower stayed for the brush)
	-- each step at its own station when it stands in the plot (Model-Agent's CatSeat), else in the tub
	seatAt(v, cat, if step then CatRules.NEED_STATION[step] else nil)
	ScrubController.faceFront(v, cat)
	if step == "smell" then
		v.swirl = 0
		v.lather = v.split or LiveFlags.isOn(LATHER.flag) -- (foamSplit) Foam up always lathers, then the rinse
		v.rinsing = false
		v.rinsed = 0
		v.rinseWet = 0
		v.popped = {}
		-- (washThorough, issue 5160) read once here, so a switch changed mid step waits for the next cat
		local Thorough = ScrubController.thorough(v)
		v.work = if Thorough and v.lather then Thorough.newState(os.clock()) else nil
		v.workPuffs = {}
		-- how many puffs make a full coat (Effects/FoamCoat)
		cat.model:SetAttribute("WashPuffs", if Thorough and v.lather then Thorough.PUFFS else nil)
		ScrubController.coat()
			.follow(cat.model, if v.work and LiveFlags.isOn("spotsFoam") then v.work.sides else nil)
		if not v.lather then
			makeSuds(v, cat) -- the ring of puffs to pop; with latherFoam the rubbing makes them
		end
		setStep(v, "smell")
		Moments.BathStart:Fire(cat.model)
	elseif step == "claws" and nextPaw(cat) ~= nil then
		-- a drag still going from the bath would hold the ringed paw and clip every paw in a second or two, so
		-- the step went by unseen (Sync-Agent on 92f0410); the claws wait for a new press
		dropPress()
		setStep(v, "claws")
		if snipOn() then
			-- (clawSnip) no ring and no hold: a dot on each claw, and the camera moves in on the first paw
			ringPaw(v, nil)
			makeDots(v, cat)
			v.clawIdleAt = os.clock()
			local first = nextPaw(cat)
			if first then
				ScrubController.clawFrame(v, cat, first)
			end
			-- (clipStay, issue 3325) the clipper is there from the start, under the first claw; once more when the
			-- close-up has eased in, so it lies flat to the camera's last view
			ScrubController.clipRest(v, cat)
		else
			ringPaw(v, nextPaw(cat))
		end
		Moments.ClawsStart:Fire(cat.model)
	elseif step ~= nil then
		nextLater(v, cat) -- a cat model with no claws: nothing to clip
	else
		if v.step ~= nil then
			setStep(v, nil)
		elseif v.stage == "clean" then
			-- (stepOrder) no later step could start (a cat with no claws to clip): the bar still moves on to the brush
			ScrubController.stageChanged:Fire(hudStage(v))
			syncMeter(v)
		end
		ringPaw(v, nil)
		showBows(v, cat) -- only for a fluffed cat; (stepOrder) a clean one is back in the tub for the brush
	end
end
(ScrubController :: any).laterFirst = nextLater -- for reveal, which is written above it

-- (latherFoam) Covered: the foam rinses off by itself, puff after puff, and the bath is done.
local function rinseOff(v: Visit, cat: Cat)
	v.rinsing = true
	Moments.BathFoamy:Fire(cat.model, cat.model:GetBoundingBox().Position)
	if LiveFlags.isOn(WashMeter.FLAG) then
		-- (washMeter) the player sprays it off with the shower (rinseAt), as in the owner's salon video
		endStroke()
		ToolOnCat.hide()
		if v.work then
			-- (washThorough) round again from the front, for the foam each side now wears
			v.work = require(Shared:WaitForChild("WashThoroughRules")).again(v.work, os.clock())
		end
		ScrubController.faceFront(v, cat) -- (faceFront) the foam left him on his side: the last quarter round
		syncMeter(v)
		return
	end
	task.spawn(function()
		task.wait(LATHER.wait)
		local count = #v.suds
		for index, puff in v.suds do
			if visit ~= v or v.cat ~= cat or v.step ~= "smell" then
				return
			end
			local at = puff:GetBoundingBox().Position
			popPuff(puff)
			Moments.SudsPopped:Fire(cat.model, at, count - index)
			task.wait(LATHER.gap)
		end
		if visit == v and v.cat == cat and v.step == "smell" then
			Moments.BathDone:Fire(cat.model)
			nextLater(v, cat)
		end
	end)
end

-- (switch rinseSlow, issue 1273; Derek 2026-11-29: "for the rinsing minigame make it take longer") a puff in the
-- spray shrinks as it soaks and pops only after RINSE_SOAK seconds of spray, so the rinse is a slow sweep.
local RINSE_FLAG = "rinseSlow"
-- (issue 1313) Sync on dev: a whole rinse took 1.34 s on against 1.87 s off, since one stroke soaked every puff in
-- reach at once and a still finger soaked nothing. The spray's seconds are now shared by the puffs in its reach, and
-- a finger held still keeps spraying (the Heartbeat below), so the whole rinse scales with the foam on him.
local RINSE_SOAK = 0.28 -- seconds of spray a puff takes, when it has the spray to itself
local RINSE_GAP = 0.12 -- the most seconds counted between two sprays (a pause is not soaking)
local RINSE_SHRINK = 0.45 -- how much smaller a puff is just before it pops
local soaked: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local soakScale: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local sprayedAt: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any

-- (washThorough, issue 5160) Foam up and the rinse, a side at a time (WashThoroughRules). Each frame: he faces the side
-- in hand, whatever turned him; that side's spots are read once he stands still; and the dot marks the spot the player
-- keeps missing. Fields, not locals: this file is near Luau's 200 locals.
function ScrubController.thoroughTick(v: Visit?)
	local SideSpots = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("SideSpots"))
	local cat = if v then v.cat else nil
	local work = if v then v.work else nil
	local front = if v then v.front else nil
	if v and v.step == "dry" and v.dry ~= nil then
		return -- (dryPatches) dryTick has the dot and the turns
	end
	if
		v == nil
		or cat == nil
		or work == nil
		or front == nil
		or v.step ~= "smell"
		or v.shaking ~= nil
		or v.steppedOut
		or turningCat ~= nil
	then
		SideSpots.mark(nil, nil)
		return
	end
	local Rules = require(Shared:WaitForChild("WashThoroughRules"))
	local pivot = cat.model:GetPivot()
	local yaw = Rules.yawNeeded(pivot.LookVector, front.LookVector, work.side)
	if yaw ~= 0 then
		SideSpots.mark(nil, nil)
		turnBy(v, cat, yaw)
		return
	end
	if work.sides[work.side] == nil then
		local camera = Workspace.CurrentCamera
		local eye = if camera then ScrubController.eye(camera) else nil
		if eye == nil then
			return -- the close-up is not up yet
		end
		work.sides[work.side] = SideSpots.find(
			cat.model,
			v.catParams,
			eye,
			pivot.Position.Y + ScrubRules.LOW_BAND,
			work.side
		)
	end
	local limit = if v.rinsing then Rules.RINSE_MISS else Rules.FOAM_MISS
	local at: Vector3? = nil
	-- missed for a while, or no spot worked for SHOW_AFTER with the finger down, on him or slipped off beside him
	if
		work.miss >= limit.show
		or (
			activeInput ~= nil
			and os.clock() - math.max(work.at, v.sight.turnAt) >= Rules.SHOW_AFTER
		)
	then
		local index = Rules.nearest(work, pivot:PointToObjectSpace(lastHit or pivot.Position))
		at = if index then pivot:PointToWorldSpace(work.sides[work.side][index].at) else nil
	end
	SideSpots.mark(v.folder, at)
end

-- (washThorough) May work on the cat count now: he stands still, facing the side in hand, and its spots are known.
function ScrubController.thoroughReady(v: Visit): boolean
	ScrubController.thoroughTick(v)
	local work = v.work
	return turningCat == nil and work ~= nil and work.sides[work.side] ~= nil
end

-- (washThorough) A side is done: the next one comes round. False when it was the last.
function ScrubController.thoroughSide(v: Visit): boolean
	local Rules = require(Shared:WaitForChild("WashThoroughRules"))
	local work = v.work :: any
	if not Rules.sideDone(work) then
		return true
	end
	if not Rules.next(work) then
		return false
	end
	ScrubController.thoroughTick(v) -- he turns now, not a frame later
	return true
end

-- (washThorough) The shower's water at `point`: the foam on the spots of this side near it soaks, shrinks and falls off.
function ScrubController.thoroughRinse(v: Visit, cat: Cat, point: Vector3, normal: Vector3)
	local Rules = require(Shared:WaitForChild("WashThoroughRules"))
	local RinseRules = require(Shared:WaitForChild("RinseRules"))
	local now = os.clock()
	local last = sprayedAt[v]
	local water = RinseRules.firstSpray(
		true,
		last == nil,
		if last then math.clamp(now - last, 0, RINSE_GAP) else 0
	)
	sprayedAt[v] = now
	rinseHold = { v = v, cat = cat, point = point, normal = normal }
	if not ScrubController.thoroughReady(v) then
		return
	end
	local fast = Players.LocalPlayer:GetAttribute("RinseSpeed") -- (rinser) as in rinseAt
	local need = Rules.RINSE_SOAK
		/ (
			(1 + (if type(fast) == "number" then math.clamp(fast, 0, 0.3) else 0))
			* PerkRules.hand(Players.LocalPlayer:GetAttribute(PerkRules.SPEED_ATTRIBUTE))
			* ScrubController.dayHand()
			* ScrubController.toolTimes("rinseTimes")
		)
	local work = v.work :: any
	local side = work.side
	local worked = Rules.work(
		work,
		cat.model:GetPivot():PointToObjectSpace(point),
		water,
		need,
		Rules.rinseReach(ScrubController.toolTimes("rinseTimes")),
		Rules.RINSE_MISS,
		water
	)
	if #worked == 0 then
		return
	end
	work.at = os.clock()
	for _, index in worked do
		local spot = work.sides[side][index]
		local puff: Model? = (v.workPuffs or {})[`{side}_{index}`]
		if puff and puff.Parent and not v.popped[puff] then
			local own = soakScale[puff] or puff:GetScale()
			soakScale[puff] = own
			if spot.done >= 1 then
				v.popped[puff] = true
				v.rinsed += 1
				local at = puff:GetBoundingBox().Position
				popPuff(puff)
				Moments.SudsPopped:Fire(cat.model, at, #v.suds - v.rinsed)
				ScrubController.coat().spot(cat.model, side, index, false, at)
			else
				puff:ScaleTo(own * (1 - RINSE_SHRINK * spot.done))
			end
		end
	end
	if ScrubController.thoroughSide(v) then
		syncMeter(v)
		return
	end
	v.work = nil
	v.rinsed = #v.suds
	endStroke()
	Moments.BathDone:Fire(cat.model)
	shakeOff(v, cat, "rinse", function()
		nextLater(v, cat)
	end)
end

-- The step's tool for the pointer's `ray`, which met him at `result` or passed him. (rinseRest, issue 5210) Beside him
-- in the rinse the shower is held in front of him, not at the depth of his middle, where he covered it once he turned.
function ScrubController.holdTool(
	v: Visit,
	cat: Cat,
	ray: Ray?,
	result: RaycastResult?,
	kind: string,
	pressed: boolean
)
	local Rest = require(Shared:WaitForChild("RinseRestRules"))
	local camera = Workspace.CurrentCamera
	local middle = cat.model:GetPivot().Position
	ScrubController.waterTo = nil
	ScrubController.waterHit = if LiveFlags.isOn(Rest.FLAG) then result else nil
	ScrubController.heldAt = if pressed and ray then { ray = ray, kind = kind } else nil
	if result == nil and v.rinsing and camera and LiveFlags.isOn(Rest.FLAG) then
		local box, size = cat.model:GetBoundingBox()
		middle = Rest.front(camera.CFrame.Position, camera.CFrame.LookVector, box.Position, {
			box.XVector * size.X,
			box.YVector * size.Y,
			box.ZVector * size.Z,
		})
		ScrubController.waterTo = box.Position
	end
	ToolOnCat.at(
		ToolOnCat.modelFor(v.stage, LaterStepRules.toolStep(v.step, v.rinsing), ownsUpgrade),
		ray,
		result,
		middle,
		if cat.head then cat.head.Parent else nil,
		kind,
		pressed
	)
end

-- (rinseRest) The shower of a finger that has not moved: he may have turned under it, so it is held anew.
ScrubController.heldAt = nil :: { ray: Ray, kind: string }?
function ScrubController.holdStill(v: Visit, cat: Cat)
	local at = ScrubController.heldAt
	if at and LiveFlags.isOn(require(Shared:WaitForChild("RinseRestRules")).FLAG) then
		ScrubController.holdTool(v, cat, at.ray, cast(at.ray, v.catParams), at.kind, true)
	end
end

-- Where the water for a spray at `point` is seen to land, and the fur's normal there. (rinseRest) From a shower held
-- beside him that is where its line meets his fur: `point` can be past him or on his far side. From one held on him it
-- is where the finger meets him now, which a turn moves away from the `point` of a finger that has not moved.
ScrubController.waterTo = nil :: Vector3?
ScrubController.waterHit = nil :: RaycastResult?
function ScrubController.waterOn(v: Visit, point: Vector3, normal: Vector3): (Vector3, Vector3)
	local on = ScrubController.waterHit
	if on then
		return on.Position, on.Normal
	end
	local to = ScrubController.waterTo
	local nozzle = if to then ToolOnCat.nozzle() else nil
	if to == nil or nozzle == nil then
		return point, normal
	end
	local line = (if v.work then to else point) - nozzle.Position
	local hit = if line.Magnitude > 0
		then cast(Ray.new(nozzle.Position, line.Unit), v.catParams)
		else nil
	local spot, out = point, normal
	if hit then
		spot, out = hit.Position, hit.Normal
	end
	-- where he covers that spot from the camera, the water lands on the fur in front of it
	local sight = spot - (Workspace.CurrentCamera :: Camera).CFrame.Position
	local front = cast(Ray.new(spot - sight, sight.Unit), v.catParams)
	if front and (front.Position - spot):Dot(sight) < 0 then
		return front.Position, front.Normal
	end
	return spot, out
end

-- (washMeter) Spraying the foam off: each puff within the shower's reach of `point` pops. At a full bar the rest
-- drops off as he shakes, and the bath is done.
local function rinseAt(v: Visit, cat: Cat, point: Vector3, normal: Vector3)
	if v.shaking then
		return
	end
	local wet, out = ScrubController.waterOn(v, point, normal)
	Moments.RinseSpray:Fire(cat.model, wet, out)
	if v.work then
		ScrubController.thoroughRinse(v, cat, point, normal)
		return
	end
	-- (switch rinser) the built Rinser rinses this much faster (CatalogueService sets RinseSpeed, capped at 0.3): a
	-- wider spray, or with rinseSlow more water a second
	local fast = Players.LocalPlayer:GetAttribute("RinseSpeed")
	-- (switch petPerks) and a pet's quick hands on top
	local boost = (1 + (if type(fast) == "number" then math.clamp(fast, 0, 0.3) else 0))
		* PerkRules.hand(Players.LocalPlayer:GetAttribute(PerkRules.SPEED_ATTRIBUTE))
		* ScrubController.dayHand()
		* ScrubController.toolTimes("rinseTimes") -- (toolLevels) the Shower's level
	local slow = LiveFlags.isOn(RINSE_FLAG)
	-- (switch rinseLocal, issue 1879) only the foam the water is aimed at soaks, the nearest most, and a full bar
	-- pops what is left one by one from the aim; required here as the file is at Luau's top-level locals limit
	local RinseRules = require(Shared:WaitForChild("RinseRules"))
	local localRinse = slow and LiveFlags.isOn(RinseRules.FLAG)
	-- (switch foamTidy, issue 2599) a wider spray and a set pace, so the water clears the foam it is aimed at
	local tidy = localRinse and LiveFlags.isOn(RinseRules.TIDY_FLAG)
	local soakNeed = if tidy then RinseRules.TIDY_SOAK else RINSE_SOAK
	-- (switch rinseNow, issue 3305) the water answers at once: most of it on the nearest puff, a short first puff
	local nowOn = localRinse and LiveFlags.isOn(RinseRules.NOW_FLAG)
	local popNeed = RinseRules.need(nowOn, v.rinsed, soakNeed)
	local reach = spongeRadius()
		* WashPace.pace(LiveFlags.isOn).rinseReach
		* (if slow then 1 else boost)
		* (if tidy then RinseRules.TIDY_REACH elseif localRinse then RinseRules.REACH else 1)
	local count = #v.suds
	local soak = 0
	local shareOf: { [Model]: number } = {}
	local snapPuff: Model? = nil -- (rinseSnap) the puff nearest the aim
	if slow then
		local now = os.clock()
		local last = sprayedAt[v]
		soak = RinseRules.firstSpray(
			nowOn,
			last == nil,
			if last then math.clamp(now - last, 0, RINSE_GAP) else 0
		)
		sprayedAt[v] = now
		rinseHold = { v = v, cat = cat, point = point, normal = normal }
		-- the foam left on the cat and how far each puff is from the aim
		local near: { Model } = {}
		local dists: { number } = {}
		for _, puff in v.suds do
			if not v.popped[puff] and puff.Parent then
				table.insert(near, puff)
				table.insert(dists, (puff:GetPivot().Position - point).Magnitude)
			end
		end
		-- a puff the aim can never get close enough to would strand the bar one puff short of full, so when not one
		-- puff is in reach the spray reaches the nearest (RinseRules.reachFor, Sync-Agent's 92% rinse)
		reach = RinseRules.reachFor(reach, dists)
		-- (switch rinseSnap, issue 3736) the puff nearest the aim pops after RinseRules.SNAP_SOAK of water, every
		-- time, so the foam under the stream falls off at once wherever the player aims next
		if nowOn and LiveFlags.isOn(RinseRules.SNAP_FLAG) then
			local best = math.huge
			for i, dist in dists do
				if dist < best and dist <= reach then
					best = dist
					snapPuff = near[i]
				end
			end
		end
		local within = 0
		for _, dist in dists do
			if dist <= reach then
				within += 1
			end
		end
		if localRinse then
			-- weighted by distance from the aim, so the far puffs in reach barely shrink
			local shares = RinseRules.shares(dists, reach)
			if nowOn then
				shares = RinseRules.focus(shares)
			end
			for i, puff in near do
				shareOf[puff] = shares[i]
			end
			soak *= boost
		else
			soak = soak * boost / math.max(within, 1) -- one shower's water, shared
		end
	end
	for _, puff in v.suds do
		if
			not v.popped[puff]
			and puff.Parent
			and (puff:GetPivot().Position - point).Magnitude <= reach
		then
			if slow then
				local wet = (soaked[puff] or 0)
					+ (if localRinse then soak * (shareOf[puff] or 0) else soak)
				soaked[puff] = wet
				local own = soakScale[puff] or puff:GetScale()
				soakScale[puff] = own
				if
					wet
					< (
						if puff == snapPuff
							then math.min(popNeed, RinseRules.SNAP_SOAK)
							else popNeed
					)
				then
					puff:ScaleTo(own * (1 - RINSE_SHRINK * wet / soakNeed))
					continue
				end
			end
			v.popped[puff] = true
			v.rinsed += 1
			local at = puff:GetBoundingBox().Position
			popPuff(puff)
			Moments.SudsPopped:Fire(cat.model, at, count - v.rinsed)
		end
	end
	if not WashMeter.full(v.rinsed, count) then
		if nowOn then
			local wet = 0
			for _, puff in v.suds do
				if not v.popped[puff] and puff.Parent then
					wet += math.clamp((soaked[puff] or 0) / soakNeed, 0, 1)
				end
			end
			v.rinseWet = wet
		end
		syncMeter(v)
		return
	end
	v.rinseWet = 0
	if localRinse then
		-- the last of the foam pops outward from the aim, one puff at a time, while the cat shakes
		local left: { Model } = {}
		local dists: { number } = {}
		for _, puff in v.suds do
			if not v.popped[puff] and puff.Parent then
				v.popped[puff] = true
				table.insert(left, puff)
				table.insert(dists, (puff:GetPivot().Position - point).Magnitude)
			end
		end
		for rank, i in RinseRules.order(dists) do
			local puff = left[i]
			task.delay(RinseRules.delay(rank), function()
				-- stepping out or a new cat ends the visit, and its puffs go with it
				if visit == v and v.cat == cat and puff.Parent then
					popPuff(puff)
				end
			end)
		end
	else
		for _, puff in v.suds do
			if not v.popped[puff] and puff.Parent then
				v.popped[puff] = true
				popPuff(puff) -- the last of the foam drops off with the shake
			end
		end
	end
	v.rinsed = count
	endStroke()
	Moments.BathDone:Fire(cat.model)
	shakeOff(v, cat, "rinse", function()
		nextLater(v, cat)
	end)
end

-- (switch rinseRest, issue 5210) A held finger that is off him but still beside him, as after he turned, sprays the
-- foam nearest to where it points (RinseRestRules). True when it does. A field, not a local: this file is near Luau's
-- 200 locals.
function ScrubController.rinseBeside(v: Visit, cat: Cat, ray: Ray?): boolean
	local Rest = require(Shared:WaitForChild("RinseRestRules"))
	if
		ray == nil
		or v.step ~= "smell"
		or not v.rinsing
		or not LiveFlags.isOn(Rest.FLAG)
		or not LiveFlags.isOn(WashMeter.FLAG)
		or not LiveFlags.isOn(RINSE_FLAG)
	then
		return false
	end
	local foam: { Vector3 } = {}
	for _, puff in v.suds do
		if not v.popped[puff] and puff.Parent then
			table.insert(foam, puff:GetPivot().Position)
		end
	end
	local box, size = cat.model:GetBoundingBox()
	-- (washThorough) a longer wash counts a hand that stays on one spot slowly, so the water is not led to the foam there
	local at = if v.work
		then Rest.beside(ray.Origin, ray.Direction, box.Position, size)
		else Rest.aim(ray.Origin, ray.Direction, box.Position, size, foam)
	if at == nil then
		return false
	end
	stroking = true
	lastHit = at
	rinseAt(v, cat, at, -ray.Direction.Unit)
	return true
end

-- (switch washTrim, issue 3192) Called after rubbing that lathered and left the foam short of full (`full` studs).
-- Sync's round 5 run: a slow wobbly drag sat at 96% for over 10 s. Once the bar is WashTrimRules.FOAM_NEAR full it
-- is watched, and `finish` runs FOAM_IDLE seconds after the last rubbing, with the finger held or lifted.
function ScrubController.foamNear(v: Visit, cat: Cat, full: number, finish: () -> ())
	local Trim, on = ScrubController.trim()
	if not on then
		return
	end
	v.foamRubAt = os.clock()
	local Never = require(Shared:WaitForChild("BarsNeverStickRules"))
	if v.foamWatch or Never.foamFill(v.swirl, full) < Trim.FOAM_NEAR then
		return
	end
	v.foamWatch = true
	task.spawn(function()
		local function lathering(): boolean
			return visit == v and v.cat == cat and v.step == "smell" and v.lather and not v.rinsing
		end
		while lathering() do
			task.wait(0.1)
			local idle = os.clock() - (v.foamRubAt or 0)
			if lathering() and Trim.foamDone(true, Never.foamFill(v.swirl, full), idle) then
				finish()
				break
			end
		end
		v.foamWatch = nil
	end)
end

-- (latherFoam) One more foam puff on the fur at `point`, facing out along `normal`: it pops in from small.
function ScrubController.addPuff(
	v: Visit,
	cat: Cat,
	point: Vector3,
	normal: Vector3,
	reach: number
): Model
	local index = #v.suds + 1
	local puff = foamPuff(index, reach * (1 + LATHER.vary * (2 * math.random() - 1)))
	local full = puff:GetScale()
	puff:PivotTo(CFrame.lookAlong(point, normal) * CFrame.Angles(0, 0, math.random() * 2 * math.pi))
	puff:ScaleTo(full * 0.2)
	puff.Parent = cat.model
	table.insert(v.suds, puff)
	local grow = Instance.new("NumberValue")
	grow.Value = 0.2
	grow.Changed:Connect(function(value: number)
		if puff.Parent then
			puff:ScaleTo(full * math.max(value, 0.05))
		end
	end)
	local tween = TweenService:Create(grow, LATHER.grow, { Value = 1 })
	tween.Completed:Connect(function()
		grow:Destroy()
	end)
	tween:Play()
	return puff
end

-- (washThorough, issue 5160) Rubbing in Foam up: it counts for the spots of this side near the finger, and each
-- gets its puff once done.
function ScrubController.thoroughLather(v: Visit, cat: Cat, point: Vector3, travel: number)
	if not ScrubController.thoroughReady(v) then
		return
	end
	local Rules = require(Shared:WaitForChild("WashThoroughRules"))
	local work = v.work :: any
	local side = work.side
	local pivot = cat.model:GetPivot()
	local now = os.clock()
	local seconds = now - v.latherAt
	v.latherAt = now
	local worked = Rules.work(
		work,
		pivot:PointToObjectSpace(point),
		math.min(travel, ScrubRules.MAX_RUB_PER_STEP),
		Rules.foamStuds(
			LiveFlags.isOn,
			Players.LocalPlayer:GetAttribute("Visits"), -- StarterRules.VISITS_ATTRIBUTE
			ScrubController.spongeLevel()
		),
		Rules.timesOf(Rules.FOAM_REACH, ScrubController.spongeLevel()),
		Rules.FOAM_MISS,
		seconds
	)
	if #worked > 0 then
		work.at = os.clock()
	end
	for _, index in worked do
		local spot = work.sides[side][index]
		if spot.done >= 1 then
			local size = cat.model:GetExtentsSize()
			local puff = ScrubController.addPuff(
				v,
				cat,
				pivot:PointToWorldSpace(spot.at),
				pivot:VectorToWorldSpace(spot.out),
				math.max(size.X, size.Z) * LATHER.size
			)
			if v.workPuffs then
				v.workPuffs[`{side}_{index}`] = puff
			end
			ScrubController.coat()
				.spot(cat.model, side, index, true, pivot:PointToWorldSpace(spot.at))
		end
	end
	if ScrubController.thoroughSide(v) then
		syncMeter(v)
	else
		rinseOff(v, cat)
	end
end

-- (latherFoam) Rubbing in the Bubble Bath: foam pops in on the fur at `point` (facing out along `normal`) as the
-- travel adds up, until he wears LATHER.count puffs.
local function latherAt(v: Visit, cat: Cat, point: Vector3, normal: Vector3, travel: number)
	if v.rinsing then
		return
	end
	if v.work then
		ScrubController.thoroughLather(v, cat, point, travel)
		return
	end
	v.swirl += travel
	local full = ScrubController.foamTravel(v)
	-- (barsNeverStick, issue 3179) the foam is all on at 90% of the rubbing, so a drag that ends a puff short finishes
	local never = ScrubController.neverStick()
	local want = if never ~= nil
		then never.foamWant(v.swirl, full, LATHER.count)
		else math.clamp(math.floor(v.swirl / full * LATHER.count), 0, LATHER.count)
	if #v.suds < want then
		local size = cat.model:GetExtentsSize()
		local reach = math.max(size.X, size.Z) * LATHER.size
		while #v.suds < want do
			ScrubController.addPuff(v, cat, point, normal, reach)
		end
	end
	if #v.suds >= LATHER.count then
		rinseOff(v, cat)
	else
		syncMeter(v)
		-- (washTrim, issue 3192) near full, the foam finishes by itself once the rubbing stops
		ScrubController.foamNear(v, cat, full, function()
			latherAt(v, cat, point, normal, full)
		end)
	end
end

-- Swirl travel on the cat in the Bubble Bath: the puffs pop in order, the last one ends the bath.
local function swirlAt(v: Visit, cat: Cat, travel: number)
	local count = #v.suds
	local full = WashPace.hand(LiveFlags.isOn, v.slow, ScrubController.ownsSoap()).swirlTravel
	local before = LaterStepRules.sudsGone(v.swirl, count, full)
	v.swirl += travel
	local gone = LaterStepRules.sudsGone(v.swirl, count, full)
	for index = before + 1, gone do
		local puff = v.suds[index]
		local at = puff:GetBoundingBox().Position
		popPuff(puff)
		Moments.SudsPopped:Fire(cat.model, at, count - index)
	end
	if gone >= count then
		Moments.BathDone:Fire(cat.model)
		nextLater(v, cat)
	end
end

-- The front paw under the pointer, while it still has long claws.
local function pawAt(cat: Cat, hit: Instance): Paw?
	for _, paw in cat.paws do
		if not paw.clipped and hit:IsDescendantOf(paw.leg) then
			return paw
		end
	end
	return nil
end

-- A held paw clips: its claws shorten and fade one after another, SNIP_GAP apart, so one hold reads as four trims.
local function clipPaw(v: Visit, cat: Cat, paw: Paw)
	paw.clipped = true
	v.hold = nil
	local left = 0
	for _, other in cat.paws do
		if not other.clipped then
			left += 1
		end
	end
	if snipOn() then
		-- (clawSnip) the camera eases to the next paw, or back to the whole cat after the last
		ScrubController.clawFrame(v, cat, nextPaw(cat))
		if clearOn() then
			makeDots(v, cat) -- (clawClear) the ring goes to the paw the camera moves to
		end
	else
		closeUp(nil) -- (clawSnip turned off mid-step) the hold flow works from the whole cat
		ringPaw(v, nextPaw(cat))
	end
	Moments.PawClipped:Fire(cat.model, paw.leg:GetPivot().Position, left)
	if left == 0 and LiveFlags.isOn(WashMeter.FLAG) then
		shakeOff(v, cat, "claws")
	else
		syncMeter(v)
	end
	task.spawn(function()
		for index, claw in paw.claws do
			if paw.snipped[index] then
				continue -- (clawSnip) tapped short already
			end
			if index > 1 then
				task.wait(WashDraft.SNIP_GAP)
			end
			if visit ~= v or v.cat ~= cat or not paw.clipped then
				return
			end
			for _, part in claw.parts do
				local size = part.Size -- the claw's long side shrinks to a third
				local short = if size.X >= size.Y and size.X >= size.Z
					then Vector3.new(size.X * 0.35, size.Y, size.Z)
					elseif size.Y >= size.Z then Vector3.new(size.X, size.Y * 0.35, size.Z)
					else Vector3.new(size.X, size.Y, size.Z * 0.35)
				TweenService:Create(part, SNIP, { Size = short, Transparency = 1 }):Play()
			end
			local first = claw.parts[1]
			Moments.ClawSnipped:Fire(
				cat.model,
				if first then first.Position else paw.leg:GetPivot().Position
			)
		end
	end)
	if left == 0 then
		Moments.ClawsDone:Fire(cat.model)
		-- the bar moves on once the last paw's snips have played out, not before; (clawSnip) claws tapped short already
		-- play no more, so a paw finished by taps waits one snip only (Review-QA on #1304)
		local long = 0
		for index in paw.claws do
			if not paw.snipped[index] then
				long += 1
			end
		end
		task.delay(math.max(long - 1, 0) * WashDraft.SNIP_GAP + SNIP.Time, function()
			if visit == v and v.cat == cat and v.step == "claws" then
				if snipOn() then
					ToolOnCat.hide() -- (clawSnip) the clipper goes with the last claw
				end
				nextLater(v, cat)
			end
		end)
	end
end

-- (clawSnip) Snips claw `index` of `paw`: it shortens and fades, its dot goes, the clipper's jaws close, the bar
-- moves one claw on, and the snip's sound and sparkle play (Moments.ClawSnipped). The paw's last claw clips the paw.
local function snipClaw(v: Visit, cat: Cat, paw: Paw, index: number)
	local claw = paw.claws[index]
	if claw == nil or paw.snipped[index] or paw.clipped then
		return
	end
	paw.snipped[index] = true
	v.clawIdleAt = os.clock()
	local long = false
	for other in paw.claws do
		if not paw.snipped[other] then
			long = true
		end
	end
	local dot = if long then nil else paw.dots[PAW_DOT]
	if dot then
		paw.dots[PAW_DOT] = nil -- the paw's last long claw: its dot goes
		dot:Destroy()
	end
	dropGlow(paw, index) -- (clawClear) a snipped claw stops glowing at once
	if clearOn() and LiveFlags.isOn(ClawSnipRules.ONE_FLAG) then
		makeMarks(v, cat) -- (clawOne) the glow moves to the next long claw
	end
	local tip = clawTip(claw)
	for _, part in claw.parts do
		local size = part.Size
		local short = if size.X >= size.Y and size.X >= size.Z
			then Vector3.new(size.X * 0.35, size.Y, size.Z)
			elseif size.Y >= size.Z then Vector3.new(size.X, size.Y * 0.35, size.Z)
			else Vector3.new(size.X, size.Y, size.Z * 0.35)
		TweenService:Create(part, SNIP, { Size = short, Transparency = 1 }):Play()
	end
	-- (issue 1935) held a little toward the camera, so its jaws are in front of the paw and not inside it
	local snipCamera = Workspace.CurrentCamera
	local heldAt = if snipCamera then ClawSnipRules.held(tip, snipCamera.CFrame.Position) else tip
	if ScrubController.clipStays(v) then
		-- (switch clipStay, issue 3325) the clipper hops onto this claw, closes its jaws so the snip is seen, and
		-- then moves on to rest under the next claw
		local stay = require(Shared:WaitForChild("ClipStayRules"))
		ToolOnCat.clip(ToolOnCat.modelFor(v.stage, "claws", ownsUpgrade), heldAt, true)
		ToolOnCat.snip(stay.JAW)
		ScrubController.clipKept.biteUntil = os.clock() + stay.BITE
		task.delay(stay.BITE, ScrubController.clipRest, v, cat)
	else
		ToolOnCat.show(
			ToolOnCat.modelFor(v.stage, "claws", ownsUpgrade),
			heldAt,
			Vector3.yAxis,
			false
		)
		ToolOnCat.snip()
	end
	Moments.ClawSnipped:Fire(cat.model, tip)
	for other in paw.claws do
		if not paw.snipped[other] then
			syncMeter(v)
			return
		end
	end
	clipPaw(v, cat, paw)
end

-- Is the switch stepsFinish on?
function ScrubController.finishOn(): boolean
	local StepsFinishRules =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StepsFinishRules"))
	return LiveFlags.isOn(StepsFinishRules.FLAG)
end

-- (stepsFinish) Looked at from the Heartbeat: the close-up follows the claws if the cat moved under it.
function ScrubController.clawFollow(v: Visit?)
	local cat = if v then v.cat else nil
	if v == nil or cat == nil or v.step ~= "claws" or not snipOn() then
		return
	end
	if v.clawShot == nil then
		-- (viewSteady, issue 4011) the step's first close-up, held back while he turned to the front: asked for
		-- again each frame, and taken once he stands
		if ScrubController.steady.waiting then
			ScrubController.clawFrame(v, cat, nextPaw(cat), true)
		end
		return
	end
	local now = os.clock()
	if now - (v.clawLookAt or 0) < 0.25 then
		return
	end
	v.clawLookAt = now
	ScrubController.clawFrame(v, cat, nextPaw(cat), true)
end

-- (stepsFinish) A press in the claw step with the switch on: the trigger (R2) snips the glowing claw (the next one,
-- wherever it is on the screen), and a tap or click within StepsFinishRules.tapRadius of any long claw snips that
-- claw. True when it snipped; false hands the press to the old rules (a miss wobbles the ring).
function ScrubController.snipFinish(
	v: Visit,
	cat: Cat,
	camera: Camera,
	onScreenPress: boolean,
	input: InputObject
): boolean
	local StepsFinishRules =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StepsFinishRules"))
	if not LiveFlags.isOn(StepsFinishRules.FLAG) then
		return false
	end
	if not onScreenPress then
		local paw = nextPaw(cat)
		if paw == nil then
			return false
		end
		for index in paw.claws do
			if not paw.snipped[index] then
				snipClaw(v, cat, paw, index)
				return true
			end
		end
		return false
	end
	local at = Vector2.new(input.Position.X, input.Position.Y)
	local best: Paw? = nil
	local bestIndex = 0
	local bestDistance = StepsFinishRules.tapRadius(camera.ViewportSize)
	-- (washFinal, issue 3214) while the camera still eases in on the claws a tap snips the claw nearest it, however
	-- far: the claws move on the screen then, and no tap should be lost to that
	local Final, finalOn = ScrubController.finalOn()
	if v.clawShot ~= nil and Final.forgives(finalOn, os.clock() - ScrubController.final.shotAt) then
		bestDistance = math.huge
	end
	for _, paw in cat.paws do
		if paw.clipped then
			continue
		end
		for index, claw in paw.claws do
			if not paw.snipped[index] then
				local screen = camera:WorldToScreenPoint(clawTip(claw))
				local distance = (Vector2.new(screen.X, screen.Y) - at).Magnitude
				if screen.Z > 0 and distance <= bestDistance then
					best, bestIndex, bestDistance = paw, index, distance
				end
			end
		end
	end
	if best == nil then
		return false
	end
	snipClaw(v, cat, best, bestIndex)
	return true
end

-- (clawSnip) A tap, click or trigger press in the claw step: the claw still long nearest it on screen within
-- ClawSnipRules.TAP_RADIUS is snipped; a miss wobbles the nearest claw's dot, so every tap gets an answer. A mouse or
-- finger counts where it pressed, the trigger the middle of the screen.
local function snipTap(v: Visit, cat: Cat, input: InputObject)
	local camera = Workspace.CurrentCamera
	if camera == nil or v.shaking ~= nil then
		return
	end
	local kind = input.UserInputType
	local onScreenPress = kind == Enum.UserInputType.Touch
		or kind == Enum.UserInputType.MouseButton1
	if ScrubController.snipFinish(v, cat, camera, onScreenPress, input) then
		return
	end
	local at = if onScreenPress
		then Vector2.new(input.Position.X, input.Position.Y)
		else (ScrubController.pad.point() or camera.ViewportSize / 2) -- (padWash) the claw under the wash hand
	type Target = { paw: Paw, index: number }
	local targets: { Target } = {}
	local points: { Vector2 } = {}
	if clearOn() then
		-- (clawClear, issue 1512) every claw still long is a target of its own, so the claw tapped is the claw
		-- snipped; a tap lands inside its paw's ring or within TAP_RADIUS of the claw (ClawSnipRules.lands), and the
		-- trigger always snips the claw nearest the middle of the screen
		local function project(world: Vector3): (Vector2, boolean)
			local screen, visible
			if onScreenPress then
				screen, visible = camera:WorldToScreenPoint(world)
			else
				screen, visible = camera:WorldToViewportPoint(world)
			end
			return Vector2.new(screen.X, screen.Y), visible
		end
		local toCentre: { number } = {}
		local rings: { number } = {}
		for _, paw in cat.paws do
			if paw.clipped then
				continue
			end
			local centre = pawCentre(paw)
			local spread = 0
			for _, claw in paw.claws do
				spread = math.max(spread, (clawTip(claw) - centre).Magnitude)
			end
			local middle = project(centre)
			local edge = project(
				centre
					+ camera.CFrame.RightVector
						* (ClawSnipRules.ringAcross(
							spread,
							LiveFlags.isOn(ClawSnipRules.SMALL_FLAG)
						) / 2)
			)
			for index, claw in paw.claws do
				if paw.snipped[index] then
					continue
				end
				local point, visible = project(clawTip(claw))
				if visible then
					table.insert(targets, { paw = paw, index = index })
					table.insert(points, point)
					table.insert(toCentre, (middle - at).Magnitude)
					table.insert(rings, (edge - middle).Magnitude)
				end
			end
		end
		local near, distance = ClawSnipRules.nearest(points, at)
		if near == nil then
			return
		end
		local target = targets[near]
		if not onScreenPress or ClawSnipRules.lands(distance, toCentre[near], rings[near]) then
			snipClaw(v, cat, target.paw, target.index)
			return
		end
		for _, paw in cat.paws do
			local ring = paw.dots[PAW_DOT]
			if ring then
				wobble(ring) -- a miss: the ring answers
			end
		end
		return
	end
	-- one target a paw, at its dot; a tap on it snips that paw's next long claw (#1319)
	for _, paw in cat.paws do
		if paw.clipped then
			continue
		end
		local nextIndex: number? = nil
		for index in paw.claws do
			if not paw.snipped[index] then
				nextIndex = index
				break
			end
		end
		if nextIndex == nil then
			continue
		end
		local centre = pawCentre(paw)
		local screen, visible
		if onScreenPress then
			screen, visible = camera:WorldToScreenPoint(centre)
		else
			screen, visible = camera:WorldToViewportPoint(centre)
		end
		if visible then
			table.insert(targets, { paw = paw, index = nextIndex :: number })
			table.insert(points, Vector2.new(screen.X, screen.Y))
		end
	end
	local hit = ClawSnipRules.nearest(points, at, ClawSnipRules.TAP_RADIUS)
	if hit then
		local target = targets[hit]
		snipClaw(v, cat, target.paw, target.index)
		return
	end
	local near = ClawSnipRules.nearest(points, at)
	if near then
		local target = targets[near]
		local dot = target.paw.dots[PAW_DOT]
		if dot then
			wobble(dot)
		end
	end
end

-- (switch washTrim, issue 3192) A press in the claw step that snipTap has answered: with the switch on it is kept
-- as the held finger, so a slide on from it snips more claws (ScrubController.slide).
function ScrubController.slideFrom(input: InputObject)
	local kind = input.UserInputType
	local _, on = ScrubController.trim()
	if on and (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1) then
		ScrubController.slideState.input = input
		ScrubController.slideState.at = Vector2.new(input.Position.X, input.Position.Y)
	end
end

-- (washTrim) The pointer moved. While the claw step's finger is held, the long claw nearest it is snipped when
-- WashTrimRules.slideSnips says so: one swipe over a paw trims its claws one after another, each with its own snip.
-- True when a claw was snipped. Never a miss: a slide that passes no claw does nothing.
function ScrubController.slide(input: InputObject): boolean
	local state = ScrubController.slideState
	local held = state.input
	if held == nil then
		return false
	end
	local v = visit
	local cat = if v then v.cat else nil
	local camera = Workspace.CurrentCamera
	local Trim, on = ScrubController.trim()
	if v == nil or cat == nil or camera == nil or not on or v.step ~= "claws" or not snipOn() then
		state.input = nil
		return false
	end
	if LiveFlags.isOn("clawTap") then
		-- (switch clawTap, issue 3354; Derek: "it should be tapping spots to trim not just hold and swipe across")
		-- a held finger sliding over the claws snips nothing: each claw wants its own tap
		state.input = nil
		return false
	end
	if held.UserInputType == Enum.UserInputType.Touch then
		if input ~= held then
			return false
		end
	elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
		return false
	end
	if v.shaking ~= nil then
		return false
	end
	local at = Vector2.new(input.Position.X, input.Position.Y)
	local best: Paw? = nil
	local bestIndex = 0
	local bestDistance = math.huge
	for _, paw in cat.paws do
		if paw.clipped then
			continue
		end
		for index, claw in paw.claws do
			if not paw.snipped[index] then
				local screen = camera:WorldToScreenPoint(clawTip(claw))
				local distance = (Vector2.new(screen.X, screen.Y) - at).Magnitude
				if screen.Z > 0 and distance < bestDistance then
					best, bestIndex, bestDistance = paw, index, distance
				end
			end
		end
	end
	local StepsFinishRules =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StepsFinishRules"))
	if
		best == nil
		or not Trim.slideSnips(
			true,
			(at - state.at).Magnitude,
			bestDistance,
			StepsFinishRules.tapRadius(camera.ViewportSize)
		)
	then
		return false
	end
	state.at = at
	snipClaw(v, cat, best, bestIndex)
	return true
end

-- (clawSnip) For Design-Agent's show-how hand (washShowHow): the next claw to snip in the world and the seconds the
-- claw step has waited since it began or since the last snip; nil when no claw step with clawSnip is under way.
-- The hand is due when ClawSnipRules.hintDue(idle).
function ScrubController.nextClaw(): (Vector3?, number)
	local v = visit
	local cat = if v then v.cat else nil
	if v == nil or cat == nil or v.step ~= "claws" or not snipOn() or v.shaking ~= nil then
		return nil, 0
	end
	for _, paw in cat.paws do
		if not paw.clipped then
			for index, claw in paw.claws do
				if not paw.snipped[index] then
					return clawTip(claw), os.clock() - (v.clawIdleAt or os.clock())
				end
			end
		end
	end
	return nil, 0
end

-- (stepHint, issue 1521) For the shared hint's bow drag: where the bow to pick up is and where it goes (the top of the
-- cat's head), in the world; nil when no bow waits to be dragged (another step, a bow in the player's hand, the
-- kitten). With bows that are tapped (bowDrag off) only the bow is given, and the hint taps it.
function ScrubController.nextBow(): (Vector3?, Vector3?)
	local pick = ScrubController.waitingBow()
	local v = visit
	local cat = if v then v.cat else nil
	if pick == nil or cat == nil then
		return nil, nil
	end
	if not BowDrag.on() then
		return pick.Position, nil
	end
	-- (bowTableSeen, issue 1868) the hint drags to the yellow outline on his head, where the bow really goes
	local goal = if LiveFlags.isOn("bowTableSeen") then BowGuide.spot(cat.model) else nil
	return pick.Position, goal or cat.bow.Position
end

-- The bow that waits to be picked (the first, or with bowGuide the only one) and how many show; nil when none does.
function ScrubController.waitingBow(): (BasePart?, number)
	local v = visit
	local cat = if v then v.cat else nil
	if
		v == nil
		or cat == nil
		or v.stage ~= "fluffed"
		or v.step ~= nil
		or v.steppedOut
		or BowDrag.active()
	then
		return nil, 0
	end
	local pick: BasePart? = nil
	local shown = 0
	for index, button in v.bowButtons do
		if button.CanQuery then
			shown += 1
			if pick == nil or index == BowGuide.ONLY then
				pick = button
			end
		end
	end
	return pick, shown
end

-- (hintOnCat, issue 2105) For the shared hint: the point on the cat the hand step under way works on, in the world,
-- read from his model now (WashScreenRules.hintAnchor): the mud or foam left that faces the camera, else his body.
-- nil when no cat is in the view, or the step's hint is not on the fur (the claws, the bow). (issue 2385) Also his
-- bounding box (its CFrame and size), which the hint keeps its motion inside, and for the photo the middle of the
-- camera's tap box, wherever showCamera put it, with no box.
function ScrubController.hintSpot(): (Vector3?, CFrame?, Vector3?)
	local v = visit
	local cat = if v then v.cat else nil
	if v == nil or cat == nil or v.steppedOut or cat.model.Parent == nil then
		return nil, nil, nil
	end
	if v.stage == "styled" and v.step == nil then
		-- (switch hintAim, issue 2597, Derek 2026-12-09: "make sure the tap the camera actually points at the button")
		-- the camera body's Tap attachment, about 0.75 studs over the middle of the tall tap box, which is the stand
		local model = v.cameraModel
		local tap = if LiveFlags.isOn("hintAim")
				and model
				and model.Parent
			then model:FindFirstChild("Tap", true)
			else nil
		if tap and tap:IsA("Attachment") then
			return tap.WorldPosition, nil, nil
		end
		return v.camera.Position, nil, nil
	end
	local every = LiveFlags.isOn("everyTip")
	if
		(v.step == LaterStepRules.PERFUME and (every or LiveFlags.isOn("kidWords")))
		or (v.step == "dry" and every)
	then
		-- (switch kidWords, issue 3146) the perfume's press and hold: on the middle of his box, which it fits inside.
		-- (switch everyTip, issue 3502) the hand dry's press and hold too, and the perfume's without kidWords
		local box, size = cat.model:GetBoundingBox()
		local camera = Workspace.CurrentCamera
		-- (dryPatches) the hand dry's finger is on a place that is still damp
		local front = v.front
		local damp = if v.step == "dry"
				and camera
				and front
			then ScrubController.dryPatches().spot(camera.CFrame.Position, front.LookVector)
			else nil
		if damp then
			return damp, nil, nil -- no box: with one the hint goes to the middle of it, away from the dot (hintAim)
		end
		return box.Position, box, size
	end
	local rules = require(Shared:WaitForChild("WashScreenRules"))
	local step = ScrubController.handStep(v)
	local area = rules.hintArea(step)
	if area == nil then
		return nil, nil, nil
	end
	local spots: { Vector3 } = {}
	if area == "mud" then
		for index, piece in cat.mud do
			if not v.scrub.cleared[index] then
				local part = piece.parts[1]
				table.insert(spots, if part and part.Parent then part.Position else piece.position)
			end
		end
	elseif area == "foam" then
		for _, puff in v.suds do
			if not v.popped[puff] and puff.Parent then
				table.insert(spots, puff:GetPivot().Position)
			end
		end
	end
	local work = v.work
	if work and work.sides[work.side] and (step == "lather" or step == "rinse") then
		-- (washThorough) the next spot of this side still to do, itself: moved off his face it hung in the air beside him
		local pivot = cat.model:GetPivot()
		local Rules = require(Shared:WaitForChild("WashThoroughRules"))
		local from = pivot:PointToObjectSpace(lastHit or pivot.Position)
		local point = LiveFlags.isOn(Rules.POINT_FLAG)
		local index = if point then Rules.aim(work, from) else Rules.nearest(work, from)
		if index and point then
			-- (foamPoint, issue 5390) a small box round the spot: with his whole box the motion went over all of him
			local at = pivot:PointToWorldSpace(work.sides[work.side][index].at)
			return at, CFrame.new(at), Vector3.one * Rules.POINT_BOX
		elseif index then
			return pivot:PointToWorldSpace(work.sides[work.side][index].at),
				cat.model:GetBoundingBox()
		end
	end
	local box, size = cat.model:GetBoundingBox()
	local camera = Workspace.CurrentCamera
	local toCamera = if camera then camera.CFrame.Position - box.Position else Vector3.zero
	local head = cat.head
	return rules.hintAnchor(
		step,
		spots,
		box.Position,
		size.Y,
		if head and head.Parent then head.Position else nil,
		toCamera
	),
		box,
		size
end

-- A later step's switch went off mid-visit (the rollback, Review-QA on #267): the step is dropped at once. Its suds or
-- long claws go, the bar loses it, and a cat at that station moves on to the next step, or back to the tub and the
-- bows. A step still to come is just taken out.
local function dropLater(need: string)
	local v = visit
	local cat = if v then v.cat else nil
	if not v or not cat or CatRules.needOn(need, LiveFlags.isOn) then
		return -- still on: its own switch, or the dirt levels'
	end
	local waiting = table.find(v.later, need)
	if waiting then
		table.remove(v.later, waiting)
	end
	local shown = table.find(v.plan, LATER_STAGE[need])
	if shown == nil then
		return -- this cat never took that step
	end
	table.remove(v.plan, shown)
	ScrubController.planChanged:Fire(table.clone(v.plan))
	if need == "claws" then
		showClaws(cat, false)
		closeUp(nil) -- (clawSnip) out of the paw's close-up
	end
	if v.step ~= need then
		ScrubController.stageChanged:Fire(hudStage(v))
		return
	end
	for _, puff in v.suds do
		puff:Destroy()
	end
	v.suds = {}
	v.hold = nil
	v.shaking = nil -- a shake under way ends with its step, so its callback does not move on a second time
	ringPaw(v, nil)
	setStep(v, nil)
	nextLater(v, cat)
end

-- (dryHold, issue 3327) The player's own dry is over (blown dry, helped after a wait, or the test's skip): the dryer
-- goes, the recap may say "dried", and the wash goes on to the later steps and the bows as after any dry.
function ScrubController.dryDone(v: Visit, cat: Cat)
	if v.step ~= "dry" then
		return
	end
	require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("HandDryer")).stop()
	local patches = ScrubController.dryPatches()
	local turned = patches.on()
	patches.stop()
	v.dry = nil
	v.dryAt = nil
	v.dried = true
	setWet(cat, 0)
	-- (switch dryShake, issue 3736; Derek, 2026-12-21: "inbetween the blow dryer and putting bow on it doesn't feel
	-- very fluid make it like shake or something after blow dryer done") a full bar's shake-off, as the other steps
	-- have: the dry bar stays full while he shakes his dry fur out with a sparkle, then the bows come
	if LiveFlags.isOn("dryShake") then
		BrushShine.done(cat.model)
		endStroke()
		shakeOff(v, cat, "dry", function()
			setStep(v, nil)
			nextLater(v, cat)
		end)
		return
	end
	if LiveFlags.isOn(require(Shared:WaitForChild("DryStepRules")).SLOW_FLAG) then
		-- (drySlow, issue 3495) dry at last: a shine and sparkle over the coat and a happy shake
		BrushShine.done(cat.model)
		local CatMotion =
			require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("CatMotion")) :: any
		pcall(CatMotion.wiggle, cat.model)
	end
	if turned then
		ScrubController.faceFront(v, cat) -- (dryPatches) he was dried from every side: the bow goes on his front
	end
	endStroke()
	setStep(v, nil)
	nextLater(v, cat)
end

-- (switch dryPatches, issue 5186) The damp patches of the player's own dry (Spa/DryPatches). A field with its require
-- inside: this file is near Luau's 200 locals.
function ScrubController.dryPatches()
	return require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("DryPatches"))
end

-- (dryPatches) From the Heartbeat's dry: the air at `spot` for `dt` seconds (nil while no press blows). He turns to the
-- side that is still damp, and the dot shows a damp place the air is not on. The dry's seconds blown (`blown` of `hold`)
-- follow the patches, so the bar, the drying coat and the puffs keep step with them.
function ScrubController.dryTick(
	v: Visit,
	cat: Cat,
	spot: Vector3?,
	dt: number,
	blown: number,
	hold: number
): number
	local patches = ScrubController.dryPatches()
	local SideSpots = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("SideSpots"))
	local camera = Workspace.CurrentCamera
	local seat = v.front
	if camera == nil or seat == nil or v.steppedOut then
		SideSpots.mark(nil, nil)
		return blown
	end
	local eye, front = camera.CFrame.Position, seat.LookVector
	if spot then
		local fill, sideDry = patches.blow(spot, eye, front, dt)
		blown = math.max(blown, hold * fill)
		if sideDry then
			BrushShine.sweep(cat.model) -- that side is done: one shine over him
		end
	end
	local still = turningCat ~= cat.model
	if still then
		local yaw = patches.turnTo(front)
		if yaw then
			turnBy(v, cat, yaw)
			still = false
		end
	end
	local at = if still then patches.spot(eye, front) else nil
	local reach = require(Shared:WaitForChild("DryPatchRules")).REACH
	SideSpots.mark(v.folder, if at and spot and (at - spot).Magnitude < reach then nil else at)
	return blown
end

-- After the fluff: with the Blow Dryer built (StationService places it in this player's plot), the cat sits on
-- the dryer's stool for DRY_SECONDS (DryStart and DryStop, for the air and hum), then goes back to the tub. Then
-- the later steps (the Bubble Bath, the Pawdicure) and the bows. Only a look: the server pays the dryer's bonus
-- from the save, not from this.
local function dryThenBows(v: Visit, cat: Cat)
	-- (drySlow, issue 3495) a coat the brush left damp dries with any dry but the player's own, which dries it bit by bit
	local damp = slowDry(v)
	if damp then
		setWet(cat, 0)
	end
	local dryer = if LiveFlags.isOn(DRY_FLAG) then SpaLayout.station("Dryer") else nil
	local stool = if dryer then dryer:FindFirstChild("CatSeat", true) else nil
	local seat = v.seat
	if dryer and stool and stool:IsA("Attachment") and seat then
		local scale = dryer:GetAttribute("CatScale")
		local dryScale = if type(scale) == "number" and scale > 0 then scale else CAT_SCALE
		if dryScale ~= CAT_SCALE then
			cat.model:ScaleTo(dryScale)
		end
		cat.model:PivotTo((stool :: Attachment).WorldCFrame)
		Moments.DryStart:Fire(cat.model, dryer)
		v.dried = true -- (recapDryWord) the recap may say "dried"
		local waits = require(Shared:WaitForChild("WashWaitRules")) -- (washNoWait, issue 3126) a 1 s sit
		task.wait(waits.dry(LiveFlags.isOn(waits.FLAG), DRY_SECONDS))
		-- Always stop the dry, even for a cat that is gone: the hum loops until DryStop.
		Moments.DryStop:Fire(cat.model)
		if visit ~= v or v.cat ~= cat then
			return
		end
		if dryScale ~= CAT_SCALE then
			cat.model:ScaleTo(CAT_SCALE)
		end
		cat.model:PivotTo(seat :: CFrame)
	else
		-- (handDryer, issue 3177) no Blow Dryer station (the tubs' state has none): the hand Blow Dryer dries him
		-- where he sits, for the same seconds
		local rules = require(Shared:WaitForChild("DryStepRules"))
		-- (dirtSteps, issue 3804) a cat too clean for the dry skips it and goes on to the bows
		if rules.hand(false, LiveFlags.isOn(rules.FLAG), v.mascot) and driesForDirt(v) then
			local waits = require(Shared:WaitForChild("WashWaitRules"))
			local hand = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("HandDryer"))
			-- (switch dryHold, issue 3327; Derek: "the blow drying should be a step the player does") the dryer
			-- waits beside him and the dry is a step with its own bar: a press held on or near him blows him dry
			-- (onPointer and the Heartbeat), and ScrubController.dryDone goes on to the bows
			if
				rules.held(true, LiveFlags.isOn(rules.HOLD_FLAG))
				and v.stage == "fluffed"
				and v.step == nil
				and hand.wait(cat.model)
			then
				dropPress() -- a press held over from the brush does not dry: the dry wants its own
				if damp then
					setWet(cat, rules.dryWet(0)) -- (drySlow) still damp: the dryer dries it as the bar fills
				end
				if
					damp
					and v.long -- not one of a new save's first cats
					and v.front ~= nil
					and LiveFlags.isOn(require(Shared:WaitForChild("DryPatchRules")).FLAG)
				then
					ScrubController.dryPatches().begin(cat.model, cat.coat)
					ScrubController.restingOnCat:Fire(nil) -- a hand left from the step before goes
				end
				v.dry = 0
				v.dryAt = os.clock()
				setStep(v, rules.STEP)
				return
			end
			if hand.run(cat.model, waits.dry(LiveFlags.isOn(waits.FLAG), DRY_SECONDS)) then
				v.dried = true -- (recapDryWord) the recap may say "dried"
			end
			if visit ~= v or v.cat ~= cat then
				return
			end
		end
	end
	nextLater(v, cat)
end

-- Brush travel on the clean cat; every STROKE_TRAVEL studs is one stroke, which brushes out a share of the
-- tangles, and the last stroke fluffs the cat dry.
-- (switch brushParts, issue 1731) `hit` is what the brush is on. With the switch on only brushing on a part of the
-- coat still to do adds up to a stroke, Spa/BrushParts keeps each part's travel, and a part that has had its strokes
-- shines and is done. The strokes the step takes, and the report to the server for each, stay as they are.
local function brushAt(v: Visit, cat: Cat, travel: number, hit: Instance?)
	local BrushParts = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BrushParts"))
	-- (washTrim, issue 3192) a stroke takes less brushing and two may count sooner after each other
	local strokeTravel, strokeGap = ScrubController.strokePace()
	-- (washFinal, issue 3214) one swipe is one stroke: a second stroke in the same swipe takes far more brushing
	local Final, finalOn = ScrubController.finalOn()
	local final = ScrubController.final
	strokeTravel = Final.strokeTravel(finalOn, final.swipe, strokeTravel)
	local ready: boolean? = nil
	if hit ~= nil then
		ready = BrushParts.brush(
			cat.model,
			cat.coat,
			hit,
			travel,
			v.strokes,
			v.brushStrokes,
			strokeTravel,
			lastHit
		)
	end
	if ready == nil then
		v.strokeTravel += travel
		ready = v.strokeTravel >= strokeTravel
	end
	local now = os.clock()
	if not ready or now - v.lastStrokeAt < strokeGap then
		if ScrubController.neverStick() ~= nil then
			syncMeter(v) -- (barsNeverStick) the bar creeps up with the stroke under way
		end
		return
	end
	v.strokeTravel = 0
	v.lastStrokeAt = now
	if not final.lift then
		final.swipe += 1 -- (washFinal) counted by the swipe under way; a swipe's end is not a swipe
	end
	local before = SpaRules.tanglesGone(v.strokes, #cat.tangles, v.brushStrokes)
	v.strokes += 1
	if hit ~= nil then
		BrushParts.stroke(cat.model) -- (brushParts) the part that earned this stroke; nothing with the switch off
	end
	for index = before + 1, SpaRules.tanglesGone(v.strokes, #cat.tangles, v.brushStrokes) do
		hidePiece(cat.tangles[index])
	end
	setWet(cat, wetAfter(v, v.strokes)) -- before the swipe's shine, so the shine runs over the new colour
	Moments.BrushSwipe:Fire(cat.model, v.strokes)
	report("ReportBrushStroke", v)
	if v.strokes >= v.brushStrokes then
		local meter = LiveFlags.isOn(WashMeter.FLAG)
		if meter then
			shakeOff(v, cat, "brush") -- the bar stays full while he shakes his fur out, then the next step
		end
		setStage(v, "fluffed")
		setWet(cat, wetAfter(v, v.strokes)) -- dry, or (drySlow) damp for the dryer
		endStroke()
		Moments.CatFluffed:Fire(cat.model)
		if meter then
			task.delay(ScrubController.shakeLock(), function()
				if visit == v and v.cat == cat and v.stage == "fluffed" and v.step == nil then
					dryThenBows(v, cat)
				end
			end)
		else
			task.spawn(dryThenBows, v, cat)
		end
	else
		syncMeter(v)
	end
end

-- (switch washTrim, issue 3192) A brush swipe ended: the finger lifted or slid off the cat. A swipe of
-- WashTrimRules.LIFT_SHARE of a stroke or more is counted as the stroke (Spa/BrushParts.lift), now or, when the last
-- stroke was under the gap ago, as soon as the gap is over, so the last swipe never needs one more touch. Called
-- before the stroke's end is noted (endStroke), while lastHit still says where the brush was.
function ScrubController.strokeEnded(v: Visit?)
	local cat = if v then v.cat else nil
	if
		v == nil
		or cat == nil
		or not stroking
		or v.shaking ~= nil
		or not LaterStepRules.canBrush(v.stage, v.step, #v.later, v.brushLast)
	then
		return
	end
	local _, on = ScrubController.trim()
	if not on then
		return
	end
	-- (washFinal, issue 3214) a swipe that has counted its stroke gets no second one for ending
	local Final, finalOn = ScrubController.finalOn()
	local final = ScrubController.final
	if not Final.lifts(finalOn, final.swipe) then
		return
	end
	local BrushParts = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BrushParts"))
	if not BrushParts.lift(cat.model) then
		return
	end
	local _, strokeGap = ScrubController.strokePace()
	local wait = strokeGap - (os.clock() - v.lastStrokeAt)
	if wait <= 0 then
		final.lift = true
		brushAt(v, cat, 0, cat.model)
		final.lift = false
		return
	end
	task.delay(wait + 0.01, function()
		if
			visit == v
			and v.cat == cat
			and v.shaking == nil
			and LaterStepRules.canBrush(v.stage, v.step, #v.later, v.brushLast)
		then
			final.lift = true
			brushAt(v, cat, 0, cat.model)
			final.lift = false
		end
	end)
end

-- Where a world point is on the screen, in GUI space (the top bar left out, as InputObject.Position), or nil.
local function onScreen(point: Vector3): Vector2?
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local at, visible = camera:WorldToScreenPoint(point)
	return if visible then Vector2.new(at.X, at.Y) else nil
end

local function pointerAt(input: InputObject, cat: Cat)
	local kind = input.UserInputType
	-- (padWash) a gamepad's wash hand is a pointer too: the HUD draws the step's tool there
	local hand = ScrubController.pad.point()
	if
		kind ~= Enum.UserInputType.Touch
		and kind ~= Enum.UserInputType.MouseButton1
		and kind ~= Enum.UserInputType.MouseMovement
	then
		if hand == nil then
			return
		end
	else
		hand = nil
	end
	local head = cat.head
	ScrubController.pointerMoved:Fire(
		hand or Vector2.new(input.Position.X, input.Position.Y),
		onScreen(cat.model:GetPivot().Position),
		if head then onScreen(head.Position) else nil
	)
end

local function onPointer(input: InputObject)
	if BowDrag.active() then
		local ray = pointerRay(input)
		BowDrag.move(ray) -- (bowDrag) the held bow follows the pointer
		if ray then
			BowGuide.follow(ray) -- (bowGuide) the outline glows while the bow is over it
		end
		return
	end
	local v = visit
	local cat = if v then v.cat else nil
	if not v or not cat or (v.stage ~= "dirty" and v.stage ~= "clean" and v.step == nil) then
		return
	end
	if v.shaking then
		return -- (washMeter) the cat is shaking off a full bar; the next step starts after it
	end
	if ScrubController.picking(v) ~= nil then
		-- (pickTool) the step's tool is still on the table: a press held over from the last step does nothing
		if stroking then
			endStroke()
		end
		ToolOnCat.hide()
		return
	end
	pointerAt(input, cat)
	local ray = pointerRay(input)
	local result = if ray then cast(ray, v.catParams) else nil
	if v.step == "dry" then
		-- (dryHold, issue 3327) the dry: a press resting on him or close beside him blows (the Heartbeat counts
		-- it and moves the dryer); further off it stops
		local rules = require(Shared:WaitForChild("DryStepRules"))
		local box, size = cat.model:GetBoundingBox()
		local near: Vector3? = if result then result.Position else nil
		local miss = math.huge
		if ray then
			local toBox = box.Position - ray.Origin
			local along = math.max(toBox:Dot(ray.Direction.Unit), 0)
			local closest = ray.Origin + ray.Direction.Unit * along
			miss = (box.Position - closest).Magnitude
			near = near or closest
		end
		stroking = rules.blows(result ~= nil, miss, math.max(size.X, size.Y, size.Z))
		lastHit = if stroking then near else nil
		return
	end
	-- the step's real tool on the fur under the finger (switch toolOnCat), see-through on his head; off the cat it
	-- goes away, or (switch washTool, issue 2106) floats at the pointer beside him
	-- (switch clipStay, issue 3325) in the claw step the clipper stays by the next claw: the pointer leaves it be
	if not ScrubController.clipStays(v) then
		ScrubController.holdTool(
			v,
			cat,
			ray,
			result,
			if input.UserInputType == Enum.UserInputType.Touch
				then "touch"
				elseif ScrubController.pad.key(input) then "pad"
				else "mouse",
			true
		)
	end
	if v.step == LaterStepRules.PERFUME then
		-- (rareSteps) the perfume: a press resting anywhere on the cat sprays (the Heartbeat counts the hold); off
		-- the cat it stops
		stroking = result ~= nil
		local nearRules = require(Shared:WaitForChild("PerfumeNearRules"))
		local nearOn = LiveFlags.isOn(nearRules.FLAG)
		if result then
			lastHit = result.Position
		elseif ray and nearOn then
			-- (switch perfumeNear, issue 3328; Derek: "make it so you need to click relatively close to the cat at
			-- least") a press beside him sprays only within PerfumeNearRules.NEAR of his size from his middle; the
			-- bottle is already at the pointer (ToolOnCat.at), in the same pose as on him
			local box, size = cat.model:GetBoundingBox()
			local toBox = box.Position - ray.Origin
			local along = math.max(toBox:Dot(ray.Direction.Unit), 0)
			local near = ray.Origin + ray.Direction.Unit * along
			if
				nearRules.sprays(
					false,
					(box.Position - near).Magnitude,
					math.max(size.X, size.Y, size.Z)
				)
			then
				stroking = true
				lastHit = near
			end
		elseif ray and LiveFlags.isOn("perfumeAim") then
			-- (switch perfumeAim, issue 2599, Derek: "make it bigger hitbox for progress no need to be directly on
			-- cat") a press within PERFUME_NEAR of the cat's box sprays too, at the point of the ray nearest his
			-- middle, and the can shows aimed there
			local box, size = cat.model:GetBoundingBox()
			local toBox = box.Position - ray.Origin
			local along = math.max(toBox:Dot(ray.Direction.Unit), 0)
			local near = ray.Origin + ray.Direction.Unit * along
			if
				(box.Position - near).Magnitude
				<= math.max(size.X, size.Y, size.Z) * LaterStepRules.PERFUME_NEAR
			then
				stroking = true
				lastHit = near
				ToolOnCat.show(
					ToolOnCat.modelFor(
						v.stage,
						LaterStepRules.toolStep(v.step, v.rinsing),
						ownsUpgrade
					),
					near,
					-ray.Direction.Unit,
					false
				)
			end
		end
		return
	end
	if v.step == "claws" then
		-- the Pawdicure: a press resting on a paw with long claws starts its hold; sliding to another paw restarts.
		-- A paw is small on a phone and the far one hides behind the body, so a press anywhere else on the cat holds
		-- the outlined paw (Sync-Agent's playtest of #267).
		local paw = if result then pawAt(cat, result.Instance) or nextPaw(cat) else nil
		if paw ~= v.hold then
			v.hold = paw
			v.holdSince = os.clock()
		end
		return
	end
	local brushStep = LaterStepRules.canBrush(v.stage, v.step, #v.later, v.brushLast)
	if not brushStep then
		-- (washFinal, issue 3214) this press works on another step: it never brushes, however long it is held
		ScrubController.final.workPress = ScrubController.final.press
	end
	if not result and ScrubController.rinseBeside(v, cat, ray) then
		return
	end
	if not result then
		-- The pointer slid off the cat: the stroke ends, and a new one starts if it slides back on. The camera
		-- stays held until the finger lifts, so it does not jump mid-drag.
		if stroking then
			ScrubController.strokeEnded(v) -- (washTrim) a brush swipe that ran off the cat counts
			endStroke()
		end
		local kind = input.UserInputType
		if
			kind == Enum.UserInputType.Touch
			or kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.MouseMovement
		then
			v.offAt = Vector2.new(input.Position.X, input.Position.Y)
		end
		return
	end
	local point = result.Position
	if not stroking then
		stroking = true
		ScrubController.note("stroke")
		lastHit = point
		lastMoveTime = os.clock()
		if v.stage == "dirty" then
			Moments.ScrubStart:Fire(cat.model, point)
			-- (scrubReach, issue 1606; Sync-Agent's run on dev 3bdf1688: a slide from beside the cat over his face
			-- patch, four samples long, cleared nothing) The step that brings the pointer onto him only started the
			-- stroke, so a quick slide, or a slow phone's few samples, lost the rub nearest his edge. It now counts
			-- as far as the pointer came across the screen at his depth, capped at ScrubRules.ENTRY_RUB.
			local from = v.offAt
			local camera = Workspace.CurrentCamera
			if from and camera and LiveFlags.isOn(ScrubRules.REACH_FLAG) then
				local before = camera:ScreenPointToRay(from.X, from.Y)
				local facing = camera.CFrame.LookVector
				local along = before.Direction:Dot(facing)
				if along > 1e-3 then
					local reach = (point - before.Origin):Dot(facing) / along
					local came = (before.Origin + before.Direction * reach - point).Magnitude
					rubAt(v, cat, point, ScrubRules.entryRub(came), result.Instance)
				end
			end
		elseif
			v.step == "smell"
			and v.rinsing
			and LiveFlags.isOn(WashMeter.FLAG)
			and LiveFlags.isOn(RINSE_FLAG)
		then
			-- (rinseSlow, issue 1313) the press itself sprays, so a finger that never moves still soaks (Sync: 3.3 s
			-- held still soaked nothing, the hold was only set by a move)
			rinseAt(v, cat, point, result.Normal)
		end
		v.offAt = nil
		return
	end
	local previous = lastHit or point
	local travel = (point - previous).Magnitude
	lastHit = point
	ScrubController.tap.moved += travel -- (tapRub)
	if travel <= 0 then
		return
	end
	if v.held ~= nil and v.stage ~= "dirty" and LiveFlags.isOn(ScrubRules.REACH_FLAG) then
		-- (scrubReach, issue 1606: "the brush step started at 13 percent instead of 0") the last step's full bar was
		-- held up until this step's first stroke counted, so its bar first showed part full. The first rub of the
		-- new step lets the held bar go, and the new bar opens empty.
		v.held = nil
		syncMeter(v)
	end
	if v.stage == "dirty" then
		local now = os.clock()
		local dt = math.max(now - lastMoveTime, 1 / 240)
		lastMoveTime = now
		Moments.ScrubMove:Fire(cat.model, point, result.Normal, travel / dt)
		rubAt(v, cat, point, travel, result.Instance)
	elseif v.step == "smell" then
		-- (switch petPerks) a pet's quick hands: the same rubbing lathers and swirls further
		local quick = travel
			* PerkRules.hand(Players.LocalPlayer:GetAttribute(PerkRules.SPEED_ATTRIBUTE))
			* ScrubController.dayHand()
		if v.rinsing and LiveFlags.isOn(WashMeter.FLAG) then
			rinseAt(v, cat, point, result.Normal)
		elseif v.lather then
			latherAt(v, cat, point, result.Normal, quick)
		else
			swirlAt(v, cat, quick)
		end
	elseif brushStep then
		local Final, finalOn = ScrubController.finalOn()
		local final = ScrubController.final
		-- (switch brushHold, issue 4728) a press held over from the step before brushes too
		local Hold = require(Shared:WaitForChild("BrushHoldRules"))
		if
			Hold.counts(
				LiveFlags.isOn(Hold.FLAG),
				Final.brushes(finalOn, final.press, final.workPress)
			)
		then
			brushAt(v, cat, travel, result.Instance)
		end
	end
end

-- (switch brushHold, issue 4728; Derek: "when minigame switches to brush it makes you let go and re hold down left
-- click") Each frame: as the brush step starts to take input, a press still held goes on as brushing. The press that
-- cut the last claw is taken over, the brush is in the hand at once, and the stroke starts over, so only movement made
-- from here on fills the bar. `mouse` is the last mouse movement: a held button's own input stays where it was pressed.
function ScrubController.brushOpens(mouse: InputObject?)
	local final = ScrubController.final
	local Hold = require(Shared:WaitForChild("BrushHoldRules"))
	if not LiveFlags.isOn(Hold.FLAG) then
		final.brushOpen = false
		return
	end
	local v = visit
	local open = v ~= nil
		and v.cat ~= nil
		and not v.steppedOut
		and v.shaking == nil
		and LaterStepRules.canBrush(v.stage, v.step, #v.later, v.brushLast)
		and ScrubController.picking(v) == nil
	local opens = Hold.opens(final.brushOpen, open)
	final.brushOpen = open
	if not opens then
		return
	end
	local claw = final.clawPress
	if claw ~= nil and activeInput == nil then
		final.clawPress = nil
		activeInput = claw
		holdCamera(claw.UserInputType == Enum.UserInputType.Touch)
		holdControls(claw.UserInputType == Enum.UserInputType.Touch)
	end
	local active = activeInput
	if active == nil then
		return
	end
	local at = if active.UserInputType == Enum.UserInputType.MouseButton1 then mouse else active
	if at ~= nil then
		onPointer(at)
	end
	endStroke()
end

-- The bow `bowId` goes on the cat (a tap on its button, or with bowDrag a drop on the cat).
local function chooseBow(v: Visit, cat: Cat, bowId: string)
	if v.stage ~= "fluffed" then
		return
	end
	-- (rareSteps) an Epic, Legendary or special cat gets a spritz of perfume before the photo. The step is named
	-- before the stage moves, so the bar goes from the bow to the perfume and never shows the photo first.
	-- (sprayFirst) not when he had it before the bow
	local spritz = v.spritz ~= nil
		and LiveFlags.isOn(LaterStepRules.PERFUME_FLAG)
		and table.find(v.plan, require(Shared:WaitForChild("SprayFirstRules")).PLAN) == nil
	if spritz then
		v.spritz = 0
		v.step = LaterStepRules.PERFUME
	end
	setStage(v, "styled")
	BowGuide.hide(cat.model) -- (bowGuide) the outline goes as the bow goes on
	-- the tier in use decides the look (switch bowTiers); the plain bow while that tier's model is not in the place
	local tier = Players.LocalPlayer:GetAttribute(BowRules.ATTRIBUTE)
	local look = if LiveFlags.isOn(BowRules.FLAG)
		then BowRules.lookId(bowId, BowRules.clean(tier))
		else bowId
	if
		not (look ~= bowId and BowFit.wear(cat.model, look, CAT_SCALE))
		and not BowFit.wear(cat.model, bowId, CAT_SCALE)
	then
		cat.bow.Color = BOW_COLORS[bowId] or BUTTON_COLOR
		show(cat.bow, true)
		cat.bow.CanQuery = false
	end
	for _, button in v.bowButtons do
		show(button, false)
	end
	if spritz then
		dropPress() -- the tap or drag that chose the bow does not start the hold
		ScrubController.beatStart(v, cat)
	else
		showCamera(v, true)
		ScrubController.snapSoon(v)
	end
	-- (bowInPictures) the bow he wears now, for his pictures: the model BowFit put on, else the colour picked
	local BowWornRules = require(Shared:WaitForChild("BowWornRules"))
	v.worn = if LiveFlags.isOn(BowWornRules.FLAG)
		then (BowWornRules.worn(cat.model) or bowId)
		else nil
	Moments.BowChosen:Fire(cat.model, bowId)
	report("RequestPickBow", v, bowId)
end

-- (bowDrag) Is a bow let go along `ray` over the cat: the ray hits him, or passes within his box's half width.
local function overCat(v: Visit, cat: Cat, ray: Ray): boolean
	if cast(ray, v.catParams) then
		return true
	end
	local box, size = cat.model:GetBoundingBox()
	local toBox = box.Position - ray.Origin
	local along = math.max(toBox:Dot(ray.Direction.Unit), 0)
	local miss = (toBox - ray.Direction.Unit * along).Magnitude
	return miss <= math.max(size.X, size.Y, size.Z) / 2
end

-- A tap on a bow or the camera. True when the press landed on one, so it does not also start a stroke.
local function tapButton(v: Visit, input: InputObject): boolean
	local cat = v.cat
	local ray = pointerRay(input)
	local result = if ray and cat then cast(ray, v.buttonParams) else nil
	if
		not result
		and cat
		and ray
		and v.stage == "styled"
		and v.step == nil
		and v.camera.CanQuery
		and LiveFlags.isOn("photoTap")
		and not ScrubController.pad.key(input)
	then
		-- (switch photoTap, issue 3330; Derek: "make the area of click forgiving") a tap or click that misses the
		-- camera's box but lands within PhotoTapRules.reach of it on the screen, and not on the cat, takes the photo
		local rules = require(Shared:WaitForChild("PhotoTapRules"))
		local screen = Workspace.CurrentCamera
		local away =
			require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("PhotoTap")).away(
				v.camera,
				Vector2.new(input.Position.X, input.Position.Y)
			)
		if
			screen
			and away
			and rules.takes(
				away,
				screen.ViewportSize.X,
				screen.ViewportSize.Y,
				cast(ray, v.catParams) ~= nil
			)
		then
			ScrubController.snap(v)
			return true
		end
	end
	if not result or not cat then
		return false
	end
	local part = result.Instance
	local bowId = part:GetAttribute("BowId")
	if
		v.stage == "fluffed"
		and type(bowId) == "string"
		and BowDrag.on()
		and ray
		and (
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		)
	then
		-- (bowDrag, #889) a finger or the mouse picks the bow up; it is chosen when let go over the cat
		BowDrag.begin(part, bowId, ray, placeBow)
		activeInput = input
		holdCamera(input.UserInputType == Enum.UserInputType.Touch)
		holdControls(input.UserInputType == Enum.UserInputType.Touch)
	elseif v.stage == "fluffed" and type(bowId) == "string" then
		chooseBow(v, cat, bowId)
	elseif v.stage == "styled" and v.step == nil and part == v.camera then
		ScrubController.snap(v)
	end
	return true
end

-- (switch bowEasy, issue 5397) A press on the cat while the one bow or the camera waits puts the bow on, or takes the
-- photo. True when it did.
ScrubController.bowSince = 0 -- when the bows last showed
function ScrubController.catPress(v: Visit, ray: Ray?): boolean
	local rules = require(Shared:WaitForChild("BowEasyRules"))
	local cat = v.cat
	if
		not LiveFlags.isOn(rules.FLAG)
		or cat == nil
		or ray == nil
		or v.steppedOut
		or v.step ~= nil
		or not cast(ray, v.catParams)
	then
		return false
	end
	if v.stage == "fluffed" then
		local bow, shown = ScrubController.waitingBow()
		local bowId = if bow then bow:GetAttribute("BowId") else nil
		if
			shown == 1
			and type(bowId) == "string"
			and rules.ready(os.clock() - ScrubController.bowSince)
		then
			chooseBow(v, cat, bowId)
			return true
		end
	elseif v.stage == "styled" and v.camera.CanQuery then
		local PhotoTap = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("PhotoTap"))
		if rules.ready(PhotoTap.waited()) then
			ScrubController.snap(v)
			return true
		end
	end
	return false
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
		or ScrubController.pad.key(input) -- the right trigger; (padWash) A too while the wash hand shows
end

-- (padTidy) the result card is up (its strip leaves the next wash in view)
function ScrubController.recapUp(): boolean
	local recap = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Recap"))
	return recap.isOpen() and not recap.stripShown()
end

-- (padWash, issue 3262) Once a frame: whether the gamepad's wash hand shows (a cat in the close-up, the player not
-- stepped out, no window open, the last input a gamepad) and where the cat is, for its first place.
function ScrubController.padTick(dt: number)
	local v = visit
	local cat = if v then v.cat else nil
	local closeUp = v ~= nil and cat ~= nil and WashView.active()
	local want = ScrubController.pad.wants(closeUp, v ~= nil and v.steppedOut)
	if want and LiveFlags.isOn("padTidy") and ScrubController.recapUp() then
		want = false -- (padTidy, issue 5132) no hand and no hints on the result card
	end
	local active = activeInput
	ScrubController.pad.pressed(active ~= nil and ScrubController.pad.key(active))
	-- (padGaps, issue 3707) the part of the wash for the hand's guide, and the next claw for the hand to ease onto
	local phase: string? = nil
	local aim: Vector2? = nil
	local aimWorld: Vector3? = nil
	if want and v ~= nil and LiveFlags.isOn("padGaps") then
		phase = ScrubController.pad.phase(v.step, v.stage)
		if phase == "claws" then
			local claw = ScrubController.nextClaw()
			if claw then
				aimWorld = claw
				aim = onScreen(claw)
			end
		elseif phase == "bow" and LiveFlags.isOn("padBow") then
			-- (padBow, issue 5113) one press picks a bow on a gamepad, and the hand goes to it by itself
			local bow = ScrubController.waitingBow()
			if bow then
				phase = "bowPress" -- PadCursorRules.BOW
				aimWorld = bow.Position
				aim = onScreen(bow.Position)
			end
		end
	end
	if want and ScrubController.beating(v) then
		phase = "beat" -- (perfumeBeat) PadCursorRules.BEAT: the hand hides, the circles need no aiming
	end
	ScrubController.pad.tick(
		dt,
		want,
		if want and cat then onScreen(cat.model:GetPivot().Position) else nil,
		phase,
		aim,
		aimWorld
	)
end

local function release()
	dropPress()
end

-- When the finger lifts and less mud faces the camera than the reveal still needs, the cat turns in the tub
-- (about its seat) so the middle of the mud that is hidden from it faces the camera (ScrubRules.turnToShow). Then the first scrub finishes from the
-- spawn side without walking round the tub. Behind the switch scrubTurn.
local function turnToShow(v: Visit, cat: Cat)
	local camera = Workspace.CurrentCamera
	if
		not LiveFlags.isOn(TURN_FLAG)
		or v.stage ~= "dirty"
		or turningCat ~= nil
		or camera == nil
	then
		return
	end
	if ScrubController.sureOn() then
		return -- (turnSure, issue 4019) the clean side look owns the scrub's turns: only once the side is clean
	end
	local centre = cat.model:GetPivot().Position
	-- (mudSight, issue 1828) `blocked`: the patches a press from here cannot reach, which are not mud he can see
	local offsets, started, blocked = ScrubController.mudLeft(v, cat)
	if not ScrubController.mayTurn(v) then
		return
	end
	-- (turnWait, issue 1691) he stays while mud the player can see is part rubbed: a lift between two passes no
	-- longer swings it round the back
	if
		LiveFlags.isOn(ScrubRules.TURN_WAIT_FLAG)
		and ScrubRules.workingOn(offsets, started, camera.CFrame.Position - centre, blocked)
	then
		return
	end
	local yaw = ScrubRules.turnToShow(
		offsets,
		camera.CFrame.Position - centre,
		if LiveFlags.isOn(WashMeter.FLAG)
			then math.max(0, WashMeter.needed(v.scrub.total) - v.scrub.clearedCount)
			else ScrubRules.patchesNeeded(v.scrub),
		blocked
	)
	if yaw == nil then
		return
	end
	turnBy(v, cat, yaw)
end

-- (mudTurnNow, issue 1265) Derek: "it shouldn't wait for you to let go of mouse it should just do it when that
-- side is fully clean". Called as the pointer scrubs: the moment no mud is left on the side the camera sees and
-- some is left round the back (ScrubRules.sideClean), he turns to bring the middle of it round, still held.
local function turnWhenClean(v: Visit?)
	local cat = if v then v.cat else nil
	local camera = Workspace.CurrentCamera
	if
		v == nil
		or cat == nil
		or camera == nil
		or v.stage ~= "dirty"
		or v.shaking ~= nil
		or turningCat ~= nil
		or not LiveFlags.isOn(NOW_FLAG)
		or ScrubController.sureOn() -- (turnSure, issue 4019) the clean side look turns him, by its own rules
	then
		return
	end
	local centre = cat.model:GetPivot().Position
	-- (mudSight, issue 1828) mud a press from here cannot reach is not on the side in view
	local offsets, _, blocked = ScrubController.mudLeft(v, cat)
	local toCamera = camera.CFrame.Position - centre
	if not ScrubController.mayTurn(v) or not ScrubRules.sideClean(offsets, toCamera, blocked) then
		return
	end
	local yaw = ScrubRules.turnToShow(offsets, toCamera, #offsets, blocked)
	if yaw then
		turnBy(v, cat, yaw)
	end
end

-- (turnClean, issue 3788) From the Heartbeat: every ScrubRules.CLEAN_EVERY of the scrub, finger down or not, he turns
-- to show mud left round the back once no mud the player can reach is left on the side in view. Before, that turn was
-- tried only on a pointer move and dropped for good inside SIGHT_GAP of the last turn. A field: near 200 locals.
-- (turnSure, issue 4019) With that switch on the look is TurnSureRules' (sureLook): the old one could turn by
-- nothing, and held him at the front for mud at the water line or mud rubbed nearly see-through.
ScrubController.cleanLookAt = -math.huge
function ScrubController.cleanTurnTick(v: Visit?)
	local cat = if v then v.cat else nil
	local camera = Workspace.CurrentCamera
	if
		v == nil
		or cat == nil
		or camera == nil
		or v.stage ~= "dirty"
		or v.scrub.revealed
		or v.shaking ~= nil
		or turningCat ~= nil
	then
		return
	end
	local now = os.clock()
	if not ScrubRules.cleanTurnDue(now, ScrubController.cleanLookAt, v.sight.turnAt) then
		return
	end
	ScrubController.cleanLookAt = now
	local eye = ScrubController.eye(camera)
	if eye == nil then
		return -- (faceFront) the close-up is not up yet
	end
	if ScrubController.sureOn() then
		ScrubController.sureLook(v, cat, eye)
		return
	end
	if not LiveFlags.isOn(ScrubRules.CLEAN_FLAG) then
		return
	end
	local centre = cat.model:GetPivot().Position
	local offsets, _, blocked = ScrubController.mudLeft(v, cat)
	local toCamera = eye - centre
	if not ScrubRules.sideClean(offsets, toCamera, blocked) then
		return
	end
	local yaw = ScrubRules.turnToShow(offsets, toCamera, #offsets, blocked)
	if yaw then
		turnBy(v, cat, yaw)
	end
end

-- Studio only, for Sync-Agent's runs: a test sets the Workspace attribute TEST_STEP_ATTRIBUTE (from the server or the
-- client) and the drag the current step needs is finished through the same paths a finger takes: every mud patch is
-- rubbed off, the brush strokes run out, the Bubble Bath's swirl ends or each long-clawed paw is clipped. Taps (a bow,
-- the photo camera) are left to the test. RunService:IsStudio() gates it, so a published game never listens.
local TEST_STEP_ATTRIBUTE = "CleanACat_TestStep"

local function testFinishStep()
	local v = visit
	local cat = if v then v.cat else nil
	if v == nil or cat == nil then
		return
	end
	if v.step == "dry" then
		ScrubController.dryDone(v, cat) -- (dryHold, issue 3327)
		return
	end
	if v.step == LaterStepRules.PERFUME then
		v.spritz = LaterStepRules.PERFUME_SECONDS
		ScrubController.sprayDone(v, cat)
	elseif v.step == "claws" then
		for _, paw in cat.paws do
			if not paw.clipped then
				clipPaw(v, cat, paw)
			end
		end
	elseif v.step == "smell" then
		swirlAt(v, cat, WashPace.SLOW.swirlTravel * 2)
	elseif v.stage == "dirty" then
		turningCat = nil
		for _ = 1, 100 do
			if v.cat ~= cat or v.stage ~= "dirty" or v.scrub.revealed then
				break
			end
			for _, piece in cat.mud do
				-- (scrubSpot) as a touch on the piece itself: its middle may lie off its own parts
				rubAt(v, cat, piece.position, ScrubRules.MAX_RUB_PER_STEP, piece.parts[1])
			end
		end
	elseif LaterStepRules.canBrush(v.stage, v.step, #v.later, v.brushLast) then
		for _ = 1, v.brushStrokes do
			if v.cat ~= cat or v.stage ~= "clean" then
				break
			end
			v.lastStrokeAt = -math.huge
			brushAt(v, cat, STROKE_TRAVEL)
		end
	end
end

-- (scrubGrit, issue 2600) The share of mud cleared at which the rest pops off.
function ScrubController.revealShare(): number?
	local Fair = require(Shared:WaitForChild("ScrubFairRules")) -- (scrubFair, issue 3145) at the bar's own full mark
	return Fair.reveal(LiveFlags.isOn(Fair.FLAG), LiveFlags.isOn(ScrubRules.GRIT_FLAG))
end

-- A new dirty cat in the tub (the server's cat `catId`): the last cat goes and a fresh copy sits down.
local function startCat(v: Visit, asset: Model, seat: CFrame, catId: number, dirt: number?)
	local old = v.cat
	if old then
		BrushShine.untrack(old.model)
		old.model:Destroy()
	end
	local cat = buildCat(asset, v.folder, seat, dirt)
	v.cat = cat
	v.front = seat
	v.away = false -- a new cat sits in the tub
	WashView.frame(nil, cat.model)
	v.steppedOut = false
	local marker = v.marker
	v.marker = nil
	if marker then
		marker:Destroy()
	end
	v.catParams.FilterDescendantsInstances = { cat.model }
	v.catId = catId
	-- (switch meterFresh, issue 1317) the last cat's finished scrub, held bar and shake are cleared before the stage
	-- is set, so the meter opens on the new cat's empty first step, not the last cat's "Squeaky clean!"
	if LiveFlags.isOn(METER_FRESH_FLAG) then
		v.scrub = ScrubRules.newState(#cat.mud, ScrubController.revealShare())
		v.held = nil
		v.shaking = nil
	end
	setStage(v, "dirty")
	v.scrub = ScrubRules.newState(#cat.mud, ScrubController.revealShare())
	v.strokes = 0
	v.fairBank = 0
	v.strokeTravel = 0
	v.lastStrokeAt = -math.huge
	v.needs, v.locked = {}, {}
	v.mascot = false
	v.slow = false
	v.long = false
	v.spritz = nil
	v.work = nil
	v.sides = {} -- each cat's steps turn anew: before, only the first cat of a stay at the tub turned
	armLater(v, cat)
	for _, button in v.bowButtons do
		show(button, false)
	end
	showCamera(v, false)
	if #cat.mud == 0 then
		reveal(v, cat) -- a cat with no mud goes straight to the brush
	end
	ScrubController.lowWater() -- (scrubReach) see-through water over this cat's paw mud
end

-- The known needs in a list from the server, in order.
local function needArray(raw: unknown): { string }
	local out: { string } = {}
	if type(raw) == "table" then
		for _, need in raw :: { unknown } do
			if
				type(need) == "string"
				and CatRules.NEED_STATION[need]
				and not table.find(out, need)
			then
				table.insert(out, need)
			end
		end
	end
	return out
end

-- Needs as one comma separated attribute ("mud,tangles,wet") for need icons to read; only known needs pass.
local function needList(raw: unknown): string
	return table.concat(needArray(raw), ",")
end

-- A fresh copy of Model-Agent's photo camera, standing beside the tub with its lens on the tub's middle, not yet
-- shown (showCamera parents it). Nil when the model is missing: the placeholder block stays.
local function buildPhotoCamera(): Model?
	local asset = ReplicatedStorage:FindFirstChild("Assets")
	local found = if asset then asset:FindFirstChild(PHOTO_ASSET) else nil
	if found == nil or not found:IsA("Model") then
		return nil
	end
	local model = (found :: Model):Clone() :: Model
	model.Name = "PhotoCamera"
	local tub = SpaLayout.tubSpot()
	local base = (tub * photoSpot()).Position
	local middle = Vector3.new(tub.Position.X, base.Y, tub.Position.Z)
	model:PivotTo(CFrame.lookAt(base, middle))
	for _, part in partsOf(model) do
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false -- only the tap box over it takes the tap
	end
	return model
end

-- The tub, built once per visit: as the spa opens, so the opening's trail leads to a tub and not an empty rug
-- (Sync-Agent's playtest of Derek's dev notes), or with the first cat. Returns where a cat sits in it.
local function ensureTub(v: Visit): CFrame
	-- (switch tubLook, issue 1864) the tub is made of the spa's tub look, which the server keeps on the player
	-- (TubLookService). A new look is taken up here, between cats, so a tub never changes under a cat. Required
	-- here because this file's top level has no local to spare.
	local TubLookRules = require(Shared:WaitForChild("TubLookRules")) :: any
	local want: string = TUB_ASSET
	if LiveFlags.isOn(TubLookRules.FLAG) then
		-- The look arrives with the save, a moment after joining. The opening builds its tub at once, so wait a
		-- little for it and then build the start look: a new player's first tub is the tin one and does not change
		-- before their eyes in the first minute.
		local owner = Players.LocalPlayer
		local waitUntil = os.clock() + TubLookRules.LOOK_WAIT
		while
			v.seat == nil -- only before the visit's first tub: a later cat never waits
			and owner:GetAttribute(TubLookRules.ATTRIBUTE) == nil
			and os.clock() < waitUntil
			and visit == v
		do
			task.wait(0.1)
		end
		local look = owner:GetAttribute(TubLookRules.ATTRIBUTE)
		want = TubLookRules.asset(if look == nil then TubLookRules.START else look, hasAsset)
	end
	local built = v.seat
	if built and v.tubAsset == want then
		return built
	end
	local tub = findAsset(want) -- may wait for the asset
	local already = v.seat
	if already and v.tubAsset == want then
		return already -- the other caller built it while this one waited
	end
	if visit ~= v then
		return SpaLayout.tubSpot() * CFrame.new(0, SEAT_HEIGHT, 0) -- the visit ended while waiting: build nothing
	end
	if already then
		-- a tub of another look stands: swap it, or keep it when the new look's model is not there
		if tub == nil then
			return already
		end
		local old = clearView.tub
		if old then
			old:Destroy()
		end
	end
	local seat = if tub
		then buildTub(tub, v.folder)
		else SpaLayout.tubSpot() * CFrame.new(0, SEAT_HEIGHT, 0)
	v.seat = seat
	v.tubAsset = want
	if clearView.tub then
		clearView.tub:SetAttribute(TubLookRules.MODEL_ATTRIBUTE, want) -- (buildInstant) BuildScene waits for it
	end
	if already == nil then
		v.cameraModel = buildPhotoCamera()
	end
	return seat
end

-- (issue 2069) The room tub takes up a new look as the build ends, not only before the next cat: with no cat in
-- it the tub is swapped at once (Effects/LaunchFx gives the reveal), with one in it when the cat has left.
function ScrubController.retub(v: Visit)
	local TubLookRules = require(Shared:WaitForChild("TubLookRules")) :: any
	if visit ~= v or not LiveFlags.isOn(TubLookRules.FLAG) or not v.tubAsset then
		return
	end
	local look = Players.LocalPlayer:GetAttribute(TubLookRules.ATTRIBUTE)
	if look == nil then
		return
	end
	local want: string = TubLookRules.asset(look, hasAsset)
	if TubLookRules.swapNow(v.tubAsset, want, v.cat ~= nil) then
		ensureTub(v)
	end
end

local function onCatReady(
	rawId: unknown,
	rawKind: unknown,
	rawNeeds: unknown,
	rawLocked: unknown,
	rawStray: unknown,
	rawStrokes: unknown,
	rawDirt: unknown,
	rawSlow: unknown,
	rawLong: unknown
)
	local v = visit
	if not v or type(rawId) ~= "number" then
		return
	end
	-- A customer's cat is its own kind, the opening's kitten is Suds (or his stand-in until his models are in);
	-- anything else is the prototype's cat.
	local mascot = rawKind == SudsRules.NAME
	local kind = if type(rawKind) == "string" and (mascot or CatRules.rarityOf(rawKind))
		then rawKind
		else nil
	local asset = findAsset(
		if mascot
			then SudsRules.asset("_Dirty_Sit", hasAsset)
			elseif kind then `CleanACat_Cat_{kind}_Dirty_Sit`
			else CAT_ASSET
	)
	if not asset or visit ~= v then
		return
	end
	local seat = ensureTub(v)
	if visit ~= v then
		return
	end
	release()
	-- the dirt level (switch dirtLevels) trims only a customer's cat or a stray, never the kitten
	startCat(v, asset, seat, rawId, if kind and not mascot then DirtRules.clean(rawDirt) else nil)
	v.long = rawLong == true -- (washThorough) not one of a new save's first cats
	v.slow = rawSlow == true -- (starterSlow) the server's call for this cat
	v.dried = nil -- (recapDryWord) set again only if this cat sits on the dryer
	v.worn = nil -- (bowInPictures) set again at this cat's bow step
	if v.dry ~= nil then
		-- (dryHold, issue 3327) a new cat while the last one's dry still waited: the dryer goes with him
		v.dry = nil
		v.dryAt = nil
		ScrubController.dryPatches().stop()
		require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("HandDryer")).stop()
	end
	-- (recapBeforeAfter) the level he came in at: a cat with no level (dirtLevels off, the kitten) is as dirty as any
	v.arrived = if LiveFlags.isOn("recapBeforeAfter")
		then (DirtRules.clean(rawDirt) or DirtRules.LEVELS)
		else nil
	-- the server's count; anything odd falls back to the hand brush's
	v.brushStrokes = if type(rawStrokes) == "number"
			and rawStrokes == math.floor(rawStrokes)
			and rawStrokes >= 1
			and rawStrokes <= WashPace.MAX_STROKES
		then rawStrokes
		else SpaRules.BRUSH_STROKES
	local cat = v.cat
	if cat then
		v.needs, v.locked = needArray(rawNeeds), needArray(rawLocked)
		v.mascot = mascot
		-- (rareSteps) an Epic, Legendary or special cat gets the perfume after its bow
		-- (dirtSteps, issue 3804) and any cat at the top dirt level
		-- (firstEpic, issue 4732) but not a new player's first customer's: his wash stays as short as a common cat's
		local firstEpic = require(Shared:WaitForChild("FirstEpicRules"))
		-- (perfumeBeat) one rule for the device and the server, which pays for the perfume's circles
		v.spritz = if require(Shared:WaitForChild("PerfumeBeatRules")).stepFor(
				kind,
				DirtRules.clean(rawDirt),
				mascot,
				firstEpic.isCat(
					LiveFlags.isOn(firstEpic.FLAG),
					Players.LocalPlayer:GetAttribute(firstEpic.ATTRIBUTE),
					kind
				),
				LiveFlags.isOn
			)
			then 0
			else nil
		armLater(v, cat)
		if visit == v then
			updateWashView(v) -- now that it is known whether this is Suds: the Walk button never shows for him
		end
	end
	if cat and kind then
		-- For the need icons (UI): which cat, what it needs and which needs wait on a station not built yet.
		cat.model:SetAttribute("Customer", rawStray ~= true and not mascot)
		cat.model:SetAttribute("Stray", rawStray == true)
		cat.model:SetAttribute("Mascot", mascot)
		cat.model:SetAttribute("Needs", needList(rawNeeds))
		cat.model:SetAttribute("LockedNeeds", needList(rawLocked))
		if visit == v then
			updateWashView(v) -- (giveUp) a stray is known now: the Give up button is not for it
		end
	end
end

-- Puts the cat back to the server's stage after a step the server refused or never got, so the player can redo
-- that step instead of being stuck.
local function rollBack(v: Visit, cat: Cat, stage: SpaRules.Stage, strokes: number)
	release()
	if v.step == LaterStepRules.PERFUME then
		v.step = nil -- (rareSteps) the perfume comes again after the bow is picked again
	end
	if v.step == "dry" then
		-- (dryHold, issue 3327) rolled back out of the dry: it comes again after the brush is done again
		v.step = nil
		v.dry = nil
		v.dryAt = nil
		ScrubController.dryPatches().stop()
		require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("HandDryer")).stop()
	end
	setStage(v, stage)
	v.strokes = math.clamp(strokes, 0, v.brushStrokes)
	v.strokeTravel = 0
	local gone = SpaRules.tanglesGone(v.strokes, #cat.tangles, v.brushStrokes)
	for index, piece in cat.tangles do
		if index > gone then
			showPiece(piece, true)
		end
	end
	setWet(cat, if stage == "clean" then wetAfter(v, v.strokes) else 0)
	hideFluff(cat)
	if stage ~= "fluffed" and not (v.brushLast and stage == "clean") then
		-- back before the fluff: the bath and the claws come again after it. (stepOrder) Back to the brush alone
		-- they do not: they were done before it, and the server never counted them.
		armLater(v, cat)
	end
	BowFit.remove(cat.model)
	BowGuide.hide(cat.model)
	show(cat.bow, false)
	cat.bow.CanQuery = false
	showCamera(v, false)
	for _, button in v.bowButtons do
		show(button, false)
	end
	if stage == "fluffed" then
		-- the same bows as the first time: with bowGuide on, only the one bow and its yellow outline (#1316)
		showBows(v, cat)
	end
end

-- The server's view of the cat after a report.
local function onCatStage(
	rawId: unknown,
	rawSeq: unknown,
	rawStage: unknown,
	rawStrokes: unknown,
	rawWaiting: unknown
)
	local v = visit
	-- An answer to an older report says nothing about the newer ones still on their way.
	if not v or rawSeq ~= reportSeq then
		return
	end
	answeredSeq = reportSeq
	local cat = v.cat
	if rawId ~= v.catId or not cat then
		-- The server has another cat or none: ask for one. RequestCat has its own rate limit on the server.
		release()
		Remotes.event("RequestCat"):FireServer()
		return
	end
	if type(rawStage) ~= "string" then
		return
	end
	local serverRank = SpaRules.STAGE_ORDER[rawStage]
	local clientRank = SpaRules.STAGE_ORDER[v.stage]
	if serverRank == nil or clientRank == nil then
		return
	end
	if rawStage == "styled" and v.stage == "styled" and rawWaiting == false then
		-- (rareSteps) not while the perfume is still to do: this is also the answer to the bow pick, and the camera
		-- shows when the perfume ends
		if v.step == nil then
			showCamera(v, true) -- the server could not pay yet; tap again
		end
		return
	end
	if serverRank >= clientRank then
		return
	end
	if rawStage == "dirty" then
		release()
		Remotes.event("RequestCat"):FireServer()
		return
	end
	rollBack(
		v,
		cat,
		rawStage :: SpaRules.Stage,
		if type(rawStrokes) == "number" then rawStrokes else 0
	)
end

-- The naming moment (#285): the clean Suds model's collar (a child Model ending _Collar, Model-Agent) goes onto the
-- kitten in the same place, scaled like the cat. Nothing to wear while only the stand-in is in the place.
local function wearCollar(cat: Cat)
	local clean = findAsset(SudsRules.asset("_Sit", hasAsset))
	if clean == nil then
		return
	end
	local source: Model? = nil
	for _, child in clean:GetDescendants() do
		if child:IsA("Model") and string.sub(child.Name, -7) == "_Collar" then
			source = child :: Model
			break
		end
	end
	if source == nil then
		return
	end
	local offset = clean:GetPivot():ToObjectSpace(source:GetPivot())
	local scale = cat.model:GetScale() / clean:GetScale()
	local collar = source:Clone()
	collar:ScaleTo(collar:GetScale() * scale)
	collar:PivotTo(cat.model:GetPivot() * (offset - offset.Position + offset.Position * scale))
	for _, part in partsOf(collar) do
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
	end
	collar.Parent = cat.model
end

local function onPhotoPaid(rawId: unknown, _coins: unknown, _total: unknown, rawRecap: unknown)
	local v = visit
	local cat = if v then v.cat else nil
	if not v or not cat or rawId ~= v.catId or v.stage ~= "styled" then
		return
	end
	local recap = RecapRules.clean(rawRecap)
	if recap ~= nil and v.arrived ~= nil then
		recap.arrived = v.arrived -- (recapBeforeAfter) the client's own note, never from the network
	end
	if recap ~= nil and v.worn ~= nil then
		recap.worn = v.worn -- (bowInPictures) the client's own note, never from the network
	end
	if recap ~= nil and LiveFlags.isOn(RecapRules.DRY_WORD_FLAG) then
		recap.dried = v.dried == true -- (recapDryWord) the client's own note, never from the network
	end
	setStage(v, "done")
	showCamera(v, false)
	Moments.PhotoTaken:Fire(cat.model)
	if v.mascot then
		wearCollar(cat)
		Moments.SudsNamed:Fire(cat.model)
	end
	-- (washNoWait, issue 3126) the cat leaves as the print ends and the card is asked for at once
	local waits = require(Shared:WaitForChild("WashWaitRules"))
	local noWait = LiveFlags.isOn(waits.FLAG)
	local leave = waits.leave(
		noWait,
		LEAVE_SECONDS,
		if noWait
			then require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("PhotoFx")).left()
			else 0
	)
	nextCatThread = task.delay(leave, function()
		-- leaveOnTake: clearDoneCat already took the cat out and played its leave, so only the recap is left
		local takenEarly = visit == v and v.cat ~= cat and leftEarly[cat.model] == true
		if (visit ~= v or v.cat ~= cat) and not takenEarly then
			if LiveFlags.isOn(LEAVE_ON_TAKE_FLAG) then
				-- one line for Studio runs (issue 1185): why this cat got no walk-out or recap
				print(
					`ScrubController: cat {cat.model.Name} left with no recap ({if visit ~= v
						then "visit restarted"
						else "another cat in the tub"})`
				)
			end
			-- gone early: let go of the thread so leaving() reads false (Review-QA's nit on #399)
			if nextCatThread == coroutine.running() then
				nextCatThread = nil
			end
			return
		end
		-- A stray hops into the window; a customer's cat goes home. The prototype's cat just waits.
		if takenEarly then
			leftEarly[cat.model] = nil
		elseif cat.model:GetAttribute("Stray") == true then
			Moments.CatToWindow:Fire(cat.model)
		elseif cat.model:GetAttribute("Customer") == true then
			Moments.CatReturned:Fire(cat.model)
		end
		local gap = waits.toRecap(noWait, NEXT_CAT_SECONDS, LEAVE_SECONDS)
		if gap > 0 then
			task.wait(gap)
		end
		nextCatThread = nil
		local asked = false
		local function nextCat()
			-- taken early: the next cat is already on its way (the carry that cleared the tub)
			if not asked and visit == v and not takenEarly then
				asked = true
				Remotes.event("RequestCat"):FireServer()
			end
		end
		local handler = recapHandler
		if recap ~= nil and handler ~= nil and LiveFlags.isOn(RECAP_FLAG) then
			-- The tub stays empty until the player closes the card: a natural place to stop, with no countdown.
			-- If the card fails to show, the next cat comes anyway so the tub is never left empty for good.
			local failure = ""
			local ok = xpcall(handler, function(err: unknown)
				failure = tostring(err)
			end, recap, nextCat)
			if not ok then
				-- Leave a trace: a card that vanishes and a cat that comes early should never be silent (Review-QA).
				warn(`ScrubController: the recap card failed to show, next cat now: {failure}`)
				nextCat()
			end
		else
			nextCat()
		end
	end)
end

-- A customer's cat is being carried in (switch customerCarry, CarryController): the last washed cat leaves the tub
-- now rather than when the next one is put in (Sync-Agent's run on 542efbc: clean Suds sat in the tub through the
-- carry while also on his bed). A customer's cat has gone home by then; Suds and the prototype's cat had waited.
local function clearDoneCat()
	local v = visit
	local cat = if v then v.cat else nil
	if
		v == nil
		or cat == nil
		or v.stage ~= "done"
		or Players.LocalPlayer:GetAttribute(CarryRules.ATTRIBUTE) == nil
	then
		return
	end
	if nextCatThread ~= nil and LiveFlags.isOn(LEAVE_ON_TAKE_FLAG) then
		-- (switch leaveOnTake, issue 1185) still inside LEAVE_SECONDS: the cat leaves now, before it is removed
		-- (CatWalkOut walks a copy), and the late step still shows the recap card
		leftEarly[cat.model] = true
		if cat.model:GetAttribute("Customer") == true then
			Moments.CatReturned:Fire(cat.model)
		end
	end
	BrushShine.untrack(cat.model)
	cat.model:Destroy()
	v.cat = nil
	task.spawn(ScrubController.retub, v) -- (issue 2069) a look bought while this cat was in the tub shows now it has left
	v.catParams.FilterDescendantsInstances = {}
	for _, button in v.bowButtons do
		show(button, false)
	end
	showCamera(v, false)
	updateWashView(v)
end

-- (switch giveUp, issue 3363) The server sent the cat in the tub back to its owner: it leaves the tub now and the
-- visit waits for the next cat, as before the first one. Whatever the hands were doing is let go.
local function onCatGaveUp(rawId: unknown)
	local v = visit
	local cat = if v then v.cat else nil
	if v == nil or cat == nil or type(rawId) ~= "number" or rawId ~= v.catId then
		return
	end
	dropPress()
	release()
	BrushShine.untrack(cat.model)
	cat.model:Destroy()
	v.cat = nil
	v.step = nil
	v.away = false
	v.steppedOut = false
	local marker = v.marker
	v.marker = nil
	if marker then
		marker:Destroy()
	end
	v.catParams.FilterDescendantsInstances = {}
	for _, button in v.bowButtons do
		show(button, false)
	end
	showCamera(v, false)
	setStage(v, "waiting") -- the HUD's step bar, the wash view and the meter let go (updateWashView)
	task.spawn(ScrubController.retub, v)
end

-- (switch giveUp) The Give up button's confirmed tap: the server decides (RequestGiveUp); CatGaveUp follows.
function ScrubController.giveUp()
	local v = visit
	if v == nil or v.cat == nil or not giveUpShown then
		return
	end
	local GiveUpRules = require(Shared:WaitForChild("GiveUpRules")) :: any
	if not LiveFlags.isOn(GiveUpRules.SURE_FLAG) then
		Remotes.event("RequestGiveUp"):FireServer()
		return
	end
	-- (giveUpSure, issue 4169) the cat is named and the ask is sent again until the cat is gone: a lost or rate limited
	-- ask left the cat in the tub with nothing said. A newer tap's asks take over from an older tap's.
	local cat, id = v.cat, v.catId
	local mine = (ScrubController.giveUpAsks or 0) + 1
	ScrubController.giveUpAsks = mine
	local function ask(triesLeft: number)
		Remotes.event("RequestGiveUp"):FireServer(id)
		task.delay(GiveUpRules.RESEND_SECONDS, function()
			local same = ScrubController.giveUpAsks == mine and visit == v and v.cat == cat
			if GiveUpRules.asksAgain(same, giveUpShown, triesLeft) then
				ask(triesLeft - 1)
			end
		end)
	end
	ask(GiveUpRules.RESEND_TRIES)
end

-- Back into the close-up from a step out: the marker and the prompt go and the view comes back.
local function stepIn(v: Visit)
	if not v.steppedOut then
		return
	end
	v.steppedOut = false
	local marker = v.marker
	v.marker = nil
	if marker then
		marker:Destroy()
	end
	updateWashView(v)
end

-- The paw marker bobbing over the waiting cat and the tub's "Wash" prompt, on one invisible part over the seat.
local function buildMarker(v: Visit): BasePart
	-- over the cat where it sits: in the tub, or at a later step's station
	local cat = v.cat
	local seat = if cat
		then cat.model:GetPivot()
		else v.seat or SpaLayout.tubSpot() * CFrame.new(0, SEAT_HEIGHT, 0)
	local anchor =
		makePart("WashMarker", Vector3.new(1, 1, 1), BUTTON_COLOR, CFrame.new(seat.Position))
	anchor.Transparency = 1
	anchor.CanQuery = false
	anchor.CanTouch = false
	local board = Instance.new("BillboardGui")
	board.Name = "Paw"
	board.Size = UDim2.fromOffset(56, 56)
	board.StudsOffset = Vector3.new(0, MARKER_UP, 0)
	board.AlwaysOnTop = true
	board.Parent = anchor
	local box = Instance.new("Frame")
	box.Name = "IconBox"
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(1, 1)
	box.Parent = board
	Icons.draw(require(Shared:WaitForChild("PawLess")).icon("washMarker"), box) -- (pawLess) required here: no top level room
	TweenService:Create(board, MARKER_BOB, { StudsOffset = Vector3.new(0, MARKER_UP + 0.5, 0) })
		:Play()
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Wash"
	prompt.ActionText = "Wash"
	prompt.ObjectText = ""
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = WASH_PROMPT_REACH
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		if visit == v then
			stepIn(v)
		end
	end)
	prompt.Parent = anchor
	anchor.Parent = v.folder
	return anchor
end

-- The Walk button: the close-up is let go and the player has their camera and walking back, while the cat waits
-- in the tub with its stage kept. Nothing is sent to the server, and it never cancels or costs anything.
function ScrubController.stepOut()
	local v = visit
	if v == nil or not walkShown then
		return
	end
	release()
	v.steppedOut = true
	if v.marker == nil then
		v.marker = buildMarker(v)
	end
	updateWashView(v)
end

local function buildVisit(folder: Folder): Visit
	local bowButtons, camera = buildButtons(folder)
	local catParams = RaycastParams.new()
	catParams.FilterType = Enum.RaycastFilterType.Include
	catParams.FilterDescendantsInstances = {}
	local buttonParams = RaycastParams.new()
	buttonParams.FilterType = Enum.RaycastFilterType.Include
	local buttonList: { Instance } = { camera }
	for _, button in bowButtons do
		table.insert(buttonList, button)
	end
	buttonParams.FilterDescendantsInstances = buttonList
	return {
		folder = folder,
		seat = nil,
		cat = nil,
		bowButtons = bowButtons,
		camera = camera,
		cameraModel = nil,
		scrub = ScrubRules.newState(1),
		catParams = catParams,
		buttonParams = buttonParams,
		catId = nil,
		stage = "waiting",
		strokes = 0,
		brushStrokes = SpaRules.BRUSH_STROKES,
		strokeTravel = 0,
		lastStrokeAt = -math.huge,
		needs = {},
		locked = {},
		later = {},
		brushLast = false,
		split = false,
		plan = {},
		step = nil,
		suds = {},
		swirl = 0,
		lather = false,
		rinsing = false,
		rinsed = 0,
		rinseWet = 0,
		popped = {},
		sides = {},
		slow = false,
		long = false,
		spritz = nil,
		sideYaw = 0,
		front = nil,
		sight = {
			cat = nil,
			at = -math.huge,
			blocked = {},
			turnAt = -math.huge,
			stall = ScrubRules.newStall(),
		},
		shaking = nil,
		held = nil,
		heldUntil = 0,
		away = false,
		hold = nil,
		holdSince = 0,
		ring = nil,
		mascot = false,
		steppedOut = false,
		marker = nil,
		picked = nil,
		fairBank = 0,
		latherAt = 0,
	}
end

-- (switch tapRub, issue 5169) The press `input` is about to be let go: one that hardly moved on the cat was a tap, and in
-- the scrub, the foam and the brush it counts as a short rub where it landed (TapRubRules). Before, only a drag did
-- anything there, so a player who taps sat in front of a bar that never moved. Called before the press is dropped.
-- Fields, with the require inside: this file is near Luau's 200 locals.
ScrubController.tap = { moved = 0, at = -math.huge }
function ScrubController.tapped(v: Visit?, input: InputObject)
	local Tap = require(Shared:WaitForChild("TapRubRules"))
	local cat = if v then v.cat else nil
	local keep = ScrubController.tap
	local now = os.clock()
	if
		v == nil
		or cat == nil
		or v.shaking ~= nil
		or v.steppedOut
		or not Tap.counts(LiveFlags.isOn(Tap.FLAG), keep.moved, now - keep.at)
		or ScrubController.picking(v) ~= nil
	then
		return
	end
	local scrub = v.stage == "dirty" and v.step == nil
	local lather = v.step == "smell" and v.lather and not v.rinsing
	local brush = LaterStepRules.canBrush(v.stage, v.step, #v.later, v.brushLast)
	if not (scrub or lather or brush) then
		return
	end
	local ray = pointerRay(input)
	local hit = if ray then cast(ray, v.catParams) else nil
	if hit == nil then
		return
	end
	keep.at = now
	if v.held ~= nil and not scrub then
		v.held = nil -- the last step's full bar goes at this step's first work, as it does for a rub
	end
	if scrub then
		Moments.ScrubMove:Fire(cat.model, hit.Position, hit.Normal, Tap.TRAVEL / Tap.GAP)
		rubAt(v, cat, hit.Position, Tap.TRAVEL, hit.Instance)
	elseif lather then
		latherAt(v, cat, hit.Position, hit.Normal, Tap.TRAVEL)
	else
		lastHit = hit.Position
		brushAt(v, cat, Tap.TRAVEL, hit.Instance)
	end
	turnSide() -- (washSides) taps bring his other sides round too
end

local function enable()
	if enabled then
		return
	end
	enabled = true
	local folder: Folder = trove:Add(Instance.new("Folder"))
	folder.Name = "PH_SpaPrototype"
	local v = buildVisit(folder)
	visit = v
	folder.Parent = Workspace
	task.spawn(function()
		if visit == v then
			ensureTub(v)
		end
	end)

	trove:Connect(Remotes.event("CatReady").OnClientEvent, onCatReady)
	trove:Connect(Remotes.event("PhotoPaid").OnClientEvent, onPhotoPaid)
	trove:Connect(Remotes.event("CatStage").OnClientEvent, onCatStage)
	trove:Connect(Remotes.event("CatGaveUp").OnClientEvent, onCatGaveUp)
	-- (switch washPause, issue 1247) the server holds the line's bars only while the player keeps washing: a press or a
	-- drag on the wash tells it, at most once every BUSY_EVERY seconds (Design: the hold ends 20 s after the last)
	local BUSY_EVERY = 5
	local busyAt = -math.huge
	local function busy(v: Visit?)
		if v == nil or v.catId == nil or not LiveFlags.isOn("washPause") then
			return
		end
		local now = os.clock()
		if now - busyAt < BUSY_EVERY then
			return
		end
		busyAt = now
		Remotes.event("ReportWashBusy"):FireServer(v.catId)
	end
	-- (switch washTool, issue 2106) a mouse with no button down: the step's tool follows it during a hand step and
	-- the plain cursor hides (ToolOnCat). Over a button, outside a hand step or while a tool waits on the table, the
	-- tool goes and the cursor comes back.
	-- (switch pressHand, issue 2597) the same rest, on the cat with the step's tool and no button down, also tells the
	-- "hold to clean" hand where to press (restingOnCat), with or without washTool.
	local lastMouse: InputObject? = nil
	local function hover(input: InputObject, processed: boolean)
		local toolOn = LiveFlags.isOn(ToolOnCat.WASH_FLAG)
		-- (dryPatches) not in the damp dry: the pointer rests where he is dry by now, and the show-how finger, which
		-- waits for this hand, points at the wet place the dot is on
		local handOn = LiveFlags.isOn("pressHand") and not ScrubController.dryPatches().on()
		if not toolOn and not handOn then
			return
		end
		lastMouse = input
		local v = visit
		if ScrubController.beating(v) then
			ScrubController.restingOnCat:Fire(nil) -- (perfumeBeat) nothing to hold, and the bottle floats beside him
			return
		end
		if v and ScrubController.sprayRests(v) then
			toolOn = false -- (sprayFirst) the bottle floats until the first press, wherever the mouse is
		end
		local cat = if v then v.cat else nil
		local overButton = processed
		if not overButton then
			local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			for _, item in
				if gui then gui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y) else {}
			do
				if item:IsA("GuiButton") and item.Visible then
					overButton = true
					break
				end
			end
		end
		if
			not v
			or not cat
			or overButton
			or v.steppedOut
			or v.shaking
			or BowDrag.active()
			or (v.stage ~= "dirty" and v.stage ~= "clean" and v.step == nil)
			or ScrubController.picking(v) ~= nil
		then
			if toolOn and not ScrubController.clipStays(v) then -- (clipStay) the clipper stays by its claw
				ToolOnCat.hide()
			end
			ScrubController.restingOnCat:Fire(nil)
			return
		end
		local ray = pointerRay(input)
		local hit = if ray then cast(ray, v.catParams) else nil
		if toolOn and not ScrubController.clipStays(v) then -- (clipStay) the clipper stays by the next claw
			ScrubController.holdTool(v, cat, ray, hit, "mouse", false)
		end
		ScrubController.restingOnCat:Fire(
			if handOn and hit then Vector2.new(input.Position.X, input.Position.Y) else nil
		)
	end
	trove:Connect(UserInputService.InputBegan, function(input: InputObject, processed: boolean)
		-- `processed` is true for taps on buttons, the thumbstick and the jump button: those never scrub.
		local v = visit
		if isPress(input) then
			ScrubController.restingOnCat:Fire(nil) -- (pressHand) any press: the "hold to clean" hand goes
		end
		if not processed and isPress(input) and ScrubController.picking(v) ~= nil then
			-- (pickTool) a tool waits on the table: this press picks it (or wiggles a wrong one) and nothing else. Looked
			-- at before the one-press rule below, so a second finger can pick while the first still rests on the cat.
			busy(v)
			ScrubController.pickTool.press(input, pointerRay(input))
			return
		end
		if
			isPress(input)
			and (not processed or ScrubController.pad.key(input))
			and ScrubController.beatPress(v, input)
		then
			busy(v) -- (perfumeBeat, issue 4730) every press is the circles', also with a tool in a controller's hand
			return
		end
		if
			processed
			and v
			and v.cat
			and v.step == "claws"
			and ScrubController.pad.key(input)
			and snipOn()
			and ScrubController.finishOn()
		then
			-- (stepsFinish, issue 3163) R2 snips in the claw step even when a tool in the hand also took the press
			busy(v)
			snipTap(v, v.cat :: Cat, input)
			ScrubController.final.clawPress = input -- (brushHold)
			return
		end
		if processed or activeInput ~= nil or not isPress(input) or not v then
			if processed and v and activeInput == nil and isPress(input) then
				ScrubController.note("ui")
				-- (switch holdPauses, issue 3165) a press on a wash button (a tool, Clip, Spray) is working too
				if LiveFlags.isOn("holdPauses") then
					busy(v)
				end
			end
			return
		end
		busy(v)
		if tapButton(v, input) then
			ScrubController.note("button")
			return
		end
		if
			ScrubController.pad.active()
			and ScrubController.pad.key(input)
			and v.stage == "styled"
			and v.step == nil
			and v.cat
		then
			-- (padWash) the photo: a gamepad press anywhere takes it, the wash hand need not find the camera
			ScrubController.note("button")
			ScrubController.snap(v)
			return
		end
		if
			ScrubController.pad.active()
			and ScrubController.pad.key(input)
			and v.cat
			and LiveFlags.isOn("padBow")
		then
			-- (padBow, issue 5113) with one bow to pick a gamepad press anywhere picks it, as the photo's does
			local bow, shown = ScrubController.waitingBow()
			local bowId = if bow then bow:GetAttribute("BowId") else nil
			if shown == 1 and type(bowId) == "string" then
				ScrubController.note("button")
				chooseBow(v, v.cat :: Cat, bowId)
				return
			end
		end
		-- Only a press that lands on the cat scrubs or brushes; a press anywhere else stays a camera drag.
		local ray = pointerRay(input)
		if ScrubController.catPress(v, ray) then
			ScrubController.note("button")
			return
		end
		if v.steppedOut then
			-- stepped out (the Walk button): a tap on the waiting cat brings the close-up back, and does not scrub
			if ray and cast(ray, v.catParams) then
				stepIn(v)
			end
			return
		end
		if v.step == "claws" and snipOn() and v.cat then
			-- (clawSnip) a tap snips at once: no hold, and anywhere on the screen counts (the nearest claw)
			snipTap(v, v.cat :: Cat, input)
			ScrubController.slideFrom(input) -- (washTrim) a slide on from this press snips the claws it passes
			ScrubController.final.clawPress = input -- (brushHold) still held as the brush opens, it brushes
			return
		end
		-- (scrubReach, issue 1606) in the close-up the camera is fixed, so a press beside the cat is no camera drag:
		-- it scrubs once it slides onto him
		local onCat = ray ~= nil and cast(ray, v.catParams) ~= nil
		if
			(v.stage ~= "dirty" and v.stage ~= "clean" and v.step == nil)
			or not ray
			or not (onCat or (LiveFlags.isOn(ScrubRules.REACH_FLAG) and WashView.active()))
		then
			ScrubController.note("off")
			return
		end
		ScrubController.note(if onCat then "on" else "beside")
		ScrubController.final.press += 1 -- (washFinal) a new press: it may brush
		ScrubController.tap.moved = 0 -- (tapRub) and it has rubbed nothing yet
		activeInput = input
		holdCamera(input.UserInputType == Enum.UserInputType.Touch)
		holdControls(input.UserInputType == Enum.UserInputType.Touch)
		onPointer(input)
	end)
	trove:Connect(UserInputService.InputChanged, function(input: InputObject, processed: boolean)
		local active = activeInput
		if active == nil then
			if ScrubController.slide(input) then
				busy(visit) -- (washTrim, issue 3192) the claw step's held finger slid over a claw
			end
			if input.UserInputType == Enum.UserInputType.MouseMovement then
				hover(input, processed)
			end
			return
		end
		if active.UserInputType == Enum.UserInputType.Touch then
			-- Only the finger that started. A second finger on the thumbstick walks, unless scrubFeel pauses
			-- walking while a finger scrubs.
			if input == active then
				onPointer(input)
				turnSide() -- (washSides) half way, he turns to show another side
				turnWhenClean(visit)
				busy(visit)
			end
		elseif
			active.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		then
			onPointer(input)
			turnSide()
			turnWhenClean(visit)
			busy(visit)
		end
	end)
	trove:Connect(UserInputService.InputEnded, function(input: InputObject)
		if input == ScrubController.slideState.input then
			ScrubController.slideState.input = nil -- (washTrim) the claw step's finger lifted
		end
		if input == ScrubController.final.clawPress then
			ScrubController.final.clawPress = nil -- (brushHold)
		end
		if input == activeInput then
			ScrubController.tapped(visit, input) -- (tapRub, issue 5169) a tap counts as a short rub
			ScrubController.strokeEnded(visit) -- (washTrim, issue 3192) a brush swipe that ends counts
			local dropped = visit
			local droppedCat = if dropped then dropped.cat else nil
			if BowDrag.active() then
				-- (bowDrag) let go: on the cat the bow is chosen, anywhere else it flies home
				local bowId = BowDrag.finish(function(ray: Ray): boolean
					return dropped ~= nil
						and droppedCat ~= nil
						and overCat(dropped, droppedCat, ray)
				end)
				if bowId and dropped and droppedCat then
					chooseBow(dropped, droppedCat, bowId)
				end
			end
			release()
			local v = visit
			local cat = if v then v.cat else nil
			if v and cat then
				turnToShow(v, cat)
			end
			local mouse = lastMouse
			if mouse and input.UserInputType == Enum.UserInputType.MouseButton1 then
				hover(mouse, false) -- (washTool) the button let go: the tool stays at the pointer
			elseif
				input.UserInputType == Enum.UserInputType.Touch and LiveFlags.isOn("pressHand")
			then
				-- (pressHand) a phone has no hover: a finger that lifts on the cat mid hand step leaves the hand there
				-- until the next touch
				local ray = pointerRay(input)
				local handStep = v ~= nil
					and cat ~= nil
					and not v.steppedOut
					and not v.shaking
					and not BowDrag.active()
					and (v.stage == "dirty" or v.stage == "clean" or v.step ~= nil)
					and ScrubController.picking(v) == nil
					and not ScrubController.dryPatches().on() -- (dryPatches) as in hover
				ScrubController.restingOnCat:Fire(
					if handStep
							and v
							and ray
							and cast(ray, v.catParams)
						then Vector2.new(input.Position.X, input.Position.Y)
						else nil
				)
			end
		end
	end)
	-- When the app loses focus mid-scrub (a call, a swipe home), Roblox can skip that touch's InputEnded. Let go
	-- here so the camera and the controls are never left held and the next press can scrub.
	trove:Connect(UserInputService.WindowFocusReleased, release)
	-- (washTool, issue 2590) back in the window: the step's tool returns at the pointer at once, not only on the next
	-- move (deferred, so ToolOnCat has given the cursor back first)
	trove:Connect(UserInputService.WindowFocused, function()
		task.defer(function()
			local mouse = lastMouse
			if mouse and activeInput == nil then
				hover(mouse, false)
			end
		end)
	end)
	trove:Connect(Players.LocalPlayer:GetAttributeChangedSignal(CarryRules.ATTRIBUTE), clearDoneCat)
	if RunService:IsStudio() then
		trove:Connect(Workspace:GetAttributeChangedSignal(TEST_STEP_ATTRIBUTE), testFinishStep)
	end
	-- A held trigger has no pointer movement: the middle of the screen moves as the camera turns.
	for _, need in CatRules.LATER_NEEDS do
		trove:Connect(
			ReplicatedStorage:GetAttributeChangedSignal(
				LiveFlags.ATTRIBUTE_PREFIX .. WashDraft.NEED_FLAG[need]
			),
			function()
				dropLater(need)
			end
		)
	end
	-- the dirt levels switched off: a later step whose own switch is off goes too
	trove:Connect(
		ReplicatedStorage:GetAttributeChangedSignal(
			LiveFlags.ATTRIBUTE_PREFIX .. CatRules.DIRT_FLAG
		),
		function()
			for _, need in CatRules.LATER_NEEDS do
				dropLater(need)
			end
		end
	)
	trove:Connect(RunService.Heartbeat, function(dt: number)
		ScrubController.padTick(dt) -- (padWash) the gamepad's wash hand follows the left stick
		ScrubController.clawFollow(visit) -- (stepsFinish) the claw close-up follows a cat that moved
		ScrubController.clipKeep(visit) -- (clipStay, issue 3325) the clipper stays under the next claw
		ScrubController.brushOpens(lastMouse) -- (brushHold, issue 4728) a held press goes on as brushing
		ScrubController.cleanTurnTick(visit) -- (turnClean, issue 3788) he turns once the side in view is clean
		ScrubController.thoroughTick(visit) -- (washThorough, issue 5160) he faces the side that needs foam or water
		-- (rinseSlow, issue 1313) a finger held still on him keeps the shower spraying there
		local hold = rinseHold
		if hold then
			local hv = hold.v
			if
				visit ~= hv
				or hv.cat ~= hold.cat
				or not hv.rinsing
				or not stroking
				or not LiveFlags.isOn(RINSE_FLAG)
			then
				rinseHold = nil
			elseif os.clock() - (sprayedAt[hv] or 0) >= RINSE_GAP / 2 then
				ScrubController.holdStill(hv, hold.cat)
				rinseAt(hv, hold.cat, hold.point, hold.normal)
			end
		end
		local active = activeInput
		if active and ScrubController.pad.key(active) then
			onPointer(active)
			turnSide()
			turnWhenClean(visit)
		end
		-- the Pawdicure: a press held on a paw for CLAW_HOLD clips it
		local v = visit
		local cat = if v then v.cat else nil
		local paw = if v then v.hold else nil
		if
			v
			and cat
			and paw
			and active
			and v.step == "claws"
			and LaterStepRules.held(
				v.holdSince,
				os.clock(),
				-- (toolLevels) the Nail Clipper's level shortens the hold
				WashPace.pace(LiveFlags.isOn).clawHold / ScrubController.toolTimes("clawTimes")
			)
		then
			clipPaw(v, cat, paw)
		end
		-- (rareSteps) the perfume: a press held on the cat fills its bar in PERFUME_SECONDS, a puff of mist every
		-- PERFUME_PUFF; then the camera shows for the photo
		if v and cat and v.step == "dry" and v.dry ~= nil then
			-- (dryHold, issue 3327) the player's own dry: a press held on or near him blows and fills the bar in
			-- DryStepRules.HOLD_SECONDS; with no press at all for HELP_AFTER the dryer blows by itself (never with dryOwn)
			local rules = require(Shared:WaitForChild("DryStepRules"))
			local hand = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("HandDryer"))
			local blown: number = v.dry or 0
			local since: number? = v.dryAt
			local pressed = active ~= nil and stroking
			-- `since` nil: the help is under way and runs to the end unless the player takes over
			-- (drySlow, issue 3495) a longer hold, a longer wait before it helps, the coat drying as it fills
			local slow = LiveFlags.isOn(rules.SLOW_FLAG)
			-- (dryOwn, issue 4284) no help at all: only the player's press dries him
			local waited = if since then os.clock() - since else nil
			local patchy = ScrubController.dryPatches().on() -- (dryPatches) the damp places say how full the bar is
			local full = rules.holdSeconds(slow)
			if rules.blowing(pressed, waited, slow, LiveFlags.isOn(rules.OWN_FLAG)) then
				v.dryAt = if pressed then os.clock() else nil
				local spot = if pressed and lastHit then lastHit else cat.model:GetPivot().Position
				hand.blow(spot)
				local had = blown
				local times = ScrubController.toolTimes("dryTimes")
				if patchy then
					blown =
						ScrubController.dryTick(v, cat, spot, math.min(dt, 0.1) * times, had, full)
				else
					blown = rules.blowFor(blown, dt, slow, times)
				end
				v.dry = blown
				if slow then
					setWet(cat, rules.dryWet(blown))
					if rules.puffDue(had, blown) then
						-- the last drops blown off the fur (Effects keeps Less Sparkle)
						local Effects = require(script.Parent.Parent:WaitForChild("Effects")) :: any
						Effects.burst("shakeDroplets", spot)
					end
				end
				if rules.doneFor(blown, slow) then
					ScrubController.dryDone(v, cat)
				else
					syncMeter(v)
				end
			else
				hand.blow(nil)
				if patchy then
					ScrubController.dryTick(v, cat, nil, 0, blown, full)
				end
			end
		end
		ScrubController.beatTick(v, dt) -- (perfumeBeat, issue 4730) the perfume's circles
		ScrubController.sprayWait(v, active ~= nil) -- (sprayFirst, issue 3905) the bottle that waits by itself
		local held = if v then v.spritz else nil
		if
			v
			and cat
			and held
			and active
			and stroking
			and v.step == LaterStepRules.PERFUME
			and not v.beat
		then
			local now = LaterStepRules.spritz(held, dt)
			v.spritz = now
			if LaterStepRules.puffDue(held, now) then
				Moments.PerfumeSpritz:Fire(cat.model, lastHit or cat.model:GetPivot().Position)
			end
			if LaterStepRules.spritzDone(now) then
				ScrubController.sprayDone(v, cat)
			else
				syncMeter(v)
			end
		end
	end)

	trove:Add(function()
		if nextCatThread then
			task.cancel(nextCatThread)
			nextCatThread = nil
		end
	end)

	Remotes.event("RequestCat"):FireServer()
end

local function disable()
	if not enabled then
		return
	end
	enabled = false
	release()
	local ending = visit
	if ending and ending.beat then
		ScrubController.beats().stop() -- (perfumeBeat) the circles go with the visit
	end
	if ending and ending.cat then
		BrushShine.untrack(ending.cat.model) -- the folder and the cat go with the trove below
	end
	visit = nil
	clearView.low = false
	closeUp(nil) -- (clawSnip) the next view never opens on this cat's paw
	WashView.set(WASH_REASON, false)
	WashView.frame(nil)
	updateWashView(nil)
	trove:Clean()
	ScrubController.stageChanged:Fire(nil)
	syncMeter(nil)
end

local function refresh()
	if LiveFlags.isOn(FLAG) then
		enable()
	else
		disable()
	end
end

-- The HUD names of this cat's later steps, in order (none with no visit).
function ScrubController.plan(): { string }
	local v = visit
	return if v then table.clone(v.plan) else {}
end

-- The current visit's step (a later step's HUD name while one is under way), or nil with no visit (the switch is off).
function ScrubController.stage(): string?
	local v = visit
	return if v then hudStage(v) else nil
end

-- (switch ownerSpectateWash, issue 4754) The wash as Spa/WashShare sends it to the game's owner: the cat's model, the
-- step and the step list as the HUD names them, the bar, and the tool in the hand (nil while it waits on the table).
-- Nil with no cat, or while the player has stepped out. It only reads.
function ScrubController.watched(): {
	model: Model,
	away: boolean,
	stage: string,
	plan: { string },
	bar: string?,
	fill: number,
	tool: string?,
	low: boolean, -- (ownerSpectateDirt, issue 4755) the water is seen through for the mud on his paws
	shaking: boolean, -- he shakes a full bar's foam or water off
}?
	local v = visit
	local cat = if v then v.cat else nil
	if v == nil or cat == nil or v.steppedOut or v.stage == "waiting" then
		return nil
	end
	local tool: string? = nil
	if v.step == "dry" then
		tool = require(Shared:WaitForChild("DryStepRules")).TOOL
	elseif ScrubController.picking(v) == nil and hudStage(v) ~= "fluffed" then
		tool = ToolOnCat.modelFor(v.stage, LaterStepRules.toolStep(v.step, v.rinsing), ownsUpgrade)
	end
	return {
		model = cat.model,
		away = v.away,
		stage = hudStage(v),
		plan = v.plan,
		bar = meterStep,
		fill = if meterStep then meterFill else 0,
		tool = tool,
		low = clearView.low,
		shaking = v.shaking ~= nil,
	}
end

-- True from the photo until the cat leaves and the recap card (or the next cat's request) comes: the stage already
-- says "done", but the cat is still in the tub and the card is on its way, so no help bubble should show yet.
function ScrubController.leaving(): boolean
	return nextCatThread ~= nil
end

-- (switch doneBusy, issue 1210) True while a washed cat still sits in the tub after its photo and the player has not
-- been idle with it for DONE_IDLE_SECONDS: the next step (taking it out, the next customer) is still under way, so
-- the Check-in card and the ask line wait.
-- (switch doneBusy, issue 1217) True for the first DONE_IDLE_SECONDS after a customer reaches the door with their cat
-- for the player (CarryCat "door"), counted per customer from their arrival, so a long line never keeps the
-- Check-in card shut for good (Design-Agent).
local doorAt: number? = nil
function ScrubController.doorWaiting(): boolean
	local at = doorAt
	return at ~= nil
		and Players.LocalPlayer:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.DOOR
		and os.clock() - at < DONE_IDLE_SECONDS
end

function ScrubController.doneWaiting(): boolean
	local v = visit
	local at = doneAt
	return v ~= nil
		and v.stage == "done"
		and v.cat ~= nil
		and at ~= nil
		and os.clock() - at < DONE_IDLE_SECONDS
end

-- Where a cat sits in the tub: the tub's CatSeat once a cat has come, else its usual height over the tub's spot
-- (the opening's carried kitten is set down here, OpeningController).
function ScrubController.seatSpot(): CFrame
	local v = visit
	local seat = if v then v.seat else nil
	return seat or SpaLayout.tubSpot() * CFrame.new(0, SEAT_HEIGHT, 0)
end

-- The size a cat sits at in the tub (the sit body is scaled to it), so the opening's carried kitten lands at it and
-- never pops bigger as the tub's kitten appears (Sync-Agent's run on 0f020c9).
function ScrubController.seatScale(): number
	return CAT_SCALE
end

-- (pickTool) The wash as Spa/PickTool needs it, or nil when no hand step is near and no bows are coming: the visit's
-- folder and tub, the hand step now and whether its tool is picked, this wash's hand steps and each one's tool model.
-- One table, filled in again on each call.
function ScrubController.pickState(): typeof(ScrubController.pick.state)?
	local v = visit
	local cat = if v then v.cat else nil
	if v == nil or cat == nil then
		return nil
	end
	local step = ScrubController.handStep(v)
	-- hand steps under way or still to come (he dries before a later step); or the bows, which use the same table
	local hand = step ~= nil or (v.stage == LaterStepRules.at(v.brushLast) and #v.later > 0)
	if not hand and (v.stage ~= "fluffed" or v.mascot) then
		return nil
	end
	local pick = ScrubController.pick
	local state = pick.state
	local now = os.clock()
	if pick.cat ~= cat.model or now - pick.at >= 0.25 then
		pick.cat = cat.model
		pick.at = now
		state.tub = SpaLayout.tubSpot()
		local steps = ScrubController.pickRules.steps(
			v.scrub.total > 0,
			v.plan,
			(v.split or LiveFlags.isOn(LATHER.flag)) and LiveFlags.isOn(WashMeter.FLAG)
		)
		local models: { [string]: string } = {}
		local names: { string } = {}
		for _, name in steps do
			local model = if name == "scrub"
				then ToolOnCat.modelFor("dirty", nil, ownsUpgrade)
				elseif name == "brush" then ToolOnCat.modelFor("clean", nil, ownsUpgrade)
				elseif name == "lather" then ToolOnCat.modelFor(nil, "smell", ownsUpgrade)
				else ToolOnCat.modelFor(nil, name, ownsUpgrade)
			if model then
				models[name] = model
			end
			table.insert(names, `{name}={model or ""}`)
		end
		local key = table.concat(names, ",")
		if key ~= pick.key then
			pick.key = key
			state.steps = steps
			state.models = models
		end
	end
	state.folder = v.folder
	state.hand = hand
	state.step = step
	state.picked = step ~= nil and v.picked == step
	state.quiet = v.steppedOut
	state.teach = v.mascot
	return state
end

function ScrubController.Init(_controllers: { [string]: any }) end

function ScrubController.Start()
	-- (pickTool, issue 1752) Spa/PickTool shows the tools and takes the taps; the wash, the bar and the clock's report
	-- stay here. The server is told when a tool starts to wait and when it is picked (ReportToolPick), so the wait
	-- comes off the wash clock; the remote is looked up without a wait, since this runs inside a frame.
	local function tellPick(picked: boolean)
		local v = visit
		local remote = Remotes.folder():FindFirstChild("ReportToolPick")
		if v and v.catId and remote and remote:IsA("RemoteEvent") then
			remote:FireServer(v.catId, picked)
		end
	end
	ScrubController.pickTool.watch(ScrubController.pickState, {
		began = function(_step: string)
			tellPick(false)
		end,
		picked = function(step: string)
			local v = visit
			if v == nil or v.cat == nil or ScrubController.handStep(v) ~= step then
				return
			end
			v.picked = step
			if v.clawIdleAt ~= nil then
				v.clawIdleAt = os.clock() -- (clawSnip) the claw step's idle clock starts at the pick
			end
			tellPick(true)
			syncMeter(v)
		end,
		sync = function()
			syncMeter(visit)
		end,
	})
	Players.LocalPlayer:GetAttributeChangedSignal(CarryRules.ATTRIBUTE):Connect(function()
		doorAt = if Players.LocalPlayer:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.DOOR
			then os.clock()
			else nil
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG):Connect(refresh)
	Players.LocalPlayer:GetAttributeChangedSignal("TubLook"):Connect(function()
		if visit then
			task.defer(ScrubController.retub, visit) -- (issue 2069) swap the room tub now, after LaunchFx has seen the change
		end
	end)
	-- The plot placed or taken away: the tub moves to its new spot the way a switch flip does, by starting the
	-- visit again (the server resends a dirty cat as it is).
	local function restart()
		if enabled then
			disable()
			refresh()
		end
	end
	SpaLayout.changed(restart)
	-- The wash view's switch takes effect at once, on or off, for the cat in the tub now.
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WASH_FLAG)
		:Connect(function()
			updateWashView(visit)
		end)
	-- A reset clears every hold on the view (Spa/WashView); a cat still in the tub takes it back, once the new
	-- character is in (deferred, after WashView and ControlHold have cleared). Review-QA on #368.
	Players.LocalPlayer.CharacterAdded:Connect(function()
		task.defer(function()
			updateWashView(visit)
		end)
	end)
	-- (clawSnip) The switch is the rollback, so flipping it mid claw step must never strand the wash (Sync on #1319):
	-- off, the dots go, the camera leaves the paw and the ring and hold take over the paws still to do; on, the
	-- dots and the close-up come back for them.
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ClawSnipRules.FLAG)
		:Connect(function()
			local v = visit
			local cat = if v then v.cat else nil
			if v == nil or cat == nil or v.step ~= "claws" then
				return
			end
			local paw = nextPaw(cat)
			if snipOn() then
				dropPress()
				v.hold = nil
				ringPaw(v, nil)
				makeDots(v, cat)
				v.clawIdleAt = os.clock()
				ScrubController.clawFrame(v, cat, paw)
			else
				clearDots(cat)
				v.clawIdleAt = nil
				closeUp(nil)
				ringPaw(v, paw)
			end
		end)
	-- (clawClear) Flipped mid claw step: the marks and the tub's water change at once, either way, and the claws
	-- already snipped stay snipped.
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. ClawSnipRules.CLEAR_FLAG)
		:Connect(function()
			local v = visit
			local cat = if v then v.cat else nil
			if v == nil or cat == nil or v.step ~= "claws" or not snipOn() then
				return
			end
			clearDots(cat)
			makeDots(v, cat)
			clearView.low = false
			seeThroughWater(WashView.closedUp())
		end)
	-- spawnView turns the tub (SpaLayout.tubSpot): start the visit again so the tub and buttons turn with it.
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaLayout.VIEW_FLAG)
		:Connect(restart)
	-- (tubTapFar, issue 1877) so does the switch that stops the turn
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaLayout.TAP_FLAG)
		:Connect(restart)
	refresh()
end

return ScrubController
