--!strict
-- Window: the game's window look from Design-Agent's kit (cream body, ink outline, a lilac-to-pink title band, a round
-- badge at the top left and a red X at the top right), built once per window. Only the X (or the window's own action)
-- closes a window, and the player opens every window: nothing here opens one by itself.
--
--   local w = Window.new(name, title, badgeIcon, root)
--   w.layer      the whole window with its dim backdrop; register it with UI so UI.open and UI.closeAll work
--   w.card       the window itself (set its width with Window.fit), w.body the space under the band
--   w.close      the X button; the caller connects it
--   Window.fit(w, width, band, title, badge)   sizes in design pixels for the current screen, then w.scale.Scale
--
-- A window never runs off a short screen (bug hunt B8: the crate window with its Robux rows was 360 px tall on a
-- 332 px phone screen under Roblox's top bar): whenever the card's height changes, a card taller than the room under
-- the top bar is scaled down to fit (to at most MIN_FIT of its size, never under Kit.SCALE_MIN) and moved up to sit
-- just under the bar.
--
-- The screen scale sits on a see-through holder the size of the layer, so Motion.popIn can use its own UIScale on
-- the layer (one UIScale per object).
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LiveFlags = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
local PhoneFillRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PhoneFillRules"))
local QuestRoomRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("QuestRoomRules"))
local Settle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Settle"))

local ButtonInk = require(script.Parent:WaitForChild("ButtonInk"))
local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Contrast = require(script.Parent:WaitForChild("Contrast"))
local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local MenuFrame = require(script.Parent:WaitForChild("MenuFrame"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local PadKey = require(script.Parent:WaitForChild("PadKey"))
local ShortText = require(script.Parent:WaitForChild("ShortText"))
local WindowDim = require(script.Parent:WaitForChild("WindowDim"))

local Window = {}

-- issue 1038 (Derek: "some ui is overlapping still like the first helper and the top left image circle"): the round
-- badge sits inside the title band instead of hanging over its corner, and the HUD's buttons step aside while a window
-- is open (UI init's fitScreen)
Window.CLEAR_FLAG = "windowClear"
local BADGE_INSET = 6 -- design px between the badge and the band's top and bottom

-- issue 1464: on a short phone a tall window has no room under the coin pill, so its X stood on the coins. With this
-- on, the pill steps away while such a window is open and the window's title band shows the coins, left of the X.
Window.COIN_FLAG = "coinBand"
-- A window that is open when the screen changes size is fitted to the new screen at once (see Window.new). Client
-- only; off by default.
Window.REFIT_FLAG = "windowRefit"
-- (switch noBandCoins, issue 2566; Derek 2026-12-09: "stop showing current coin amount in the corner of menus like
-- store when opening", then "stop showing money in corner of every menu (only when needed)") only the windows where
-- coins are spent show the coins in their title band; every other window (the Shop's Robux buys included) shows none.
Window.NO_COINS_FLAG = "noBandCoins"
local COIN_SPEND: { [string]: boolean } = {
	Build = true,
	Supplies = true,
	Helpers = true,
	Hotel = true,
	Stall = true,
}
-- (shortEvery, issue 4017) The Spa decor window's Shop tab spends coins, so it shows them too
local function decorSpends(layer: Frame): boolean
	return layer.Name == "SpaDecor" and LiveFlags.isOn("shortEvery")
end
local TITLE_AIR = 30 -- design px a grown title keeps free for its outline and the band's round ends
local COIN_TEXT = 24 -- design px: 18 real px at the 0.75 floor
local COIN_ICON = 26 -- design px
local COIN_GAP = 8 -- design px between the coin and its number, and between the chip and the X or the title
local COIN_PAD = 10 -- design px inside the chip, each side
local COIN_SLACK = 12 -- design px for the number's outline and the font's side bearings

local BACKDROP = Color3.fromRGB(36, 16, 56)
local RED_TOP, RED_BOTTOM = Color3.fromHex("FF7062"), Color3.fromHex("E83A3A")
-- Design px (the holder's UIScale scales it): the window sits a little below the middle, clear of Roblox's top bar.
local TOPBAR_SHIFT = 33
local CLOSE = 64 -- design px
local OVERHANG = 20 -- design px the X stands above the card
-- Switch windowFit (issue 2310, Derek's phone test 2026-12-08: "lots of menus like check-in and claim, and honestly,
-- all of them are off-centered and a little too low"; "the little bubbles to tab between things ... change where the
-- menu shows up and how big it shows up"; "it's showing my money while I'm in the settings menu"). With it on: a window
-- sits in the middle of the room under the top bar (no TOPBAR_SHIFT, and it no longer drops under the coin pill: the
-- pill steps away while any window is open); the coins show in the band only in windows where they are spent; the X
-- stands higher, so it sits on the band and not on the first row; and the windows of one tab group keep the scale and
-- the top edge of the one open just before, so a tab never moves or resizes the window.
Window.FIT_FLAG = "windowFit"
-- Switch windowRoom (issue 2483, Studio look check on dev at 667 x 375: Shop, Build, Cats and Looks started
-- low and ran off the bottom). On the smallest phones a window is already at the smallest scale (Kit.SCALE_MIN, the
-- text floor), so it cannot shrink any more; with this on, a card still past the bottom takes the rows that do not fit
-- off its list (which then scrolls), so the whole card, its bottom edge too, stays on the screen.
Window.ROOM_FLAG = "windowRoom"
-- Switch windowCentre (issue 2533, Derek on dev 2026-12-09: "menu centering issues should take a proper amount of the
-- screen up"; Quests sat low on a 1920 x 1080 screen): with windowFit on, every window sits in the middle of the room
-- under the top bar. The tabs of one group still keep each other's scale, but no longer the top edge of the one
-- before, which could hold a shorter window low.
Window.CENTRE_FLAG = "windowCentre"
-- Switch tabRowStill (issue 2763, QA round 2: the tab row jumped 30 px on phones and 93 px on an iPad from Upgrade to
-- Supplies, Settings to Profile and Play gifts to Free cat): with windowCentre on, the tabs of one group share one top
-- edge, the one that centres the group's tallest tab (heights read from the group's other windows and remembered from
-- each placement), so a tab tap never moves the tab row in the band. A shorter tab hangs from that edge; a scrolling
-- list in it may grow (windowBig) down to the tallest tab's bottom edge, never past it.
Window.STILL_FLAG = "tabRowStill"
-- Switch tabRowWide (issue 2837, QA round 3: the tab row still slid 30 to 150 px sideways from Settings to Profile and
-- Play gifts to Free cat): the tabs of one group share one width too, the widest any of them asked Window.fit for, so
-- every card of the group has the same left edge and the band's tab row never moves across.
Window.WIDE_FLAG = "tabRowWide"
-- (tabRoom, issue 3474) a tab group's shared width never runs past the room of the window being fit: a sibling's
-- width remembered while its layer was hidden (read as the whole screen, notch strips and all) made a card as
-- wide as the screen on a sideways notch phone, its X and buttons under the notch
Window.TAB_ROOM_FLAG = "tabRoom"
-- Switch tabRowCalm (issue 2860, QA round 4): a heading resize while the window is being placed does not place it
-- again inside itself (WindowTabs keeps a red "!" from widening its pill, the other half of the switch).
Window.CALM_FLAG = "tabRowCalm"
-- Switch tabRowFirst (issue 2868, QA round 5): a window's own pass after it settled keeps its top edge (see SETTLE).
Window.FIRST_FLAG = "tabRowFirst"
-- Switch tabFrame (issue 3223, Derek's phone test 2026-12-15: "the menus are off centred and not using the entire
-- screen"; the all menus measure found eight tab windows hung from their group's top edge with blank room under them:
-- Supplies 202 px on an iPad mini, the CatPass 148 px on a phone): with tabRowStill on, every tab of a group is one
-- frame. A shorter tab's card takes the height of the group's tallest tab (a least height on the card; its rows
-- stay at the top), so it fills the same box in the middle of the room and a tab tap changes what is in the frame,
-- not the frame. Heights are still read from what each card holds (its stack), never from the padded card.
Window.FRAME_FLAG = "tabFrame"
-- Switch tabFrameFirst (issue 3243; tabFrame only framed a group once each tab's height was known): on the first open
-- of a group in a visit, a card that nearly fills the room still hangs from the top of the room (tabRowWide's rule: a
-- tab not drawn yet may be taller), but the group's frame is then the whole room, top to bottom: the card takes that
-- height, its list grows into it, and every tab tapped while the group stays open fills the same frame. So the first
-- open no longer leaves blank room under the card, and a tab tap changes neither the frame nor the tab row. A later
-- open, with every tab's height known, centres the tallest tab's frame afresh (never at the top edge an earlier
-- open left behind). Needs tabFrame and tabRowWide.
Window.FRAME_FIRST_FLAG = "tabFrameFirst"
-- Switch windowSteady (issue 3280, Derek's phone test on dev 2026-12-16: "the ui is resizing/stretching a bit inside
-- the group rewards/like menu", "settings menu also
-- resizing on certain toggles clicked"). Two causes. (1) The open's pop (Motion.popIn: a UIScale named MotionScale on
-- the layer, 85 % to full size) draws everything smaller for about 0.2 s, and the window was placed on every frame of
-- it from those smaller sizes: its scale, place and lists came out for a smaller room. Now what is read under the pop
-- is divided by it (popOf). (2) A window's redraw sets its lists back to their built height, and windowBig or
-- windowRoom only grew them again a frame later, not always to the same height (Settings 80 design px shorter after
-- a toggle on a Galaxy A06 in the gate). Now Window keeps what placement did to each list and box and puts it back
-- right after the redraw (keepAgain), while the room and the width asked are the same.
Window.STEADY_FLAG = "windowSteady"
Window.KEEP_FULL_FLAG = "keepFull" -- (issue 4677)
local SETTLE = 0.6 -- (tabRowFirst) seconds after a window takes its group's place that its own passes still settle
local GROWN_BY = "GrownBy" -- (tabRowFirst) a list's attributes: design px windowBig grew it by, and to what height
local GROWN_TO = "GrownTo"
local OUTLINE_ROOM = 4 -- (tabRowFirst) design px a grown list's edge keeps from a row's bottom (the row's outline)
Window.TALLEST_ATTR = "TallestTab" -- (tabRowStill) a ScrollingFrame's attribute: its tallest tab's rows, design px
-- (slotsFill, issue 3880) a ScrollingFrame's attribute, true: its own window keeps its height in step with the list
-- beside it (the Pets window's slot list follows the pets list), so placement neither trims (windowRoom) nor grows
-- (windowBig) it, nor gives it back a height from before (windowSteady). Trimmed as the taller of the two, it left
-- the card as tall as before and the window past the bottom.
Window.FOLLOWS_ATTR = "FollowsList"
-- Switch tapOutClose (issue 2533, Derek: "make it close if someone clicks somewhere outside of the menu not just the X
-- as good qol improvements"; it replaces the old rule that only the X closes a window): a tap on the dim around a
-- window closes it, as its X does. A window whose X is hidden (a roll in progress) stays. Taps on the card itself
-- never reach the dim (a blank sink button under the card's contents).
Window.TAP_OUT_FLAG = "tapOutClose"
Window.CLOSED_BY_X = "ClosedByX" -- (windowBack) the layer's attribute: os.clock() of the last press of its X
-- (tapOutBack, issue 4140) the layer's attribute: os.clock() of the last tap on its dim that closed it
Window.CLOSED_BY_DIM = "ClosedByDim"
-- Switch windowBig (issue 2711, Derek 2026-12-09: "the menu's feel like you can't see enough on mobile without
-- scrolling ... make them take more up of the screen", then "expand these menus as much as possible, especially on
-- mobile ... PC also though"): a window takes the whole width of the room on a touch screen (Window.wide) and a fifth
-- more on a PC, and a window whose list scrolls grows that list into the room left above and below the card, so more
-- rows show before any scrolling.
Window.BIG_FLAG = "windowBig"
-- Switch menuEdgeFit (issues 2765, 2766, QA issue 2714: on the shortest phone, 705 x 338, the tabs' 44 px taps stood
-- out above a window that reached the top bar's edge, under Roblox's menu buttons): the card keeps the room its band's
-- tabs stand out above it clear under the top bar, as it does for its X.
Window.EDGE_FLAG = "menuEdgeFit"
-- Switch roomEdge (issue 3351, Derek 2026-12-16: "the pets menu seems to open up off screen after a certain amount of
-- pets"; on a 1805 x 1002 screen at scale 1.3 the Pets window with many pets filled the room edge to edge and its X
-- stood above the screen's top): on a big screen (Kit.screenScale over 1) every window keeps a share of the room's
-- height clear above and below it, so a whole room frame (tabFrameFirst) or a grown list (windowBig) no longer meets
-- the top bar and the screen's bottom; and on any screen an X that would stand out above the room tucks into the
-- card's corner instead. Phones (scale 1 or less) keep the whole room, as Derek asked menus to fill a phone.
Window.ROOM_EDGE_FLAG = "roomEdge"
-- Switch underBar (issue 3809, Derek 2026-12-21 on a PC: "sometimes when swapping to looks tab it brings it too high
-- overlapping buttons from roblox"; his 1859 x 969 picture: the Looks card's top 26 px above the room, under Roblox's
-- menu buttons). The UI gate never placed it there at any PC size, frame by frame, so the cause is a pass on the
-- device that left the card where it was drawn a moment before. With this on, an open window's card is checked
-- where it really stands each time it moves or changes size: one above the room's top is moved down to it, its X
-- tucked into the card's corner, whatever placed it there.
Window.UNDER_BAR_FLAG = "underBar"
-- Switch tallTuck (issue 3561): a tab group's tallest window that fits the room but not with its X standing out above
-- it hangs from the room's top with its X tucked into the card's corner, at the scale it asks for, as it does on its
-- first open (tabRowWide). Before, once a shorter tab of its group had been drawn, it shrank to fit its X instead: the
-- Pets window after Looks on a Fire 7 came out 2 % smaller, its 44 px taps 43.1 px.
Window.TUCK_FLAG = "tallTuck"
-- Switch groupRoom (issue 3561): a tab group's width leaves out a member's width that was asked for a room of another
-- width (its layer then wider or narrower: the screen turned, or a notch phone's side strips came in after the join).
-- Before, a window drawn closed at the join on a notch phone kept a width 125 design px too wide, and the first tab
-- of its group opened at it, then the row moved 24 px on the next tab (Play gifts then Free cat).
Window.GROUP_ROOM_FLAG = "groupRoom"
-- Switch tabFill (issue 3595, Derek 2026-12-19 on a PC: "menus like the daily reward menu show a bunch of empty space
-- and it looks weird", then "same with gifts menu ... but on the right side of the menu"): tabFrame pads a shorter
-- tab's card to its group's tallest tab, so Daily's one row of cards sat over blank room the height of Play gifts'
-- board. With this on, each tab of a group is told how many design px its group's frame leaves under what it holds
-- (Window.fillSpare, a change fires Window.onFill), and the tab draws its own content that much taller, saying how
-- much it took (Window.filled). The heights on record are what each tab holds without its fill, so two tabs filling
-- to each other never hold the frame up: the frame stays the tallest tab's own, still on every tab tap.
Window.FILL_FLAG = "tabFill"
-- Switch roomFill (issue 3646): the other windows the UI gate found with a big empty band fill their frame too
-- (UI/RoomFill); here, a fill never sets a window's scale.
Window.ROOM_FILL_FLAG = "roomFill"
-- Switch fillNoLift: a tab's fill is drawn for the frame as it was, so when the tab's own list grows (Play gifts' rows
-- arriving a pass after its first, empty one) the old fill is still under it for one pass. That pass read the card as
-- taller than the room and raised it for good: on an iPad mini, Free cat first then Play gifts moved the tab row
-- 96 px (TabRowStillGiftFirst). With this on, the room check counts what the card holds without its fill.
Window.FILL_LIFT_FLAG = "fillNoLift"
-- Switch padRoom (issue 3679): with a gamepad a window is never wider than its room (Window.wide), so on a sideways
-- notch phone it stays out of the notch strips.
Window.PAD_ROOM_FLAG = "padRoom"
-- Switch fillOnce (issue 4425): a placement that began while its card was being redrawn never works out the room to
-- fill, also when the redraw ends while it runs.
Window.FILL_ONCE_FLAG = "fillOnce"
-- Switch giftsNoFlash (issue 4741, Derek 2026-12-27: "if clicking gift menu from top right it flashes the screen a
-- little bit when opening"): a window may say how many design px its card holds at least as drawn (Window.holds), and a
-- card that reads shorter (drawn a moment ago, or never) has no room to fill worked out from it. The Play gifts card
-- was read before its first draw: the room under an empty card was its whole frame, the gift cards took it all, and
-- the window stood taller than the screen until the next pass.
Window.NO_FLASH_FLAG = "giftsNoFlash"
local leastHeld: { [Frame]: number } = {} -- (giftsNoFlash) design px each card holds at least, as last drawn
local FILL_SPARE = "FillSpare" -- (tabFill) the card's attributes: design px its frame leaves under what it holds,
local FILL_USED = "FillUsed" -- and design px of fill its window drew in it
local FILL_STEP = 2 -- (tabFill) design px: a smaller change of the room left is not worth a redraw
-- (tabFill) a card whose room changed FILL_BURST times within FILL_BURST_TIME seconds keeps it until its window
-- closes: a redraw that keeps moving its own room (a list grown by windowBig as well) never loops
local FILL_BURST = 6
local FILL_BURST_TIME = 1
local fillChanges: { [Frame]: { number } } = {} -- (tabFill) os.clock() of each card's latest room changes
local fillHeld: { [Frame]: boolean } = {}
local fillPaused: { [Frame]: boolean } = {} -- (tabFill) cards whose window is redrawing what they hold
local ROOM_EDGE_SHARE = 0.04 -- (roomEdge) of the room's height, kept clear above and below on a big screen
local BIG_PC = 1.2 -- (windowBig) a PC window's width, times its own
local BIG_SIDE = 64 -- (windowBig) design px a touch screen's window leaves free beside it, the X's overhang in it
-- (issue 3856) the layer's size over its pop comes back a hair under the whole number at some steps of the pop, and
-- the width floored a px narrower: Looks saw a new width and drew everything again
local WIDE_NOISE = 0.01
local BIG_EDGE = 8 -- (windowBig) real px kept clear above the X and below a grown card
local ROOM_MIN = 72 -- design px: a list keeps at least about one row
local FIT_OVERHANG = 28 -- design px the X stands above the card with windowFit
local overhangNow = OVERHANG -- OVERHANG, or FIT_OVERHANG while windowFit is on (keepOnScreen sets it)
-- (windowFit) the windows whose band shows the coins: where coins are spent
local SPEND: { [string]: boolean } = {
	Shop = true,
	Supplies = true,
	Build = true,
	Helpers = true,
	Crate = true,
	Cosmetics = true,
	Hotel = true,
	Pets = true,
	SnowGlobe = true,
	Stall = true,
	Starter = true,
	EventBooth = true,
}
-- (windowFit) the tab group a window belongs to (UI sets it from WindowTabs), and the last placement in each group:
-- its scale, its card's top edge (screen px) and until when a tab's window may take it (os.clock)
Window.groupOf = nil :: ((name: string) -> string?)?
local groupPlace: {
	[string]: {
		scale: number,
		top: number,
		keep: number,
		name: string?,
		anchor: number?,
		fromTab: boolean?,
		since: number?,
		full: boolean?, -- (tabFrameFirst) the group's frame is the whole room while it stays open
	},
} =
	{}
local GROUP_KEEP = 1 -- seconds after a group's window closes that the next one of the group keeps its place
-- (tabRowStill) the group's windows by name (from Window.fit), the tabs a group shows now (UI sets it from
-- WindowTabs) and each window's last card height in design px
Window.membersOf = nil :: ((group: string) -> { string })?
local byName: { [string]: Window } = {}
-- (windowSteady, issue 3868) design px the tab row a window is about to get stands out above its band, for the band's
-- height and the window's scale; 0 for a window that gets none (UI sets it from WindowTabs)
Window.tabsComing = nil :: ((window: string, bandHigh: number, scale: number) -> number)?
local cardHeight: { [string]: number } = {}
local frameHeight: { [string]: number } = {} -- (tabFrame) what each window's card held when last placed, design px
local UNKNOWN_ROOM = 0.75 -- (tabRowWide) a group's first card this share of the room or more hangs from its top
local wantedWidth: { [string]: number } = {} -- (tabRowWide) each window's own width, design px, as last asked
local wantedRoom: { [string]: number } = {} -- (groupRoom) its layer's width, design px, when it asked that
local placedTop: { [string]: number } = {} -- (tabRowStill) each window's card top edge, screen px, as last placed
local EDGE = 2 -- real px kept clear above and below a window that had to shrink
local MIN_FIT = 0.8 -- a tall window shrinks to at most this share of its size
local TINY_BAND, TINY_TITLE, TINY_BADGE = 46, 28, 68 -- design px: the band on a very short screen (Kit.screenScale)
Window.TINY_BAND = TINY_BAND

-- What Window.fit last asked for, per card: the screen scale and the shift below the middle.
local asked: { [Frame]: { scale: number, shift: number, width: number } } = {}

-- (switch phoneFill, issue 3239: eleven windows sat small in the middle of a phone) The cards of the windows that
-- PhoneFillRules lists, while the switch is on and the screen is a phone's (set by Window.fit), and how many times
-- larger than the screen's own scale each is drawn now (keepOnScreen).
local fillCards: { [Frame]: boolean } = {}
local grown: { [Frame]: number } = {}

-- The HUD pieces a window's X must stay below (the coin pill and the friend tag, set by UI from HUD.topRight): on a
-- short phone the X stood on the coin number (issue 873). Nil, nothing is avoided.
Window.avoid = nil :: (() -> { GuiObject })?
-- (coinBand) Set by UI: tells the HUD that an open window needs the top right pieces' spot (true) or gives it back
-- (false), and the HUD's coin number to copy into the window's band.
Window.cover = nil :: ((on: boolean) -> ())?
Window.coinText = nil :: (() -> TextLabel?)?

export type Window = {
	layer: Frame,
	scale: UIScale,
	card: Frame,
	band: Frame,
	title: TextLabel,
	badge: Frame,
	close: TextButton,
	body: Frame,
	coins: Frame, -- the coins in the band, shown while the HUD's pill has stepped away for this window (coinBand)
}

local function frame(name: string, parent: Instance): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function gradient(parent: Instance, top: Color3, bottom: Color3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = parent
end

-- A chunky button: ink outline, a two-tone face and outlined words (the screens' .btn).
function Window.button(
	name: string,
	text: string,
	parent: Instance,
	top: Color3,
	bottom: Color3
): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AutoButtonColor = true
	b.BackgroundColor3 = Kit.WHITE
	b.Font = Kit.FONT
	b.Text = text
	b.TextColor3 = Kit.WHITE
	b.TextStrokeColor3 = Kit.INK
	b.TextStrokeTransparency = 0 -- a solid ink edge: white on bright green or red needs it to read on a phone
	Kit.minText(b)
	gradient(b, top, bottom)
	b:SetAttribute(ButtonInk.FILL_MARK, bottom) -- (calmWords) the face's colour for the words' outline
	if ButtonInk.isGreenTop(top) then
		b:SetAttribute(ButtonInk.GREEN_MARK, true)
	end
	if ButtonInk.isGreen(b) and LiveFlags.isOn(ButtonInk.GREEN_FLAG) then
		b.TextStrokeColor3 = ButtonInk.GREEN_EDGE -- (greenWords, issue 1520) calm letter holes on the green
	end
	Kit.corner(b, UDim.new(0, 16))
	local s = Kit.stroke(b, 4)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	b.Parent = parent
	Motion.press(b) -- trial springs, switch springUi (#183)
	ButtonInk.own(b) -- (inkEvery, issue 3517) white outlined words also off a window card ("Nice!")
	return b
end

-- Where a card goes, for `want` (what Window.fit asked), in the room from `clearTop` down to `bottom`: its scale, its
-- shift below the layer's middle (design px), whether the X tucks into the corner, and the X's top edge (screen px).
-- `top` is the top bar's edge; `clearTop` is lower when the X has a HUD piece to stay under. `band` (switch
-- coinBand): a card still too tall tucks its X even with no HUD piece above it, and is never made larger than asked.
local function place(
	want: { scale: number, shift: number, width: number },
	designH: number,
	layerTop: number,
	layerH: number,
	top: number,
	bottom: number,
	clearTop: number,
	band: boolean
): (number, number, boolean, number)
	local scale, shift = want.scale, want.shift
	local room = bottom - clearTop
	local tucked = false
	if designH * scale > room and designH > 0 and room > 0 then
		-- never under Kit.SCALE_MIN: the text floor (Kit.minText) holds in real pixels, so a smaller scale shrinks a
		-- pill around words that stay the same size (Sync on 2a34a8e: "Uncommon" past its pill, prices at 12.7 px)
		scale = math.max(room / designH, want.scale * MIN_FIT, Kit.SCALE_MIN)
		local over = overhangNow
		if (clearTop > top or band) and designH * scale > room then
			-- still too tall under the coin pill (a short phone): the X tucks into the card's corner, so the card
			-- can rise by the X's overhang and its X still clears the coins (issue 873)
			tucked = true
			over = 0
			scale = math.max(room / (designH - overhangNow), want.scale * MIN_FIT, Kit.SCALE_MIN)
			if band then
				-- never larger than asked: a card only a little too tall has room to spare once its X is tucked,
				-- and growing it into that room changed its height (the text floor), which changed the scale
				-- again, round and round
				scale = math.min(scale, want.scale)
			end
		end
		-- the card's middle, so its X sits EDGE under the top bar (or under the coin pill)
		local middle = clearTop + (over + (designH - overhangNow) / 2) * scale
		-- never past the bottom: if even that is too tall, the bottom wins over the coin pill
		middle = math.min(middle, bottom - (designH - overhangNow) / 2 * scale)
		-- and never above the top bar's edge, as before
		middle = math.max(middle, top + (over + (designH - overhangNow) / 2) * scale)
		shift = (middle - (layerTop + layerH / 2)) / scale
	else
		-- it fits: moved down only as far as its X needs to clear the coin pill
		local cardH = (designH - overhangNow) * scale
		local middle = layerTop + layerH / 2 + shift * scale
		local closeTop = middle - cardH / 2 - overhangNow * scale
		local spare = bottom - (middle + cardH / 2)
		local down = math.min(clearTop - closeTop, math.max(spare, 0))
		if down > 0 then
			shift += down / scale
		end
	end
	local cardTop = layerTop + layerH / 2 + shift * scale - (designH - overhangNow) / 2 * scale
	return scale, shift, tucked, cardTop - (if tucked then 0 else overhangNow * scale)
end

-- (switch coinBand, issue 1464) The window whose X needs the coin pill's spot right now: the pill has stepped away
-- for it and its band shows the coins. One window at most is open, so one at most holds this.
local covering: Window? = nil
-- (issue 3647) per window layer: drawn again just before the window is placed on open (Window.beforeOpen)
local openDraws: { [Instance]: () -> () } = {}
local coveringTucked = false
-- (tabRowFirst, issue 2868) each window's card height when windowRoom last trimmed a list in it: a trim that left the
-- card as tall (the CatPass reward track, which its window draws again at once) is not tried again, and the window is
-- placed instead. Before, every pass trimmed and returned, the window was never placed, its X stood over the coin pill
-- and the pill never stepped away (an A06 and a notch phone opening the CatPass just after Quests)
local squeezedAt: { [Window]: number } = {}

-- (windowSteady) How far `w`'s open pop (Motion.popIn's MotionScale on the layer) draws it below its settled size now:
-- 1 once settled, with no pop, or with the switch off. The pop scales the layer about its middle, so a size read
-- under it divided by this is the settled size, and the layer's middle stays where it is.
local function popOf(w: Window): number
	if not LiveFlags.isOn(Window.STEADY_FLAG) then
		return 1
	end
	local found = w.layer:FindFirstChild("MotionScale")
	if found and found:IsA("UIScale") and (found :: UIScale).Scale > 0 then
		return (found :: UIScale).Scale
	end
	return 1
end

-- (windowSteady) What placement did to the heights of the lists and boxes in each open window's body (windowBig's
-- growing, windowRoom's trimming), by the names from the body down: the height the window drew it at (`from`), the
-- one placement gave it (`to`) and how many shown children it had. `room` says the room and width it was for; any
-- other room starts the book again. A window closing forgets its book.
type Kept = { from: number, to: number, rows: number }
local kept: { [Frame]: { room: string, items: { [string]: Kept } } } = {}
-- (windowSteady, issue 3868) What each card held (design px, without its fill) while its lists stood as its window drew
-- them (`bare`), and once placement had grown one (`placed`; nil until measured after that change).
local holds: { [Frame]: { bare: number, placed: number? } } = {}

local function rowsOf(item: Instance): number
	local rows = 0
	for _, child in item:GetChildren() do
		if child:IsA("GuiObject") and child.Visible then
			rows += 1
		end
	end
	return rows
end

local function pathOf(item: Instance, body: Instance): string?
	local names = {}
	local at: Instance? = item
	while at and at ~= body do
		table.insert(names, 1, at.Name)
		at = at.Parent
	end
	if at ~= body then
		return nil
	end
	return table.concat(names, "/")
end

local function findPath(body: Instance, path: string): GuiObject?
	local at: Instance? = body
	for _, name in string.split(path, "/") do
		at = if at then at:FindFirstChild(name) else nil
	end
	if at and at:IsA("GuiObject") then
		return at :: GuiObject
	end
	return nil
end

local function roomKey(w: Window): string
	local pop = popOf(w)
	local want = asked[w.card]
	return string.format(
		"%.1f %.1f %.4f %.1f",
		w.layer.AbsoluteSize.X / pop,
		w.layer.AbsoluteSize.Y / pop,
		if want then want.scale else 0,
		if want then want.width else 0
	)
end

-- Sets `item`'s height (design px) as placement decides it, and (windowSteady) writes it in `w`'s book.
local function setHeight(w: Window, item: GuiObject, height: number)
	local size = item.Size
	if LiveFlags.isOn(Window.STEADY_FLAG) then
		local path = pathOf(item, w.body)
		if path then
			local key = roomKey(w)
			local book = kept[w.card]
			if book == nil or book.room ~= key then
				book = { room = key, items = {} }
				kept[w.card] = book
			end
			local entry = book.items[path]
			-- a list grown in steps keeps the height its window drew it at; one the window drew again starts anew
			local from = if entry and math.abs(entry.to - size.Y.Offset) < 0.5
				then entry.from
				else size.Y.Offset
			book.items[path] = { from = from, to = height, rows = rowsOf(item) }
		end
	end
	item.Size = UDim2.new(size.X.Scale, size.X.Offset, 0, height)
	local hold = holds[w.card]
	if hold then
		hold.placed = nil
	end
end

-- (windowSteady, issue 3868) True while a list or box in `w`'s body stands taller than its window drew it (windowBig).
-- Not one trimmed to the room: its window drew more fill than there is room for, and asking for less each time ran a
-- card 11 px past the bottom of a 667 x 375 phone.
local function listGrown(w: Window): boolean
	local book = kept[w.card]
	if book == nil then
		return false
	end
	for path, entry in book.items do
		local item = findPath(w.body, path)
		if
			item
			and entry.to - entry.from >= 0.05
			and math.abs(item.Size.Y.Offset - entry.to) < 0.05
		then
			return true
		end
	end
	return false
end

-- (windowSteady, issue 3868) What `w`'s card holds without its fill (`now`, design px), with its lists as the window
-- drew them. The fill is drawn under the lists as drawn, so room windowBig already gave a list still counts as room:
-- counted as held, the fill crept up by the few px windowBig leaves clear on every redraw, until the redraws ran out
-- (FILL_BURST) at a height that hung on the moment the window opened (the Pets list 282, 283 or 285 at 705 x 338).
local function heldBare(w: Window, now: number): number
	if not LiveFlags.isOn(Window.STEADY_FLAG) then
		return now
	end
	local hold = holds[w.card]
	if hold == nil or not listGrown(w) then
		holds[w.card] = { bare = now, placed = nil }
		return now
	end
	local at = hold.placed or now
	hold.placed = at
	return hold.bare + now - at
end

-- (switch keepFull, issue 4677) True for a list whose rows changed since placement grew it, when what it holds now still
-- fills that height: the card stands as tall as before, so a list left at its drawn height leaves an empty band under it.
local function fillsStill(w: Window, item: GuiObject, height: number): boolean
	if not LiveFlags.isOn(Window.KEEP_FULL_FLAG) or not item:IsA("ScrollingFrame") then
		return false
	end
	local scale = w.scale.Scale * popOf(w)
	return (item :: ScrollingFrame).AbsoluteCanvasSize.Y / scale >= height
end

-- (issue 4917) True for a box (`path`) around a list placement grew that has other rows now and stays as its window drew
-- it: the box stays as drawn too. Kept at the old list's height, it stood 148 px taller than the list in it, an empty
-- band under the Shop's shorter tab.
local function listLeft(w: Window, items: { [string]: Kept }, path: string): boolean
	local under = path .. "/"
	for inner, entry in items do
		if string.sub(inner, 1, #under) == under and math.abs(entry.to - entry.from) >= 0.05 then
			local list = findPath(w.body, inner)
			if
				list == nil
				or (
					math.abs(list.Size.Y.Offset - entry.from) < 0.5
					and rowsOf(list) ~= entry.rows
					and not fillsStill(w, list, entry.to)
				)
			then
				return true
			end
		end
	end
	return false
end

-- (windowSteady) Right after `w` drew itself again (Window.fit, then the rest of its redraw): every list or box it
-- drew back at the height it had before placement, with as many rows as then, in the same room, takes the height
-- placement gave it, before the frame is drawn. Its new size places the window again as usual.
local function keepAgain(w: Window)
	local book = kept[w.card]
	if book == nil or not w.layer.Visible or book.room ~= roomKey(w) then
		return
	end
	for path, entry in book.items do
		local item = findPath(w.body, path)
		if
			item
			and item.Size.Y.Scale == 0
			and math.abs(item.Size.Y.Offset - entry.from) < 0.5
			and math.abs(entry.to - entry.from) >= 0.05
			and (rowsOf(item) == entry.rows or fillsStill(w, item, entry.to))
			and item:GetAttribute(Window.FOLLOWS_ATTR) ~= true -- (slotsFill) its own window sizes it now
			and not listLeft(w, book.items, path)
		then
			local size = item.Size
			item.Size = UDim2.new(size.X.Scale, size.X.Offset, 0, entry.to)
		end
	end
end

-- Shows or hides `w`'s own coin chip: the HUD's number, in the title band left of the X. With no room beside the
-- title it stays hidden (the pill still steps away).
local function showChip(w: Window, show: boolean, tucked: boolean, width: number)
	local chip = w.coins
	local source = Window.coinText
	local label = if show
			and source
			and (
				COIN_SPEND[w.layer.Name] == true
				or decorSpends(w.layer)
				or not LiveFlags.isOn(Window.NO_COINS_FLAG)
			)
		then source()
		else nil
	if label == nil then
		chip.Visible = false
		return
	end
	local amount = chip:FindFirstChild("Amount") :: TextLabel
	amount.Text = label.Text
	-- (textSizeFit, issue 2982) the number grows with the player's text size only as far as the chip's ends hold it
	local chipH = math.max(w.band.Size.Y.Offset - 2 * BADGE_INSET, 1)
	local textSize = Kit.pillText(COIN_TEXT, chipH)
	amount.TextSize = textSize
	-- (bigTextTrue, issue 4512) measured at the size drawn: TextService does not know the player's text size
	local drawn = if Comfort.textAdded() > 0 then Kit.drawnSize(textSize) else textSize
	local words = TextService:GetTextSize(label.Text, drawn, Kit.FONT, Vector2.new(10000, 1000)).X
	-- the words, their outline and side bearings, the coin and the pads
	local chipW = math.ceil(words) + COIN_SLACK + COIN_ICON + COIN_GAP + COIN_PAD * 2
	if textSize ~= COIN_TEXT or Kit.textGrow(COIN_TEXT) > 0 then
		-- (textSizeFit) the number's thicker outline at its bigger size, each side, and a little air at the round end
		chipW += 2 * math.max(0, math.ceil(Kit.drawnSize(textSize) * 0.2) - 3) + 4
	end
	-- the X's left edge from the card's right edge: tucked in the corner, or standing 20 px out
	local fromRight = (if tucked then 6 + CLOSE else CLOSE - 20) + COIN_GAP
	local scale = w.scale.Scale
	local titleRight = w.title.Position.X.Offset
		+ (if scale > 0 then w.title.AbsoluteSize.X / scale else 0)
	chip.Size = UDim2.new(0, chipW, 1, -2 * BADGE_INSET)
	chip.Position = UDim2.new(1, -fromRight, 0.5, 0)
	chip.Visible = titleRight + COIN_GAP + chipW + fromRight <= width
end

-- (windowRoom) Takes `need` design px off the tallest list in `w`'s body that has a set height (a ScrollingFrame
-- the window sized itself), never under ROOM_MIN, and lets it scroll. False when there is no such list or it is
-- already as short as it goes. The window's own redraw sets the list's height again, and this runs again after it.
local function squeeze(w: Window, need: number): boolean
	local best: ScrollingFrame? = nil
	local bestHeight = ROOM_MIN
	for _, item in w.body:GetDescendants() do
		if item:IsA("ScrollingFrame") then
			local list = item :: ScrollingFrame
			if
				list.Visible
				and list.Size.Y.Scale == 0
				and list.Size.Y.Offset > bestHeight
				and list:GetAttribute(Window.FOLLOWS_ATTR) ~= true
			then
				best = list
				bestHeight = list.Size.Y.Offset
			end
		end
	end
	local list = best
	if list == nil then
		return false
	end
	list.ScrollingEnabled = true
	setHeight(w, list, math.max(ROOM_MIN, bestHeight - need))
	return true
end

-- (tabRowFirst) design px windowBig grew `list` by since its window last drew it (its redraw sets another height)
local function grownBy(list: ScrollingFrame): number
	local by = list:GetAttribute(GROWN_BY)
	if type(by) == "number" and list:GetAttribute(GROWN_TO) == list.Size.Y.Offset then
		return by
	end
	return 0
end

-- (windowBig) Grows the list in `w`'s body with the most rows out of sight (a ScrollingFrame with a set height) by
-- up to `room` design px, never past its last row. False when no list has rows out of sight. The window's own redraw
-- sets the list's height again, and this runs again after it.
local function stretch(w: Window, room: number, exact: boolean?): boolean
	-- screen px per design px as drawn now: (windowSteady) under the open's pop too
	local scale = w.scale.Scale * popOf(w)
	local best: ScrollingFrame? = nil
	local bestHidden = 1
	for _, item in w.body:GetDescendants() do
		if item:IsA("ScrollingFrame") then
			local list = item :: ScrollingFrame
			if
				list.Visible
				and list.Size.Y.Scale == 0
				and list.AbsoluteSize.Y > 0
				and list:GetAttribute(Window.FOLLOWS_ATTR) ~= true
			then
				-- what the rows need, in design px: the layout's content (and the list's padding) when it has one, as a
				-- list's canvas can be larger than its rows
				local layout =
					list:FindFirstChildWhichIsA("UIGridStyleLayout") :: UIGridStyleLayout?
				local need = if layout
					then layout.AbsoluteContentSize.Y / scale
					else list.AbsoluteCanvasSize.Y / scale
				local pad = list:FindFirstChildOfClass("UIPadding") :: UIPadding?
				if layout and pad then
					need += pad.PaddingTop.Offset + pad.PaddingBottom.Offset
				end
				-- (tabRowStill) a list whose window has tabs may say the design height its tallest tab needs, so every
				-- tab grows it alike and the window keeps one height
				local tallest = list:GetAttribute(Window.TALLEST_ATTR)
				if type(tallest) == "number" and LiveFlags.isOn(Window.STILL_FLAG) then
					need = math.max(need, tallest)
				end
				local hidden = need - list.AbsoluteWindowSize.Y / scale
				if hidden > bestHidden then
					best = list
					bestHidden = hidden
				end
			end
		end
	end
	local list = best
	if list == nil then
		return false
	end
	local size = list.Size
	local grow = math.floor(math.min(room, bestHidden))
	if exact and type(list:GetAttribute(Window.TALLEST_ATTR)) == "number" then
		-- (tabRowFirst) to the room exactly: whole px and a 2 px least step left each way in reach a different height
		grow = math.min(room, bestHidden)
		if grow < 0.05 then
			return false
		end
		list:SetAttribute(GROWN_BY, grownBy(list) + grow)
		list:SetAttribute(GROWN_TO, size.Y.Offset + grow)
	elseif
		LiveFlags.isOn(Window.FIRST_FLAG)
		and list.AbsoluteSize.Y > 0
		and size.Y.Offset > 0
		and list:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil -- rows laid out in it, not one frame around all
	then
		-- (tabRowFirst) an edge that lands on a row's bottom cuts off just its outline, drawn outside its box (the Pets
		-- cards once that window grew to its Looks tab's height): it goes past the row's outline when the room allows,
		-- else stops short so the row is plainly cut and scrolls
		local per = size.Y.Offset / list.AbsoluteSize.Y -- design px per screen px in the list
		local origin = list.AbsolutePosition.Y
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				local rowBottom = (child.AbsolutePosition.Y + child.AbsoluteSize.Y - origin) * per
				local edge = size.Y.Offset + grow
				if rowBottom > edge - OUTLINE_ROOM and rowBottom < edge + OUTLINE_ROOM then
					local past = math.ceil(rowBottom + OUTLINE_ROOM - size.Y.Offset)
					grow = if past <= room
						then past
						else math.floor(rowBottom - 2 * OUTLINE_ROOM - size.Y.Offset)
				end
			end
		end
		if grow < 2 then
			return false
		end
	elseif grow < 2 then
		return false
	end
	setHeight(w, list, size.Y.Offset + grow)
	if LiveFlags.isOn(Window.EDGE_FLAG) then
		-- (menuEdgeFit, issue 2766) a frame of set height around the list (the Shop's row of rail and cards) grows with
		-- it, so the card grows too and the list never runs out past the card's bottom (the iPad mini's Passes page)
		local bottom = list.AbsolutePosition.Y / scale + size.Y.Offset + grow
		local body: Instance = w.body
		local parent: Instance? = list.Parent
		while parent and parent ~= body and parent:IsA("GuiObject") do
			local box = parent :: GuiObject
			local boxSize = box.Size
			local auto = box.AutomaticSize
			local need = math.ceil(bottom - box.AbsolutePosition.Y / scale)
			if
				boxSize.Y.Scale == 0
				and auto ~= Enum.AutomaticSize.Y
				and auto ~= Enum.AutomaticSize.XY
				and boxSize.Y.Offset < need
			then
				setHeight(w, box, need)
			end
			parent = box.Parent
		end
	end
	return true
end

-- (tabRowFirst) The shown list in `w`'s body that says its tallest tab's height (Window.TALLEST_ATTR), or nil.
local function tallestList(w: Window): ScrollingFrame?
	for _, item in w.body:GetDescendants() do
		if item:IsA("ScrollingFrame") then
			local list = item :: ScrollingFrame
			if
				list.Visible
				and list.Size.Y.Scale == 0
				and type(list:GetAttribute(Window.TALLEST_ATTR)) == "number"
			then
				return list
			end
		end
	end
	return nil
end

-- (tabRowFirst, issue 2868) Takes design px off that list: up to `need`, no more than windowBig grew it by, and at
-- least `must` (what its card runs past the room now, at the scale it has), never under ROOM_MIN. False when there is
-- none or nothing to take. A list grown while the window still slid in (a smaller scale for a moment) ran past the room
-- once it settled, and the window shrank instead: its tab row moved 9 px (Build on a Fire 7); and a window that drew
-- its list to the room itself (Build) reached the bottom on the first open but not after a tab tap.
local function trimTallest(w: Window, need: number, must: number): boolean
	local list = tallestList(w)
	if list == nil then
		return false
	end
	local by = grownBy(list)
	local trim = math.min(math.max(math.min(need, by), must), list.Size.Y.Offset - ROOM_MIN)
	if trim < 0.05 then
		return false
	end
	by = math.max(0, by - trim)
	local high = list.Size.Y.Offset - trim
	list:SetAttribute(GROWN_BY, by)
	list:SetAttribute(GROWN_TO, high)
	setHeight(w, list, high)
	return true
end

-- (tabRowStill) The design height of the tallest card among `group`'s tabs (`name`'s own is `own`: the last height
-- each other tab was placed at, or, for one not placed yet, its card as drawn now) and the tallest one's name. `held`:
-- the group is open or was just now.
local function groupTallest(
	group: string,
	name: string,
	own: number,
	held: boolean
): (number, string, boolean)
	-- while the group is held (a tab tap, a later pass) a window keeps the tallest it was: its list is drawn short
	-- again on each redraw before it grows back
	local before: number? = cardHeight[name]
	cardHeight[name] = if held and before then math.max(before, own) else own
	local tallest, tallName = cardHeight[name], name
	local unknown = false -- a tab of the group never drawn yet: its height is not known
	local members = Window.membersOf
	local others: { string } = if members then members(group) else {}
	for _, other in others do
		local h: number? = cardHeight[other]
		if h == nil and other ~= name then
			unknown = true -- never placed: a card read as drawn now may still be empty
		end
		local sibling = byName[other]
		if h == nil and sibling and sibling.scale.Scale > 0 and sibling.card.AbsoluteSize.Y > 0 then
			h = sibling.card.AbsoluteSize.Y / (sibling.scale.Scale * popOf(sibling))
		end
		if h and h > tallest + 0.5 then
			tallest, tallName = h, other
		end
	end
	return tallest, tallName, unknown
end

-- (menuEdgeFit) Design px the band's tabs (their see-through 44 px taps) stand out above the top of `w`'s card.
local function tabsAbove(w: Window): number
	local tabs = w.band:FindFirstChild("Tabs")
	local scale = w.scale.Scale * popOf(w) -- (windowSteady) as drawn now, under the open's pop too
	local coming = Window.tabsComing
	if tabs == nil and coming and w.layer.Visible and LiveFlags.isOn(Window.STEADY_FLAG) then
		-- (windowSteady, issue 3868) a window is placed as it opens, a moment before its tab row is built: it keeps the
		-- row's room from that first pass, or its list was drawn a few px too tall for one frame
		return math.ceil(coming(w.layer.Name, w.band.Size.Y.Offset, w.scale.Scale) - WIDE_NOISE)
	end
	if tabs == nil or not tabs:IsA("GuiObject") or scale <= 0 then
		return 0
	end
	local cardTop = w.card.AbsolutePosition.Y
	local above = 0
	for _, item in tabs:GetDescendants() do
		if item:IsA("GuiButton") and item.Visible then
			above = math.max(above, cardTop - item.AbsolutePosition.Y)
		end
	end
	-- the size over the pop comes back a hair over the whole number at some steps of the pop, and the taps counted a px
	-- taller: the room under them, and the list in it, moved by a px or two while the window popped in (issue 3868)
	return math.ceil(above / scale - WIDE_NOISE)
end

-- (phoneFill) The rule for `w` on this screen: nil with the switch off, off a phone, or for a window not listed.
local function phoneRule(w: Window): PhoneFillRules.Rule?
	if not PhoneFillRules.on(LiveFlags.isOn) then
		return nil
	end
	local _, short = Kit.screenScale()
	return PhoneFillRules.rule(
		w.layer.Name,
		true,
		UserInputService.PreferredInput == Enum.PreferredInput.Touch,
		short
	)
end

-- (phoneFill) `w` is drawn `times` larger than the screen's own scale from now on: words that shrink to fit their
-- box (Kit.shrinkToFit) work in screen px, so each takes its new largest size.
local function setGrown(w: Window, times: number)
	local card = w.card
	if math.abs((grown[card] or 1) - times) < 0.004 then
		return
	end
	grown[card] = times
	for _, item in card:GetDescendants() do
		if item:IsA("TextLabel") then
			local size = item:GetAttribute(Kit.FIT_SIZE)
			if type(size) == "number" then
				Kit.shrinkToFit(item :: TextLabel, size)
			end
		end
	end
end

-- (phoneFill) Kit.shrinkToFit asks how many times larger than the screen's scale `label`'s window is drawn: nil for
-- a label in no phone fill window (and always with the switch off).
Kit.grownBy = function(label: Instance): number?
	if next(fillCards) == nil then
		return nil
	end
	local up = label.Parent
	while up do
		if up:IsA("Frame") and fillCards[up :: Frame] then
			return grown[up :: Frame] or 1
		end
		up = up.Parent
	end
	return nil
end

-- The HUD's coins step away while `w` shows with `cover`, and come back after it.
local function coverFor(w: Window, cover: boolean, tucked: boolean)
	local setCover = Window.cover
	if cover then
		coveringTucked = tucked
	end
	if cover and covering ~= w then
		covering = w
		if setCover then
			setCover(true)
		end
	elseif not cover and covering == w then
		covering = nil
		if setCover then
			setCover(false)
		end
	end
end

-- (questRoom, issue 5340) The box a window asked to fill (Window.takeRoom), as px from its layer's middle.
type Taken = { x: number, y: number }
local taken: { [Frame]: Taken } = {}

-- (questRoom) `w`'s card in the middle of its box, at the scale it asked for, its X in the corner. The window sized what
-- it holds to that box, so nothing is trimmed or grown here.
local function placeInRoom(w: Window, at: Taken, scale: number)
	w.close.Position = UDim2.new(1, -6, 0, 0)
	w.card.Size = UDim2.fromOffset(w.card.Size.X.Offset, 0)
	if math.abs(w.scale.Scale - scale) > 0.001 then
		w.scale.Scale = scale
	end
	w.card.Position = UDim2.new(0.5, at.x / scale, 0.5, at.y / scale)
	w.coins.Visible = false
	coverFor(w, w.layer.Visible and Window.cover ~= nil, true)
end

-- Shrinks and lifts `w` when its card is taller than the room under the top bar; otherwise as Window.fit asked.
local function keepOnScreen(w: Window)
	local want = asked[w.card]
	local camera = Workspace.CurrentCamera
	if not w.layer.Visible then
		squeezedAt[w] = nil -- (tabRowFirst) a window that opens again may trim again
		kept[w.card] = nil -- (windowSteady) and is drawn and placed afresh
		holds[w.card] = nil
		fillChanges[w.card] = nil -- (tabFill) and its room may change again
		fillHeld[w.card] = nil
	end
	if want == nil or camera == nil or w.scale.Scale <= 0 then
		return
	end
	local at = taken[w.card]
	if at then
		placeInRoom(w, at, want.scale)
		return
	end
	-- in screen px: AbsolutePosition counts from under the top bar, as GuiService's inset says
	local inset = GuiService:GetGuiInset().Y
	-- (windowSteady) the layer and all in it as they are once the open's pop has settled: the pop draws them smaller
	-- about the layer's middle, so a size is divided by it and the middle stays (`read`: screen px per design px now)
	local pop = popOf(w)
	local read = w.scale.Scale * pop
	local layerH = w.layer.AbsoluteSize.Y / pop
	local layerW = w.layer.AbsoluteSize.X / pop
	local layerTop = w.layer.AbsolutePosition.Y + w.layer.AbsoluteSize.Y / 2 - layerH / 2 + inset
	local top = math.max(inset, layerTop) + EDGE
	if LiveFlags.isOn(Window.EDGE_FLAG) then
		-- (menuEdgeFit) the tabs' taps above the card stay under the top bar too (at the asked scale: a smaller one
		-- only leaves more room)
		top += tabsAbove(w) * want.scale
	end
	local bottom = math.min(camera.ViewportSize.Y, layerTop + layerH) - EDGE
	local roomTop = top -- (roomEdge) the room's own top edge, before any big screen margin
	local roomEdgeOn = LiveFlags.isOn(Window.ROOM_EDGE_FLAG)
	if roomEdgeOn and Kit.screenScale() > 1 and bottom > top then
		local margin = math.floor(ROOM_EDGE_SHARE * (bottom - top))
		top += margin
		bottom -= margin
	end
	local fitOn = LiveFlags.isOn(Window.FIT_FLAG)
	overhangNow = if fitOn then FIT_OVERHANG else OVERHANG
	local designH = w.card.AbsoluteSize.Y / read + overhangNow
	-- (tabFrame) what the card holds, not the card padded to its group's frame
	local frameOn = fitOn
		and LiveFlags.isOn(Window.FRAME_FLAG)
		and LiveFlags.isOn(Window.CENTRE_FLAG)
		and LiveFlags.isOn(Window.STILL_FLAG)
	local stack = w.band.Parent
	if frameOn and stack and stack:IsA("GuiObject") and stack.AbsoluteSize.Y > 0 then
		designH = stack.AbsoluteSize.Y / read + overhangNow
	end
	local frameMin = 0 -- (tabFrame) the least height the card takes, design px: its group's tallest tab's
	local frameFirst = frameOn
		and LiveFlags.isOn(Window.FRAME_FIRST_FLAG)
		and LiveFlags.isOn(Window.WIDE_FLAG)
	local full = false -- (tabFrameFirst) the group's frame is the whole room this open
	-- (tabFill) what the window drew to fill its frame last time, and the frame's height to fill to (design px)
	local fillOn = frameOn and LiveFlags.isOn(Window.FILL_FLAG)
	local fillUsed = 0
	if fillOn then
		local used = w.card:GetAttribute(FILL_USED)
		if type(used) == "number" then
			fillUsed = used
		end
	end
	local frameGoal: number? = nil
	local bareH = 0 -- (tabFill) what the card holds without its fill, its lists as drawn
	local measured = fillOn and w.layer.Visible and not fillPaused[w.card]
	local least = leastHeld[w.card]
	local unread = least ~= nil and designH - overhangNow < least - 1 -- (giftsNoFlash) not laid out as drawn yet
	if unread then
		measured = false
	end
	if measured then
		bareH = heldBare(w, designH - overhangNow - fillUsed)
	end
	if fillCards[w.card] and w.layer.Visible then
		-- (phoneFill, issue 3239) a small window on a phone is drawn larger, as far as the room allows both ways
		local rule = phoneRule(w)
		local times = if rule
			then PhoneFillRules.grow(
				rule,
				want.width * want.scale,
				designH * want.scale,
				layerW,
				bottom - top
			)
			else 1
		if times > 1 then
			want = { scale = want.scale * times, shift = want.shift, width = want.width }
		end
		setGrown(w, times)
	end
	-- the lowest edge of an avoided HUD piece (the coin pill) in the X's column: the X stays below it (issue 873)
	local clearTop = top
	local avoid = Window.avoid
	if avoid then
		local closeRight = w.layer.AbsolutePosition.X
			+ w.layer.AbsoluteSize.X / 2
			+ (want.width / 2 + 20) * want.scale
		local closeLeft = closeRight - CLOSE * want.scale
		for _, piece in avoid() do
			local x0 = piece.AbsolutePosition.X
			local x1 = x0 + piece.AbsoluteSize.X
			-- avoid() lists what has a place at the top right, shown or stepped away for a window (coinBand)
			if x0 < closeRight and x1 > closeLeft then
				clearTop = math.max(
					clearTop,
					piece.AbsolutePosition.Y + inset + piece.AbsoluteSize.Y + EDGE
				)
			end
		end
	end
	local band = LiveFlags.isOn(Window.COIN_FLAG)
	if fitOn then
		-- (windowFit) the middle of the room under the top bar; the coin pill steps away instead
		want = { scale = want.scale, shift = 0, width = want.width }
		clearTop = top
		band = true
	end
	-- (roomFill, issue 3646) the fill a tab drew into its group's frame never sets the scale: drawn for the frame,
	-- it is never more than the frame holds (a fill still drawn from the open before, or one asked while the card
	-- was cleared for a redraw, shrank the Pets window on an iPad mini until its 44 px taps were 40.7)
	local placeH = if LiveFlags.isOn(Window.ROOM_FILL_FLAG) then designH - fillUsed else designH
	local scale, shift, tucked, closeTop =
		place(want, placeH, layerTop, layerH, top, bottom, clearTop, band)
	-- (coinBand, issue 1464) on a short phone a tall window has no room under the coin pill, and its X stood on
	-- the coins. Then the pill and the friend tag step away while this window is open, the window is placed as if
	-- they were not there, and its title band shows the coins instead.
	local cover = band
		and clearTop > top
		and closeTop < clearTop - EDGE - 0.5
		and w.layer.Visible
		and Window.cover ~= nil
	if cover then
		scale, shift, tucked = place(want, placeH, layerTop, layerH, top, bottom, top, true)
	end
	-- (issue 2275) a card about as wide as the room (a notch phone held sideways keeps 47 px at each side out of it):
	-- an X standing 20 px out past the card's right edge ran under the notch strip, where Roblox cuts it off, so it
	-- tucks into the card's corner instead
	if not tucked and (want.width / 2 + 20) * scale + EDGE > layerW / 2 then
		tucked = true
	end
	local pinnedBottom: number? = nil -- (tabRowStill) screen px a group tab's list may grow down to
	local anchor: number?, anchorFromTab = nil, false -- (tabRowStill) the top edge this window hangs from, and why
	local hung = false -- (tabRowStill) kept at a tab's top edge even past the bottom, for windowRoom to trim
	local placedIn: string? = nil -- (tabRowStill) the group this pass placed the window in
	local heldScale: number? = nil -- (tabRowFirst) the group's scale this window hangs at, from a tab or its own place
	if fitOn then
		cover = w.layer.Visible and Window.cover ~= nil
		local groupFn = Window.groupOf
		local group = if groupFn then groupFn(w.layer.Name) else nil
		local held = if group then groupPlace[group] else nil
		if group and w.layer.Visible then
			local fresh = held and (held.keep < 0 or os.clock() < held.keep)
			if LiveFlags.isOn(Window.CENTRE_FLAG) and LiveFlags.isOn(Window.STILL_FLAG) then
				-- (tabRowStill) the same scale as the tab before, never larger than fits; the card's top edge where it
				-- centres the group's tallest tab, raised only as far as this card must to stay on the screen
				-- (a window's own later passes, a list growing, are free to fit again)
				if held and fresh and held.name ~= w.layer.Name then
					scale = math.min(scale, held.scale)
				end
				local ownH = designH - overhangNow
				local cardH = ownH * scale
				-- (tabFill) on record as what it holds without its fill
				local tallest, tallName, unknown = groupTallest(
					group,
					w.layer.Name,
					ownH - fillUsed,
					held ~= nil and fresh == true
				)
				local tallH = tallest * scale
				if frameFirst and unknown then
					-- (tabFrameFirst) a group that shows one tab now has no tab left to draw: the Index's window
					-- stands in under another name for the one its group lists, which never opens
					local members = Window.membersOf
					unknown = members == nil or #members(group) > 1
				end
				if frameOn then
					-- the tallest of the other tabs as each last stood, not `tallest`: that one may be this card's
					-- own, from a list drawn taller a moment ago (the CatPass track before it is trimmed to the room)
					frameHeight[w.layer.Name] = ownH - fillUsed
					local members = Window.membersOf
					local others: { string } = if members then members(group) else {}
					local most = 0
					for _, other in others do
						local h: number? = frameHeight[other]
						if other ~= w.layer.Name and h then
							most = math.max(most, h)
						end
					end
					if frameFirst and tallName ~= w.layer.Name and frameHeight[tallName] == nil then
						-- (tabFrameFirst) the tallest tab was never placed: its card as built stands in for it, as it
						-- does for the top edge this card hangs from, so the first open fills that frame too
						most = math.max(most, tallest)
					end
					if most > ownH + 0.5 then
						frameMin = math.floor(most)
					end
					frameGoal = most
				end
				local floor = top + (if tucked then 0 else overhangNow * scale)
				-- the top edge to hang from: the tab just before's (a tab tap), the one this window took when it opened
				-- from a tab (its own later passes), else where the group's tallest tab sits (in the middle, else raised
				-- to fit, as it was last placed)
				local fromTab = held ~= nil and fresh == true and held.name ~= w.layer.Name
				local tallTop: number? = nil
				local hangSelf = false -- (tabRowWide) the group's first card hangs from the top of the room
				if fromTab and held then
					tallTop = held.top
				elseif held and fresh and held.fromTab and held.anchor then
					tallTop = held.anchor
					fromTab = true
				elseif
					held
					and fresh
					and held.anchor
					and held.since
					and os.clock() - held.since >= SETTLE
					and LiveFlags.isOn(Window.FIRST_FLAG)
				then
					-- (tabRowFirst, issue 2868) the window's own later pass once it has settled (a tab of its own
					-- tapped: Upgrade's Decor, a Quests page): it keeps the top edge it settled at and hangs from it, and
					-- its list grows to the tallest it was this open, so the first tap no longer drops the row. Where it
					-- was placed, not the edge it aimed for: a card raised to fit (the CatPass on an A06) stays raised
					tallTop = held.top
					fromTab = true
				else
					tallTop = placedTop[tallName]
					-- (tabFrameFirst) the tallest tab's edge as last placed may be a whole room frame's (the top of the
					-- room) or a shorter first card's, with the taller tab grown down from it (Free cat then Gifts on an
					-- iPad: 138 px above, 56 below): the group's frame is placed afresh, in the middle, on each open
					local stale = frameFirst
					local wasFull = frameFirst
						and held ~= nil
						and fresh == true
						and held.full == true
					if tallName == w.layer.Name or tallTop == nil or stale then
						-- (tabFrameFirst) another tab's frame may reach the top of the room, as that tab does when it
						-- opens first (its X tucks in); kept under this card's X, the taller tab had to be raised
						-- (Free cat then Gifts on a small phone: the row moved 14 px)
						local least = if stale and tallName ~= w.layer.Name then top else floor
						tallTop = math.max(
							math.min(layerTop + layerH / 2 - tallH / 2, bottom - tallH),
							least
						)
						if
							(
								unknown
								and LiveFlags.isOn(Window.WIDE_FLAG)
								and tallH > UNKNOWN_ROOM * (bottom - floor)
							) or wasFull
						then
							-- (tabRowWide, issue 2852) a tab not drawn yet may be taller, and this card nearly fills the
							-- room: it hangs from the top of the room, so that tab has the room below without being
							-- raised (Pets then Looks moved the row 18 px on a 705 x 338 phone); its X tucks into the
							-- card's corner as that tab's does
							tallTop = top
							hangSelf = true
						end
					end
				end
				if
					not fromTab
					and not hangSelf
					and scale < want.scale - 0.0005
					and ownH * want.scale <= bottom - top
					and LiveFlags.isOn(Window.TUCK_FLAG)
				then
					-- (tallTuck, issue 3561) shrunk only so its X fits above it: it hangs from the room's top with
					-- its X tucked in, at its own scale, as on its first open (Pets after Looks on a Fire 7 was 2 %
					-- smaller for good, its taps 43.1 px)
					tallTop = top
					hangSelf = true
				end
				anchor, anchorFromTab = tallTop, fromTab
				if
					frameFirst
					and (hangSelf or (held ~= nil and fresh == true and held.full == true))
				then
					-- (tabFrameFirst, issue 3243) hung from the top of the room, or a tab of a group that was: the
					-- frame is the whole room (cut to the room's bottom where the card is sized below)
					full = true
					frameMin = 100000
					frameGoal = frameMin
				end
				if (fromTab or hangSelf) and LiveFlags.isOn(Window.FIRST_FLAG) then
					-- (tabRowFirst, issue 2868) a card hung from a top edge has its X tucked in where it has no room above:
					-- it keeps the group's scale while the card alone fits the room, as the X's overhang above it no longer
					-- counts (a window still sliding in had less room for a moment and shrank for good: 2 % narrower, its
					-- row 9 px across on a Fire 7)
					local fits = math.min(want.scale, (bottom - top) / ownH)
					-- (issue 4897) its own place while it settles is no tab's: the first pass of an open may measure
					-- the taller card it held before, and the window stayed at that smaller scale over an empty band
					local own = not fromTab and held ~= nil and held.name == w.layer.Name
					local keep = if held and fresh and not own then held.scale else want.scale
					scale = math.min(math.max(scale, fits), keep)
					cardH = ownH * scale
					tallH = tallest * scale
					heldScale = keep
				elseif fromTab and held then
					heldScale = held.scale
				end
				if fromTab or tallName ~= w.layer.Name or hangSelf then
					-- this card at that top edge; the X tucks into the card's corner where it has no room above it
					-- (one hung from a tab's edge and too tall gives its list's last rows up instead, windowRoom below)
					local cardTop = tallTop :: number
					hung = fromTab and LiveFlags.isOn(Window.ROOM_FLAG)
					if not hung then
						cardTop = math.min(cardTop, bottom - cardH)
					end
					if cardTop < floor - 0.5 then
						tucked = true
					end
					cardTop = math.max(cardTop, top)
					shift = (cardTop + cardH / 2 - (layerTop + layerH / 2)) / scale
					-- a shorter tab, or one hung from a tab's edge, grows down, to the tallest tab's height at most
					-- (tabFrameFirst) in a whole room frame its list may fill the frame
					pinnedBottom = if full
						then math.max(cardTop + math.max(tallH, cardH), bottom)
						else cardTop + math.max(tallH, cardH)
				end
				-- else the tallest tab, opened first: in the middle as placed, as windowCentre has it
			elseif held and fresh and LiveFlags.isOn(Window.CENTRE_FLAG) then
				-- (windowCentre) the same scale as the tab before, never larger than fits, in the middle as placed
				scale = math.min(scale, held.scale)
			elseif held and fresh then
				-- the tab just before had this place: the same scale (never larger than fits), the same top edge
				-- while the card still fits under it, else raised only as far as it must
				scale = math.min(scale, held.scale)
				local cardH = (designH - overhangNow) * scale
				local cardTop = math.min(held.top, bottom - cardH)
				cardTop = math.max(cardTop, top + (if tucked then 0 else overhangNow * scale))
				shift = (cardTop + cardH / 2 - (layerTop + layerH / 2)) / scale
			end
			local cardH = (designH - overhangNow) * scale
			placedTop[w.layer.Name] = layerTop + layerH / 2 + shift * scale - cardH / 2
			placedIn = group
			groupPlace[group] = {
				scale = scale,
				top = layerTop + layerH / 2 + shift * scale - cardH / 2,
				keep = -1, -- open: held until it closes
				name = w.layer.Name,
				anchor = anchor,
				fromTab = anchorFromTab,
				full = full,
				-- (tabRowFirst) when this window took the group's place, kept through its own later passes
				since = if held
						and fresh
						and held.name == w.layer.Name
						and held.since
					then held.since
					else os.clock(),
			}
		elseif group and held and held.keep < 0 then
			held.keep = os.clock() + GROUP_KEEP
		end
	end
	if LiveFlags.isOn(Window.ROOM_FLAG) and w.layer.Visible then
		-- (windowRoom) still past the bottom at the smallest scale: the window's list gives up the rows that do not fit
		local cardH = (designH - overhangNow) * scale
		local over = layerTop + layerH / 2 + shift * scale + cardH / 2 - bottom
		local firstOn = LiveFlags.isOn(Window.FIRST_FLAG)
		local before = squeezedAt[w]
		local futile = firstOn
			and before ~= nil
			and math.abs(before - w.card.AbsoluteSize.Y / pop) < 0.5
		if over <= 0.5 then
			squeezedAt[w] = nil
		end
		if over > 0.5 and not futile and squeeze(w, math.ceil(over / scale)) then
			if firstOn then
				squeezedAt[w] = w.card.AbsoluteSize.Y / pop
			end
			return -- the card's new size runs this again
		end
		if over > 0.5 and hung and fillUsed > 0 and LiveFlags.isOn(Window.FILL_LIFT_FLAG) then
			-- (fillNoLift) the fill gives way, so only what the card holds can raise it. Only the raise: a list trimmed
			-- above counts the fill as drawn, or a short phone's Pets trimmed its list a pass late (WindowSteadyPopPets
			-- at 705 x 338)
			over -= fillUsed * scale
		end
		if over > 0.5 and hung then
			-- (tabRowStill) no list to trim: raised as far as it must
			local lift = over
			if LiveFlags.isOn(Window.STEADY_FLAG) then
				-- (windowSteady, issue 3459) never above the room's top: a card a few px taller than the room (the CatPass
				-- on a 667 x 375 phone) sat at the top on its first open, then 3.5 px higher, under the top bar, after its
				-- first page turn (a later pass hangs from its own edge, and only that pass raised it)
				local cardTopNow = layerTop + layerH / 2 + shift * scale - cardH / 2
				lift = math.min(over, math.max(0, cardTopNow - top))
			end
			shift -= lift / scale
			local raised = if placedIn then groupPlace[placedIn] else nil
			local raisedTop = layerTop + layerH / 2 + shift * scale - cardH / 2
			if
				raised
				and LiveFlags.isOn(Window.WIDE_FLAG)
				and raisedTop < (raised.anchor or raised.top) - 0.5
			then
				-- (tabRowWide, issue 2852) the raised edge becomes the group's: the tab tapped next hangs from it, so
				-- going back (Looks to Pets on a 705 x 338 phone) no longer drops the row 18 px. Only ever higher: a pass
				-- while the tabs still settle has a lower room top for a moment
				raised.top = raisedTop
				raised.anchor = raisedTop
				placedTop[w.layer.Name] = raisedTop
			end
		end
	end
	if LiveFlags.isOn(Window.BIG_FLAG) and w.layer.Visible then
		-- (windowBig) room left above the X and below the card: the list with rows out of sight takes it (the card
		-- grows from its middle, so twice the smaller side)
		local cardH = (designH - overhangNow) * scale
		local cardTop = layerTop + layerH / 2 + shift * scale - cardH / 2
		local above = cardTop - (if tucked then 0 else overhangNow * scale) - top - BIG_EDGE
		local below = bottom - (cardTop + cardH) - BIG_EDGE
		-- (windowSteady, issue 4261) WIDE_NOISE: a room of exactly 2 (a phone's Pets, 0.75 px above its X at scale
		-- 0.75) read under the open's pop came back as 1.9999999 and floored to 1, under the least step, so the list
		-- was grown a frame late: 248 px on the pop's first frame, 250 after
		local room = math.floor(2 * math.min(above, below) / scale + WIDE_NOISE)
		if pinnedBottom then
			-- (tabRowStill) the top edge stays: the card grows down, to the group's tallest tab's bottom at most, and
			-- no more than it would from its middle (a window still sliding in has less room than it will have)
			room =
				math.min(room, math.floor((pinnedBottom - (cardTop + cardH)) / scale + WIDE_NOISE))
			if LiveFlags.isOn(Window.FIRST_FLAG) then
				-- (tabRowFirst, issue 2868) its top edge stays, so it grows down only: the room below, not twice the
				-- smaller side (a card hung near the top had none above and could not grow back to the tallest tab)
				room = math.min(below, pinnedBottom - (cardTop + cardH)) / scale
			end
		end
		local exact = LiveFlags.isOn(Window.FIRST_FLAG) and tallestList(w) ~= nil
		if exact then
			-- (tabRowFirst, issue 2868) a list that grows to the room on every tab ends BIG_EDGE above the bottom at
			-- the group's scale, whichever way it got there: trimmed when it ran past (grown at a smaller scale while
			-- the window slid in, or from its middle on the first open), grown to the room as that scale sees it
			-- (at the scale the window asks for when it hangs from no tab: one grown while it slid in made it shrink)
			local s = heldScale or want.scale
			local past = cardTop + (designH - overhangNow) * s - (bottom - BIG_EDGE)
			if past > 0.05 and trimTallest(w, past / s, -below / scale) then
				return -- the card's new size runs this again
			end
			room = math.min(room, -past / s)
		end
		if room >= 2 or (exact and room > 0.05) then
			-- no return here: a list in the shorter of two columns can grow without the card growing, and then no
			-- new size runs this again, so the X, the scale and the coin pill are placed in this pass as well
			stretch(w, room, exact)
		end
	end
	if roomEdgeOn and not tucked then
		-- (roomEdge) an X standing out above the card never reaches above the room: it tucks into the corner
		local cardTopNow = layerTop
			+ layerH / 2
			+ shift * scale
			- (designH - overhangNow) / 2 * scale
		if cardTopNow - overhangNow * scale < roomTop - 0.5 then
			tucked = true
		end
	end
	local closeAt = if tucked then UDim2.new(1, -6, 0, 0) else UDim2.new(1, 20, 0, -overhangNow)
	if w.close.Position ~= closeAt then
		w.close.Position = closeAt
	end
	if math.abs(w.scale.Scale - scale) > 0.001 then
		w.scale.Scale = scale
	end
	if frameMin > 0 then
		-- never past the bottom of the room: a height on record may be from a taller room or a list since trimmed
		local heldH = (designH - overhangNow) * scale
		local cardTop = layerTop + layerH / 2 + shift * scale - heldH / 2
		-- (issue 3623) to the room's bottom exactly, not the whole design px under it: at a TV's scale (about 1.2 real
		-- px a design px) a first open cut at 682.9 drew 1 px shorter than the next tab's cut at 702.0
		-- (TabRowStillQuests on a console)
		frameMin = math.max(0, math.min(frameMin, (bottom - cardTop) / scale))
	end
	if not measured and (unread or LiveFlags.isOn(Window.FILL_ONCE_FLAG)) then
		-- (fillOnce) moving the X above made the Profile card draw itself again, which ended the pause its own redraw
		-- had asked for; the room was then worked out from a card never measured (0 px), far too much
		fillOn = false
	end
	if fillOn and w.layer.Visible and not fillPaused[w.card] then
		-- (tabFill) the room the group's frame leaves under what the card holds without its fill, never past the
		-- bottom of the room
		local spare = 0
		local goal = frameGoal
		if goal then
			local heldH = (designH - overhangNow) * scale
			local cardTop = layerTop + layerH / 2 + shift * scale - heldH / 2
			goal = math.min(goal, math.floor((bottom - cardTop) / scale))
			spare = math.max(0, math.floor(goal - bareH))
		end
		local was = w.card:GetAttribute(FILL_SPARE)
		local before = if type(was) == "number" then was else 0
		local times = fillChanges[w.card] or {}
		fillChanges[w.card] = times
		local now = os.clock()
		while times[1] and now - times[1] > FILL_BURST_TIME do
			table.remove(times, 1)
		end
		if
			(math.abs(spare - before) >= FILL_STEP or (spare == 0 and before ~= 0))
			and not fillHeld[w.card]
		then
			table.insert(times, now)
			if #times >= FILL_BURST then
				fillHeld[w.card] = true
			end
			w.card:SetAttribute(FILL_SPARE, spare)
		end
	end
	if
		(frameOn or w.card.Size.Y.Offset ~= 0)
		and w.layer.Visible
		and math.abs(w.card.Size.Y.Offset - frameMin) > 0.01
	then
		-- (tabFrame) the card as tall as its group's tallest tab; placed below as the shorter card it holds, from the
		-- same top edge, so it fills that tab's box
		w.card.Size = UDim2.fromOffset(w.card.Size.X.Offset, frameMin)
	end
	local position = UDim2.new(0.5, 0, 0.5, shift)
	if frameMin > 0 then
		-- the card is centred on its Position and frameMin tall: its top edge stays where the shorter card's was
		local held = (designH - overhangNow)
		position = UDim2.new(0.5, 0, 0.5, shift + (math.max(frameMin, held) - held) / 2)
	end
	if w.card.Position ~= position then
		w.card.Position = position
	end
	local spends = not fitOn or SPEND[w.layer.Name] == true or decorSpends(w.layer)
	showChip(w, cover and spends, tucked, want.width)
	coverFor(w, cover, tucked)
end

-- (switch padWindow, issue 3263; Derek 2026-12-16: "going back/closing menus ... should all be easy" on a
-- controller, "if console show console buttons") On a gamepad every window's X wears the picture of the button that
-- closes it, B (UI/GamepadNav, switch gamepadNav), as the player's own controller draws it (UI/PadKey): a small
-- badge on the X's lower left corner. Mouse and touch never see it.
Window.PAD_FLAG = "padWindow"
Window.PAD_NAV_FLAG = "gamepadNav" -- B closes only with it on, so the picture shows only then
Window.PAD_BACK = 26 -- design px
local padBacks: { Frame } = {}
local padWatching = false

local function padBackShows(): boolean
	return LiveFlags.isOn(Window.PAD_FLAG)
		and LiveFlags.isOn(Window.PAD_NAV_FLAG)
		and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

function Window.padBack(close: GuiObject)
	local key = PadKey.new(Enum.KeyCode.ButtonB, Window.PAD_BACK, "PadBack")
	key.AnchorPoint = Vector2.new(0.5, 0.5)
	key.Position = UDim2.new(0, 5, 1, -5)
	key.ZIndex = close.ZIndex + 1
	key.Visible = padBackShows()
	key.Parent = close
	table.insert(padBacks, key)
	if padWatching then
		return
	end
	padWatching = true
	local function sync()
		local shows = padBackShows()
		for _, one in padBacks do
			one.Visible = shows
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(sync)
	for _, flag in { Window.PAD_FLAG, Window.PAD_NAV_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(sync)
	end
end

function Window.new(name: string, title: string, badgeIcon: string, root: Instance): Window
	local layer = frame(name, root)
	layer.AnchorPoint = Vector2.new(0.5, 0.5)
	layer.Position = UDim2.fromScale(0.5, 0.5)
	layer.Size = UDim2.fromScale(1, 1)
	layer.Visible = false
	layer.ZIndex = 10

	-- The dim behind the window; large enough to cover the TV inset around the root. It takes presses so a tap
	-- beside the window does not reach the world, but it does not close the window.
	local backdrop = frame("Backdrop", layer)
	backdrop.AnchorPoint = Vector2.new(0.5, 0.5)
	backdrop.Position = UDim2.fromScale(0.5, 0.5)
	backdrop.Size = UDim2.fromScale(1.5, 1.5)
	backdrop.BackgroundTransparency = 0.58
	backdrop.BackgroundColor3 = BACKDROP
	backdrop:SetAttribute("WarmDim", true) -- (warmTheme, issue 2543) a plain charcoal dim, not a purple tint
	backdrop.Active = true
	-- (tapOutClose) the dim as one blank button: a tap on it closes the window while the switch is on
	local dimTap = Instance.new("TextButton")
	dimTap.Name = "DimTap"
	dimTap.AnchorPoint = Vector2.new(0.5, 0.5)
	dimTap.Position = UDim2.fromScale(0.5, 0.5)
	dimTap.Size = UDim2.fromScale(1 / 1.5, 1 / 1.5) -- the screen, inside the dim's 1.5 times cover
	dimTap.BackgroundTransparency = 1
	dimTap.AutoButtonColor = false
	dimTap.Text = ""
	dimTap.Selectable = false
	dimTap.Parent = backdrop
	WindowDim.follow(layer, backdrop, dimTap) -- switch giftsNoFlash (issue 4741): whole from its first frame, faded in

	local holder = frame("Holder", layer)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	local scale = Instance.new("UIScale")
	scale.Name = "WindowScale"
	scale.Parent = holder

	local card = frame("Card", holder)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.5, 0, 0.5, TOPBAR_SHIFT)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundTransparency = 0
	card.BackgroundColor3 = Kit.CREAM
	Kit.corner(card, UDim.new(0, 26))
	Kit.stroke(card, 4)

	-- (tapOutClose) a blank button under the card's contents, so a tap on the card's own empty space never reaches
	-- the dim's button under it (a Frame, even an Active one, lets a tap through to a button below)
	local sink = Instance.new("TextButton")
	sink.Name = "Sink"
	sink.Size = UDim2.fromScale(1, 1)
	sink.BackgroundTransparency = 1
	sink.AutoButtonColor = false
	sink.Text = ""
	sink.Selectable = false
	sink.ZIndex = 0
	sink.Visible = LiveFlags.isOn(Window.TAP_OUT_FLAG) -- shown again as the window opens, while the switch is on
	sink.Parent = card

	local stack = frame("Stack", card)
	stack.Size = UDim2.fromScale(1, 0)
	stack.AutomaticSize = Enum.AutomaticSize.Y
	local stackList = Instance.new("UIListLayout")
	stackList.SortOrder = Enum.SortOrder.LayoutOrder
	stackList.Parent = stack

	local band = frame("Band", stack)
	band.LayoutOrder = 1
	band.BackgroundTransparency = 0
	band.BackgroundColor3 = Kit.WHITE
	gradient(band, Color3.fromHex("E7DBFF"), Color3.fromHex("F6A9C9"))
	Kit.corner(band, UDim.new(0, 22))
	local heading = Kit.outlined("Title", band)
	heading.AnchorPoint = Vector2.new(0, 0.5)
	-- room for the words' own outline and the phone font's side bearings: "Check in" drew 84 px wide in a 79 px box
	-- on an iPhone 13 (Sync, 2026-11-27)
	local headingPad = Instance.new("UIPadding")
	headingPad.PaddingLeft, headingPad.PaddingRight = UDim.new(0, 3), UDim.new(0, 3)
	headingPad.Parent = heading
	heading.Text = title

	-- the coins, left of the X (switch coinBand): hidden until the HUD's pill has to step away for this window
	local coinChip = frame("Coins", band)
	coinChip.AnchorPoint = Vector2.new(1, 0.5)
	coinChip.BackgroundTransparency = 0
	coinChip.BackgroundColor3 = Kit.CREAM
	coinChip.Visible = false
	Kit.corner(coinChip, UDim.new(0.5, 0))
	local chipEdge = Kit.stroke(coinChip, 3)
	chipEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local chipRow = Instance.new("UIListLayout")
	chipRow.FillDirection = Enum.FillDirection.Horizontal
	chipRow.HorizontalAlignment = Enum.HorizontalAlignment.Center
	chipRow.VerticalAlignment = Enum.VerticalAlignment.Center
	chipRow.SortOrder = Enum.SortOrder.LayoutOrder
	chipRow.Padding = UDim.new(0, COIN_GAP)
	chipRow.Parent = coinChip
	local chipIcon = frame("CoinIcon", coinChip)
	chipIcon.LayoutOrder = 1
	chipIcon.Size = UDim2.fromOffset(COIN_ICON, COIN_ICON)
	Icons.draw("Coins", chipIcon)
	local chipAmount = Kit.outlined("Amount", coinChip)
	chipAmount.LayoutOrder = 2
	chipAmount.TextSize = COIN_TEXT

	local body = frame("Body", stack)
	body.LayoutOrder = 2
	body.Size = UDim2.fromScale(1, 0)
	body.AutomaticSize = Enum.AutomaticSize.Y

	local badge = frame("Badge", card)
	badge.Position = UDim2.fromOffset(-6, -14)
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = Kit.CREAM
	badge.ZIndex = 2
	Kit.corner(badge, UDim.new(0.5, 0))
	Kit.stroke(badge, 4)
	local badgeIconBox = frame("IconBox", badge)
	badgeIconBox.AnchorPoint = Vector2.new(0.5, 0.5)
	badgeIconBox.Position = UDim2.fromScale(0.5, 0.5)
	badgeIconBox.Size = UDim2.fromScale(0.6, 0.6)
	Icons.draw(badgeIcon, badgeIconBox)

	local close = Window.button("Close", "X", card, RED_TOP, RED_BOTTOM)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, 20, 0, -20)
	close.Size = UDim2.fromOffset(CLOSE, CLOSE)
	close.TextSize = 34
	close.ZIndex = 3
	Window.padBack(close)

	local w: Window = {
		layer = layer,
		scale = scale,
		card = card,
		band = band,
		title = heading,
		badge = badge,
		close = close,
		body = body,
		coins = coinChip,
	}
	-- (settleLoop, issue 4519) keepOnScreen scales the card this listens to
	card:GetPropertyChangedSignal("AbsoluteSize"):Connect(Settle.wrap(function()
		-- a closed window is placed again when it opens (Visible below); refitting it while hidden could flip its
		-- scale back and forth unseen (issue 2651: the CatPass window's WindowScale, 20 times a second)
		if layer.Visible or covering == w then
			keepOnScreen(w)
		end
	end, function(): boolean
		return LiveFlags.isOn(Settle.FLAG)
	end))
	-- (underBar, issue 3809) the card as it really stands, after every pass that placed it: one above the room's top
	-- (the layer's top edge, which is under Roblox's top bar) moves down to it. Measured, not worked out from the
	-- placement's own numbers, so it holds whatever pass left it high. Hooked on the first open with the switch on.
	local barWatched = false
	local function underBar()
		if taken[card] or not layer.Visible or not LiveFlags.isOn(Window.UNDER_BAR_FLAG) then
			return
		end
		local pop = popOf(w)
		local read = scale.Scale * pop
		if read <= 0 then
			return
		end
		-- as it stands once the open's pop settles: the pop draws the layer smaller about its middle
		local layerMid = layer.AbsolutePosition.Y + layer.AbsoluteSize.Y / 2
		local roomTop = layerMid - layer.AbsoluteSize.Y / pop / 2 + EDGE
		-- the card's top, or what stands out above it: the band's tabs (menuEdgeFit) and the corner badge
		local highest = card.AbsolutePosition.Y - tabsAbove(w) * read
		if badge.Visible then
			highest = math.min(highest, badge.AbsolutePosition.Y)
		end
		local cardTop = layerMid + (highest - layerMid) / pop
		local raised = roomTop - cardTop
		if raised <= 0.5 then
			return
		end
		local at = card.Position
		card.Position = UDim2.new(at.X.Scale, at.X.Offset, at.Y.Scale, at.Y.Offset + raised / read)
		local tuckedAt = UDim2.new(1, -6, 0, 0)
		if close.Position ~= tuckedAt then
			close.Position = tuckedAt -- no room above the card for the X to stand out
		end
	end
	local function watchBar()
		if barWatched or not LiveFlags.isOn(Window.UNDER_BAR_FLAG) then
			return
		end
		barWatched = true
		card:GetPropertyChangedSignal("AbsolutePosition"):Connect(underBar)
		card:GetPropertyChangedSignal("AbsoluteSize"):Connect(underBar)
	end
	-- (tabFrameFirst) a card padded to its group's frame keeps its size when what it holds grows or shrinks (a list
	-- trimmed to the room, a tab of its own tapped), so nothing placed it again: Upgrade's own tabs left the card
	-- where Window.fit put it, 5 px low. What it holds is watched too.
	-- (settleLoop, issue 5085) keepOnScreen scales it with the card, and trims or grows the list in it
	stack:GetPropertyChangedSignal("AbsoluteSize"):Connect(Settle.wrap(function()
		if
			layer.Visible
			and card.Size.Y.Offset ~= 0
			and LiveFlags.isOn(Window.FRAME_FIRST_FLAG)
		then
			keepOnScreen(w)
		end
	end, function(): boolean
		return LiveFlags.isOn(Settle.FLAG)
	end))
	-- (windowBack, issue 2733) marks when the X was pressed, so UI can tell an X close (back to the parent window)
	-- from a tap outside (closes all)
	close.Activated:Connect(function()
		layer:SetAttribute(Window.CLOSED_BY_X, os.clock())
	end)
	dimTap.Activated:Connect(function()
		if LiveFlags.isOn(Window.TAP_OUT_FLAG) and layer.Visible and close.Visible then
			-- (tapOutBack, issue 4140) marked like the X's press, so UI can go back one window instead of closing all
			layer:SetAttribute(Window.CLOSED_BY_DIM, os.clock())
			layer.Visible = false -- what every window's X does (UI.close)
		end
	end)
	-- (coinBand) the pill steps away as this window opens and comes back as it closes; a longer title or a new
	-- coin count can change whether the band has room for the coins
	layer:GetPropertyChangedSignal("Visible"):Connect(function()
		sink.Visible = LiveFlags.isOn(Window.TAP_OUT_FLAG)
		local draw = openDraws[layer]
		if draw and layer.Visible then
			-- (issue 3647) the card is drawn for this open first: placed from what it showed when it closed, a
			-- reopened card kept a placement of its old drawing (its X stood over the coin pill on a phone)
			draw()
		end
		keepOnScreen(w)
		if layer.Visible then
			watchBar()
			underBar()
		end
	end)
	local fromHeading = false -- (tabRowCalm) a heading resize placing the window now
	heading:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if covering ~= w then
			return
		end
		if LiveFlags.isOn(Window.CALM_FLAG) then
			-- (tabRowCalm, issue 2860) placing the window can resize the heading again, which fired this again in a
			-- loop ("Maximum event re-entrancy depth exceeded"): a resize while placing waits for the next frame
			if fromHeading then
				return
			end
			fromHeading = true
			keepOnScreen(w)
			fromHeading = false
			return
		end
		keepOnScreen(w)
	end)
	-- (windowRefit) The screen changed size while this window is open (a phone turned, a desktop window resized): the
	-- scale it was fitted with belongs to the old screen, so the card could sit mostly off the new one until it was
	-- opened again (Sync-Agent's run on dev 3bdf1688). It takes the new screen's scale and is placed again.
	layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local want = asked[card]
		if want == nil or not layer.Visible or not LiveFlags.isOn(Window.REFIT_FLAG) then
			return
		end
		local now = Kit.screenScale()
		if math.abs(want.scale - now) > 0.001 then
			asked[card] = { scale = now, shift = want.shift, width = want.width }
		end
		keepOnScreen(w)
	end)
	MenuFrame.dress(w, badgeIcon) -- switch menuFrame (issue 3557): middle title, side pictures, body panel
	Contrast.watch(card) -- switch menuContrast2 (issue 1029)
	ShortText.watch(card) -- switch shortText (issue 1027)
	ButtonInk.watch(card) -- switch menuContrast3 (issue 1096)
	return w
end

-- (coinBand) The HUD's coin number changed: the open window's band shows the new one.
function Window.coinsChanged()
	local w = covering
	local want = if w then asked[w.card] else nil
	if w and want then
		local spends = not LiveFlags.isOn(Window.FIT_FLAG)
			or SPEND[w.layer.Name] == true
			or decorSpends(w.layer)
		showChip(w, spends, coveringTucked, want.width)
	end
end

-- (windowBig) The width `w` asks for: `width` design px as it was made, or with the switch on the room's whole width
-- (never less than `width`)
-- less BIG_SIDE on a touch screen and BIG_PC times it on a PC, with padRoom never past that touch width (the caller
-- still keeps it under the screen's width less its margin). The room is the window's layer, which leaves out a sideways notch phone's notch strips (issue 2275).
function Window.wide(width: number, w: Window): number
	if not LiveFlags.isOn(Window.BIG_FLAG) then
		return width
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		local room = w.layer.AbsoluteSize.X / popOf(w) -- (windowSteady) as it is once the pop settles
		if room <= 0 then
			return width
		end
		-- never narrower than it was made: the layer can be a little narrower than the screen (the TV inset)
		return math.max(width, math.floor(room / Kit.screenScale() - BIG_SIDE + WIDE_NOISE))
	end
	local bigger = math.floor(width * BIG_PC)
	-- (padRoom, issue 3679) a gamepad on a sideways notch phone: the window's layer leaves out the notch strips, and the
	-- caller's cap (the screen's width less its margin) did not, so Settings drew 23 px into the notch. Never wider
	-- than a touch screen's window in the same room, nor narrower than it was made.
	local room = w.layer.AbsoluteSize.X / popOf(w)
	local scale = Kit.screenScale()
	if room > 0 and scale > 0 and LiveFlags.isOn(Window.PAD_ROOM_FLAG) then
		bigger = math.min(bigger, math.max(width, math.floor(room / scale - BIG_SIDE + WIDE_NOISE)))
	end
	return bigger
end

-- (phoneFill, issue 3239) The width `w` asks for: `width` design px as it was made, or on a phone with the switch on
-- what PhoneFillRules gives a listed window (wider, the room's whole width at most; the room is the window's layer,
-- as in Window.wide). True as well when `w` is such a window now, for a module that lays its pieces out anew.
function Window.phoneWidth(w: Window, width: number): (number, boolean)
	local rule = phoneRule(w)
	if rule == nil then
		return width, false
	end
	local room = w.layer.AbsoluteSize.X / popOf(w) -- (windowSteady) as it is once the pop settles
	if room <= 0 then
		return width, true
	end
	return PhoneFillRules.width(
		rule,
		width,
		math.floor(room / Kit.screenScale() - BIG_SIDE + WIDE_NOISE)
	),
		true
end

-- (tabRowWide) The width `name`'s card takes: its own, or the widest its tab group's windows asked for. A window
-- not fit yet in this session is read from its card as drawn (every window is built at setup).
local function groupWidth(w: Window, width: number): number
	local name = w.layer.Name
	wantedWidth[name] = width
	-- (groupRoom) the room it was asked for, design px
	local scaleNow = Kit.screenScale()
	local roomNow = if scaleNow > 0 then w.layer.AbsoluteSize.X / popOf(w) / scaleNow else 0
	wantedRoom[name] = roomNow
	local roomOn = LiveFlags.isOn(Window.GROUP_ROOM_FLAG) and roomNow > 0
	local groupFn, members = Window.groupOf, Window.membersOf
	if
		not (LiveFlags.isOn(Window.WIDE_FLAG) and LiveFlags.isOn(Window.STILL_FLAG))
		or groupFn == nil
		or members == nil
	then
		return width
	end
	local group = groupFn(name)
	if group == nil then
		return width
	end
	local widest = width
	for _, other in members(group) do
		local own: number? = wantedWidth[other]
		local asked: number? = wantedRoom[other]
		if roomOn and other ~= name and asked and math.abs(asked - roomNow) > 1 then
			-- (groupRoom) asked for another room: not its width now, and its card as drawn is of that room too
			continue
		end
		if own == nil then
			local sibling = byName[other]
			if sibling and sibling.card.Size.X.Offset > 0 then
				own = sibling.card.Size.X.Offset
			end
		end
		if own and own > widest then
			widest = own
		end
	end
	if widest > width and w.layer.Visible and LiveFlags.isOn(Window.TAB_ROOM_FLAG) then
		-- (tabRoom) never wider than the window's layer (the screen less a notch phone's notch strips), nor narrower
		-- than this window's own width; a group member that asks the whole layer (Pets) keeps the group at it
		local room = w.layer.AbsoluteSize.X / popOf(w)
		if room > 0 then
			widest = math.max(width, math.min(widest, math.floor(room / Kit.screenScale())))
		end
	end
	return widest
end

-- (bigTextTrue, issue 4673) `draw()` runs when the player picks another text size in Roblox's menu while a window's
-- `layer` shows: words it holds at their usual size (Kit.keepText and the like) kept the size worked out for the one
-- before, 1 px tall after Largest, until the window was opened again. A window that keeps its drawing has
-- Comfort.textAdded in its key.
function Window.onTextSize(layer: GuiObject, draw: () -> ())
	Comfort.onTextScaleChanged(function()
		if layer.Visible and LiveFlags.isOn(Comfort.TRUE_FLAG) then
			draw()
		end
	end)
end

-- Sizes in design pixels for the current screen. `shift` moves the card below the middle (TOPBAR_SHIFT by default);
-- a window that is tall for a short screen passes less, so its bottom stays on screen.
-- (issue 3647) `draw()` runs each time `w` opens, before the window is placed, so a card that draws itself only while
-- open is placed from this open's drawing, never from the one it closed with.
function Window.beforeOpen(w: Window, draw: () -> ())
	openDraws[w.layer] = draw
end

function Window.fit(
	w: Window,
	width: number,
	band: number,
	title: number,
	badge: number,
	shift: number?
)
	local scale, _, tiny = Kit.screenScale()
	if tiny and taken[w.card] == nil then
		-- a very short screen: a slimmer title band, so the tallest windows keep their bottom on screen (issue 988)
		band, title, badge =
			math.min(band, TINY_BAND), math.min(title, TINY_TITLE), math.min(badge, TINY_BADGE)
	end
	w.scale.Scale = scale
	if phoneRule(w) then
		fillCards[w.card] = true -- (phoneFill) keepOnScreen may draw it larger
	elseif fillCards[w.card] then
		fillCards[w.card] = nil
		grown[w.card] = nil
	end
	if taken[w.card] == nil then
		width = groupWidth(w, width)
	end
	-- (tabFrame) the least height it was given stays until the next placement decides again
	w.card.Size = UDim2.fromOffset(width, w.card.Size.Y.Offset)
	w.card.Position = UDim2.new(0.5, 0, 0.5, shift or TOPBAR_SHIFT)
	asked[w.card] = { scale = scale, shift = shift or TOPBAR_SHIFT, width = width }
	byName[w.layer.Name] = w
	w.band.Size = UDim2.new(1, 0, 0, band)
	w.title.TextSize = title
	local left = badge + 4
	if LiveFlags.isOn(Window.CLEAR_FLAG) then
		-- the badge inside the band, never over the first row or the HUD
		local side = math.max(band - 2 * BADGE_INSET, 24)
		w.badge.Position = UDim2.fromOffset(BADGE_INSET * 2, (band - side) / 2)
		w.badge.Size = UDim2.fromOffset(side, side)
		left = BADGE_INSET * 2 + side + 10
		w.title.Position = UDim2.new(0, left, 0.5, 0)
	else
		w.badge.Position = UDim2.fromOffset(-6, -14)
		w.title.Position = UDim2.new(0, left, 0.5, 0)
		w.badge.Size = UDim2.fromOffset(badge, badge)
	end
	if Comfort.textAdded() > 0 then
		-- (bigTextTrue, issue 4512) a long title grows only as far as the band holds it beside the X
		w.title.TextSize = Kit.fitWide(w.title.Text, title, width - left - CLOSE - TITLE_AIR)
	end
	MenuFrame.home(w, left)
	keepOnScreen(w)
	MenuFrame.place(w)
	if kept[w.card] and LiveFlags.isOn(Window.STEADY_FLAG) then
		-- (windowSteady) the caller draws its lists after this call, at their built heights: put back what placement
		-- gave them as soon as it is done, before the frame is drawn
		task.defer(keepAgain, w)
	end
end

-- (questRoom, issue 5340) On a phone `w` leaves its usual place for the box QuestRoomRules picks: the whole height beside
-- Roblox's buttons when a card `least` design px wide fits there, else the room under them. Returns that box's width and
-- height in design px and whether it is beside them; nil, and the usual place again, on any other screen or while `w` is
-- one of several tabs in a band. Call it before Window.fit.
function Window.takeRoom(w: Window, least: number): (number?, number, boolean)
	taken[w.card] = nil
	local scale, short = Kit.screenScale()
	local camera = Workspace.CurrentCamera
	local gui = w.layer:FindFirstAncestorOfClass("ScreenGui")
	local groupFn, members = Window.groupOf, Window.membersOf
	local group = if groupFn then groupFn(w.layer.Name) else nil
	if
		not short
		or camera == nil
		or gui == nil
		or UserInputService.PreferredInput ~= Enum.PreferredInput.Touch
		or w.layer.AbsoluteSize.X <= 0
		or (group ~= nil and members ~= nil and #members(group) > 1)
	then
		return nil, 0, false
	end
	-- the layer as it is once the open's pop has settled (popOf), in screen px
	local pop = popOf(w)
	local size = w.layer.AbsoluteSize / pop
	local inset = GuiService:GetGuiInset().Y
	local middle = w.layer.AbsolutePosition + w.layer.AbsoluteSize / 2 + Vector2.new(0, inset)
	local free = GuiService.TopbarInset -- counted from the safe area's left side, as the HUD's top row uses it
	local room = QuestRoomRules.pick({
		left = middle.X - size.X / 2,
		right = middle.X + size.X / 2,
		top = 0,
		bar = math.max(inset, middle.Y - size.Y / 2),
		bottom = math.min(camera.ViewportSize.Y, middle.Y + size.Y / 2),
		freeLeft = gui.AbsolutePosition.X + free.Min.X,
		freeRight = gui.AbsolutePosition.X + free.Max.X,
	}, least * scale)
	taken[w.card] = {
		x = (room.left + room.right) / 2 - middle.X,
		y = (room.top + room.bottom) / 2 - middle.Y,
	}
	return math.floor((room.right - room.left) / scale + WIDE_NOISE),
		math.floor((room.bottom - room.top) / scale + WIDE_NOISE),
		room.beside
end

-- (questRoom) Back to the usual place.
function Window.leaveRoom(w: Window)
	taken[w.card] = nil
end

-- (passRoom, issue 4476) The tallest card, in design px, that `w`'s room holds at the smallest scale placement shrinks
-- one to, its X tucked into the corner: a taller one has a list cut. The room is keepOnScreen's. Call it after
-- Window.fit; huge before that.
function Window.mostTall(w: Window): number
	local want, camera = asked[w.card], Workspace.CurrentCamera
	if want == nil or camera == nil then
		return math.huge
	end
	local top = GuiService:GetGuiInset().Y + EDGE
	if LiveFlags.isOn(Window.EDGE_FLAG) then
		top += tabsAbove(w) * want.scale
	end
	local room = camera.ViewportSize.Y - EDGE - top
	if LiveFlags.isOn(Window.ROOM_EDGE_FLAG) and Kit.screenScale() > 1 then
		room -= 2 * math.floor(ROOM_EDGE_SHARE * room)
	end
	return room / math.max(want.scale * MIN_FIT, Kit.SCALE_MIN)
end

-- (tabFill) Design px `w`'s group frame leaves under what its card holds without fill: 0 when the switch is off,
-- the window is in no tab group, or it is its group's tallest tab.
function Window.fillSpare(w: Window): number
	if not LiveFlags.isOn(Window.FILL_FLAG) then
		return 0
	end
	local spare = w.card:GetAttribute(FILL_SPARE)
	return if type(spare) == "number" then spare else 0
end

-- (tabFill) `w`'s window takes what its card holds away to draw it again: its room is not read until Window.filled.
function Window.fillPause(w: Window)
	if LiveFlags.isOn(Window.FILL_FLAG) then
		fillPaused[w.card] = true
	end
end

-- (tabFill) `w`'s window drew `used` design px of fill (0 for none) in its card this redraw.
function Window.filled(w: Window, used: number)
	fillPaused[w.card] = nil
	local now = if used > 0 and LiveFlags.isOn(Window.FILL_FLAG) then used else nil
	if w.card:GetAttribute(FILL_USED) ~= now then
		w.card:SetAttribute(FILL_USED, now)
	end
end

-- (giftsNoFlash) `w`'s card holds at least `least` design px as its window drew it: no room to fill is worked out from
-- a card that reads shorter. math.huge before a draw, nil to forget it.
function Window.holds(w: Window, least: number?)
	leastHeld[w.card] = least :: any
end

-- (giftsNoFlash) Places `w` now, so a window drawing itself for its open reads the room its frame leaves
-- (Window.fillSpare) from what it has just drawn.
function Window.placeNow(w: Window)
	keepOnScreen(w)
end

-- (tabFill) `fn()` soon after the room `w`'s frame leaves under its content changes (read it with Window.fillSpare):
-- deferred, as the change comes from inside a placement the window's own redraw may have started, and once for
-- changes that come together.
function Window.onFill(w: Window, fn: () -> ()): RBXScriptConnection
	local waiting = false
	return w.card:GetAttributeChangedSignal(FILL_SPARE):Connect(function()
		if waiting then
			return
		end
		waiting = true
		task.defer(function()
			waiting = false
			fn()
		end)
	end)
end

-- (tabFrameFirst) Forgets every height and place remembered this visit, as if no window had been opened yet. For the
-- UI gate, whose scenes share one client: a scene of a group's first open starts from here.
function Window.forget()
	table.clear(groupPlace)
	table.clear(cardHeight)
	table.clear(frameHeight)
	table.clear(placedTop)
end

-- (tabFrame) Screen px tall of what `w`'s card holds: the card's own height, less what tabFrame padded it by. A
-- window that sizes a piece of its own to the room measures with this, not with the card.
function Window.heldHeight(w: Window): number
	local stack = w.band.Parent
	if
		w.card.Size.Y.Offset ~= 0
		and stack
		and stack:IsA("GuiObject")
		and stack.AbsoluteSize.Y > 0
	then
		return stack.AbsoluteSize.Y
	end
	return w.card.AbsoluteSize.Y
end

return Window
