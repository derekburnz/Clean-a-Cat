--!strict
-- UI: a starter HUD with one menu button, one example window and toasts, built in code. It is a small working
-- example for the UI gate (tools/cloudcheck/uigate.mjs) to check at every screen size; replace it with the game's
-- own screens (skills roblox-gui and ui-review). UI never fires remotes: controllers do, and call UI to show things.
--
--   UI.init()                 builds the HUD once, under the local player's PlayerGui
--   UI.open("Example")        opens a window by name; UI.closeAll() closes every window
--   UI.onOpened(fn)           fn(name) each time UI.open shows a window (the funnel's window_opened, FunnelController)
--   UI.toast(text, kind)      a short line at the top of the screen for a few seconds
--   UI.setCoins(n)            the HUD coin counter (UI/HUD, switch gameHud, #210)
--   UI.showLoading(pct, slow) the loading screen frozen at pct, nil hides it (UI/LoadingScreen, switch loadingScreen,
--                             issue 2719; the UI gate scene); `slow` with the slow save line (saveSlow, issue 4461)
--   UI.setAwayLine(text, seen, helpers) "+1,240 while away" under the coin pill on join (switch awayCoins, issue
--                              1568); `helpers` puts the helpers' picture in front (helperAway, issue 2785)
--                              With awayTop (issue 3490) it is its own pill at the top middle instead
--   UI.setCoinBump(k, n)      the coin pill's bump and the number it counts up through (Effects/CoinBump, #826)
--   UI.coinSpot()             the coin pill's coin in real px while it shows (Effects/ClaimCoins, #3770)
--   UI.onRecapClosing(fn)     fn(how, recap, from) as a recap card closes (Effects/ClaimCoins, #3770)
--   UI.setBells(pill, booth)  Winter Bells: the bell pill in the coin pill and the Event Booth window it opens
--                             (HUD/BellPill, EventBoothWindow, switch christmasEvent, issue 2051)
--   UI.setWashStage(stage)    the HUD wash step bar and tool tray for a ScrubController stage; nil hides them
--   UI.setWashMeter(f, step) the bar that fills while the player works an area step (UI/HUD/WashMeter, switch
--                             washMeter); f from 0 to 1, nil hides it
--   UI.setWashPlan(later)     the later steps ("bath", "claws") this wash takes, which join the step bar (#267)
--   UI.onSettingsChanged(fn)  fn(settings) on every change on the Settings card (UI/Settings, switch settingsCard,
--                             #230); with the switch on, the Menu opens that card
--   UI.setIndex(entries, newCats, tier, rarer?)  the Cat Index window (UI/CatIndex, switch catIndexWindow, #238)
--   UI.setIndexMilestones(rows, bonus) / UI.onIndexClaim(fn)  Index milestones (switch indexMilestones, issue 1505)
--   UI.setQueue(cards, headline, pickable)  the "Who's next?" window and the HUD's waiting faces (UI/QueueWindow,
--                             HUD/Waiting, switch queueWindow, #246); UI.onQueuePick(fn) gets fn(place) on Wash next
--   UI.setTip(tip)            the tutorial's tip line, { step, total, say } or nil (UI/HUD/TipLine, switch
--                             tutorialTip)
--   UI.pointAt(window, say, done)  the tutorial's dim step on the HUD button that opens `window` (UI/Spotlight, switch
--                             tutorialDim); done() once the player presses it. UI.clearPointer() takes it away
--   UI.showLikeAsk(moment, answer)  (switch likeAsk) Suds's like ask; "Sure!" opens the gift card (LikeAskViewRules)
--   UI.showBubble(bubble, fn, gone)  Suds's help bubble at the bottom (UI/SudsBubble, switch sudsBubble); fn runs
--                             when the player presses its button, gone(closed) once the card goes for any reason
--                             (closed: the player's X). UI.hideBubble() takes it away; UI.busy() is true while a
--                             window, the recap or the dim step is up, when no bubble should start
--   UI.showCrate(kind, count, rows)  opens the crate window (UI/CrateWindow, switch crateWindow, issue 526): every pet
--                             with its chance, then Open crate; UI.onCrateOpen(fn) gets fn(kind) on Open crate
--   UI.setPets(pets, hired)  the pets window (UI/PetsWindow, switch petsWindow, issue 526), opened by the HUD's Pets
--                             button; UI.onPetPlace(fn) gets fn(id, slot?) and UI.onPetFuse(fn) gets fn(ids)
--   UI.setRecapPickReady(fn)  (recapPick) fn(place): the cat at that counter place is out of its crate
--   UI.showRecap(recap, fn)   the recap card after a customer's cat (UI/Recap, switch recapCard, #224); fn runs once
--                             when the player closes it
--
-- Every screen honours the player's Roblox comfort settings through UI/Comfort (#181), behind the live switch
-- comfortSettings: see-through backgrounds go through Comfort.backdrop, and text leaves room to grow
-- (Comfort.autoHeight) when the player picks a larger text size.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))
local GiftViewRules = require(Shared:WaitForChild("GiftViewRules"))
local HelperViewRules = require(Shared:WaitForChild("HelperViewRules"))
local IndexRules = require(Shared:WaitForChild("IndexRules"))
local LikeAskViewRules = require(Shared:WaitForChild("LikeAskViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PopupHoldRules = require(Shared:WaitForChild("PopupHoldRules"))
local QuestViewRules = require(Shared:WaitForChild("QuestViewRules"))
local QueueViewRules = require(Shared:WaitForChild("QueueViewRules"))
local RecapRules = require(Shared:WaitForChild("RecapRules"))
local RevealRules = require(Shared:WaitForChild("RevealRules"))
local SettingsRules = require(Shared:WaitForChild("SettingsRules"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))
local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))
local SupplyViewRules = require(Shared:WaitForChild("SupplyViewRules"))
local TipsOfferRules = require(Shared:WaitForChild("TipsOfferRules"))

local BuildTracker = require(script:WaitForChild("HUD"):WaitForChild("BuildTracker"))
local BuildWindow = require(script:WaitForChild("BuildWindow"))
local CatIndex = require(script:WaitForChild("CatIndex"))
local CatPassWindow = require(script:WaitForChild("CatPassWindow"))
local CheckinCard = require(script:WaitForChild("CheckinCard"))
local Comfort = require(script:WaitForChild("Comfort"))
local CrateWindow = require(script:WaitForChild("CrateWindow"))
local DropButton = require(script:WaitForChild("HUD"):WaitForChild("DropButton"))
local EventBanner = require(script:WaitForChild("EventBanner"))
local FeedbackCard = require(script:WaitForChild("FeedbackCard"))
local GiftCard = require(script:WaitForChild("GiftCard"))
local GiveUpButton = require(script:WaitForChild("HUD"):WaitForChild("GiveUpButton"))
local HUD = require(script:WaitForChild("HUD"))
local HeldTool = require(script:WaitForChild("HUD"):WaitForChild("HeldTool"))
local HelpersWindow = require(script:WaitForChild("HelpersWindow"))
local HotelSkipCard = require(script:WaitForChild("HotelSkipCard"))
local HotelWindow = require(script:WaitForChild("HotelWindow"))
local LeaveLines = require(script:WaitForChild("LeaveLines"))
local Motion = require(script:WaitForChild("Motion"))
local PetRoll = require(script:WaitForChild("PetRoll"))
local PetsWindow = require(script:WaitForChild("PetsWindow"))
local PlayGiftLadder = require(script:WaitForChild("PlayGiftLadder"))
local Preload = require(script:WaitForChild("Preload"))
local QuestBook = require(script:WaitForChild("QuestBook"))
local QueueWindow = require(script:WaitForChild("QueueWindow"))
local Recap = require(script:WaitForChild("Recap"))
local RenameCard = require(script:WaitForChild("RenameCard"))
local RewardPop = require(script:WaitForChild("RewardPop"))
local SceneSkip = require(script:WaitForChild("SceneSkip"))
local SettingsCard = require(script:WaitForChild("Settings"))
local ShopWindow = require(script:WaitForChild("ShopWindow"))
local ShowHow = require(script:WaitForChild("HUD"):WaitForChild("ShowHow"))
local SideButtons = require(script:WaitForChild("HUD"):WaitForChild("SideButtons"))
local Spotlight = require(script:WaitForChild("Spotlight"))
local StarterAd = require(script:WaitForChild("HUD"):WaitForChild("StarterAd"))
local StarterWindow = require(script:WaitForChild("StarterWindow"))
local SudsBubble = require(script:WaitForChild("SudsBubble"))
local SupplyWindow = require(script:WaitForChild("SupplyWindow"))
local ToastCard = require(script:WaitForChild("ToastCard"))
local Waiting = require(script:WaitForChild("HUD"):WaitForChild("Waiting"))
local WalkButton = require(script:WaitForChild("HUD"):WaitForChild("WalkButton"))

local UI = {}

local TAP = 52 -- px: comfortable on a phone (the UI gate fails anything pressable under 44 px on touch)
local FONT = Enum.Font.GothamMedium
local MENU_SIZE = Vector2.new(120, TAP)
local MENU_TEXT = 20
local MENU_SIZE_TV = Vector2.new(160, 68) -- a TV is read from the couch (#209)
local MENU_TEXT_TV = 30
local MENU_EDGE = 16 -- px from the left edge (inside the TV inset on a console)
local MENU_HEIGHT = 0.5 -- share of the root's height at the Menu's centre
local MENU_HEIGHT_HUD = 0.36 -- with the game HUD on: clear of the touch thumbstick on a small phone (#222)

local SETTINGS_FLAG = "settingsCard"
local CONTROLS_FLAG = "windowsHideControls"
local BUBBLE_OVER_STRIP = 10 -- real px between the compact recap strip and Suds's bubble above it (issue 626)

local windows: { [string]: Frame } = {}
local settingsListeners: { (SettingsRules.Settings) -> () } = {}
local walkListeners: { () -> () } = {}
local dropListeners: { () -> () } = {}
local giveUpListeners: { () -> () } = {}
local takeListeners: { () -> () } = {} -- (takeButton) UI.onTake
local buildTrackListeners: { (key: string, ready: boolean) -> () } = {}
local toastLabel: TextLabel? = nil
local revealRecap: RBXScriptConnection? = nil -- shows the recap again when the window over it closes
local openedListeners: { (name: string) -> () } = {}
local toastToken = 0
local washFocus = false -- UI.setWashFocus (issue 856)
local recapOpened: (() -> ())? = nil -- (recapCalm, issue 3182) set by the toasts below; UI.showRecap runs it
local refitScreen: (() -> ())? = nil -- Init's fitScreen, run again when washFocus changes
local windowOpen = false -- any window shown (syncControls), for windowClear (issue 1038)
-- (windowBack, issue 2733) one table to spare top level locals: the rules, each open child window's parent, the window
-- a gamepad's B just closed, and true while UI.open reopens a parent (which keeps that parent's own parent)
local back = {
	rules = require(Shared:WaitForChild("WindowBackRules")),
	parentOf = {} :: { [string]: string },
	byB = nil :: string?,
	reopening = false,
}
local firstCalm = false -- UI.setFirstCalm (switch firstCalm, issue 2005): true until the first cat is washed
local controlsHidden = false -- true while this module has Roblox's touch controls hidden

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function button(text: string, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Name = text:gsub("%s", "")
	b.Size = UDim2.fromOffset(120, TAP)
	b.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	b.TextColor3 = Color3.fromRGB(30, 30, 30)
	b.Font = FONT
	b.TextSize = 20
	b.Text = text
	b.AutoButtonColor = true
	corner(b, 12)
	b.Parent = parent
	return b
end

local function window(name: string, title: string, gui: ScreenGui): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(0.6, 0.6)
	frame.BackgroundColor3 = Color3.fromRGB(250, 246, 240)
	frame.Visible = false
	corner(frame, 16)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(560, 400)
	limit.MinSize = Vector2.new(300, 220)
	limit.Parent = frame

	local heading = Instance.new("TextLabel")
	heading.Name = "Title"
	heading.BackgroundTransparency = 1
	heading.Position = UDim2.fromOffset(20, 12)
	heading.Size = UDim2.new(1, -40 - TAP, 0, 40)
	heading.Font = Enum.Font.GothamBold
	heading.TextSize = 26
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.TextColor3 = Color3.fromRGB(30, 30, 30)
	heading.Text = title
	heading.Parent = frame

	local close = button("X", frame)
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 10)
	close.Size = UDim2.fromOffset(TAP, TAP)
	close.Activated:Connect(function()
		frame.Visible = false
	end)
	frame.Parent = gui
	windows[name] = frame
	return frame
end

-- Roblox's thumbstick and jump button sit over a window's lower corners on a phone held sideways (Sync-Agent's
-- iPhone 14 check of the Cat Index). With the switch windowsHideControls on, they hide while any window is open and
-- come back when the last one closes. Off by default. A window is for tapping, not walking, so nothing is lost.
local windowListeners: { (open: boolean) -> () } = {}
-- (issue 1598) true while the big reward popup is up: it fills the middle of the screen and takes a tap to close, so
-- the thumbstick and jump button hide for it as for a window (windowsHideControls), and a tap there never walks
local popShown = false
local recapSideWas = false
local recapCardWas = false
local windowWasOpen = false

-- True while any window is open (not the recap card or strip, which sit beside play).
function UI.anyWindowOpen(): boolean
	for _, frame in windows do
		if frame.Visible then
			return true
		end
	end
	return false
end

-- fn(open) each time the first window opens or the last one closes.
function UI.onWindowsChanged(fn: (open: boolean) -> ())
	table.insert(windowListeners, fn)
end

local function syncWindows()
	local open = UI.anyWindowOpen()
	if open == windowWasOpen then
		return
	end
	windowWasOpen = open
	for _, listener in windowListeners do
		task.spawn(listener, open)
	end
end

local recapFillWas = false -- (recapMiddle, issue 3223) the middle recap card fills the room now
local coinsAway = { window = false, recap = false } -- who asked the coin pill to step away
local function syncControls()
	local anyOpen = false
	for _, frame in windows do
		if frame.Visible then
			anyOpen = true
			break
		end
	end
	-- (teleportSpa, issue 4005) the town's Teleport Spa button goes the moment a menu opens
	require(script:WaitForChild("TownMapCard")).setCovered(anyOpen or popShown)
	SceneSkip.setCovered(anyOpen or popShown)
	-- with windowClear (issue 1038) the HUD's buttons step aside while a window is open, so the window never sits
	-- over them
	if anyOpen ~= windowOpen then
		windowOpen = anyOpen
		HUD.setWindowOpen(anyOpen or recapFillWas) -- switch trackerClear
		local refit = refitScreen
		if refit then
			refit()
		end
	end
	-- The recap card at the side (switch recapSide) hides them too: its Next cat sits low on the left.
	local recapSide = Recap.sideShown()
	-- (hudRoom) the side buttons also step aside for the full card in the middle, so refit when that changes
	local recapCard = LiveFlags.isOn("hudRoom") and Recap.cardShown()
	if recapSide ~= recapSideWas or recapCard ~= recapCardWas then
		recapSideWas = recapSide
		recapCardWas = recapCard
		local refit = refitScreen
		if refit then
			refit() -- the side buttons step aside for the side recap card (issue 1598)
		end
	end
	-- (recapMiddle, issue 3223) the card fills the room under the top bar, so the coin pill, the friend tag and the
	-- goal card step away while it shows, as they do for a window
	local recapFill = Recap.cardShown()
		and require(Shared:WaitForChild("RecapMiddleRules")).on(LiveFlags.isOn)
	if recapFill ~= recapFillWas then
		recapFillWas = recapFill
		HUD.setWindowOpen(anyOpen or recapFill)
		coinsAway.recap = recapFill
		HUD.setCoinsAway(coinsAway.window or coinsAway.recap)
	end
	-- (recapControls, issue 1813) the full card in the middle hides them too: on a phone held sideways they sat over
	-- its lower corners and hid the rarity and New! tags. They come back when the card closes.
	local recapMiddle = LiveFlags.isOn("recapControls") and Recap.cardShown()
	local hide = ((anyOpen or popShown) and LiveFlags.isOn(CONTROLS_FLAG))
		or recapSide
		or recapMiddle
		or SceneSkip.isShown() -- (sceneSkipButton, issue 4737) Skip stands where the jump button is
	if hide == controlsHidden then
		return
	end
	controlsHidden = hide
	GuiService.TouchControlsEnabled = not hide
end

-- (switch loadingScreen, issue 2719) draws the loading screen frozen at `pct` for the UI gate; nil takes it away.
function UI.showLoading(pct: number?, slow: boolean?)
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		require(script:WaitForChild("LoadingScreen")).show(playerGui, pct, slow)
	end
end

function UI.init()
	Preload.start() -- switch firstPreload: the first session's pictures, before a card shows one (issue 1183)
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	-- switch textInk (issue 2313): every outlined word under the PlayerGui gets the one outline for its size
	require(script:WaitForChild("TextInk")).watch(playerGui)
	-- switch inkWorld (issue 2991): the same for signs and tags in the world, and for words with the old thin edge
	require(script:WaitForChild("TextInk")).watchWorld()
	-- switch bigTextMenus (issue 4386): with Roblox's bigger text sizes, words keep to their box
	require(script:WaitForChild("TextRoom")).watch(playerGui)
	-- switch warmTheme (issue 2543): every purple under the PlayerGui turns white and soft pink
	require(script:WaitForChild("WarmTheme")).watch(playerGui)
	-- switch loadingScreen (issue 2719): the quick loading screen with Skip on a join after the first
	require(script:WaitForChild("LoadingScreen")).start(playerGui)
	-- switch hudReady (issue 3872): the HUD's own pictures first; its buttons and the loading screen wait for them
	require(script:WaitForChild("HUD"):WaitForChild("PictureReady")).start(playerGui)
	-- (rewardBurst, issue 2568) when the player last tapped a Claim button, so its reward shows as the lively pop
	require(script:WaitForChild("ClaimTap")).start(playerGui)
	-- switch joinFast (issue 3997): one output line with how long each step of the join took
	require(script:WaitForChild("JoinTimes")).start()
	local hud = Instance.new("ScreenGui")
	hud.Name = "HUD"
	hud.ResetOnSpawn = false
	hud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = hud

	-- On a TV, everything stays Comfort.TV_INSET in from every edge (#209). The padding is on the root, so every HUD
	-- piece placed in it gets the inset without its own code.
	local tvPad = Instance.new("UIPadding")
	tvPad.Name = "TvInset"
	tvPad.Parent = root

	-- Left column, centred: clear of Roblox's top bar and of the phone thumbstick (bottom left). Anchored at its
	-- centre so Motion.press squashes it in place instead of toward the edge.
	local menu = button("Menu", root)
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Activated:Connect(function()
		UI.open(if LiveFlags.isOn(SETTINGS_FLAG) then "Settings" else "Example")
	end)
	Motion.press(menu) -- trial springs, switch springUi (#183)

	local function fitScreen()
		local tv = Comfort.tenFoot()
		local inset = UDim.new(if tv then Comfort.TV_INSET else 0, 0)
		tvPad.PaddingLeft, tvPad.PaddingRight, tvPad.PaddingTop, tvPad.PaddingBottom =
			inset, inset, inset, inset
		local size = if tv then MENU_SIZE_TV else MENU_SIZE
		menu.Size = UDim2.fromOffset(size.X, size.Y)
		menu.Position = UDim2.new(
			0,
			MENU_EDGE + size.X / 2,
			if HUD.active() then MENU_HEIGHT_HUD else MENU_HEIGHT,
			0
		)
		menu.TextSize = if tv then MENU_TEXT_TV else MENU_TEXT
		-- the HUD's button row (#232) replaces the starter Menu while any of its buttons shows; both step aside for
		-- the wash's tick list (switch washChecklist), which takes their place at the left. The row also steps aside
		-- for the whole wash: with five or more buttons it reached the step line's title (issue 625, Sync's B5), and
		-- the windows are for between washes.
		local listShown = HUD.listShown()
		local clear = windowOpen and LiveFlags.isOn("windowClear") -- Window.CLEAR_FLAG
		-- (issue 1598) the side recap card on the left sits where the buttons are: they step aside while it shows
		-- (hudRoom) so does the full card in the middle: on a small phone its "Great job!" ran under Build and More
		local recapCard = LiveFlags.isOn("hudRoom") and Recap.cardShown()
		SideButtons.setAside(
			listShown or HUD.washing() or washFocus or clear or Recap.sideShown() or recapCard
		)
		menu.Visible = not SideButtons.any() and not listShown and not washFocus and not clear
	end
	refitScreen = fitScreen
	fitScreen()
	Comfort.onTenFootChanged(fitScreen)
	HUD.onActiveChanged(fitScreen)
	SideButtons.onChanged(fitScreen)
	HUD.onListChanged(fitScreen)

	HUD.build(root) -- coin counter, wash step bar and tool tray (switch gameHud, off by default)
	SideButtons.build(root, function(name: string)
		UI.open(name)
	end)
	-- the starter pack's side ad (switch hudTidy, issue 739) stands in for the Starter button
	StarterAd.build(root, function()
		UI.open(StarterViewRules.WINDOW)
	end)
	SideButtons.useAd(StarterAd)
	-- the running builds under the side buttons (switch buildTrack, issue 1511)
	BuildTracker.build(root, function(key: string, ready: boolean)
		for _, listener in buildTrackListeners do
			task.spawn(listener, key, ready)
		end
	end)
	-- (petPerks, issue 1503) a tap on a crate's chance row says everything that pet does
	CrateWindow.onPerks(function(text: string)
		UI.toast(text)
	end)
	Waiting.build(
		root,
		function() -- the waiting faces open "Who's next?" (switch queueWindow, #246)
			UI.open("Queue")
		end
	)

	local toast = Instance.new("TextLabel")
	toast.Name = "Toast"
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 70)
	toast.Size = UDim2.new(0.8, 0, 0, 40)
	Comfort.autoHeight(toast) -- 40 px at least, taller when larger text wraps to more lines (switch comfortSettings)
	toast.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	Comfort.backdrop(toast, 0.2)
	toast.TextColor3 = Color3.fromRGB(255, 255, 255)
	toast.Font = FONT
	toast.TextSize = 18
	toast.TextWrapped = true
	toast.Visible = false
	corner(toast, 10)
	toast.Parent = root
	toastLabel = toast

	-- the way out of the close-up wash view (switch washView), in Roblox's top bar row; ScrubController.stepOut
	WalkButton.build(playerGui, function()
		for _, listener in walkListeners do
			listener()
		end
	end)
	-- (switch dropButton, issue 1981) the Drop button at the bottom middle while a cat is carried
	DropButton.build(playerGui, function()
		for _, listener in dropListeners do
			listener()
		end
	end, UI.anyWindowOpen)
	-- (switch giveUp, issue 3363) the small Give up button at the bottom left while a cat is washed
	GiveUpButton.build(playerGui, function()
		for _, listener in giveUpListeners do
			listener()
		end
	end)
	-- (switch takeButton, issue 3296) the steady Take button under the screen's middle while a counter cat waits
	require(script:WaitForChild("HUD"):WaitForChild("TakeButton")).build(playerGui, function()
		for _, listener in takeListeners do
			listener()
		end
	end)
	LeaveLines.build(playerGui, hud) -- two lines around Roblox's leave screen (switch leaveLines, issue 726)
	require(script:WaitForChild("PauseSummary")).build(playerGui, hud) -- (pauseSummary, issue 2539)
	require(script:WaitForChild("LeaveSell")).build(playerGui) -- (leaveSell, issue 3299)
	HeldTool.build(playerGui) -- the step's tool under the finger (switch toolCursor), its own layer in GUI space
	ShowHow.build(playerGui, UI.anyWindowOpen) -- the show-how finger over a step left waiting (switch washShowHow, issue 1232); hides under a window (showHowClear)
	-- the "hold to clean" hand (switch pressHand, issue 2597); required here, the top level has few locals to spare
	require(script:WaitForChild("HUD"):WaitForChild("PressHint")).build(playerGui, UI.anyWindowOpen)
	Spotlight.build(root, HUD.tipShown) -- the tutorial's dim step (switch tutorialDim), over the HUD and under the
	-- windows; its words keep clear of the step pill
	HUD.onTipChanged(Spotlight.refit)
	SudsBubble.build(root) -- Suds's help bubble (switch sudsBubble), at the bottom while the tub is empty
	-- (spaClearCard, issue 4110) the town's Teleport Spa button steps away while a card stands on its place
	SudsBubble.onPlaced(function(min: Vector2?, max: Vector2?)
		require(script:WaitForChild("TownMapCard")).setCard(min, max)
		-- (tipsOffer, issue 5194) that card also comes with a cat in the arms, and at the bottom it stands where Drop is
		local bubble = SudsBubble.current()
		DropButton.setCovered(
			min ~= nil
				and bubble ~= nil
				and bubble.id == TipsOfferRules.ASK_ID
				and not SudsBubble.atTopRight()
		)
	end)
	do
		-- on a short screen the starter ad steps aside while the bubble is up, so the bubble's X never sits by the
		-- ad's price (Sync on 1125, iPhone 7)
		local Kit = require(script:WaitForChild("Kit"))
		local found = root:WaitForChild("SudsBubble")
		local bubble: GuiObject? = if found:IsA("GuiObject") then found :: GuiObject else nil
		local function hushAd()
			local _, short = Kit.screenScale()
			-- (calmCards) and on any screen while the card sits at the top right, where the ad is
			StarterAd.setHush(
				bubble ~= nil and bubble.Visible and (short or SudsBubble.atTopRight())
			)
		end
		if bubble then
			bubble:GetPropertyChangedSignal("Visible"):Connect(hushAd)
		end
		local camera = Workspace.CurrentCamera
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(hushAd)
		end
		hushAd()
		-- (calmCards, issue 3164) a card that waited for calm sits under the coin pill, friend tag and the starter ad
		-- where it stands at the top right (a floating ad steps aside instead: hushAd)
		SudsBubble.setCalmTop(function(): number
			local bottom = 0
			local pieces = HUD.topRight()
			for _, piece in StarterAd.boxes() do
				table.insert(pieces, piece)
			end
			-- (likeOneX, issue 3706; live bug hunt 2026-12-20: the like card covered the goal card) under the goal
			-- card too while it shows
			if LiveFlags.isOn("likeOneX") then
				local goal = require(script:WaitForChild("HUD"):WaitForChild("QuestTracker")).box()
				if goal then
					table.insert(pieces, goal)
				end
			end
			for _, piece in pieces do
				if piece.Visible and piece.AbsoluteSize.Y > 0 then
					local y = piece.AbsolutePosition.Y
						- root.AbsolutePosition.Y
						+ piece.AbsoluteSize.Y
					bottom = math.max(bottom, y)
				end
			end
			return bottom
		end)
		-- (bigTextTrue, issue 4512) and moves with them when they grow while it is up
		Comfort.onTextScaleChanged(SudsBubble.refit)
		require(script:WaitForChild("HUD"):WaitForChild("QuestTracker")).onChanged(SudsBubble.refit)
	end
	Recap.build(root) -- the recap card and strip (switch recapCard, off by default), above the HUD and toast
	windows.CatIndex = CatIndex.build(root) -- the Cat Index window (switch catIndexWindow, #238)
	windows.Queue = QueueWindow.build(root) -- "Who's next?" (switch queueWindow, #246)
	windows.Pets = PetsWindow.build(root) -- your pets, who has one, Fuse (switch petsWindow, issue 526)
	require(script:WaitForChild("Window")).onTextSize(windows.Pets, PetsWindow.redraw)
	windows.Crate = CrateWindow.build(root) -- the crate's chance list and Open crate (switch crateWindow, issue 526)
	windows.Checkin = CheckinCard.build(root) -- the seven day check in card (switch checkinCard, issue 517)
	windows.Quests = QuestBook.build(root) -- the quest book (switch quests, issue 516)
	windows.CatPass = CatPassWindow.build(root) -- the CatPass (switch catPass, issue 1883)
	-- (questPassAwards, issue 2215) the Quests window's Pass tab opens the CatPass window
	QuestBook.onOpenPass(function()
		if windows.CatPass then
			UI.open("CatPass")
		end
	end)
	windows.Shop = ShopWindow.build(root) -- the shop's game passes (switch passes, issues 518 and 526)
	-- (passSales, issue 3377) the Shop's CatPass sales page buys through the CatPass window's listeners and opens it
	local sales = require(script:WaitForChild("PassSales"))
	sales.onBuy(CatPassWindow.buy)
	sales.onOpen(function()
		if windows.CatPass then
			UI.open("CatPass")
		end
	end)
	-- (passPitch, issue 4616) that page's pictures load as the Shop opens, never at the join
	windows.Shop:GetPropertyChangedSignal("Visible"):Connect(function()
		if windows.Shop.Visible then
			sales.preload()
		end
	end)
	windows.Starter = StarterWindow.build(root) -- the Spa Starter Pack (switch starterPack with passes, issue 519)
	windows.Gift = GiftCard.build(root) -- the gift stand's free pet (switch giftStand with pets, issue 521)
	-- the play gifts card from its HUD button (switch playGifts, issue 2157; PlayGiftController opens it)
	windows[PlayGiftLadder.WINDOW] = PlayGiftLadder.build(root)
	-- (achievements, issue 2184) the Trophies card from its HUD button; required here to spare a local
	windows.Achievements = require(script:WaitForChild("AchievementCard")).build(root)
	-- (plusPerks, issue 2531) the Roblox Plus perks card from the top bar's small "+"; required here to spare a local
	windows.Plus = require(script:WaitForChild("PlusCard")).build(root)
	-- (groupGift, issue 4748) what a join gives, from a tap on the FREE gift only; required here to spare a local
	windows.GroupGift = require(script:WaitForChild("GroupGiftCard")).build(root)
	-- (hudQuick, issue 2193) picture tabs that make a few windows read as one: Pets and Looks in Cats, Supplies in
	-- Shop, the free cat in Claim, the CatPass and Trophies in Quests while
	-- questPassAwards is off, Profile in Settings; required here to spare a top level local
	do
		local WindowTabs = require(script:WaitForChild("WindowTabs"))
		local GiftRules = require(Shared:WaitForChild("GiftRules"))
		local GroupStandRules = require(Shared:WaitForChild("GroupStandRules"))
		local function has(window: string): () -> boolean
			return function()
				local frame: Frame? = windows[window]
				return frame ~= nil and SideButtons.allows(window)
			end
		end
		local function always(): boolean
			return true
		end
		WindowTabs.add("CatIndex", "CatIndex", "Index", always)
		-- (petsIcon, issue 2577) Pets and Looks each have their own round icon in the top row: no tabs in Cats then
		local function ownIcons(): boolean
			return LiveFlags.isOn("petsIcon") and LiveFlags.isOn("topIconRow")
		end
		-- (petsLeft, issue 3290; Derek 2026-12-16: "move the pets menu to be one of the 5 buttons making it 6 on the
		-- left side") Pets is a button of the quick menu: no tab in Cats then, and Looks goes with it where it is a
		-- tab of Pets (hudDeclutter)
		local function petsLeft(): boolean
			return LiveFlags.isOn("petsLeft")
		end
		local function catsTab(window: string, moved: () -> boolean): () -> boolean
			local shown = has(window)
			return function()
				return not ownIcons() and not moved() and shown()
			end
		end
		WindowTabs.add("CatIndex", "Pets", "Pets", catsTab("Pets", petsLeft))
		WindowTabs.add(
			"CatIndex",
			"Cosmetics",
			"Bow",
			catsTab("Cosmetics", function()
				return petsLeft() and LiveFlags.isOn("hudDeclutter")
			end)
		)
		-- (hudDeclutter, issue 2713; Derek 2026-12-10: "the bow could be merged with another menu") Looks has no
		-- round icon of its own: it is a tab of Pets, the one way in
		local looksShown = has("Cosmetics")
		WindowTabs.add("Pets", "Pets", "Pets", always)
		WindowTabs.add("Pets", "Cosmetics", "Bow", function()
			return (ownIcons() or petsLeft()) and LiveFlags.isOn("hudDeclutter") and looksShown()
		end)
		-- (shopOnly, issue 2314) the Shop is the paid store alone: Supplies is a tab of Build instead (bought with
		-- coins, used in a wash); with the switch off it stays a tab of the Shop
		local function shopOnly(on: boolean, shown: () -> boolean): () -> boolean
			return function()
				return LiveFlags.isOn("shopOnly") == on and shown()
			end
		end
		WindowTabs.add("Shop", "Shop", "Shop", always)
		WindowTabs.add("Shop", "Supplies", "SupplyShampoo", shopOnly(false, has("Supplies")))
		WindowTabs.add("Build", "Build", "Build", always)
		WindowTabs.add("Build", "Supplies", "SupplyShampoo", shopOnly(true, has("Supplies")))
		-- (spaDecorTab, issue 3724; Derek 2026-12-21: "spa decor tab maybe should be moved to its own tab in upgrades
		-- instead of pet menu doesnt really fit") the spa looks: a tab of Upgrades, no longer of Looks
		WindowTabs.add("Build", "SpaDecor", "ThemeMint", function()
			return LiveFlags.isOn("spaDecorTab") and looksShown()
		end)
		WindowTabs.add("Quests", "Quests", "Quests", always)
		-- (questPassAwards off) the CatPass and Trophies have no other way in once the tray is gone, so they are
		-- Quests tabs until the Quests window's own Pass and Awards tabs take over
		local function untabbed(window: string): () -> boolean
			local shown = has(window)
			return function()
				return not LiveFlags.isOn("questPassAwards") and shown()
			end
		end
		-- (passButton, issue 2565) the CatPass has its own top bar button, so it is no Quests tab
		local passTab = untabbed("CatPass")
		WindowTabs.add("Quests", "CatPass", "Paw", function()
			return not LiveFlags.isOn("passButton") and passTab()
		end)
		WindowTabs.add("Quests", "Achievements", "Crown", untabbed("Achievements"))
		local function giftView(): GroupStandRules.View
			local player = Players.LocalPlayer
			return GroupStandRules.read(function(name: string): unknown
				return player:GetAttribute(name)
			end)
		end
		local function giftShown(): boolean
			local player = Players.LocalPlayer
			if LiveFlags.isOn(GroupStandRules.OPEN_FLAG) then
				-- (freePetOpen, issue 3592) the tab stays while the stand still holds a gift (the playtime crate after
				-- the group gift), so that gift always has a way in from the menu as well as the ring
				local view = giftView()
				return LiveFlags.isOn(GiftRules.FLAG) and view.lit and GroupStandRules.left(view)
			end
			return LiveFlags.isOn(GiftRules.FLAG)
				and player:GetAttribute(GiftRules.LIT_ATTRIBUTE) == true
				and player:GetAttribute(GiftRules.CLAIMED_ATTRIBUTE) ~= true
		end
		-- the tab's red "!": with freePetOpen only while a gift on it can be claimed now (Derek 2026-12-17: red marks
		-- where a reward is ready), else whenever it shows
		local function giftReady(): boolean
			if LiveFlags.isOn(GroupStandRules.OPEN_FLAG) then
				return LiveFlags.isOn(GiftRules.FLAG) and GroupStandRules.ready(giftView())
			end
			return giftShown()
		end
		WindowTabs.add(PlayGiftLadder.WINDOW, PlayGiftLadder.WINDOW, "Gift", always)
		WindowTabs.add(PlayGiftLadder.WINDOW, "Gift", "Pets", giftShown)
		WindowTabs.add("Checkin", "Checkin", "Calendar", always)
		-- (rewardsOne, issue 3529; Derek 2026-12-17: "merge playgifts/dailygifts ... into one and use red
		-- exclamation marks to show rewards ready") the Daily window leads one Rewards group: the play gifts card and
		-- the free cat are its tabs too, the play gifts' own group stands down, and a tap on the Rewards button opens
		-- the first tab with a reward ready (else Daily). Each tab keeps its own red "!"; the button's is any of them.
		local rewardsOne = SideButtons.rewardsOne
		local playShown = has(PlayGiftLadder.WINDOW)
		local function playTab(): boolean
			return rewardsOne() and playShown()
		end
		local function giftTab(): boolean
			return rewardsOne() and giftShown()
		end
		WindowTabs.add("Checkin", PlayGiftLadder.WINDOW, "Gift", playTab)
		WindowTabs.add("Checkin", "Gift", "Pets", giftTab)
		WindowTabs.retire(PlayGiftLadder.WINDOW, rewardsOne)
		local rewardShown: { [string]: () -> boolean } = {
			Checkin = always,
			[PlayGiftLadder.WINDOW] = playTab,
			Gift = giftTab,
		}
		SideButtons.onTap("Checkin", function()
			if not rewardsOne() then
				UI.open("Checkin")
				return
			end
			-- (dailyGoal, issue 4136) during a goal whose Go opens a Rewards tab, the button opens that tab: "Claim a
			-- check in gift" opened Play gifts when a play gift was the first reward ready. Required here, the file
			-- is near its 200 locals.
			local Rules = require(Shared:WaitForChild("RewardsOneRules"))
			local GuideRules = require(Shared:WaitForChild("GuideRules"))
			local step = GuideRules.stepNow(
				Players.LocalPlayer:GetAttribute(GuideRules.AT_ATTRIBUTE),
				LiveFlags.isOn
			)
			local want = if step
				then Rules.goalTab(
					require(Shared:WaitForChild("GuideViewRules")).go(step.id).window,
					LiveFlags.isOn(Rules.GOAL_FLAG)
				)
				else nil
			UI.open(SideButtons.rewardsPick(function(window: string): boolean
				local shown = rewardShown[window]
				return shown ~= nil and shown()
			end, want))
		end)
		-- the free cat's "!" while its tab shows: it is a reward ready whenever it is offered
		local function giftAlert()
			SideButtons.setAlert("Gift", giftReady())
		end
		for _, name in { GiftRules.LIT_ATTRIBUTE, GiftRules.CLAIMED_ATTRIBUTE } do
			Players.LocalPlayer:GetAttributeChangedSignal(name):Connect(giftAlert)
		end
		-- (packAfterGift, issue 5143) the gift's tab also comes into a Rewards window that is open already
		Players.LocalPlayer:GetAttributeChangedSignal(GiftRules.LIT_ATTRIBUTE):Connect(function()
			if LiveFlags.isOn("packAfterGift") then
				giftAlert() -- first: the new tab takes its "!" from it, and no order of two handlers is promised
				WindowTabs.grow()
			end
		end)
		for _, flag in { GiftRules.FLAG, GroupStandRules.OPEN_FLAG } do
			ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
				:Connect(giftAlert)
		end
		-- (freePetOpen) the playtime crate's stage and its 30 minutes move the "!" too; off, nothing listens
		local giftMore: { RBXScriptConnection } = {}
		local function hookGiftMore()
			local on = LiveFlags.isOn(GroupStandRules.OPEN_FLAG)
			if on and #giftMore == 0 then
				for _, name in GroupStandRules.MORE_ATTRIBUTES do
					table.insert(
						giftMore,
						Players.LocalPlayer:GetAttributeChangedSignal(name):Connect(giftAlert)
					)
				end
			elseif not on then
				for _, connection in giftMore do
					connection:Disconnect()
				end
				table.clear(giftMore)
			end
		end
		ReplicatedStorage
			:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. GroupStandRules.OPEN_FLAG)
			:Connect(hookGiftMore)
		hookGiftMore()
		giftAlert()
		WindowTabs.add("Settings", "Settings", "Settings", always)
		WindowTabs.add("Settings", "Profile", "Profile", has("Profile")) -- (profile, issue 2192)
		WindowTabs.waitingFrom(function(window: string): boolean
			if WindowTabs.borrowed[window] then
				return false -- (crateBang) its button shows a tab's "!", not its own
			end
			return SideButtons.waiting(window)
		end)
		WindowTabs.build(function(window: string)
			UI.open(window)
		end)
		UI.onOpened(function(name: string)
			local frame = windows[name]
			if frame then
				-- (indexTabs) the tabbed Index stands in for the Cat Index, so it keeps the Cats group's tabs
				WindowTabs.show(if name == "IndexTabs" then "CatIndex" else name, frame)
			end
		end)
	end
	windows.Rename = RenameCard.build(root) -- name a hired helper, from their row in Pets (switch staffRename, #487)
	windows.HotelSkip = HotelSkipCard.build(root) -- skip the Cat Hotel wait by joining the group (switch hotelGroupSkip, #3371)
	windows.Feedback = FeedbackCard.build(root) -- "Send feedback" from Settings (switch feedback, issue 1081)
	-- the street board's window, from its hand prompt (switch streetBoard, issue 1767); required here to spare a local
	windows.Board = require(script:WaitForChild("BoardWindow")).build(root)
	-- (indexTabs, issue 2189) the tabbed Index; UI.open sends "CatIndex" here while the switch is on
	windows.IndexTabs = require(script:WaitForChild("IndexTabs")).build(root)
	-- (helperLooks, issue 1747) a hired helper's look and smock colour, from their row in Helpers
	windows.HelperLook = require(script:WaitForChild("HelperLookCard")).build(root)
	-- (townStall, issue 2050) the Travelling Stall's card, from the stall's hand prompt
	windows.Stall = require(script:WaitForChild("StallCard")).build(root)
	-- (townMap, issue 2047) the town map from the Map button, and the Home button while away; required here to spare a
	-- local
	windows.TownMap = require(script:WaitForChild("TownMapCard")).build(root, playerGui)
	-- (profile, issue 2192) the Profile card from the Profile button in the More tray; required here to spare a local
	windows.Profile = require(script:WaitForChild("ProfileCard")).build(root)
	SettingsCard.onFeedback(function()
		UI.openFeedback()
	end)
	windows.Hotel = HotelWindow.build(root) -- the Cat Hotel's front desk (switch catHotel, issue 1051)
	windows.Expeditions = require(script:WaitForChild("ExpeditionWindow")).build(root) -- the Expedition Desk (switch hotelExpeditions, issue 3417)
	windows.Build = BuildWindow.build(root) -- builds and upgrades from the HUD (switch buildWindow, issue 751)
	-- (rowFinish, issue 3355) a ready row's Finish button does what a tap on its Tap to finish pill does
	BuildWindow.onFinish(function(id: string)
		for _, listener in buildTrackListeners do
			task.spawn(listener, id, true)
		end
	end)
	-- (buildPin, issue 1591) the running builds pinned at the Build window's top instead of at the side
	local pinHost = BuildWindow.usePin(BuildTracker.pinFit)
	if pinHost then
		BuildTracker.pinTo(pinHost, BuildWindow.refresh)
	end
	windows.Helpers = HelpersWindow.build(root) -- the helpers' levels, modes and names (switch helpersWindow, 526)
	windows.Supplies = SupplyWindow.build(root) -- the spa supplies (switch spaSupplies, issue 1616)
	-- (christmasEvent, issue 2051) the Event Booth's gift, presents and shop, opened only by a tap on the HUD's bell
	-- pill; required here to spare a local
	windows.EventBooth = require(script:WaitForChild("EventBoothWindow")).build(root)
	require(script:WaitForChild("HUD"):WaitForChild("BellPill")).onPress(function()
		UI.open("EventBooth")
	end)
	-- (crateShelf, issue 2622) the Crates window, one card per crate, opened from the Pets window's crates row
	windows.CrateShelf = require(script:WaitForChild("CrateShelf")).build(root)
	-- (shelfReady, issue 3584) its pictures kept ready while the Pets window, the way in, is open
	require(script:WaitForChild("CrateShelf")).warmWith(windows.Pets)
	-- (eventGacha, issue 2194) the snow globe rolls, opened only from the booth's Snow Globe button
	windows.SnowGlobe = require(script:WaitForChild("GachaWindow")).build(root)
	require(script:WaitForChild("EventBoothWindow")).onGlobe(function()
		UI.open("SnowGlobe")
	end)
	-- (cosmeticsMenu, issue 2195) the Looks window, from its own HUD button; required here to spare a local
	windows.Cosmetics = require(script:WaitForChild("CosmeticsWindow")).build(root)
	-- (spaDecorTab, issue 3724) the Spa decor window, a tab of Upgrades (the spa looks left Looks for it)
	windows.SpaDecor = require(script:WaitForChild("CosmeticsWindow")).buildSpa(root)
	SupplyWindow.onEmpty(function()
		UI.toast("Out of stock", "warning") -- (supplyShop, issue 1884) Use pressed with none left
	end)
	-- the live events banner under the coin pill (switch liveEvents, issue 1399), out of the way of an open window
	-- (hudRoom, issue 1598) and out of the way of the recap card in the middle, whose X sits where its lines are
	EventBanner.build(root, HUD.topRight, function(): boolean
		return UI.anyWindowOpen() or (LiveFlags.isOn("hudRoom") and Recap.cardShown()) or firstCalm
	end)
	-- the day events line at the top middle and its card (switch dayEvents, issue 1576)
	require(script:WaitForChild("DayBanner")).build(root, function(): boolean
		return UI.anyWindowOpen() or firstCalm -- (firstCalm) no event line before the first wash
	end, function(): boolean
		-- a reward card (the pet card) is up: a "started!" note waits for it to close. (dayStart, issue 3948) The start
		-- banner waits for the wash and its recap card too
		return popShown
			or (
				LiveFlags.isOn("dayStart")
				and (
					Recap.cardShown()
					or require(script:WaitForChild("HUD"):WaitForChild("StepList")).isShown()
				)
			)
	end)
	-- every window's X stays below the coin pill and the friend tag (issue 873)
	local WindowKit = require(script:WaitForChild("Window"))
	WindowKit.avoid = HUD.topRight
	-- on a short phone a tall window has no room under the pill: the pill steps away and the window's band shows
	-- the coins (switch coinBand, issue 1464)
	WindowKit.cover = function(on: boolean)
		coinsAway.window = on -- (recapMiddle) the recap card asks for the same, so one does not undo the other
		HUD.setCoinsAway(coinsAway.window or coinsAway.recap)
	end
	WindowKit.coinText = HUD.coinAmount
	-- (windowFit, issue 2310) a tab keeps its group's place
	WindowKit.groupOf = require(script:WaitForChild("WindowTabs")).lead
	-- (tabRowStill, issue 2763) the tabs a group shows now: they share one top edge
	WindowKit.tabsComing = require(script:WaitForChild("WindowTabs")).overhang
	WindowKit.membersOf = function(lead: string): { string }
		local shown = {}
		for _, tab in require(script:WaitForChild("WindowTabs")).tabsOf(lead) do
			if tab.shown() then
				table.insert(shown, tab.window)
			end
		end
		return shown
	end
	local coinAmount = HUD.coinAmount()
	if coinAmount then
		coinAmount:GetPropertyChangedSignal("Text"):Connect(WindowKit.coinsChanged)
	end
	Recap.avoid = HUD.topRight -- the recap card's X clears the coin pill too (issue 873)
	require(script:WaitForChild("HUD"):WaitForChild("TipLine")).avoid = HUD.topRight -- (oneTracker, issue 2485)
	HelpersWindow.onPet(function(id: string, index: number)
		PetsWindow.pickOnOpen(`{id}{index}`) -- Pets opens on this helper's slot: one tap on a pet gives it to them
		UI.open("Pets")
	end)
	HelpersWindow.onPass(function()
		UI.open("Shop") -- Lou's pass is one of the Shop's cards
		ShopWindow.openedFor("Passes")
	end)
	windows.Settings = SettingsCard.build(root, function(settings: SettingsRules.Settings)
		for _, listener in settingsListeners do
			listener(settings)
		end
	end)

	local example = window("Example", "Example window", hud)
	local body = Instance.new("TextLabel")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(20, 64)
	body.Size = UDim2.new(1, -40, 1, -84)
	body.Font = FONT
	body.TextSize = 18
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.TextColor3 = Color3.fromRGB(60, 60, 60)
	body.Text =
		"Replace this window with the game's own. The UI gate checks every window at phone, tablet and desktop sizes."
	body.Parent = example

	for _, frame in windows do
		frame:GetPropertyChangedSignal("Visible"):Connect(syncControls)
		frame:GetPropertyChangedSignal("Visible"):Connect(syncWindows)
	end
	-- (gamepadNav, issue 2380) windows with a gamepad alone: first button selected, B closes, the gold ring
	local GamepadNav = require(script:WaitForChild("GamepadNav"))
	GamepadNav.start(windows, function(name: string)
		back.byB = name -- (windowBack) B goes back one step, as the X does
		UI.close(name)
	end)
	-- (padKeep, issue 3294) the recap card selects Next cat as it shows on a gamepad, so A presses it with no select
	-- button first, and lets go as it hides, so the selection never jumps to the HUD's buttons
	local function padRecap()
		local nextButton, layer = Recap.padNext()
		if layer == nil then
			return
		end
		if nextButton then
			GamepadNav.focus(nextButton, { layer })
		else
			GamepadNav.release({ layer })
		end
	end
	Recap.onShownChanged(function()
		padRecap()
		task.delay(GamepadNav.SETTLE, padRecap) -- once Next cat has its size
	end)
	-- (windowBack, issue 2733) a child window closed by its X or B opens its parent again; a tap outside (unless
	-- tapOutBack is on, issue 4140), another window opening or a close from code (Open crate's reveal) does not
	local Window = require(script:WaitForChild("Window"))
	for child in back.rules.PARENTS do
		local frame: Frame? = windows[child]
		if frame == nil then
			continue
		end
		local shown: Frame = frame
		shown:GetPropertyChangedSignal("Visible"):Connect(function()
			if shown.Visible then
				return
			end
			task.defer(function()
				local byB = back.byB == child
				if byB then
					back.byB = nil
				end
				local pressed = shown:GetAttribute(Window.CLOSED_BY_X)
				-- (tapOutBack, issue 4140) a tap on the dim outside goes back one step too
				local tapped = shown:GetAttribute(Window.CLOSED_BY_DIM)
				local oneStep = back.rules.oneStep(
					byB,
					if type(pressed) == "number" then pressed else nil,
					if type(tapped) == "number" then tapped else nil,
					os.clock(),
					LiveFlags.isOn(back.rules.DIM_FLAG)
				)
				local parent: string? = back.parentOf[child]
				local parentFrame: Frame? = if parent then windows[parent] else nil
				if
					not oneStep
					or parent == nil
					or shown.Visible
					or parentFrame == nil
					or UI.anyWindowOpen()
					or not LiveFlags.isOn(back.rules.FLAG)
				then
					return
				end
				shown:SetAttribute(Window.CLOSED_BY_X, nil)
				shown:SetAttribute(Window.CLOSED_BY_DIM, nil)
				back.reopening = true
				local tab = if parent == "Shop" then ShopWindow.lastTab() else nil
				UI.open(parent)
				if tab then
					ShopWindow.showTab(tab, true) -- (issue 2771) back on the tab the player left
				end
				back.reopening = false
			end)
		end)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CONTROLS_FLAG)
		:Connect(syncControls)
	Recap.onShownChanged(syncControls)
	SceneSkip.onShownChanged(syncControls)
	local function liftBubble()
		SudsBubble.setLift(Recap.stripTop() + if Recap.stripShown() then BUBBLE_OVER_STRIP else 0)
	end
	Recap.onShownChanged(liftBubble)
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(liftBubble)
	end

	hud.Parent = playerGui
	-- (cameraMode, issue 2777) the Settings switch that hides every piece of UI for recording; its gear opens Settings
	require(script:WaitForChild("CameraMode")).start(playerGui, windows, function()
		UI.open("Settings")
	end)
end

-- Shows or hides the Walk button (ScrubController.walkChanged); UI.onWalk(fn) runs fn when it is pressed.
function UI.setWalk(shown: boolean)
	WalkButton.set(shown)
end

function UI.onWalk(fn: () -> ())
	table.insert(walkListeners, fn)
end

-- (switch dropButton, issue 1981) Shows or hides the Drop button (CarryController, while a cat is in the arms);
-- UI.onDrop(fn) runs fn when it is pressed.
-- (switch firstCalm, issue 2005; SettledRules) true until the first cat is washed: the side buttons but Settings,
-- the More badge, the goal card and both event lines wait. FirstCalmController sets it from the server's mark.
-- (hudStaged, issue 3838) A recap card closed: Suds's naming card (`mascot`) starts the buttons arriving one at a
-- time, a customer's lets the 2x money and Starter Pack offers show. Nothing opens and nothing is sent.
function UI.recapClosed(mascot: boolean)
	if mascot then
		SideButtons.stageGo()
	else
		SideButtons.customerDone()
	end
end

function UI.setFirstCalm(on: boolean)
	if firstCalm == on then
		return
	end
	firstCalm = on
	SideButtons.setCalm(on)
	HUD.setCalm(on)
	local refit = refitScreen
	if refit then
		refit()
	end
end

-- (switch takeButton, issue 3296) Shows or hides the steady Take button (CarryController, while a counter cat waits
-- in reach); `key` and `pad` press it too and show on it; `under` is that cat's lowest point on the screen, which
-- the button stands just under (nil: out of view). UI.onTake(fn) runs fn when it is pressed.
function UI.setTake(
	shown: boolean,
	key: Enum.KeyCode?,
	pad: Enum.KeyCode?,
	under: Vector2?,
	near: boolean?
)
	require(script:WaitForChild("HUD"):WaitForChild("TakeButton")).set(shown, key, pad, under, near)
end

-- Whether the screen's Take button shows now (CarryController's takeNear give: once shown it stays until LEAVE).
function UI.takeShown(): boolean
	return require(script:WaitForChild("HUD"):WaitForChild("TakeButton")).shown()
end

function UI.onTake(fn: () -> ())
	table.insert(takeListeners, fn)
end

-- (switch giveUp, issue 3363) Shows or hides the Give up button (ScrubController.giveUpChanged); UI.onGiveUp(fn) runs fn
-- on its confirming second tap.
-- `still`: walking is paused (washTidy).
function UI.setGiveUp(shown: boolean, still: boolean?)
	GiveUpButton.set(shown, still)
end

function UI.onGiveUp(fn: () -> ())
	table.insert(giveUpListeners, fn)
end

function UI.setDrop(shown: boolean)
	DropButton.set(shown)
end

function UI.onDrop(fn: () -> ())
	table.insert(dropListeners, fn)
end

-- The wash step's tool under the finger (switch toolCursor): `at` is where the finger is (nil when it lifts), and
-- `centre` and `head` where the cat's middle and head are, so the tool keeps off the face (ScrubController.pointerMoved).
function UI.setToolPoint(at: Vector2?, centre: Vector2?, head: Vector2?)
	HeldTool.set(if at then HUD.toolIcon() else nil, at, centre, head)
	ShowHow.touch(at, centre)
	if at ~= nil then
		-- (recapCalm, issue 3182) the "hold to clean" hand waits while the player keeps stroking
		require(script:WaitForChild("HUD"):WaitForChild("PressHint")).stroked()
	end
end

-- (pressHand, issue 2597) Where the pointer rests on the cat with the step's tool and nothing pressed
-- (ScrubController.restingOnCat), nil on a press: the "hold to clean" hand presses there.
function UI.setRestPoint(at: Vector2?)
	require(script:WaitForChild("HUD"):WaitForChild("PressHint")).rest(at)
end

-- (clawSnip, washShowHow) Where the next claw is and how long the claw step has waited (ScrubController.nextClaw),
-- for the show-how tap on it.
function UI.setClawSource(source: () -> (Vector3?, number))
	ShowHow.claws(source)
end

-- (hintOnCat, issue 2105) The point on the cat the wash step works on (ScrubController.hintSpot), for the hint, and
-- (issue 2385) the cat's box (its CFrame and size) the hint keeps on.
function UI.setHintSpot(source: () -> (Vector3?, CFrame?, Vector3?))
	ShowHow.spots(source)
end

-- (stepHint) Where the bow to drag is and where it goes (ScrubController.nextBow), for the hint's drag.
function UI.setBowSource(source: () -> (Vector3?, Vector3?))
	ShowHow.bows(source)
end

-- (firstPointer, issue 1583) The spa task that waits on the player (a ShowHowRules.TASK_SAY id) and at(), its spot in
-- the world or nil while the finger should keep away (FirstTaskController); nil ends it.
function UI.setTask(id: string?, at: (() -> Vector3?)?)
	ShowHow.task(id, at)
end

-- (firstPointer) The player did that task: the save remembers it and the finger goes.
function UI.taskDone(id: string)
	ShowHow.taskDone(id)
end

function UI.setCoins(coins: unknown)
	HUD.setCoins(coins)
end

function UI.setCoinBump(k: number, shown: number?)
	HUD.setCoinBump(k, shown)
end

-- (switch claimCoins, issue 3770) the coin pill's coin in real px while the pill shows, else nil
function UI.coinSpot(): Vector2?
	return HUD.coinSpot()
end

-- (switch claimCoins, issue 3770) fn(how, recap, from) as a recap card closes, `from` the total's middle in real px
-- (switch claimCoins, issue 3770) true while a recap card or strip is open
function UI.recapOpen(): boolean
	return Recap.isOpen()
end

function UI.onRecapClosing(fn: (how: string?, recap: RecapRules.Recap, from: Vector2?) -> ())
	Recap.onClosing(fn)
end

-- (christmasEvent, issue 2051) Winter Bells: the HUD pill (a BellViewRules.Pill) and the Event Booth window's state
-- (an EventBoothWindow.State). The window closes by itself if the event stops while it is open.
function UI.setBells(pill: any, booth: any)
	require(script:WaitForChild("HUD"):WaitForChild("BellPill")).set(pill)
	require(script:WaitForChild("EventBoothWindow")).set(booth)
	local frame = windows.EventBooth
	if frame then
		-- (walkUpStands, issue 2320) the town booth's ring opens it while offered; its "!" while a gift waits
		frame:SetAttribute("Offered", pill.shown == true)
		frame:SetAttribute("Ready", pill.shown == true and pill.ready == true)
	end
	if frame and frame.Visible and not pill.shown then
		frame.Visible = false
	end
end

-- (walkUpStands, issue 2320) whether the Event Booth window may open now (the event runs) and whether its gift or a
-- present waits (the town booth's red "!", issue 2339).
function UI.boothOffered(): boolean
	local frame: Frame? = windows.EventBooth
	return frame ~= nil and frame:GetAttribute("Offered") == true
end

function UI.boothReady(): boolean
	local frame: Frame? = windows.EventBooth
	return frame ~= nil and frame:GetAttribute("Ready") == true
end

-- (cosmeticsMenu, issue 2195) the Looks window's state (a CosmeticsWindow.State), and fn(kind, item) on a tap that
-- asks to wear something (item "none" takes it off).
function UI.setCosmetics(looks: any)
	require(script:WaitForChild("CosmeticsWindow")).set(looks)
end

function UI.onCosmeticsWear(fn: (kind: string, item: string) -> ())
	require(script:WaitForChild("CosmeticsWindow")).onWear(fn)
end

-- (christmasEvent) fn() on the booth's gift, fn(id) on a confirmed buy, fn(id) on a present's pick.
function UI.onBellGift(fn: () -> ())
	require(script:WaitForChild("EventBoothWindow")).onGift(fn)
end

function UI.onBellBuy(fn: (id: string) -> ())
	require(script:WaitForChild("EventBoothWindow")).onBuy(fn)
end

function UI.onBellPresent(fn: (id: string) -> ())
	require(script:WaitForChild("EventBoothWindow")).onPresent(fn)
end

-- (snowCrate, issue 2674) fn() on a confirmed Snow Crate buy at the booth, fn() on its odds button.
function UI.onSnowBuy(fn: () -> ())
	require(script:WaitForChild("EventBoothWindow")).onSnowBuy(fn)
end

function UI.onSnowOdds(fn: () -> ())
	require(script:WaitForChild("EventBoothWindow")).onSnowOdds(fn)
end

-- (eventGacha, issue 2194) The snow globe rolls: whether they are open (the switch, the event running and the server's
-- state) and the window's state (a GachaWindow.State). The window closes by itself when they stop.
function UI.setGacha(open: boolean, globe: any)
	-- (globeGift, issue 3752) the free rolls waiting, for the red "!" on the booth's Snow Globe Open
	local free = if type(globe) == "table" then globe.freeWaiting else nil
	require(script:WaitForChild("EventBoothWindow")).setGacha(
		open,
		if type(free) == "number" then free else 0
	)
	require(script:WaitForChild("GachaWindow")).set(globe)
	local frame = windows.SnowGlobe
	if frame and frame.Visible and not open then
		frame.Visible = false
	end
end

-- (eventGacha) fn(size) on a confirmed bells roll, fn(size) on a Robux price, fn(id) on a confirmed shard buy.
function UI.onGachaRoll(fn: (size: number) -> ())
	require(script:WaitForChild("GachaWindow")).onRoll(fn)
end

function UI.onGachaRobux(fn: (size: number) -> ())
	require(script:WaitForChild("GachaWindow")).onRobux(fn)
end

function UI.onGachaShardBuy(fn: (id: string) -> ())
	require(script:WaitForChild("GachaWindow")).onShardBuy(fn)
end

-- (crateShelf, issue 2622) The Crates window's cards (CrateShelfRules.cards); `show` opens it (the player's own tap on
-- the Pets window's crates row), else it is only drawn again.
function UI.setCrateShelf(cards: { any }, show: boolean?)
	local shelf = require(script:WaitForChild("CrateShelf"))
	shelf.set(cards)
	if show and not windows.CrateShelf.Visible then
		-- (shelfWhole, issue 3874) once its pictures are in; at once with the switch off
		shelf.whenReady(function()
			UI.open("CrateShelf")
		end)
	end
end

-- (crateShelf) fn(kind) on a crate card's Open; fn(kind) on its odds button or Get more.
function UI.onShelfOpen(fn: (kind: string) -> ())
	require(script:WaitForChild("CrateShelf")).onOpen(fn)
end

-- (crateOpenAll, issue 4589) The Crates window's Open all: its state ("off", "ready", "wait"), its tap, and its summary
-- (OpenAllRules.Haul); showCrateHaul is false with the window shut.
function UI.setShelfOpenAll(state: "off" | "ready" | "wait")
	require(script:WaitForChild("CrateShelf")).setOpenAll(state)
end

function UI.onShelfOpenAll(fn: () -> ())
	require(script:WaitForChild("CrateShelf")).onOpenAll(fn)
end

function UI.showCrateHaul(haul: any): boolean
	return require(script:WaitForChild("CrateShelf")).showHaul(haul)
end

function UI.onShelfOdds(fn: (kind: string) -> ())
	require(script:WaitForChild("CrateShelf")).onOdds(fn)
end

-- (switch awayCoins, issue 1568) "+1,240 while away" under the coin pill, or nil; `seen` fades it out (0 to 1).
-- `helpers` (helperAway, issue 2785): the helpers' picture leads it.
function UI.setAwayLine(text: string?, seen: number?, helpers: boolean?)
	HUD.setAwayLine(text, seen, helpers)
end

-- (inviteChip, issue 1776) `on`: the friend chip is the invite button now. fn() when it is tapped.
-- (inviteTop, issue 3290) with that switch the invite is a round icon in the top bar's row (HUD/InviteTop) and the
-- chip steps back; the row button is offered first, so the chip's redraw sees it.
function UI.setInvite(on: boolean)
	require(script:WaitForChild("HUD"):WaitForChild("InviteTop")).set(on)
	HUD.setInvite(on)
end

-- (plusPerks, issue 2531) fn() when the Plus card's Get Roblox Plus is pressed (PlusController asks the server)
function UI.onPlusGet(fn: () -> ())
	require(script:WaitForChild("PlusCard")).onGet(fn)
end

function UI.onInvite(fn: () -> ())
	HUD.onInvite(fn)
	require(script:WaitForChild("HUD"):WaitForChild("InviteTop")).onTap(fn)
end

-- (pickTool, issue 1752) The wash tools as a row at the bottom of the screen (HUD/ToolRow): `row` is
-- PickToolRules.Row, nil for none.
function UI.setToolRow(row: any)
	HUD.setToolRow(row)
end

function UI.wiggleToolRow(index: number)
	HUD.wiggleToolRow(index)
end

function UI.onToolRow(fn: (index: number) -> ())
	HUD.onToolRow(fn)
end

-- Friends in the server for the HUD's friend chip (the Player attribute FriendsHere, switch friendBonus).
function UI.setFriends(friends: unknown)
	require(script:WaitForChild("HUD"):WaitForChild("InviteTop")).setFriends(friends)
	HUD.setFriends(friends)
end

-- The Settings card's "Visitors can come in" from the server (VisitorsAllowed; nil hides the row).
function UI.setVisitors(allowed: boolean?)
	SettingsCard.setVisitors(allowed)
end

-- fn(allowed) when the visitors switch is pressed.
-- Whether Settings shows "Reset my game" (the server's CanResetSave, issue 1037).
function UI.setCanReset(allowed: boolean)
	SettingsCard.setCanReset(allowed)
end

-- The Cat Hotel's state from the server (HotelViewRules.clean) and server time minus os.time() (issue 1051).
function UI.setHotel(state: any, skew: number)
	HotelWindow.set(state, skew)
end

-- fn(room, length) when a stay is picked on the hotel's card: hours, or minutes with hotelBig on, as the server
-- reads it. fn(room) for one ready room, fn(nil) for Collect all.
function UI.onHotelBook(fn: (room: number, length: number) -> ())
	HotelWindow.onBook(fn)
end

-- (hotelExpeditions, issue 3417) The Expedition window: the server's state (ExpeditionViewRules.clean), server time
-- minus os.time(), the player's pets; fn(key, petIds) on Start, fn(slot) on a back crew's tap; the result card.
function UI.setExpeditions(view: any, skew: number, pets: any)
	require(script:WaitForChild("ExpeditionWindow")).set(view, skew, pets)
end

function UI.onExpeditionStart(fn: (key: string, ids: { number }) -> ())
	require(script:WaitForChild("ExpeditionWindow")).onStart(fn)
end

function UI.onExpeditionCollect(fn: (slot: number) -> ())
	require(script:WaitForChild("ExpeditionWindow")).onCollect(fn)
end

-- (tripTeach, issue 4202) The board's page now and whether its picked crew can go; the one button of a step. Read
-- only: TripTeachController points the guide arrow at it.
function UI.expeditionLook(): (string?, boolean)
	return require(script:WaitForChild("ExpeditionBoard")).look()
end

function UI.expeditionPiece(step: string): GuiObject?
	return require(script:WaitForChild("ExpeditionBoard")).piece(step)
end

function UI.showExpeditionResult(
	key: string,
	success: boolean,
	coins: number,
	what: string,
	reward: string?,
	crewPets: { number }?
)
	require(script:WaitForChild("ExpeditionWindow")).showResult(
		key,
		success,
		coins,
		what,
		reward,
		crewPets
	)
end

function UI.onHotelCollect(fn: (room: number?) -> ())
	HotelWindow.onCollect(fn)
end

-- (hotelPets, issue 2001) fn() when the hotel desk's face is tapped to see the next spare pet.
function UI.onHotelNextPet(fn: () -> ())
	HotelWindow.onNextPet(fn)
end

-- (hotelPets) The ids of the player's pets asleep in the Cat Hotel, for the Pets window's mark on their tiles.
function UI.setPetsAway(away: { [number]: boolean })
	PetsWindow.setAway(away)
end

-- (hotelExpeditions, issue 3861) The ids of the player's pets out on an expedition, marked there the same way.
function UI.setPetsOut(out: { [number]: boolean })
	PetsWindow.setOut(out)
end

-- Settings' "Send feedback": shown while `on`, with the sends this visit and the most a visit allows (issue 1081).
function UI.setFeedback(on: boolean, sent: number, most: number)
	SettingsCard.setFeedback(on, sent, most)
	FeedbackCard.setFull(sent >= most)
end

-- fn(choice, note) when the Feedback card's Send is pressed; the card closes, the server thanks.
function UI.onFeedbackSend(fn: (choice: string, note: string) -> ())
	FeedbackCard.onSend(fn)
end

-- fn() when "Reset my game" is pressed twice in Settings.
function UI.onResetSave(fn: () -> ())
	SettingsCard.onReset(fn)
end

function UI.onVisitors(fn: (allowed: boolean) -> ())
	SettingsCard.onVisitors(fn)
end

function UI.setWashStage(stage: string?)
	HUD.setStage(stage)
	ShowHow.setStage(stage, HUD.toolIcon())
	local press = require(script:WaitForChild("HUD"):WaitForChild("PressHint"))
	press.rest(nil) -- (pressHand) a new step starts clear
	press.newStep() -- (washUiFixes) and its bar has not moved yet
end

-- The bar that fills while the player works an area step: fraction 0 to 1 (nil hides it) and the step ("scrub",
-- "brush", "lather", "rinse", "claws"), from ScrubController.meterChanged.
-- (dayEvents, issue 1576) opens or closes the day event's card under its line; a tap does it in play
function UI.setDayCardOpen(on: boolean)
	require(script:WaitForChild("DayBanner")).setOpen(on)
end

-- (eventIcons, issue 2336) shows the live events banner's full lines, as a tap on it does (the UI gate's scene)
function UI.setEventsOpen(on: boolean)
	EventBanner.setOpen(on)
end

function UI.setWashMeter(fraction: number?, step: string?)
	HUD.setMeter(fraction, step)
	ShowHow.meter(step, fraction) -- (stepHint) the lather and the rinse are two minigames
	require(script:WaitForChild("HUD"):WaitForChild("PressHint")).step(step) -- (tapRub) it rubs where the step does
	if fraction ~= nil and fraction > 0 then
		ShowHow.progress()
		-- (washUiFixes, issue 3166) the "hold to clean" hand waits while the bar moves
		require(script:WaitForChild("HUD"):WaitForChild("PressHint")).moved()
	end
end

-- (switch ownerSpectateWash, issue 4754) The step list and the bar of the wash the game's owner watches (Spa/WashWatch):
-- only drawn, with none of the hints a wash of the player's own gets.
function UI.setWatchedWash(
	stage: string?,
	plan: { string },
	fraction: number?,
	step: string?,
	over: boolean?
)
	if over then
		HUD.letGo()
	end
	HUD.setStage(stage)
	HUD.setPlan(plan)
	HUD.setMeter(fraction, step)
end

-- The later steps ("bath", "claws") this cat's wash takes, for the step bar (#267).
function UI.setWashPlan(later: { string })
	HUD.setPlan(later)
end

function UI.setTip(tip: { step: number, total: number, say: string, hidden: boolean? }?)
	HUD.setTip(tip)
end

-- The Cat Index window's stamps, New! marks, star tier and Spa Sign share (IndexWindowController).
function UI.setIndex(
	entries: { [string]: IndexRules.Entry },
	newCats: { [string]: boolean },
	tier: number,
	rarer: number?,
	rush: number?
)
	CatIndex.set(entries, newCats, tier, rarer, rush)
	require(script:WaitForChild("IndexTabs")).set(entries, newCats, tier, rarer, rush) -- (indexTabs, issue 2189)
end

-- (indexMilestones, issue 1505) The Index milestones (IndexMilestones.rows) and the permanent bonuses won.
function UI.setIndexMilestones(rows: { any }, bonus: { string })
	CatIndex.setMilestones(rows, bonus)
	require(script:WaitForChild("IndexTabs")).setMilestones(rows, bonus)
end

-- fn(key) when a reached Index milestone's Claim pill is tapped.
function UI.onIndexClaim(fn: (key: string) -> ())
	CatIndex.onClaim(fn)
	require(script:WaitForChild("IndexTabs")).onClaim(fn)
end

-- fn() each time the Cat Index window closes.
function UI.onIndexClosed(fn: () -> ())
	CatIndex.onClosed(fn)
	require(script:WaitForChild("IndexTabs")).onClosed(fn)
end

-- For the UI gate: the Cat Index detail for `cat`, or the grid for nil.
-- (indexBonus) The Index's bonus breakdown open or closed, as its Details button does.
function UI.showIndexBonus(on: boolean)
	CatIndex.showBonus(on)
end

function UI.showIndexDetail(cat: string?)
	CatIndex.showDetail(cat)
end

-- For the UI gate: the Cat Index page `name` ("All", a rarity or "Special").
function UI.showIndexPage(name: string)
	CatIndex.showPage(name)
end

-- For the UI gate (indexTabs, issue 2189): the tabbed Index's tab `name`, chip `chip` and picked card `id`.
function UI.showIndexTab(name: string, chip: string?, id: string?)
	require(script:WaitForChild("IndexTabs")).show(name, chip, id)
end

-- The customers at the door for "Who's next?" and the waiting faces (QueueWindowController).
function UI.setQueue(
	cards: { QueueViewRules.Card },
	headline: string,
	pickable: { [number]: boolean }
)
	Preload.cats(cards :: { any }) -- (switch windowPreload, issue 3649) each waiting cat's face at its dirt level, ahead
	QueueWindow.set(cards, headline, pickable)
	Waiting.set(cards)
	Recap.setPick(cards :: { any }, pickable) -- (switch recapPick, issue 3195) the waiting cats beside Next cat
end

-- (switch recapPick) fn(place): whether the cat at that counter place sits there, out of its crate (RecapController,
-- from CarryController); the recap shows a face only for such a cat.
function UI.setRecapPickReady(fn: ((place: number) -> boolean)?)
	Recap.pickReady = fn
end

-- (switches recapHire and recapDaily, issues 5168 and 5354) fn(): the quest's own way now, whose button the recap card
-- shows, or nil (RecapController).
function UI.setRecapHire(fn: typeof(Recap.hire))
	Recap.hire = fn
end

-- (switch tomorrowRecap, issue 5316) fn(): tomorrow's gift for the result card that opens now, or nil; seen() once it is on
-- screen (TomorrowController).
function UI.setRecapGift(fn: typeof(Recap.gift), seen: typeof(Recap.giftSeen))
	Recap.gift, Recap.giftSeen = fn, seen
end

-- fn(place) when the player presses Wash next on "Who's next?".
function UI.onQueuePick(fn: (place: number) -> ())
	QueueWindow.onPick(fn)
end

-- The tutorial's dim step on the HUD button that opens `window`; false when that button is not on screen.
function UI.pointAt(window: string, say: string, done: (() -> ())?): boolean
	local button = SideButtons.find(window)
	if button == nil or not button.Visible or SideButtons.isAside() then
		return false
	end
	Spotlight.point(button, say, done)
	return Spotlight.isOn()
end

function UI.clearPointer()
	Spotlight.clear()
end

function UI.onSettingsChanged(fn: (SettingsRules.Settings) -> ())
	table.insert(settingsListeners, fn)
end

-- Draws these values on the Settings card (when the controller resets them).
function UI.showSettings(settings: SettingsRules.Settings)
	SettingsCard.show(settings)
end

function UI.showBubble(
	bubble: BubbleRules.Bubble,
	onPress: (() -> ())?,
	onGone: ((closed: boolean) -> ())?
)
	SudsBubble.show(bubble, onPress, onGone)
end

function UI.hideBubble()
	SudsBubble.hide()
end

-- (switch likeAsk) Suds's like ask for the good `moment` the server named (LikeAskViewRules). "Sure!" opens the gift
-- card, whose first row is the like; `answer` gets "yes", "no" (the player's X) or "closed" (it went by itself), once.
function UI.showLikeAsk(moment: string, answer: (LikeAskViewRules.Answer) -> ())
	local pressed = false
	SudsBubble.show(LikeAskViewRules.bubble(moment), function()
		pressed = true
		UI.open(GiftViewRules.WINDOW)
	end, function(closed: boolean)
		answer(LikeAskViewRules.answer(pressed, closed))
	end)
end

function UI.bubbleShown(): boolean
	return SudsBubble.isShown()
end

-- (switch recapPickWide, issue 3212) Suds's bubble comes out of the calm after a wash now (popupHold keeps it out of
-- sight for a few seconds after the wash screen): the opening's tub guide shows with the tap on "Open the spa!".
-- Never during a wash.
function UI.bubbleOutOfCalm()
	if not washFocus then
		SudsBubble.setFocus(false)
	end
end

-- True while something would sit over Suds's bubble: a window, the full recap card or the dim step. The compact
-- recap strip does not count: the bubble sits above it (issue 626), so a tip need not wait for the strip's tap.
function UI.bubbleBlocked(): boolean
	for _, frame in windows do
		if frame.Visible then
			return true
		end
	end
	return (Recap.isOpen() and not Recap.stripShown()) or Spotlight.isOn()
end

-- The bubble on screen now, or nil.
function UI.shownBubble(): BubbleRules.Bubble?
	return if SudsBubble.isShown() then SudsBubble.current() else nil
end

-- True while something the player is reading or choosing is up: a window, the recap card or strip, or the dim step.
function UI.busy(): boolean
	for _, frame in windows do
		if frame.Visible then
			return true
		end
	end
	return Recap.isOpen() or Spotlight.isOn()
end

-- True while a wash is under way (the HUD's step line is up): a walk-up station waits (WalkUpController).
function UI.washing(): boolean
	return HUD.washing()
end

-- Opens the crate window on crate `kind`, `count` of them held, with its chance list (CrateViewRules.rows).
function UI.showCrate(kind: string, count: number, rows: { CrateViewRules.Row })
	CrateWindow.set(kind, count, rows)
	if not windows.Crate.Visible then
		UI.open("Crate")
	end
end

-- Draws the crate window again (a crate came or went) without opening it.
function UI.setCrate(kind: string, count: number, rows: { CrateViewRules.Row })
	CrateWindow.set(kind, count, rows)
end

function UI.onCrateOpen(fn: (kind: string) -> ())
	CrateWindow.onOpen(fn)
end

-- The crate window's Robux rows (CrateViewRules.shopRows), {} for none.
function UI.setCrateShop(rows: { CrateViewRules.ShopRow })
	CrateWindow.setShop(rows)
end

-- fn(key) when a Robux row's price button is pressed.
function UI.onCrateBuy(fn: (key: string) -> ())
	CrateWindow.onBuy(fn)
end

-- The pets window's pets and which helpers are hired (PetsWindowController).
function UI.setPets(pets: { CrateRules.Pet }, hired: { [string]: boolean }, second: boolean?)
	PetsWindow.set(pets, hired, second)
	require(script:WaitForChild("IndexTabs")).setPets(pets) -- the Index's Pets tab (indexTabs, issue 2189)
	HelpersWindow.setPets(pets, second) -- the pet box on each hired helper's row (switch helperPets, issue 929)
end

function UI.onPetPlace(fn: (id: number, slot: string?) -> ())
	PetsWindow.onPlace(fn)
end

-- (equipBest, issue 1585) fn(moves) on the Pets window's Equip Best: { { id, slot } }, best slot first.
-- (spaSupplies, issue 1616) the Supplies window: the uses held per item, the ready one, the bomb's chances and the
-- coins; the Supplies button wears the ready item's picture. `first`: (shampooFirst) the first Bubble Shampoo pack's
-- own price while it is there to buy
function UI.setSupplies(
	held: { [string]: number },
	ready: (string | { string })?,
	odds: { any },
	coins: number,
	first: number?
)
	-- one ready item, or with supplyStack (issue 1884) every ready one: up to four small pictures on the button
	local list: { string } = if type(ready) == "table" then ready elseif ready then { ready } else {}
	SupplyWindow.show(held, list, odds, coins, first)
	local pictures: { string } = {}
	for _, item in list do
		local picture = SupplyViewRules.PICTURES[item]
		if picture then
			table.insert(pictures, picture)
		end
	end
	SideButtons.setBadges(SupplyWindow.WINDOW, pictures, true)
end

function UI.onSupplyReady(fn: (item: string?, on: boolean?) -> ())
	SupplyWindow.onReady(fn)
end

function UI.onSupplyBuy(fn: (item: string) -> ())
	SupplyWindow.onBuy(fn)
end

-- (bestPoint, issue 4168) The Pets window's Equip Best button while a press would move a pet and nothing is over
-- it, and the crates still held (PetsWindow.bestTarget).
function UI.petsBestTarget(): (GuiButton?, number)
	return PetsWindow.bestTarget()
end

function UI.onPetEquipBest(fn: (moves: { { id: number, slot: string } }) -> ())
	PetsWindow.onEquipBest(fn)
end

function UI.onPetFuse(fn: (ids: { number }) -> ())
	PetsWindow.onFuse(fn)
end

-- (fuseCheer, issue 3886) The server fused three pets into `pet` (its PetFused, from PetsWindowController): the Pets
-- window shows its fuse moment; a Fuse all's pets told together make one moment.
function UI.petFused(pet: { id: number, kind: string, star: number })
	PetsWindow.fused(pet)
end

-- (fuseAll, issue 3519) fn(sig) when Fuse all is confirmed: the sig of the plan the confirm showed (FuseAllRules).
function UI.onPetFuseAll(fn: (sig: string) -> ())
	PetsWindow.onFuseAll(fn)
end

-- The helpers' shown names (the server's filtered StaffName_<id>; missing means the default) and whether a hired
-- helper's row in Pets offers Rename (StaffNameController, switch staffRename, issue 487).
function UI.setStaffNames(names: { [string]: string }, on: boolean)
	PetsWindow.setNames(names, on)
end

-- fn(helperId) when a helper's Rename is pressed in the pets window.
function UI.onRenamePick(fn: (id: string) -> ())
	PetsWindow.onRename(fn)
end

-- The Helpers window's rows (HelpersController, HelperViewRules.rows), whether hired helpers offer Rename (switch
-- staffRename) and whether Lou's row points to his pass in the Shop (switch passes, his price known).
function UI.setHelpers(rows: { HelperViewRules.Row }, rename: boolean, shop: boolean)
	HelpersWindow.set(rows, rename, shop)
end

-- The Build window's rows (BuildWindowController, BuildViewRules.builds and .upgrades).
function UI.setBuild(builds: { BuildViewRules.Row }, upgrades: { BuildViewRules.Row })
	BuildWindow.set(builds, upgrades)
end

-- (buildPark, issue 1939) The Build window's "Old builds: ..." line; nil for none.
function UI.setBuildOld(text: string?)
	BuildWindow.setOld(text)
end

-- The builds for the build tracker (switch buildTrack, issue 1511): the running ones (BuildRules.cleanBuilds), the
-- server's time minus os.time() and the item ids waiting for a tap.
function UI.setBuildTrack(builds: { [string]: any }, offset: number, ready: { string }?)
	BuildTracker.set(builds, offset, ready)
end

-- (finishPill, issue 1755) Finish now on a running build's pill in the Build window: `offer(slot, left)` gives the
-- offer of the build in `slot` with `left` seconds to go (FinishPillRules.offer) or nil, and `pressed(slot)` runs when
-- its button is pressed. The UI fires no remote.
function UI.useBuildFinish(
	offer: (slot: string, left: number) -> BuildTracker.FinishOffer?,
	pressed: (slot: string) -> ()
)
	BuildTracker.useFinish(offer, pressed)
end

-- (pillBell, issue 1837) The long build bell beside a pill: `slotOf()` is the slot whose pill wears it or nil, and
-- `pressed(slot)` runs when it is pressed. The UI opens no prompt.
function UI.useBuildBell(slotOf: () -> string?, pressed: (slot: string) -> ())
	BuildTracker.useBell(slotOf, pressed)
end

-- (finishPill) Draws the pills' Finish now buttons again, after a price or the saved finishes changed.
function UI.refreshBuildFinish()
	BuildTracker.refreshFinish()
end

-- fn(key, ready) when a build tracker pill is tapped: the slot of a running build, the item id of a ready one.
function UI.onBuildTrack(fn: (key: string, ready: boolean) -> ())
	table.insert(buildTrackListeners, fn)
end

-- fn(kind, id) when a row's Build or Buy is pressed in the Build window.
-- (busyOffer, issue 1741) The Build window's "Your builder is busy" line, and its See button.
function UI.setBuildOffer(show: boolean)
	BuildWindow.setOffer(show)
end

function UI.onBuildOffer(fn: () -> ())
	BuildWindow.onOffer(fn)
end

-- (hotelMenu, issue 1717) Opens the Build window with one row lit in gold, on the player's own tap.
function UI.lightBuild(kind: string, id: string)
	UI.open(BuildViewRules.WINDOW)
	BuildWindow.light(kind, id)
end

function UI.onBuildPress(fn: (kind: string, id: string) -> ())
	BuildWindow.onPress(fn)
end

-- (helperTabs, issue 2218) The Helpers window's Your tub tab (BuildWindowController, HelperTabRules.view); nil while
-- there is none.
function UI.setHelperTub(view: any)
	HelpersWindow.setTub(view)
	BuildWindow.setTub(view) -- (tubInBuild, issue 2349) Your tub as a Build window tab
end

-- (helperTabs) fn(id) when the Your tub tab's green button is pressed: the Tub look step to build.
function UI.onHelperTubPress(fn: (id: string) -> ())
	HelpersWindow.onTub(fn)
	BuildWindow.onTub(fn) -- (tubInBuild)
end

-- The two lines shown around Roblox's leave screen (LeaveLinesController, LeaveLineRules); nil leaves one out.
function UI.setLeaveLines(top: string?, bottom: string?)
	LeaveLines.set(top, bottom)
end

-- Shows the leave lines while Roblox's menu is open.
-- (leaveScreen, issue 1569) The clean leave screen in place of the lines: this visit's coins and what fills while away.
function UI.setLeaveScreen(on: boolean, visit: string?, away: string?)
	LeaveLines.setScreen(on, visit, away)
end

function UI.showLeaveLines(on: boolean)
	LeaveLines.setShown(on)
end

-- (pauseSummary, issue 2539) The full screen summary behind Roblox's Escape menu: this visit's "+284" (nil leaves
-- its card out) and PauseSummaryRules' Next time rows; shown and hidden at once.
function UI.setPauseSummary(visit: string?, rows: { any })
	require(script:WaitForChild("PauseSummary")).set(visit, rows)
end

function UI.showPauseSummary(on: boolean)
	require(script:WaitForChild("PauseSummary")).setShown(on)
end

-- (leaveSell, issue 3299) The big hooks over the pause summary's backdrop: LeaveSellRules.hooks, or nil for the
-- pause summary's own cards. Shown and hidden with the pause summary. `loud` (leaveLoud, issue 4740): the hooks are
-- LeaveLoudRules.hooks, and UI/LeaveLoud draws them in place of UI/LeaveSell.
function UI.setLeaveSell(hooks: { any }?, loud: boolean?)
	require(script:WaitForChild("PauseSummary")).setPlain(hooks ~= nil)
	local LeaveSell = require(script:WaitForChild("LeaveSell"))
	LeaveSell.set(if loud then {} else hooks or {})
	LeaveSell.setShown(hooks ~= nil and not loud)
	require(script:WaitForChild("LeaveLoud")).show(if loud then hooks else nil)
end

-- (leaveLoud) Fetches the pictures (Icons names) the loud leaving screen would show now, so they are there as it opens.
function UI.warmLeaveLoud(icons: { string })
	require(script:WaitForChild("LeaveLoud")).warm(icons)
end

-- fn(helperId) when a helper's Takes button is pressed in the Helpers window.
function UI.onHelperMode(fn: (id: string) -> ())
	HelpersWindow.onMode(fn)
end

-- fn(helperId) when a helper's Hire is pressed in the Helpers window (menuOnly, issue 1033).
function UI.onHelperHire(fn: (id: string) -> ())
	HelpersWindow.onHire(fn)
end

-- fn(helperId) when a helper's Level up is pressed in the Helpers window.
function UI.onHelperLevel(fn: (id: string) -> ())
	HelpersWindow.onLevel(fn)
end

-- fn(helperId) when a helper's Rename is pressed in the Helpers window.
function UI.onHelperRename(fn: (id: string) -> ())
	HelpersWindow.onRename(fn)
end

-- (helperLooks) fn(id) when a hired helper's outfit button in Helpers is pressed.
function UI.onHelperLookOpen(fn: (id: string) -> ())
	HelpersWindow.onLook(fn)
end

-- (helperLooks) Fills the look card for helper `id` (named `name`): the looks on offer and the look and smock shown
-- now; with `open` it opens too.
function UI.showHelperLook(
	id: string,
	name: string,
	looks: { string },
	look: string,
	smock: string,
	open: boolean
)
	local card = require(script:WaitForChild("HelperLookCard"))
	card.show(id, name, looks, look, smock)
	if open then
		UI.open(card.WINDOW)
	end
end

-- (helperLooks) The helper the open look card shows, or nil when it is closed.
function UI.helperLookShown(): string?
	return require(script:WaitForChild("HelperLookCard")).shownFor()
end

-- (helperLooks) The model a look is drawn with when it has no picture, and fn(id, look, smock) on a pick.
function UI.setHelperLookPreview(fn: (look: string, smock: string) -> Model?)
	require(script:WaitForChild("HelperLookCard")).setPreview(fn)
end

-- (helperLooks, issue 2329) What each hired helper shows, as the server sent it back (id to look and smock; empty with
-- the switch off): every picture of that helper (Helpers, Pets, the look card) follows it.
function UI.setHelperLooks(looks: { [string]: { look: string, smock: string } })
	require(script:WaitForChild("HelperFace")).set(looks)
end

function UI.onHelperLookPick(fn: (id: string, look: string, smock: string) -> ())
	require(script:WaitForChild("HelperLookCard")).onPick(fn)
end

-- (townMap, issue 2047) The map card's six roofs: each slot's owner and which is the player's own.
function UI.setTownSpas(spas: { { slot: number, userId: number?, own: boolean } })
	require(script:WaitForChild("TownMapCard")).setSpas(spas)
end

-- (townMap) While a cat is carried, Go is dimmed and the Home button hidden (issue 2557: no crate picture).
function UI.setTownCarrying(on: boolean)
	require(script:WaitForChild("TownMapCard")).setCarrying(on)
end

-- (townMap) A red dot on a station's pin while it has something new for this player; the Map button shows "!" too.
function UI.setTownNew(station: string, on: boolean)
	local card = require(script:WaitForChild("TownMapCard"))
	card.setNew(station, on)
	SideButtons.setAlert(card.WINDOW, card.anyNew())
end

-- (townMap) The Home button while the player is away from their spa; it waits while a window is open (with teleportSpa
-- syncControls hides it the moment one opens), during a wash and while the game HUD is off.
function UI.setTownHome(away: boolean)
	local shown = away
		and LiveFlags.isOn("gameHud")
		and not SideButtons.isAside()
		and not UI.anyWindowOpen()
	require(script:WaitForChild("TownMapCard")).setHome(shown)
end

-- (profile, issue 2192) the Profile card's numbers from the server (ProfileRules.View), and whether it shows now
function UI.setProfile(view: any)
	require(script:WaitForChild("ProfileCard")).set(view)
end

function UI.profileOpen(): boolean
	return require(script:WaitForChild("ProfileCard")).isOpen()
end

-- (townMap) fn(spot) when Go or Home is pressed: a TownMapRules spot. The card closes.
function UI.onTownGo(fn: (spot: string) -> ())
	local card = require(script:WaitForChild("TownMapCard"))
	card.onGo(function(spot: string)
		card.close()
		fn(spot)
	end)
end

-- (hotelGroupSkip, issue 3371) Opens the card that says joining the group skips the Cat Hotel wait.
function UI.showHotelSkip()
	UI.open(HotelSkipCard.WINDOW)
end

-- fn() when the card's Join the group is pressed. The card closes.
function UI.onHotelSkipJoin(fn: () -> ())
	HotelSkipCard.onJoin(fn)
end

-- Opens the Rename card for helper `id`, with the name shown now and the default name.
function UI.showRename(id: string, shown: string, default: string)
	RenameCard.show(id, shown, default)
	UI.open(RenameCard.WINDOW)
end

-- fn(id, text) when the Rename card sends a name ("" for the default). The card closes; the name shows once the
-- server sends it back filtered.
function UI.onRenameSave(fn: (id: string, text: string) -> ())
	RenameCard.onSave(fn)
end

-- The check in card: the day waiting (1 to 7, or nil), the days taken, and whether the good crate's chance list can
-- open (CheckinController).
function UI.setCheckin(ready: number?, days: number, chances: boolean)
	CheckinCard.set(ready, days, chances)
end

function UI.onCheckinClaim(fn: () -> ())
	CheckinCard.onClaim(fn)
end

function UI.onCheckinChances(fn: (kind: string) -> ())
	CheckinCard.onChances(fn)
end

-- The CatPass window (switch catPass, issue 1883): the server's state (nil between seasons), the paid track's Robux
-- price (nil while it does not sell) and whether a crate's chance list can open. The listeners are the window's
-- taps; CatPassController sends them on.
function UI.setCatPass(state: any, price: number?, chances: boolean)
	CatPassWindow.set(state, price, chances)
	require(script:WaitForChild("PassSales")).set(state, price) -- (passSales, issue 3377) the Shop's CatPass tab
	ShopWindow.passChanged()
	QuestBook.setPass(state) -- (questPassAwards, issue 2215) the Quests window's Pass tab
end

-- (switch passWear) The outfits and themes the player owns and has on (PassWearRules.State; nil with the switch
-- off), and the tap on one's tile: kind and item, "none" to take the kind off. CatPassController sends it on.
function UI.setPassWear(wear: any)
	CatPassWindow.setWear(wear)
	require(script:WaitForChild("IndexTabs")).setWear(wear) -- the Index's Cosmetics tab (indexTabs, issue 2189)
end

function UI.onPassWear(fn: (kind: string, item: string) -> ())
	CatPassWindow.onWear(fn)
end

function UI.onCatPassClaim(fn: (track: string, level: number) -> ())
	CatPassWindow.onClaim(fn)
end

function UI.onCatPassClaimAll(fn: () -> ())
	CatPassWindow.onClaimAll(fn)
end

function UI.onCatPassBuy(fn: () -> ())
	CatPassWindow.onBuy(fn)
end

function UI.onCatPassChances(fn: (kind: string) -> ())
	CatPassWindow.onChances(fn)
end

-- The quest book: the server's quests (QuestViewRules.clean), the weekly crate taken, and whether its chance list
-- can open (QuestController); `dayEnds` (questCards) is when the daily quests reset, nil when not known.
function UI.setQuests(
	entries: { QuestViewRules.Entry },
	crateTaken: boolean,
	chances: boolean,
	dayEnds: number?
)
	QuestBook.set(entries, crateTaken, chances, dayEnds)
	HUD.setQuests(entries) -- the tracker under the coins (switch questTracker, issue 1250)
end

-- (guideQuest, issue 1581) The guide quest's step in the side panel (GuideController), or nil for none.
function UI.setGuide(line: any)
	HUD.setGuide(line)
end

-- (firstClaimArrow, issue 4475) the goal card's Claim while it waits for a tap, else nil
function UI.claimButton(): GuiButton?
	return HUD.claimButton()
end

-- (mainQuestPays, issue 4575) whether the card shows a done quest, and its Claim pressed for the player
function UI.questWaits(): boolean
	return HUD.questWaits()
end

function UI.questPaid(): boolean
	return HUD.questPaid()
end

function UI.payQuest()
	HUD.payQuest()
end

-- (guideClaim, guideGo; issues 1895 and 1894) fn(kind, id) when the player presses the guide step's Claim or Go.
function UI.onGuidePress(fn: (kind: string, id: string?) -> ())
	HUD.onGuidePress(fn)
end

-- (guideGo) Opens `window` when its HUD button is on screen for the player to find again; false when it is not.
function UI.openIfShown(window: string): boolean
	local button = SideButtons.find(window)
	local frame: Frame? = windows[window]
	if button == nil or not button.Visible or SideButtons.isAside() or frame == nil then
		return false
	end
	UI.open(window)
	return true
end

function UI.onQuestChances(fn: (kind: string) -> ())
	QuestBook.onChances(fn)
end

-- (questPassAwards, issue 2215) The Quests window's Awards tab: the achievement tracks and the titles they give
-- ({ tracks, titles }, read by QuestTabsViewRules.clean; nil for none), from the achievements controller.
function UI.setAwards(awards: any)
	QuestBook.setAwards(awards)
end

-- (questPassAwards) fn(trackId) on a track's Claim, fn(titleId) on a title's Wear; the controller sends them on and
-- the server checks each.
function UI.onAwardClaim(fn: (id: string) -> ())
	QuestBook.onAwardClaim(fn)
end

function UI.onTitleWear(fn: (id: string) -> ())
	QuestBook.onTitleWear(fn)
end

-- The shop's pass cards (ShopController, ShopViewRules.cards).
function UI.setShop(cards: { ShopViewRules.Card })
	ShopWindow.set(cards)
end

function UI.showShopInfo(key: string)
	ShopWindow.showInfo(key)
end

function UI.onShopBuy(fn: (key: string) -> ())
	ShopWindow.onBuy(fn)
end

-- (storeTabs, issue 1769) what the store's other tabs hold: the crate rows, the Starter Pack while its clock runs, and
-- whether the CatPass is on, with (shopLook) its paid track's Robux price when known, and (thankYouItem) the Thank
-- You item's price, which shows its Featured card (ShopController).
function UI.setStore(
	crates: { any },
	starter: { price: number?, name: string }?,
	catPass: boolean,
	catPassPrice: number?,
	thankYouPrice: number?,
	everyPass: any?, -- (allPasses) AllPassesRules.Card
	packs: { { key: string, price: number?, owned: boolean } }? -- (looksPacks)
)
	ShopWindow.setStore(crates, starter, catPass, catPassPrice, thankYouPrice, everyPass, packs)
end

-- (codesWalkUp, issue 2335) the Shop's next draw glows tab `id`: the Codes stand opens the Shop on Featured and its
-- Codes tab glows, so the store is seen first and the codes are one tap away.
function UI.nudgeShopTab(id: string)
	ShopWindow.nudge(id)
end

-- (storeTabs) fn(kind, key) when a store card that opens another window is tapped.
function UI.onStoreOther(fn: (kind: string, key: string) -> ())
	ShopWindow.onOther(fn)
end

-- (shopFunnel, issue 2153) fn("tab") or fn("info") when a player taps another Shop tab or opens an item's info card.
function UI.onShopUse(fn: (use: string) -> ())
	ShopWindow.onUse(fn)
end

-- (shopTrack, issue 4610) which Shop tab shows and what is tapped there (ShopWindow.onTrack).
function UI.onShopTrack(fn: (what: string, key: string?, how: string?) -> ())
	ShopWindow.onTrack(fn)
end

-- Opens the Send feedback card fresh (Settings' button, and with feedbackStand the stand's prompt, issue 1766).
function UI.openFeedback()
	FeedbackCard.reset()
	UI.open(FeedbackCard.WINDOW)
end

-- (feedbackWalkUp, issue 2418) puts the cursor in the Send feedback card's note while the card shows (a keyboard
-- player who walked up to the mailbox and stood still; FeedbackStandController).
function UI.focusFeedbackNote()
	FeedbackCard.focus()
end

-- (streetBoard, issue 1767) the street board's words for its window (BoardController).
function UI.setBoard(board: any)
	require(script:WaitForChild("BoardWindow")).set(board)
end

-- (townStall, issue 2050) the Travelling Stall card's state (a StallCard.State, TownStallController).
function UI.setStall(stall: any)
	require(script:WaitForChild("StallCard")).set(stall)
end

-- (stallStock, issue 3576) the stock stall's countdown line only, no rebuild of its cards.
function UI.setStallNext(text: string)
	require(script:WaitForChild("StallCard")).setNext(text)
end

-- (townStall) fn(slot) when a stall slot's buy is confirmed.
function UI.onStallBuy(fn: (slot: string) -> ())
	require(script:WaitForChild("StallCard")).onBuy(fn)
end

-- (codes, issue 1769) fn(text) when the Codes tab's Redeem is pressed.
function UI.onRedeemCode(fn: (text: string) -> ())
	ShopWindow.onRedeem(fn)
end

-- (codes) the server's answer to a code (nil: the used list alone) and the player's used codes.
function UI.setCodes(
	ok: boolean?,
	icon: string?,
	used: { { code: string, icon: string, amount: string?, name: string? } },
	why: string?,
	got: string? -- (codeRewards) what a true answer paid, in words
)
	ShopWindow.setCodes(ok, icon, used, why, got)
end

-- (storeTabs) shows the store's tab `id`.
function UI.showShopTab(id: string)
	ShopWindow.showTab(id)
end

-- The starter pack window (StarterController): its three cards, the pack's price or nil, and the offer's end time.
function UI.setStarter(items: { StarterViewRules.Item }, pack: number?, endsAt: number?)
	StarterWindow.set(items, pack, endsAt)
	StarterAd.set(items, pack)
end

-- (coinOffer, issue 1807) The launch coin offer in the side ad spot: `on` gives it the spot (the Starter Pack's ad
-- then stays in the Shop), `offer` is what it shows or nil (CoinOfferRules.offer).
function UI.setCoinOffer(on: boolean, offer: any)
	StarterAd.setOffer(on, offer)
end

-- (groupAsk, issue 4507) The group tile in the Starter Pack's spot (HUD/GroupTile): what it shows, or nil for none.
function UI.setGroupTile(view: any)
	require(script:WaitForChild("HUD"):WaitForChild("GroupTile")).set(view)
end

-- (packAfterGift, issue 5143) Whether it is on the screen now.
function UI.groupTileShown(): boolean
	return require(script:WaitForChild("HUD"):WaitForChild("GroupTile")).box() ~= nil
end

-- (boostSooner, issue 5144) Whether a finger or the mouse is down on an offer beside the 2x money's place.
function UI.offerPressed(): boolean
	local holder = require(script:WaitForChild("HUD"):WaitForChild("OfferStack")).holder()
	local pieces: { Instance } = if holder then holder:GetDescendants() else {}
	for _, piece in pieces do
		if piece:IsA("GuiButton") and piece.GuiState == Enum.GuiState.Press then
			return true
		end
	end
	return false
end

-- (groupAsk) seen() when the tile comes on screen, join() and no() on its two buttons. The UI fires no remote.
function UI.onGroupTile(handlers: any)
	require(script:WaitForChild("HUD"):WaitForChild("GroupTile")).on(handlers)
end

-- (groupGift, issue 4748) The reward card behind the FREE gift: what a join gives now, its answer line ("checking",
-- "notYet" or nil) and claim() on its one button. The UI fires no remote and opens no prompt.
function UI.setGroupGift(rewards: any)
	require(script:WaitForChild("GroupGiftCard")).set(rewards)
end

function UI.groupGiftNote(note: any)
	require(script:WaitForChild("GroupGiftCard")).note(note)
end

function UI.onGroupGiftClaim(claim: () -> ())
	require(script:WaitForChild("GroupGiftCard")).onClaim(claim)
end

-- (coinOffer) buy(key) when the offer's card is tapped, info(key) when its "i" is. The UI fires no remote.
function UI.onCoinOffer(buy: (key: string) -> (), info: (key: string) -> ())
	StarterAd.onOffer(buy, info)
end

-- (coinBoostButton, issue 2358) The coin boost button in the quick menu: `boost` is CoinBoostViewRules.boost's pass
-- (nil hides it).
function UI.setCoinBoost(boost: any)
	-- (coinOfferTile, issue 3241) on a short screen the same button shows the launch coin offer (HUD/CoinTile)
	require(script:WaitForChild("HUD"):WaitForChild("CoinTile")).setBoost(boost)
end

-- (coinBoostButton) fn() when the coin boost button is tapped; the UI fires no remote.
function UI.onCoinBoost(fn: () -> ())
	require(script:WaitForChild("HUD"):WaitForChild("CoinTile")).onTap(fn)
end

-- The gift stand's card (GiftCardController): GiftController.state().
function UI.setGift(state: GiftViewRules.State)
	GiftCard.set(state)
end

-- fn(key) when a gift step's button is pressed ("favourite" or "group").
function UI.onGiftStep(fn: (key: string) -> ())
	GiftCard.onStep(fn)
end

-- fn() when Get Starcoat is pressed.
function UI.onGiftClaim(fn: () -> ())
	GiftCard.onClaim(fn)
end

-- fn(answer) for the like how-to on the gift card (switch likeHowTo, issue 869): nil when it shows, then "yes" or
-- "closed", for the ask_shown and ask_answered events.
function UI.onLikeHowTo(fn: (answer: string?) -> ())
	GiftCard.onHowTo(fn)
end

-- fn() when Get pack is pressed.
function UI.onStarterBuy(fn: () -> ())
	StarterWindow.onBuy(fn)
	StarterAd.onBuy(fn) -- switch starterCard: a tap on the HUD card asks for the purchase prompt (issue 1080)
end

-- The HUD side button that opens `window`, or nil while it is not drawn.
function UI.sideButton(window: string): TextButton?
	return SideButtons.find(window)
end

-- A short chip under a HUD side button's caption, or nil to clear it.
function UI.setSideNote(window: string, text: string?)
	SideButtons.setNote(window, text)
end

-- (moreArrow, issue 1593) The side menu arrow's first-time "!", and fn() the first time the tray opens with it.
function UI.setMoreFirst(on: boolean)
	SideButtons.setMoreFirst(on)
end

function UI.onMoreOpened(fn: () -> ())
	SideButtons.onMoreOpened(fn)
end

-- (crateMenu, issue 1518) A red "!" on a HUD side button while something waits behind it.
-- (crateBang, issue 2607, Derek: "when crates are in inventory to be opened show the red exclamation marks are the
-- proper place") a window that is a tab of another (Pets in Cats) also lights its group lead's button, since with
-- hudQuick the tab's own button is not shown: unopened crates light Cats, the Pets tab and the crates row.
local sideAlerts: { [string]: boolean } = {}
function UI.setSideAlert(window: string, on: boolean)
	sideAlerts[window] = on
	SideButtons.setAlert(window, on)
	local WindowTabs = require(script:WaitForChild("WindowTabs"))
	if not LiveFlags.isOn("crateBang") then
		return
	end
	for _, lead in WindowTabs.leadsOf(window) do
		local lit = sideAlerts[lead] == true
		for _, tab in WindowTabs.tabsOf(lead) do
			if tab.window ~= lead and sideAlerts[tab.window] == true and tab.shown() then
				lit = true
			end
		end
		SideButtons.setAlert(lead, lit)
		-- lit only by a tab's alert: the lead's own tab in the row stays plain (WindowTabs.waiting wrapper below)
		WindowTabs.borrowed[lead] = lit and sideAlerts[lead] ~= true
	end
end

-- (crateMenu) The crates the player holds, for the Pets window's crates row (nil kind or 0 hides it), and the
-- row's Look inside tap.
function UI.setPetCrates(kind: string?, count: number)
	PetsWindow.setCrates(kind, count)
end

function UI.onPetCrate(fn: (kind: string) -> ())
	PetsWindow.onCrate(fn)
end

-- (crateOpenNow, issue 1941) fn(kind) on the Pets window's crates row Open, shown instead of Look inside.
function UI.onPetCrateOpen(fn: (kind: string) -> ())
	PetsWindow.onCrateOpen(fn)
end

-- (questTabs, issue 1519) Shows the Quests window's tab "today" or "week" (questPassAwards: also "awards" or "pass").
function UI.questTab(key: "today" | "week" | "awards" | "titles" | "pass")
	QuestBook.pickTab(key)
end

-- (goArrow, issue 2640) Window `name`'s layer, or nil when there is no such window: a guide finds the one button to
-- point at inside it.
function UI.windowFrame(name: string): Frame?
	return windows[name]
end

-- True while window `name` shows.
function UI.isOpen(name: string): boolean
	local frame: Frame? = windows[name]
	return frame ~= nil and frame.Visible
end

-- fn() once, the next time window `name` closes.
function UI.onceClosed(name: string, fn: () -> ())
	local frame: Frame? = windows[name]
	if frame == nil then
		return
	end
	local shown: Frame = frame
	local connection: RBXScriptConnection
	connection = shown:GetPropertyChangedSignal("Visible"):Connect(function()
		if not shown.Visible then
			connection:Disconnect()
			fn()
		end
	end)
end

function UI.showRecap(
	recap: RecapRules.Recap,
	onClose: ((how: string?, pick: { place: number, cat: string }?) -> ())?
)
	Recap.show(recap, onClose)
	local opened = recapOpened
	if opened then
		opened() -- (recapCalm) a reward popup already up waits for this card to close
	end
end

function UI.onOpened(fn: (name: string) -> ())
	table.insert(openedListeners, fn)
end

-- Opens one window and closes the others. A recap card or strip showing is hidden, not closed, so opening a window
-- never counts as Next cat; it shows again once this window closes.
function UI.open(name: string)
	local connection = revealRecap
	if connection then
		connection:Disconnect()
		revealRecap = nil
	end
	-- (windowBack) the window this one is opened from, read before the others close; a parent opened again keeps its
	-- own
	local backTo = if back.reopening
		then back.parentOf[name]
		else back.rules.parentFor(name, UI.isOpen, LiveFlags.isOn)
	-- (tabFade) the window open just before, read before the others close
	local was: string? = nil
	if LiveFlags.isOn("tabFade") then
		for other, layer in windows do
			if layer.Visible then
				was = other
			end
		end
	end
	for _, other in windows do
		other.Visible = false
	end
	if backTo then
		back.parentOf[name] = backTo
	else
		back.parentOf[name] = nil
	end
	-- (indexTabs, issue 2189) the Index button opens the tabbed Index while its switch is on
	local tabbed: Frame? = windows.IndexTabs
	if name == "CatIndex" and tabbed and LiveFlags.isOn("indexTabs") then
		name = "IndexTabs"
	end
	local frame: Frame? = windows[name]
	assert(frame ~= nil, `UI.open: no window {name}`)
	SideButtons.closeTray()
	Recap.setHidden(true)
	frame.Visible = true
	for _, listener in openedListeners do
		task.spawn(listener, name)
	end
	-- A window the player opened wins over a tip. Hidden after the window shows, so a bubble waiting behind this one
	-- sees the window and never shows (and counts as seen) under it (Review-QA on #300).
	SudsBubble.hide()
	local opened: Frame = frame
	revealRecap = opened:GetPropertyChangedSignal("Visible"):Connect(function()
		if not opened.Visible then
			local own = revealRecap
			if own then
				own:Disconnect()
				revealRecap = nil
			end
			Recap.setHidden(false)
		end
	end)
	local Window = require(script:WaitForChild("Window"))
	local groupOf = Window.groupOf
	local group = if groupOf then groupOf(name) else nil
	if
		LiveFlags.isOn("tabFade")
		and was ~= nil
		and was ~= name
		and group ~= nil
		and groupOf ~= nil
		and groupOf(was) == group
	then
		-- (tabFade, issue 3322) a tab tap: the group's window was already on the screen, so this one does not pop in
		-- again (the whole window shrank to 85 % and grew back on every tap: Derek's "flashes a little"); its body fades
		-- in under the band instead
		Motion.still(frame)
		local holder = frame:FindFirstChild("Holder")
		local card = if holder then holder:FindFirstChild("Card") else nil
		local stack = if card then card:FindFirstChild("Stack") else nil
		local band = if stack then stack:FindFirstChild("Band") else nil
		if card and band and card:IsA("GuiObject") and band:IsA("GuiObject") then
			Motion.fadeBody(card :: GuiObject, band :: GuiObject)
		end
		return
	end
	Motion.popIn(frame) -- trial springs, switch springUi (#183)
end

-- Closes one window if it is open; a recap card hidden behind it shows again.
function UI.close(name: string)
	local frame: Frame? = windows[name]
	if frame and frame.Visible then
		frame.Visible = false
	end
end

-- Closes every window and the recap card or strip (calling its onClose).
function UI.closeAll()
	local connection = revealRecap
	if connection then
		connection:Disconnect()
		revealRecap = nil
	end
	for _, frame in windows do
		frame.Visible = false
	end
	Recap.setHidden(false)
	Recap.close()
end

function UI.windowNames(): { string }
	local names = {}
	for name in windows do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

-- A toast at the top: shown 5 s. Toasts that come together (one cat finishing several quests) wait their turn
-- instead of replacing each other: while one waits, the one showing gives way after TOAST_SHORT seconds (issue 624,
-- Sync's B5). At most TOAST_QUEUE wait; past that the oldest waiting one is dropped.
local TOAST_SECONDS = 5
local TOAST_SHORT = 2.5
local TOAST_QUEUE = 4
type Toast = { text: string, kind: ("info" | "warning")?, icon: string? }
local toastQueue: { Toast } = {}
-- (popsWait, issue 3193) The reward popups that wait for the player to stand free (PopsWaitRules): `held` in the order
-- they came, `since` when the free time began, `washOff` when the wash screen last closed, `look` the carry's part of
-- the look (UI.setPopLook: tub, arms, fetch, walk), `watching` while the loop below runs. All unused with the switch
-- off.
local pops = {
	held = {} :: { Toast },
	since = nil :: number?,
	washOff = nil :: number?,
	look = nil :: (() -> (boolean, boolean, boolean, boolean))?,
	finale = nil :: (() -> boolean)?,
	watching = false,
}
local toastShownAt = -math.huge
local toastBusy = false
local closePop: (() -> ())? = nil -- the big reward popup on screen (switch rewardPop, issue 1024)
local popToast: Toast? = nil -- (recapCalm) the notice of the popup on screen, nil for a pet card (it stays)
local washOffAt = -math.huge -- (popupHold, issue 2064) when the wash screen last closed: a calm moment follows

-- (popsWait) Whether a reward popup waits now: the wash loop is under way and no window is open.
local function popHolds(): boolean
	local PopsWaitRules = require(Shared:WaitForChild("PopsWaitRules"))
	if not LiveFlags.isOn(PopsWaitRules.FLAG) then
		return false
	end
	local window = false
	for _, frame in windows do
		if frame.Visible then
			window = true
			break
		end
	end
	local tub, arms, fetch, walk = false, false, false, false
	local look = pops.look
	if look then
		tub, arms, fetch, walk = look()
	end
	local finale = pops.finale
	return PopsWaitRules.holds({
		window = window,
		recap = Recap.isOpen(),
		wash = washFocus or PopsWaitRules.afterWash(pops.washOff, os.clock()),
		tub = tub,
		arms = arms,
		fetch = fetch,
		walk = walk,
		finale = finale ~= nil and finale(),
	}, true)
end

-- (popsWait) Puts a reward popup's notice aside until the player stands free, when `show` (showNextToast) takes the
-- line up again. The loop runs only while one waits.
local function holdPop(toast: Toast, show: () -> ())
	local PopsWaitRules = require(Shared:WaitForChild("PopsWaitRules"))
	table.insert(pops.held, toast)
	while #pops.held > PopsWaitRules.MOST do
		table.remove(pops.held, 1)
	end
	if pops.watching then
		return
	end
	pops.watching = true
	pops.since = nil
	task.spawn(function()
		while #pops.held > 0 do
			task.wait(0.1)
			local now = os.clock()
			-- the switch turned off lets them go at once
			local on = LiveFlags.isOn(PopsWaitRules.FLAG)
			-- (oneGuide, issue 3228) a popup already waiting also waits out an open window: the Shop opened during a
			-- Next cat walk counted as free, and the popup landed over it and took the tap meant for its X
			local OneGuideRules = require(Shared:WaitForChild("OneGuideRules"))
			local held = on
				and OneGuideRules.popWaits(
					popHolds(),
					UI.anyWindowOpen(),
					LiveFlags.isOn(OneGuideRules.FLAG)
				)
			pops.since = PopsWaitRules.track(pops.since, held, now)
			if not on or PopsWaitRules.ready(pops.since, now) then
				-- their turn: to the front of the line in the order they came
				for i = #pops.held, 1, -1 do
					table.insert(toastQueue, 1, pops.held[i])
				end
				table.clear(pops.held)
				if not toastBusy and not washFocus then
					show()
				end
			end
		end
		pops.watching = false
		pops.since = nil
	end)
end

-- (crateNotes, issue 5137) Whether crate notes wait: the wash and the moment after it, the recap card, the final scene,
-- a roll, a reward pop up or the loading screen. A window or a cat in the arms does not matter: a note stops nothing.
function pops.notesHeld(): boolean
	local PopsWaitRules = require(Shared:WaitForChild("PopsWaitRules"))
	local finale = pops.finale
	return washFocus
		or popShown
		or Recap.isOpen()
		or PetRoll.isPlaying()
		or PopsWaitRules.afterWash(pops.washOff, os.clock())
		or require(script:WaitForChild("LoadingScreen")).up()
		or (finale ~= nil and finale())
end
require(script:WaitForChild("CrateNote")).setHeld(pops.notesHeld)

-- (popRight, issue 3892) Whether notice `text` only says where to open a crate while a crate window is up.
function pops.needless(text: string): boolean
	local ToastRules = require(Shared:WaitForChild("ToastRules"))
	local open = UI.isOpen("Crate") or UI.isOpen("CrateShelf")
	-- (crateLineRight, issue 4947) the same line, naming the crates that came
	local first = require(Shared:WaitForChild("CrateLineRules")).isLine(text)
	return ToastRules.needless(
		if first then ToastRules.FIRST_CRATE else text,
		open,
		LiveFlags.isOn(ToastRules.RIGHT_FLAG)
	)
end

-- (popRight) the crate window opened under that notice's popup (the Free cat's claim opens it a moment later): it goes
table.insert(openedListeners, function(_name: string)
	local toast, close = popToast, closePop
	if toast and close and pops.needless(toast.text) then
		close() -- its onClosed shows the next
	end
end)

-- (popRight) The crate kind being opened, so the pet card draws that crate (CrateController).
function UI.setOpenedCrate(kind: string?)
	RewardPop.openedKind = kind
end

local function showNextToast()
	local label = toastLabel
	local nextToast = table.remove(toastQueue, 1)
	if label == nil or nextToast == nil then
		toastBusy = false
		if label then
			label.Visible = false
		end
		return
	end
	if pops.needless(nextToast.text) then
		showNextToast() -- (popRight) the crate window it points to is already open
		return
	end
	toastBusy = true
	toastToken += 1
	local token = toastToken
	-- (washTidy, issue 3893) a finished quest's line showed under the recap card and was gone before it closed, so the
	-- coins came with no word: it keeps its place in the line until the card closes. A wash that starts first ends
	-- this wait (the token) and shows the line at its own end.
	local TidyRules = require(Shared:WaitForChild("WashTidyRules"))
	local tidy = LiveFlags.isOn(TidyRules.FLAG)
	if TidyRules.noticeWaits(nextToast.text, Recap.cardShown(), tidy) then
		table.insert(toastQueue, 1, nextToast)
		label.Visible = false
		task.spawn(function()
			while
				token == toastToken
				and TidyRules.noticeWaits(
					nextToast.text,
					Recap.cardShown(),
					LiveFlags.isOn(TidyRules.FLAG)
				)
			do
				task.wait(0.1)
			end
			if token == toastToken then
				showNextToast()
			end
		end)
		return
	end
	-- a pet, crate, gift, check-in day or purchase: the big popup in the middle (switch rewardPop, issue 1024)
	local pop = if LiveFlags.isOn(ToastCard.POP_FLAG)
		then ToastCard.popOf(nextToast.text, nextToast.kind)
		else nil
	-- (rewardBurst, issue 2568) every claim's reward is the lively pop too: check-in, Play gifts, achievements, the
	-- Cat Index, CatPass, Free Rewards and Claim all, known by their words or by a tap on Claim just before
	local BurstRules = require(Shared:WaitForChild("RewardBurstRules"))
	-- (crateNotes, issue 5137) a crate that came is a side note; what else the notice gives is the small card
	local NoteRules = require(Shared:WaitForChild("CrateNoteRules"))
	local noted = LiveFlags.isOn(NoteRules.FLAG)
		and NoteRules.sortOf(nextToast.text, nextToast.kind) ~= nil
	if noted then
		pop = nil
	end
	local burst = LiveFlags.isOn(BurstRules.FLAG) and not noted
	local sound: string? = nil
	if
		burst
		-- (washTidy) a quest's line stays the small card when the tap that closed the recap was its Claim!
		and not (tidy and TidyRules.isQuest(nextToast.text))
		and BurstRules.isClaim(
			nextToast.text,
			nextToast.kind,
			require(script:WaitForChild("ClaimTap")).ago()
		)
	then
		pop = BurstRules.popFor(nextToast.text, pop)
		sound = BurstRules.soundOf(nextToast.text)
	end
	local root = label.Parent
	if pop and root and root:IsA("GuiObject") then
		label.Visible = false
		local words = pop -- (rewardBurst) kept narrowed for the closure below
		local picture = ToastCard.pictureOf(nextToast.text, nextToast.icon)
		-- (petCard, issue 1748) a crate pet's notice is the pet reveal card: it waits for the roll to finish, so it is
		-- never hidden under the roll, and it stays until tapped
		local card = if LiveFlags.isOn(RevealRules.FLAG)
			then RevealRules.cardOf(nextToast.text, CrateRules.rarityOf)
			else nil
		-- (popsWait, issue 3193) the popup waits out the recap, the Next cat walk and the wash: it flashed during
		-- the walk and the wash's start closed it. The notices behind it go on. The pet card keeps its own rules.
		if card == nil and popHolds() then
			holdPop(nextToast, showNextToast)
			showNextToast()
			return
		end
		local function popUp(late: boolean?)
			if token ~= toastToken then
				return
			end
			-- (popSteady, issue 4757) right after the join the screen's size is not known yet: the popup waits for it, so
			-- it is as big as this screen's other windows
			local Steady = require(Shared:WaitForChild("PopSteadyRules"))
			local camera = Workspace.CurrentCamera
			local sized = camera == nil or Steady.known(camera.ViewportSize)
			if not sized and not late and LiveFlags.isOn(Steady.FLAG) then
				task.spawn(function()
					local waited = 0
					while
						token == toastToken
						and waited < Steady.SCREEN_WAIT
						and not Steady.known(Workspace.CurrentCamera.ViewportSize)
					do
						waited += task.wait(0.1)
					end
					popUp(true)
				end)
				return
			end
			if pops.needless(nextToast.text) then
				showNextToast() -- (popRight) the crate window opened while it waited
				return
			end
			popShown = true
			popToast = if card then nil else nextToast
			syncControls()
			closePop = RewardPop.show(root :: GuiObject, words, picture, function()
				popShown = false
				popToast = nil
				syncControls()
				if token == toastToken then
					closePop = nil
					showNextToast()
				end
			end, card, sound)
			toastShownAt = os.clock()
			if card then
				return -- the card stays until "Nice!" or a tap; notices behind it wait
			end
			-- (popsWait, issue 3193) it says "Tap to close", so it stays until it is tapped
			local PopsWaitRules = require(Shared:WaitForChild("PopsWaitRules"))
			if PopsWaitRules.stays(LiveFlags.isOn(PopsWaitRules.FLAG)) then
				return
			end
			-- (rewardBurst) the lively pop is quick: it holds a short while, shorter when more wait
			local hold = if burst then BurstRules.HOLD else RewardPop.SECONDS
			local holdShort = if burst then BurstRules.HOLD_SHORT else RewardPop.SHORT
			task.spawn(function()
				while token == toastToken do
					local shownFor = os.clock() - toastShownAt
					if shownFor >= hold or (#toastQueue > 0 and shownFor >= holdShort) then
						break
					end
					task.wait(0.1)
				end
				local close = closePop
				if token == toastToken and close then
					close() -- its onClosed shows the next
				end
			end)
		end
		-- (recapCalm, issue 3182) the popup waits for the recap card to close: "Jade left you a crate! Tap to close"
		-- sat over a special visitor's recap and took the tap meant for Next cat
		local RecapCalmRules = require(Shared:WaitForChild("RecapCalmRules"))
		if RecapCalmRules.popWaits(Recap.isOpen(), 0, LiveFlags.isOn(RecapCalmRules.FLAG)) then
			local held = nextToast
			task.spawn(function()
				local waited = 0
				while
					token == toastToken
					and RecapCalmRules.popWaits(
						Recap.isOpen(),
						waited,
						LiveFlags.isOn(RecapCalmRules.FLAG)
					)
				do
					waited += task.wait(0.1)
				end
				if token == toastToken then
					-- its turn again, through the holds below (an ask's bubble, a pet roll)
					table.insert(toastQueue, 1, held)
					showNextToast()
				end
			end)
			return
		end
		-- (popupHold, issue 2064) one pop-up at a time: the popup waits while an ask's bubble from Suds is up
		local bubbleUp = LiveFlags.isOn(PopupHoldRules.FLAG) and SudsBubble.isShown()
		if bubbleUp then
			task.spawn(function()
				local waited = 0
				while
					token == toastToken
					and (SudsBubble.isShown() or (card ~= nil and PetRoll.isPlaying()))
					and waited < PopupHoldRules.POP_WAIT_MAX
				do
					waited += task.wait(0.25)
				end
				popUp()
			end)
		elseif card and PetRoll.isPlaying() then
			task.spawn(function()
				local waited = 0
				while PetRoll.isPlaying() and waited < RevealRules.WAIT_MAX do
					waited += task.wait(0.1)
				end
				popUp()
			end)
		else
			popUp()
		end
		return
	end
	-- (deviceWords, issue 3302) a line sent with Tap in it reads Press on a controller, Click with a mouse; required
	-- here, the file is near its 200 locals. The rules below still read the line as sent.
	label.Text = require(script:WaitForChild("DeviceWords")).say(nextToast.text)
	local around = HUD.topRight() -- the coin pill and friend tag, then the starter ad: the card keeps clear (issue 925)
	for _, piece in StarterAd.boxes() do
		table.insert(around, piece)
	end
	ToastCard.style(label, nextToast.text, nextToast.kind, nextToast.icon, around) -- our card, else the dark bar
	label.Visible = true
	toastShownAt = os.clock()
	local seconds, short = ToastCard.times(TOAST_SECONDS, TOAST_SHORT, nextToast.text) -- briefer with toastTop (issue 1513)
	task.spawn(function()
		while token == toastToken do
			local shownFor = os.clock() - toastShownAt
			if shownFor >= seconds or (#toastQueue > 0 and shownFor >= short) then
				break
			end
			task.wait(0.1)
		end
		if token == toastToken then
			showNextToast()
		end
	end)
end

-- (recapCalm, issue 3182) The recap card opened under a reward popup that was already up: the popup goes back to the
-- front of the line and waits there until the card closes (showNextToast). A pet card stays: it needs its tap.
recapOpened = function()
	local toast, close = popToast, closePop
	if
		toast == nil
		or close == nil
		or not (
			LiveFlags.isOn(require(Shared:WaitForChild("RecapCalmRules")).FLAG)
			-- (popsWait, issue 3193) the same: it goes back and waits for the player to stand free
			or LiveFlags.isOn(require(Shared:WaitForChild("PopsWaitRules")).FLAG)
		)
	then
		return
	end
	popToast = nil
	table.insert(toastQueue, 1, toast)
	close() -- its onClosed shows the next notice: this one again, which now waits
end

-- Puts a notice in the line, and shows it at once when nothing holds it.
local function lineUp(toast: Toast)
	table.insert(toastQueue, toast)
	while #toastQueue > TOAST_QUEUE do
		table.remove(toastQueue, 1)
	end
	-- (popupHold) nor in the calm moment after a wash: the wash's end shows the line once it is over
	local calm = LiveFlags.isOn(PopupHoldRules.FLAG)
		and os.clock() - washOffAt < PopupHoldRules.AFTER_WASH
	if not toastBusy and not washFocus and not calm then
		showNextToast()
	end
end

-- `icon`: the cat a notice is about, whose portrait the card shows (switch toastCards, ToastCard).
function UI.toast(text: string, kind: ("info" | "warning")?, icon: string?)
	if toastLabel == nil then
		return
	end
	if require(Shared:WaitForChild("QuestQuietRules")).drops(text, LiveFlags.isOn) then
		return -- (questQuiet, issue 4635) a finished quest says so on its card and in the Quests window only
	end
	local toast: Toast = { text = text, kind = kind, icon = icon }
	-- (crateNotes, issue 5137) a notice that only tells of a crate: its side note says it. The count may land just after
	-- the words, so it is asked a moment later; with no note after all (a crate from before the join) the words show.
	local NoteRules = require(Shared:WaitForChild("CrateNoteRules"))
	if LiveFlags.isOn(NoteRules.FLAG) and NoteRules.sortOf(text, kind) == "only" then
		task.delay(NoteRules.BEAT, function()
			if not require(script:WaitForChild("CrateNote")).told() then
				lineUp(toast)
			end
		end)
		return
	end
	lineUp(toast)
end

-- (popupHold, issue 2064) True while the big reward popup or the pet card is up.
function UI.popShown(): boolean
	return popShown
end

-- (popsWait, issue 3193) The carry's part of what keeps a reward popup waiting (AskController): a cat in the tub, a
-- cat in the arms, a Next cat fetch under way, the Next cat walk moving the player.
function UI.setPopLook(look: () -> (boolean, boolean, boolean, boolean))
	pops.look = look
end

-- (questFinale, issue 4990) Whether the Main Quest's final scene plays or is about to (MainQuestPayController): a reward
-- popup waits for its end.
function UI.setFinaleLook(look: () -> boolean)
	pops.finale = look
end

-- (popsWait) How many reward popups wait for the player to stand free.
function UI.popsHeld(): number
	return #pops.held
end

-- Closes the big reward popup or the pet card (switch petCard, issue 1748) if one shows; the next notice follows.
function UI.closePop()
	local close = closePop
	if close then
		close()
	end
end

-- The wash on its own screen (issue 856, Gameplay-Engineer's WashScreenController, switch washScreen): true hides the
-- regular HUD (the coin pill and friend tag, the side buttons and starter ad, the waiting faces, Suds's bubble and
-- toasts, which wait in their queue); the wash's own step line, meter and tool tray stay. False brings them back.
function UI.setWashFocus(on: boolean)
	if washFocus == on then
		return
	end
	washFocus = on
	if not on then
		pops.washOff = os.clock() -- (popsWait) the photo and the recap follow: still the wash for a moment
	end
	HUD.setFocus(on)
	Waiting.setFocus(on)
	-- (popupHold, issue 2064) after a wash, Suds's bubble and the notices wait a calm moment before they come back
	local calm = not on and LiveFlags.isOn(PopupHoldRules.FLAG)
	if not calm then
		SudsBubble.setFocus(on)
	end
	local refit = refitScreen -- the side buttons, starter ad and starter Menu step aside (fitScreen reads washFocus)
	if refit then
		refit()
	end
	local label = toastLabel
	if on then
		toastToken += 1 -- the toast on screen stops; the rest wait
		toastBusy = false
		if label then
			label.Visible = false
		end
		local close = closePop
		closePop = nil
		-- (popsWait, issue 3193) a reward popup the wash takes down comes back once the player stands free
		local lost = popToast
		popToast = nil
		if close then
			close() -- the reward popup goes too; its onClosed sees the new token and shows nothing
			if lost and LiveFlags.isOn(require(Shared:WaitForChild("PopsWaitRules")).FLAG) then
				holdPop(lost, showNextToast)
			end
		end
	elseif calm then
		washOffAt = os.clock()
		local at = washOffAt
		task.delay(PopupHoldRules.AFTER_WASH, function()
			if washFocus or washOffAt ~= at then
				return -- another wash came first; its own end brings them back
			end
			SudsBubble.setFocus(false)
			if not toastBusy then
				showNextToast()
			end
		end)
	elseif not toastBusy then
		showNextToast()
	end
end

return UI
