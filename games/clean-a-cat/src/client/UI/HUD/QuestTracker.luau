--!strict
-- QuestTracker: a small card under the coins (and the friend chip) at the right edge that keeps today's goal in
-- sight (issue 1250, Derek 2026-11-29: "so people don't ever lose track of what their goal is"), behind the switch
-- questTracker (off by default; needs quests and the game HUD). Today's quests with their progress while any is
-- open, then this week's once every daily one is paid, then one line: "Come back tomorrow". What it lists is
-- QuestViewRules.tracker; the quests come from QuestController (the server's Quests remote). It only shows, it is not
-- pressable, and it fires nothing.
--
--   QuestTracker.build(root)          makes it once
--   QuestTracker.set(entries)         the server's cleaned quests (QuestViewRules.clean)
--   QuestTracker.setFocus(on)         true while the wash screen hides the coins: it steps away too
--   QuestTracker.setCalm(on)          (firstCalm, issue 2005) true until the first cat is washed: it waits
--   QuestTracker.isShown()            true while it shows
--   QuestTracker.reserved()           design px from the top of the card's place to the first thing under it: the
--                                     Starter Pack ad starts below this (0 while hidden)
--   QuestTracker.span()               design px the card and the gap beside it take from the right edge's inset: the
--                                     Starter Pack ad sits this far left when nothing fits under the card (starterStay)
--   QuestTracker.onChanged(fn)        fn() when what shows or its height changes
--   QuestTracker.setGuide(line)       (guideQuest, issue 1581) the guide quest's step (GuideViewRules.line), or nil:
--                                     with the switch on it is the one thing the card shows, in place of the dailies,
--                                     with its picture, its count and the coins it pays
--   QuestTracker.startedShown()      (gettingStarted, issue 2210) true while the card is the Getting Started line
--   QuestTracker.setBelow(y)         (awayLineClear, issue 3071) real px from the top of the root the card starts at
--                                     or under while the "+N while away" line shows, or nil to go back to its place
--   QuestTracker.goal()              the guide step the card shows now (GuideViewRules.Line), or nil: for the stuck
--                                     pointer and the HUD layout to read, never to change
--
-- Switch gettingStarted (issue 2210, from Derek's barber game references): in a player's first days, while the
-- guide's step is on its fixed list (GettingStartedViewRules.shows), the card is one Getting Started line in place of
-- the quests: "Goal 5 / 24" with the reward, the goal's picture and words, and a row of seven day dots
-- ending in the check in card's day 7 prize (hidden once the first card is done). The whole card is one tap that
-- shows the way (the same "go" press as the Go button, which then hides); Claim stays its own button. It reads the
-- check in Player attributes the check in card reads; nothing opens by itself.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local GettingStartedViewRules = require(Shared:WaitForChild("GettingStartedViewRules"))
local GoalAutoRules = require(Shared:WaitForChild("GoalAutoRules"))
local GoalCardRules = require(Shared:WaitForChild("GoalCardRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local GuideViewRules = require(Shared:WaitForChild("GuideViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MainQuestPayRules = require(Shared:WaitForChild("MainQuestPayRules"))
local MainQuestRules = require(Shared:WaitForChild("MainQuestRules"))
local QuestClaimRules = require(Shared:WaitForChild("QuestClaimRules"))
local QuestViewRules = require(Shared:WaitForChild("QuestViewRules"))

--   QuestTracker.onGuidePress(fn)    (guideClaim, guideGo; issues 1895 and 1894) fn(kind, id) when the player presses the
--                                     guide step's button: kind "claim" while the step waits for its Claim (the
--                                     line's `ready`), else "go"; id is the step's id
local CoinFly = require(script.Parent.Parent:WaitForChild("CoinFly"))
local Comfort = require(script.Parent.Parent:WaitForChild("Comfort"))
local GoalCard = require(script.Parent:WaitForChild("GoalCard"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("Kit"))
local TextRoom = require(script.Parent.Parent:WaitForChild("TextRoom"))
local TipLine = require(script.Parent:WaitForChild("TipLine"))

local QuestTracker = {}

local HUD_FLAG = "gameHud"
local QUESTS_FLAG = "quests"
local EDGE = 22 -- design px from the right edge, as the coins
local TOP = 108 -- design px from the top: under the coin pill and the friend tag (StarterAd.TOP's old place)
local GAP = 10 -- design px between this card and the Starter Pack ad under it
local WIDTH = 256
local PAD, ROW, TEXT, SMALL = 10, 26, 18, 16
local PIC = 30 -- design px: the guide step's picture
local MAX_ROWS = 3
-- Switch hudCompact (issue 1575, Derek 2026-12-03: "mobile ui is too cluttered and pushes stuff on screen maybe shrink
-- quests ui for mobile and move everything closer to top right"): on a short screen (a phone held sideways) the card
-- is drawn smaller and sits closer to the top right corner, so the Starter Pack ad fits under it at the side.
QuestTracker.COMPACT_FLAG = "hudCompact"
local COMPACT = 0.85 -- the card's size on a short screen, of its usual size
local COMPACT_ROWS = 2 -- quests listed on a short screen: the open ones first
local COMPACT_EDGE = 14 -- design px from the right edge on a short screen
local COMPACT_TOP = 96 -- design px from the top on a short screen: straight under the coin pill
-- Switch goalEdge (issue 3531, Derek 2026-12-17: "the goals seems to be a little bit pulled off the right side it
-- should be further right slightly"): the coin pill sits EDGE real px from the right (HUD/init, not scaled) while the
-- card sat EDGE (or COMPACT_EDGE) times the screen scale, so it drifted in on big screens and out on phones. With the
-- switch the card's outer ink rim ends where the pill's does, on every screen.
QuestTracker.EDGE_FLAG = "goalEdge"
-- Switch goalSnug (issue 4004, Derek 2026-12-22: "put goals more to the right side looks weird slightly out of side"):
-- the holder grew by AutomaticSize around its tap button, which is sized by Scale of that same holder; Roblox feeds
-- such a child back into the box, so the holder came out wider than the card and the card, at its left, sat about 50
-- px in from the coins. With the switch the holder is exactly the card's size, set in px, and so is the tap button.
QuestTracker.SNUG_FLAG = "goalSnug"
local PILL_FLAG = "hudTidy" -- the coin pill and its rim show only with this switch (HUD/init TIDY_FLAG)
local PILL_RIM = 4 -- design px: the coin pill's ink rim, drawn outside it (HUD/init)
local CARD_RIM = 3 -- design px: this card's ink rim, drawn outside it

type Row = { frame: Frame, pic: Frame, words: TextLabel, count: TextLabel }
type Parts = {
	holder: Frame,
	card: Frame,
	scale: UIScale,
	title: TextLabel,
	reward: Frame,
	rewardText: TextLabel,
	rows: { Row },
	rest: TextLabel,
	act: TextButton,
	tap: TextButton,
	days: Frame,
	dots: { Frame },
	prize: Frame,
	fill: GoalCard.Pieces, -- (goalCardFill, issue 3335) the filled look of one goal
}

local player = Players.LocalPlayer
local parts: Parts? = nil
local entries: { QuestViewRules.Entry } = {}
local guide: GuideViewRules.Line? = nil
local drawnPicture: string? = nil
local focus = false
local listeners: { () -> () } = {}
local lastReserved = 0
local pressListeners: { (kind: string, id: string?) -> () } = {}
local drawnPrize: string? = nil
local DOT = 18 -- design px: a day dot (gettingStarted)
local PRIZE = 30 -- design px: the day 7 prize at the row's end
local ACT = 44 -- real px: the guide step's button is a full touch target on every screen
local ACT_LEAST = 36 -- design px: its least height on a big screen
local ACT_SMALL = 0.85 -- text of the button, of the row's text size
-- (switch goSmall, issue 1984, Derek 2026-12-07: "the goal go button is wayyy to big it should be there for people to
-- click if lost not the main thing you should see") Go is a small pale button at the right end of its row, under the
-- goal's words; the green Claim keeps the full width, since a reward waiting is the main thing.
local GO_SMALL_FLAG = "goSmall"
local GO_SHARE = 0.4 -- of the card's width
-- (switch goalTapAll, issue 2495, Derek 2026-12-09: "sometimes when clicking on the goal (its missing the go button
-- also for some) it bugs me out depending on where I am standing") Off the Getting Started list the card was not a
-- button, so a click on its words went through to the world behind it: a counter cat's tap box there took that cat
-- and walked the player to the counter. And on the list the Go button hid, so some goals had none. With the switch
-- on the whole card is one tap on every goal, the card sinks every click so none reaches the world,
-- and the small Go button shows on every goal too.
QuestTracker.TAP_ALL_FLAG = "goalTapAll"
-- Switch hudDeclutter (issue 2713): Go is a small pill when the whole card is the tap (goalTapAll). Fields, not locals.
QuestTracker.DECLUTTER = table.freeze({
	flag = "hudDeclutter",
	go = 28, -- design px tall
	share = 0.3, -- of the card's width
})
-- (switch goalTouch, issue 3877) on a phone or tablet a tap on the card did nothing: the active card, drawn over the
-- tap button, took the touch for itself (a mouse click still got through). With the switch the tap button lies on top
-- of the card and takes the press itself, and the card is active only while it shows no goal, so nothing in the world
-- behind it is ever pressed.
QuestTracker.TOUCH_FLAG = "goalTouch"
local CARD_Z = 1 -- the card's ZIndex in its holder; the tap button is one under it, or one over it with goalTouch
local function tapAll(): boolean
	return LiveFlags.isOn(QuestTracker.TAP_ALL_FLAG)
end

-- (switch questTapClaim, issue 4297) `id`: the goal whose Claim was tapped, while the server answers: its card shows it
-- taken at once. `quietUntil`: no Go before this, so a double tap on Claim never opens the next goal's window.
local claiming = { id = nil :: string?, token = 0, quietUntil = 0 }

-- (switch mainQuestPays, issue 4575) a done Main Quest pays by itself: no Claim, nothing to tap
local function paysItself(): boolean
	return MainQuestPayRules.on(LiveFlags.isOn)
end

function QuestTracker.onGuidePress(fn: (kind: string, id: string?) -> ())
	table.insert(pressListeners, fn)
end

-- (guideClaim, guideGo) what the guide step's button is now: "claim", "go" or nil for no button
local function actKind(step: GuideViewRules.Line?): string?
	if step == nil then
		return nil
	end
	if step.ready and LiveFlags.isOn(GuideRules.CLAIM_FLAG) then
		-- (goalAutoClaim, issue 3334) the server pays a finished goal by itself: no Claim button, and no Go either
		if GoalAutoRules.on(LiveFlags.isOn) then
			return nil
		end
		if paysItself() or (claiming.id ~= nil and claiming.id == step.id) then
			return nil -- (questTapClaim) tapped: done, its coins are on their way
		end
		return "claim"
	end
	if LiveFlags.isOn(GuideViewRules.GO_FLAG) then
		return "go"
	end
	return nil
end

-- Switch hudRoom (issue 1598, Review-QA's UI gate run on dev): the count box grows to fit its words, so a big count
-- ("123 / 500") is never cut. It measures the words at the card's own text size and keeps the old 58 px as the least.
QuestTracker.ROOM_FLAG = "hudRoom"
local COUNT_MIN = 58 -- design px

-- Design px the count box takes for `text`: the old fixed width, or wider with hudRoom when the words need it.
local function countWidth(count: TextLabel, text: string, scale: number): number
	if not LiveFlags.isOn(QuestTracker.ROOM_FLAG) or text == "" then
		return COUNT_MIN
	end
	local measured = TextService:GetTextSize(text, TEXT, Kit.FONT, Vector2.new(10000, 1000)).X
	-- the drawn width too: Roblox's larger text sizes draw the words bigger than the measure says
	local drawn = count.TextBounds.X / math.max(scale, 0.01)
	return math.max(COUNT_MIN, math.ceil(math.max(measured, drawn)) + 6)
end

-- Switch trackerClear (issue 1289): while any window is open the tracker steps away, so a window's close X never sits
-- over its first line (Sync on 1250: the Settings card's X on desktop). UI.syncControls calls setCovered.
QuestTracker.CLEAR_FLAG = "trackerClear"
-- Switch oneTracker (issue 2485, Studio look check on dev at 667 x 375: "two goal trackers at once", the opening's
-- "1/3 Open the box" pill and "Goal 2/26 Hire Jo" under the coins): while the tutorial's tip line shows a step, this
-- card waits, so there is one goal on screen at a time; it comes back when the tip goes.
QuestTracker.ONE_FLAG = "oneTracker"
-- Switch noDayDots (issue 2533, Derek 2026-12-09: "the random dots towards the star crate for I think thats day login
-- rewards is not needed to be on screen"): the Getting Started card drops its row of seven check in day dots and the
-- day 7 prize; the streak stays in the Check in window.
QuestTracker.NO_DAYS_FLAG = "noDayDots"
-- Switch goalCardPanel (issue 2533): with hudPolish the goal card keeps its cream card and ink words instead of white
-- outlined words straight on the world.
QuestTracker.PANEL_FLAG = "goalCardPanel"
-- Switch awayLineClear (issue 3071): on join the "+N while away" line under the coin pill (awayCoins) sat under this
-- card on a phone. While it shows the HUD gives the line's bottom (setBelow) and the card starts under it.
QuestTracker.AWAY_FLAG = "awayLineClear"
QuestTracker.CLOCK_FLAG = "groupGift" -- (issue 4748) and the 2x coins time left (HUD/BoostClock)
local below: number? = nil -- real px from the root's top: the bottom of the away line, nil while none shows
local pushed = 0 -- design px the card sits lower than its place for the away line, so the Starter Pack ad moves too
local covered = false
local calm = false -- (switch firstCalm, issue 2005) true until the first cat is washed: the card waits

local function flagsOn(): boolean
	return LiveFlags.isOn(QuestViewRules.TRACKER_FLAG)
		and LiveFlags.isOn(QUESTS_FLAG)
		and LiveFlags.isOn(HUD_FLAG)
end

-- (guideQuest) true while the guide's step is what the card shows
local function guiding(): boolean
	return guide ~= nil and LiveFlags.isOn(GuideRules.FLAG) and LiveFlags.isOn(HUD_FLAG)
end

-- (gettingStarted) true while the card is the Getting Started line
local function started(): boolean
	return guiding() and GettingStartedViewRules.shows(guide, LiveFlags.isOn)
end

-- (gettingStarted) the press a tap anywhere on the card makes: "claim" while the step waits for it, else "go"
local function tapKind(step: GuideViewRules.Line?): string?
	if step == nil then
		return nil
	end
	if step.ready and LiveFlags.isOn(GuideRules.CLAIM_FLAG) then
		-- (goalAutoClaim) nothing to tap: the pay is on its way
		if paysItself() or (claiming.id ~= nil and claiming.id == step.id) then
			return nil -- (questTapClaim) one tap, one claim
		end
		return if GoalAutoRules.on(LiveFlags.isOn) then nil else "claim"
	end
	return "go"
end

local claimRedraw: () -> () -- redraw, defined below

-- (switch padClaim, issue 4379) A finished quest waits for a tap on its Claim, and a controller had no way there that
-- the screen showed: the select button rang Shop. Now it rings the card first (UI/PadMenu), the pill shows that
-- button's picture and then A, and a Claim made that way lets the ring go, so the stick walks again.
QuestTracker.PAD_FLAG = "padClaim"
local padClaim = { waits = false, listeners = {} :: { () -> () } }

-- The card's tap while a Claim waits on it, for a controller; nil at any other time.
function QuestTracker.claimTap(): GuiButton?
	local p = parts
	if
		p == nil
		or not LiveFlags.isOn(QuestTracker.PAD_FLAG)
		or not QuestClaimRules.on(LiveFlags.isOn)
		or not (p.holder.Visible and p.tap.Visible)
		or tapKind(guide) ~= "claim"
	then
		return nil
	end
	return p.tap
end

-- (switch firstClaimArrow, issue 4475) What a tap claims while a finished quest waits on the shown card, for the arrow;
-- nil at any other time. It is the whole card (goalTapAll): beside the card the arrow stands clear, while the pill in
-- its corner is walled in by the card's own words and the Starter Pack under it. Without that, the Claim button.
function QuestTracker.claimButton(): GuiButton?
	local p = parts
	if
		p == nil
		or not QuestClaimRules.on(LiveFlags.isOn)
		or not p.holder.Visible
		or actKind(if guiding() then guide else nil) ~= "claim"
	then
		return nil
	end
	return if p.tap.Visible then p.tap else p.act
end

function QuestTracker.onClaimWaits(fn: () -> ())
	table.insert(padClaim.listeners, fn)
end

-- the button the Claim pill shows: the one that rings the card, then the one that presses it
local function padButton(): Enum.KeyCode?
	local tap = QuestTracker.claimTap()
	if tap == nil or Comfort.input() ~= Enum.PreferredInput.Gamepad then
		return nil
	end
	return if GuiService.SelectedObject == tap
		then Enum.KeyCode.ButtonA
		else Enum.KeyCode.ButtonSelect
end

local function tellWaits()
	local now = QuestTracker.claimTap() ~= nil
	if now ~= padClaim.waits then
		padClaim.waits = now
		for _, fn in padClaim.listeners do
			fn()
		end
	end
end

local function press(kind: string?, step: GuideViewRules.Line?)
	if kind == nil then
		return
	end
	if kind == "claim" and step and QuestClaimRules.on(LiveFlags.isOn) then
		local tap = QuestTracker.claimTap()
		if tap and GuiService.SelectedObject == tap then
			GuiService.SelectedObject = nil -- (padClaim) while a button is ringed the stick moves the ring
		end
		claiming.id = step.id
		claiming.token += 1
		claiming.quietUntil = os.clock() + QuestClaimRules.SETTLE
		local mine = claiming.token
		task.delay(QuestClaimRules.ANSWER, function()
			-- no answer: the button comes back for another try
			if claiming.token == mine and claiming.id ~= nil then
				claiming.id = nil
				claimRedraw()
			end
		end)
		claimRedraw() -- the card answers in the frame of the tap
	elseif kind == "go" and os.clock() < claiming.quietUntil then
		return
	end
	for _, fn in pressListeners do
		task.spawn(fn, kind, if step then step.id else nil)
	end
end

function QuestTracker.isShown(): boolean
	if covered and LiveFlags.isOn(QuestTracker.CLEAR_FLAG) then
		return false
	end
	if focus or calm then
		return false
	end
	if TipLine.isShown() and LiveFlags.isOn(QuestTracker.ONE_FLAG) then
		return false
	end
	-- (goalEnd, issue 3734) with the guide on, the card is the guide's alone: once its fixed goals are done it has no
	-- line, and the card goes rather than turning into the quest list
	local guideOnly = LiveFlags.isOn(GuideRules.FLAG) and GuideRules.endsOn(LiveFlags.isOn)
	return guiding()
		or (flagsOn() and not guideOnly and QuestViewRules.tracker(entries).mode ~= "none")
end

function QuestTracker.startedShown(): boolean
	return QuestTracker.isShown() and started()
end

function QuestTracker.goal(): GuideViewRules.Line?
	return if guiding() then guide else nil
end

function QuestTracker.reserved(): number
	local p = parts
	if p == nil or not p.holder.Visible then
		return 0
	end
	local scale = math.max(p.scale.Scale, 0.01)
	return p.card.AbsoluteSize.Y / scale + GAP + pushed
end

-- (switch likeOneX, issue 3706) the goal card's box while it shows, so a calm card at the top right sits under it
function QuestTracker.box(): GuiObject?
	local p = parts
	if p == nil or not p.holder.Visible or p.card.AbsoluteSize.Y <= 0 then
		return nil
	end
	return p.card
end

function QuestTracker.span(): number
	return WIDTH + GAP
end

function QuestTracker.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

local function announce()
	local now = QuestTracker.reserved()
	if math.abs(now - lastReserved) > 0.5 then
		lastReserved = now
		for _, fn in listeners do
			fn()
		end
	end
end

-- Switch hudPolish (issue 2310, Derek's phone test 2026-12-08: "Some of the like white bubbles like look at the
-- 7-day reward thing are not needed ... and contrast pretty poorly with a lot of the environment"): no cream card
-- behind the goal; its words are white with an ink outline, as the coins and the quick menu's words are.
local POLISH_FLAG = "hudPolish"
local function edge(text: TextLabel, on: boolean)
	local line = text:FindFirstChild("PolishEdge") :: UIStroke?
	if line == nil and on then
		local made = Kit.stroke(text, 2)
		made.Name = "PolishEdge"
		line = made
	end
	if line then
		line.Enabled = on
	end
end

local function bare(p: Parts)
	-- (goalCardPanel, issue 2533) the cream card stays: bare white words with an ink edge read as smeared, overlapping
	-- text on the world behind them (Derek on dev, 2026-12-09: "it looks like text overlapping from goals here")
	local on = LiveFlags.isOn(POLISH_FLAG)
		and LiveFlags.isOn("hudQuick")
		and not LiveFlags.isOn(QuestTracker.PANEL_FLAG)
	p.card.BackgroundTransparency = if on then 1 else 0
	local rim = p.card:FindFirstChildOfClass("UIStroke") :: UIStroke?
	if rim then
		rim.Enabled = not on
	end
	local texts: { TextLabel } = { p.title, p.rewardText, p.rest }
	for _, row in p.rows do
		table.insert(texts, row.words)
		table.insert(texts, row.count)
	end
	for _, text in texts do
		edge(text, on)
		if on then
			local gold = text == p.rewardText or (text.Name == "Count" and text.Text ~= "✓")
			text.TextColor3 = if gold then Kit.GOLD else Kit.WHITE
		end
	end
end

-- (goalSnug) the holder and the tap button at the card's own size, so nothing can push the card off the right edge;
-- with the switch off both are as they were built
local function snug(p: Parts)
	local on = LiveFlags.isOn(QuestTracker.SNUG_FLAG)
	local size = UDim2.fromOffset(0, 0)
	if on then
		local high = p.card.AbsoluteSize.Y / math.max(p.scale.Scale, 0.01)
		size = UDim2.fromOffset(WIDTH, math.ceil(high - 0.05))
	end
	p.holder.AutomaticSize = if on then Enum.AutomaticSize.None else Enum.AutomaticSize.XY
	p.holder.Size = size
	p.tap.Size = if on then size else UDim2.fromScale(1, 1)
end

-- (switch mainQuest, issue 4175) The card's heading for `step`: "Goal 5 / 24" or "Next goal", and with the switch on
-- "Main Quest 5 / 24" in the forms MainQuestRules gives, longest first.
local function headsOf(step: GuideViewRules.Line, isStarted: boolean): { MainQuestRules.Head }
	return MainQuestRules.heads(
		if isStarted then step.place else nil,
		if isStarted then step.total else nil,
		LiveFlags.isOn
	)
end

-- (mainQuest) `head` shares its line with the coin chip `reward` at its right end. Shows the first form whose widest
-- words end clear of the chip, the last form if none does. One form (the switch off): nothing to do. The chip is
-- taken at its widest too, with the largest reward on the guide's list in it, so one form serves the whole list and
-- the heading does not change from one goal to the next. The chip sizes itself a layout pass after its words are
-- set, so the card's build runs this again when the chip moves.
local HEAD_LEAST = 12 -- (bigTextTrue, issue 4512) screen px: the smallest the heading's shortest form may draw to end before the chip
local HEAD_CLEAR = 8 -- design px between the heading's words and the chip: a count that only just fits looks squeezed
type Fit = { reward: GuiObject, rewardText: TextLabel, heads: { MainQuestRules.Head } }
local fitting: { [TextLabel]: Fit } = {}
local fitBusy = false
local listRewards: { string }? = nil -- each different reward on the guide's list, found once per redraw

local function rewardsOnList(): { string }
	local found = listRewards
	if found then
		return found
	end
	local list: { string } = {}
	for index = 1, #GuideRules.PATH do
		local line = GuideViewRules.line(GuideRules.PATH_BASE + index, 0)
		if line and not table.find(list, line.reward) then
			table.insert(list, line.reward)
		end
	end
	listRewards = list
	return list
end

-- (switch headRuler, issue 4574) A label inside `label` with the same letters that never draws: the widest words are
-- measured in it. Measured in the card's own heading they could show for a moment ("Main Quest 88 / 26").
QuestTracker.RULER_FLAG = "headRuler"
local rulers: { [TextLabel]: TextLabel? } = {}
local function rulerOf(label: TextLabel): TextLabel
	if not LiveFlags.isOn(QuestTracker.RULER_FLAG) then
		return label
	end
	local made = rulers[label]
	local ruler = made or Instance.new("TextLabel")
	if not made then
		ruler.Name = "Ruler"
		ruler.BackgroundTransparency = 1
		ruler.TextTransparency = 1
		Kit.minText(ruler)
		ruler.Parent = label
		rulers[label] = ruler
	end
	ruler.FontFace = label.FontFace
	ruler.TextSize = label.TextSize
	ruler.Size = UDim2.fromOffset(0, label.Size.Y.Offset) -- no width of its own, so the chip keeps its size
	return ruler
end

local function fitHead(head: TextLabel, fit: Fit, scale: number)
	local heads = fit.heads
	-- (bigTextTrue) a heading of one form still keeps clear of the reward: its words step down below
	if #heads < (if LiveFlags.isOn(Comfort.TRUE_FLAG) then 1 else 2) then
		fitting[head] = nil
		return
	end
	fitting[head] = fit
	if fitBusy then
		return
	end
	fitBusy = true
	local reward, rewardText = fit.reward, fit.rewardText
	local picked = heads[#heads]
	if reward.AbsoluteSize.X > 0 then
		-- the chip with the list's widest reward in it: what is round its words, plus those words as drawn
		local round = reward.AbsoluteSize.X - rewardText.AbsoluteSize.X
		local says = rewardText.Text
		local wide = rewardText.TextBounds.X
		local chipRuler, headRuler = rulerOf(rewardText), rulerOf(head)
		for _, other in rewardsOnList() do
			if #other >= #says and other ~= says then
				chipRuler.Text = other
				wide = math.max(wide, chipRuler.TextBounds.X)
			end
		end
		rewardText.Text = says
		local chipStarts = reward.AbsolutePosition.X + reward.AbsoluteSize.X - round - wide
		local floor: UITextSizeConstraint? = nil
		if LiveFlags.isOn(Comfort.TRUE_FLAG) then
			floor = headRuler:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint?
		end
		if floor then
			floor.MinTextSize, floor.MaxTextSize = Kit.floorPx(), 100
		end
		for _, form in heads do
			headRuler.Text = form.widest -- measured as drawn: a larger Roblox text size draws wider than a measure says
			if
				head.AbsolutePosition.X + headRuler.TextBounds.X
				<= chipStarts - HEAD_CLEAR * scale
			then
				picked = form
				break
			end
		end
		if floor then
			-- the text floor is in screen px, so on the smallest phone even "Main Quest" ran under the chip
			while
				floor.MinTextSize > HEAD_LEAST
				and head.AbsolutePosition.X + headRuler.TextBounds.X
					> chipStarts - HEAD_CLEAR * scale
			do
				local size = floor.MinTextSize - 1
				-- the most too: a larger Roblox text size adds px, so the TextSize alone cannot draw them this small
				floor.MinTextSize, floor.MaxTextSize = size, size
			end
			local drawn =
				head:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint?
			if drawn then
				drawn.MinTextSize, drawn.MaxTextSize = floor.MinTextSize, floor.MaxTextSize
			end
		end
	end
	head.Text = picked.words
	fitBusy = false
end

-- (mainQuest) The chip beside `head` grew, shrank or moved: pick the heading's form again.
local function refitOn(head: TextLabel, reward: GuiObject)
	local function again()
		local p = parts
		local now = fitting[head]
		if p and now then
			fitHead(head, now, p.scale.Scale)
		end
	end
	reward:GetPropertyChangedSignal("AbsoluteSize"):Connect(again)
	reward:GetPropertyChangedSignal("AbsolutePosition"):Connect(again)
end

local function redraw()
	local p = parts
	if p == nil then
		return
	end
	table.clear(fitting) -- (mainQuest) a heading drawn below asks for its fit again
	listRewards = nil
	local view = QuestViewRules.tracker(entries)
	local shown = QuestTracker.isShown()
	p.holder.Visible = shown
	local onTop = tapAll() and LiveFlags.isOn(QuestTracker.TOUCH_FLAG)
	-- (goalTapAll) a click on the card never reaches the world behind it; (goalTouch) the tap button on top sees to that
	p.card.Active = tapAll() and not (onTop and guiding())
	p.tap.ZIndex = if onTop then CARD_Z + 1 else CARD_Z - 1
	if not shown then
		announce()
		return
	end
	local scale, short = Kit.screenScale()
	local compact = short and LiveFlags.isOn(QuestTracker.COMPACT_FLAG)
	p.scale.Scale = scale * (if compact then COMPACT else 1)
	snug(p)
	local top = (if compact then COMPACT_TOP else TOP) * scale
	local base = top
	if
		below ~= nil
		and (LiveFlags.isOn(QuestTracker.AWAY_FLAG) or LiveFlags.isOn(QuestTracker.CLOCK_FLAG))
	then
		top = math.max(top, below) -- (awayLineClear) under the away line while it shows, and the 2x coins clock
	end
	pushed = (top - base) / math.max(scale, 0.01)
	local right = (if compact then COMPACT_EDGE else EDGE) * scale
	if LiveFlags.isOn(QuestTracker.EDGE_FLAG) then
		-- (goalEdge) the pill's right side is EDGE real px in; both rims are drawn outside, each at its own scale
		local pillRim = if LiveFlags.isOn(PILL_FLAG) then PILL_RIM * scale else 0
		right = EDGE + CARD_RIM * p.scale.Scale - pillRim
	end
	p.holder.Position = UDim2.new(1, -right, 0, top)
	local step = if guiding() then guide else nil
	local isStarted = step ~= nil and started()
	p.reward.Visible = step ~= nil
	local kind = actKind(step)
	if isStarted and kind == "go" and not tapAll() then
		kind = nil -- (gettingStarted) the whole card is the Go
	end
	p.tap.Visible = isStarted or tapAll() -- (goalTapAll) every goal is one tap
	local days = if isStarted and not LiveFlags.isOn(QuestTracker.NO_DAYS_FLAG)
		then GettingStartedViewRules.days(
			player:GetAttribute(CheckinRules.READY_ATTRIBUTE),
			player:GetAttribute(CheckinRules.DAYS_ATTRIBUTE),
			player:GetAttribute(CheckinRules.WEEK_ATTRIBUTE),
			LiveFlags.isOn
		)
		else nil
	p.days.Visible = days ~= nil
	if days then
		for index, dot in p.dots do
			local info = days.dots[index]
			local got = info ~= nil and info.got
			local today = info ~= nil and info.today
			dot.BackgroundColor3 = if got then Kit.tick() elseif today then Kit.GOLD else Kit.LINE
			local tick = dot:FindFirstChild("Tick") :: TextLabel?
			if tick then
				tick.Visible = got
			end
			local ring = dot:FindFirstChildOfClass("UIStroke") :: UIStroke?
			if ring then
				ring.Thickness = if today then 3 else 2
			end
		end
		if drawnPrize ~= days.prize then
			drawnPrize = days.prize
			Icons.draw(days.prize, p.prize)
		end
	end
	local actRow = p.act.Parent :: Frame
	actRow.Visible = kind ~= nil
	-- a full touch target on every screen: the card is drawn smaller on a phone, so the button grows in design px
	local goSmall = kind == "go" and LiveFlags.isOn(GO_SMALL_FLAG)
	-- (hudDeclutter, issue 2713: Derek's phone on dev, 2026-12-10, the Go button "oversized") with goalTapAll on
	-- the whole card is the tap, so Go needs no 44 px of its own: a small pill as tall as a line of the card
	local slimGo = goSmall and tapAll() and LiveFlags.isOn(QuestTracker.DECLUTTER.flag)
	actRow.Size = if slimGo
		then UDim2.new(1, 0, 0, QuestTracker.DECLUTTER.go)
		else UDim2.new(
			1,
			0,
			0,
			math.max(ACT_LEAST, math.ceil(ACT / math.max(p.scale.Scale, 0.01)))
		)
	p.act.Size = UDim2.fromScale(
		if slimGo then QuestTracker.DECLUTTER.share elseif goSmall then GO_SHARE else 1,
		1
	)
	-- (hudDeclutter) the card's own tap under it takes the press, the same "go"
	p.act.Interactable = not slimGo
	if kind == "claim" then
		p.act.Text = GuideViewRules.CLAIM
		p.act.BackgroundColor3 = Kit.tick()
		p.act.TextColor3 = Kit.WHITE
	elseif kind == "go" then
		p.act.Text = GuideViewRules.GO
		p.act.BackgroundColor3 = if goSmall then Kit.GOLD_TEXT else Kit.GOLD
		p.act.TextColor3 = Kit.INK
	end
	for _, row in p.rows do
		row.pic.Visible = false
	end
	-- (switch goalCardFill, issue 3335) the filled look: picture tile, large words, bar, count and a small button
	local filled = step ~= nil and GoalCardRules.on(LiveFlags.isOn)
	p.fill.frame.Visible = filled
	if step and filled then
		p.title.Visible = false
		p.rest.Visible = false
		actRow.Visible = false
		for _, row in p.rows do
			row.frame.Visible = false
		end
		local heads = headsOf(step, isStarted)
		GoalCard.draw(p.fill, {
			header = heads[1].words,
			reward = step.reward,
			picture = GuideViewRules.pictureOf(step, LiveFlags.isOn),
			words = step.text,
			progress = step.progress,
			ready = step.ready == true and LiveFlags.isOn(GuideRules.CLAIM_FLAG),
			tapped = QuestClaimRules.on(LiveFlags.isOn),
			kind = actKind(step),
			pad = padButton(),
			scale = p.scale.Scale,
			-- (questBar, issue 4760) the card of one size with a part of its bar for each quest
			steps = GoalCardRules.steps(step.place, step.total, step.ready, LiveFlags.isOn),
			pays = paysItself() or GoalAutoRules.on(LiveFlags.isOn),
		})
		-- the look is a card: cream and outlined whatever hudPolish says
		p.card.BackgroundTransparency = 0
		local rim = p.card:FindFirstChildOfClass("UIStroke") :: UIStroke?
		if rim then
			rim.Enabled = true
		end
		fitHead(
			p.fill.header,
			{ reward = p.fill.reward, rewardText = p.fill.rewardText, heads = heads },
			p.scale.Scale
		)
		announce()
		return
	end
	if step then
		-- (guideQuest) one step: its picture, its words and count, and the coins it pays in the title line
		p.title.Visible = true
		local heads = headsOf(step, isStarted)
		p.title.Text = heads[1].words
		p.rest.Visible = false
		p.rewardText.Text = step.reward
		fitHead(
			p.title,
			{ reward = p.reward, rewardText = p.rewardText, heads = heads },
			p.scale.Scale
		)
		local row = p.rows[1]
		row.frame.Visible = true
		row.pic.Visible = true
		local picture = GuideViewRules.pictureOf(step, LiveFlags.isOn) -- (goalPics)
		if drawnPicture ~= picture then
			drawnPicture = picture
			Icons.draw(picture, row.pic)
		end
		row.words.Text = step.text
		row.words.TextColor3 = Kit.INK
		row.words.Position = UDim2.fromOffset(PIC + 6, 0)
		row.count.Text = step.progress or ""
		row.count.TextColor3 = Kit.GOLD_INK
		-- (goalAutoClaim, issue 3334) a finished goal the server is about to pay: a green tick, no button
		local paying = step.ready == true
			and LiveFlags.isOn(GuideRules.CLAIM_FLAG)
			and (GoalAutoRules.on(LiveFlags.isOn) or paysItself())
		if paying then
			row.count.Text = "✓"
			row.count.TextColor3 = Kit.tick()
		end
		local countW = if step.progress or paying
			then countWidth(row.count, row.count.Text, p.scale.Scale)
			else 0
		row.count.Size = UDim2.fromOffset(countW, ROW)
		row.words.Size = UDim2.new(1, -(countW + PIC + 10), 0, ROW)
		for index = 2, #p.rows do
			p.rows[index].frame.Visible = false
		end
		bare(p)
		announce()
		return
	end
	p.days.Visible = false
	p.tap.Visible = false
	local resting = view.mode == "rest"
	p.title.Visible = not resting
	p.title.Text = view.title
	p.rest.Visible = resting
	p.rest.Text = QuestViewRules.TRACKER_REST
	local lines: { QuestViewRules.Entry } = view.lines
	if compact then
		-- the open quests first, and only COMPACT_ROWS of them, so the card stays short on a phone
		local open: { QuestViewRules.Entry } = {}
		local done: { QuestViewRules.Entry } = {}
		for _, entry in lines do
			if entry.done then
				table.insert(done, entry)
			else
				table.insert(open, entry)
			end
		end
		lines = {}
		for _, entry in open do
			table.insert(lines, entry)
		end
		for _, entry in done do
			table.insert(lines, entry)
		end
		while #lines > COMPACT_ROWS do
			table.remove(lines)
		end
	end
	for index, row in p.rows do
		local entry = lines[index]
		row.frame.Visible = entry ~= nil
		if entry == nil then
			continue
		end
		row.words.Text = entry.text
		row.words.Position = UDim2.fromOffset(0, 0)
		row.words.TextColor3 = if entry.done then Kit.INK_SOFT else Kit.INK
		row.count.Text = if entry.done then "✓" else QuestViewRules.progressText(entry)
		row.count.TextColor3 = if entry.done then Kit.tick() else Kit.GOLD_INK -- deeper with hudRead (issue 1462)
		-- (hudCompact) the count keeps its own room with a large text size, so it never sits on the words
		local countW = if LiveFlags.isOn(QuestTracker.ROOM_FLAG)
			then countWidth(row.count, row.count.Text, p.scale.Scale)
			elseif compact then math.max(
				58,
				math.ceil(row.count.TextBounds.X / math.max(p.scale.Scale, 0.01)) + 6
			)
			else 58
		row.count.Size = UDim2.fromOffset(countW, ROW)
		row.words.Size = UDim2.new(1, -(countW + 4), 0, ROW)
	end
	bare(p)
	announce()
end

claimRedraw = function()
	redraw()
	tellWaits()
end

-- (switch mainQuestNow, issue 4722) A quest the server has paid while its card may be out of sight: the card keeps it,
-- done, until payQuest lets its coins fly and brings up `line`, the quest that came after it.
local paidQuest: { line: GuideViewRules.Line, amount: number }? = nil

function QuestTracker.questPaid(): boolean
	return paidQuest ~= nil
end

-- (mainQuestPays, issue 4575) Whether the shown card is a done quest that has not been asked for yet, or (mainQuestNow)
-- one that is paid and still to be shown.
function QuestTracker.questWaits(): boolean
	local p = parts
	if paidQuest then
		return p ~= nil and p.holder.Visible
	end
	return p ~= nil
		and p.holder.Visible
		and guiding()
		and guide ~= nil
		and guide.ready == true
		and claiming.id == nil
		and paysItself()
end

local function flyCoins(amount: number)
	local p = parts
	if p and amount > 0 and QuestTracker.isShown() then
		CoinFly.play(if p.fill.frame.Visible then p.fill.reward else p.reward, amount)
	end
end

-- (mainQuestPays) Claims it as the player's tap on Claim would; (mainQuestNow) shows the pay the server has made.
function QuestTracker.payQuest()
	local paid = paidQuest
	if paid then
		if QuestTracker.questWaits() then
			paidQuest = nil
			guide = paid.line
			flyCoins(paid.amount)
			claimRedraw()
		end
		return
	end
	if QuestTracker.questWaits() then
		press("claim", guide)
	end
end

function QuestTracker.set(newEntries: { QuestViewRules.Entry })
	entries = newEntries
	claimRedraw()
end

function QuestTracker.setGuide(line: GuideViewRules.Line?)
	local held = paidQuest
	local before = if held then held.line else guide
	if line and MainQuestPayRules.now(LiveFlags.isOn) then
		local amount = GoalAutoRules.paid(before, line)
		if amount > 0 and before then
			-- paid just now: the done quest stays on the card until it is seen (MainQuestPayController)
			guide = before
			paidQuest = { line = line, amount = amount + (if held then held.amount else 0) }
			claimRedraw()
			return
		elseif held then
			held.line = line
			return
		end
	end
	paidQuest = nil
	guide = line
	if claiming.id ~= nil and (line == nil or line.ready ~= true or line.id ~= claiming.id) then
		claiming.id = nil -- (questTapClaim) the server answered
		claiming.quietUntil = os.clock() + QuestClaimRules.SETTLE
	end
	-- (switch goalAutoClaim, issue 3334) a finished goal was just paid by the server and the card moved on: coins
	-- fly from the card's reward to the coin balance. Only a show: the pay is the server's and is done.
	if GoalAutoRules.flies(LiveFlags.isOn) then
		flyCoins(GoalAutoRules.paid(before, line))
	end
	claimRedraw()
end

-- true while any window is open (trackerClear)
function QuestTracker.setCovered(on: boolean)
	if covered ~= on then
		covered = on
		claimRedraw()
	end
end

-- (firstCalm) true until the first cat is washed: the goal card and its Go button wait
function QuestTracker.setCalm(on: boolean)
	if calm ~= on then
		calm = on
		claimRedraw()
	end
end

function QuestTracker.setBelow(y: number?)
	local now = if y then math.ceil(y) else nil
	if below ~= now then
		below = now
		claimRedraw()
	end
end

function QuestTracker.setFocus(on: boolean)
	if focus ~= on then
		focus = on
		claimRedraw()
	end
end

local function label(name: string, parent: Instance, size: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.FontFace = Kit.BODY_FACE
	text.TextSize = size
	text.TextColor3 = Kit.INK
	Kit.minText(text)
	text.Parent = parent
	return text
end

function QuestTracker.build(root: Instance)
	local holder = Instance.new("Frame")
	holder.Name = "QuestTracker"
	TextRoom.hold(holder) -- (bigTextTrue, issue 4512) a goal on three lines pushed Go onto the jump button
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.BackgroundTransparency = 1
	holder.AutomaticSize = Enum.AutomaticSize.XY
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Visible = false
	holder.Parent = root
	-- (oneTracker) the card waits while the tip line shows a step: redrawn only when the tip comes or goes, since the
	-- tip line also reports every size change and a redraw on each one made the card flicker
	local tipShown = TipLine.isShown()
	TipLine.onChanged(function()
		local now = TipLine.isShown()
		if now ~= tipShown then
			tipShown = now
			claimRedraw()
		end
	end)
	local scale = Instance.new("UIScale")
	scale.Name = "HudScale"
	scale.Parent = holder

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.BackgroundColor3 = Kit.CREAM
	card.BorderSizePixel = 0
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.Size = UDim2.fromOffset(WIDTH, 0)
	Kit.corner(card, UDim.new(0, 16))
	Kit.stroke(card, 3)
	card.Parent = holder
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = card
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, PAD), UDim.new(0, PAD)
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	padding.Parent = card

	local title = label("Title", card, SMALL)
	title.LayoutOrder = 0
	title.TextColor3 = Kit.INK_SOFT
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Size = UDim2.new(1, 0, 0, SMALL + 4)
	-- (guideQuest) the coins the step pays, right of the title: a coin and "+20"
	local reward = Instance.new("Frame")
	reward.Name = "Reward"
	reward.AnchorPoint = Vector2.new(1, 0)
	reward.Position = UDim2.fromScale(1, 0)
	reward.BackgroundTransparency = 1
	reward.AutomaticSize = Enum.AutomaticSize.X
	reward.Size = UDim2.fromOffset(0, SMALL + 4)
	reward.Visible = false
	reward.Parent = title
	local rewardRow = Instance.new("UIListLayout")
	rewardRow.FillDirection = Enum.FillDirection.Horizontal
	rewardRow.VerticalAlignment = Enum.VerticalAlignment.Center
	rewardRow.SortOrder = Enum.SortOrder.LayoutOrder
	rewardRow.Padding = UDim.new(0, 4)
	rewardRow.Parent = reward
	local coin = Instance.new("Frame")
	coin.Name = "Coin"
	coin.BackgroundTransparency = 1
	coin.Size = UDim2.fromOffset(SMALL + 2, SMALL + 2)
	coin.LayoutOrder = 1
	coin.Parent = reward
	Icons.draw("Coins", coin)
	local rewardText = label("Text", reward, SMALL)
	rewardText.LayoutOrder = 2
	rewardText.Font = Kit.FONT
	rewardText.TextColor3 = Kit.GOLD_INK
	rewardText.AutomaticSize = Enum.AutomaticSize.X
	rewardText.Size = UDim2.fromOffset(0, SMALL + 4)

	local rows: { Row } = {}
	for index = 1, MAX_ROWS do
		local frame = Instance.new("Frame")
		frame.Name = `Quest{index}`
		frame.LayoutOrder = index
		frame.BackgroundTransparency = 1
		frame.AutomaticSize = Enum.AutomaticSize.Y
		frame.Size = UDim2.new(1, 0, 0, ROW)
		frame.Parent = card
		local count = label("Count", frame, TEXT)
		count.AnchorPoint = Vector2.new(1, 0)
		count.Position = UDim2.fromScale(1, 0)
		count.Size = UDim2.fromOffset(58, ROW)
		count.TextXAlignment = Enum.TextXAlignment.Right
		count.Font = Kit.FONT
		local words = label("Words", frame, TEXT)
		words.TextXAlignment = Enum.TextXAlignment.Left
		words.TextWrapped = true -- a long quest takes a second line, never a cut-off word
		words.AutomaticSize = Enum.AutomaticSize.Y
		words.Size = UDim2.new(1, -62, 0, ROW)
		local pic = Instance.new("Frame") -- (guideQuest) the step's picture, left of its words
		pic.Name = "Pic"
		pic.BackgroundTransparency = 1
		pic.Position = UDim2.fromOffset(0, (ROW - PIC) / 2)
		pic.Size = UDim2.fromOffset(PIC, PIC)
		pic.Visible = false
		pic.Parent = frame
		table.insert(rows, { frame = frame, pic = pic, words = words, count = count })
	end

	local rest = label("Rest", card, TEXT)
	rest.LayoutOrder = MAX_ROWS + 1
	rest.Font = Kit.FONT
	rest.TextXAlignment = Enum.TextXAlignment.Center
	rest.Size = UDim2.new(1, 0, 0, ROW)
	rest.Visible = false

	-- (goalCardFill, issue 3335) one goal's filled look, in place of the title, rows and button row while it is on
	-- Its small Go or Claim pill takes no press of its own: the whole card under it is the tap (goalTapAll)
	local fill = GoalCard.build(card, 0)

	-- (guideClaim, guideGo) the guide step's one button: green Claim when the step is done, else gold Go
	local act = Instance.new("TextButton")
	act.Name = "GuideAct"
	local actRow = Instance.new("Frame") -- holds the button, so Go can sit small at the right end (goSmall)
	actRow.Name = "GuideActRow"
	actRow.BackgroundTransparency = 1
	actRow.LayoutOrder = MAX_ROWS + 2
	actRow.Size = UDim2.new(1, 0, 0, ACT_LEAST)
	actRow.Visible = false
	actRow.Parent = card
	act.AnchorPoint = Vector2.new(1, 0)
	act.Position = UDim2.fromScale(1, 0)
	act.AutoButtonColor = true
	act.BackgroundColor3 = Kit.GOLD
	act.BorderSizePixel = 0
	act.Font = Kit.FONT
	act.TextSize = math.floor(TEXT / ACT_SMALL)
	act.TextColor3 = Kit.INK
	act.Text = GuideViewRules.GO
	act.Size = UDim2.fromScale(1, 1)
	Kit.corner(act, UDim.new(0, 14))
	Kit.stroke(act, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	Kit.minText(act)
	act.Parent = actRow
	act.Activated:Connect(function()
		local step = if guiding() then guide else nil
		press(actKind(step), step)
	end)

	-- (gettingStarted) seven day dots and the day 7 prize: ticked days green, the day waiting gold, no countdown
	local days = Instance.new("Frame")
	days.Name = "StartedDays"
	days.BackgroundTransparency = 1
	days.LayoutOrder = MAX_ROWS + 3
	days.Size = UDim2.new(1, 0, 0, PRIZE)
	days.Visible = false
	days.Parent = card
	local dayRow = Instance.new("UIListLayout")
	dayRow.FillDirection = Enum.FillDirection.Horizontal
	dayRow.VerticalAlignment = Enum.VerticalAlignment.Center
	dayRow.SortOrder = Enum.SortOrder.LayoutOrder
	dayRow.Padding = UDim.new(0, 6)
	dayRow.Parent = days
	local dots: { Frame } = {}
	for day = 1, CheckinRules.DAYS do
		local dot = Instance.new("Frame")
		dot.Name = `Day{day}`
		dot.LayoutOrder = day
		dot.BackgroundColor3 = Kit.LINE
		dot.BorderSizePixel = 0
		dot.Size = UDim2.fromOffset(DOT, DOT)
		Kit.corner(dot, UDim.new(0.5, 0))
		Kit.stroke(dot, 2)
		dot.Parent = days
		local tick = label("Tick", dot, SMALL - 2)
		tick.Font = Kit.FONT
		tick.Text = "✓"
		tick.TextColor3 = Kit.WHITE
		tick.Size = UDim2.fromScale(1, 1)
		tick.Visible = false
		table.insert(dots, dot)
	end
	local prize = Instance.new("Frame")
	prize.Name = "Prize"
	prize.LayoutOrder = CheckinRules.DAYS + 1
	prize.BackgroundTransparency = 1
	prize.Size = UDim2.fromOffset(PRIZE, PRIZE)
	prize.Parent = days

	-- (gettingStarted) the whole card is one tap: under the card, so Claim above it keeps its own press
	-- (goalTouch lifts it over the card in redraw: its press is then the same Claim or Go)
	local tap = Instance.new("TextButton")
	tap.Name = "StartedTap"
	tap.BackgroundTransparency = 1
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.AnchorPoint = Vector2.new(1, 0)
	tap.Position = UDim2.fromScale(1, 0)
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = CARD_Z - 1
	tap.Visible = false
	tap.Parent = holder
	card.ZIndex = CARD_Z
	tap.Activated:Connect(function()
		local step = if started() or (tapAll() and guiding()) then guide else nil
		press(tapKind(step), step)
	end)

	parts = {
		fill = fill,
		tap = tap,
		days = days,
		dots = dots,
		prize = prize,
		act = act,
		holder = holder,
		card = card,
		scale = scale,
		title = title,
		reward = reward,
		rewardText = rewardText,
		rows = rows,
		rest = rest,
	}
	for _, name in
		{
			QuestViewRules.TRACKER_FLAG,
			QUESTS_FLAG,
			HUD_FLAG,
			Kit.HUD_READ_FLAG,
			QuestTracker.COMPACT_FLAG,
			QuestTracker.EDGE_FLAG,
			QuestTracker.SNUG_FLAG,
			GuideRules.FLAG,
			GuideRules.CLAIM_FLAG,
			GuideViewRules.GO_FLAG,
			GO_SMALL_FLAG,
			QuestTracker.TAP_ALL_FLAG,
			QuestTracker.TOUCH_FLAG,
			QuestTracker.DECLUTTER.flag,
			GuideViewRules.PICS_FLAG,
			QuestTracker.ROOM_FLAG,
			GettingStartedViewRules.FLAG,
			CheckinRules.FLAG,
			CheckinRules.PLUS_FLAG,
			CheckinRules.BEST_FLAG,
			POLISH_FLAG,
			"hudQuick",
			GoalAutoRules.FLAG,
			QuestClaimRules.FLAG,
			GoalCardRules.FLAG,
			GoalCardRules.BAR_FLAG,
			MainQuestRules.FLAG,
			QuestTracker.RULER_FLAG,
			QuestTracker.PAD_FLAG,
			MainQuestPayRules.FLAG,
			MainQuestPayRules.NOW_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. name)
			:Connect(claimRedraw)
	end
	for _, name in
		{ CheckinRules.READY_ATTRIBUTE, CheckinRules.DAYS_ATTRIBUTE, CheckinRules.WEEK_ATTRIBUTE }
	do
		player:GetAttributeChangedSignal(name):Connect(claimRedraw)
	end
	-- (padClaim) the pill's picture follows the ring and the player's last input
	Comfort.onInputChanged(function()
		claimRedraw()
	end)
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		if QuestTracker.claimTap() then
			claimRedraw()
		end
	end)
	refitOn(title, reward) -- (mainQuest) these pieces last as long as the HUD, so the hooks are made once
	refitOn(fill.header, fill.reward)
	card:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local p = parts
		if p and LiveFlags.isOn(QuestTracker.SNUG_FLAG) then
			snug(p) -- the card grew or shrank with its words: the tap button keeps covering it
		end
		announce()
	end)
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(claimRedraw)
	end
	claimRedraw()
end

return QuestTracker
